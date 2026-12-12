# SQLAlchemy 2.0 sa PostgreSQL Brightwater bazom

Ovaj paket povezuje [oblast 07](../07_postgresql_course_updates_intro/README.md), prvih osam lekcija i završni projekat [oblasti 08](../08_querying_data_UPDATED/README.md), svih deset lekcija [oblasti 09](../09_joining_and_relationships_UPDATED/README.md), svih sedam lekcija [oblasti 10](../10_building_and_changing_data_UPDATED/README.md), lekcije [oblasti 11](../11_modern_postgresql_UPDATED/README.md), lekcije 01–02 i 04–10 [oblasti 12](../12_postgresql_administration_UPDATED/README.md) i capstone 13/01–02 sa SQLAlchemy 2.0. Read-only primeri oblasti 07–09, 11/01–05 i 12/02, 12/04–05, 12/07–10 koriste postojeće Brightwater i/ili Chinook baze kroz odgovarajuće session factories. Capstone 13/01 koristi zaseban read-write engine ka `brightwater_restore_capstone_13_01` i kreira view samo u toj restore kopiji; capstone 13/02 koristi drugi engine ka `brightwater_restore_handover_13_02` za health provere, indeks, analizu, view i verzionisanu migraciju. Izvorni `brightwater_postgresql_practice` ostaje read-only. Uparuje se sa SQLite primerima iz [`sqlalchemy_brightwater`](../../sqlite_for_beginners/sqlalchemy_brightwater/README.md), ali koristi posebne PostgreSQL engine-e, `psycopg` drajver i PostgreSQL ORM mapiranja. Vežbe oblasti 10 i 12/01, 12/05–10 koje rade staging, maintenance, migracioni ili developer demo koriste zaseban engine ka `sql_learning` i izolovane privremene objekte/transakcije; lekcije 12/07–10 dodatno čitaju kursne baze u eksplicitnim read-only transakcijama. Nijedan primer ne menja trajne podatke izvornog Brightwater-a ili Chinook-a; capstone izmene postoje samo u dve imenovane restore kopije. Paket ne sadrži FastAPI rute, Pydantic šeme ni autentifikaciju.

## Struktura

Paket sadrži read-only primere svih pet lekcija oblasti 11; SQLAlchemy primer lekcije 05 prikazuje planove postojećih Brightwater upita bez menjanja baze.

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
│   ├── 07_course_updates_intro/
│   │   ├── 01_postgresql_brightwater_course_orientation.py
│   │   ├── 02_what_a_database_system_is_and_where_it_is_used.py
│   │   ├── 03_setting_up_a_postgresql_learning_environment.py
│   │   ├── 04_connecting_to_brightwater_postgresql_database.py
│   │   ├── 05_postgresql_brightwater_schema_tour.py
│   │   └── 06_create_and_delete_postgresql_database.py
│   ├── 08_querying_data_UPDATED/
│       ├── 01_select_columns_expressions_and_aliases.py
│       ├── 02_filtering_with_where_and_or_and_brackets.py
│       ├── 03_in_between_like_and_glob.py
│       ├── 04_null_the_missing_value.py
│       ├── 05_order_by_limit_offset_and_distinct.py
│       ├── 06_case_if_then_logic_in_a_query.py
│       ├── 07_text_and_number_functions.py
│       ├── 08_dates_and_times.py
│       └── 09_project_1_the_october_store_report.py
│   ├── 09_joining_and_relationships_UPDATED/
│       ├── 01_tables_keys_and_relationships.py
│       ├── 02_inner_join.py
│       ├── 03_left_right_and_full_outer_join.py
│       ├── 04_self_joins_and_cross_joins.py
│       ├── 05_aggregate_functions_count_sum_avg_min_and_max.py
│       ├── 06_group_by_having_and_string_agg.py
│       ├── 07_subqueries.py
│       ├── 08_common_table_expressions_including_recursive_ctes.py
│       ├── 09_union_intersect_and_except.py
│       └── 10_project_2_sales_analysis_for_the_head_of_retail.py
│   ├── 10_building_and_changing_data_UPDATED/
│       ├── 01_data_types_type_affinity_and_strict_tables.py
│       ├── 02_create_table_keys_constraints_and_foreign_keys.py
│       ├── 03_insert_update_and_delete_with_returning.py
│       ├── 04_upsert_insert_or_update.py
│       ├── 05_alter_table_drop_table_and_generated_columns.py
│       ├── 06_transactions_begin_commit_rollback_and_savepoint.py
│       └── 07_views_and_triggers.py
│   ├── 11_modern_postgresql_UPDATED/
│       ├── 01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.py
│       ├── 02_running_totals_moving_averages_lag_lead.py
│       ├── 03_json_jsonb.py
│       ├── 04_full_text_search.py
│       └── 05_indexes_and_explain.py
│   ├── 12_postgresql_administration_UPDATED/
│       ├── 01_import_export_csv_json.py
│       ├── 02_automate_reports_and_run_saved_sql.py
│       ├── 04_health_checks.py
│       ├── 05_maintenance.py
│       ├── 06_migrations.py
│       ├── 07_settings_locking_security.py
│       ├── 08_postgresql_for_developers.py
│       ├── 09_postgresql_work_across_multiple_databases.py
│       ├── 10_postgresql_data_cleaning.py
│       └── alembic_06_migrations/
│           ├── alembic.ini
│           └── migrations/
│               ├── env.py
│               └── versions/
│   └── 13_capstone_and_wrap_up_UPDATED/
│       ├── 01_brightwater_loyalty_capstone.py
│       └── 02_postgresql_healthy_database_handover.py
└── tests/
    ├── __init__.py
    └── test_models.py
```

`Base` je deklarativna baza, a `models.py` mapira svih osam Brightwater tabela, njihove ključeve, indekse, ograničenja i ORM relacije. PostgreSQL tipovi ostaju precizno predstavljeni: datumi su `date`, novčani iznosi su `numeric` i vraćaju se kao `Decimal`, `discontinued` je `boolean`, a `attributes` je `jsonb`. `database.py` povezuje se sa PostgreSQL 19 na portu `5433`, bazom `brightwater_postgresql_practice` i lokalnim Unix socket-om.

## Bezbedna konekcija

Postojeći `database.py` engine postavlja `default_transaction_read_only=on`, zato su primeri nad izvornim Brightwater-om namenjeni čitanju. Modeli opisuju postojeću PostgreSQL šemu; **nemoj** pokretati `Base.metadata.create_all()` ili `drop_all()` nad kursnom bazom, ponovo primenjivati `schema.sql` ili pokretati importer. Testovi proveravaju model u odnosu na stvarnu šemu, relacije i read-only konekciju. Capstone 13/01 i 13/02 su eksplicitni izuzeci za namenske restore kopije: prvi proverava cilj `brightwater_restore_capstone_13_01` i kreira view, a drugi proverava `brightwater_restore_handover_13_02` i primenjuje capstone migraciju 13_02_001. Nijedan ne koristi write engine nad `brightwater_postgresql_practice`.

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

## Oblast 08 — Upiti nad podacima

| PostgreSQL lekcija                                                                                                                              | SQLAlchemy primer                                                                                                                                                                                                                           |
| ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 — `SELECT`: kolone, izrazi i aliasi](../08_querying_data_UPDATED/01_postgresql_select_columns_expressions_and_aliases.md)                   | [01_select_columns_expressions_and_aliases.py](./playground/08_querying_data_UPDATED/01_select_columns_expressions_and_aliases.py) — read-only projekcija, `Numeric` izrazi, `label()`, filtriranje i `Decimal` literal za zaokruženu cenu. |
| [02 — Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada](../08_querying_data_UPDATED/02_postgresql_filtering_with_where_and_or_and_brackets.md) | [02_filtering_with_where_and_or_and_brackets.py](./playground/08_querying_data_UPDATED/02_filtering_with_where_and_or_and_brackets.py) — grupisanje statusa i lokacije, `NULL` uslovi, `or_()` i bitwise operatori.                         |
| [03 — `IN`, `BETWEEN`, `LIKE` i SQLite `GLOB` u PostgreSQL-u](../08_querying_data_UPDATED/03_postgresql_in_between_like_and_glob.md)            | [03_in_between_like_and_glob.py](./playground/08_querying_data_UPDATED/03_in_between_like_and_glob.py) — članstvo, datumski opsezi, `LIKE`/`ILIKE`, `SIMILAR TO` i escape džoker znakova.                                                   |
| [04 — `NULL` kao nedostajuća vrednost u PostgreSQL-u](../08_querying_data_UPDATED/04_postgresql_null_the_missing_value.md)                      | [04_null_the_missing_value.py](./playground/08_querying_data_UPDATED/04_null_the_missing_value.py) — `.is_(None)`, `.is_not(None)`, `COUNT`, `COALESCE`, null-bezbedna poređenja i agregati.                                                |
| [05 — `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`](../08_querying_data_UPDATED/05_postgresql_order_by_limit_offset_and_distinct.md)              | [05_order_by_limit_offset_and_distinct.py](./playground/08_querying_data_UPDATED/05_order_by_limit_offset_and_distinct.py) — stabilno sortiranje, strane, `.distinct()` i PostgreSQL `DISTINCT ON`.                                         |
| [06 — `CASE`: uslovna logika](../08_querying_data_UPDATED/06_postgresql_case_if_then_logic_in_a_query.md)                                       | [06_case_if_then_logic_in_a_query.py](./playground/08_querying_data_UPDATED/06_case_if_then_logic_in_a_query.py) — pretraživani i jednostavan `case()`, obrada `NULL`, tipizovani pragovi i uslovno brojanje pomoću `FILTER`.               |
| [07 — Tekstualne i numeričke funkcije](../08_querying_data_UPDATED/07_postgresql_text_and_number_functions.md)                                  | [07_text_and_number_functions.py](./playground/08_querying_data_UPDATED/07_text_and_number_functions.py) — tekstualne funkcije preko `func`, `case()` za email domen i precizna `Decimal` aritmetika sa `nullif()` i `round()`.             |
| [08 — Datumi i vreme](../08_querying_data_UPDATED/08_postgresql_dates_and_times.md)                                                             | [08_dates_and_times.py](./playground/08_querying_data_UPDATED/08_dates_and_times.py) — Python `date` granice, `extract()` za dane u sedmici, PostgreSQL razlika `date - date` i prosek slanja.                                              |
| [09 — Projekat 1: oktobarski izveštaj](../08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.md)                         | [09_project_1_the_october_store_report.py](./playground/08_querying_data_UPDATED/09_project_1_the_october_store_report.py) — detaljni i zbirni izveštaji, `CASE`, tipizovani datumski opsezi i dva tumačenja opsega prodavnica.             |

**Python izraz** `Product.unit_price - Product.unit_cost` gradi `SQL` izraz. Ne računa vrednost nad Python objektima. Ovo je važno jer `SQLAlchemy` **izrazi predstavljaju `SQL konstrukte` koji se prevode u `SQL upite`, a izvršavanje se dešava u bazi**, ne u Pythonu.

`.label()` odgovara `SQL` **aliasu**, a `func.round()` poziva `PostgreSQL` **funkciju**. Pošto su cene i troškovi `numeric`, za decimalne Python konstante koristi `Decimal`, ne `float`. Ovo osigurava da se preciznost i tačnost numeričkih operacija očuvaju prilikom generisanja SQL upita i izvršavanja u bazi.

**U lekciji 02** više uslova prosleđenih u `.where()` povezuju se sa `AND`; za `OR` koristi `or_()` ili pažljivo grupisane `|` izraze. **SQL** `NULL` proverava se pomoću `.is_(None)` i `.is_not(None)`.

**U lekciji 03** `.in_()`, `.not_in()` i `.between()` grade članstvo i opsege, `.like()` i `.ilike()` grade tekstualne obrasce, a PostgreSQL `SIMILAR TO` može se izraziti pomoću `bool_op()`.

**U lekciji 04** `func.coalesce()` i `func.nullif()` obrađuju nedostajuće vrednosti, dok SQLAlchemy `.is_distinct_from()` i `.is_not_distinct_from()` grade null-bezbedna poređenja.

**U lekciji 05** `.order_by()`, `.limit()`, `.offset()` i `.distinct()` grade sortiranje, straničenje i uklanjanje duplikata; `.distinct(Product.category_id)` je PostgreSQL specifičan način za `DISTINCT ON`.

**U lekciji 06** `.group_by()` formira grupe, `.having()` filtrira njihove agregatne rezultate, a `func.string_agg()` poziva PostgreSQL `STRING_AGG()`. PostgreSQL-ov `aggregate_order_by()` omogućava deterministički redosled elemenata unutar spojenog stringa; spoljašnji `.order_by()` i dalje uređuje same rezultatne redove.

**U lekciji 07** `.scalar_subquery()` pravi skalarni SQL izraz, `.subquery()` izlaže izvedenu tabelu kroz `.c`, `.in_()` koristi skup vrednosti iz podupita, a `.exists()` i negacija `~` izražavaju `EXISTS` i `NOT EXISTS`. Ovi SQLAlchemy oblici zadržavaju PostgreSQL semantiku za kardinalnost, `NULL` i korelaciju.

**U lekciji 06** `case()` gradi pretraživane grane iz uslova i jednostavan `CASE` preko `value=`, a agregat `.filter()` izražava uslovni `FILTER (WHERE ...)`.

**U lekciji 07** `func.strpos()`, `func.substr()`, `func.replace()` i `func.round()` pozivaju PostgreSQL funkcije, `case()` čuva uslovnu obradu email domena, a `Decimal` i `func.nullif()` čuvaju nameravanu decimalnu preciznost i sprečavaju deljenje nulom.

## Oblast 09 — Spajanja, veze i sumiranje podataka

| PostgreSQL lekcija                                                                                                                                | SQLAlchemy primer                                                                                                                                                                                                                             |
| ------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 — Tabele, ključevi i relacije](../09_joining_and_relationships_UPDATED/01_postgresql_tables_keys_and_relationships.md)                        | [01_tables_keys_and_relationships.py](./playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py) — `inspect()` čita PK, FK i `UNIQUE` ograničenja; postojeće ORM relacije prate porudžbinu do kupca i stavki.     |
| [02 — `INNER JOIN`](../09_joining_and_relationships_UPDATED/02_postgresql_inner_join.md)                                                          | [02_inner_join.py](./playground/09_joining_and_relationships_UPDATED/02_inner_join.py) — eksplicitan uslov i mapirane `relationship()` putanje za kupce, stavke, proizvode i kategorije.                                                      |
| [03 — `LEFT`, `RIGHT` i `FULL OUTER JOIN`](../09_joining_and_relationships_UPDATED/03_postgresql_left_right_and_full_outer_join.md)               | [03_left_right_and_full_outer_join.py](./playground/09_joining_and_relationships_UPDATED/03_left_right_and_full_outer_join.py) — anti-join, filter u `ON`/`WHERE`, obrnuti `LEFT JOIN` i `full=True`.                                         |
| [04 — `SELF JOIN` i `CROSS JOIN`](../09_joining_and_relationships_UPDATED/04_postgresql_self_joins_and_cross_joins.md)                            | [04_self_joins_and_cross_joins.py](./playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py) — samospojevi sa `aliased()`, mreža prodavnica/kanala, `true()` i brojenje poklapanja.                                 |
| [05 — Agregatne funkcije](../09_joining_and_relationships_UPDATED/05_postgresql_aggregate_functions_count_sum_avg_min_and_max.md)                 | [05_aggregate_functions_count_sum_avg_min_and_max.py](./playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_count_sum_avg_min_and_max.py) — `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `NULL`, `Decimal` i ponderisani proseci.  |
| [06 — `GROUP BY`, `HAVING` i `STRING_AGG()`](../09_joining_and_relationships_UPDATED/06_postgresql_group_by_having_and_string_agg.md)             | [06_group_by_having_and_string_agg.py](./playground/09_joining_and_relationships_UPDATED/06_group_by_having_and_string_agg.py) — grupni ključevi, filtriranje grupa i uređeni `STRING_AGG()` pomoću `aggregate_order_by`.                     |
| [07 — Podupiti](../09_joining_and_relationships_UPDATED/07_postgresql_subqueries.md)                                                              | [07_subqueries.py](./playground/09_joining_and_relationships_UPDATED/07_subqueries.py) — skalarni podupiti, `IN`, korelisani `EXISTS`/`NOT EXISTS` i izvedene tabele.                                                                         |
| [08 — CTE-jevi i rekurzivni CTE-jevi](../09_joining_and_relationships_UPDATED/08_postgresql_common_table_expressions_including_recursive_ctes.md) | [08_common_table_expressions_including_recursive_ctes.py](./playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_ctes.py) — obični CTE-jevi, rekurzivne hijerarhije, `ARRAY` i zaštita od ciklusa. |
| [09 — `UNION`, `INTERSECT` i `EXCEPT`](../09_joining_and_relationships_UPDATED/09_postgresql_union_intersect_and_except.md)                       | [09_union_intersect_and_except.py](./playground/09_joining_and_relationships_UPDATED/09_union_intersect_and_except.py) — skupovni operatori, duplikati, `ALL`, `NULL`, prioritet i uređivanje rezultata.                                      |
| [10 — Projekat 2: analiza prodaje](../09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.md)      | [10_project_2_sales_analysis_for_the_head_of_retail.py](./playground/09_joining_and_relationships_UPDATED/10_project_2_sales_analysis_for_the_head_of_retail.py) — prihod po mesecu, kategoriji i prodavnici/godini, uz broj i udeo kanala.   |

## Oblast 10 — Kreiranje šeme i izmena podataka

| PostgreSQL lekcija                                                                                                                                                          | SQLAlchemy primer                                                                                                                                                                                                                                                           |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 — Tipovi podataka, SQLite afinitet i `STRICT` tabele](../10_building_and_changing_data_UPDATED/01_postgresql_data_types_type_affinity_and_strict_tables.md)             | [01_data_types_type_affinity_and_strict_tables.py](./playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_strict_tables.py) — `pg_typeof()`, tipizovani parametri i PostgreSQL Brightwater metapodaci.                                          |
| [02 — `CREATE TABLE`, ključevi, ograničenja i strani ključevi](../10_building_and_changing_data_UPDATED/02_postgresql_create_table_keys_constraints_and_foreign_keys.md)    | [02_create_table_keys_constraints_and_foreign_keys.py](./playground/10_building_and_changing_data_UPDATED/02_create_table_keys_constraints_and_foreign_keys.py) — privremene ORM tabele, PK/FK, `UNIQUE`, `CHECK`, `DEFAULT` i kontrolisani `IntegrityError` testovi.       |
| [03 — `INSERT`, `UPDATE`, `DELETE` i `RETURNING`](../10_building_and_changing_data_UPDATED/03_postgresql_insert_update_and_delete_with_returning.md)                        | [03_insert_update_and_delete_with_returning.py](./playground/10_building_and_changing_data_UPDATED/03_insert_update_and_delete_with_returning.py) — Core DML, vraćene vrednosti, serverski `DEFAULT`, ciljani `WHERE` i savepoint rollback nad privremenim tabelama.        |
| [04 — `UPSERT` pomoću `INSERT ... ON CONFLICT`](../10_building_and_changing_data_UPDATED/04_postgresql_upsert_insert_or_update.md)                                          | [04_upsert_insert_or_update.py](./playground/10_building_and_changing_data_UPDATED/04_upsert_insert_or_update.py) — PostgreSQL `DO UPDATE`/`DO NOTHING`, `EXCLUDED`, `RETURNING` i `DO SELECT` kroz SQL `text()` na PostgreSQL 19.                                          |
| [05 — `ALTER TABLE`, `DROP TABLE` i generisane kolone](../10_building_and_changing_data_UPDATED/05_postgresql_alter_table_drop_table_and_generated_columns.md)              | [05_alter_table_drop_table_and_generated_columns.py](./playground/10_building_and_changing_data_UPDATED/05_alter_table_drop_table_and_generated_columns.py) — privremeni DDL, `Computed` za `STORED`, eksplicitni PostgreSQL DDL za `VIRTUAL` i rollback `DROP TABLE`.      |
| [06 — Transakcije, `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](../10_building_and_changing_data_UPDATED/06_postgresql_transactions_begin_commit_rollback_and_savepoint.md) | [06_transactions_begin_commit_rollback_and_savepoint.py](./playground/10_building_and_changing_data_UPDATED/06_transactions_begin_commit_rollback_and_savepoint.py) — `Session.begin()`, `begin_nested()`, rollback celog posla i oporavak od `CHECK` greške u savepoint-u. |
| [07 — Pogledi i okidači](../10_building_and_changing_data_UPDATED/07_postgresql_views_and_triggers.md)                                                                      | [07_views_and_triggers.py](./playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py) — privremeni PostgreSQL pogledi, automatski updatable view, `WITH CHECK OPTION`, trigger funkcija i audit reda.                                                     |

Vežba 01 koristi read-only `SessionLocal` i proverava PostgreSQL tipove parametara i postojećih Brightwater kolona; ne kreira tabele. Vežbe 02–07 koriste zaseban engine ka `sql_learning` na portu `5433` i samo privremene objekte. Vežbe 02–05 koriste SQLAlchemy modele ili eksplicitni DDL i uklanjaju objekte pre zatvaranja sesije; vežba 06 koristi jednu otvorenu `Connection` sa `NullPool`, pa su sesijski `TEMP` objekti dostupni kroz više transakcija i nestaju po zatvaranju konekcije. Vežba 07 mapira samo privremene osnovne tabele, kreira view-ove i funkciju okidača u sesijskoj `pg_temp` šemi, a trigger vezuje za privremenu tabelu; čitanje pogleda koristi `text()`, dok ORM/Core `UPDATE` pokreće trigger na serveru. Zatvaranje spoljne konekcije uklanja sve objekte. Vežba 03 koristi Core `insert()`, `update()` i `delete()` izraze sa `.returning()`, a savepoint-om poništava samo namerni `UPDATE` bez `WHERE`. Vežba 04 koristi PostgreSQL dijalektni `insert()` za `DO UPDATE`/`DO NOTHING`, a PostgreSQL 19 `DO SELECT` izvršava kroz `text()` jer SQLAlchemy 2.0.38 nema zaseban API za tu granu. Vežba 05 mapira `STORED` generisanu kolonu pomoću `Computed(..., persisted=True)` i koristi eksplicitni DDL za PostgreSQL 18+ `VIRTUAL`, koju SQLAlchemy 2.0.38 ne može da kompajlira kroz `Computed(persisted=False)`. Vežba 06 koristi `Session.begin()` i `Session.begin_nested()` za commit, rollback i savepoint; očekivano `CHECK` kršenje obrađuje samo kada PostgreSQL vrati SQLSTATE `23514`. `Base.metadata.create_all()` se ovde koristi isključivo za privremene modele, nikada nad postojećom Brightwater ili Chinook šemom.

**U lekciji 08** `.cte()` imenuje međurezultat, `.cte(..., recursive=True)` pravi rekurzivni CTE, a `.union_all()` dodaje njegov ponavljani deo. Primer koristi `aliased()` za decu kategorija i izveštaje zaposlenih, a PostgreSQL `ARRAY`, `array_append()` i `any_()` da spreči ponovno posećivanje ID-ja duž iste putanje.

**U lekciji 09** `.union()`, `.union_all()`, `.intersect()`, `.intersect_all()`, `.except_()` i `.except_all()` kombinuju `Select` izraze. `.subquery()` izlaže rezultat `CompoundSelect` izraza kroz `.c`, pa spoljašnji upit može bezbedno da doda sortiranje, limit ili naredni skupovni operator.

**U lekciji 10** `func.date_trunc()` i `func.to_char()` grupišu i formatiraju mesec, `cast(..., Numeric)` čuva razlomak pri računanju udela kanala, a `.cte()` i `.c` izražavaju međurezultat prihoda po prodavnici i godini. Python `date` vrednosti porede se direktno sa PostgreSQL `date` kolonama, a `Decimal` konstanta izbegava `float` u izrazu prihoda.

Primer ne definiše novu šemu i ne koristi `create_all()`. `Order.customer` može biti `None`, dok `Order.items` predstavlja kolekciju; pristup povezanim atributima tokom otvorene sesije može pokrenuti dodatne `SELECT` upite. Strategije učitavanja obrađuju se u kasnijim lekcijama.

## Oblast 11 — Savremene PostgreSQL mogućnosti

| PostgreSQL lekcija                                                                                                                                                                 | SQLAlchemy primer                                                                                                                                                                                                                                                                         |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 — `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()` i Top-N po grupi](../11_modern_postgresql_UPDATED/01_postgresql_window_functions_row_number_rank_dense_rank_and_top_n_per_group.md) | [01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.py](./playground/11_modern_postgresql_UPDATED/01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.py) — SQLAlchemy Core `.over()`, `PARTITION BY`, tie rangiranje, CTE filtriranje i Top-3 porudžbine. |
| [02 — Tekući zbirovi, pokretni proseci, `LAG()` i `LEAD()`](../11_modern_postgresql_UPDATED/02_postgresql_running_totals_moving_averages_lag_lead.md)                              | [02_running_totals_moving_averages_lag_lead.py](./playground/11_modern_postgresql_UPDATED/02_running_totals_moving_averages_lag_lead.py) — CTE mesečnog prihoda, `ROWS` okviri, `Numeric` aritmetika i particionisani zbir po prodavnici.                                                 |
| [03 — JSON i JSONB](../11_modern_postgresql_UPDATED/03_postgresql_json_and_jsonb.md)                                                                                               | [03_json_jsonb.py](./playground/11_modern_postgresql_UPDATED/03_json_jsonb.py) — JSONB `->>` izdvajanje, `.contains()`/`.has_key()`, `jsonb_typeof()` i tabelska funkcija `jsonb_each_text()` sa `LATERAL`.                                                                               |
| [04 — Full-text search](../11_modern_postgresql_UPDATED/04_postgresql_full_text_search.md)                                                                                         | [04_full_text_search.py](./playground/11_modern_postgresql_UPDATED/04_full_text_search.py) — `to_tsvector()`, `websearch_to_tsquery()`, `@@`, `ts_rank()` i `ts_headline()` nad postojećim proizvodima.                                                                                   |
| [05 — Indeksi i `EXPLAIN`](../11_modern_postgresql_UPDATED/05_postgresql_indexes_and_explain.md)                                                                                   | [05_indexes_and_explain.py](./playground/11_modern_postgresql_UPDATED/05_indexes_and_explain.py) — postojeći B-tree indeksi, `EXPLAIN`, bezbedni `EXPLAIN ANALYZE` `SELECT` planovi i razlika između `Seq Scan` i indeksnih planova.                                                      |

Primeri koriste postojeće ORM modele za čitanje Brightwater podataka. `Product.unit_price` i `OrderItem.unit_price` su PostgreSQL `numeric`, pa Python iznosi ostaju `Decimal`; `Order.order_date` je `date`, a mesečni ključ u lekciji 02 je `date_trunc(...).cast(Date)`. CTE izlaže prozorske kolone za spoljne upite, a `.over(rows=(None, 0))` i `.over(rows=(-2, 0))` izražavaju kumulativni i tro-redni frame. Engine je read-only; primeri ne pozivaju `create_all()` i ne menjaju šemu ili podatke.

Primer 03 koristi postojeće `Product.attributes` mapiranje tipa `JSONB`: `.as_string()` izražava tekstualno izdvajanje, `.contains()` i `.has_key()` koriste PostgreSQL JSONB operatore, a `func.jsonb_each_text(...).table_valued(...).lateral()` proširuje atribute u redove. Psycopg vraća JSONB objekat kao Python `dict`; primer samo čita podatke i ne poziva `create_all()`.

Primer 04 računa `tsvector` i `tsquery` preko SQLAlchemy `func`, a `bool_op("@@")` izražava PostgreSQL full-text operator. Upit koristi bindovanu pretragu i postojeće read-only Brightwater modele; ne kreira FTS strukturu ili indeks.

Primer 05 koristi `text()` za `EXPLAIN` i vezane parametre, a `pg_indexes` za pregled stvarne šeme. Engine ostaje read-only; promena indeksa demonstrira se samo u posebnom SQL fajlu kroz privremenu tabelu u `sql_learning`.

## Oblast 12 — Administracija i održavanje

| PostgreSQL lekcija                                                                                                                                                      | SQLAlchemy primer                                                                                                                                                                                                                                                                                                 |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 — Uvoz i izvoz CSV/JSON podataka](../12_postgresql_administration_UPDATED/01_postgresql_import_and_export_csv_and_json.md)                                          | [01_import_export_csv_json.py](./playground/12_postgresql_administration_UPDATED/01_import_export_csv_json.py) — read-only Brightwater CSV/JSON izvoz, provera kategorija i dobavljača, pa validacija CSV proizvoda u `TEMP` tabeli u `sql_learning`.                                                             |
| [02 — Automatizacija izveštaja i pokretanje sačuvanih SQL skripti](../12_postgresql_administration_UPDATED/02_postgresql_automate_reports_and_run_saved_sql_scripts.md) | [02_automate_reports_and_run_saved_sql.py](./playground/12_postgresql_administration_UPDATED/02_automate_reports_and_run_saved_sql.py) — izvršava ista četiri sačuvana SQL upita u read-only `REPEATABLE READ` transakciji i zapisuje zasebne CSV fajlove sa `COMPLETE` markerom.                                 |
| [03 — Backup i restore PostgreSQL baze](../12_postgresql_administration_UPDATED/03_postgresql_backup_and_restore.md)                                                    | SQLAlchemy backup skripta nije primenljiva: lekcija koristi `pg_dump`/`pg_restore`, dok read-only post-restore provere ostaju u SQL fajlu.                                                                                                                                                                        |
| [04 — Provera zdravlja i popravka PostgreSQL baze](../12_postgresql_administration_UPDATED/04_postgresql_health_checks_and_repair.md)                                   | [04_health_checks.py](./playground/12_postgresql_administration_UPDATED/04_health_checks.py) — proverava konekciju i Brightwater statistiku, FK veze i poslovne uslove u read-only `REPEATABLE READ` transakciji.                                                                                                 |
| [05 — Održavanje PostgreSQL baze](../12_postgresql_administration_UPDATED/05_postgresql_maintenance.md)                                                                 | [05_maintenance.py](./playground/12_postgresql_administration_UPDATED/05_maintenance.py) — Brightwater statistike čita read-only; `VACUUM` i `ANALYZE` demonstrira na `TEMP` tabeli u `sql_learning` uz SQLAlchemy `AUTOCOMMIT`.                                                                                  |
| [06 — Migracije šeme i podataka](../12_postgresql_administration_UPDATED/06_postgresql_schema_and_data_migrations.md)                                                   | [06_migrations.py](./playground/12_postgresql_administration_UPDATED/06_migrations.py) — programatski pokreće dve Alembic revizije nad izolovanom šemom u `sql_learning`, testira backfill i `CHECK`, ponavlja `upgrade head` i poništava spoljašnju transakciju.                                                 |
| [07 — Podešavanja, zaključavanje i bezbednost](../12_postgresql_administration_UPDATED/07_postgresql_settings_locking_and_security.md)                                  | [07_settings_locking_security.py](./playground/12_postgresql_administration_UPDATED/07_settings_locking_security.py) — Brightwater proverava read-only; u `sql_learning` dve konekcije testiraju `SET LOCAL lock_timeout` pomoću transaction advisory lock-a.                                                     |
| [08 — PostgreSQL za programere](../12_postgresql_administration_UPDATED/08_postgresql_for_developers.md)                                                                | [08_postgresql_for_developers.py](./playground/12_postgresql_administration_UPDATED/08_postgresql_for_developers.py) — bezbedni bind parametri nad Brightwater-om; batch insert, `RETURNING`, FK i rollback nad TEMP tabelama u `sql_learning`.                                                                   |
| [09 — Rad sa više PostgreSQL baza](../12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.md)                                             | [09_postgresql_work_across_multiple_databases.py](./playground/12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.py) — Brightwater i Chinook se čitaju odvojenim read-only sesijama; dva sažetka se proveravaju u `TEMP` staging tabeli u `sql_learning`, pa vraćaju rollback-om. |
| [10 — Čišćenje i normalizacija podataka](../12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.md)                                                        | [10_postgresql_data_cleaning.py](./playground/12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.py) — učitava zajednički kursni CSV, čita Brightwater email snapshot read-only i izvršava SQL blokove nad `TEMP` staging tabelama u `sql_learning`, pa proverava cleanup posle `ROLLBACK`-a.       |

Primer 01 proverava `current_database()`, port `5433` i `transaction_read_only` pre upita. Brightwater engine je read-only; zaseban scratch engine koristi `URL.create`, lokalni Unix socket i `NullPool`, kreira samo `TEMP` tabelu sa `ON COMMIT DROP`, a podatke prenosi vezanim SQLAlchemy parametrima. Numeričke vrednosti se parsiraju u `Decimal`, JSON se parsira i predaje PostgreSQL-u kao `jsonb`; nijedna trajna tabela ili Brightwater red se ne menja. Primer 02 koristi istu read-only Brightwater konekciju, proverava `REPEATABLE READ`, učitava četiri SQL fajla i čuva CSV izveštaje u novom UTC direktorijumu; ni on ne menja bazu.

Primer 09 koristi dve postojeće `SessionLocal` konfiguracije, po jednu za Brightwater i Chinook, i pre svakog upita potvrđuje bazu, port `5433`, PostgreSQL 19 i `REPEATABLE READ READ ONLY`. Aplikacija sabira broj redova u Python-u — rezultat nije broj jedinstvenih ljudi — a `sql_learning` scratch engine upisuje samo privremene zbirne redove i eksplicitno ih vraća rollback-om.

Lekcija 12/03 namerno nema izvršni SQLAlchemy primer. Backup i restore su PostgreSQL administrativne operacije sa zasebnim klijentskim alatima i skladištem; ORM nije njihov API. Lekcija 12/04 koristi SQLAlchemy samo za read-only upite; izolovana FK repair demonstracija ostaje u zasebnom SQL fajlu koji radi nad privremenim tabelama u `sql_learning` i završava se `ROLLBACK`-om.

Primer 12/05 koristi `SessionLocal` samo za read-only pregled Brightwater statistika. Zaseban engine sa `NullPool` povezuje se na `sql_learning`, proverava bazu, port, verziju i read-write režim, pa kroz jednu konekciju u autocommit režimu radi nad `TEMP` tabelom. `VACUUM` se šalje preko `Connection.exec_driver_sql()` izvan transakcionog bloka; zatvaranje konekcije uklanja privremeni objekat.

Primer 12/06 koristi Alembic `Config` i `command.upgrade()` uz unapred proverenu SQLAlchemy `Connection`; Alembic revision table i sintetičke tabele nalaze se u `migration_demo_12_06` šemi. Alembic `env.py` odbija da radi bez spoljašnje konekcije i očekivane šeme, a Python primer bezuslovno vraća svoju transakciju čak i kada su obe revizije uspešne. Revizija 001 dodaje `expires_on`, popunjava postojeće redove i zahteva `NOT NULL`; revizija 002 dodaje statusni `CHECK` kao `NOT VALID`, pa ga validira. Primer nije deployment konfiguracija i ne čita niti menja Brightwater.

Primer 12/07 prvo otvara `SessionLocal` transakciju kao `REPEATABLE READ READ ONLY`, proverava efektivne privilegije, GUC vrednosti, TLS i lock dijagnostiku, a zatim demonstrira bind parametar. Dve `NullPool` konekcije ka `sql_learning` koriste nasumičan transaction advisory lock ključ; druga konekcija dobija samo lokalni `lock_timeout`, očekivano prima SQLSTATE `55P03`, a `finally` vraća obe transakcije. Nijedna demonstracija ne menja Brightwater, trajnu šemu, podatke ili privilegije.

Primer 12/08 koristi `SessionLocal` za Brightwater parametarske upite u eksplicitnoj read-only transakciji. Zaseban `NullPool` engine u `sql_learning` kreira samo `TEMP` batch i FK tabele, proverava `executemany`, `INSERT ... RETURNING` i očekivani SQLSTATE `23503` unutar savepoint-a, pa eksplicitno vraća celu transakciju i proverava da je privremena tabela uklonjena.

Primer 12/10 koristi `csv.reader` sa proverom zaglavlja i broja kolona, čita Brightwater email snapshot u `REPEATABLE READ READ ONLY` sesiji, pa prenosi ulaze vezanim parametrima u `TEMP` tabele baze `sql_learning`. Zajednički [SQL fajl](../sql/12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.sql) je izvor cleaning logike: Python učitava njegove imenovane `-- @block` sekcije i prikazuje profile, review statuse, duplikate i `READY` preview. Scratch transakcija se vraća i potvrđuje da su privremene tabele nestale; nijedna trajna tabela se ne menja.

## Oblast 13 — Capstone

| PostgreSQL lekcija                                                                                                    | SQLAlchemy primer                                                                                                                                                                                                                                                                                                                                                                                                  |
| --------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| [01 — Brightwater loyalty capstone](../13_capstone_and_wrap_up_UPDATED/01_postgresql_brightwater_loyalty_capstone.md) | [01_brightwater_loyalty_capstone.py](./playground/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.py) — proverava bazu, šemu, port, verziju i read-write režim; učitava imenovane blokove iz zajedničkog [SQL fajla](../sql/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.sql), analizira pragove i kreira `v_loyalty_proposal` samo u `brightwater_restore_capstone_13_01`.     |
| [02 — Predaja zdrave PostgreSQL baze](../13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.md)  | [02_postgresql_healthy_database_handover.py](./playground/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.py) — proverava izolovani cilj, health rezultate i planove, izvršava zajedničku [SQL migraciju](../sql/13_capstone_and_wrap_up_UPDATED/migrations/1302_0001_add_customer_new_tier.sql), a zatim validira history, tierove, indeks i view u `brightwater_restore_handover_13_02`. |

Svaki capstone deo koristi svoju restore kopiju i postojeće alate za početni backup/restore. Python primeri koriste SQLAlchemy Core `Connection`, `text()` i `engine.begin()`; uspešan tok potvrđuje promene u odabranoj kopiji, a neuspešna provera vraća celu transakciju. Nijedan primer ne koristi read-only `SessionLocal` za DDL/DML, ne poziva `create_all()` i ne menja izvorni Brightwater. Handover backup-i za 13/02 prave se shell alatima `pg_dump`/`pg_restore`, ne SQLAlchemy kodom.
