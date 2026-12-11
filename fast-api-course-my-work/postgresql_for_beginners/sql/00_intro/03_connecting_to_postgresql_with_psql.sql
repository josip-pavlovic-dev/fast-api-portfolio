-- @block Vežba 1: Baza, rola i serverski port
-- Lekcija: ../../00_intro/03_connecting_to_postgresql_with_psql.md
-- Poveži se na PostgreSQL 19 preko /var/run/postgresql, port 5433.
-- Nad Unix socket konekcijom inet_server_addr() i inet_server_port()
-- vraćaju NULL; current_setting('port') prikazuje serversko podešavanje.
SELECT current_database() AS database_name,
       current_user AS database_role,
       current_setting('port') AS configured_server_port,
       inet_server_addr() AS tcp_server_address,
       inet_server_port() AS tcp_server_port;

-- @block Vežba 2: Server i identifikator pozadinskog procesa
SELECT version() AS server_version,
       pg_backend_pid() AS server_backend_pid;
