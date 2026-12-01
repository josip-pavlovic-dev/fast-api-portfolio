-- SQLite for Beginners - Work across databases (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
ATTACH DATABASE 'archive.db' AS archive;
.databases
SELECT COUNT(*) FROM archive.orders;
SELECT COUNT(*) FROM (SELECT order_id FROM main.orders
                     UNION ALL
                     SELECT order_id FROM archive.orders);
DETACH DATABASE archive;
.databases
.quit
-- C:\> sqldiff brightwater_backup.db brightwater.db
-- C:\> sqldiff --summary brightwater_backup.db brightwater.db
-- C:\> sqlite3_rsync brightwater.db backup\brightwater.db
-- C:\> sqlite3_rsync brightwater.db backup\brightwater.db
