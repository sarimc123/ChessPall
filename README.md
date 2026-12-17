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

## Requirements

- A Mac with Apple silicon (M1 or newer) running macOS 26 or later
- **Xcode** (free): install it from the App Store, then open it once so it finishes setting up
- About 1 GB of free space

## Install

Open **Terminal** (press ⌘ Space, type `Terminal`, press Return) and paste these commands one at a time.

**1. Install Homebrew** (skip if you already have it):

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

When it finishes, follow the "Next steps" it prints (usually two lines to copy and paste).

**2. Download ChessPall and install it:**

```
git clone https://github.com/sarimc123/ChessPall.git ~/ChessPall && cd ~/ChessPall && ./Scripts/install.sh
```

The script installs Stockfish, downloads the puzzle database (a few minutes, one time only), builds the app, copies it to your Applications folder and opens it.

**3. Connect your account:** in ChessPall, go to **Settings** and enter your Chess.com and/or Lichess username. Your games download automatically and get analyzed in the background.

## Update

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
| Puzzles say "set up" | Run `cd ~/ChessPall && python3 Scripts/build_puzzle_db.py` |
| Games are not analyzed | Check Stockfish is installed: `brew install stockfish` |

## Your data

Everything lives in `~/Library/Application Support/ChessPall/`. To move it to another Mac, use **Settings → Backup → Export**, then **Import** on the new Mac.

## For developers

Open `ChessPall.xcodeproj` in Xcode and press ⌘R to run, ⌘U to test. Code layout, decisions and the roadmap are in [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).

## Credits

[Stockfish](https://stockfishchess.org) (GPLv3) · [Lichess](https://lichess.org) puzzle and opening databases (CC0) and tablebase API · piece sets and sounds from the Lichess [lila](https://github.com/lichess-org/lila) repository (authors and licenses in Settings → Credits).
