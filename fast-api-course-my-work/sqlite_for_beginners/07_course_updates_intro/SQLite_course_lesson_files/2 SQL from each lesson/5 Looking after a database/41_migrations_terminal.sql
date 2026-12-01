-- SQLite for Beginners - Change a live database safely (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
PRAGMA user_version;
.quit
-- C:\> copy brightwater.db gift_cards_practice.db
-- C:\> sqlite3 gift_cards_practice.db ".read gift_cards_setup.sql"
-- C:\> sqlite3 gift_cards_practice.db ".read migration_gift_cards.sql"
-- C:\> sqlite3 gift_cards_practice.db ".read migration_gift_cards.sql"
