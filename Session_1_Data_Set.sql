-- ============================================================
-- ADVANCED SQL PRACTICE DATASET
-- Database: MySQL 8.0.31+
-- Tables: Employee, Department
--
-- Topics:
--   Joins, Self Join, Cross Join, Subqueries, Set Operations,
--   EXISTS / NOT EXISTS, CASE WHEN, NULL Handling, Aggregates
--
-- Run this file in MySQL Workbench or the MySQL command line.
-- ============================================================


-- ============================================================
-- 1. CREATE DATABASE
-- ============================================================

CREATE DATABASE IF NOT EXISTS Advanced_SQL_Practice;
USE Advanced_SQL_Practice;


-- ============================================================
-- 2. RESET TABLES (SAFE TO RE-RUN)
-- Drop child table before parent table because of foreign keys.
-- ============================================================

DROP TABLE IF EXISTS Employee;
DROP TABLE IF EXISTS Department;


-- ============================================================
-- 3. CREATE DEPARTMENT TABLE
-- ============================================================

CREATE TABLE Department (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(50),
    location VARCHAR(50)
);


-- ============================================================
-- 4. INSERT DEPARTMENT RECORDS
-- Legal intentionally has no employees for NOT EXISTS practice.
-- ============================================================

INSERT INTO Department (dept_id, dept_name, location)
VALUES
    (1, 'IT', 'Delhi'),
    (2, 'HR', 'Mumbai'),
    (3, 'Finance', 'Delhi'),
    (4, 'Sales', 'Chandigarh'),
    (5, 'Legal', 'Pune');


-- ============================================================
-- 5. CREATE EMPLOYEE TABLE
-- dept_id references Department.
-- manager_id references Employee (self-referencing foreign key).
-- ============================================================

CREATE TABLE Employee (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(50),
    salary DECIMAL(10,2),
    dept_id INT,
    manager_id INT,
    commission DECIMAL(10,2),
    hire_date DATE,

    CONSTRAINT fk_employee_department
        FOREIGN KEY (dept_id)
        REFERENCES Department(dept_id),

    CONSTRAINT fk_employee_manager
        FOREIGN KEY (manager_id)
        REFERENCES Employee(emp_id)
);


-- ============================================================
-- 6. INSERT MANAGERS FIRST
-- Managers have manager_id = NULL.
-- ============================================================

INSERT INTO Employee
    (emp_id, emp_name, salary, dept_id, manager_id, commission, hire_date)
VALUES
    (101, 'Asha',   95000.00, 1, NULL, 12000.00, '2020-01-15'),
    (105, 'Vikram', 78000.00, 2, NULL, NULL,     '2020-03-10'),
    (109, 'Neha',   88000.00, 3, NULL, 10000.00, '2019-06-20'),
    (113, 'Karan',  72000.00, 4, NULL, 5000.00,  '2021-02-05');


-- ============================================================
-- 7. INSERT REMAINING EMPLOYEES
-- Their reporting managers already exist.
-- ============================================================

INSERT INTO Employee
    (emp_id, emp_name, salary, dept_id, manager_id, commission, hire_date)
VALUES
    (102, 'Akash', 65000.00, 1, 101, NULL,     '2021-04-12'),
    (103, 'Rahul', 48000.00, 1, 101, 3000.00,  '2022-05-18'),
    (104, 'Priya', 52000.00, 1, 101, 4000.00,  '2023-01-10'),

    (106, 'Sneha', 42000.00, 2, 105, NULL,     '2022-08-15'),
    (107, 'Amit',  35000.00, 2, 105, 1500.00,  '2023-03-22'),

    (108, 'Riya',  62000.00, 3, 109, NULL,     '2021-09-11'),
    (110, 'John',  45000.00, 3, 109, 2500.00,  '2022-11-30'),

    (111, 'Meera', 39000.00, 4, 113, NULL,     '2023-07-14'),
    (112, 'Arjun', 55000.00, 4, 113, 2000.00,  '2022-02-25'),

    -- Dev has no department, for LEFT JOIN / NULL practice.
    (114, 'Dev',   50000.00, NULL, 101, NULL,  '2024-01-05');


-- ============================================================
-- 8. VERIFY DATASET
-- Expected: 5 departments and 14 employees.
-- ============================================================

SELECT * FROM Department ORDER BY dept_id;
SELECT * FROM Employee ORDER BY emp_id;

SELECT COUNT(*) AS total_departments FROM Department;
SELECT COUNT(*) AS total_employees FROM Employee;


-- ============================================================
-- 9. ADVANCED SQL JOINS
-- ============================================================

-- 9.1 INNER JOIN: Employees with matching department details.
SELECT
    e.emp_id,
    e.emp_name,
    d.dept_name,
    d.location
FROM Employee AS e
INNER JOIN Department AS d
    ON e.dept_id = d.dept_id;


-- 9.2 LEFT JOIN: All employees, including those without a department.
SELECT
    e.emp_name,
    d.dept_name
FROM Employee AS e
LEFT JOIN Department AS d
    ON e.dept_id = d.dept_id;


-- 9.3 RIGHT JOIN: All departments, including departments without employees.
SELECT
    e.emp_name,
    d.dept_name
FROM Employee AS e
RIGHT JOIN Department AS d
    ON e.dept_id = d.dept_id;


-- 9.4 FULL OUTER JOIN simulation in MySQL using LEFT JOIN + RIGHT JOIN.
-- UNION removes duplicate matching rows.
SELECT
    e.emp_id,
    e.emp_name,
    d.dept_id,
    d.dept_name
FROM Employee AS e
LEFT JOIN Department AS d
    ON e.dept_id = d.dept_id

UNION

SELECT
    e.emp_id,
    e.emp_name,
    d.dept_id,
    d.dept_name
FROM Employee AS e
RIGHT JOIN Department AS d
    ON e.dept_id = d.dept_id;


-- 9.5 Complex JOIN: Employees earning above 50000,
-- with department and manager names.
SELECT
    e.emp_name,
    d.dept_name,
    m.emp_name AS manager
FROM Employee AS e
INNER JOIN Department AS d
    ON d.dept_id = e.dept_id
LEFT JOIN Employee AS m
    ON m.emp_id = e.manager_id
WHERE e.salary > 50000;


-- 9.6 SELF JOIN: Employees and their reporting managers.
SELECT
    e.emp_name AS employee,
    m.emp_name AS manager
FROM Employee AS e
LEFT JOIN Employee AS m
    ON e.manager_id = m.emp_id;


-- 9.7 CROSS JOIN: Every employee paired with every department.
SELECT
    e.emp_name,
    d.dept_name
FROM Employee AS e
CROSS JOIN Department AS d;


-- ============================================================
-- 10. SUBQUERIES AND NESTED QUERIES
-- ============================================================

-- 10.1 Non-correlated subquery:
-- Employees earning above the company-wide average salary.
SELECT
    emp_name,
    salary
FROM Employee
WHERE salary > (
    SELECT AVG(salary)
    FROM Employee
);


-- 10.2 Correlated subquery:
-- Employees earning above their respective department average.
SELECT
    e.emp_name,
    e.salary,
    e.dept_id
FROM Employee AS e
WHERE e.dept_id IS NOT NULL
  AND e.salary > (
      SELECT AVG(s.salary)
      FROM Employee AS s
      WHERE s.dept_id = e.dept_id
  );


-- 10.3 Nested subquery:
-- Employees earning above the average salary of employees
-- working in departments located in Delhi.
SELECT
    emp_name,
    salary
FROM Employee
WHERE salary > (
    SELECT AVG(salary)
    FROM Employee
    WHERE dept_id IN (
        SELECT dept_id
        FROM Department
        WHERE location = 'Delhi'
    )
);


-- ============================================================
-- 11. SET OPERATIONS
-- MySQL INTERSECT and EXCEPT require MySQL 8.0.31 or later.
-- Each SELECT in a set operation must return compatible columns.
-- ============================================================

-- 11.1 UNION: Distinct department IDs from both tables.
SELECT dept_id FROM Employee
UNION
SELECT dept_id FROM Department;


-- 11.2 UNION ALL: Department IDs from both tables, retaining duplicates.
SELECT dept_id FROM Employee
UNION ALL
SELECT dept_id FROM Department;


-- 11.3 INTERSECT: Department IDs present in both tables.
SELECT dept_id FROM Employee
WHERE dept_id IS NOT NULL
INTERSECT
SELECT dept_id FROM Department;


-- 11.4 EXCEPT: Departments that have no employees.
SELECT dept_id FROM Department
EXCEPT
SELECT dept_id FROM Employee
WHERE dept_id IS NOT NULL;


-- ============================================================
-- 12. EXISTS AND NOT EXISTS
-- ============================================================

-- 12.1 EXISTS: Departments having at least one employee.
SELECT
    d.dept_id,
    d.dept_name
FROM Department AS d
WHERE EXISTS (
    SELECT 1
    FROM Employee AS e
    WHERE e.dept_id = d.dept_id
);


-- 12.2 NOT EXISTS: Departments without employees.
SELECT
    d.dept_id,
    d.dept_name
FROM Department AS d
WHERE NOT EXISTS (
    SELECT 1
    FROM Employee AS e
    WHERE e.dept_id = d.dept_id
);


-- ============================================================
-- 13. CASE WHEN
-- ============================================================

-- 13.1 Categorize employees based on salary.
SELECT
    emp_name,
    salary,
    CASE
        WHEN salary >= 80000 THEN 'High'
        WHEN salary >= 50000 THEN 'Medium'
        ELSE 'Low'
    END AS salary_band
FROM Employee;


-- ============================================================
-- 14. NULL HANDLING
-- ============================================================

-- 14.1 COALESCE: Replace NULL commission with zero.
-- NULLIF: Return NULL when commission is zero, preventing division by zero.
-- IS NULL: Find employees without a reporting manager.
SELECT
    emp_name,
    COALESCE(commission, 0) AS commission,
    salary / NULLIF(commission, 0) AS salary_commission_ratio
FROM Employee
WHERE manager_id IS NULL;


-- 14.2 Find employees whose department is NULL.
SELECT *
FROM Employee
WHERE dept_id IS NULL;


-- 14.3 Find employees whose department is not NULL.
SELECT *
FROM Employee
WHERE dept_id IS NOT NULL;


-- 14.4 Aggregate functions and NULL behaviour.
SELECT
    COUNT(*) AS total_rows,
    COUNT(commission) AS employees_with_commission,
    SUM(commission) AS total_commission,
    AVG(commission) AS average_commission
FROM Employee;


-- ============================================================
-- 15. PRACTICAL COMBINED QUERIES
-- ============================================================

-- 15.1 JOIN + CASE + COALESCE:
-- Employee names, department names and salary categories.
SELECT
    e.emp_name,
    COALESCE(d.dept_name, 'Unassigned') AS dept,
    CASE
        WHEN e.salary >= 80000 THEN 'High'
        ELSE 'Standard'
    END AS salary_band
FROM Employee AS e
LEFT JOIN Department AS d
    ON d.dept_id = e.dept_id;


-- 15.2 JOIN + Correlated Subquery:
-- Employees earning above their department average.
SELECT
    e.emp_name,
    d.dept_name,
    e.salary
FROM Employee AS e
INNER JOIN Department AS d
    ON d.dept_id = e.dept_id
WHERE e.salary > (
    SELECT AVG(s.salary)
    FROM Employee AS s
    WHERE s.dept_id = e.dept_id
);


-- 15.3 CASE + EXISTS:
-- Identify employees who manage at least one other employee.
SELECT
    e.emp_name,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM Employee AS r
            WHERE r.manager_id = e.emp_id
        )
        THEN 'Manager'
        ELSE 'Individual'
    END AS role
FROM Employee AS e;


-- ============================================================
-- 16. ADDITIONAL GROUP BY / HAVING PRACTICE
-- ============================================================

-- 16.1 Number of employees in each department.
SELECT
    dept_id,
    COUNT(*) AS total_employees
FROM Employee
GROUP BY dept_id;


-- 16.2 Total salary paid by each department.
SELECT
    dept_id,
    SUM(salary) AS total_salary
FROM Employee
GROUP BY dept_id;


-- 16.3 Average salary in each department.
SELECT
    dept_id,
    AVG(salary) AS average_salary
FROM Employee
GROUP BY dept_id;


-- 16.4 Departments having more than two employees.
SELECT
    dept_id,
    COUNT(*) AS total_employees
FROM Employee
GROUP BY dept_id
HAVING COUNT(*) > 2;


-- 16.5 Department-wise total salary, highest total first.
SELECT
    dept_id,
    SUM(salary) AS total_salary
FROM Employee
GROUP BY dept_id
ORDER BY total_salary DESC;


-- ============================================================
-- END OF ADVANCED SQL PRACTICE FILE
-- ============================================================
