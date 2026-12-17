-- ============================================================
-- LOCKING, DEADLOCKS, CONCURRENCY CONTROL & RECOVERY DATASET
-- Database: MySQL 8.0+ (InnoDB Storage Engine)
-- Tables: Account
--
-- Topics:
--   Locking Mechanisms (FOR SHARE, FOR UPDATE), Two-Phase Locking
--   (2PL), Deadlocks & Wait-For Graph (SHOW ENGINE INNODB STATUS),
--   Pessimistic Concurrency (NOWAIT, SKIP LOCKED), Optimistic
--   Concurrency (Version Column), Transaction Logging / WAL /
--   Crash Recovery Simulation & Durability Settings
--
-- Run this file in MySQL Workbench or the MySQL command line.
-- ============================================================


-- ============================================================
-- 1. CREATE DATABASE
-- ============================================================

CREATE DATABASE IF NOT EXISTS Locking_Recovery_Practice;
USE Locking_Recovery_Practice;


-- ============================================================
-- 2. RESET TABLES (SAFE TO RE-RUN)
-- ============================================================

DROP TABLE IF EXISTS Account;


-- ============================================================
-- 3. CREATE ACCOUNT TABLE (InnoDB Engine for Row-Level Locking)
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
-- Includes Account 1 (balance = 1000.00, version = 7) to match
-- the Locking and Optimistic Concurrency examples.
-- ============================================================

INSERT INTO Account (account_id, owner_name, balance, version)
VALUES
    (1, 'Aarav',  1000.00, 7),
    (2, 'Diya',   2000.00, 1),
    (3, 'Rohan',  1500.00, 1),
    (4, 'Ananya', 3000.00, 1);


-- ============================================================
-- 5. VERIFY INITIAL DATASET
-- Expected: 4 accounts with total balance = 7500.00.
-- ============================================================

SELECT * FROM Account ORDER BY account_id;
SELECT COUNT(*) AS total_accounts, SUM(balance) AS total_bank_balance FROM Account;


-- ============================================================
-- 6. LOCKING MECHANISMS IN MYSQL (SHARED & EXCLUSIVE LOCKS)
-- ============================================================

-- 6.1 Shared Lock (S Lock) using FOR SHARE
-- Allows multiple transactions to read Account 1 simultaneously,
-- but blocks any transaction requesting an Exclusive (X) lock.
START TRANSACTION;

SELECT balance
FROM Account
WHERE account_id = 1 FOR SHARE;

COMMIT;


-- 6.2 Exclusive Lock (X Lock) using FOR UPDATE
-- Grants exclusive access to Account 1 for modification and
-- blocks both S and X lock requests from other transactions.
START TRANSACTION;

SELECT balance
FROM Account
WHERE account_id = 1 FOR UPDATE;

UPDATE Account
SET balance = balance - 500.00,
    version = version + 1
WHERE account_id = 1;

COMMIT;

-- Verify Account 1 balance is now 500.00 and version is 8
SELECT * FROM Account WHERE account_id = 1;


-- ============================================================
-- 7. PESSIMISTIC CONCURRENCY CONTROL (NOWAIT & SKIP LOCKED)
-- ============================================================

-- Reset Account 1 to balance = 1000.00, version = 7
UPDATE Account SET balance = 1000.00, version = 7 WHERE account_id = 1;

-- 7.1 FOR UPDATE NOWAIT:
-- Immediately returns Error 3572 if the target row is already locked
-- instead of waiting for lock release.
START TRANSACTION;

SELECT account_id, owner_name, balance
FROM Account
WHERE account_id = 1 FOR UPDATE NOWAIT;

COMMIT;


-- 7.2 FOR UPDATE SKIP LOCKED:
-- Skips rows currently locked by other transactions (useful for job queues).
START TRANSACTION;

SELECT account_id, owner_name, balance
FROM Account
WHERE balance >= 1000.00
FOR UPDATE SKIP LOCKED;

COMMIT;


-- ============================================================
-- 8. OPTIMISTIC CONCURRENCY CONTROL (VERSION COLUMN)
-- Reads current balance and version without holding locks, then
-- validates the version number during the UPDATE.
-- ============================================================

-- Step 1: Read current balance and version (retrieved version = 7)
SELECT balance, version
FROM Account
WHERE account_id = 1;

-- Step 2: Conditional update succeeds only if version is still 7
UPDATE Account
SET balance = 500.00,
    version = version + 1
WHERE account_id = 1 AND version = 7;

-- Check affected rows (1 = success; 0 = conflict detected, retry needed)
SELECT ROW_COUNT() AS rows_updated;

-- Step 3: Simulate a stale-version conflict (version = 7 is now outdated)
UPDATE Account
SET balance = 250.00,
    version = version + 1
WHERE account_id = 1 AND version = 7;

-- Expected: rows_updated = 0 (application must re-read and retry)
SELECT ROW_COUNT() AS stale_update_rows_affected;

-- Verify Account 1 holds balance = 500.00 and version = 8
SELECT * FROM Account WHERE account_id = 1;


-- ============================================================
-- 9. DEADLOCK LAB & INNODB STATUS INSPECTION (TWO SESSIONS)
-- Open two MySQL Workbench tabs / CLI sessions (Session 1 & Session 2)
-- and execute the steps below in exact sequence to trigger Error 1213.
-- ============================================================

-- Reset balances before deadlock demo
UPDATE Account SET balance = 1000.00, version = 1 WHERE account_id = 1;
UPDATE Account SET balance = 2000.00, version = 1 WHERE account_id = 2;

/*
-- [STEP 1 - Session 1 (T1)] Lock Account 1 exclusively:
USE Locking_Recovery_Practice;
START TRANSACTION;
SELECT * FROM Account WHERE account_id = 1 FOR UPDATE;

-- [STEP 2 - Session 2 (T2)] Lock Account 2 exclusively:
USE Locking_Recovery_Practice;
START TRANSACTION;
SELECT * FROM Account WHERE account_id = 2 FOR UPDATE;

-- [STEP 3 - Session 1 (T1)] Request Account 2 (T1 waits for T2):
SELECT * FROM Account WHERE account_id = 2 FOR UPDATE;

-- [STEP 4 - Session 2 (T2)] Request Account 1 (Cycle T1 <-> T2 formed!):
SELECT * FROM Account WHERE account_id = 1 FOR UPDATE;
-- InnoDB detects the cycle, rolls back a victim with:
-- ERROR 1213 (40001): Deadlock found when trying to get lock; try restarting transaction
*/

-- Inspect the latest deadlock details and wait-for information in InnoDB
SHOW ENGINE INNODB STATUS;


-- ============================================================
-- 10. DEADLOCK PREVENTION VIA FIXED LOCK ORDERING
-- Always lock rows in ascending primary key order (account_id 1 then 2)
-- to eliminate circular waiting.
-- ============================================================

START TRANSACTION;

SELECT balance FROM Account WHERE account_id IN (1, 2) ORDER BY account_id FOR UPDATE;

UPDATE Account SET balance = balance - 200.00 WHERE account_id = 1;
UPDATE Account SET balance = balance + 200.00 WHERE account_id = 2;

COMMIT;


-- ============================================================
-- 11. CRASH RECOVERY & WAL SIMULATION (UNDO / REDO)
-- Simulates the log sequence:
--   <T1, START>
--   <T1, A, 1000, 500>
--   <T1, COMMIT>
--   <T2, START>
--   <T2, B, 2000, 1500>
--   <SYSTEM CRASH>
-- ============================================================

-- Reset Account 1 (A = 1000) and Account 2 (B = 2000)
UPDATE Account SET balance = 1000.00 WHERE account_id = 1;
UPDATE Account SET balance = 2000.00 WHERE account_id = 2;

-- Transaction T1 commits (changes are durable / REDO guaranteed)
START TRANSACTION;
UPDATE Account SET balance = 500.00 WHERE account_id = 1;
COMMIT;

-- Transaction T2 starts and modifies B, then aborts/crashes before COMMIT (UNDO)
START TRANSACTION;
UPDATE Account SET balance = 1500.00 WHERE account_id = 2;
-- Simulated crash before COMMIT -> InnoDB UNDO log reverses uncommitted change:
ROLLBACK;

-- Verify post-recovery state: Account 1 = 500.00, Account 2 = 2000.00
SELECT account_id, owner_name, balance FROM Account WHERE account_id IN (1, 2);


-- ============================================================
-- 12. DURABILITY SETTINGS IN MYSQL (INNODB REDO LOG FLUSHING)
-- ============================================================

-- Check current redo log flush behaviour:
--   1 = Write & flush redo log at every commit (strongest durability, default)
--   2 = Write at commit, flush ~once per second
--   0 = Write & flush ~once per second
SHOW VARIABLES LIKE 'innodb_flush_log_at_trx_commit';

-- Inspect related InnoDB transaction & lock timeout variables
SHOW VARIABLES LIKE 'innodb_lock_wait_timeout';
SHOW VARIABLES LIKE 'innodb_deadlock_detect';


-- ============================================================
-- END OF LOCKING, CONCURRENCY CONTROL & RECOVERY PRACTICE FILE
-- ============================================================
