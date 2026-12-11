-- @block Vežba 1: Baza, šema i aktivna rola
-- Lekcija: ../../00_intro/02_postgresql_cluster_database_schema_roles.md
-- Upiti su samo za čitanje i namenjeni su PostgreSQL 19 na portu 5433.
SELECT current_database() AS database_name,
       current_schema() AS current_schema,
       current_user AS current_role;

-- @block Vežba 2: Baze vidljive u klasteru
SELECT datname AS database_name,
       pg_catalog.pg_get_userbyid(datdba) AS database_owner
FROM pg_catalog.pg_database
ORDER BY datname;

-- @block Vežba 3: Šeme trenutne baze
SELECT schema_name
FROM information_schema.schemata
ORDER BY schema_name;

-- @block Vežba 4: Informacije o aktivnoj roli
SELECT rolname AS role_name,
       rolcanlogin AS can_login
FROM pg_catalog.pg_roles
WHERE rolname = current_user;

-- @block Vežba 5: Tabele korisničkih šema
SELECT table_schema,
       table_name
FROM information_schema.tables
WHERE table_type = 'BASE TABLE'
  AND table_schema NOT IN ('pg_catalog', 'information_schema')
ORDER BY table_schema, table_name;
