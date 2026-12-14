# BS0030 Final Examination: University Course Eligibility Engine

Three independent implementations of the same problem:

| # | Folder | Language | Paradigm |
|---|---|---|---|
| 1 | `python_imperative/` | Python 3 | Imperative / procedural |
| 2 | `prolog_logic/` | SWI-Prolog | Logic programming |
| 3 | `sql_relational/` | SQL (SQLite 3) | Relational / declarative |

Each solution reads the four CSV files of a dataset and computes the three reports
(`student_report.csv`, `eligibility.csv`, `prerequisite_report.csv`) itself. None of them reads the
`expected/` files or shares computation with another solution.

## Environment

Course Codespace (Core configuration), or any Linux/macOS machine with:

- Python 3.8+ (standard library only)
- SWI-Prolog 9 (`swipl`)
- SQLite 3.32 or newer (`sqlite3`), for `.import --csv`

In a Codespace on this repository, `.devcontainer/devcontainer.json` installs SWI-Prolog and SQLite automatically. In an existing Codespace, run:
`sudo apt-get update && sudo apt-get install -y swi-prolog-nox sqlite3`

Check with: `python3 --version && swipl --version && sqlite3 --version`

## How to run

Run every command from this folder (the solution root).

### 1. Python (imperative)
```bash
python3 python_imperative/main.py --data data/example --output results/python/example
python3 python_imperative/main.py --data data/test    --output results/python/test
```

### 2. Prolog (logic)
```bash
swipl prolog_logic/eligibility.pl data/example results/prolog/example
swipl prolog_logic/eligibility.pl data/test    results/prolog/test
```
Interactive queries are also possible:
```bash
swipl -l prolog_logic/eligibility.pl   # -l loads the file and opens the ?- prompt
?- load_dataset('data/example').
?- status('S001', 'CS301', S).          % S = ineligible
?- missing_list('S001', 'CS301', L).    % L = ['CS201','CS202']
?- all_prereqs_list('CS401', L).
```
IDs are written in quotes because an unquoted name starting with a capital letter is a Prolog variable.

### 3. SQL (relational)
```bash
bash sql_relational/run.sh data/example results/sql/example
bash sql_relational/run.sh data/test    results/sql/test
```
`run.sh` only loads the CSVs into an in-memory database, runs `eligibility.sql` and exports three views.
All computation is in `eligibility.sql`.

### Everything at once
```bash
bash run_all.sh
```
This runs all three solutions on both datasets and checks every result with `check_results.py`.

## Output

Reports are written to `results/<solution>/<dataset>/`. They are UTF-8 CSV with a header row,
IDs joined with `|` in sorted order, and empty lists as empty fields.

## Test results

`results/` holds the saved reports from my final run, and `results/check_log.txt` the checker output.
All three solutions pass all three reports on both datasets:

| Solution | example (4 / 32 / 8 rows) | test (5 / 45 / 9 rows) |
|---|---|---|
| Python | PASS | PASS |
| Prolog | PASS | PASS |
| SQL | PASS | PASS |

To reproduce: `bash run_all.sh`, or one solution at a time, e.g.
`python3 check_results.py expected/test results/prolog/test`.

## Known limitations

- Input validation is not implemented. As the specification allows, the data is assumed to be valid (no cycles, valid IDs).

## Declaration of AI assistance

I used Claude (Anthropic) to help write the three implementations and the documentation.
I tested every solution on both datasets, and I have reviewed the code so that I can explain it.
