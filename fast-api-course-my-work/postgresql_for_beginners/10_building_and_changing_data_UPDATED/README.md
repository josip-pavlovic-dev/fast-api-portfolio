# Oblast 10 — Kreiranje šeme i izmena podataka

Ova oblast prati ažurirani SQLite deo o tipovima, tabelama, CRUD operacijama i objektima baze. PostgreSQL oblast 03 već uvodi osnove `CREATE TABLE`, ograničenja i `INSERT`/`UPDATE`/`DELETE`; ovde se te osnove proširuju PostgreSQL tipovima, `RETURNING`, `ON CONFLICT`, izmenama šeme, transakcijama i pogledima.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                                                                       | SQLite izvor                                                                                                                                                                                                   |
| --: | ------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [PostgreSQL tipovi podataka, SQLite afinitet i `STRICT` tabele](./01_postgresql_data_types_type_affinity_and_strict_tables.md)  | [SQLite lekcija 01](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md); PostgreSQL teorija, read-only SQL i SQLAlchemy primer su pripremljeni. |
|   2 | [`CREATE TABLE`, ključevi, ograničenja i strani ključevi](./02_postgresql_create_table_keys_constraints_and_foreign_keys.md)    | [SQLite lekcija 02](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md); SQL i SQLAlchemy vežbe sa privremenim tabelama su pripremljeni.              |
|   3 | [`INSERT`, `UPDATE` i `DELETE` sa `RETURNING`](./03_postgresql_insert_update_and_delete_with_returning.md)                      | [SQLite lekcija 03](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md)                                                                            |
|   4 | [`UPSERT` pomoću `INSERT ... ON CONFLICT`](./04_postgresql_upsert_insert_or_update.md)                                          | [SQLite lekcija 04](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md)                                                                                |
|   5 | [`ALTER TABLE`, `DROP TABLE` i generisane kolone](./05_postgresql_alter_table_drop_table_and_generated_columns.md)              | [SQLite lekcija 05](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md)                                                                       |
|   6 | [Transakcije, `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](./06_postgresql_transactions_begin_commit_rollback_and_savepoint.md) | [SQLite lekcija 06](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md)                                                                   |
|   7 | [Pogledi i okidači](./07_postgresql_views_and_triggers.md)                                                                      | [SQLite lekcija 07](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/07_views_and_triggers.md)                                                                                                 |

## Fokus oblasti

- Objasni razlike između SQLite afiniteta tipa i PostgreSQL tipova sa proverom vrednosti, uključujući `identity`, `numeric`, datumske i JSON tipove gde su relevantni.
- Pokaži kako ograničenja sprovode pravila integriteta i razlikuj ponašanje `DEFAULT`, `NOT NULL`, `CHECK`, `UNIQUE` i stranih ključeva.
- Uporedi SQLite `RETURNING` primere sa PostgreSQL `RETURNING`; obradi `ON CONFLICT` kao PostgreSQL `UPSERT` mehanizam.
- Pri `ALTER TABLE` i `DROP TABLE` objasni posledice po zavisne objekte i podatke pre nego što se primer izvrši.
- Transakcije i greške obrađuj eksplicitno: razdvoji rollback naredbe od rollback-a cele transakcije i pokaži `SAVEPOINT` kada je koristan.
- Razlikuj običan view od materijalizovanog pogleda; objasni automatsku updatable podršku, `WITH CHECK OPTION`, trigger funkcije, `OLD`/`NEW`, row-level i statement-level okidače i njihovu vezu sa transakcijom.

## Bezbedna praksa i SQLAlchemy

Lekcija 01 koristi read-only upite nad Brightwater-om. Lekcije 02–07 koriste isključivo `sql_learning` na portu `5433` i privremene PostgreSQL objekte; lekcija 02 proverava ograničenja, lekcije 03–04 menjaju samo sintetičke kupce i kartice, lekcija 05 vežba DDL, lekcija 06 transakcije nad probnim računima, a lekcija 07 poglede i okidače nad sintetičkim podacima. Lekcija 04 proverava PostgreSQL 19 za `ON CONFLICT DO SELECT`, a lekcija 05 PostgreSQL 18+ za `VIRTUAL` generisane kolone. Lekcija 07 drži trigger funkciju u `pg_temp`; PostgreSQL 19 ne podržava privremene materijalizovane poglede, pa ih vežba ne kreira. Svi objekti se uklanjaju eksplicitno ili nestaju zatvaranjem konekcije. Korisnik je odobrio asistentu da u vežbama ove oblasti kreira, menja i briše tabele (`CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`) samo u `sql_learning` ili namenskoj, izolovanoj probnoj bazi. Ovo ne dozvoljava izmene u Brightwater-u, Chinook-u, bazi aplikacije ili drugim postojećim bazama. Za SQLAlchemy koristi samo zaseban scratch engine iz primera, nikada read-only `SessionLocal` nad kursnom bazom niti `Base.metadata.create_all()` nad postojećim tabelama. Ovoj oblasti nisu potrebni posebni `.txt` CLI fajlovi: koristi običan SQL, `psql` ili SQLTools.

## Vežba za lekciju 02

Pročitaj [PostgreSQL teoriju](./02_postgresql_create_table_keys_constraints_and_foreign_keys.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/02_postgresql_create_table_keys_constraints_and_foreign_keys.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/02_create_table_keys_constraints_and_foreign_keys.py). Obe vežbe potvrđuju da su povezane na `sql_learning` i koriste samo privremene tabele; SQLAlchemy koristi `NullPool` da bi se konekcija i njeni objekti zatvorili po završetku.

Pokreni ceo SQL fajl iz korena repozitorijuma u jednoj `psql` konekciji:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/02_postgresql_create_table_keys_constraints_and_foreign_keys.sql
```

U SQLTools-u koristi **Run Selected Query** i pokreći blokove redom preko iste aktivne konekcije, jer privremene tabele žive u jednoj PostgreSQL sesiji. Za Python primer koristi `.venv/bin/python` iz korena repozitorijuma:

```bash
.venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/02_create_table_keys_constraints_and_foreign_keys.py
```

## Vežba za lekciju 03

Pročitaj [PostgreSQL teoriju](./03_postgresql_insert_update_and_delete_with_returning.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/03_postgresql_insert_update_and_delete_with_returning.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/03_insert_update_and_delete_with_returning.py). Skripta proverava bazu `sql_learning` i port `5433`, kreira samo `TEMP` tabele, koristi `RETURNING` i na kraju uklanja privremene objekte. Namerni `UPDATE` bez `WHERE` nalazi se u jednom `BEGIN`/`ROLLBACK` bloku; pokreni taj blok kao celinu da transakcija ne bude prekinuta između naredbi.

Pokreni ceo SQL fajl iz korena repozitorijuma u jednoj `psql` konekciji:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/03_postgresql_insert_update_and_delete_with_returning.sql
```

U SQLTools-u koristi **Run Selected Query** i istu aktivnu konekciju za sve blokove. Za Python primer koristi `.venv` i kursni `PYTHONPATH` iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/03_insert_update_and_delete_with_returning.py
```

## Vežba za lekciju 04

Pročitaj [PostgreSQL teoriju](./04_postgresql_upsert_insert_or_update.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/04_postgresql_upsert_insert_or_update.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/04_upsert_insert_or_update.py). Primeri koriste samo `TEMP` tabele u `sql_learning` na portu `5433`; SQL skripta i Python primer proveravaju PostgreSQL 19 jer vežba uključuje `ON CONFLICT DO SELECT`. SQLAlchemy koristi `DO UPDATE`/`DO NOTHING` dijalektne izraze, a `DO SELECT` prosleđuje kroz `text()` u skladu sa dostupnim API-jem.

Pokreni ceo SQL fajl iz korena repozitorijuma u jednoj `psql` konekciji:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/04_postgresql_upsert_insert_or_update.sql
```

U SQLTools-u koristi **Run Selected Query** i istu aktivnu konekciju za sve blokove. Za Python primer koristi `.venv` i kursni `PYTHONPATH` iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/04_upsert_insert_or_update.py
```

## Vežba za lekciju 05

Pročitaj [PostgreSQL teoriju](./05_postgresql_alter_table_drop_table_and_generated_columns.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/05_postgresql_alter_table_drop_table_and_generated_columns.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/05_alter_table_drop_table_and_generated_columns.py). Obe vežbe proveravaju `sql_learning` na portu `5433`, koriste samo privremene tabele i zahtevaju PostgreSQL 18+ zbog `VIRTUAL` generisanih kolona. SQLAlchemy 2.0.38 mapira `STORED` kolonu pomoću `Computed(..., persisted=True)`, a PostgreSQL `VIRTUAL` izvršava eksplicitnim DDL-om jer ga ta verzija dijalekta ne može kompajlirati kroz `Computed(persisted=False)`.

Pokreni ceo SQL fajl iz korena repozitorijuma u jednoj `psql` konekciji:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/05_postgresql_alter_table_drop_table_and_generated_columns.sql
```

U SQLTools-u koristi **Run Selected Query** i istu aktivnu konekciju za sve blokove. Za Python primer koristi `.venv` i kursni `PYTHONPATH` iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/05_alter_table_drop_table_and_generated_columns.py
```

## Vežba za lekciju 06

Pročitaj [PostgreSQL teoriju](./06_postgresql_transactions_begin_commit_rollback_and_savepoint.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/06_postgresql_transactions_begin_commit_rollback_and_savepoint.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_begin_commit_rollback_and_savepoint.py). Obe vežbe proveravaju da su povezane na `sql_learning` i port `5433`, koriste samo privremene tabele i demonstriraju `COMMIT`, ceo `ROLLBACK` i `SAVEPOINT`. SQLAlchemy primer vezuje `Session` za otvorenu `Connection`, tako da svi koraci vide iste privremene tabele.

Pokreni ceo SQL fajl iz korena repozitorijuma u jednoj `psql` konekciji:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/06_postgresql_transactions_begin_commit_rollback_and_savepoint.sql
```

U SQLTools-u koristi **Run Selected Query** i istu aktivnu konekciju za sve blokove. Za Python primer koristi `.venv` i kursni `PYTHONPATH` iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_begin_commit_rollback_and_savepoint.py
```

## Vežba za lekciju 07

Pročitaj [PostgreSQL teoriju](./07_postgresql_views_and_triggers.md), zatim pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/07_postgresql_views_and_triggers.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py). Obe vežbe proveravaju `sql_learning` na portu `5433` i koriste sintetičke podatke, privremene tabele i poglede; PostgreSQL trigger funkcija nalazi se u `pg_temp`, a okidač je vezan za privremenu tabelu. Zatvaranje konekcije uklanja sve preostale objekte.

Pokreni ceo SQL fajl iz korena repozitorijuma:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/10_building_and_changing_data_UPDATED/07_postgresql_views_and_triggers.sql
```

U SQLTools-u koristi **Run Selected Query** i istu aktivnu konekciju za sve blokove. Za Python primer koristi `.venv` i kursni `PYTHONPATH` iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py
```
