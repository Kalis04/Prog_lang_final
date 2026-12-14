# Comparison of my three solutions

| Solution | Language | Paradigm | Run instructions location |
|---|---|---|---|
| 1 | Python 3 | Imperative / procedural | `README.md` § How to run, 1 |
| 2 | SWI-Prolog | Logic programming | `README.md` § How to run, 2 |
| 3 | SQL (SQLite) | Relational / declarative | `README.md` § How to run, 3 |

## Data representation and computational model

**Python** stores the data in mutable built-in structures, built row by row in `load_data`:
`direct` is a dictionary from a course to a list of its direct prerequisites, and `completed` is a dictionary
from a student to a set of passed courses. The pass rule (`grade >= PASS_GRADE`) is applied once, while loading.
The program says *how* to compute each result: `course_status` walks a course's prerequisite list and
collects the missing ones, and `main` loops over every student and course and appends rows.

**Prolog** turns every CSV row into a fact (`course/1`, `student/1`, `prereq/2`, `grade/3`) and describes the
problem with rules that *define* relations rather than steps: `passed(S, C)` holds when a grade is ≥ 4,
`missing(S, C, P)` holds when `prereq(C, P)` and not `passed(S, P)`, and three `status/3` clauses define
`already_completed`, `ineligible` and `eligible`. The reports are produced by asking queries;
`findall/3` collects every solution, and `sort/2` sorts it and removes duplicates.

**SQL** stores the data in four tables and expresses each concept as a view over sets of rows: `passed`
filters `completions`, `pairs` is a `CROSS JOIN` of students and courses, `missing` joins pairs with
`prerequisites` and keeps rows where `NOT EXISTS` a matching passed course, and `status` uses a `CASE`
over `EXISTS` tests. Lists are built with `group_concat(... ORDER BY ...)`.

## State, control flow and prerequisite resolution

In **Python** the state is explicit and mutable: dictionaries and sets are filled in loops, and lists of rows grow
with `append`. Control flow is explicit `for`/`while`/`if`. The transitive closure is computed in
`all_prerequisites` with an explicit stack and a `found` set: pop a course, skip it if already seen, otherwise
record it and push its direct prerequisites. The `found` set removes duplicates from shared ancestors
(for example U100 reached through U200, U210 and U310).

In **Prolog** the computed relations have no mutable state (facts are only asserted once, when loading). The control flow
is the engine's backtracking search: `findall(P, requires(C, P), L)` makes Prolog try every way to prove
`requires/2`. The transitive closure is two clauses: a base case (`prereq(C, P)`) and a recursive case
(`prereq(C, X), requires(X, P)`), with unification binding `X` to each intermediate course. Duplicate paths
produce duplicate answers, which `sort/2` removes. Negation as failure (`\+`) expresses "not passed" and
"no missing prerequisite".

In **SQL** there is no explicit control flow at all; the database engine decides how to evaluate the joins.
The transitive closure is a `WITH RECURSIVE` query in the `all_prerequisites` view: the first `SELECT` is the base
case (direct prerequisites), and the second joins the rows found so far with `prerequisites` again until no new
rows appear. `UNION` (instead of `UNION ALL`) removes duplicates, which also guarantees termination.

So the same idea, "base case plus one more step until nothing new", appears three ways: a loop with a
stack (Python), a recursive rule (Prolog) and a recursive common table expression (SQL).

## Testing and trade-offs

All three solutions pass `check_results.py` for all three reports on both datasets (see `results/check_log.txt`).
I also checked important cases by hand in the test dataset: T001's grade of exactly 4 in U100 counts as passed;
the grade of 3 in U110 does not, so U110 is eligible again (retake); T003 has passed everything and has
0 eligible courses; T004 has no records; and T002 has passed U200 without U100, which still counts as
`already_completed` without implying U100.

*Trade-offs.* Python is the most familiar to read and debug step by step, but it is the longest, and the
logic is mixed with bookkeeping (creating lists and sets, appending rows). Prolog is the closest to the written
rules: each eligibility rule in the specification is about one clause, and recursion over prerequisites is the most
natural there. However, negation as failure and backtracking need care (e.g. `eligible/2` binds `S` and `C`
with `student/1` and `course/1` before `\+` is used). SQL is very concise for set operations, such as
"all student-course pairs" or "no matching row exists", and the database guarantees correctness of joins, but
formatting lists and recursive queries is less readable, and it depends on the SQLite version.

*My choice.* For this problem I would choose **SQL** in a real university system: the data is already tabular, and
the rules are joins and existence tests. Most importantly, the recursive query handles prerequisites inside the
database that would normally store this data anyway. For explaining *why* a course is unavailable, Prolog
is the most expressive, because questions like `status('S001', 'CS301', S)` or `missing('S001', 'CS301', P)`
can be asked directly.
