# Oblast 08 — Upiti nad podacima

Ova oblast nastavlja ažurirani Brightwater kurs praktičnim upitima za pregled i izveštavanje. Lekcije idu od osnovnog oblika `SELECT` upita, preko filtriranja i izraza, do projekta sa poslovnim pitanjima o oktobarskoj prodaji.

## Preduslovi i ciljevi

Započni nakon uvoda u [oblast 07](../07_course_updates_intro/README.md). U ovoj oblasti vežbaj da biraš kolone i izraze, primenjuješ uslove i sortiranje, postupaš sa `NULL`, koristiš tekstualne, numeričke i datumske funkcije, a zatim primeniš ih zajedno u izveštaju. Sve lekcije se odnose na čitanje podataka; ne menjaju šemu ni redove u Brightwater bazi.

## Lekcije i praktični primeri

1. [`SELECT`: kolone, izrazi i aliasi](./01_SELECT_columns_expressions_and_aliases.md) — [SQL](../playground/sql/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.py).
2. [Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada](./02_filtering_with_WHERE_AND_OR_and_brackets.md) — [SQL](../playground/sql/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.py).
3. [`IN`, `BETWEEN`, `LIKE` i `GLOB`](./03_IN_BETWEEN_LIKE_and_GLOB.md) — [SQL](../playground/sql/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.py).
4. [`NULL`: nedostajuća vrednost](./04_NULL_the_missing_value.md) — [SQL](../playground/sql/08_querying_data_UPDATED/04_NULL_the_missing_value.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/04_NULL_the_missing_value.py).
5. [`ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`](./05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md) — [SQL](../playground/sql/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.py).
6. [`CASE`: uslovna logika u upitu](./06_CASE_if_then_logic_in_a_query.md) — [SQL](../playground/sql/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.py).
7. [Tekstualne i numeričke funkcije](./07_text_and_number_functions.md) — [SQL](../playground/sql/08_querying_data_UPDATED/07_text_and_number_functions.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/07_text_and_number_functions.py).
8. [Datumi i vreme u SQLite-u](./08_dates_and_times_in_SQlite.md) — [SQL](../playground/sql/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.py).
9. [Projekat 1: oktobarski izveštaj prodavnice](./09_PROJECT_1_the_october_store_report.md) — [SQL izveštaji](../playground/sql/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.sql), [SQLAlchemy rešenje](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.py) i [projektni zadatak](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Project_1_brief.txt).

## Baza i pokretanje vežbi

Koristi Brightwater kao primarnu bazu, a Chinook samo za poređenje. Izvorni [brightwater.db](../07_course_updates_intro/SQLite_course_lesson_files/brightwater.db) i [chinook.db](../chinook/chinook.db) ostaju neizmenjeni; za ovu oblast otvori [brightwater_practice.db](../playground/databases/brightwater_practice.db) u read-only režimu. Detalji o lokalnim kopijama su u [README-u baza za vežbanje](../playground/databases/README.md).

Iz korena repozitorijuma otvori read-only SQLite CLI:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U CLI-ju učitaj pojedinačnu SQL vežbu pomoću `.read`; u VS Code-u ili drugom SQL editoru koristi **Run Selected Query** i proveri aktivnu konekciju. Na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.sql
```

SQLAlchemy primeri koriste read-only Brightwater sesiju. Iz korena repozitorijuma pokreni željeni `.py` fajl preko repozitorijumskog interpretera; promeni poslednju putanju na fajl lekcije:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.py
```

Upareni [PostgreSQL materijal oblasti 08](../../postgresql_for_beginners/08_querying_data_UPDATED/README.md) obrađuje iste poslovne teme i objašnjava razlike između SQLite-a i PostgreSQL-a.

Sledeća oblast je [09 — Spajanja i relacije](../09_joining_and_relationships_UPDATED/README.md).
