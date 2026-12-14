"""University Course Eligibility Engine - imperative / procedural solution (Python).

Run from the solution root:
    python3 python_imperative/main.py --data data/example --output results/python/example
"""
import argparse
import csv
import os

PASS_GRADE = 4  # a grade of 4 or higher counts as successfully completed


# ---------- Input: read the CSV files into plain dictionaries, lists and sets ----------

def read_rows(path):
    """Return every row of a CSV file as a dictionary keyed by the header."""
    with open(path, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def load_data(data_dir):
    course_ids = []
    for row in read_rows(os.path.join(data_dir, "courses.csv")):
        course_ids.append(row["course_id"])

    student_ids = []
    for row in read_rows(os.path.join(data_dir, "students.csv")):
        student_ids.append(row["student_id"])

    # direct[course] = list of courses it directly requires
    direct = {}
    for course in course_ids:
        direct[course] = []
    for row in read_rows(os.path.join(data_dir, "prerequisites.csv")):
        direct[row["course_id"]].append(row["required_course_id"])

    # completed[student] = set of courses passed with grade >= PASS_GRADE   (T1)
    completed = {}
    for student in student_ids:
        completed[student] = set()
    for row in read_rows(os.path.join(data_dir, "completions.csv")):
        if int(row["grade"]) >= PASS_GRADE:
            completed[row["student_id"]].add(row["course_id"])

    return sorted(course_ids), sorted(student_ids), direct, completed


# ---------- Computation ----------

def all_prerequisites(course, direct):
    """T4: every direct and indirect prerequisite, found with an explicit stack."""
    found = set()
    stack = list(direct[course])
    while stack:
        current = stack.pop()
        if current not in found:
            found.add(current)
            for required in direct[current]:
                stack.append(required)
    return found


def course_status(course, passed, direct):
    """T3: return (status, missing direct prerequisites) for one student and course."""
    if course in passed:
        return "already_completed", []
    missing = []
    for required in direct[course]:
        if required not in passed:
            missing.append(required)
    if missing:
        return "ineligible", sorted(missing)
    return "eligible", []


def join_ids(ids):
    return "|".join(sorted(ids))


# ---------- Output ----------

def write_csv(path, header, rows):
    with open(path, "w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(header)
        for row in rows:
            writer.writerow(row)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    course_ids, student_ids, direct, completed = load_data(args.data)
    os.makedirs(args.output, exist_ok=True)

    student_rows = []
    eligibility_rows = []
    for student in student_ids:
        eligible = []
        for course in course_ids:
            status, missing = course_status(course, completed[student], direct)
            eligibility_rows.append([student, course, status, join_ids(missing)])
            if status == "eligible":
                eligible.append(course)                                   # T2
        student_rows.append([student, join_ids(completed[student]),       # T5
                             join_ids(eligible), len(eligible)])

    prerequisite_rows = []
    for course in course_ids:
        prerequisite_rows.append([course, join_ids(direct[course]),
                                  join_ids(all_prerequisites(course, direct))])

    write_csv(os.path.join(args.output, "student_report.csv"),
              ["student_id", "completed_courses", "eligible_courses", "eligible_count"],
              student_rows)
    write_csv(os.path.join(args.output, "eligibility.csv"),
              ["student_id", "course_id", "status", "missing_prerequisites"],
              eligibility_rows)
    write_csv(os.path.join(args.output, "prerequisite_report.csv"),
              ["course_id", "direct_prerequisites", "all_prerequisites"],
              prerequisite_rows)
    print("Wrote 3 reports to", args.output)


if __name__ == "__main__":
    main()
