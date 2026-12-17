-- ============================================================
-- ADVANCED NORMALIZATION (4NF, 5NF), DATA INTEGRITY,
-- REAL-WORLD SCHEMA DESIGN, EVOLUTION & PARTITIONING DATASET
-- Database: MySQL 8.0.31+
-- Tables: CourseTeacher, CourseBook, SupplierPart, SupplierProject,
--         PartProject, Customer, Product, Orders, OrderItem,
--         sales_report, order_log
--
-- Topics:
--   Multivalued Dependencies (4NF), Join Dependencies (5NF),
--   Denormalization (OLAP Reporting), Entity/Referential/Domain
--   Integrity (CHECK, ON DELETE CASCADE/RESTRICT), Surrogate vs
--   Natural Keys, E-Commerce Schema, Schema Evolution & Indexing,
--   Range Partitioning
--
-- Run this file in MySQL Workbench or the MySQL command line.
-- ============================================================


-- ============================================================
-- 1. CREATE DATABASE
-- ============================================================

CREATE DATABASE IF NOT EXISTS Advanced_DB_Design_Practice;
USE Advanced_DB_Design_Practice;


-- ============================================================
-- 2. RESET TABLES (SAFE TO RE-RUN)
-- Drop child and reporting tables before parent tables.
-- ============================================================

DROP TABLE IF EXISTS sales_report;
DROP TABLE IF EXISTS OrderItem;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Product;
DROP TABLE IF EXISTS Customer;
DROP TABLE IF EXISTS PartProject;
DROP TABLE IF EXISTS SupplierProject;
DROP TABLE IF EXISTS SupplierPart;
DROP TABLE IF EXISTS CourseBook;
DROP TABLE IF EXISTS CourseTeacher;
DROP TABLE IF EXISTS order_log;


-- ============================================================
-- 3. FOURTH NORMAL FORM (4NF) - MULTIVALUED DEPENDENCIES (MVDs)
-- Eliminates independent MVDs:
--   course ->> teacher
--   course ->> book
-- ============================================================

CREATE TABLE CourseTeacher (
    course VARCHAR(50),
    teacher VARCHAR(50),
    PRIMARY KEY (course, teacher)
);

CREATE TABLE CourseBook (
    course VARCHAR(50),
    book VARCHAR(50),
    PRIMARY KEY (course, book)
);

INSERT INTO CourseTeacher (course, teacher)
VALUES
    ('DBMS', 'Rao'),
    ('DBMS', 'Mehta'),
    ('OS',   'Sharma');

INSERT INTO CourseBook (course, book)
VALUES
    ('DBMS', 'Korth'),
    ('DBMS', 'Elmasri'),
    ('OS',   'Silberschatz');


-- ============================================================
-- 4. FIFTH NORMAL FORM (5NF) - PROJECT-JOIN NORMAL FORM (PJNF)
-- Decomposes Supply(supplier_id, part_id, project_id) into three
-- binary projections to eliminate join-dependency redundancy.
-- ============================================================

CREATE TABLE SupplierPart (
    supplier_id VARCHAR(10),
    part_id VARCHAR(10),
    PRIMARY KEY (supplier_id, part_id)
);

CREATE TABLE SupplierProject (
    supplier_id VARCHAR(10),
    project_id VARCHAR(10),
    PRIMARY KEY (supplier_id, project_id)
);

CREATE TABLE PartProject (
    part_id VARCHAR(10),
    project_id VARCHAR(10),
    PRIMARY KEY (part_id, project_id)
);

INSERT INTO SupplierPart (supplier_id, part_id)
VALUES
    ('S1', 'P1'),
    ('S1', 'P2'),
    ('S2', 'P1');

INSERT INTO SupplierProject (supplier_id, project_id)
VALUES
    ('S1', 'J1'),
    ('S2', 'J1'),
    ('S2', 'J2');

INSERT INTO PartProject (part_id, project_id)
VALUES
    ('P1', 'J1'),
    ('P2', 'J1'),
    ('P1', 'J2');


-- ============================================================
-- 5. REAL-WORLD E-COMMERCE SCHEMA, SURROGATE/NATURAL KEYS &
--    DATA INTEGRITY (ENTITY, REFERENTIAL & DOMAIN INTEGRITY)
-- ============================================================

-- 5.1 Customer Table:
-- customer_id = Surrogate Primary Key (AUTO_INCREMENT)
-- email       = Natural Candidate Key (NOT NULL UNIQUE)
CREATE TABLE Customer (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(60) NOT NULL,
    email VARCHAR(80) NOT NULL UNIQUE
);

INSERT INTO Customer (customer_name, email)
VALUES
    ('Aarav Sharma',  'aarav@example.com'),
    ('Diya Verma',    'diya@example.com'),
    ('Rohan Kapoor',  'rohan@example.com'),
    ('Ananya Nair',   'ananya@example.com');


-- 5.2 Product Table (with Domain Integrity CHECK constraint)
CREATE TABLE Product (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(80) NOT NULL,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0)
);

INSERT INTO Product (product_name, price)
VALUES
    ('Mechanical Keyboard', 4500.00),
    ('Wireless Mouse',      1800.00),
    ('27-inch Monitor',    22000.00),
    ('USB-C Hub',           2500.00);


-- 5.3 Orders Table (1:N relationship with Customer)
CREATE TABLE Orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES Customer(customer_id)
);

INSERT INTO Orders (customer_id, order_date)
VALUES
    (1, '2025-11-15'),
    (1, '2026-01-10'),
    (2, '2026-02-05'),
    (3, '2026-03-18');


-- 5.4 OrderItem Table (M:N junction + Composite PK + Referential Actions)
-- Domain Integrity: quantity > 0, unit_price >= 0
-- Referential Actions: ON DELETE CASCADE (Orders), ON DELETE RESTRICT (Product)
CREATE TABLE OrderItem (
    order_id INT,
    product_id INT,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),

    PRIMARY KEY (order_id, product_id),

    CONSTRAINT fk_orderitem_order
        FOREIGN KEY (order_id)
        REFERENCES Orders(order_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_orderitem_product
        FOREIGN KEY (product_id)
        REFERENCES Product(product_id)
        ON DELETE RESTRICT
);

INSERT INTO OrderItem (order_id, product_id, quantity, unit_price)
VALUES
    (1, 1, 1, 4500.00),
    (1, 2, 2, 1800.00),
    (2, 3, 1, 22000.00),
    (3, 2, 1, 1800.00),
    (3, 4, 2, 2500.00),
    (4, 1, 1, 4500.00);


-- ============================================================
-- 6. DENORMALIZATION - CREATING AN OLAP REPORTING TABLE
-- Pre-joins normalized OLTP tables to speed up analytical queries.
-- ============================================================

CREATE TABLE sales_report AS
SELECT
    o.order_id,
    o.order_date,
    c.customer_name,
    p.product_name,
    i.quantity,
    i.quantity * i.unit_price AS amount
FROM Orders AS o
INNER JOIN Customer AS c
    ON c.customer_id = o.customer_id
INNER JOIN OrderItem AS i
    ON i.order_id = o.order_id
INNER JOIN Product AS p
    ON p.product_id = i.product_id;


-- ============================================================
-- 7. SCHEMA EVOLUTION & INDEXING
-- Safe, non-breaking schema changes and query optimization indexes.
-- ============================================================

-- 7.1 Add a nullable column so existing rows remain valid
ALTER TABLE Customer
ADD COLUMN phone VARCHAR(15) NULL;

-- Backfill sample phone numbers
UPDATE Customer SET phone = '9876543210' WHERE customer_id = 1;
UPDATE Customer SET phone = '9123456780' WHERE customer_id = 2;

-- 7.2 Rename the column after application updates
ALTER TABLE Customer
RENAME COLUMN phone TO mobile;

-- 7.3 Create single-column and composite indexes for read performance
CREATE INDEX idx_order_date
ON Orders (order_date);

CREATE INDEX idx_cust
ON Orders (customer_id, order_date);


-- ============================================================
-- 8. HIGH-VOLUME DATA MODELLING - RANGE PARTITIONING
-- Divides order_log into physical partitions by order year.
-- ============================================================

CREATE TABLE order_log (
    order_id BIGINT NOT NULL,
    order_date DATE NOT NULL,
    amount DECIMAL(10,2),
    PRIMARY KEY (order_id, order_date)
)
PARTITION BY RANGE (YEAR(order_date)) (
    PARTITION p2025 VALUES LESS THAN (2026),
    PARTITION pmax  VALUES LESS THAN MAXVALUE
);

INSERT INTO order_log (order_id, order_date, amount)
VALUES
    (1001, '2025-06-12', 8100.00),
    (1002, '2025-11-15', 8100.00),
    (1003, '2026-01-10', 22000.00),
    (1004, '2026-02-05', 6800.00),
    (1005, '2026-03-18', 4500.00);


-- ============================================================
-- 9. VERIFY DATASET
-- ============================================================

SELECT * FROM CourseTeacher ORDER BY course, teacher;
SELECT * FROM CourseBook ORDER BY course, book;
SELECT * FROM Customer ORDER BY customer_id;
SELECT * FROM Product ORDER BY product_id;
SELECT * FROM Orders ORDER BY order_id;
SELECT * FROM OrderItem ORDER BY order_id, product_id;
SELECT * FROM sales_report ORDER BY order_id, product_name;
SELECT * FROM order_log ORDER BY order_id;


-- ============================================================
-- 10. PRACTICE & RECONSTRUCTION QUERIES
-- ============================================================

-- 10.1 4NF Reconstruction: Reconstruct CourseDetails(course, teacher, book)
-- Produces all 4 combinations for DBMS without spurious anomalies.
SELECT
    t.course,
    t.teacher,
    b.book
FROM CourseTeacher AS t
INNER JOIN CourseBook AS b
    ON b.course = t.course
ORDER BY t.course, t.teacher, b.book;


-- 10.2 5NF Reconstruction: Reconstruct Supply(supplier_id, part_id, project_id)
-- Joins the three pairwise projections.
SELECT
    sp.supplier_id,
    sp.part_id,
    sj.project_id
FROM SupplierPart AS sp
INNER JOIN SupplierProject AS sj
    ON sp.supplier_id = sj.supplier_id
INNER JOIN PartProject AS pj
    ON sp.part_id = pj.part_id
   AND sj.project_id = pj.project_id
ORDER BY sp.supplier_id, sp.part_id, sj.project_id;


-- 10.3 OLAP Analytical Query on Denormalized sales_report (No Joins Required)
SELECT
    customer_name,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_items,
    SUM(amount) AS total_spent
FROM sales_report
GROUP BY customer_name
ORDER BY total_spent DESC;


-- 10.4 Partition Pruning Verification (Inspects only partition p2025)
EXPLAIN SELECT *
FROM order_log
WHERE order_date BETWEEN '2025-01-01' AND '2025-12-31';


-- 10.5 Schema & Index Inspection
SHOW INDEX FROM Orders;
DESCRIBE Customer;


-- ============================================================
-- END OF ADVANCED DATABASE DESIGN PRACTICE FILE
-- ============================================================
