# ChessPall

A personal macOS chess coach. It pulls your games from Chess.com and Lichess, reviews them with a local
Stockfish (Chess.com-style move labels, accuracy, coach text, tactic tags), finds your recurring weaknesses,
builds a weekly plan and trains you with your own mistakes, Lichess puzzles, an opening repertoire and key endgames.

Everything runs on your Mac. Full plan, rules and decisions: [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).

## Requirements

- macOS 26 on Apple silicon, Xcode 26
- [Homebrew](https://brew.sh)

## Setup

1. **Stockfish** (the engine):
   ```
   brew install stockfish
   ```
   The app finds it in `/opt/homebrew/bin`. (A `stockfish` binary bundled in the app is used first if present.)
2. **Puzzle database** (one time, about 280 MB download):
   ```
   brew install zstd
   python3 Scripts/build_puzzle_db.py
   ```
   It writes `~/Library/Application Support/ChessPall/puzzles.sqlite`.
3. Open `ChessPall.xcodeproj`, build and run (⌘R).
4. In **Settings**, enter your Chess.com and/or Lichess username (and a contact email for Chess.com's API).
   New games are fetched automatically and analyzed in the background.

## Where things live

- Your data: `~/Library/Application Support/ChessPall/` (games and progress in `ChessPall.store`, puzzles in
  `puzzles.sqlite`). Back it up from **Settings → Backup** (JSON).
- Code layout: see the folder map in PROJECT_CONTEXT.md §4.

## Credits

Stockfish (GPLv3) · Lichess puzzle and opening databases (CC0) · Lichess tablebase API · piece sets and sounds
from the Lichess lila repository (see Settings → Credits for authors and licenses).
