-- SQLite for Beginners - Settings, locking and security (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
PRAGMA busy_timeout;
PRAGMA busy_timeout = 5000;
.timeout 5000
PRAGMA journal_mode;
PRAGMA journal_mode = WAL;
SELECT COUNT(*) FROM orders;
.shell dir /b brightwater*
.quit
-- C:\> sqlite3 -readonly brightwater.db
SELECT COUNT(*) FROM customers;
UPDATE customers SET loyalty_tier = 'Gold' WHERE customer_id = 1;
