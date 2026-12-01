-- SQLite for Beginners - Transactions: BEGIN, COMMIT, ROLLBACK and SAVEPOINT (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Click Write Changes in DB Browser first, so sqlite3 can use the file.

-- C:\> sqlite3 brightwater.db
.mode table
SELECT card_code, balance, status FROM gift_cards;
BEGIN;
UPDATE gift_cards SET status = 'Frozen';
SELECT card_code, status FROM gift_cards;
ROLLBACK;
SELECT card_code, status FROM gift_cards;
BEGIN;
UPDATE gift_cards SET status = 'Frozen' WHERE card_code = 'BW-GC-0002';
SELECT card_code, status FROM gift_cards;
COMMIT;
BEGIN;
UPDATE gift_cards SET balance = balance + 25 WHERE card_code = 'BW-GC-0002';
SAVEPOINT before_topup;
UPDATE gift_cards SET balance = balance + 500 WHERE card_code = 'BW-GC-0004';
ROLLBACK TO before_topup;
COMMIT;
SELECT card_code, balance FROM gift_cards;
