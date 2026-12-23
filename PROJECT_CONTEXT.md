# ChessPall — Plan & Project Context
_Last updated: 2026-12-16 · Status: M12 done (extras); next: detector accuracy tuning from test output_

---

## 0. How to use this file

- This file lives at the repo root as `PROJECT_CONTEXT.md` and gets committed with the code.
- **Starting any AI chat:** paste this file first, then the code files you're working on, then the task. Template:

```
I'm building a personal macOS chess review app. PROJECT_CONTEXT.md is below, then the files I'm working on.
Task: <what I want, e.g. "Build M3: UCIEngine.swift + GameAnalyzer.swift">
Rules: follow the folder map + hard rules in the context file. Say which file each code block goes in.
Give full contents for new files and minimal diffs for edits. Flag anything that should update PROJECT_CONTEXT.md.
```

- **End of every work session:** update §12 Status log (what's done, what's next, any decisions made).

### 0.1 How to deliver code (preferred, always)
- Give everything as **Terminal commands I can paste**, not code to paste into Xcode.
  - New or replaced files: full contents via `cat > path/File.swift <<'EOF' … EOF`.
  - Small edits: a short `python3` find-and-replace script that prints ✓ / ✗ / "already done" per edit.
  - End each block with `wc -l <files>` so I can see nothing is empty.
- Start every block with `cd ~/Developer/ChessPall/ChessPall` (repo root is `~/Developer/ChessPall`; tests are in `../ChessPallTests`).
- **No `#` comment lines in shell commands**: my zsh doesn't accept them. Comments inside heredoc file contents are fine.
- Number the blocks (Block 1, 2, 3…) and group them by area (logic, views, tests).
- After the code: short Xcode steps (⇧⌘K clean, ⌘R run, ⌘U test) and what to check.
- Finish with a **commit block** that updates this file with idempotent `python3` edits (skip if already done), then `git add . && git commit && git push`.
- Keep explanations short. Split big milestones into smaller parts (e.g. M4a, M4b).

---

## 1. Project context (read this first)

**What it is:** A personal macOS app. It pulls my games from Chess.com and Lichess and reviews them with local Stockfish, with Chess.com-style move labels, accuracy and coach text. It finds my recurring weaknesses across games, builds a weekly plan, and runs short training sessions from that plan: puzzles from my own mistakes, Lichess theme puzzles, openings and endgames.

**Stack**
| Part | Choice |
|---|---|
| Platform | macOS 26+ (Apple silicon) |
| Language/UI | Swift 6, SwiftUI, Swift Concurrency (async/await, actors) |
| Storage | SwiftData (games, analysis, plan, progress) + a separate read-only SQLite file (puzzles) |
| Chess rules/PGN/FEN/SAN | `chesskit-swift` (Swift package, MIT) |
| Engine | Stockfish 19, run as a child process speaking UCI |
| Coach text | Templates built from engine + code facts (no LLM) |
| Data APIs | Chess.com Published-Data API, Lichess API, Lichess puzzle DB (CC0), Lichess tablebase |
| Distribution | Built locally in Xcode, not notarized, no App Store, App Sandbox OFF |
| Version control | GitHub (code only, no personal data or big binaries) |

**Hard rules (for me and any AI writing code):**
1. **Stockfish and code decide all chess facts.** No LLM in the app; coach text comes from templates filled with those facts.
2. Engine work runs off the main thread, in one `actor UCIEngine`. UI never blocks.
3. Views never call the network or the engine directly. They go View → ViewModel → Service.
4. One main type per file, files under ~300 lines, names match the folder map in §4.
5. Scores are stored **from White's point of view**. Convert at the edges only.
6. No new third-party packages without adding them to this file.
7. Personal data never goes in git: no game DB, no tokens, no puzzle DB.

**Glossary:** ply = half-move · FEN = position string · UCI = engine protocol / move format (`e2e4`) · SAN = human notation (`Nf3`) · cp = centipawns · PV = engine's best line · Win% / EP = expected points (0–1) · motif = tactic pattern (fork, pin…) · SRS = spaced repetition.

---

## 2. Product principles (keep it from being overwhelming)

1. **One home screen.** The "Today" dashboard always shows one big primary action and at most 2–3 secondary ones.
2. **Five sidebar items, max:** Today · Games · Train · Progress · Settings.
3. **Everything flows from one loop:** import → auto-review → weakness profile → weekly plan → today's session → progress. Every feature has to plug into that loop or it gets cut.
4. **Sessions, not menus.** "Start 20-min session" builds the mix for you: due mistakes, then focus puzzles, then one drill.
5. **Progressive disclosure.** Engine lines, multi-PV and raw evals hide behind toggles. The default view is the board, coach text and the eval graph.
6. **Auto, not manual.** New games are imported and analyzed in the background, and the dashboard tells you what's worth looking at.

**Changes from the original idea**
| Change | Why |
|---|---|
| ➕ **"My Mistakes" deck** (your own mistake positions, spaced repetition) | Highest-value training. These are your custom training problems, and they're free. |
| ➕ **Time/clock analysis** (time trouble, fast blunders) | Clock data is already in both sites' PGNs. |
| ➕ **"Play it out" vs Stockfish** from a key moment (v2) | Practice converting or defending real positions from your games. |
| ➕ **Conversion stat** (winning positions not won) | A common, fixable weakness. |
| 🔁 Free-form "AI coach chat" → **grounded template text** | An LLM would make up chess. Templates fed by Stockfish + code facts can't. |
| ✅ Brilliant moves, estimated game rating (M12) | Brilliant = SEE sacrifice + Stockfish best; rating is a rough ACPL curve, labelled as an estimate. |
| ⏳ Opening trainer, endgame trainer → after the core loop works | Bigger builds. The core loop delivers value first. |
| ❌ Cloud sync / accounts | Single-user local app. Use backup export instead. |

---

## 3. Feature list

Priority: **MVP** = first usable app · **v1** = full core loop · **v2** = extras

### 3.1 Import ("pull games")
| Feature | Priority |
|---|---|
| Chess.com import by username (all months, incremental after first run) | MVP |
| Lichess import by username (streamed, with clocks/evals/opening) | MVP |
| Paste PGN / drag-drop .pgn file | MVP |
| Auto-sync on launch, every 15 min and on app focus + "Sync now" button (done 2026-12-16) | v1 |
| Filters: time class (bullet/blitz/rapid/daily), rated only, date range | v1 |
| Dedupe by source + game ID | MVP |

### 3.2 Game review (Chess.com-reviewer parity)
| Feature | Priority |
|---|---|
| Board with eval bar, move list, ←/→ navigation, flip | MVP |
| Eval graph (click to jump) | MVP |
| Accuracy per player | MVP |
| Move labels: Best, Excellent, Good, Inaccuracy, Mistake, Blunder, Book, Forced | MVP |
| Move labels: Great, Miss | v1 |
| Move label: Brilliant | M12 |
| Label counts per player (like the review summary table) | MVP |
| Best-move arrow + "Show best" + "Show moves" (step through best line) | MVP |
| Key moments list (biggest swings), ↑/↓ to jump | MVP |
| Coach bubble per move (label + one-line reason) | v1 (templates) |
| "Retry" a mistake inline (find the better move yourself) | v1 |
| Review as White / Black / both | MVP |
| Opening name + the move where you left theory | v1 |
| Phase accuracy (opening / middlegame / endgame) | v1 |
| Clock graph: time per move, flags blunders under time pressure | v1 |
| Motif tags on mistakes ("allowed fork", "missed mate in 2") | v1 |
| Estimated performance rating for the game | v2 |

### 3.3 Insights + plan
| Feature | Priority |
|---|---|
| Weakness profile over last N games (motifs, phases, time, openings, conversion) | v1 |
| Weekly plan: top 3 focus areas with concrete daily tasks | v1 |
| Today dashboard: next action, "continue where you left off", new-game alerts | v1 |
| Progress page: trends per focus area, accuracy over time | v1 |

### 3.4 Training
| Feature | Priority |
|---|---|
| My Mistakes deck (SRS, from your games) | v1 |
| Theme puzzles (Lichess DB, filtered by motif + rating) | v1 |
| Puzzle rating (simple Elo/Glicko-lite) | v1 |
| New tactics: "Learn" mode for motifs you rarely see (short explanation + easy puzzles, then ramp up) | M12 |
| Opening trainer: your repertoire tree from your games, drill your lines, SRS on deviations | v2 |
| Endgame trainer: curated key positions, play vs Stockfish, checked against the tablebase | v2 |
| Play it out vs Stockfish from any position (limited strength option) | v2 |

---

## 4. Architecture + folder map (where to put what)

### 4.1 Layers
```
Features (SwiftUI Views + @Observable ViewModels)
      │ calls
Services (network clients, import, background analysis queue, puzzle store)
      │ uses
Core (pure Swift logic: chess helpers, engine, analysis, tactics, coach text, plan)
      │ reads/writes
Data (SwiftData models + Codable blobs)
```
Core has no SwiftUI imports, so it's easy to unit test.

### 4.2 Repo + Xcode folder tree
```
CChessPall                         ← git repo root
├─ PROJECT_CONTEXT.md               ← this file
├─ README.md                        ← setup steps (Stockfish download, puzzle DB build)
├─ .gitignore
├─ Art/                             ← source SVGs for the piece sets, app icon 1024 px, preview sheet
├─ Scripts/
│  └─ build_puzzle_db.py            ← one-time: Lichess puzzle CSV → puzzles.sqlite
├─ CChessPallxcodeproj
├─ CChessPall
│  ├─ App/
│  │  ├─ CChessPallpp.swift        ← @main, ModelContainer, inject services
│  │  ├─ AppEnvironment.swift       ← holds shared services (engine, clients, stores)
│  │  └─ RootView.swift             ← NavigationSplitView + sidebar
│  ├─ Features/
│  │  ├─ Today/        TodayView, TodayFocusCard, TodayGamesCard (read InsightsStore)
│  │  ├─ Games/        GamesListView, GamesListViewModel, ImportSheet (paste PGN in M1; usernames in M2)
│  │  ├─ Review/       ReviewView, ReviewViewModel (+Players, +Coach), ReviewCoachPanel, PlayOutView/ViewModel, MoveListView, EvalGraphView,
│  │  │                KeyMomentsView, ClockGraphView, ReviewSummaryView
│  │  ├─ Endgames/     EndgameHomeView, EndgameView, EndgameViewModel (opened from Train)
│  │  ├─ Learn/        LearnHomeView, LessonView, LearnCard (opened from Train)
│  │  ├─ Openings/     OpeningsView, OpeningsViewModel, OpeningDrillView, OpeningDrillViewModel (opened from Train)
│  │  ├─ Train/        TrainHomeView, PuzzleView, PuzzleViewModel, SessionView, SessionViewModel, MistakeDeckView, MistakeDeckViewModel,
│  │  │                MistakeDeckView, OpeningTrainerView (v2), EndgameTrainerView (v2)
│  │  ├─ Progress/     ProgressPageView, PlanFocusCard, WeaknessChartView
│  │  └─ Settings/     SettingsView, AppearanceSettingsView, BackupSettingsView (+BackupDocument)
│  ├─ UI/                            ← reusable components; Appearance.swift (PieceSet, AppStyle palette, Color(hex:), appCard/appPrimaryButton/appSecondaryButton/appPage/appStyleRoot, Chunky/RaisedButtonStyle), Components.swift (ActivityRings, RingLegendRow, StatTile, IconTile, BarView, ChipButtonStyle, ScreenTitle, FlowLayout), PlayerBar, CoachBubble, TrendBadge
│  │  ├─ Board/        BoardView, PieceView, PieceLayer, ArrowOverlay, SquareHighlights, BoardTheme
│  │  ├─ EvalBar.swift
│  │  ├─ ClassificationBadge.swift
│  │  └─ CoachBubble.swift
│  ├─ Core/
│  │  ├─ Chess/        PGNLoader, LoadedGame, LineBuilder, ClockParser, Material, AttackMap, SEE, PositionHash
│  │  ├─ Engine/       UCIEngine (actor), UCIParser, EngineScore, EngineLine
│  │  ├─ Analysis/     GameAnalyzer, WinProbability, Accuracy, MoveClassifier,
│  │  │                PhaseDetector, ClockAnalyzer, KeyMoments, BookDetector, MoveClass, MoveLabeler, BrilliantDetector, PerformanceEstimate, GameSummary
│  │  ├─ Tactics/      Motif (enum), MotifDetector (protocol), HangingPieceDetector,
│  │  │                ForkDetector, PinDetector, SkewerDetector, DiscoveredAttackDetector,
│  │  │                MateDetector, BackRankDetector, TacticTagger
│  │  ├─ Coach/        MoveFacts, TemplateExplainer
│  │  ├─ Endgames/     Endgame (+EndgameOutcome)
│  │  ├─ Training/     Puzzle (+PuzzleChecker), PuzzleRating, Lesson
│  │  ├─ Openings/     Repertoire (+RepertoireGame/Node/Move/Problem), OpeningAdvisor (+OpeningCandidate), RepertoirePaths
│  │  └─ Plan/         GameInput (+GameJump), GameDigest, FocusArea, WeaknessProfile, PlanBuilder, SessionBuilder (+SessionStep), SpacedRepetition (+SRSState)
│  ├─ Services/                       (TablebaseClient.swift ← tablebase.lichess.ovh, cached; Backup/ BackupFile + BackupService)
│  │  ├─ ChessComClient.swift
│  │  ├─ LichessClient.swift
│  │  ├─ TablebaseClient.swift
│  │  ├─ ImportService.swift        ← fetch → parse → dedupe → save
│  │  ├─ GameSync.swift             ← automatic sync (launch, 15 min, app focus) → AnalysisQueue
│  │  ├─ AnalysisQueue.swift        ← background analysis, newest games first
│  │  ├─ MistakeDeck.swift          ← cards from your errors (sync) + due queries
│  │  ├─ PositionEvaluator.swift    ← cached Stockfish evals for the opening builder
│  │  ├─ SoundPlayer.swift          ← move/capture/error/success sounds
│  │  ├─ InsightsStore.swift        ← profile (built off main thread) + weekly TrainingPlan; shared by Today/Progress
│  │  ├─ PuzzleStore.swift          ← read-only SQLite queries
│  │  └─ KeychainStore.swift        ← Lichess token
│  ├─ Data/
│  │  ├─ GameRecord.swift
│  │  ├─ GameRecord+Analysis.swift  ← savedAnalysis / store(_:)
│  │  ├─ GameAnalysis.swift         ← Codable, stored as Data blob in GameRecord
│  │  ├─ MistakeCard.swift
│  │  ├─ PuzzleAttempt.swift
│  │  ├─ TrainingPlan.swift
│  │  └─ SessionLog.swift
│  └─ Resources/
│     ├─ Assets.xcassets            ← Pieces/<set>_<wN> PNGs (128/256 px), app icon (Assets.xcassets is at the app folder root)
│     ├─ Sounds/                    ← Lichess standard Move/Capture/Error/Confirmation.mp3
│     ├─ openings.tsv               ← lichess-org/chess-openings (CC0) merged a–e files
│     └─ endgames.json              ← curated endgame positions (v2)
│     (stockfish binary added via Copy Files phase, gitignored. See §11)
└─ CChessPallests/
   ├─ AccuracyTests.swift
   ├─ MoveClassifierTests.swift
   ├─ MotifDetectorTests.swift      ← FEN fixtures (use Lichess puzzles with known themes)
   ├─ PGNLoaderTests.swift
   └─ Fixtures/                     ← sample PGNs from both sites
```

### 4.3 Data models (SwiftData)
```swift
@Model final class GameRecord {
    @Attribute(.unique) var id: String      // "chesscom:123456" / "lichess:abcd1234"
    var source: String                      // chesscom | lichess | pgn
    var pgn: String
    var white: String; var black: String
    var myColor: String                     // white | black
    var result: String                      // 1-0, 0-1, 1/2-1/2
    var timeControl: String                 // "300+2"
    var rated: Bool; var myRating: Int?; var oppRating: Int?   // added in M2
    var timeClass: String                   // bullet/blitz/rapid/daily/classical
    var playedAt: Date
    var openingName: String?
    var analysisStatus: String              // none | queued | done | failed
    var analysisData: Data?                 // encoded GameAnalysis
    var myAccuracy: Double?; var oppAccuracy: Double?
}

struct GameAnalysis: Codable {              // per-ply results
    var plies: [PlyAnalysis]
    var phaseStartPlies: [Int]              // [middlegameStart, endgameStart]
}
struct PlyAnalysis: Codable {
    var fenBefore: String
    var playedUCI: String; var playedSAN: String
    var bestUCI: String; var bestLineSAN: [String]
    var evalBefore: EngineScore; var evalAfter: EngineScore   // White POV
    var secondBestEval: EngineScore?        // MultiPV 2, used for "Great"/only-move
    var winBefore: Double; var winAfter: Double              // mover POV, 0–100
    var classification: MoveClass
    var motifs: [MotifTag]                  // e.g. .allowed(.fork), .missed(.mateIn(2))
    var clockAfter: Double?; var timeSpent: Double?
    var coachText: String?                  // cached explanation
}

@Model final class MistakeCard {            // SRS item
    var id: UUID; var gameID: String; var ply: Int
    var fen: String; var solutionUCI: [String]; var motifs: [String]
    var due: Date; var intervalDays: Int; var ease: Double; var reps: Int; var lapses: Int
}
@Model final class PuzzleAttempt { var puzzleID: String; var themes: [String]; var solved: Bool; var firstTry: Bool; var seconds: Double; var date: Date }
@Model final class TrainingPlan  { var weekStart: Date; var focusData: Data /* [FocusArea] */; var createdAt: Date }
@Model final class SessionLog    { var date: Date; var minutes: Int; var itemsData: Data; var completed: Bool }
```
Settings (usernames, depth, threads, board theme) go in `@AppStorage`. The Lichess token goes in the Keychain.

---

## 5. Data sources + APIs

### 5.1 Chess.com (no key)
- `GET https://api.chess.com/pub/player/{user}/games/archives` returns a list of monthly archive URLs.
- `GET {archive URL}` returns that month's games as JSON: `pgn`, `time_class`, `time_control`, `rated`, `white/black {username, rating, result}`, `end_time`, and `accuracies` if the game was reviewed on the site.
- The PGN has clock comments on every move: `{[%clk 0:04:58.3]}`.
- Rules: send requests **one at a time** with a `User-Agent` that includes your contact email. Back off on HTTP 429. **Cache:** past months never change, so after the first import only re-fetch the current month and any new ones.

### 5.2 Lichess games
- `GET https://lichess.org/api/games/user/{user}?since={ms}&clocks=true&evals=true&opening=true&accuracy=true&division=true&pgnInJson=true&perfType=bullet,blitz,rapid,classical,correspondence` with header `Accept: application/x-ndjson`.
- It streams one JSON game per line. Read it with `URLSession.bytes(for:)` then `.lines`.
- `division=true` gives Lichess's phase split for free. `evals` and `accuracy` only exist if the game was analyzed on Lichess. You re-analyze locally anyway, so use them only as a fallback.
- Incremental sync: `since = last imported game time + 1`.
- Optional personal API token (Settings) for higher rate limits. It's **required** for the opening explorer (§5.4).

### 5.3 Puzzles
**Primary: the Lichess puzzle database (CC0, free, offline).**
- Download `lichess_db_puzzle.csv.zst` from database.lichess.org (6M+ puzzles).
- Columns: `PuzzleId,FEN,Moves,Rating,RatingDeviation,Popularity,NbPlays,Themes,GameUrl,OpeningTags,DailyDate`
- ⚠️ **Gotcha:** `FEN` is the position *before* the opponent's move. Apply `Moves[0]` first and show the user that position. The solution is `Moves[1...]`, alternating you and the opponent.
- `Scripts/build_puzzle_db.py` (one-time, run on your Mac):
  1. `brew install zstd && zstd -d lichess_db_puzzle.csv.zst`
  2. Filter for quality and size, e.g. `Popularity >= 80`, `NbPlays >= 300`, `RatingDeviation <= 100`.
  3. Write `puzzles(id, fen, moves, rating, popularity, themes)` + `puzzle_theme(puzzle_id, theme)` with index `(theme, rating)`.
  4. Output to `~/Library/Application Support/ChChessPalluzzles.sqlite` (gitignored).
- Query: `SELECT … JOIN puzzle_theme WHERE theme=? AND rating BETWEEN ? AND ? ORDER BY random() LIMIT 10`. Exclude IDs already solved.
- SQLite access: `import SQLite3` (built into macOS, no dependency) with a tiny wrapper, or add GRDB.swift if you want something nicer.

**Secondary: the Lichess puzzle API (online, no DB needed).**
- `GET /api/puzzle/daily`, `GET /api/puzzle/next`, `GET /api/puzzle/batch/{angle}`, where angle is a theme like `fork`.
- `/api/puzzle/dashboard/{days}` needs a token with `puzzle:read`. Only useful if you also solve puzzles on Lichess.

**Your own puzzles:** every Mistake/Blunder/Miss in your games becomes a `MistakeCard`. This is the "custom training problems" piece, and it's usually the best training material you'll have.

**Theme keys to map motifs to** (Lichess names): `hangingPiece, fork, pin, skewer, discoveredAttack, doubleCheck, mateIn1…mateIn5, backRankMate, smotheredMate, trappedPiece, deflection, attraction, clearance, interference, intermezzo, xRayAttack, sacrifice, quietMove, defensiveMove, promotion, advancedPawn, exposedKing, kingsideAttack, attackingF2F7, capturingDefender`. Endgame types: `rookEndgame, pawnEndgame, bishopEndgame, knightEndgame, queenEndgame, queenRookEndgame`. Phases: `opening, middlegame, endgame`.

### 5.4 Openings
- **Bundle** `lichess-org/chess-openings` TSVs (ECO, name, PGN; CC0). Use them to name openings and detect "Book" moves offline.
- **Optional:** Lichess opening explorer (`explorer.lichess.ovh`, masters + lichess DB). It now **requires an auth token** and has had outages, so treat it as a nice-to-have and never block on it.
- Your repertoire = a tree of the positions from your own games (by position hash), with frequency and score per move.

### 5.5 Endgames
- Lichess tablebase: `GET https://tablebase.lichess.ovh/standard?fen={FEN}` (≤7 pieces) returns win/draw/loss and the best moves. Use it in the endgame trainer and to judge endgame mistakes exactly.

### 5.6 Stockfish
- Stockfish 19 (Sept 2026). The macOS download from stockfishchess.org is a universal binary that auto-detects CPU features.
- License is GPLv3. That's fine for personal use. If you ever share the app, include the license and a link to the source.

---

## 6. Analysis engine

### 6.1 Running Stockfish (UCI over pipes)
**Recommended: run the official binary with `Process`.** The app is not sandboxed, so this is simple, and you can upgrade Stockfish by swapping a file.
- Xcode: Build Phases → **Copy Files** → Destination **Executables** → add `stockfish` → check **Code Sign On Copy**.
- Find it at runtime with `Bundle.main.url(forAuxiliaryExecutable: "stockfish")`.

**Alternative:** the `chesskit-engine` Swift package. It wraps Stockfish/Lc0 as a library with an async/await API (v0.7.0). You must add the NNUE network files to the app bundle yourself, and it can lag behind new Stockfish releases.

**UCI conversation:**
```
→ uci                         ← id … / uciok
→ setoption name Threads value 6      (≈ performance cores)
→ setoption name Hash value 256
→ setoption name MultiPV value 2      (need 2nd-best line for Great/only-move)
→ isready                     ← readyok
→ ucinewgame
→ position fen <FEN>
→ go depth 18                 ← info depth 18 multipv 1 score cp 34 … pv e2e4 e7e5 …
                              ← bestmove e2e4
```

**Engine API to build:**
```swift
enum EngineScore: Codable { case cp(Int), mate(Int) }       // store White POV
struct EngineLine { let multipv: Int; let score: EngineScore; let pv: [String] }

actor UCIEngine {
    func start() async throws
    func analyze(fen: String, depth: Int, multiPV: Int) async throws -> [EngineLine]
    func stop() async
    func shutdown() async
}
```
- ⚠️ Stockfish reports scores **from the side to move**. Flip to White POV when Black is to move.
- Read stdout with `FileHandle.bytes.lines`. Parse the last `info … multipv N` line per N before `bestmove`.

**Speed budget (estimates, tune on your Mac):**
- Pass 1: every position at about depth 16–18 / 200 ms. A 40-move game is ~80 positions, so roughly 15–30 s per game.
- Pass 2: re-check candidate mistakes and key moments at depth 22+.
- Cache results by FEN, since opening positions repeat across games.
- `AnalysisQueue` analyzes newest games first in the background. Default cap is the last 100 games, with "analyze older" as an opt-in.

### 6.2 Win% and accuracy (Lichess formulas)
```
Win%(cp)      = 50 + 50 * (2 / (1 + exp(-0.00368208 * cp)) - 1)      // cp from mover POV
MoveAccuracy  = 103.1668 * exp(-0.04354 * (winBefore - winAfter)) - 3.1669   // clamp 0…100
```
- Mate scores: convert to a big cp (e.g. ±(1000 − 10·plies)) before the formula, or treat them as Win% 100/0.
- Game accuracy, v1: average of the move accuracies. v2: copy Lichess's method (a volatility-weighted mean blended with a harmonic mean; see `AccuracyPercent` in the lila repo).
- Sanity check: a move that drops Win% by 10 points ≈ 64% accuracy; by 20 points ≈ 40%.

### 6.3 Move classification
Expected-points loss = `(winBefore − winAfter) / 100`, from the mover's POV.

| Label | EP lost |
|---|---|
| Best | played = engine top move (≈0.00) |
| Excellent | ≤ 0.02 |
| Good | ≤ 0.05 |
| Inaccuracy | ≤ 0.10 |
| Mistake | ≤ 0.20 |
| Blunder | > 0.20 |

These thresholds match Chess.com's published table. Chess.com also scales expected points by player rating. This app uses Lichess's rating-free curve, so labels will sometimes differ from Chess.com. That's expected; aim for useful, not identical.

**Special labels (checked in this order):**
1. **Forced:** only one legal move. Skip grading.
2. **Book:** the move sequence is still inside a known opening line (TSV, or explorer masters count ≥ N if you have a token).
3. **Brilliant (v2):** played move is Best/Excellent, **and** it sacrifices material (a piece worth ≥3 left where SEE < 0 for you), **and** you weren't already winning (EP before < 0.90), **and** you aren't worse after.
4. **Great:** played move = best, **and** it's the only good move (best EP − 2nd-best EP ≥ 0.10), **or** it changes the outcome band (losing → equal, equal → winning).
5. **Miss:** the opponent's previous move was a Mistake/Blunder (it opened up ≥ 0.10 EP for you), **and** your move lost ≥ 0.10 of that opportunity, giving most of it back.
6. Otherwise use the EP table.

- When already winning or lost (EP > 0.97 or < 0.03), don't call a move a Mistake unless it changes the outcome band. That avoids "blunders" while up a queen.
- **Key moments** = plies with the largest |Δ Win%|, plus every Miss, Blunder and Great.

### 6.4 Tactic / motif detection (the "why")
For each Inaccuracy/Mistake/Blunder/Miss, run detectors on two lines:
- **(A) The best line:** what you *missed* → `.missed(.fork)`, `.missed(.mateIn(2))`, `.missed(.freePiece(.rook))`
- **(B) The opponent's best reply to your move:** what you *allowed* → `.allowed(.fork)`, `.hung(.knight)`, `.allowed(.backRankMate)`

**Building blocks (Core/Chess):** piece values (P1 N3 B3 R5 Q9), attack map (attackers/defenders per square), ray casting for sliders, **SEE** (static exchange evaluation).

| Detector | Rule of thumb |
|---|---|
| Hanging piece | After the move, one of your pieces is attacked and SEE < 0 for you. "Missed free piece" = best move is a capture with SEE > 0 that you didn't play. |
| Fork | The moving piece attacks ≥ 2 enemy targets that are each undefended or worth more than it (king counts). |
| Pin | A slider attacks piece A with a more valuable piece (or the king = absolute pin) behind it on the same ray. |
| Skewer | Like a pin, but the more valuable piece is in front and must move, exposing the one behind. |
| Discovered attack/check | The moved piece unblocks a friendly slider's ray onto a valuable target or the king. |
| Missed mate | Engine had mate-in-N for you before the move, and after it there is no mate (or a much longer one). Label mateIn1/2/3. |
| Back-rank | The mating line ends with the king on its back rank, boxed in by its own pawns. |
| Trapped piece, overloaded defender, deflection, intermezzo | v2 |

- **Reference:** read the `lichess-puzzler` tagger (`cook.py`, AGPL) to see how Lichess defines each theme. Re-implement the *ideas* in Swift; don't copy the code.
- **Free test data:** Lichess puzzles already have theme tags. Use 20–50 puzzles per theme as unit-test fixtures for each detector.

### 6.5 Clock analysis
- Parse `[%clk h:mm:ss(.s)]` after each move, and the increment from the `TimeControl` tag (`"300+2"`).
- `timeSpent = previousClock − clockAfter + increment`
- Metrics:
  - % of moves played with < 10% of the starting time
  - blunder rate in time trouble vs normal
  - **fast blunders** (< 2 s and a Blunder means impulsive)
  - **long-think mistakes**
  - losses on time
- Feeds the "Time management" weakness in the plan.

### 6.6 Phases
- Lichess games: use `division` from the API.
- Chess.com/PGN games: approximate Lichess's divider. The middlegame starts when ≤ 10 minor + major pieces remain (or after leaving book). The endgame starts at ≤ 6 minor + major pieces.

---

## 7. Coach text (Stockfish facts → sentence)

**Pipeline:** `GameAnalyzer` + `TacticTagger` → `MoveFacts` → `TemplateExplainer` → coach text (built when a move is opened)

```swift
struct MoveFacts: Codable {
    let actor: String            // "You" / "They" (opponent)
    let moveSAN: String
    let label: MoveClass
    let bestSAN: String
    let bestLineSAN: [String]    // 3–5 plies
    let winBefore: Double, winAfter: Double
    let motifs: [MotifTag]       // with piece names + squares
    let materialSwing: Int?      // pawns won/lost in best line vs played line
    let phase: String
    let secondsLeft: Double?
}
```

**`TemplateExplainer` (instant, deterministic).** About 30 templates keyed by (label, top motif) cover most cases. Examples:
- Miss + missed free rook → "{Actor} missed a free rook. {best} wins it."
- Blunder + allowed fork → "{move} lets {reply} fork your {piece1} and {piece2}."
- Missed mate → "{best} was mate in {n}."
- Blunder + low clock → add "…with only {s}s left."

**No LLM layer.** An on-device model (Apple Foundation Models) was planned as M8 to reword templates; dropped 2026-12-14 (small model, little gain, invents chess).

---

## 8. Plan engine + dashboard

### 8.1 Weakness profile (`WeaknessProfile`, last 50 analyzed games, recent games weighted more)
| Signal | Measure |
|---|---|
| Per motif (allowed / missed) | occurrences per 100 of your moves + avg EP lost |
| Hanging pieces | rate per game |
| Missed mates | count |
| Phase accuracy | opening / middlegame / endgame vs your overall |
| Time management | % games with a time-trouble blunder, fast-blunder rate, time losses |
| Openings | score % and avg eval at move 12, per opening per color |
| Conversion | games where you reached Win% ≥ 80 but didn't win |
| Endgames | accuracy by endgame type reached |

**Impact score** = frequency × average EP lost. The top 3 become this week's **focus areas**.

### 8.2 Weekly plan (`PlanBuilder`)
Each focus area maps to concrete tasks:
| Focus type | Daily/weekly task |
|---|---|
| Tactic motif (e.g. forks) | 10 Lichess puzzles of that theme at your puzzle rating −100…+100, plus due mistake cards with that tag |
| Hanging pieces | `hangingPiece` puzzles + "blunder check" reminder + mistake cards |
| Opening | Drill your line 2×/week (v2), plus review the 3 worst games in that opening |
| Endgame | 3×/week endgame drill (v2) or endgame-theme puzzles (v1) |
| Time management | Review fast blunders; suggest a longer time control for a week |
| Conversion | "Play it out" from your winning-but-drawn positions (v2) |

The plan regenerates weekly, or after 10 new analyzed games. The Progress page shows each focus area's rate before vs now.

### 8.3 Session builder (15 / 30 / 45 min)
1. **Warm-up:** due mistake cards (max 5)
2. **Main:** focus puzzles (theme puzzles for focus #1, then #2)
3. **Finish:** one drill or one key-moment review from a recent loss

Each step saves progress, which powers "Continue where you left off."

### 8.4 Spaced repetition (simplified SM-2)
- Solved first try, fast → interval × ease (ease +0.1). Solved slowly or with a hint → interval × 1.2. Failed → interval = 1 day, ease −0.2 (min 1.3).
- Starting intervals: 1 → 3 → 7 → 14 → 30 days.

### 8.5 Dashboard ("Today") logic, top to bottom
1. **Primary card:** "Start today's session (20 min)", or "Continue: Forks 6/10".
2. **New games card:** "3 new games reviewed · 1 blunder worth seeing" → opens straight to that key moment.
3. **Focus chips:** the 3 focus areas with trend arrows (↑ improving).
4. **Small stats:** streak, minutes this week, puzzle rating.

Nothing else goes on this screen.

---

## 9. UI and look

### 9.1 Layout
- **Root:** `NavigationSplitView`. Sidebar is Today, Games, Train, Progress, Settings.
- **Review screen:**
```
┌───────────────────────────────────────────────┬──────────────────────────┐
│ ▌                                             │ [icon] f3 is a Miss  -4.6│ ← CoachBubble
│ ▌ eval        BOARD (square, resizable)       │ They missed a free rook. │
│ ▌ bar                                         │ [Show moves] [Best] [Retry]
│ ▌                                             ├──────────────────────────┤
│                                               │ Move list w/ badges      │
│                                               │ 12. Nf3 ✓   Bxe1 ✕ …     │
├───────────────────────────────────────────────┤──────────────────────────┤
│ Eval graph (click to jump; dots on mistakes)  │ Summary: accuracy, counts│
└───────────────────────────────────────────────┴──────────────────────────┘
```
- **Keyboard:** ←/→ move · ↑/↓ previous/next key moment · Space plays the best line · F flips · R retries.

### 9.2 Visual style
- Native macOS: system materials, SF Pro for text, SF Mono for moves/evals. Dark mode first.
- Label colors (own icons built from SF Symbols; don't copy Chess.com's icon assets):
  Brilliant teal · Great blue · Best green · Excellent light-green · Good gray-green · Book tan · Inaccuracy yellow · Mistake orange · Miss coral · Blunder red.
- **Board:** custom SwiftUI (8×8 `Grid` or `Canvas`). Needs last-move highlight, legal-move dots, drag and click-to-move, an arrow overlay (best = green, played = colored by label) and smooth piece animation.
- **Pieces:** use a free piece set and check its license. Lichess's "cburnett" set is CC BY-SA, so credit the author in About.

### 9.3 Where to look for reference
- Chess.com Game Review: coach bubble, label summary, eval graph.
- Lichess analysis board: clean move list, keyboard navigation, explorer panel.
- Aimchess: insights → plan style.
- Chessable: spaced-repetition flow for openings.
- En Croissant: open-source desktop chess GUI, good layout ideas.

---

## 10. Build roadmap

Each milestone ends with something you can run.

- [x] **M0 Setup:** Xcode project (§11), git repo, folder groups, this file committed.
- [x] **M1 Board + PGN viewer:** add the ChessKit package, `BoardView`, move list, paste PGN, step through moves, flip.
- [x] **M2 Import:** `ChessComClient`, `LichessClient`, `ImportService`, SwiftData models, games list with filters, dedupe, incremental sync.
- [x] **M3 Engine + review core:** [M3a ✓] Stockfish found (app bundle, else Homebrew), UCIEngine + UCIParser + EngineScore/EngineLine, Settings test button. [M3b ✓] GameAnalyzer, Win%, accuracy, EP labels, Analyze button + badges. [M3c ✓] eval bar, eval graph, arrows, Show Line (Space), AnalysisQueue (newest 100). `UCIEngine`, `GameAnalyzer` (pass 1), Win%, accuracy, EP table labels, eval bar + graph, best-move arrow, Show best/Show moves, `AnalysisQueue`.
  _Done when:_ a 40-move blitz game analyzes in < 40 s and the labels look sensible.
- [x] **M4 Review polish:** [M4a ✓ clarity: labeled arrows, label-colored highlight, line banner, sliding pieces; Book/Great/Miss; key moments ↑↓] [M4b ✓ phases, clock graph, summary tab, template coach text] [M4c ✓ Retry with clickable board] + CLARITY: one labeled arrow at a time, played-move arrow next to 'better' arrow, clear line-mode banner, piece animation. Forced/Book/Great/Miss, key moments, phases, clock parsing + clock graph, summary panel, `TemplateExplainer` coach bubble, Retry.
- [x] **M5 Tactics:** [M5a ✓ AttackMap + SEE] [M5b ✓ hanging/fork/pin/skewer/discovered detectors + TacticTagger + tags in coach bubble] [M5c ✓ mate/back-rank, tags in coach text; puzzle-fixture accuracy test moved to M7] attack map, SEE, detectors (hanging, fork, pin, skewer, discovered, mate, back-rank), `TacticTagger`, unit tests from puzzle fixtures (≥ 90% match on fixtures).
- [x] **M6 Insights + plan + dashboard:** `WeaknessProfile`, `PlanBuilder`, Today screen, Progress page.
- [x] **M7 Training:** [M7a ✓ puzzle DB script, PuzzleStore, PuzzleView, puzzle rating, Train tab] [M7b ✓ MistakeCard deck + SRS, SessionBuilder, Today session, detector accuracy test] puzzle DB script + `PuzzleStore`, detector accuracy test vs puzzle themes (≥ 90%, moved from M5), `PuzzleView` (with the first-move gotcha), MistakeCard deck + SRS, `SessionBuilder`, puzzle rating.
- [x] **M7c Board feel + look:** drag-and-drop pieces (click-to-move still works) on every interactive board (Retry, puzzles, later trainers); move / capture / check / wrong-move sounds with a mute toggle in Settings; real piece images (Staunty default + cburnett/Merida/California picker, credited in Settings) instead of Unicode glyphs; board color themes; app icon; visual pass on Today, Review and Train (spacing, cards, typography).
- [x] **M9 Opening trainer (v2):** [M9a ✓ repertoire builder: your games + theory (openings.tsv next moves) + live Stockfish per position; pick/suggest/auto-fill your move in each position (RepertoireChoice); explore any move on the board; habits to fix] [M9b ✓ drill your chosen repertoire lines (opponent replies from your games + theory) with SRS on positions you get wrong, hooks in sessions] repertoire tree, drill mode, book-exit stats, optional explorer with token (skipped for now: needs a Lichess token).
- [x] **M10 Endgame trainer (v2):** 12 curated positions in `endgames.json` (basic mates, opposition/key squares/square rule/rook pawn, Lucena, Philidor, Q vs pawn, wrong bishop), checked with Stockfish 19 before bundling; play vs perfect tablebase defence; your moves checked by the tablebase (Stockfish fallback); progress + mastery per position.
- [x] **M11 Interface overhaul:** ✓ built 2026-12-16 from the approved mockups (claude.ai design canvas 'ChessPall redesign mockups'): palette + components, logo sidebar, Today, Train, Progress, Game review. a full design pass over every screen once they all exist (Today, Games, Review, Train, Progress, opening + endgame trainers, Settings): layout, navigation, typography, motion, board framing, empty states, onboarding. ⚠️ **Before starting, Claude asks Usman design questions** (references he likes, what feels off today, density, colors, which screens matter most) and shows mockups before building.
- [x] **M12 Extras:** Brilliant, play-it-out vs limited Stockfish, estimated game rating, "Learn" mode for new tactics, JSON backup export/import, trainer screens in the M11 look.

---

## 11. Xcode, GitHub and the unnotarized app

### 11.1 Create the project
1. Xcode → New Project → **macOS → App**. Interface: SwiftUI · Language: Swift · Storage: **SwiftData** · Testing: Swift Testing.
2. Target → General → **Minimum Deployments: macOS 26.0**.
3. Target → Signing & Capabilities:
   - Signing Certificate: **Sign to Run Locally** (no paid developer account needed).
   - **Remove the "App Sandbox" capability** with the trash icon. That lets the app launch Stockfish and write files freely, and it's fine for a personal app.
   - Hardened Runtime is only needed for notarization, so you can leave it off.
4. File → Add Package Dependencies → `chesskit-swift`. Recent versions are published under `github.com/chesskit-studio/chesskit-swift`; older links use `chesskit-app`, and GitHub redirects. Pin "Up to Next Minor".
   - Check that its PGN parser keeps move comments. If it doesn't, pull out `[%clk]` with a regex in `ClockParser` before parsing.
5. Create the folder groups from §4.2. Use real folders: in Xcode 16+, "New Folder" creates synced folders.
6. **Stockfish:** download the macOS build from stockfishchess.org/download and rename it to `stockfish`. Put it in `CheChessPallsources/Engine/` (gitignored), then add the Copy Files phase from §6.1. Run `chmod +x` on it if needed.

### 11.2 Git / GitHub
- Make the repo **private** on GitHub and commit after each working step. Tag milestones (`v0.1-M1`, …).
- GitHub is for **code**. Your games and progress live in `~/Library/Application Support/ChessPall/`. For backups, use Settings → Backup (JSON) or Time Machine.
- `.gitignore`:
```
# Xcode
DerivedData/
build/
*.xcuserstate
xcuserdata/
*.xcscmblueprint
.DS_Store
# Big/private files
CheChessPallsources/Engine/stockfish
*.sqlite
*.csv
*.zst
Secrets.xcconfig
```
- README must say: (1) download Stockfish to `Resources/Engine/stockfish`, (2) run `Scripts/build_puzzle_db.py`, (3) build and run.

### 11.3 Running it without notarization
- **On your own Mac:** Run from Xcode, or Product → Archive → Distribute App → **Copy App** and move it to /Applications. Builds made locally don't carry the quarantine flag, so they open normally.
- **On another Mac** (AirDrop or download adds quarantine): on macOS 15+ the Control-click → Open bypass is gone. Open it once, then go to **System Settings → Privacy & Security → Open Anyway**.
  - Or run `xattr -dr com.apple.quarantine /Applications/CheChessPallp`.

---

## 12. Risks, open decisions, status

### 12.1 Risks and mitigations
| Risk | Mitigation |
|---|---|
| Chess.com 429 rate limits | Serial requests, backoff, month caching |
| Lichess explorer needs a token, had outages | Optional only; bundled opening TSV is the fallback |
| Big imports take hours to analyze | Background queue, newest first, default cap of 100 games |
| Labels differ from Chess.com | Expected (different expected-points model); tune thresholds with your own games |
| Motif false positives | Unit tests on Lichess puzzle fixtures; show a motif only when confident |
| Licenses | Stockfish GPLv3, puzzles + openings CC0, piece set check, lichess-puzzler AGPL (ideas only) |

### 12.2 Open decisions (fill in)
- [ ] App name
- [x] Default analysis depth/time: depth 18 + movetime 250 ms, MultiPV 2
- [x] Which time classes count toward the weakness profile: all except bullet by default (Settings toggle)
- [x] Puzzle DB filter thresholds: Popularity ≥ 85, NbPlays ≥ 500, RatingDeviation ≤ 90 (constants at the top of the script)
- [x] Play-vs-bot: only as "Play from here" from a review position (M12), no full games

### 12.3 Decisions made
| Date | Decision | Why |
|---|---|---|
| 2026-12-12 | macOS 26+, no sandbox, Stockfish via Process | FM needs 26; simplest engine integration |
| 2026-12-12 | LLM only rewords engine/code facts | Accuracy; small on-device model |
| 2026-12-12 | Lichess puzzle DB (local SQLite) as main puzzle source | Free, offline, theme-tagged, CC0 |
| 2026-12-13 | App named ChessPall | — |
| 2026-12-13 | Stockfish setup moved M0 → M3 | Not needed until engine work |
| 2026-12-13 | Template SwiftData Item removed; ModelContainer returns in M2 | Clean start |
| 2026-12-13 | SwiftData store at ~/Library/Application Support/ChessPall/ChessPall.store | Outside repo, app-specific |
| 2026-12-13 | GameRecord gains rated, myRating, oppRating | Rated filter + rating context for plan |
| 2026-12-13 | Lichess token + KeychainStore deferred to v1 | Not needed for public game export |
| 2026-12-13 | Stockfish from Homebrew (/opt/homebrew/bin) unless a bundled binary exists | Simpler than Copy Files phase; bundle later if sharing |
| 2026-12-13 | M3 split into M3a (engine), M3b (analysis + labels), M3c (UI + queue) | Smaller steps |
| 2026-12-13 | AppEnvironment holds the single UCIEngine, injected via .environment | Hard rule 2 |
| 2026-12-13 | Pass 1: go depth 18 movetime 250 (whichever first), MultiPV 2 → ~0.17 s/position | Depth 16 alone took 129 s; capped is ~14 s per 40-move game |
| 2026-12-13 | PlyAnalysis stores bestLineUCI + bestSAN; full SAN line built in M3c | SAN conversion needs board stepping |
| 2026-12-13 | GameAnalysis.version; stale versions are ignored and re-analyzed | Safe to change formulas |
| 2026-12-13 | AnalysisQueue on mainContext; status none/running/done/failed; 'running' reset at launch | Survives quits mid-analysis |
| 2026-12-13 | Arrows: green = should-have-played on errors, blue = next best (B), orange = engine line (Space) | Progressive disclosure |
| 2026-12-13 | LineBuilder stops at promotions (fixed in M7a) | Board promotion API not wired yet |
| 2026-12-13 | Opening book = lichess-org/chess-openings TSVs merged by Scripts/fetch_openings.sh into Resources/openings.tsv (committed, CC0); parsed in background at launch | Offline Book labels + opening names |
| 2026-12-13 | MoveLabeler recomputes all labels from stored evals; GameAnalysis v2; old versions relabeled on open (no engine rerun) | Label changes are cheap |
| 2026-12-13 | Great = played best, best−2nd ≥ 10 Win%, 10 < Win% < 90, not a simple recapture | Avoid trivial 'only moves' |
| 2026-12-13 | Miss = opponent's previous move was an error that gave ≥ 10 Win%, and this move lost ≥ 10 and gave back over half | Matches Chess.com intent |
| 2026-12-13 | Key moments = Mistake/Blunder/Miss/Great/Brilliant + 3 biggest swings ≥ 10 Win% | ↑/↓ navigation |
| 2026-12-13 | Phases: middlegame at ≤10 minor+major or back rank < 4 pieces; endgame at ≤6; stored in GameAnalysis v3 | Approximates Lichess Divider |
| 2026-12-13 | Clocks parsed from PGN [%clk] when the game opens (not stored) | Always derivable from PGN |
| 2026-12-13 | Coach text = TemplateExplainer on MoveFacts; material swing = best 6-ply line vs played + reply 5-ply line | Grounded facts only |
| 2026-12-13 | Explainer protocol deferred to M8 (FMExplainer) | Not needed with one implementation |
| 2026-12-13 | Win%: cp clamped ±1000; mate n → (21−min(10,abs n))×100 cp (Lichess) | Matches Lichess |
| 2026-12-14 | Retry: any Inaccuracy/Mistake/Miss/Blunder (both sides); click-to-move only (drag later); auto-queen | Small first step |
| 2026-12-14 | Retry judging: best/game move need no engine; others go depth 16 / 400 ms, MultiPV 2, graded with MoveClassifier vs PlyAnalysis.winBefore; Excellent/Good = solved | Hard rule 1; same thresholds as labels |
| 2026-12-14 | M5 split: M5a building blocks, M5b detectors + tagger, M5c mate/back-rank + fixtures + coach text | Smaller steps |
| 2026-12-14 | AttackMap is pseudo-legal (ignores pins/checks), own 64-square array, independent of ChessKit move gen; SEE uses king = 100 and least-valuable-attacker swap with x-rays | Simple, fast, testable |
| 2026-12-14 | Detectors are enums with static find(TacticContext) instead of a MotifDetector protocol | Avoids protocol isolation issues under default MainActor; TacticTagger calls them in order |
| 2026-12-14 | Tags: missed = detectors on the best move; allowed = detectors on the opponent's best reply (next ply's stored line). Errors only. Stored in PlyAnalysis.motifs (optional), GameAnalysis v4; old games tagged on open, no engine | Uses saved lines; cheap to change |
| 2026-12-14 | Detector rules: fork/discovered targets = king, worth more than the attacker, or undefended (never pawns); fork/pin/skewer piece must be safe (opponent SEE = 0); skewer back piece worth more than slider or undefended | Fewer false positives |
| 2026-12-14 | Mate tags from stored evals: missed = mover had mate before and not after; allowed = opponent has mate after and didn't before. Back-rank = mated on back rank, checked along it, ≥2 own pieces in front. GameAnalysis v5 | No engine rerun |
| 2026-12-14 | Coach text: first tag (mates first) becomes the reason sentence for errors; bubble lists the other tags | No duplicate lines |
| 2026-12-14 | Puzzle-fixture accuracy test moved to M7 | Needs the puzzle DB on the Mac; the dev sandbox has no Lichess access |
| 2026-12-14 | Profile = last 50 analyzed games (bullet excluded unless toggled), newest weight 1.0 → oldest 0.5; areas need ≥ 2 occurrences | §8.1 |
| 2026-12-14 | Impact unit = winning chances (Win%) lost per 100 of your moves, for every area type, so they can be ranked together. Trend = rate in newer half vs older half (±15%) | One comparable number |
| 2026-12-14 | Areas: tactic tags, time trouble (<10% clock or <2 s errors), conversion (reached 80% and didn't win), phases (only if >1.2× your overall loss rate, ≥30 moves), openings (≥3 games, score <45%) | Keeps noise out |
| 2026-12-14 | TrainingPlan is a snapshot (focus + tasks); rebuilds on a new week (Monday) or after 10 more analyzed games, or 'Rebuild now'. Live trends looked up by area key | §8.2 |
| 2026-12-14 | Until M7, Today's primary action = open the latest example of focus #1 (else latest worst move); puzzle/drill tasks shown dimmed as 'With training (M7)' | Every button works today |
| 2026-12-14 | AppNavigator (sidebar + pendingJump) lets Today/Progress open a game at a ply; InsightsStore replaces TodayViewModel; Progress page is ProgressPageView (avoids SwiftUI.ProgressView clash) | Shared state, no name clash |
| 2026-12-14 | puzzles.sqlite: puzzles(id, fen, moves, rating, popularity, themes) + puzzle_theme(puzzle_id, theme, rating) indexed (theme, rating); script streams .zst through zstd, builds to a temp file then swaps | Fast theme+rating queries, no half-built DB |
| 2026-12-14 | PuzzleStore is an actor over the SQLite3 C API (no new package); random pick near rating, window widens 100→250→500→1500; already-tried puzzle IDs excluded | Hard rule 6 |
| 2026-12-14 | Puzzle rating: Elo with K 40 (<20 tries) / 24 (<100) / 16; start 1500; solved = right first time with no hint; skip = miss. Stored as PuzzleAttempt.ratingAfter (newest row = current) | Simple, history for free |
| 2026-12-14 | Puzzle moves: exact solution move, or any mating move (Lichess rule); promotion piece taken from the solution. LineBuilder now plays promotions via BoardMoves.play(uci:) | Fixes the M3c TODO |
| 2026-12-14 | Focus area themes map 1:1 to Lichess themes except 'mate' → mateIn2 | Our motif keys already use Lichess names |
| 2026-12-14 | Added M7c (drag, sounds, piece set, visual pass) right after M7b | Board is used constantly from M7 on; glyph pieces + silent moves feel unfinished |
| 2026-12-14 | Mistake cards = your Mistake/Blunder/Miss with a best move, from the newest 100 analyzed games; key gameID#ply; synced when Today/Train open. Reviewed with RetryViewModel (engine judges other moves) | Reuses Retry; grounded |
| 2026-12-14 | SRS grades: fast = right first try, no hint, < 30 s; slow = solved otherwise; failed = answer shown / skipped. Ladder 1→3→7→14→30 days, then × ease (max 3.0); fail → 1 day, ease −0.2 (min 1.3). Due at start of day | §8.4 |
| 2026-12-14 | Session = up to 5 due cards (1.5 min each) → puzzles for focus #1 (60%) and #2 (40%) at 1 min each → 3-min review of a recent loss. No puzzle DB: cards only. Saved as SessionLog after each step (Continue resumes the step) | §8.3 |
| 2026-12-14 | Streak = consecutive days with a completed session; minutes = SessionLog.seconds this week | §8.5 |
| 2026-12-14 | AppNavigator.TrainRequest (session / puzzles(theme) / mistakes(tag)) lets Today and Progress start training | One place for cross-tab actions |
| 2026-12-14 | Detector accuracy test: 100 Lichess puzzles per theme, motif must show on one of your solution moves; skipped without puzzles.sqlite | Real-data check, ≥ 90% target |
| 2026-12-14 | Pieces: Chess.com's own art is copyrighted, so default = Staunty (closest open set, CC BY-NC-SA); picker adds cburnett, Merida, California. SVGs rendered to PNG with cairosvg (Xcode's SVG support mishandles gradients/clip paths); sources kept in Art/pieces | Looks right on every set |
| 2026-12-14 | Board input: one DragGesture handles click-click and drag-drop (moves > 4 pt = drag), both call the board's onTap; dropped moves skip the slide animation | No VM changes needed |
| 2026-12-14 | Sounds: Lichess standard set; move/capture on every board position change (also ←/→ in Review), error on wrong tries, confirmation on solves; mute toggle | Lichess-like feel |
| 2026-12-14 | One UI style only: Chess.com-like (forced dark, warm charcoal, green accent, chunky buttons, rounded font); the macOS option was dropped. Board themes: green, brown, blue, slate | User request |
| 2026-12-14 | Big interface overhaul = M11, after the opening (M9) and endgame (M10) trainers exist, so one design pass covers every screen; Claude asks design questions first. Extras → M12 | Redesign once, not per screen |
| 2026-12-14 | M8 (Foundation Models coach) dropped. Coach text stays template-only; milestone numbers kept (next is M9) | Small on-device model, 4K context, rewording only, risk of invented chess |
| 2026-12-14 | Repertoire built from saved analyses (no PGN parsing): first 24 plies per game, nodes keyed by FEN without move counters, split by your color; off the main thread | Fast; uses engine labels already stored |
| 2026-12-14 | Problem move = your move played 3+ times with ≥ 40% errors or ≥ 5% average Win% loss; fix = the engine's most common best move there | Only flags real habits |
| 2026-12-14 | Openings lives inside Train (sidebar stays at 5 items); Progress opening tasks open it. Lichess explorer skipped (token needed) | §2 principles |
| 2026-12-14 | Opening trainer reworked before M9b: history alone isn't a repertoire. Each position merges your games, theory moves (BookDetector.moves) and Stockfish (top 2 at depth 18 + each other candidate at depth 16, cached). You pick a move per your-turn position (RepertoireChoice, per color) | Prep what you should play, not just what you did |
| 2026-12-14 | Suggestion rule: keep your usual move if within 3 Win% of the best; else the best theory move within 3%; else Stockfish's move. 'Fill from my games' applies it to your-turn positions reached 2+ times (BFS, max 80) | Minimal relearning, engine decides quality |
| 2026-12-14 | Opening drill: each RepertoireChoice is an SRS card (fields default to 'due now'). A drill line auto-plays from the start to a due position, you play your moves, the opponent replies only into positions you've prepared (due first, then theory, then any), up to 8 of your moves | Trains sequences, not isolated positions |
| 2026-12-14 | Drill grading: fast < 15 s, wrong move shows your move and must be played (failed), correct on a not-due card changes nothing. Nothing due → practice on random lines. Sessions add up to 4 due lines (1 min each) after the mistake warm-up | Chessable-style |
| 2026-12-16 | Endgame trainer: the opponent plays the tablebase's best defence (first listed move); after each of your moves the tablebase must still give your goal or the move is taken back (counts as a mistake). Stockfish (depth 22) stands in when offline. Win = mate or promoting while winning; draw = hold 12 moves or reach a dead draw; > 60 moves = too slow | Perfect, instant facts (hard rule 1) |
| 2026-12-16 | Mastered = solved once with 0 mistakes/hints. Endgame-phase focus areas get a 'Key endgame positions' task linking here | Simple progress |
| 2026-12-16 | GameSync (app-wide, in AppEnvironment) replaces the Games screen's own sync: on launch, every 15 min while open, and on app activation if the last sync is 5+ min old; new games start the AnalysisQueue. Toggle in Settings (default on) | Games were only updating on manual Sync |
| 2026-12-16 | Logo = Usman's 2×2 checker mark (Art/logo/chesspall-logo-original.png). App icon = the mark on a white rounded tile; in-app mark = Assets AppLogo (for the M11 sidebar); replaces the Staunty-knight icon | His design |
| 2026-12-16 | M11 direction (Usman): Chess.com energy × Apple Fitness polish, balanced density; Today/Train felt plain; priority Progress > Training > Today > Review | Design questions before M11 |
| 2026-12-16 | Palette in AppStyle: page #302E2B, cards #262421, raised #3C3A37, accent #81B64C (edge #537A2E); ring/category colors red #FA412D, gold #F7C631, coral #FA8A7B, blue #6FB3F0, purple #C792EA, each with a dark tint | One source of truth |
| 2026-12-16 | Today rings = today's session parts (red mistakes, gold opening lines, green puzzles; done = finished steps, puzzles = attempts today). Progress rings = this week vs goals: minutes (session length × 7), 7 sessions, 50 puzzles. No fake checkboxes: plan tasks show frequency + an action button | Every number is real |
| 2026-12-16 | Train home split out as TrainHomeContent (tiles: mistakes, openings, endgames, puzzles + quick theme chips); TrainRequest.puzzles theme is optional (nil = mixed). Review: player bars with clocks at the current move, coach as avatar + white bubble, actions as buttons (ReviewCoachPanel) | Keeps files < 300 lines |
| 2026-12-14 | Retry state in RetryViewModel (owned by ReviewViewModel); BoardView gains onTap/targets/selected/hint | Keeps ReviewViewModel near 300 lines |
| 2026-12-16 | Brilliant (BrilliantDetector): Best/Excellent, newly leaves ≥2 pawns en prise by SEE (net of what it captured and what was already hanging), Win% before < 90 and after ≥ 50; GameAnalysis v6 | Stockfish + SEE decide; no guessing |
| 2026-12-16 | Estimated game rating = 3100·e^(−0.01·ACPL), clamped 400–3000, rounded to 25, needs ≥8 counted moves | Rough, shown with "≈" and a tooltip |
| 2026-12-16 | Play from here: UCI_LimitStrength + UCI_Elo (1320–2800 slider, default ≈ your rating), 400 ms/move, full strength restored after each move | Analysis never runs weakened |
| 2026-12-16 | Learn mode: 14 tactic lessons (own words) → 5 easy puzzles (rating −400) → 5 at your level; least-practised theme first | Lichess theme keys as lesson ids |
| 2026-12-16 | Backup = one JSON file (format v1); import merges by unique keys, never deletes, fills missing game analysis | Safe to import twice |
| 2026-12-16 | Tactic detectors follow Lichess's theme definitions: pin also = using an absolute pin (pinned piece can't take / can't escape, tied to the move); skewer allows equal trades and ignores the front piece as defender, check-skewers judged by legal replies; discovered attack counts equal targets after a check/capture and pawns next to the king. GameAnalysis v7 | Measured on 100 Lichess puzzles per theme |
| 2026-12-22 | Openings = library first (openings.tsv, 3,865 lines / 149 families, 25 popular ones with own-words guides), then My repertoire. Each line: Learn (step + arrow), Drill (play your side from memory, 3 clean runs = learned, OpeningStudy model), Play from the end vs Stockfish, Add to repertoire (keeps existing choices) | User: 'not just see what I have played' |

### 12.4 Status log
| Date | Milestone | Done | Next | Notes |
|---|---|---|---|---|
| 2026-12-12 | — | Plan written | M0 setup | |
| 2026-12-13 | M0 | Xcode project + private GitHub repo linked | M1 | gh CLI used for remote |
| 2026-12-13 | M1 | Board, move list, paste/drop PGN, flip, keyboard nav | M2 Import | PGNLoader strips result token + collapses blank lines (ChessKit parser quirks) |
| 2026-12-13 | M2 | Chess.com + Lichess sync, SwiftData GameRecord, games list + filters, dedupe, incremental, Settings | M3 Engine | Paste/drop PGN moved to Games list |
| 2026-12-13 | M3a | Stockfish via UCI actor, parser + tests, Settings engine test | M3b GameAnalyzer | SIGPIPE ignored so a dead engine can't crash the app |
| 2026-12-13 | M3b | GameAnalyzer, Win%, accuracy, EP labels, Forced, badges, saved analysis; 0.17 s/position | M3c eval bar/graph/arrow/queue | Missing SwiftData import fixed in ReviewViewModel |
| 2026-12-13 | M3c | Eval bar + graph, arrows, Show Line, background AnalysisQueue | M4 Review polish + clarity | Arrows/line mode hard to follow → fix in M4 |
| 2026-12-13 | M4a | Clarity pass, Book/Great/Miss, opening name, key moments | M4b | Files now written via Terminal heredocs to avoid paste mix-ups |
| 2026-12-13 | M4b | Phases, clock graph, summary tab, template coach text | M4c Retry | |
| 2026-12-14 | M4c | Retry mode (R): clickable board, legal-move dots, hint, show answer, Stockfish-judged attempts; BoardMoves + RetryJudge + tests | M5 Tactics | ReviewViewModel at ~315 lines: split navigation out if it grows. LineBuilder still stops at promotions |
| 2026-12-14 | M5a | AttackMap (attackers, rays, x-ray via moving), SEE (capture + bestCapture), tests | M5b detectors | Pseudo-legal: pinned pieces still count as attackers |
| 2026-12-14 | M5b | Hanging, fork, pin, skewer, discovered-attack detectors; TacticTagger; motif lines in coach bubble; GameAnalysis v4 | M5c | Detectors only look at one move, so deeper combos aren't tagged yet |
| 2026-12-14 | M5c | Missed/allowed mate + back-rank tags, tag sentence leads coach text, tests | M6 Insights + plan | Puzzle fixture test deferred to M7 |
| 2026-12-14 | M6 | GameDigest → WeaknessProfile → PlanBuilder; TrainingPlan model; InsightsStore; Today + Progress (charts); jump-to-move navigation; bullet toggle; tests | M7 Training | Puzzle/drill tasks wait for M7; insights relabel old analyses in memory only |
| 2026-12-14 | M7a | build_puzzle_db.py, PuzzleStore (SQLite3), Puzzle/Checker/Rating, PuzzleAttempt, Train tab with focus/mixed/theme runs of 10, promotions in LineBuilder, tests | M7b | Run the script once on the Mac (needs brew zstd) |
| 2026-12-14 | M7b | MistakeCard + SRS deck, SessionBuilder + SessionLog, session runner in Train, Today session card + streak/minutes/puzzle rating, Progress task buttons, detector accuracy tests | M7c board feel + look | Detector accuracy numbers TBD on first run |
| 2026-12-14 | M7c | Drag-and-drop, Lichess sounds + mute, 4 piece sets (PNG), 4 board themes, Chess.com-like style, app icon, card/button pass on Today/Train/Progress, Credits | M8 FM coach | Review screen kept as is apart from the board |
| 2026-12-14 | M9a | Repertoire tree + Openings browser (scores, errors, engine fixes, book exit), Train card, Progress hook, M8 removed from plan, tests | M9b drill + SRS | |
| 2026-12-14 | M9a rework | Repertoire builder: candidates from games + theory + live Stockfish, suggestions, RepertoireChoice, explore on board, auto-fill, tests | M9b drill + SRS | Auto-fill takes ~0.5–1 s per position |
| 2026-12-14 | M9b | Opening drills (RepertoirePaths, OpeningDrill VM/View), SRS on repertoire moves, drill buttons in Openings and Train, openings step in sessions, tests | M10 Endgame trainer | |
| 2026-12-16 | M10 | Endgame trainer: endgames.json (12, all Stockfish-checked), TablebaseClient, EndgameViewModel/View/HomeView, EndgameProgress, Train card, plan + Progress hook, tests. Plus automatic game sync (GameSync) | M11 Interface overhaul (ask design questions first) | |
| 2026-12-16 | M11 | Interface overhaul: design components, logo sidebar, Today (session rings, stats, focus, new games), Train (banner, tiles, chips), Progress (week rings, accuracy, plan cards, costs, phases, openings), Review (player bars + clocks, coach bubble, action buttons, accuracy tiles) | M12 Extras | Trainer screens (puzzle, deck, openings, endgames) keep their layout with the new palette |
| 2026-12-16 | M11 fixes | Sidebar = SidebarView: colored icon tile per screen (Today gold, Games blue, Train green, Progress coral, Settings gray; solid when selected), raised highlight, hover, status card, ⌘1–⌘5; 'What costs you the most' = plain rows (name · bar · value) instead of Swift Charts, whose labels overlapped | | |
| 2026-12-16 | M11 polish | Games column = GameListColumn (grouped by day with W/L/D tally, compact rows: result tile, opponent + rating, time-control icon + opening, your accuracy colored); move list badges only for brilliant/great/errors, current move as raised pill, striped rows; Summary tab as cards (accuracy tiles, zero rows hidden, better phase in green, errors in coral); Moves/Summary switch as chips | Fit the M11 look |
| 2026-12-16 | M12 | Brilliant label + estimated game rating (Summary), Play from here vs limited Stockfish (sheet), Learn mode (lessons + staged puzzles, Train card), JSON backup export/import (Settings), trainer screens restyled (card panels, rounded boards, chunky buttons), README rewritten, ReviewViewModel split (+Coach) | Detector tuning | Needs the [DetectorAccuracy] lines from ⌘U |
| 2026-12-16 | Detector tuning | First run: backRank 100, hanging 99, fork 98, discovered 80, skewer 77, pin 40 (%). Rules widened (see decisions); Python replay of the misses predicts pin ~93, skewer ~95, discovered ~95. Test now writes Scripts/detector-report/<motif>.txt (git-ignored) | Confirm with ⌘U | |
| 2026-12-16 | Detector tuning done | 300 puzzles per theme: backRank 100, hanging 100, fork 99, discovered 96, pin 94, skewer 94 (%). Pin also counts checks a pinned piece can't take/block, cheaper attacks on a pinned piece, and pinned pieces attacked by cheaper pieces on the pin line; discovered attack adds x-rays behind the uncovered target | Next: use the app, collect feedback | |
| 2026-12-22 | Opening library | OpeningLibrary + OpeningGuide (Core/Openings), Features/Openings/Library (LibraryView, FamilyView, StudyView/VM), OpeningStudy model (+backup), PlayOut can start on Stockfish's turn, Train tile opens the library, tests | Feedback | |
