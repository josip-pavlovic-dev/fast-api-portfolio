# Oblast 10 — Kreiranje šeme i izmena podataka

Ova oblast prati ažurirani SQLite deo o tipovima, tabelama, CRUD operacijama i objektima baze. PostgreSQL oblast 03 već uvodi osnove `CREATE TABLE`, ograničenja i `INSERT`/`UPDATE`/`DELETE`; ovde se te osnove proširuju PostgreSQL tipovima, `RETURNING`, `ON CONFLICT`, izmenama šeme, transakcijama i pogledima.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | PostgreSQL tipovi podataka i poređenje sa SQLite afinitetom i `STRICT` tabelama | [SQLite lekcija 01](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md) |
| 2 | `CREATE TABLE`, ključevi, ograničenja i strani ključevi | [SQLite lekcija 02](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md) |
| 3 | `INSERT`, `UPDATE` i `DELETE` sa `RETURNING` | [SQLite lekcija 03](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md) |
| 4 | `UPSERT` pomoću `INSERT ... ON CONFLICT` | [SQLite lekcija 04](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md) |
| 5 | `ALTER TABLE`, `DROP TABLE` i generisane kolone | [SQLite lekcija 05](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md) |
| 6 | Transakcije, `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT` | [SQLite lekcija 06](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md) |
| 7 | Pogledi i okidači | [SQLite lekcija 07](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/07_views_and_triggers.md) |

## Fokus oblasti

- Objasni razlike između SQLite afiniteta tipa i PostgreSQL tipova sa proverom vrednosti, uključujući `identity`, `numeric`, datumske i JSON tipove gde su relevantni.
- Pokaži kako ograničenja sprovode pravila integriteta i razlikuj ponašanje `DEFAULT`, `NOT NULL`, `CHECK`, `UNIQUE` i stranih ključeva.
- Uporedi SQLite `RETURNING` primere sa PostgreSQL `RETURNING`; obradi `ON CONFLICT` kao PostgreSQL `UPSERT` mehanizam.
- Pri `ALTER TABLE` i `DROP TABLE` objasni posledice po zavisne objekte i podatke pre nego što se primer izvrši.
- Transakcije i greške obrađuj eksplicitno: razdvoji rollback naredbe od rollback-a cele transakcije i pokaži `SAVEPOINT` kada je koristan.

## Bezbedna praksa i SQLAlchemy

SQL skripte za ovu oblast će se nalaziti u `../sql/10_building_and_changing_data_UPDATED/`. Naredbe koje menjaju šemu ili podatke pokreći samo nad izolovanom bazom `sql_learning` na portu `5433` ili nad namenskom probnom bazom; ne menjaj Brightwater ili Chinook nastavne baze. SQLAlchemy 2.0 vežbe mogu da prikažu ORM/Core DML, transakcije i migracije, ali ne pozivaj `Base.metadata.create_all()` nad postojećom kursnom bazom; postojeće baze se menjaju kontrolisanim migracijama.
