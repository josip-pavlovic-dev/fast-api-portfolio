-- Oblast 07, lekcija 06: read-only provera pred bazni lifecycle primer.
-- Teorija: ../../../07_postgresql_course_updates_intro/06_create_and_delete_postgresql_database.md
-- Povezi se na bazu postgres u PostgreSQL 19 klasteru na portu 5433.
-- Ovaj fajl NE izvrsava CREATE DATABASE ili DROP DATABASE.
-- Stvarne komande createdb/dropdb su rucne Bash komande opisane u teoriji.

-- @block Potvrdi maintenance bazu i klaster
SELECT current_database() AS maintenance_database,
       current_user AS active_role,
       current_setting('port') AS server_port,
       version() AS server_version;

-- @block Proveri da li aktivna rola sme da kreira baze
SELECT current_user AS active_role,
       rolcreatedb,
       rolsuper
FROM pg_catalog.pg_roles
WHERE rolname = current_user;

-- @block Pregledaj postojeca kursna imena; nijedno nije cilj za brisanje
SELECT datname,
       pg_catalog.pg_get_userbyid(datdba) AS database_owner,
       datistemplate,
       datallowconn
FROM pg_catalog.pg_database
WHERE datname IN (
    'postgres',
    'sql_learning',
    'chinook_postgresql_practice',
    'brightwater_postgresql_practice'
)
ORDER BY datname;

-- Ako rolcreatedb i rolsuper vrate false, stani i ne pokusavaj kreiranje baze.
