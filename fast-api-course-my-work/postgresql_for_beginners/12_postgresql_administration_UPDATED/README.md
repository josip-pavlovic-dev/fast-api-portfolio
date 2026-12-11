# Oblast 12 — Administracija i održavanje PostgreSQL baze

Ova oblast prati SQLite oblast o radu sa datotekama baze, automatizaciji, rezervnim kopijama, održavanju i bezbednosti, ali PostgreSQL-u pristupa kao serveru i klasteru. Zbog te razlike, neke SQLite komande nemaju direktan PostgreSQL ekvivalent i lekcije će učiti odgovarajuće serverske alate i procedure.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | Uvoz i izvoz CSV/JSON podataka; `COPY` i `\copy` | [SQLite lekcija 01](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md) |
| 2 | Automatizacija izveštaja i pokretanje sačuvanih SQL skripti | [SQLite lekcija 02](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md) |
| 3 | Rezervna kopija i obnavljanje PostgreSQL baze | [SQLite lekcija 03](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md) |
| 4 | Provera zdravlja baze i dijagnostika problema | [SQLite lekcija 04](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md) |
| 5 | Održavanje baze | [SQLite lekcija 05](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md) |
| 6 | Migracije šeme i podataka | [SQLite lekcija 06](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md) |
| 7 | Podešavanja, zaključavanje i bezbednost | [SQLite lekcija 07](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md) |
| 8 | PostgreSQL za programere | [SQLite lekcija 08](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md) |
| 9 | Rad sa više baza podataka | [SQLite lekcija 09](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md) |
| 10 | Čišćenje i normalizacija podataka | [SQLite lekcija 10](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md) |

## Fokus oblasti

- Razlikuj serverski `COPY` od klijentskog `\copy`; objasni gde se nalazi putanja do CSV fajla i koji korisnik mora imati pristup.
- Poredi `pg_dump`/`pg_restore` i dump celog klastera sa SQLite `.backup`/`.dump`; prvo proveri ciljnu bazu i nikad ne prepisuj kursne izvore ili bazu aplikacije.
- U održavanju obradi ulogu `VACUUM`, `ANALYZE`, statistika i indeksa, ali ne predstavljaj SQLite „repair“ proceduru kao PostgreSQL ekvivalent.
- Migracije treba da budu ponovljive, verzionisane i proverljive; Alembic i SQLAlchemy migracioni tok uvoditi kada se obradi odgovarajući Python primer.
- Bezbednost obuhvata role, privilegije, mrežno izlaganje, poverljive vrednosti i zaključavanja; ne stavljaj tajne u SQL skripte ili nastavne fajlove.
- Više baza na istom serveru nije isto što i `ATTACH` u SQLite-u; razlikuj `\connect`, FDW i zasebne konekcije prema konkretnom scenariju.

## Vežbe i alati

Administrativne komande biće u [CLI vežbama](../playground/cli/README.md), a čisti SQL primeri u `../sql/12_postgresql_administration_UPDATED/`. Za izmene i testove obnove koristi samo namenske probne baze na PostgreSQL 19 portu `5433`; za ove kursne vežbe ne koristi port `5432` i uvek proveri ciljnu bazu pre izvršavanja. Python i SQLAlchemy primeri pokreću se iz korena repozitorijuma pomoću `.venv/bin/python`, uz odgovarajuće migracione i transakcione provere.
