-- SQLite for Beginners - Keep it fast and small (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
-- Setup used in the video: VACUUM INTO 'brightwater_practice.db';
.open brightwater_practice.db
PRAGMA page_count;
DELETE FROM order_items WHERE order_id IN
  (SELECT order_id FROM orders WHERE order_date < '2026-01-01');
DELETE FROM orders WHERE order_date < '2026-01-01';
PRAGMA page_count;
PRAGMA freelist_count;
PRAGMA page_size;
SELECT page_count * page_size AS bytes FROM pragma_page_count(), pragma_page_size();
VACUUM;
PRAGMA freelist_count;
SELECT page_count * page_size AS bytes FROM pragma_page_count(), pragma_page_size();
.mode table
ANALYZE;
SELECT * FROM sqlite_stat1;
.quit
-- C:\> sqlite3_analyzer brightwater.db
