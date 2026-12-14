-- University Course Eligibility Engine - relational / declarative solution (SQLite).
-- The tables courses, students, prerequisites and completions are loaded from CSV by run.sh.
-- Every computation below is a view; run.sh exports the three report views to CSV.

-- T1: successfully completed courses (grade 4 or higher).
CREATE VIEW passed AS
SELECT student_id, course_id
FROM completions
WHERE CAST(grade AS INTEGER) >= 4;

-- Every student-course pair.
CREATE VIEW pairs AS
SELECT s.student_id, c.course_id
FROM students s CROSS JOIN courses c;

-- Direct prerequisites that a student has not passed, for every pair.
CREATE VIEW missing AS
SELECT pr.student_id, pr.course_id, p.required_course_id
FROM pairs pr
JOIN prerequisites p ON p.course_id = pr.course_id
WHERE NOT EXISTS (SELECT 1 FROM passed d
                  WHERE d.student_id = pr.student_id
                    AND d.course_id  = p.required_course_id);

-- T3: status of every pair.
CREATE VIEW status AS
SELECT pr.student_id, pr.course_id,
       CASE
         WHEN EXISTS (SELECT 1 FROM passed d
                      WHERE d.student_id = pr.student_id AND d.course_id = pr.course_id)
           THEN 'already_completed'
         WHEN EXISTS (SELECT 1 FROM missing m
                      WHERE m.student_id = pr.student_id AND m.course_id = pr.course_id)
           THEN 'ineligible'
         ELSE 'eligible'
       END AS status
FROM pairs pr;

-- T4: transitive prerequisites with a recursive query.
-- UNION (not UNION ALL) removes duplicate ancestors reached by different paths.
CREATE VIEW all_prerequisites AS
WITH RECURSIVE ancestor(course_id, required_course_id) AS (
    SELECT course_id, required_course_id FROM prerequisites
  UNION
    SELECT a.course_id, p.required_course_id
    FROM ancestor a
    JOIN prerequisites p ON p.course_id = a.required_course_id
)
SELECT course_id, required_course_id FROM ancestor;

-- ---------- Reports ----------
-- group_concat joins the IDs with '|'; the inner SELECT ... ORDER BY puts them in sorted order first.

-- Report B (T3)
CREATE VIEW eligibility_report AS
SELECT st.student_id, st.course_id, st.status,
       CASE WHEN st.status = 'ineligible'
            THEN (SELECT group_concat(required_course_id, '|')
                  FROM (SELECT m.required_course_id FROM missing m
                        WHERE m.student_id = st.student_id AND m.course_id = st.course_id
                        ORDER BY m.required_course_id))
            ELSE ''
       END AS missing_prerequisites
FROM status st
ORDER BY st.student_id, st.course_id;

-- Report A (T1, T2, T5)
CREATE VIEW student_report AS
SELECT s.student_id,
       COALESCE((SELECT group_concat(course_id, '|')
                 FROM (SELECT d.course_id FROM passed d
                       WHERE d.student_id = s.student_id
                       ORDER BY d.course_id)), '') AS completed_courses,
       COALESCE((SELECT group_concat(course_id, '|')
                 FROM (SELECT st.course_id FROM status st
                       WHERE st.student_id = s.student_id AND st.status = 'eligible'
                       ORDER BY st.course_id)), '') AS eligible_courses,
       (SELECT COUNT(*) FROM status st
        WHERE st.student_id = s.student_id AND st.status = 'eligible') AS eligible_count
FROM students s
ORDER BY s.student_id;

-- Report C (T4)
CREATE VIEW prerequisite_report AS
SELECT c.course_id,
       COALESCE((SELECT group_concat(required_course_id, '|')
                 FROM (SELECT p.required_course_id FROM prerequisites p
                       WHERE p.course_id = c.course_id
                       ORDER BY p.required_course_id)), '') AS direct_prerequisites,
       COALESCE((SELECT group_concat(required_course_id, '|')
                 FROM (SELECT a.required_course_id FROM all_prerequisites a
                       WHERE a.course_id = c.course_id
                       ORDER BY a.required_course_id)), '') AS all_prerequisites
FROM courses c
ORDER BY c.course_id;
