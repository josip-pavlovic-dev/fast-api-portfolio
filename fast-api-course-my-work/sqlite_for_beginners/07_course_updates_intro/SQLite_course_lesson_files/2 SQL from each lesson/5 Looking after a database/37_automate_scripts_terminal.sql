-- SQLite for Beginners - Automate a report: run saved .sql scripts (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
.read weekly.sql
.shell type weekly_report.csv
.quit
-- C:\> sqlite3 brightwater.db ".read weekly.sql"
-- C:\> type weekly_report.csv
