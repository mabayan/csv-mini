# csv-mini

A fast, minimal CSV viewer for the terminal. Displays CSV, pipe-delimited, and gzipped files with a sticky-header curses pager.

## Install

```bash
pip install csv-mini
```

Or copy directly to `~/bin`:

```bash
./install.sh
```

## Usage

```
csv <file> [search] [-head N] [-tail N] [-cols COL1,COL2,...]
```

**Examples:**

```bash
csv data.csv                    # view entire file
csv data.csv "smith"            # filter rows containing "smith"
csv data.csv -head 20           # first 20 rows
csv data.csv -tail 10           # last 10 rows
csv data.csv -cols name,email   # select columns
csv data.csv.gz                 # gzipped files work too
```

**Pager controls** (activates automatically for large output):

| Key | Action |
|---|---|
| `j`/`k` or arrows | scroll up/down |
| `f`/`b` or PgDn/PgUp | page down/up |
| `h`/`l` or arrows | scroll left/right |
| `g`/`G` | jump to top/bottom |
| `q` or Esc | quit |

## License

MIT
