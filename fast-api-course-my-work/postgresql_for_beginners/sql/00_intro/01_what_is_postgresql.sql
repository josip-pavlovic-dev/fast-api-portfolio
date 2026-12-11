-- @block Vežba 1: Verzija PostgreSQL servera
-- Lekcija: ../../00_intro/01_what_is_postgresql.md
-- Pokreni kroz psql ili SQLTools nad PostgreSQL 19 na portu 5433.
-- Ovaj fajl sadrži samo upite za čitanje; ne menja bazu.
SELECT version() AS server_version;

-- @block Vežba 1: Aktivna baza i rola
SELECT current_database() AS database_name,
       current_user AS database_role;
