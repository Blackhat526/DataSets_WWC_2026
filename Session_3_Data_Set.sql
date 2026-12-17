-- ============================================================================
-- Relational Modelling, Keys, Integrity Constraints & Normalization (SQL)
-- ============================================================================
-- Base Schemas:
--   Department(dept_id, dept_name)
--   Student(student_id, student_name, dept_id)
--   Course(course_id, course_title)
--   Enrollment(student_id, course_id, grade)
-- ============================================================================


-- ----------------------------------------------------------------------------
-- 0. Supporting Base Tables (Required for Foreign Key References)
-- ----------------------------------------------------------------------------

CREATE TABLE Department (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(60) NOT NULL
);

CREATE TABLE Course (
    course_id INT PRIMARY KEY,
    course_title VARCHAR(100) NOT NULL
);


-- ----------------------------------------------------------------------------
-- 2. Keys and Integrity Constraints
-- ----------------------------------------------------------------------------

-- Primary, Candidate (UNIQUE), and Foreign Keys
CREATE TABLE Student (
    student_id INT PRIMARY KEY,
    email VARCHAR(80) NOT NULL UNIQUE,
    student_name VARCHAR(60) NOT NULL,
    dept_id INT NOT NULL,
    FOREIGN KEY (dept_id)
        REFERENCES Department(dept_id)
);

-- Composite Primary Key (Junction table for M:N relationship)
CREATE TABLE Enrollment (
    student_id INT,
    course_id INT,
    grade CHAR(2),
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id)
        REFERENCES Student(student_id),
    FOREIGN KEY (course_id)
        REFERENCES Course(course_id)
);


-- ----------------------------------------------------------------------------
-- 5. First Normal Form (1NF)
-- ----------------------------------------------------------------------------

-- Separating multi-valued phone numbers into an atomic child table
CREATE TABLE StudentPhone (
    student_id INT,
    phone VARCHAR(15),
    PRIMARY KEY (student_id, phone),
    FOREIGN KEY (student_id)
        REFERENCES Student(student_id)
);


-- ----------------------------------------------------------------------------
-- 6. Second Normal Form (2NF)
-- ----------------------------------------------------------------------------

-- Reconstructing the unnormalized Enrollment relation via lossless joins
SELECT e.student_id, e.course_id,
       s.student_name, c.course_title, e.grade
FROM Enrollment e
JOIN Student s ON s.student_id = e.student_id
JOIN Course c ON c.course_id = e.course_id;


-- ----------------------------------------------------------------------------
-- 7. Third Normal Form (3NF)
-- ----------------------------------------------------------------------------

-- Migrating transitive dependency (student_id -> dept_id -> dept_name)
-- Note: Assumes an unnormalized Student table with dept_name exists and
-- Department has not yet been created.

/*
CREATE TABLE Department AS
SELECT DISTINCT dept_id, dept_name
FROM Student;

ALTER TABLE Department
ADD PRIMARY KEY (dept_id);

ALTER TABLE Student
DROP COLUMN dept_name;

ALTER TABLE Student
ADD FOREIGN KEY (dept_id)
REFERENCES Department(dept_id);
*/


-- ----------------------------------------------------------------------------
-- 8. Boyce-Codd Normal Form (BCNF)
-- ----------------------------------------------------------------------------

-- Decomposition of Teaching(student_id, course_id, instructor)
-- where instructor -> course_id (instructor is not a super key)

CREATE TABLE InstructorCourse (
    instructor VARCHAR(40) PRIMARY KEY,
    course_id INT
);

CREATE TABLE StudentInstructor (
    student_id INT,
    instructor VARCHAR(40),
    PRIMARY KEY (student_id, instructor),
    FOREIGN KEY (instructor)
        REFERENCES InstructorCourse(instructor)
);
