import Foundation

/// Stockfish over UCI (stdin/stdout pipes). All engine work goes through this one actor.
actor UCIEngine {

    nonisolated enum EngineError: LocalizedError {
        case notFound, notStarted, noResponse

        var errorDescription: String? {
            switch self {
            case .notFound: "Stockfish not found. Install it in Terminal: brew install stockfish"
            case .notStarted: "The engine isn't running."
            case .noResponse: "Stockfish stopped responding."
            }
        }
    }

    private var process: Process?
    private var input: FileHandle?
    private var output: AsyncStream<String>.Iterator?
    private var engineName = "Stockfish"
    private var currentMultiPV = 1

    // Simple lock so only one command sequence talks to the engine at a time.
    private var isBusy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    // MARK: Public

    /// Starts Stockfish if it isn't running. Returns its name, e.g. "Stockfish 17.1".
    @discardableResult
    func start() async throws -> String {
        await acquire(); defer { release() }
        try await ensureStarted()
        return engineName
    }

    /// Clears the engine's hash between games.
    func newGame() async throws {
        await acquire(); defer { release() }
        try await ensureStarted()
        send("ucinewgame")
        try await waitUntilReady()
    }

    /// Searches `fen` to `depth`. Returned scores are from White's point of view.
    func analyze(fen: String, depth: Int, multiPV: Int = 1, movetime: Int? = nil) async throws -> [EngineLine] {
        await acquire(); defer { release() }
        try await ensureStarted()

        if multiPV != currentMultiPV {
            send("setoption name MultiPV value \(multiPV)")
            currentMultiPV = multiPV
            try await waitUntilReady()
        }

        send("position fen \(fen)")
        send("go depth \(depth)" + (movetime.map { " movetime \($0)" } ?? ""))

        var latest: [Int: UCIParser.Info] = [:]
        while true {
            let line = try await nextLine()
            if line.hasPrefix("bestmove") { break }
            if let info = UCIParser.info(line), !info.isBound, info.score != nil, !info.pv.isEmpty {
                latest[info.multipv] = info
            }
        }

        // Stockfish reports from the side to move; convert to White POV.
        let blackToMove = fen.split(separator: " ").dropFirst().first == "b"
        return latest.keys.sorted().compactMap { key in
            guard let info = latest[key], let score = info.score else { return nil }
            return EngineLine(multipv: key, depth: info.depth ?? depth,
                              score: blackToMove ? score.flipped : score, pv: info.pv)
        }
    }

    func stop() {
        send("stop")
    }

    func shutdown() {
        send("quit")
        process?.terminate()
        process = nil
        input = nil
        output = nil
    }

    // MARK: Private

    private func ensureStarted() async throws {
        if process?.isRunning == true { return }
        guard let url = Self.locate() else { throw EngineError.notFound }

        let proc = Process()
        let inPipe = Pipe()
        let outPipe = Pipe()
        proc.executableURL = url
        proc.standardInput = inPipe
        proc.standardOutput = outPipe
        proc.standardError = FileHandle.nullDevice

        // Read stdout on a background task, one line at a time, in order.
        let (stream, continuation) = AsyncStream.makeStream(of: String.self)
        let reader = outPipe.fileHandleForReading
        Task.detached {
            do {
                for try await line in reader.bytes.lines { continuation.yield(line) }
            } catch {}
            continuation.finish()
        }

        try proc.run()
        process = proc
        input = inPipe.fileHandleForWriting
        output = stream.makeAsyncIterator()

        send("uci")
        while true {
            let line = try await nextLine()
            if line.hasPrefix("id name ") { engineName = String(line.dropFirst(8)) }
            if line == "uciok" { break }
        }

        let threads = max(1, ProcessInfo.processInfo.activeProcessorCount - 2)
        send("setoption name Threads value \(threads)")
        send("setoption name Hash value 256")
        currentMultiPV = 1
        try await waitUntilReady()
    }

    private func waitUntilReady() async throws {
        send("isready")
        while try await nextLine() != "readyok" {}
    }

    private func send(_ command: String) {
        input?.write(Data((command + "\n").utf8))
    }

    private func nextLine() async throws -> String {
        guard var iterator = output else { throw EngineError.notStarted }
        let line = await iterator.next()
        output = iterator
        guard let line else {
            process = nil
            throw EngineError.noResponse
        }
        return line
    }

    private func acquire() async {
        if isBusy {
            await withCheckedContinuation { waiting.append($0) }
        } else {
            isBusy = true
        }
    }

    private func release() {
        if waiting.isEmpty {
            isBusy = false
        } else {
            waiting.removeFirst().resume()
        }
    }

    /// Looks in the app bundle first, then the Homebrew locations.
    private nonisolated static func locate() -> URL? {
        let candidates: [URL?] = [
            Bundle.main.url(forAuxiliaryExecutable: "stockfish"),
            URL(filePath: "/opt/homebrew/bin/stockfish"),
            URL(filePath: "/usr/local/bin/stockfish")
        ]
        return candidates.compactMap { $0 }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }
}
