# Oblast 07 — Uvod u ažurirani kurs i Brightwater

Ova oblast je most ka Brightwater delu PostgreSQL kursa. PostgreSQL uvodne teme o serveru, klasteru, konekciji i `psql`-u već pripadaju [oblasti 00](../00_intro/README.md) i [oblasti 01](../01_some_basic_sql_commands/README.md); lekcije 02–03 dodaju opštu osnovu o bazama i praktičnu pripremu kursnog okruženja, a ne ponavljaju detaljno arhitekturu iz uvoda.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                                                     | SQLite izvor                                                                                                                   | Plan obrade                                                                              |
| --: | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------- |
|   1 | [Orijentacija u ažuriranoj stazi, bazama i redosledu rada](./01_postgresql_brightwater_course_orientation.md) | [Dobro došli u ažurirani kurs](../../sqlite_for_beginners/07_course_updates_intro/01_welcome_to_updated_course.md)             | Pripremljena za proveru                                                                  |
|   2 | [Šta je sistem baze podataka i gde se koristi](./02_what_a_database_system_is_and_where_it_is_used.md)        | [Šta je SQLite i gde se koristi](../../sqlite_for_beginners/07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.md) | Opšti pojmovi, relacioni model, namene i kriterijumi izbora; teorija i primer provereni. |
|   3 | [Priprema PostgreSQL okruženja za učenje](./03_setting_up_a_postgresql_learning_environment.md)               | [Podešavanje SQLite-a](../../sqlite_for_beginners/07_course_updates_intro/03_set_up_sqlite.md)                                 | Provera klijenta, kursnog servera i Brightwater baze; read-only upiti provereni.         |
|   4 | [Povezivanje sa Brightwater PostgreSQL bazom](./04_connecting_to_brightwater_postgresql_database.md)          | [Otvaranje Brightwater baze](../../sqlite_for_beginners/07_course_updates_intro/04_open_the_brightwater_database.md)           | Pripremljena za proveru                                                                  |
|   5 | [Pregled Brightwater šeme u `psql`-u i VS Code-u](./05_postgresql_brightwater_schema_tour.md)                 | [Pregled DB Browser-a](../../sqlite_for_beginners/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md)                 | Teorija i obe read-only vežbe proverene                                                  |
|   6 | [Kreiranje i uklanjanje izolovane PostgreSQL baze](./06_create_and_delete_postgresql_database.md)             | [Kreiranje i brisanje baze](../../sqlite_for_beginners/07_course_updates_intro/06_create_and_delete_database.md)               | Ručni `createdb`/`dropdb` postupak proveren nad jedinstvenom probnom bazom.              |

## Fokus oblasti

- PostgreSQL baza `brightwater_postgresql_practice` je već pripremljena na portu `5433`; koristi je za povezivanje i pregled, a ne za ponovno izvršavanje šeme ili uvoznika.
- `psql` meta-komande i rad sa lokalnim klijentom ostaju u CLI materijalima; obični SQL upiti pripadaju SQL skriptama.
- Kreiranje i uklanjanje baze u PostgreSQL-u deluje na nivou klastera. Praktične primere ograniči na izričito izdvojenu probnu bazu; nikada ne usmeravaj `DROP DATABASE` ka Brightwater, Chinook ili bazi aplikacije.
- SQLAlchemy vežbe za svih šest lekcija oblasti 07 nalaze se u [PostgreSQL Brightwater paketu](../sqlalchemy_postgresql_brightwater/README.md). Primeri koriste read-only konekciju; lifecycle primer za lekciju 06 samo proverava privilegije i ne kreira niti briše bazu.

PostgreSQL Brightwater šema, tipovi, veza i pravila za postojeću radnu kopiju opisani su u [README-u baze](../brightwater/README.md). Lekcija 02 daje opštu teorijsku osnovu bez oslanjanja na jedan DBMS, a lekcija 03 koristi već pripremljeno kursno okruženje.

## Vežbe za lekciju 03

[SQL provera PostgreSQL okruženja](../sql/07_postgresql_course_updates_intro/03_set_up_postgresql.sql) prikazuje aktivnu bazu, šemu, rolu, port i verziju servera, pa zatim čita prodavnice iz Brightwater baze. Poveži se na `brightwater_postgresql_practice` na portu `5433`; svi blokovi su read-only.

## Vežbe za lekciju 04

Za potvrdu konekcije koristi [psql CLI proveru](../playground/cli/07_brightwater_connection_check.txt) i [read-only SQL proveru](../sql/07_postgresql_course_updates_intro/04_connecting_to_brightwater_database.sql). Obe ciljaju `brightwater_postgresql_practice` na portu `5433`; CLI fajl prikazuje endpoint kroz `\conninfo`, a SQL fajl vraća aktivnu bazu, šemu, rolu i port bez pristupa podacima tabela.

## Vežbe za lekciju 05

Za pregled šeme koristi [psql CLI obilazak](../playground/cli/08_brightwater_schema_tour.txt) i [read-only SQL upite nad metapodacima](../sql/07_postgresql_course_updates_intro/05_brightwater_schema_tour.sql). CLI fajl prikazuje tabele i strukturu pomoću `\dt`, `\d` i `\d+`; SQL fajl čita `information_schema` i nekoliko proizvoda. Nijedan fajl ne menja šemu ili podatke.

## Uputstvo za lekciju 06

Lekcija [Kreiranje i uklanjanje izolovane PostgreSQL baze](./06_create_and_delete_postgresql_database.md) sadrži ručne Bash primere za `createdb` i `dropdb`. [SQL provera pred vežbu](../sql/07_postgresql_course_updates_intro/06_create_and_delete_database.sql) samo čita privilegije i spisak postojećih baza; ne izvršava `CREATE DATABASE` niti `DROP DATABASE`. Lifecycle je proveren nad jedinstvenom probnom bazom na portu `5433`; kursna rola ima `CREATEDB`, ali nije superuser. Postojeće baze nisu menjane.

## SQLAlchemy vežbe za oblast 07

[SQLAlchemy 2.0 paket za PostgreSQL Brightwater](../sqlalchemy_postgresql_brightwater/README.md) sadrži Core, ORM i Inspector primere uparenе sa svim lekcijama ove oblasti. Primeri su read-only i koriste `brightwater_postgresql_practice` na portu `5433`; stvarno kreiranje ili uklanjanje baze ostaje zasebna, ručno potvrđena CLI vežba.
