-- Oblast 07, lekcija 06: DDL/DML primer za novu memorijsku bazu
-- Teorija: ../../../07_course_updates_intro/06_create_and_delete_database.md
-- OPREZ: Ovaj fajl kreira tabelu i unosi red. Pokreći ga samo u NOVOJ
-- sqlite3 :memory: konekciji, nikada nad Chinook/Brightwater bazom ili sandbox.db.
--
-- Bash iz root-a repozitorijuma:
--   sqlite3 :memory:
-- Zatim u SQLite CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/07_course_updates_intro/06_create_and_delete_database.sql

-- @block Napravi tabelu u memorijskoj bazi
CREATE TABLE notes (
    note_id INTEGER PRIMARY KEY,
    note_text TEXT NOT NULL
);

-- @block Dodaj probni red
INSERT INTO notes (note_text)
VALUES ('Moja prva baza');

-- @block Pročitaj upisani red
SELECT note_id, note_text
FROM notes
ORDER BY note_id;

-- Očekivano u novoj memorijskoj bazi: note_id=1 i tekst "Moja prva baza".
-- Zatvaranjem :memory: konekcije tabela i red nestaju.
