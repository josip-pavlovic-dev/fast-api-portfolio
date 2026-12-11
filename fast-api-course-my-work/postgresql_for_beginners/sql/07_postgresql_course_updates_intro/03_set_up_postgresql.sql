-- Oblast 07, lekcija 03: proveri PostgreSQL okruzenje i pokreni prvi Brightwater upit.
-- Teorija: ../../../07_postgresql_course_updates_intro/03_setting_up_a_postgresql_learning_environment.md
-- Povezi se na brightwater_postgresql_practice u klasteru na portu 5433.
-- Samo za citanje. psql --version prikazuje klijenta; version() prikazuje server.

-- @block Proveri bazu, semu, rolu, port i verziju servera
SELECT current_database() AS database_name,
       current_schema() AS schema_name,
       current_user AS database_role,
       current_setting('port') AS server_port,
       version() AS server_version;

-- @block Prvi upit: prikazi prodavnice abecednim redom
SELECT store_name, city, state
FROM public.stores
ORDER BY store_name;

-- Ocekivano: sest prodavnica.
