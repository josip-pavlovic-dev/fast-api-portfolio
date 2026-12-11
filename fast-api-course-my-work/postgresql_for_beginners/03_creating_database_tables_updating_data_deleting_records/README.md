# Oblast 03 — Kreiranje tabela, izmena podataka i brisanje zapisa u PostgreSQL-u

Ova oblast je PostgreSQL par [SQLite oblasti 03](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/README.md). Redosled lekcija prati izvorni kurs, dok se tipovi, ograničenja, identiteti, transakcije i ponašanje PostgreSQL-a objašnjavaju prema pravilima PostgreSQL-a, a ne kao prepis SQLite primera.

## Lekcije

| #   | PostgreSQL lekcija                                                                                | Polazna SQLite lekcija                                                                                                                                         |
| --- | ------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | [Ograničenja (`constraints`)](./01_postgresql_constraints.md)                                     | [SQLite ograničenja](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md)                           |
| 2   | [`CREATE TABLE` i planiranje modela — prvi deo](./02_postgresql_create_table_statement_part_1.md) | [`CREATE TABLE` — prvi deo](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/02_sqlite_create_table_statement_part_1.md)  |
| 3   | [`CREATE TABLE` — drugi deo](./03_postgresql_create_table_statement_part_2.md)                    | [`CREATE TABLE` — drugi deo](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/03_sqlite_create_table_statement_part_2.md) |
| 4   | [`INSERT INTO`](./04_postgresql_insert_into_table_statement.md)                                   | [`INSERT INTO`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/04_sqlite_INSERT_INTO_table_statement.md)                |
| 5   | [`UPDATE`](./05_postgresql_update_statement.md)                                                   | [`UPDATE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/05_sqlite_UPDATE_statement.md)                                |
| 6   | [`DELETE`](./06_postgresql_delete_statement.md)                                                   | [`DELETE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/06_sqlite_DELETE_statement.md)                                |
| 7   | [`DROP TABLE`](./07_postgresql_drop_table_statement.md)                                           | [`DROP TABLE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/07_sqlite_DROP_table_statement.md)                        |

## SQL vežbe i obim

Odgovarajući SQL fajlovi nalaze se u [oblasti 03 u PostgreSQL `sql` folderu](../sql/03_creating_database_tables_updating_data_deleting_records/). Teorijski materijal i SQL vežbe za svih sedam lekcija su pripremljeni; oblast 03 je time završena.

Za samostalne vežbe koristi bazu `sql_learning` na portu `5433`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). Nemoj koristiti `chinook_postgresql_practice` niti bazu aplikacije za primere koji menjaju šemu ili podatke.

Za oblast 03 ne priprema se SQLAlchemy materijal; fokus je na PostgreSQL teoriji i SQL vežbama.
