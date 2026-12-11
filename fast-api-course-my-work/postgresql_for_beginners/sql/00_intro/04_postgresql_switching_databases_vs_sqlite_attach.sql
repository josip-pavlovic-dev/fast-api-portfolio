-- @block Vežba 1: Potvrdi aktivnu bazu pre čitanja
-- Lekcija: ../../00_intro/04_postgresql_switching_databases_vs_sqlite_attach.md
-- Pre izvršavanja poveži se sa chinook_postgresql_practice na portu 5433.
-- Ovaj SQL fajl ne sadrži psql \connect; promena baze se radi u psql CLI-ju.
-- Svi upiti su samo za čitanje.
SELECT current_database() AS database_name,
       current_user AS database_role;

-- @block Vežba 2: Čitanje iz postojeće PostgreSQL Chinook baze
SELECT artist_id,
       name
FROM public.artists
ORDER BY artist_id
LIMIT 5;
