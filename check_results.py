#!/usr/bin/env python3
"""Compare student CSV reports to supplied expected reports. No solution logic."""
import argparse
import csv
from pathlib import Path
from collections import Counter

SCHEMAS = {
    'student_report.csv': ['student_id', 'completed_courses', 'eligible_courses', 'eligible_count'],
    'eligibility.csv': ['student_id', 'course_id', 'status', 'missing_prerequisites'],
    'prerequisite_report.csv': ['course_id', 'direct_prerequisites', 'all_prerequisites'],
}

def read_rows(path, columns):
    with path.open(encoding='utf-8-sig', newline='') as f:
        reader = csv.reader(f)
        header = next(reader, None)
        if header != columns:
            raise ValueError(f'{path}: expected header {columns}, found {header}')
        rows = Counter()
        for n, row in enumerate(reader, 2):
            if len(row) != len(columns):
                raise ValueError(f'{path}:{n}: expected {len(columns)} fields, found {len(row)}')
            rows[tuple(row)] += 1
        return rows

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('expected', type=Path)
    parser.add_argument('actual', type=Path)
    args = parser.parse_args()
    passed = True
    for name, columns in SCHEMAS.items():
        try:
            expected = read_rows(args.expected / name, columns)
            actual = read_rows(args.actual / name, columns)
            missing, extra = expected - actual, actual - expected
            if missing or extra:
                passed = False
                print(f'FAIL {name}: {sum(missing.values())} missing, {sum(extra.values())} unexpected row(s)')
                for label, rows in [('Missing', missing), ('Unexpected', extra)]:
                    for row, count in list(rows.items())[:5]:
                        print(f'  {label} ({count}): {row}')
            else:
                print(f'PASS {name}: {sum(actual.values())} rows')
        except (OSError, ValueError, UnicodeError, csv.Error) as e:
            print(f'FAIL {name}: {e}')
            passed = False
    return 0 if passed else 1

if __name__ == '__main__':
    raise SystemExit(main())
