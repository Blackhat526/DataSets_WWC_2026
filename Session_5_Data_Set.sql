-- ============================================================
-- TRANSACTIONS, CONCURRENCY CONTROL & ISOLATION LEVELS DATASET
-- Database: MySQL 8.0.31+
-- Tables: Account
--
-- Topics:
--   Transaction Management (START TRANSACTION, COMMIT, ROLLBACK,
--   SAVEPOINT), ACID Properties, Isolation Levels (READ UNCOMMITTED,
--   READ COMMITTED, REPEATABLE READ, SERIALIZABLE), Concurrency
--   Anomalies (Dirty Read, Non-Repeatable Read, Phantom Read),
--   MVCC Snapshots & Optimistic Versioning
--
-- Run this file in MySQL Workbench or the MySQL command line.
-- ============================================================


-- ============================================================
-- 1. CREATE DATABASE
-- ============================================================

CREATE DATABASE IF NOT EXISTS Transactions_Concurrency_Practice;
USE Transactions_Concurrency_Practice;


-- ============================================================
-- 2. RESET TABLES (SAFE TO RE-RUN)
-- ============================================================

DROP TABLE IF EXISTS Account;


-- ============================================================
-- 3. CREATE ACCOUNT TABLE (InnoDB Engine for Transactions & MVCC)
-- Schema: Account(account_id, owner_name, balance, version)
-- ============================================================

CREATE TABLE Account (
    account_id INT PRIMARY KEY,
    owner_name VARCHAR(60) NOT NULL,
    balance DECIMAL(10,2) NOT NULL CHECK (balance >= 0),
    version INT NOT NULL DEFAULT 1
) ENGINE=InnoDB;


-- ============================================================
-- 4. INSERT INITIAL ACCOUNT RECORDS
-- Account 1 starts with 1000.00 (matches Non-Repeatable Read example).
-- ============================================================

INSERT INTO Account (account_id, owner_name, balance, version)
VALUES
    (1, 'Aarav',  1000.00, 1),
    (2, 'Diya',   1500.00, 1),
    (3, 'Rohan',  2500.00, 1),
    (4, 'Ananya',  800.00, 1);


-- ============================================================
-- 5. VERIFY INITIAL DATASET
-- Expected: 4 accounts with total balance = 5800.00.
-- ============================================================

SELECT * FROM Account ORDER BY account_id;
SELECT COUNT(*) AS total_accounts, SUM(balance) AS total_bank_balance FROM Account;


-- ============================================================
-- 6. TRANSACTION MANAGEMENT: ATOMIC BANK TRANSFER (COMMIT)
-- Transfer 500.00 from Account 1 to Account 2.
-- Both debit and credit succeed together (Atomicity & Consistency).
-- ============================================================

START TRANSACTION;

UPDATE Account
SET balance = balance - 500.00,
    version = version + 1
WHERE account_id = 1;

UPDATE Account
SET balance = balance + 500.00,
    version = version + 1
WHERE account_id = 2;

COMMIT;

-- Verify balances after transfer (Account 1 = 500.00, Account 2 = 2000.00)
SELECT * FROM Account WHERE account_id IN (1, 2);


-- ============================================================
-- 7. TRANSACTION MANAGEMENT: ROLLBACK EXAMPLE
-- Undoes uncommitted changes when an operation should not persist.
-- ============================================================

START TRANSACTION;

UPDATE Account
SET balance = balance - 300.00
WHERE account_id = 3;

-- Inspect uncommitted state within the current transaction
SELECT account_id, owner_name, balance FROM Account WHERE account_id = 3;

-- Undo uncommitted debit
ROLLBACK;

-- Verify Account 3 balance remains 2500.00
SELECT account_id, owner_name, balance FROM Account WHERE account_id = 3;


-- ============================================================
-- 8. TRANSACTION MANAGEMENT: SAVEPOINT & PARTIAL ROLLBACK
-- Undoes only the changes performed after the savepoint.
-- ============================================================

START TRANSACTION;

-- Operation 1: Deposit 200.00 into Account 1 (kept)
UPDATE Account
SET balance = balance + 200.00
WHERE account_id = 1;

SAVEPOINT before_fee;

-- Operation 2: Deduct 5.00 fee from Account 1 (rolled back)
UPDATE Account
SET balance = balance - 5.00
WHERE account_id = 1;

-- Partial rollback to savepoint (fee deduction is undone; deposit remains)
ROLLBACK TO SAVEPOINT before_fee;

COMMIT;

-- Verify Account 1 balance is 700.00 (500 + 200)
SELECT account_id, owner_name, balance FROM Account WHERE account_id = 1;


-- ============================================================
-- 9. TRANSACTION ISOLATION LEVELS IN MYSQL
-- ============================================================

-- 9.1 Check current session and global isolation levels
SELECT @@transaction_isolation AS session_isolation,
       @@global.transaction_isolation AS global_isolation;

-- 9.2 Set isolation level for the next transaction only
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

-- 9.3 Set isolation level for all subsequent transactions in the session
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT @@transaction_isolation AS updated_session_isolation;

-- Reset session isolation level back to MySQL default (REPEATABLE READ)
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;


-- ============================================================
-- 10. MULTI-SESSION CONCURRENCY LABS (RUN ACROSS TWO TERMINALS)
-- Open two MySQL Workbench tabs / CLI sessions (Session A & Session B)
-- and execute the blocks below in chronological step order.
-- ============================================================

-- Reset Account 1 balance to 1000.00 before running concurrency demos
UPDATE Account SET balance = 1000.00, version = 1 WHERE account_id = 1;


-- ------------------------------------------------------------
-- 10.1 PRACTICAL EXAMPLE: NON-REPEATABLE READ & MVCC SNAPSHOTS
-- Compare READ COMMITTED vs REPEATABLE READ across two sessions.
-- ------------------------------------------------------------

/*
-- [STEP 1 - Session A] Set READ COMMITTED (or REPEATABLE READ) and read balance:
USE Transactions_Concurrency_Practice;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT balance FROM Account WHERE account_id = 1;
-- Output: 1000.00

-- [STEP 2 - Session B] Update balance to 500.00 and commit:
USE Transactions_Concurrency_Practice;
START TRANSACTION;
UPDATE Account SET balance = 500.00, version = version + 1 WHERE account_id = 1;
COMMIT;

-- [STEP 3 - Session A] Re-read balance inside the same open transaction:
SELECT balance FROM Account WHERE account_id = 1;
-- Output under READ COMMITTED : 500.00 (Non-Repeatable Read - fresh snapshot)
-- Output under REPEATABLE READ: 1000.00 (Consistent MVCC snapshot reused)
COMMIT;
*/


-- ------------------------------------------------------------
-- 10.2 PRACTICAL EXAMPLE: DIRTY READ & CASCADING ROLLBACK DEMO
-- Demonstrates reading uncommitted changes under READ UNCOMMITTED.
-- ------------------------------------------------------------

/*
-- [STEP 1 - Session B] Start transaction and modify balance without committing:
USE Transactions_Concurrency_Practice;
START TRANSACTION;
UPDATE Account SET balance = 100.00 WHERE account_id = 1;
-- Do NOT commit yet!

-- [STEP 2 - Session A] Read uncommitted data using READ UNCOMMITTED:
USE Transactions_Concurrency_Practice;
SET SESSION TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
START TRANSACTION;
SELECT balance FROM Account WHERE account_id = 1;
-- Output: 100.00 (Dirty Read of uncommitted value)
COMMIT;

-- [STEP 3 - Session B] Roll back the transaction:
ROLLBACK;
-- Session A acted on 100.00, which never existed in committed state!
*/


-- ------------------------------------------------------------
-- 10.3 PRACTICAL EXAMPLE: PHANTOM READ DEMO
-- Demonstrates new rows appearing in range queries.
-- ------------------------------------------------------------

/*
-- [STEP 1 - Session A] Count high-balance accounts under READ COMMITTED:
USE Transactions_Concurrency_Practice;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT COUNT(*) AS high_balance_accounts FROM Account WHERE balance >= 1000.00;
-- Output: 3

-- [STEP 2 - Session B] Insert a new account matching the condition and commit:
USE Transactions_Concurrency_Practice;
START TRANSACTION;
INSERT INTO Account (account_id, owner_name, balance, version)
VALUES (5, 'Vikram', 3000.00, 1);
COMMIT;

-- [STEP 3 - Session A] Re-run the same range query:
SELECT COUNT(*) AS high_balance_accounts FROM Account WHERE balance >= 1000.00;
-- Output under READ COMMITTED : 4 (Phantom row observed)
-- Output under REPEATABLE READ: 3 (MVCC snapshot prevents phantom read)
COMMIT;
*/


-- ============================================================
-- 11. OPTIMISTIC CONCURRENCY CONTROL USING VERSION COLUMN
-- Uses the version column in Account(account_id, owner_name, balance, version)
-- to prevent lost updates without long-held locks.
-- ============================================================

-- Read current state and version
SELECT account_id, owner_name, balance, version
FROM Account
WHERE account_id = 1;

-- Conditional update succeeds only if version has not changed concurrently
UPDATE Account
SET balance = balance + 250.00,
    version = version + 1
WHERE account_id = 1
  AND version = 1;

-- Verify final state
SELECT * FROM Account ORDER BY account_id;


-- ============================================================
-- END OF TRANSACTIONS & CONCURRENCY PRACTICE FILE
-- ============================================================
