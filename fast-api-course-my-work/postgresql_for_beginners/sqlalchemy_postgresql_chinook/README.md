# SQLAlchemy 2.0 sa PostgreSQL Chinook bazom

Ovaj paket povezuje SQL lekcije iz
[PostgreSQL oblasti 02](../02_retriving_data_and_manipulating_data/README.md),
[oblasti 04](../04_postgresql_operators/README.md),
[oblasti 05](../05_table_joins/README.md) i svih devet lekcija
[oblasti 06](../06_postgresql_aggregate_functions/README.md) sa SQLAlchemy 2.0 ORM-om. Po uzoru je na
[SQLite `sqlalchemy_chinook`](../../sqlite_for_beginners/sqlalchemy_chinook/README.md),
ali mapira PostgreSQL bazu
[`chinook_postgresql_practice`](../chinook/README.md). Ne sadrži FastAPI rute,
Pydantic šeme ni autentifikaciju.

## Struktura

```text
sqlalchemy_postgresql_chinook/
├── __init__.py
├── models.py
├── db/
│   ├── __init__.py
│   ├── base.py
│   ├── database.py
│   └── session.py
├── playground/
│   ├── 02_retriving_data_and_manipulating_data/
│   │   ├── 01_select.py
│   │   ├── 02_all_columns.py
│   │   ├── 03_selected_columns.py
│   │   ├── 04_order_by.py
│   │   ├── 05_distinct.py
│   │   ├── 06_where.py
│   │   ├── 07_null_values.py
│   │   ├── 08_data_types.py
│   │   └── 09_aliases.py
│   ├── 04_postgresql_operators/
│   │   ├── 01_between.py
│   │   ├── 02_in.py
│   │   ├── 03_like.py
│   │   └── 04_glob_alternatives.py
│   ├── 05_table_joins/
│   │   ├── 01_left_join.py
│   │   ├── 02_inner_join.py
│   │   ├── 03_cross_join.py
│   │   └── 04_self_join.py
│   └── 06_postgresql_aggregate_functions/
│       ├── 01_aggregate_functions.py
│       ├── 02_avg_function.py
│       ├── 03_count_function.py
│       ├── 04_sum_function.py
│       ├── 05_max_function.py
│       ├── 06_min_function.py
│       ├── 07_string_agg_function.py
│       ├── 08_group_by_clause.py
│       └── 09_having_clause.py
└── tests/
    └── test_models.py
```

- `db/base.py` definiše zajedničku deklarativnu bazu.
- `models.py` mapira svih 11 tabela, njihove kolone, indekse, ključeve i ORM
  relacije.
- `db/database.py` povezuje se sa PostgreSQL 19 preko `psycopg` drajvera i
  podešava sesije kao read-only transakcije.
- `db/session.py` pruža generator `get_db()` bez zavisnosti od FastAPI-ja.
- `playground/02_retriving_data_and_manipulating_data/` sadrži po jedan
  izvršiv primer za svaku od devet SQL lekcija.
- `playground/04_postgresql_operators/` sadrži SQLAlchemy vežbe za četiri
  trenutno pripremljene lekcije PostgreSQL operatora.
- `playground/05_table_joins/` sadrži SQLAlchemy izraze za `LEFT JOIN` i
  `INNER JOIN`, Dekartov proizvod i self join pomoću `aliased()`, brojanje
  poklapanja, kardinalnost i poređenje filtera u `ON` i `WHERE`.
- `playground/06_postgresql_aggregate_functions/` sadrži uvodni primer za
  agregate nad celom tabelom i grupisanje, kao i primer `AVG()` sa rezultatnim
  tipovima, deljenjem, grupnim prosekom i `FILTER` klauzulom. Primer `COUNT()`
  obuhvata brojanje grupa, različitih vrednosti i redova posle `LEFT JOIN`-a;
  `SUM()` obrađuje novčane iznose, trajanja, rezultatne tipove i dupliranje
  roditeljskih vrednosti posle `JOIN`-a; `MAX()` nalazi ekstreme, vraća redove
  koji ih dele i poredi tekst pod različitim kolacijama; `MIN()` pronalazi
  najkraće numere i obrađuje redove izjednačene po minimumu; `STRING_AGG()`
  pravi grupisane, uređene liste i obrađuje `NULL`, `DISTINCT` i `FILTER`;
  `GROUP BY` računa agregate po albumu, kombinaciji države i grada i mesecu,
  uz primere za `NULL`, prazan ulaz, `LEFT JOIN` i grupisanje po primarnom ključu;
  `HAVING` filtrira grupe po agregatima, poredi se sa `WHERE` i `FILTER`, a
  primer obuhvata implicitnu grupu, prazan ulaz, `NULL` i roditelje bez dece.
- `tests/test_models.py` proverava da se ORM metapodaci slažu sa stvarnom
  PostgreSQL šemom i da ORM čita postojeće podatke.

| Lekcija         | Primer                                                                                                |
| --------------- | ----------------------------------------------------------------------------------------------------- |
| `SELECT`        | [01_select.py](./playground/02_retriving_data_and_manipulating_data/01_select.py)                     |
| Sve kolone      | [02_all_columns.py](./playground/02_retriving_data_and_manipulating_data/02_all_columns.py)           |
| Izabrane kolone | [03_selected_columns.py](./playground/02_retriving_data_and_manipulating_data/03_selected_columns.py) |
| `ORDER BY`      | [04_order_by.py](./playground/02_retriving_data_and_manipulating_data/04_order_by.py)                 |
| `DISTINCT`      | [05_distinct.py](./playground/02_retriving_data_and_manipulating_data/05_distinct.py)                 |
| `WHERE`         | [06_where.py](./playground/02_retriving_data_and_manipulating_data/06_where.py)                       |
| `NULL`          | [07_null_values.py](./playground/02_retriving_data_and_manipulating_data/07_null_values.py)           |
| Tipovi          | [08_data_types.py](./playground/02_retriving_data_and_manipulating_data/08_data_types.py)             |
| Aliasi          | [09_aliases.py](./playground/02_retriving_data_and_manipulating_data/09_aliases.py)                   |

## Oblast 04 — PostgreSQL operatori

| Lekcija               | Primer                                                                                  |
| --------------------- | --------------------------------------------------------------------------------------- |
| `BETWEEN`             | [01_between.py](./playground/04_postgresql_operators/01_between.py)                     |
| `IN` / `NOT IN`       | [02_in.py](./playground/04_postgresql_operators/02_in.py)                               |
| `LIKE` / `ILIKE`      | [03_like.py](./playground/04_postgresql_operators/03_like.py)                           |
| Alternative za `GLOB` | [04_glob_alternatives.py](./playground/04_postgresql_operators/04_glob_alternatives.py) |

## Oblast 05 — PostgreSQL spajanje tabela

| Lekcija      | Primer                                                           |
| ------------ | ---------------------------------------------------------------- |
| `LEFT JOIN`  | [01_left_join.py](./playground/05_table_joins/01_left_join.py)   |
| `INNER JOIN` | [02_inner_join.py](./playground/05_table_joins/02_inner_join.py) |
| `CROSS JOIN` | [03_cross_join.py](./playground/05_table_joins/03_cross_join.py) |
| `SELF JOIN`  | [04_self_join.py](./playground/05_table_joins/04_self_join.py)   |

## Oblast 06 — PostgreSQL agregatne funkcije

| Tema                         | Primer                                                                                                |
| ---------------------------- | ----------------------------------------------------------------------------------------------------- |
| Agregati i grupisanje (uvod) | [01_aggregate_functions.py](./playground/06_postgresql_aggregate_functions/01_aggregate_functions.py) |
| `AVG()`                      | [02_avg_function.py](./playground/06_postgresql_aggregate_functions/02_avg_function.py)               |
| `COUNT()`                    | [03_count_function.py](./playground/06_postgresql_aggregate_functions/03_count_function.py)           |
| `SUM()`                      | [04_sum_function.py](./playground/06_postgresql_aggregate_functions/04_sum_function.py)               |
| `MAX()`                      | [05_max_function.py](./playground/06_postgresql_aggregate_functions/05_max_function.py)               |
| `MIN()`                      | [06_min_function.py](./playground/06_postgresql_aggregate_functions/06_min_function.py)               |
| `STRING_AGG()`               | [07_string_agg_function.py](./playground/06_postgresql_aggregate_functions/07_string_agg_function.py) |
| `GROUP BY`                   | [08_group_by_clause.py](./playground/06_postgresql_aggregate_functions/08_group_by_clause.py)         |
| `HAVING`                     | [09_having_clause.py](./playground/06_postgresql_aggregate_functions/09_having_clause.py)             |

Uvodni primer prikazuje zbirne vrednosti za račune i grupisane rezultate po
državi. `AVG()` primer obuhvata prosek trajanja, grupisanje po albumu,
celobrojno deljenje i razliku između proseka svih i različitih iznosa.
`COUNT()` primer poredi broj redova, vrednosti i različitih kombinacija, kao
i brojanje albuma posle `LEFT JOIN`-a. `SUM()` poredi zbir računa i stavki,
zbir po albumu i posledice spajanja više stavki sa istim računom. `MAX()`
vraća globalne i grupne maksimume, sve redove koji ih dele i najveće iznose
računa uz uslovni `FILTER`. `MIN()` vraća najkraća trajanja, sve numere koje
dele minimum i najraniji datum računa. `STRING_AGG()` spaja uređene nazive
numera, prikazuje uslovne liste i demonstrira `DISTINCT` sa separatorom.
`GROUP BY` primeri grupišu numere po albumu, račune po lokaciji i mesecu i
izvođače po broju albuma i numera, uz proveru `NULL`, praznih ulaza i `JOIN`-a.
`HAVING` bira albume i države po agregatnim uslovima, filtrira agregate u
implicitnoj grupi i nalazi izvođače bez albuma pomoću `LEFT JOIN`-a.

Primeri su read-only i koriste `SessionLocal`. `LEFT JOIN` pokazuje
nepoklopljene redove i razliku filtera u `ON` i `WHERE`; `INNER JOIN`
prikazuje samo poklopljene redove, brojanje parova, kardinalnost i ponovljene
nazive albuma; `CROSS JOIN` pravi Dekartov proizvod albuma i tipova medija;
`SELF JOIN` koristi `aliased()` da prikaže zaposlene i njihove rukovodioce.

## Šta se menja u odnosu na SQLite?

SQLAlchemy `select()`, `.where()`, `.order_by()` i `relationship()` pripadaju
Python API-ju. Engine bira PostgreSQL dijalekt, koji sastavlja PostgreSQL SQL;
`psycopg` je drajver koji razmenjuje podatke sa serverom. Isti ORM izraz ne
pretvara sve funkcije, tipove ili pravila sistema u univerzalnu sintaksu.

SQLite modeli zadržavaju originalne kolone kao `AlbumId` i mapiraju ih na
Python `album_id`. PostgreSQL kopija koristi stvarne kolone `album_id` i
`artist_id`, pa se mapiranje piše direktno u `snake_case`. Tipovi su takođe
prilagođeni PostgreSQL-u: npr. `Numeric(10, 2)` predstavlja `numeric(10,2)`,
a `DateTime(timezone=False)` predstavlja `timestamp without time zone`.

Modeli opisuju postojeću šemu. Sam import modela ne kreira tabele; u ovim
vežbama ne pozivaj `Base.metadata.create_all()` nad Chinook bazom.

## Pokretanje vežbi

Iz korena repozitorijuma pokreni primer željene lekcije sa `.venv` Python-om.
`PYTHONPATH` određuje PostgreSQL paket, pa ne dodaj istovremeno SQLite course
root ako želiš da izbegneš istoimene module iz drugog kursa.

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py
```

Zameni poslednji deo putanjom odgovarajuće skripte iz stabla iznad. Potrebna
su već instalirana SQLAlchemy 2.0 i `psycopg` paketi iz repozitorijumskog
`.venv` okruženja.

U VS Code-u možeš pokrenuti otvorenu vežbu i preko konfiguracije
**Python: PostgreSQL Chinook current file** u prikazu Run and Debug (F5).
Ona postavlja isti `PYTHONPATH` kao gornja komanda. Obično pokretanje Python
fajla bez ove konfiguracije ne postavlja putanju do paketa i zato može javiti
grešku `ModuleNotFoundError`.

Prvi SQLAlchemy primer koristi PostgreSQL izraze; `psql` i Python primeri se
povezuju sa istom bazom na portu `5433`. Engine traži od servera da otvara
read-only transakcije, što odgovara ovoj oblasti koja samo čita podatke.

## Provera tipova sa MyPy

Repozitorijumski [`mypy.ini`](../../../mypy.ini) podešava MyPy da pronađe
lokalne pakete za SQLite i PostgreSQL, kao i zavisnosti instalirane u `.venv`.
Iz korena repozitorijuma možeš proveriti primere iz oblasti 02, 04 i 05 ovako:

```bash
mypy --show-error-codes \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/*.py \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/04_postgresql_operators/*.py \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/05_table_joins/*.py \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/*.py
```

Ova MyPy putanja je odvojena od runtime `PYTHONPATH`-a i Pylance postavke
`python.analysis.extraPaths`.

## Pokretanje provera

Iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python -m pytest \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/tests
```

Testovi zahtevaju pokrenut PostgreSQL 19 klaster i pripremljenu
`chinook_postgresql_practice` bazu.
