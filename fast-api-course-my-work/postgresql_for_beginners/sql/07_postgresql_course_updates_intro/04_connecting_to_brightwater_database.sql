-- Oblast 07, lekcija 04: potvrdi bazu i port aktivne PostgreSQL konekcije.
-- Poveži se na brightwater_postgresql_practice u klasteru na portu 5433.
-- Samo za čitanje; ne pristupa niti menja redove nastavnih tabela.

-- @block Proveri kontekst konekcije
SELECT current_database() AS database_name,
       current_schema() AS schema_name,
       current_user AS database_role,
       current_setting('port') AS server_port;
