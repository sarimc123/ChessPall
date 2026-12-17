<p align="center">
  <img src="Art/logo/chesspall-logo-original.png" width="96" alt="ChessPall logo">
</p>

<h1 align="center">ChessPall</h1>

<p align="center">
  Your personal chess coach for the Mac. It reviews your Chess.com and Lichess games with Stockfish,<br>
  finds what keeps costing you games, and trains you on exactly that.
</p>

<p align="center">
  <img src="Art/demo.gif" width="800" alt="ChessPall demo">
</p>

## What it does

- **Game review, like Chess.com:** move labels (Brilliant to Blunder), accuracy, best moves, key moments, and plain-English coach notes that explain *why* a move was bad (forks, pins, skewers, hanging pieces, missed mates).
- **Your weaknesses, found for you:** looks across your recent games and builds a weekly plan around what actually loses you points.
- **Training made from your games:** retry your own mistakes, Lichess puzzles on your weak themes, an opening repertoire built from what you play, and the endgames every player should know.
- **Daily session:** 15 to 45 minutes, picked for you, with streaks and progress charts.
- **Extras:** play a position out against Stockfish at your level, lessons for tactics you rarely see, and a one-file backup.

Everything runs on your Mac. No account, no cloud, no subscription.

## Download (easiest)

Needs a Mac with Apple silicon (M1 or newer) and macOS 26 or later.

### Option A: one Terminal command (fastest, no security prompts)

Open **Terminal** (⌘ Space, type `Terminal`, press Return), paste this and press Return:

```
curl -fL -o /tmp/ChessPall.zip https://github.com/sarimc123/ChessPall/releases/latest/download/ChessPall.zip && rm -rf /Applications/ChessPall.app && ditto -x -k /tmp/ChessPall.zip /Applications && xattr -dr com.apple.quarantine /Applications/ChessPall.app && open /Applications/ChessPall.app
```

It downloads ChessPall, puts it in Applications and opens it. Run the same command again any time to update.

### Option B: download it yourself

1. Download **[ChessPall.zip](https://github.com/sarimc123/ChessPall/releases/latest/download/ChessPall.zip)**.
2. Open the zip and drag **ChessPall** into your **Applications** folder.
3. Open ChessPall. The first time, macOS says it can't check the app because it isn't from the App Store. Click **Done**, then open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.

### Then, in the app

1. **Settings:** enter your Chess.com and/or Lichess username. Your games download and get analyzed automatically.
2. **Train:** click **Download puzzles** (one time).

Stockfish is built in, so there's nothing else to install.

## Build from source

For developers, or if you want the newest code. You need **Xcode** (free, from the App Store; open it once after installing).

Open **Terminal** (⌘ Space, type `Terminal`, press Return) and paste these one at a time.

**1. Install Homebrew** (skip if you have it):

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

When it finishes, run the "Next steps" lines it prints.

**2. Download, build and install ChessPall:**

```
git clone https://github.com/sarimc123/ChessPall.git ~/ChessPall && cd ~/ChessPall && ./Scripts/install.sh
```

The script installs Stockfish, builds the puzzle database (a few minutes, one time), builds the app, copies it to Applications and opens it.

**Update later:**

```
cd ~/ChessPall && git pull && ./Scripts/install.sh
```

Your games and progress are kept.

## Troubleshooting

| Problem | Fix |
|---|---|
| `Xcode is missing` | Install Xcode from the App Store, open it once, then run the install again. |
| `xcode-select: error` or license prompt | Run `sudo xcodebuild -license accept`, then try again. |
| `brew: command not found` after installing Homebrew | Run the two "Next steps" lines Homebrew printed, or close and reopen Terminal. |
| "ChessPall can't be opened" | Use the Option A command, or System Settings → Privacy & Security → **Open Anyway**. |
| Puzzle download fails | Try again later, or build them: `cd ~/ChessPall && python3 Scripts/build_puzzle_db.py` |
| Games are not analyzed (source build) | Check Stockfish is installed: `brew install stockfish` |

## Your data

Everything lives in `~/Library/Application Support/ChessPall/`. To move it to another Mac, use **Settings → Backup → Export**, then **Import** on the new Mac.

## For developers

Open `ChessPall.xcodeproj` in Xcode and press ⌘R to run, ⌘U to test. To publish a release (app with Stockfish inside + puzzle database) run `./Scripts/make_release.sh 1.0`. Code layout, decisions and the roadmap are in [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).

## Credits

[Stockfish](https://stockfishchess.org) (GPLv3) · [Lichess](https://lichess.org) puzzle and opening databases (CC0) and tablebase API · piece sets and sounds from the Lichess [lila](https://github.com/lichess-org/lila) repository (authors and licenses in Settings → Credits).
