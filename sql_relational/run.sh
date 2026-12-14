#!/usr/bin/env bash
# Load one dataset into an in-memory SQLite database, run eligibility.sql, export the reports.
# Usage (from the solution root):  bash sql_relational/run.sh data/example results/sql/example
set -e
DATA="$1"
OUT="$2"
SQL_DIR="$(dirname "$0")"
mkdir -p "$OUT"

sqlite3 :memory: <<EOF
.import --csv $DATA/courses.csv courses
.import --csv $DATA/students.csv students
.import --csv $DATA/prerequisites.csv prerequisites
.import --csv $DATA/completions.csv completions
.read $SQL_DIR/eligibility.sql
.headers on
.mode csv
.output $OUT/student_report.csv
SELECT * FROM student_report;
.output $OUT/eligibility.csv
SELECT * FROM eligibility_report;
.output $OUT/prerequisite_report.csv
SELECT * FROM prerequisite_report;
EOF
echo "Wrote 3 reports to $OUT"
