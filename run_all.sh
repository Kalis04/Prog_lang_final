#!/usr/bin/env bash
# Run all three solutions on both datasets and check every result.
# Usage (from the solution root):  bash run_all.sh
set -e
for ds in example test; do
  echo "=== Python (imperative) - $ds"
  python3 python_imperative/main.py --data data/$ds --output results/python/$ds
  python3 check_results.py expected/$ds results/python/$ds

  echo "=== Prolog (logic) - $ds"
  swipl prolog_logic/eligibility.pl data/$ds results/prolog/$ds
  python3 check_results.py expected/$ds results/prolog/$ds

  echo "=== SQL (relational) - $ds"
  bash sql_relational/run.sh data/$ds results/sql/$ds
  python3 check_results.py expected/$ds results/sql/$ds
done
