-- ============================================================
-- ADVANCED SQL PRACTICE - SESSION 2
-- Database: MySQL 8.0+
-- Topics: CTEs, Recursive CTEs, Window Functions, Ranking,
--         LAG/LEAD, Aggregates, Conditional Aggregation,
--         Analytical Queries and Practical SQL Queries.
--
-- Uses the same Employee and Department dataset as Session 1.
-- Run this file from top to bottom.
-- ============================================================

CREATE DATABASE IF NOT EXISTS Advanced_SQL_Practice;
USE Advanced_SQL_Practice;

-- Reset tables so this script can be run more than once.
DROP TABLE IF EXISTS Employee;
DROP TABLE IF EXISTS Department;

-- ============================================================
-- 1. CREATE TABLES
-- ============================================================

CREATE TABLE Department (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(50),
    location VARCHAR(50)
);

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
-- 2. INSERT SAMPLE DATA
-- Five departments; Legal intentionally has no employees.
-- Dev intentionally has no department.
-- Managers are inserted before their reporting employees.
-- ============================================================

INSERT INTO Department (dept_id, dept_name, location)
VALUES
    (1, 'IT', 'Delhi'),
    (2, 'HR', 'Mumbai'),
    (3, 'Finance', 'Delhi'),
    (4, 'Sales', 'Chandigarh'),
    (5, 'Legal', 'Pune');

INSERT INTO Employee
    (emp_id, emp_name, salary, dept_id, manager_id, commission, hire_date)
VALUES
    (101, 'Asha',   95000.00, 1, NULL, 12000.00, '2020-01-15'),
    (105, 'Vikram', 78000.00, 2, NULL, NULL,     '2020-03-10'),
    (109, 'Neha',   88000.00, 3, NULL, 10000.00, '2019-06-20'),
    (113, 'Karan',  72000.00, 4, NULL, 5000.00,  '2021-02-05');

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
    (114, 'Dev',   50000.00, NULL, 101, NULL,  '2024-01-05');

-- Verify the data.
SELECT * FROM Department ORDER BY dept_id;
SELECT * FROM Employee ORDER BY emp_id;


-- ============================================================
-- 3. COMMON TABLE EXPRESSIONS (CTEs)
-- A CTE is a named temporary result set available to one statement.
-- ============================================================

-- 3.1 Basic CTE:
-- Employees earning above their department's average salary.
WITH dept_avg AS (
    SELECT dept_id, AVG(salary) AS avg_sal
    FROM Employee
    GROUP BY dept_id
)
SELECT e.emp_name, e.salary, d.avg_sal
FROM Employee AS e
JOIN dept_avg AS d
    ON d.dept_id = e.dept_id
WHERE e.salary > d.avg_sal;

-- 3.2 Multiple CTEs in one WITH clause.
WITH dept_avg AS (
    SELECT dept_id, AVG(salary) AS avg_sal
    FROM Employee
    GROUP BY dept_id
),
dept_count AS (
    SELECT dept_id, COUNT(*) AS total_employees
    FROM Employee
    GROUP BY dept_id
)
SELECT
    d.dept_name,
    da.avg_sal,
    dc.total_employees
FROM Department AS d
LEFT JOIN dept_avg AS da
    ON da.dept_id = d.dept_id
LEFT JOIN dept_count AS dc
    ON dc.dept_id = d.dept_id
ORDER BY d.dept_id;


-- ============================================================
-- 4. RECURSIVE CTE
-- Anchor query: employees without managers.
-- Recursive query: employees reporting to the previous level.
-- ============================================================

WITH RECURSIVE org AS (
    -- Anchor member
    SELECT
        emp_id,
        emp_name,
        manager_id,
        1 AS lvl
    FROM Employee
    WHERE manager_id IS NULL

    UNION ALL

    -- Recursive member
    SELECT
        e.emp_id,
        e.emp_name,
        e.manager_id,
        o.lvl + 1
    FROM Employee AS e
    JOIN org AS o
        ON e.manager_id = o.emp_id
)
SELECT *
FROM org
ORDER BY lvl, emp_id;


-- ============================================================
-- 5. WINDOW FUNCTIONS
-- Window functions calculate across related rows while preserving
-- individual employee records.
-- ============================================================

-- 5.1 PARTITION BY:
-- Show each employee with the average salary of their department.
SELECT
    emp_id,
    emp_name,
    dept_id,
    salary,
    AVG(salary) OVER (
        PARTITION BY dept_id
    ) AS department_avg_salary
FROM Employee
ORDER BY dept_id, emp_id;

-- 5.2 GROUP BY comparison:
-- GROUP BY returns one row per department.
SELECT
    dept_id,
    AVG(salary) AS department_avg_salary
FROM Employee
GROUP BY dept_id;


-- ============================================================
-- 6. RANKING FUNCTIONS
-- ROW_NUMBER: unique sequential number.
-- RANK: ties share rank; next rank is skipped.
-- DENSE_RANK: ties share rank; next rank is not skipped.
-- ============================================================

-- Rank employees by salary within each department.
-- emp_id is included as a tie-breaker for deterministic ROW_NUMBER.
-- RANK and DENSE_RANK still rank by salary only.
SELECT
    dept_id,
    emp_name,
    salary,
    ROW_NUMBER() OVER (
        PARTITION BY dept_id
        ORDER BY salary DESC, emp_id
    ) AS rn,
    RANK() OVER (
        PARTITION BY dept_id
        ORDER BY salary DESC
    ) AS rnk,
    DENSE_RANK() OVER (
        PARTITION BY dept_id
        ORDER BY salary DESC
    ) AS drnk
FROM Employee
ORDER BY dept_id, salary DESC, emp_id;


-- ============================================================
-- 7. ANALYTICAL WINDOW FUNCTIONS: LAG() AND LEAD()
-- LAG retrieves a previous row's value.
-- LEAD retrieves a subsequent row's value.
-- ============================================================

-- Previous and next employee salary by hiring date within each dept.
SELECT
    emp_name,
    dept_id,
    hire_date,
    salary,
    LAG(salary) OVER w AS prev_sal,
    LEAD(salary) OVER w AS next_sal
FROM Employee
WINDOW w AS (
    PARTITION BY dept_id
    ORDER BY hire_date, emp_id
)
ORDER BY dept_id, hire_date, emp_id;

-- Example with offset and default value:
SELECT
    emp_name,
    hire_date,
    salary,
    LAG(salary, 1, 0) OVER (
        PARTITION BY dept_id
        ORDER BY hire_date, emp_id
    ) AS previous_salary_or_zero
FROM Employee
ORDER BY dept_id, hire_date, emp_id;


-- ============================================================
-- 8. AGGREGATE FUNCTIONS
-- COUNT(*), COUNT(column), SUM(), AVG(), MIN(), MAX()
-- ============================================================

-- Overall employee salary summary.
SELECT
    COUNT(*) AS total_rows,
    COUNT(salary) AS employees_with_salary,
    SUM(salary) AS total_salary,
    AVG(salary) AS average_salary,
    MIN(salary) AS minimum_salary,
    MAX(salary) AS maximum_salary
FROM Employee;

-- Commission summary demonstrates how aggregates ignore NULL values.
SELECT
    COUNT(*) AS total_employees,
    COUNT(commission) AS employees_with_commission,
    SUM(commission) AS total_commission,
    AVG(commission) AS average_commission,
    MIN(commission) AS minimum_commission,
    MAX(commission) AS maximum_commission
FROM Employee;


-- ============================================================
-- 9. CONDITIONAL AGGREGATION
-- Count total, high-salary and other employees per department.
-- Employees with NULL salary would be counted in total only.
-- ============================================================

SELECT
    dept_id,
    COUNT(*) AS total,
    SUM(CASE WHEN salary >= 80000 THEN 1 ELSE 0 END) AS high,
    SUM(CASE WHEN salary < 80000 THEN 1 ELSE 0 END) AS other
FROM Employee
GROUP BY dept_id
ORDER BY dept_id;


-- ============================================================
-- 10. ANALYTICAL QUERIES
-- ============================================================

-- 10.1 Department-wise salary comparison:
-- Difference between each employee's salary and department average.
SELECT
    emp_name,
    dept_id,
    salary,
    salary - AVG(salary) OVER (
        PARTITION BY dept_id
    ) AS above_avg
FROM Employee
ORDER BY dept_id, emp_id;


-- 10.2 Running total of salaries by hiring date.
-- ROWS frame calculates the cumulative sum row by row.
SELECT
    emp_id,
    emp_name,
    hire_date,
    salary,
    SUM(salary) OVER (
        ORDER BY hire_date, emp_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_total
FROM Employee
ORDER BY hire_date, emp_id;


-- ============================================================
-- 11. PRACTICAL SQL QUERIES
-- ============================================================

-- 11.1 Department-wise salary ranking:
-- Rank employees within each department without skipping ranks.
SELECT
    dept_id,
    emp_name,
    salary,
    DENSE_RANK() OVER (
        PARTITION BY dept_id
        ORDER BY salary DESC
    ) AS rnk
FROM Employee
ORDER BY dept_id, rnk, emp_id;


-- 11.2 Second-highest distinct salary in the company.
SELECT MAX(salary) AS second_highest
FROM Employee
WHERE salary < (
    SELECT MAX(salary)
    FROM Employee
);


-- 11.2 (Alternative) Second-highest distinct salary using DENSE_RANK.
WITH ranked_salaries AS (
    SELECT
        salary,
        DENSE_RANK() OVER (ORDER BY salary DESC) AS salary_rank
    FROM Employee
)
SELECT DISTINCT salary AS second_highest
FROM ranked_salaries
WHERE salary_rank = 2;


-- 11.3 Salary difference with previously hired employee
-- within the same department.
SELECT
    emp_name,
    dept_id,
    hire_date,
    salary,
    salary - LAG(salary) OVER w AS diff
FROM Employee
WINDOW w AS (
    PARTITION BY dept_id
    ORDER BY hire_date, emp_id
)
ORDER BY dept_id, hire_date, emp_id;


-- 11.4 Department-wise salary summary:
-- Departments with average salary above 50000.
SELECT
    d.dept_name,
    COUNT(*) AS emp_cnt,
    SUM(e.salary) AS total_sal,
    ROUND(AVG(e.salary), 2) AS avg_sal,
    MAX(e.salary) AS max_sal
FROM Employee AS e
JOIN Department AS d
    ON d.dept_id = e.dept_id
GROUP BY d.dept_id, d.dept_name
HAVING AVG(e.salary) > 50000
ORDER BY avg_sal DESC;


-- 11.5 Top two distinct salary levels per department.
-- DENSE_RANK includes all employees tied at either salary level.
WITH ranked AS (
    SELECT
        dept_id,
        emp_name,
        salary,
        DENSE_RANK() OVER (
            PARTITION BY dept_id
            ORDER BY salary DESC
        ) AS rnk
    FROM Employee
)
SELECT
    dept_id,
    emp_name,
    salary
FROM ranked
WHERE rnk <= 2
ORDER BY dept_id, salary DESC, emp_name;


-- Alternative: At most two employees per department.
-- ROW_NUMBER uses emp_id as a deterministic tie-breaker.
WITH ranked AS (
    SELECT
        dept_id,
        emp_name,
        salary,
        ROW_NUMBER() OVER (
            PARTITION BY dept_id
            ORDER BY salary DESC, emp_id
        ) AS rn
    FROM Employee
)
SELECT
    dept_id,
    emp_name,
    salary
FROM ranked
WHERE rn <= 2
ORDER BY dept_id, rn;


-- ============================================================
-- END OF SESSION 2 ADVANCED SQL PRACTICE FILE
-- ============================================================
