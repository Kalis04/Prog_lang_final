% University Course Eligibility Engine - logic programming solution (SWI-Prolog).
%
% Run from the solution root:
%     swipl prolog_logic/eligibility.pl data/example results/prolog/example

:- use_module(library(csv)).
:- initialization(main, main).

:- dynamic course/1, student/1, prereq/2, grade/3.

% ---------- Facts: the CSV adapter turns each row into a fact ----------
%   course(C).            C is a course
%   student(S).           S is a student
%   prereq(C, P).         course C directly requires course P
%   grade(S, C, G).       student S received grade G in course C

load_dataset(Dir) :-
    retractall(course(_)), retractall(student(_)),
    retractall(prereq(_, _)), retractall(grade(_, _, _)),
    rows(Dir, 'courses.csv', Courses),
    forall(member(row(C, _, _), Courses), assertz(course(C))),
    rows(Dir, 'students.csv', Students),
    forall(member(row(S, _), Students), assertz(student(S))),
    rows(Dir, 'prerequisites.csv', Prereqs),
    forall(member(row(C, P), Prereqs), assertz(prereq(C, P))),
    rows(Dir, 'completions.csv', Grades),
    forall(member(row(S, C, G), Grades),
           ( atom_number(G, N), assertz(grade(S, C, N)) )).

% rows(+Dir, +File, -Rows): CSV rows without the header; every field is an atom.
rows(Dir, File, Rows) :-
    atomic_list_concat([Dir, '/', File], Path),
    csv_read_file(Path, [_Header | Rows], [convert(false)]).

% ---------- Rules ----------

% T1: a course is passed with a grade of 4 or higher.
passed(S, C) :- grade(S, C, G), G >= 4.

% P is a direct prerequisite of C that student S has not passed.
missing(S, C, P) :- prereq(C, P), \+ passed(S, P).

% T3: exactly one status holds for every student-course pair.
status(S, C, already_completed) :- passed(S, C).
status(S, C, ineligible)        :- \+ passed(S, C), missing(S, C, _).
status(S, C, eligible)          :- \+ passed(S, C), \+ missing(S, C, _).

% T2: eligible courses.
eligible(S, C) :- student(S), course(C), status(S, C, eligible).

% T4: recursive (transitive) prerequisite relation.
requires(C, P) :- prereq(C, P).
requires(C, P) :- prereq(C, X), requires(X, P).

% ---------- Queries collected into sorted, duplicate-free lists ----------
% sort/2 orders atoms alphabetically and removes duplicates.

completed_list(S, L)     :- findall(C, passed(S, C), L0), sort(L0, L).
eligible_list(S, L)      :- findall(C, eligible(S, C), L0), sort(L0, L).
missing_list(S, C, L)    :- findall(P, missing(S, C, P), L0), sort(L0, L).
direct_list(C, L)        :- findall(P, prereq(C, P), L0), sort(L0, L).
all_prereqs_list(C, L)   :- findall(P, requires(C, P), L0), sort(L0, L).

ids(List, Field) :- atomic_list_concat(List, '|', Field).

% ---------- Reports ----------

student_row(row(S, Done, Elig, N)) :-
    student(S),
    completed_list(S, D), ids(D, Done),
    eligible_list(S, E), ids(E, Elig), length(E, N).

eligibility_row(row(S, C, Status, Missing)) :-
    student(S), course(C), status(S, C, Status),
    (   Status == ineligible
    ->  missing_list(S, C, M), ids(M, Missing)
    ;   Missing = ''
    ).

prerequisite_row(row(C, Direct, All)) :-
    course(C),
    direct_list(C, D), ids(D, Direct),
    all_prereqs_list(C, A), ids(A, All).

write_report(Out, File, Header, Goal, Template) :-
    findall(Template, Goal, Rows0),
    sort(Rows0, Rows),                       % rows sorted by their ID columns
    atomic_list_concat([Out, '/', File], Path),
    csv_write_file(Path, [Header | Rows]).

main :-
    current_prolog_flag(argv, [Dir, Out]),
    load_dataset(Dir),
    make_directory_path(Out),
    write_report(Out, 'student_report.csv',
                 row(student_id, completed_courses, eligible_courses, eligible_count),
                 student_row(R1), R1),
    write_report(Out, 'eligibility.csv',
                 row(student_id, course_id, status, missing_prerequisites),
                 eligibility_row(R2), R2),
    write_report(Out, 'prerequisite_report.csv',
                 row(course_id, direct_prerequisites, all_prerequisites),
                 prerequisite_row(R3), R3),
    format("Wrote 3 reports to ~w~n", [Out]).
