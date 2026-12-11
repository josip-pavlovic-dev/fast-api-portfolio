# SQLAlchemy 2.0 sa PostgreSQL Brightwater bazom

Ovaj paket povezuje [oblast 07 PostgreSQL kursa](../07_postgresql_course_updates_intro/README.md) sa SQLAlchemy 2.0 i postojećom bazom [`brightwater_postgresql_practice`](../brightwater/README.md). Uparuje se sa SQLite primerima iz [`sqlalchemy_brightwater/playground/07_course_updates_intro`](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/07_course_updates_intro/), ali koristi poseban PostgreSQL engine, `psycopg` drajver i PostgreSQL ORM mapiranja. Ne sadrži FastAPI rute, Pydantic šeme ni autentifikaciju.

## Struktura

```text
sqlalchemy_postgresql_brightwater/
├── __init__.py
├── models.py
├── db/
│   ├── __init__.py
│   ├── base.py
│   ├── database.py
│   └── session.py
├── playground/
│   └── 07_course_updates_intro/
│       ├── 01_postgresql_brightwater_course_orientation.py
│       ├── 02_what_a_database_system_is_and_where_it_is_used.py
│       ├── 03_setting_up_a_postgresql_learning_environment.py
│       ├── 04_connecting_to_brightwater_postgresql_database.py
│       ├── 05_postgresql_brightwater_schema_tour.py
│       └── 06_create_and_delete_postgresql_database.py
└── tests/
    ├── __init__.py
    └── test_models.py
```

`Base` je deklarativna baza, a `models.py` mapira svih osam Brightwater tabela, njihove ključeve, indekse, ograničenja i ORM relacije. PostgreSQL tipovi ostaju precizno predstavljeni: datumi su `date`, novčani iznosi su `numeric` i vraćaju se kao `Decimal`, `discontinued` je `boolean`, a `attributes` je `jsonb`. `database.py` povezuje se sa PostgreSQL 19 na portu `5433`, bazom `brightwater_postgresql_practice` i lokalnim Unix socket-om.

## Bezbedna konekcija

Engine postavlja `default_transaction_read_only=on`, zato su svi primeri namenjeni čitanju. Modeli opisuju postojeću PostgreSQL šemu; **nemoj** pokretati `Base.metadata.create_all()` ili `drop_all()` nad kursnom bazom, ponovo primenjivati `schema.sql` ili pokretati importer. Testovi proveravaju model u odnosu na stvarnu šemu, relacije i read-only konekciju; ne menjaju podatke.

Pokreći komande iz korena repozitorijuma. Primer:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/07_course_updates_intro/01_postgresql_brightwater_course_orientation.py
```

Zameni poslednju putanju skriptom koju želiš da pokreneš. Izričito navedi kursni port `5433`; port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Za testove koristi isti Python interpreter i `PYTHONPATH`:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python -m pytest \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/tests
```

## Vežbe oblasti 07

| PostgreSQL lekcija                                                                                                                        | SQLAlchemy primer                                                                                                                                                                                                                    |
| ----------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| [01 — Orijentacija u Brightwater stazi](../07_postgresql_course_updates_intro/01_postgresql_brightwater_course_orientation.md)            | [01_postgresql_brightwater_course_orientation.py](./playground/07_course_updates_intro/01_postgresql_brightwater_course_orientation.py) — SQLAlchemy Core i read-only brojanje proizvoda.                                            |
| [02 — Sistem baze podataka i njegova primena](../07_postgresql_course_updates_intro/02_what_a_database_system_is_and_where_it_is_used.md) | [02_what_a_database_system_is_and_where_it_is_used.py](./playground/07_course_updates_intro/02_what_a_database_system_is_and_where_it_is_used.py) — Core izraz za filtriranje i sortiranje kupaca.                                   |
| [03 — Priprema PostgreSQL okruženja](../07_postgresql_course_updates_intro/03_setting_up_a_postgresql_learning_environment.md)            | [03_setting_up_a_postgresql_learning_environment.py](./playground/07_course_updates_intro/03_setting_up_a_postgresql_learning_environment.py) — potvrda baze, role, porta i verzije servera, zatim čitanje prodavnica.               |
| [04 — Povezivanje sa Brightwater bazom](../07_postgresql_course_updates_intro/04_connecting_to_brightwater_postgresql_database.md)        | [04_connecting_to_brightwater_postgresql_database.py](./playground/07_course_updates_intro/04_connecting_to_brightwater_postgresql_database.py) — ORM upit nad prodavnicama i samoreferentnom vezom kategorija.                      |
| [05 — Pregled Brightwater šeme](../07_postgresql_course_updates_intro/05_postgresql_brightwater_schema_tour.md)                           | [05_postgresql_brightwater_schema_tour.py](./playground/07_course_updates_intro/05_postgresql_brightwater_schema_tour.py) — SQLAlchemy Inspector za šemu, zatim read-only ORM upiti nad proizvodima, kupcima i porudžbinama.         |
| [06 — Kreiranje i uklanjanje baze](../07_postgresql_course_updates_intro/06_create_and_delete_postgresql_database.md)                     | [06_create_and_delete_postgresql_database.py](./playground/07_course_updates_intro/06_create_and_delete_postgresql_database.py) — read-only provera trenutne baze i privilegija; ne izvršava `CREATE DATABASE` niti `DROP DATABASE`. |

PostgreSQL kreiranje i uklanjanje baze su klaster-administrativne operacije, ne ORM operacije. Za njih koristi isključivo ručno opisan, odobren lifecycle postupak iz lekcije 06 i namensku probnu bazu; ovaj Python primer služi samo kao bezbedan preflight.
