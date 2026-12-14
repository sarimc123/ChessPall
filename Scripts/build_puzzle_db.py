#!/usr/bin/env python3
"""Build ChessPall's offline puzzle database from the Lichess puzzle dump (CC0).

Usage (on your Mac):
    python3 Scripts/build_puzzle_db.py                 # downloads the dump to ~/Downloads first
    python3 Scripts/build_puzzle_db.py path/to/lichess_db_puzzle.csv.zst
    python3 Scripts/build_puzzle_db.py path/to/lichess_db_puzzle.csv

Needs zstd for .zst files:  brew install zstd
Output: ~/Library/Application Support/ChessPall/puzzles.sqlite  (never committed)

Lichess gotcha: FEN is the position BEFORE the opponent's move. The app plays Moves[0]
first, then the solution is Moves[1:], alternating you and the opponent.
"""
import csv
import io
import os
import sqlite3
import subprocess
import sys
import time
import urllib.request

URL = "https://database.lichess.org/lichess_db_puzzle.csv.zst"
OUT = os.path.expanduser("~/Library/Application Support/ChessPall/puzzles.sqlite")

# Quality filters (keeps well-tested puzzles and keeps the file small).
MIN_POPULARITY = 85
MIN_PLAYS = 500
MAX_RATING_DEVIATION = 90


def download(dest):
    print(f"Downloading {URL}\n  → {dest}")
    def progress(blocks, block_size, total):
        if total > 0:
            done = min(100, blocks * block_size * 100 // total)
            print(f"\r  {done}%", end="", flush=True)
    urllib.request.urlretrieve(URL, dest, progress)
    print()


def open_rows(path):
    if path.endswith(".zst"):
        try:
            proc = subprocess.Popen(["zstd", "-dc", path], stdout=subprocess.PIPE)
        except FileNotFoundError:
            sys.exit("zstd not found. Install it with: brew install zstd")
        return csv.DictReader(io.TextIOWrapper(proc.stdout, encoding="utf-8", newline=""))
    return csv.DictReader(open(path, encoding="utf-8", newline=""))


def keep(row):
    try:
        return (int(row["Popularity"]) >= MIN_POPULARITY
                and int(row["NbPlays"]) >= MIN_PLAYS
                and int(row["RatingDeviation"]) <= MAX_RATING_DEVIATION
                and len(row["Moves"].split()) >= 2)
    except (KeyError, ValueError):
        return False


def main():
    if len(sys.argv) > 1:
        source = sys.argv[1]
    else:
        source = os.path.expanduser("~/Downloads/lichess_db_puzzle.csv.zst")
        if not os.path.exists(source):
            download(source)
    if not os.path.exists(source):
        sys.exit(f"File not found: {source}")

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    tmp = OUT + ".building"
    if os.path.exists(tmp):
        os.remove(tmp)
    db = sqlite3.connect(tmp)
    db.executescript("""
        PRAGMA journal_mode = OFF;
        PRAGMA synchronous = OFF;
        CREATE TABLE puzzles (
            id TEXT PRIMARY KEY, fen TEXT NOT NULL, moves TEXT NOT NULL,
            rating INTEGER NOT NULL, popularity INTEGER NOT NULL, themes TEXT NOT NULL);
        CREATE TABLE puzzle_theme (puzzle_id TEXT NOT NULL, theme TEXT NOT NULL, rating INTEGER NOT NULL);
        CREATE TABLE info (key TEXT PRIMARY KEY, value TEXT);
    """)

    started = time.time()
    seen = kept = 0
    puzzles, themes = [], []
    for row in open_rows(source):
        seen += 1
        if keep(row):
            kept += 1
            rating = int(row["Rating"])
            puzzles.append((row["PuzzleId"], row["FEN"], row["Moves"], rating,
                            int(row["Popularity"]), row["Themes"]))
            themes.extend((row["PuzzleId"], t, rating) for t in row["Themes"].split())
        if len(puzzles) >= 50_000:
            db.executemany("INSERT OR IGNORE INTO puzzles VALUES (?,?,?,?,?,?)", puzzles)
            db.executemany("INSERT INTO puzzle_theme VALUES (?,?,?)", themes)
            puzzles, themes = [], []
            print(f"\r  read {seen:,} · kept {kept:,}", end="", flush=True)
    db.executemany("INSERT OR IGNORE INTO puzzles VALUES (?,?,?,?,?,?)", puzzles)
    db.executemany("INSERT INTO puzzle_theme VALUES (?,?,?)", themes)
    print(f"\r  read {seen:,} · kept {kept:,}")

    print("  indexing…")
    db.executescript("""
        CREATE INDEX idx_theme_rating ON puzzle_theme (theme, rating);
        CREATE INDEX idx_rating ON puzzles (rating);
    """)
    db.execute("INSERT INTO info VALUES ('built', ?)", (time.strftime("%Y-%m-%d"),))
    db.execute("INSERT INTO info VALUES ('count', ?)", (str(kept),))
    db.commit()
    db.execute("VACUUM")
    db.close()
    os.replace(tmp, OUT)

    size = os.path.getsize(OUT) / 1_000_000
    print(f"Done in {time.time() - started:.0f}s: {kept:,} puzzles, {size:.0f} MB\n  → {OUT}")


if __name__ == "__main__":
    main()
