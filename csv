#!/usr/bin/env python3
"""Display and filter CSV, pipe-delimited, or gzipped CSV files in the terminal.

Features:
  - Case-insensitive row search
  - Column selection by name (-cols)
  - Head/tail slicing (-head N, -tail N)
  - Sticky header with curses pager for large output
  - Horizontal and vertical scrolling
"""

import argparse
import csv
import curses
import gzip
import os
import shutil
import sys
from pathlib import Path


# ---------------------------------------------------------------------------
# File I/O helpers
# ---------------------------------------------------------------------------

def detect_delimiter(sample: str) -> str:
    """Detect if the file uses comma or pipe delimiter."""
    pipe_count = sample.count("|")
    comma_count = sample.count(",")
    return "|" if pipe_count > comma_count else ","


def open_file(filepath: Path):
    """Open regular or gzipped file."""
    if filepath.suffix == ".gz":
        return gzip.open(filepath, "rt", encoding="utf-8")
    return open(filepath, "r", encoding="utf-8")


# ---------------------------------------------------------------------------
# Table formatting
# ---------------------------------------------------------------------------

def format_table(headers: list[str], rows: list[list[str]]) -> tuple[list[str], list[int]]:
    """Return (lines, col_widths) for an aligned table with header + separator."""
    if not headers and not rows:
        return [], []

    all_rows = [headers] + rows if headers else rows
    num_cols = max(len(row) for row in all_rows)
    col_widths = [0] * num_cols

    for row in all_rows:
        for i, cell in enumerate(row):
            col_widths[i] = max(col_widths[i], len(str(cell)))

    # Cap column widths at 60 chars for readability
    col_widths = [min(w, 60) for w in col_widths]

    lines: list[str] = []

    if headers:
        header_line = " | ".join(
            str(cell).ljust(col_widths[i])[: col_widths[i]]
            for i, cell in enumerate(headers)
        )
        lines.append(header_line)
        lines.append("-+-".join("-" * w for w in col_widths))

    for row in rows:
        padded = row + [""] * (num_cols - len(row))
        line = " | ".join(
            str(cell).ljust(col_widths[i])[: col_widths[i]]
            for i, cell in enumerate(padded)
        )
        lines.append(line)

    return lines, col_widths


# ---------------------------------------------------------------------------
# Curses pager with sticky header
# ---------------------------------------------------------------------------

def curses_pager(lines: list[str], header_count: int = 2):
    """Full-screen pager: pins *header_count* lines at top, scrolls the rest.

    Controls:
        Up/Down/j/k       scroll one row
        PgUp/PgDn/b/f     scroll one page
        Left/Right/h/l     horizontal scroll
        Home/g             jump to top
        End/G              jump to bottom
        q/Esc              quit
    """

    def _run(stdscr):
        curses.curs_set(0)
        curses.use_default_colors()

        # Set up color pairs
        if curses.has_colors():
            curses.init_pair(1, curses.COLOR_CYAN, -1)   # header
            curses.init_pair(2, curses.COLOR_WHITE, -1)   # separator
            curses.init_pair(3, curses.COLOR_BLACK, curses.COLOR_WHITE)  # status bar

        header_attr = curses.A_BOLD | curses.color_pair(1) if curses.has_colors() else curses.A_BOLD
        sep_attr = curses.A_DIM | curses.color_pair(2) if curses.has_colors() else curses.A_DIM
        status_attr = curses.color_pair(3) if curses.has_colors() else curses.A_REVERSE

        header_lines = lines[:header_count]
        data_lines = lines[header_count:]
        total_data = len(data_lines)

        top = 0      # first visible data row index
        left = 0     # horizontal scroll offset

        while True:
            stdscr.erase()
            height, width = stdscr.getmaxyx()

            # Rows available for data (subtract header lines + 1 status bar)
            data_height = height - header_count - 1
            if data_height < 1:
                data_height = 1

            # Clamp top
            max_top = max(0, total_data - data_height)
            top = max(0, min(top, max_top))

            # Draw header lines (pinned)
            for i, hline in enumerate(header_lines):
                segment = hline[left: left + width]
                attr = header_attr if i == 0 else sep_attr
                try:
                    stdscr.addnstr(i, 0, segment, width, attr)
                except curses.error:
                    pass

            # Draw data lines
            for i in range(data_height):
                row_idx = top + i
                if row_idx >= total_data:
                    break
                segment = data_lines[row_idx][left: left + width]
                try:
                    stdscr.addnstr(header_count + i, 0, segment, width)
                except curses.error:
                    pass

            # Status bar
            visible_end = min(top + data_height, total_data)
            status = f" Row {top + 1}-{visible_end} of {total_data} | q to quit "
            status = status[:width]
            try:
                stdscr.addnstr(height - 1, 0, status.ljust(width), width, status_attr)
            except curses.error:
                pass

            stdscr.refresh()

            key = stdscr.getch()

            if key in (ord("q"), ord("Q"), 27):  # q / Q / Esc
                break
            elif key in (curses.KEY_DOWN, ord("j")):
                top = min(top + 1, max_top)
            elif key in (curses.KEY_UP, ord("k")):
                top = max(top - 1, 0)
            elif key in (curses.KEY_NPAGE, ord("f")):
                top = min(top + data_height, max_top)
            elif key in (curses.KEY_PPAGE, ord("b")):
                top = max(top - data_height, 0)
            elif key in (curses.KEY_RIGHT, ord("l")):
                left += 8
            elif key in (curses.KEY_LEFT, ord("h")):
                left = max(left - 8, 0)
            elif key in (curses.KEY_HOME, ord("g")):
                top = 0
            elif key in (curses.KEY_END, ord("G")):
                top = max_top

    curses.wrapper(_run)


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="csv",
        description="Display and filter CSV / pipe-delimited / gzipped files.",
        add_help=False,
    )
    parser.add_argument("file", help="CSV, pipe-delimited, or .gz compressed file")
    parser.add_argument("search", nargs="?", default=None,
                        help="case-insensitive string to filter rows")
    parser.add_argument("-head", dest="head", type=int, default=None, metavar="N",
                        help="show first N data rows")
    parser.add_argument("-tail", dest="tail", type=int, default=None, metavar="N",
                        help="show last N data rows")
    parser.add_argument("-cols", dest="cols", default=None, metavar="COL1,COL2,...",
                        help="select columns by name (case-insensitive, comma-separated)")
    parser.add_argument("--help", action="help", help="show this help message and exit")
    return parser


def main():
    parser = build_parser()
    args = parser.parse_args()

    filepath = Path(args.file)
    if not filepath.exists():
        print(f"Error: File '{filepath}' not found", file=sys.stderr)
        sys.exit(1)

    if args.head is not None and args.tail is not None:
        print("Error: -head and -tail are mutually exclusive", file=sys.stderr)
        sys.exit(1)

    # ---- Read ----
    try:
        with open_file(filepath) as f:
            sample = f.read(4096)
            f.seek(0)
            delimiter = detect_delimiter(sample)
            reader = csv.reader(f, delimiter=delimiter)
            all_rows = list(reader)
    except Exception as e:
        print(f"Error reading file: {e}", file=sys.stderr)
        sys.exit(1)

    if not all_rows:
        print("Empty file", file=sys.stderr)
        sys.exit(0)

    headers = all_rows[0]
    data_rows = all_rows[1:]

    # ---- Column filter ----
    if args.cols:
        col_names = [c.strip() for c in args.cols.split(",")]
        headers_lower = [h.lower() for h in headers]
        col_indices: list[int] = []
        for name in col_names:
            try:
                idx = headers_lower.index(name.lower())
                col_indices.append(idx)
            except ValueError:
                print(f"Error: Column '{name}' not found. "
                      f"Available: {', '.join(headers)}", file=sys.stderr)
                sys.exit(1)
        headers = [headers[i] for i in col_indices]
        data_rows = [[row[i] if i < len(row) else "" for i in col_indices] for row in data_rows]

    # ---- Row filter (search) ----
    if args.search:
        term = args.search.lower()
        data_rows = [
            row for row in data_rows
            if any(term in str(cell).lower() for cell in row)
        ]
        if not data_rows:
            print(f"No rows matching '{args.search}'")
            return

    # ---- Head / Tail ----
    if args.head is not None:
        data_rows = data_rows[: args.head]
    elif args.tail is not None:
        data_rows = data_rows[-args.tail:]

    # ---- Format ----
    table_lines, _ = format_table(headers, data_rows)
    if not table_lines:
        print("No data to display")
        return

    # Append row count
    table_lines.append("")
    table_lines.append(f"({len(data_rows)} rows)")

    # ---- Output ----
    if not sys.stdout.isatty():
        # Piped — plain text, no pager
        sys.stdout.write("\n".join(table_lines) + "\n")
        return

    term_size = shutil.get_terminal_size()
    if len(table_lines) <= term_size.lines:
        # Fits on screen — print directly
        print("\n".join(table_lines))
    else:
        # Launch curses pager (header + separator = first 2 lines)
        curses_pager(table_lines, header_count=2)


if __name__ == "__main__":
    main()
