-- SQLite for Beginners - Health checks and repair (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
PRAGMA integrity_check;
PRAGMA quick_check;
.open brightwater_load_test.db
PRAGMA foreign_key_check;
PRAGMA foreign_keys = ON;
PRAGMA foreign_key_check;
.quit
-- C:\> sqlite3 brightwater_damaged.db
PRAGMA integrity_check;
.quit
-- C:\> copy brightwater_damaged.db brightwater_damaged_copy.db
-- C:\> sqlite3 brightwater_damaged.db ".recover" > recovered.sql
-- C:\> sqlite3 brightwater_recovered.db ".read recovered.sql"
-- C:\> sqlite3 brightwater_recovered.db
PRAGMA integrity_check;
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM customers;
