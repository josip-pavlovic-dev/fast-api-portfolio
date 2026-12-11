# Oblast 00 — Uvod u PostgreSQL

Ova oblast uvodi PostgreSQL kao relacioni sistem koji radi sa zasebnim serverskim procesom i klijentskim alatima. Prati ciljeve [SQLite oblasti 00](../../sqlite_for_beginners/00_intro/README.md), ali ne kopira model lokalnog SQLite fajla: PostgreSQL ima klaster, baze, šeme, role i konekcije ka serveru.

## Cheatsheets za ceo kurs

- [PostgreSQL Cheatsheet — Junior](./postgresql_cheatsheet_junior.md) — praktični pregled SQL-a, `psql` komandi i tipičnih zadataka.
- [PostgreSQL Cheatsheet — Senior](./postgresql_cheatsheet_senior.md) — napredni pregled upita, transakcija, planova, indeksiranja i administracije.

## Plan lekcija

| #   | PostgreSQL lekcija                                                                                                      | Veza sa SQLite oblašću 00                                                 | Status                  |
| --- | ----------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- | ----------------------- |
| 1   | [Šta je PostgreSQL: sistem baze podataka, server i klijent](./01_what_is_postgresql.md)                                 | [Šta je SQLite](../../sqlite_for_beginners/00_intro/01_what_is_sqlite.md) | Pregledana              |
| 2   | [PostgreSQL klaster, baze, šeme i role](./02_postgresql_cluster_database_schema_roles.md)                               | Osnovni pojmovi baza podataka                                             | Pregledana              |
| 3   | [Povezivanje sa PostgreSQL-om pomoću `psql`](./03_connecting_to_postgresql_with_psql.md)                                | Povezivanje sa SQLite bazom                                               | Pregledana              |
| 4   | [Korišćenje postojeće baze: `psql \connect` i SQLite `ATTACH`](./04_postgresql_switching_databases_vs_sqlite_attach.md) | Otvaranje i priključivanje Chinook baze                                   | Pripremljena za proveru |

Ostale lekcije će se pripremati pojedinačno, nakon provere prethodne. Ne postoje prazni fajlovi za planirane lekcije.

## CLI vežbe

CLI primeri nalaze se u [PostgreSQL CLI folderu](../playground/cli/README.md) i pokreću se kroz `psql`. Vežbe 01–03 proveravaju klijenta, hijerarhiju baze i detalje konekcije; vežba 04 demonstrira prelazak između `sql_learning` i Chinook baze pomoću `\connect` i izvršava samo `SELECT`. Sve koriste PostgreSQL 19 klaster na portu `5433` i ne menjaju podatke ni šemu.

Za samostalne primere koristi bazu `sql_learning` u PostgreSQL 19 klasteru na portu `5433`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). Nemoj koristiti Chinook bazu za primere koji menjaju šemu ili podatke.
