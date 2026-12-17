#!/bin/bash
# Builds a downloadable release: ChessPall.zip (app with Stockfish inside) + puzzles.sqlite.zip,
# then publishes them as a GitHub release if the gh tool is installed.
# Usage:  ./Scripts/make_release.sh 1.0
set -e
cd "$(dirname "$0")/.."
VERSION="${1:?Give a version, e.g. ./Scripts/make_release.sh 1.0}"

step() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }
fail() { printf "\n\033[1;31m%s\033[0m\n" "$1"; exit 1; }

STOCKFISH="$(command -v stockfish || true)"
[ -n "$STOCKFISH" ] || fail "Stockfish not found. Run: brew install stockfish"
DB="$HOME/Library/Application Support/ChessPall/puzzles.sqlite"
[ -f "$DB" ] || fail "No puzzle database. Run: python3 Scripts/build_puzzle_db.py"

step "Building ChessPall $VERSION (Release)"
rm -rf build dist
xcodebuild -project ChessPall.xcodeproj -scheme ChessPall -configuration Release \
  -derivedDataPath build -quiet \
  CODE_SIGN_IDENTITY="-" CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="" \
  MARKETING_VERSION="$VERSION"
APP=build/Build/Products/Release/ChessPall.app

step "Bundling Stockfish into the app"
cp "$(realpath "$STOCKFISH")" "$APP/Contents/MacOS/stockfish"
chmod +x "$APP/Contents/MacOS/stockfish"
if otool -L "$APP/Contents/MacOS/stockfish" | grep -q "/opt/homebrew"; then
  fail "This Stockfish build links Homebrew libraries and won't run on other Macs. Use the official macOS build from stockfishchess.org instead (set STOCKFISH path in this script)."
fi
codesign --force --deep --sign - "$APP"

step "Packing"
mkdir -p dist
ditto -c -k --keepParent "$APP" dist/ChessPall.zip
ditto -c -k "$DB" dist/puzzles.sqlite.zip
ls -lh dist

NOTES="Download **ChessPall.zip**, unzip it and drag ChessPall to Applications.
First launch: macOS will say it can't check the app. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** (once).
Puzzles download from inside the app (Train → Download puzzles).

Includes Stockfish (GPLv3, source: https://github.com/official-stockfish/Stockfish)."

if command -v gh >/dev/null; then
  step "Publishing GitHub release v$VERSION"
  gh release create "v$VERSION" dist/ChessPall.zip dist/puzzles.sqlite.zip --title "ChessPall $VERSION" --notes "$NOTES"
  step "Done: https://github.com/sarimc123/ChessPall/releases/tag/v$VERSION"
else
  step "Built. To publish, either install gh (brew install gh && gh auth login) and run this again,"
  echo "or upload dist/ChessPall.zip and dist/puzzles.sqlite.zip at:"
  echo "https://github.com/sarimc123/ChessPall/releases/new  (tag: v$VERSION)"
fi
