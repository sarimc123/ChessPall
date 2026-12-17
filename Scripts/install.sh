#!/bin/bash
# ChessPall installer: engine, puzzle database, build, copy to /Applications.
# Run from the repo folder:  ./Scripts/install.sh
set -e
cd "$(dirname "$0")/.."

step() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }
fail() { printf "\n\033[1;31m%s\033[0m\n" "$1"; exit 1; }

step "Checking requirements"
[ "$(uname -m)" = "arm64" ] || fail "ChessPall needs a Mac with Apple silicon."
xcodebuild -version >/dev/null 2>&1 || fail "Xcode is missing. Install it from the App Store (search 'Xcode'), open it once, then run this again."
command -v brew >/dev/null || fail "Homebrew is missing. Install it with:
  /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"
then run this again."

step "Installing Stockfish and zstd"
brew install stockfish zstd

DB="$HOME/Library/Application Support/ChessPall/puzzles.sqlite"
if [ -f "$DB" ]; then
  step "Puzzle database already there, skipping"
else
  step "Building the puzzle database (one-time download, a few minutes)"
  python3 Scripts/build_puzzle_db.py
fi

step "Building ChessPall (takes a minute or two)"
xcodebuild -project ChessPall.xcodeproj -scheme ChessPall -configuration Release \
  -derivedDataPath build -quiet \
  CODE_SIGN_IDENTITY="-" CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=""

step "Copying ChessPall to /Applications"
rm -rf /Applications/ChessPall.app
cp -R build/Build/Products/Release/ChessPall.app /Applications/

step "Done! Opening ChessPall"
open /Applications/ChessPall.app
