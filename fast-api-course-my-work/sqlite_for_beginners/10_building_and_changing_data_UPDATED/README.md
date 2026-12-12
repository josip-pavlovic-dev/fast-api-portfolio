# Oblast 10 — Kreiranje i promena podataka

Ova oblast obrađuje kako se podaci i šema definišu, proveravaju i menjaju: od tipova i ograničenja do `INSERT`, `UPDATE`, `DELETE`, transakcija, pogleda i okidača. Nastavlja se na ranije Brightwater analize, ali vežbe koje menjaju bazu moraju biti izolovane od referentnih i radnih baza.

## Plan lekcija

1. [Tipovi podataka, afinitet tipa i `STRICT` tabele](./01_data_types_type_affinity_and_STRICT_tables.md)
2. [`CREATE TABLE`, ključevi, ograničenja i strani ključevi](./02_CREATE_TABLE_keys_constraints_and_FK.md)
3. [`INSERT`, `UPDATE`, `DELETE` i `RETURNING`](./03_INSERT_UPDATE_and_DELETE_with_RETURNING.md)
4. [`UPSERT`: unos ili izmena u jednom koraku](./04_UPSERT_insert_or_update_in_one_step.md)
5. [`ALTER TABLE`, `DROP TABLE` i generisane kolone](./05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md)
6. [Transakcije: `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](./06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md)
7. [Pogledi i okidači](./07_views_and_triggers.md)

## Praktični materijali

- SQL vežbe su u [`playground/sql/10_building_and_changing_data_UPDATED/`](../playground/sql/10_building_and_changing_data_UPDATED/).
- SQLAlchemy 2.0 primeri su u [`sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/`](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/).
- SQLite CLI skripte i bezbedan način pokretanja nalaze se u [CLI README-u](../playground/cli/README.md).

## Bezbedan rad sa bazom

Izvorna [Brightwater baza](../07_course_updates_intro/SQLite_course_lesson_files/brightwater.db) je neizmenljiva referenca, a [Brightwater practice kopija](../playground/databases/brightwater_practice.db) se koristi za upite koji čitaju postojeće podatke. Vežbe koje kreiraju privremene ili trajne objekte, menjaju redove ili testiraju rollback pokreći samo u novoj memorijskoj `:memory:` bazi ili u namenskoj probnoj kopiji prema uputstvu lekcije.

Korisnik je odobrio da asistent u vežbama oblasti 10 kreira, menja i briše tabele (`CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`). Ovo odobrenje važi samo u novoj `:memory:` konekciji ili namenskoj, sveže kreiranoj probnoj kopiji predviđenoj za konkretnu lekciju; ne obuhvata izvorne `brightwater.db` i `chinook.db`, postojeće radne kopije, `sandbox.db` ni druge trajne baze. Pre izvršavanja proveri aktivnu bazu pomoću `PRAGMA database_list`; nemoj brisati ili prepisivati fajl baze. Izmena redova podataka ostaje ograničena uputstvima konkretne DML lekcije.

Prva lekcija kreira samo `TEMP` tabele i zato se pokreće u novoj memorijskoj konekciji. Iz korena repozitorijuma:

```bash
sqlite3 :memory:
```

U SQLite promptu učitaj SQL fajl:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.sql
```

Za SQLAlchemy primer koristi repozitorijumski Python interpreter:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.py
```

Uči lekcije redom i pokreći promene nad izolovanom bazom. `STRICT` i ograničenja kontrolišu podatke u SQLite-u, ali ne zamenjuju aplikacionu validaciju, migracije ili pažljivo izabranu transakciju.
