# Oblast 00 — Uvod u PostgreSQL

Ova oblast uvodi PostgreSQL kao relacioni sistem koji radi sa zasebnim serverskim procesom i klijentskim alatima. Prati ciljeve [SQLite oblasti 00](../../sqlite_for_beginners/00_intro/README.md), ali ne kopira model lokalnog SQLite fajla: PostgreSQL ima klaster, baze, šeme, role i konekcije ka serveru.

## Referentni cheatsheet-ovi za ceo kurs i šire

- [PostgreSQL Cheatsheet — Junior](./postgresql_cheatsheet_junior.md) — praktični referentni pregled SQL-a, `psql` komandi, dizajna šeme, privilegija i čestih zadataka.
- [PostgreSQL Cheatsheet — Senior](./postgresql_cheatsheet_senior.md) — širi stručni pregled transakcija, planova, indeksiranja, bezbednosti, particionisanja i operativnog rada.

Cheatsheet-ovi su referentni izvori koji dopunjuju kurs i namerno obuhvataju i važne PostgreSQL teme izvan lokalnih lekcija. To što je tema navedena u cheatsheet-u ne znači da je već proučena; za stvarni redosled učenja i bezbedan izbor baze prati README konkretne oblasti.

## Plan lekcija

| #   | PostgreSQL lekcija                                                                                                      | Veza sa SQLite oblašću 00                                                 | Status                  |
| --- | ----------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- | ----------------------- |
| 1   | [Šta je PostgreSQL: sistem baze podataka, server i klijent](./01_what_is_postgresql.md)                                 | [Šta je SQLite](../../sqlite_for_beginners/00_intro/01_what_is_sqlite.md) | Pregledana              |
| 2   | [PostgreSQL klaster, baze, šeme i role](./02_postgresql_cluster_database_schema_roles.md)                               | Osnovni pojmovi baza podataka                                             | Pregledana              |
| 3   | [Povezivanje sa PostgreSQL-om pomoću `psql`](./03_connecting_to_postgresql_with_psql.md)                                | Povezivanje sa SQLite bazom                                               | Pregledana              |
| 4   | [Korišćenje postojeće baze: `psql \connect` i SQLite `ATTACH`](./04_postgresql_switching_databases_vs_sqlite_attach.md) | Otvaranje i priključivanje Chinook baze                                   | Pripremljena za proveru |

## Rečnik termina

[Rečnik termina za oblast 00](./recnik_termina.md) prikuplja stručne pojmove po lekcijama. Početni spisak kandidata zasniva se na lekciji 01, a dopunjava se kada završiš naredne lekcije.

Sve lekcije i prateći kursni materijali za PostgreSQL su završeni. Dalja pitanja o kursu beleže se kao pitanja i detaljni odgovori u [PostgreSQL Q&A folderu](../pitanja_i_odgovori_postgresql/); cheatsheet-ovi se održavaju kao šira referentna literatura.

## SQL vežbe

Čisti SQL primeri za ovu oblast nalaze se u folderu [sql/00_intro/](../sql/00_intro/). Pokreni fajlove 01–03 nad bazom `sql_learning` na portu `5433`; za fajl 04 prvo se poveži sa bazom `chinook_postgresql_practice` na istom portu. Skripte su samo za čitanje. `psql` meta-komande, uključujući `\connect`, pripadaju [CLI vežbama](../playground/cli/README.md), ne SQL fajlovima.

| Lekcija                      | SQL fajl                                                                                                                         | Baza                          |
| ---------------------------- | -------------------------------------------------------------------------------------------------------------------------------- | ----------------------------- |
| Šta je PostgreSQL            | [01_what_is_postgresql.sql](../sql/00_intro/01_what_is_postgresql.sql)                                                           | `sql_learning`                |
| Klaster, baze, šeme i role   | [02_postgresql_cluster_database_schema_roles.sql](../sql/00_intro/02_postgresql_cluster_database_schema_roles.sql)               | `sql_learning`                |
| Povezivanje pomoću `psql`    | [03_connecting_to_postgresql_with_psql.sql](../sql/00_intro/03_connecting_to_postgresql_with_psql.sql)                           | `sql_learning`                |
| `\connect` i SQLite `ATTACH` | [04_postgresql_switching_databases_vs_sqlite_attach.sql](../sql/00_intro/04_postgresql_switching_databases_vs_sqlite_attach.sql) | `chinook_postgresql_practice` |

## CLI vežbe

CLI primeri nalaze se u [PostgreSQL CLI folderu](../playground/cli/README.md) i pokreću se kroz `psql`. Vežbe 01–03 proveravaju klijenta, hijerarhiju baze i detalje konekcije; vežba 04 demonstrira prelazak između `sql_learning` i Chinook baze pomoću `\connect` i izvršava samo `SELECT`. Sve koriste PostgreSQL 19 klaster na portu `5433` i ne menjaju podatke ni šemu.

Za samostalne primere koristi bazu `sql_learning` u PostgreSQL 19 klasteru na portu `5433`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). Nemoj koristiti Chinook bazu za primere koji menjaju šemu ili podatke.
