-- SQLite for Beginners - Back up and restore (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
.backup brightwater_backup.db
.shell dir /b *.db
VACUUM INTO 'brightwater_2026_11_11.db';
.shell dir /b *.db
.dump stores
.output brightwater_dump.sql
.dump
.output
.quit
-- C:\> sqlite3 restore_test.db
.restore brightwater_backup.db
PRAGMA integrity_check;
SELECT COUNT(*) FROM orders;
.quit
-- C:\> sqlite3 from_dump.db
.read brightwater_dump.sql
PRAGMA integrity_check;
SELECT COUNT(*) FROM orders;
