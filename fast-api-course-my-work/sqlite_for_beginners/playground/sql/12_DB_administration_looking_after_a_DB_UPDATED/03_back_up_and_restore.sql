-- Oblast 12, lekcija 03: Backup and restore
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md
-- CLI create backup:
-- ../../../playground/cli/11_create_backups.txt
-- CLI restore binary:
-- ../../../playground/cli/12_restore_binary_backup.txt
-- CLI restore dump:
-- ../../../playground/cli/13_restore_from_dump.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.py
--
-- Pokreni samo nad read-only Brightwater radnom kopijom:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.sql

.bail on

-- @block 1: Live/izvorni broj i integritet
PRAGMA integrity_check;

SELECT COUNT(*) AS customers
FROM customers;

SELECT COUNT(*) AS orders
FROM orders;

SELECT COUNT(*) AS products
FROM products;

SELECT COUNT(*) AS stores
FROM stores;

SELECT MAX(order_date) AS latest_order_date
FROM orders;

-- @block 2: Foreign key provera
PRAGMA foreign_key_check;

-- @block 3: Strana baze i free pages
PRAGMA page_count;
PRAGMA freelist_count;
PRAGMA page_size;

-- @block 4: SQL VACUUM INTO primer
-- VACUUM INTO je SQL, ne dot-komanda.
-- Pokreni samo ako odredišni fajl još ne postoji:
--
-- VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_vacuum_from_sql.db';

-- @block 5: Semantičke provere za restore
-- Restore copy treba da vrati iste kriticne rezultate:
-- integrity_check = ok
-- customers = 500
-- orders = 3413
-- products = 60
-- stores = 6
-- latest_order_date = 2026-10-31
