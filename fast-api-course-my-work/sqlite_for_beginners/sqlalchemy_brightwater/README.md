# SQLAlchemy 2.0 vežbe sa Brightwater bazom

Ovaj paket po uzoru na [sqlalchemy_chinook](../sqlalchemy_chinook/README.md) mapira postojeću Brightwater bazu za SQLAlchemy vežbe. Ne sadrži FastAPI rute, Pydantic šeme ni autentifikaciju.

```text
sqlalchemy_brightwater/
├── __init__.py
├── models.py
├── db/
│   ├── __init__.py
│   ├── base.py
│   ├── database.py
│   └── session.py
├── playground/
│   ├── 07_course_updates_intro/
│   ├── 08_querying_data_UPDATED/
│   ├── 09_joining_and_relationships_UPDATED/
│   ├── 10_building_and_changing_data_UPDATED/
│   ├── 11_modern_SQLite_UPDATED/
│   └── 12_DB_administration_looking_after_a_DB_UPDATED/
├── tests/
│   ├── __init__.py
│   └── test_models.py
└── README.md
```

`Base` je deklarativna baza; `models.py` sadrži svih osam tabela i njihove ORM veze. `database.py` definiše `engine` i `SessionLocal`, a `session.py` generator `get_db()` za upravljanje sesijom, bez zavisnosti od FastAPI-ja. `tests/` proverava šemu, relacije i bezbednost povezivanja.

---

## Playground — izvršive vežbe

Za svaku pripremljenu lekciju oblasti 07, 08, 09, 10, 11 i 12 postoji zaseban Python primer. Primeri prate SQLAlchemy delove teorije; SQL i CLI vežbe ostaju u [SQL playground-u](../playground/README.md). Uvodne lekcije i izolovane vežbe koriste SQLAlchemy Core; ostale vežbe koriste postojeće Brightwater ORM modele i sesiju.

Iz korena repozitorijuma, na primer:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.py
```

Zameni poslednji argument putanjom željene skripte iz tabela. `python.analysis.extraPaths` pomaže editoru pri analizi, ali sam po sebi ne podešava `PYTHONPATH` terminala.

Vežbe koriste read-only Brightwater radnu kopiju. Izuzeci su lekcije 07/06 i 10/01: obe kreiraju privremene ili probne objekte samo u novoj memorijskoj bazi i ne upisuju podatke u Brightwater bazu. Modeli opisuju početnu šemu, a `create_all()` nije postupak usklađivanja postojeće baze. Primer 07/03 samostalno gradi read-only URL i izračunava putanju relativno prema trenutnom direktorijumu: pokreni ga iz korena repozitorijuma.

`FULL OUTER JOIN` u lekciji 09/03 zahteva SQLite 3.39.0 ili noviji u Python-ovom SQLite drajveru, što se može razlikovati od verzije CLI-ja. Brightwater ostaje primarni skup; Chinook ima zasebne modele i konekciju.

---

### Oblast 07

| Lekcija                                                                                                        | Izvršivi Python primer                                                                                                      |
| -------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| [01 welcome to updated course](../07_course_updates_intro/01_welcome_to_updated_course.md)                     | [01_welcome_to_updated_course.py](./playground/07_course_updates_intro/01_welcome_to_updated_course.py)                     |
| [02 what sqlite is and where it is used](../07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.md) | [02_what_sqlite_is_and_where_it_is_used.py](./playground/07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.py) |
| [03 set up sqlite](../07_course_updates_intro/03_set_up_sqlite.md)                                             | [03_set_up_sqlite.py](./playground/07_course_updates_intro/03_set_up_sqlite.py)                                             |
| [04 open the brightwater database](../07_course_updates_intro/04_open_the_brightwater_database.md)             | [04_open_the_brightwater_database.py](./playground/07_course_updates_intro/04_open_the_brightwater_database.py)             |
| [05 tour of DB browser for SQlite](../07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md)             | [05_tour_of_DB_browser_for_SQlite.py](./playground/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.py)             |
| [06 create and delete database](../07_course_updates_intro/06_create_and_delete_database.md)                   | [06_create_and_delete_database.py](./playground/07_course_updates_intro/06_create_and_delete_database.py)                   |

---

### Oblast 08

| Lekcija                                                                                                                   | Izvršivi Python primer                                                                                                                 |
| ------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| [01 SELECT columns expressions and aliases](../08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md)     | [01_SELECT_columns_expressions_and_aliases.py](./playground/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.py)     |
| [02 filtering with WHERE AND OR and brackets](../08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.md) | [02_filtering_with_WHERE_AND_OR_and_brackets.py](./playground/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.py) |
| [03 IN BETWEEN LIKE and GLOB](../08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.md)                                 | [03_IN_BETWEEN_LIKE_and_GLOB.py](./playground/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.py)                                 |
| [04 NULL the missing value](../08_querying_data_UPDATED/04_NULL_the_missing_value.md)                                     | [04_NULL_the_missing_value.py](./playground/08_querying_data_UPDATED/04_NULL_the_missing_value.py)                                     |
| [05 ORDER BY LIMIT OFFSET and DISTINCT](../08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md)             | [05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.py](./playground/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.py)             |
| [06 CASE if then logic in a query](../08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.md)                       | [06_CASE_if_then_logic_in_a_query.py](./playground/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.py)                       |
| [07 text and number functions](../08_querying_data_UPDATED/07_text_and_number_functions.md)                               | [07_text_and_number_functions.py](./playground/08_querying_data_UPDATED/07_text_and_number_functions.py)                               |
| [08 dates and times in SQlite](../08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md)                               | [08_dates_and_times_in_SQlite.py](./playground/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.py)                               |
| [09 PROJECT 1 the october store report](../08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md)             | [09_PROJECT_1_the_october_store_report.py](./playground/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.py)             |

---

### Oblast 09

| Lekcija                                                                                                                                                 | Izvršivi Python primer                                                                                                                                               |
| ------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 tables keys and relationships](../09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.md)                                         | [01_tables_keys_and_relationships.py](./playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py)                                         |
| [02 INNER JOIN](../09_joining_and_relationships_UPDATED/02_INNER_JOIN.md)                                                                               | [02_INNER_JOIN.py](./playground/09_joining_and_relationships_UPDATED/02_INNER_JOIN.py)                                                                               |
| [03 LEFT RIGHT and FULL OUTER JOIN](../09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md)                                       | [03_LEFT_RIGHT_and_FULL_OUTER_JOIN.py](./playground/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.py)                                       |
| [04 self joins and cross joins](../09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md)                                               | [04_self_joins_and_cross_joins.py](./playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py)                                               |
| [05 aggregate functions COUNT SUM AVG MIN and MAX](../09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md)         | [05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.py](./playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.py)         |
| [06 GROUP BY HAVING and group concat](../09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md)                                   | [06_GROUP_BY_HAVING_and_group_concat.py](./playground/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.py)                                   |
| [07 subqueries](../09_joining_and_relationships_UPDATED/07_subqueries.md)                                                                               | [07_subqueries.py](./playground/09_joining_and_relationships_UPDATED/07_subqueries.py)                                                                               |
| [08 common table expressions including recursive CTEs](../09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md) | [08_common_table_expressions_including_recursive_CTEs.py](./playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.py) |
| [09 UNION INTERSECT AND EXCEPT](../09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md)                                               | [09_UNION_INTERSECT_AND_EXCEPT.py](./playground/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.py)                                               |
| [10 PROJECT 2 sales analysis for the head of retail](../09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md)     | [10_PROJECT_2_sales_analysis_for_the_head_of_retail.py](./playground/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.py)     |

---

### Oblast 10

| Lekcija                                                                                                                                                | Izvršivi Python primer                                                                                                                                              |
| ------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 tipovi podataka, afinitet i STRICT tabele](../10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md)              | [01_data_types_type_affinity_and_STRICT_tables.py](./playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.py)             |
| [02 CREATE TABLE, ključevi, ograničenja i strani ključevi](../10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md)        | [02_CREATE_TABLE_keys_constraints_and_FK.py](./playground/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.py)                         |
| [03 INSERT, UPDATE, DELETE i RETURNING](../10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md)                        | [03_INSERT_UPDATE_and_DELETE_with_RETURNING.py](./playground/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.py)                   |
| [04 UPSERT, ON CONFLICT i insert-or-update](../10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md)                        | [04_UPSERT_insert_or_update_in_one_step.py](./playground/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.py)                           |
| [05 ALTER TABLE, DROP TABLE i generisane kolone](../10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md)          | [05_ALTER_TABLE_DROP_TABLE_and_generated_columns.py](./playground/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.py)         |
| [06 transakcije, BEGIN, COMMIT, ROLLBACK i SAVEPOINT](../10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md) | [06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.py](./playground/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.py) |
| [07 pogledi i trigere](../10_building_and_changing_data_UPDATED/07_views_and_triggers.md)                                                              | [07_views_and_triggers.py](./playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py)                                                             |

---

### Oblast 11

| Lekcija                                                                                                                                     | Izvršivi Python primer                                                                                                                                   |
| ------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 window funkcije: ROW_NUMBER, RANK i top-N po grupi](../11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md) | [01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.py](./playground/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.py)   |
| [02 running totals, moving averages, LAG i LEAD](../11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md)       | [02_window_functions_2_running_totals_moving_averages.py](./playground/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.py) |
| [03 JSON u SQLite-u](../11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md)                                                                      | [03_JSON_in_SQLite.py](./playground/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.py)                                                                       |
| [04 Full-text search sa FTS5](../11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md)                                                 | [04_full_text_search_with_FTS5.py](./playground/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.py)                                               |
| [05 indeksi i EXPLAIN QUERY PLAN](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md)                                         | [05_indexes_and_EXPLAIN_QUERY_PLAN.py](./playground/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.py)                                       |

Lekcije 10/01–10/07 koriste novu SQLite memorijsku bazu, a ne podrazumevani read-only Brightwater `engine`. Prva demonstrira `typeof()`, afinitet i `STRICT` tabele. Druga demonstrira `PRIMARY KEY`, `NOT NULL`, `UNIQUE`, `CHECK` i `FOREIGN KEY`. Treća demonstrira `INSERT`, `UPDATE`, `DELETE` i `RETURNING`. Četvrta demonstrira `ON CONFLICT`, `DO UPDATE`, `DO NOTHING` i `excluded`. Peta demonstrira `ALTER TABLE`, `DROP TABLE` i generisane kolone. Šesta demonstrira transakcije i savepoint-e. Sedma demonstrira view-e i trigere. Bazni Brightwater modeli i `SessionLocal` nisu potrebni za ove memorijske vežbe.

Lekcije 11/01 i 11/02 koriste read-only Brightwater radnu kopiju. 11/01 demonstrira `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `PARTITION BY` i top-N po grupi. 11/02 demonstrira kumulativni ukupac, 3-mesečni frame, `LAG`, `LEAD` i kumulativni broj porudžbina po prodavnici.

Lekcija 11/03 koristi read-only Brightwater radnu kopiju i demonstrira SQLite JSON upite. 11/04 koristi izolovan FTS5 indeks u memoriji. 11/05 koristi read-only izvor za planove i zasebnu memorijsku kopiju za `CREATE INDEX`, tako da originalna radna baza ostaje neizmenjena.

---

### Oblast 12

| Lekcija                                                                                                                                            | Izvršivi Python primer                                                                                                                                      |
| -------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [01 import i export CSV i JSON fajlova](../12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md)             | [01_import_and_export_CSV_and_JSON_files.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py)       |
| [02 automatizacija reporta i čuvane SQL skripte](../12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md) | [02_automate_a_report_run_saved_sql_scripts.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py) |
| [03 backup i restore baze](../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md)                                           | [03_back_up_and_restore.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.py)                                         |
| [04 health checks i repair](../12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md)                                     | [04_health_checks_and_repair.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.py)                               |
| [05 maintenance i odzivnost baze](../12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md)                                            | [05_maintenance.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.py)                                                         |
| [06 migracije i sigurna promena šeme](../12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md)                                         | [06_migrations.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py)                                                           |
| [07 settings, locking i security](../12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md)                          | [07_settings_locking_and_security.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.py)                     |
| [08 SQLite for developers](../12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md)                                         | [08_SQLite_for_developers.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.py)                                     |
| [09 Work across multiple databases](../12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md)                       | [09_work_across_multiple_databases.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.py)                   |
| [10 Data cleaning](../12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md)                                                         | [10_data_cleaning.py](./playground/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.py)                                                     |
| [13/01 Brightwater loyalty capstone](../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md)                      | [01_capstone_part_1_brightwaters_loyalty_programme.py](./playground/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.py)   |
| [13/02 Brightwater healthy handover](../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md)                        | [02_capstone_part_2_hand_over_a_healthy_database.py](./playground/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.py)       |

Lekcija 12/01 čita read-only Brightwater podatke za CSV i JSON izvoz. CSV uvoz i staging tabela koriste zaseban SQLAlchemy memorijski engine, pa se Brightwater radna kopija ne menja.

Lekcija 12/02 čita isti read-only Brightwater engine i generiše odvojene weekly revenue, channel, top-product i discontinued-product CSV fajlove. Ne koristi SQLite CLI dot-komande; Python radi report i zatvara read-only sesiju bez menjanja baze.

Lekcija 12/03 čita isti read-only engine, zatim Python sqlite3 DB-API pravi `.backup`-ekvivalent, `VACUUM INTO` snapshot, text dump i dva restore testa u novim datotekama. Izvorna Brightwater radna kopija ostaje neizmenjena.

Lekcija 12/04 čita live health, load-test foreign-key rupe i oštećenu bazu. Python pravi probnu repair kopiju, uklanja tri problematična reda u transakciji i kroz `.recover` sastavlja novu recovered bazu. Originalne kursne baze ostaju neizmenjene.

Lekcija 12/05 pravi odvojene maintenance kopije i meri `page_count`, `freelist_count` i fajl size. Python briše stare ili otkazane porudžbine u transakciji, pokreće `VACUUM`, `ANALYZE` i `PRAGMA optimize`, a originalne baze ostaju neizmenjene.

Lekcija 12/06 koristi probnu gift_cards kopiju i pokazuje `PRAGMA user_version`, migration guard, rebuild method i migration2 status CHECK. SQLAlchemy primer pokreće setup i migracije u Python sqlite3, a zatim proverava finalnu šemu i FK integritet.

Lekcija 12/07 koristi probnu settings kopiju i proverava busy timeout, WAL, lock, read-only/`query_only`, foreign keys i `PRAGMA optimize`.

Lekcija 12/08 koristi read-only Brightwater engine za named parameter i SQL injection provere, a memorijsku engine za batch 1000 redova i `RETURNING`.

Lekcija 12/09 koristi read-only Brightwater main i archive baze kroz `ATTACH`. SQLAlchemy primer demonstrira counts, set operators, cross-database JOIN i temp combined table bez menjanja izvora.

Lekcija 12/10 čita `new_signups.csv` u Python staging structure i kreira TEMP tabelu nad read-only Brightwater engine. SQLAlchemy 2.0 čisti, profilira, deduplikuje i proverava postojeće kupce bez INSERT-a u izvorni Brightwater fajl.

Lekcija 13/01 koristi zasebnu capstone radnu kopiju, Core upite za ranking i tier analizu i kreira ili zamenjuje `v_loyalty_proposal` view u toj kopiji.

Lekcija 13/02 koristi zasebnu handover kopiju i SQLAlchemy Core za health check, plan pre/posle indexa, rebuild migration, dated backup, restore test i WAL.

---

## Bezbednost i početna šema

- Podrazumevani `engine` koristi **isključivo** `playground/databases/brightwater_practice.db` u read-only režimu (`mode=ro`).

- Putanja podrazumevanog `engine`-a određuje se prema lokaciji paketa, ne trenutnom direktorijumu. Ako baza ne postoji, povezivanje prijavljuje grešku umesto da kreira praznu bazu. Izolovani primer 07/03 posebno gradi svoj URL i zahteva pokretanje iz korena repozitorijuma.

- `mode=ro` štiti glavnu bazu te konekcije, a ne druge konekcije, programe ili naknadno priključene baze.

- **Import modela ne kreira tabele i ne menja bazu**. Nemoj koristiti `Base.metadata.create_all()` da uskladiš postojeću bazu sa modelima: to nije migracija.

- Za vežbe upisa koristi zasebnu namensku probnu bazu ili memorijsku bazu uz odgovarajući dogovor; original u `07_course_updates_intro/SQLite_course_lesson_files/brightwater.db` ostaje referentni fajl.

- Modeli opisuju **početnu** šemu dostavljene baze: kasnije migracije kursa mogu je promeniti i tada će biti potrebno posebno uskladiti modele i šemu.

Pogledaj [uputstvo za radne baze](../playground/databases/README.md).

---

## Kako su mapirane tabele

| Model       | Tabela i primeri veza                                                  |
| ----------- | ---------------------------------------------------------------------- |
| `Store`     | `stores`; `employees`, `orders`                                        |
| `Employee`  | `employees`; opcioni `store`, `manager` i lista `reports`              |
| `Category`  | `categories`; opcioni `parent`, `children` i `products`                |
| `Supplier`  | `suppliers`; `products`                                                |
| `Product`   | `products`; obavezna `category`, opcioni `supplier`, `order_items`     |
| `Customer`  | `customers`; `orders`                                                  |
| `Order`     | `orders`; opcioni `customer` i `store`, lista `items`                  |
| `OrderItem` | `order_items`; `order`, `product`; složeni ključ `(order_id, line_no)` |

- `relationship()` olakšava pristup povezanim objektima, ali nije zamena za strane ključeve i njihovu proveru u bazi. Naknadni pristup vezi može pokrenuti dodatni upit, zato ga radi dok je sesija otvorena.

- Datumi kao `opened_on` i `order_date` su u izvornoj šemi `TEXT` i modelirani su kao `str`, ne kao Python `date`. `attributes` je JSON tekst, mapiran kao `str | None`, ne automatski kao Python rečnik.

- Cene i `discount` u šemi su `REAL` i mapirani su kao `float`: binarni pokretni zarez ne garantuje tačne decimalne novčane proračune.

Izvorne jednostavne `INTEGER PRIMARY KEY` kolone u SQLite metapodacima nemaju posebno iskazan `NOT NULL`, pa modeli imaju eksplicitno `nullable=True` radi odgovaranja šemi. To **ne znači** da će ključ pohranjenog reda ostati `NULL`: u ovim rowid tabelama `INTEGER PRIMARY KEY` je alias za `rowid`, a SQLite može dodeliti ID ako se ne navede. Komponente složenog ključa stavki imaju eksplicitni `NOT NULL`.

---

## Prva ORM vežba

Iz korena repozitorijuma, u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U otvorenom Python promptu:

```python
from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Store

with SessionLocal() as session:
    statement = select(Store.store_name, Store.city, Store.state).order_by(Store.store_name)
    for store_name, city, state in session.execute(statement):
        print(store_name, city, state)
```

Rezultat je šest prodavnica početne baze, kao u [četvrtoj lekciji](../07_course_updates_intro/04_open_the_brightwater_database.md). Sesija je otvorena samo za vreme `with` bloka. Za izlazak iz Python prompta unesi `exit()`.

---

## Spajanje povezanih tabela

Modeli već opisuju veze između `Order`, `Customer`, `OrderItem` i `Product`; za JOIN vežbe nije potrebno menjati modele niti šemu baze. `SessionLocal` otvara Brightwater radnu kopiju read-only, zato su ovi primeri bezbedni upiti za čitanje.

### Porudžbine i kupci: eksplicitan uslov

U istom Python promptu:

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order

statement = (
    select(
        Order.order_id,
        Order.order_date,
        Customer.first_name,
        Customer.last_name,
    )
    .join(Customer, Customer.customer_id == Order.customer_id)
    .order_by(Order.order_id)
    .limit(10)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`.join()` bez `isouter=True` pravi unutrašnji JOIN. Uslov `Customer.customer_id == Order.customer_id` odgovara SQL `ON` delu: porudžbine bez odgovarajućeg kupca ne ulaze u rezultat. `order_id` je sort kriterijum da bi prvih deset rezultata bilo ponovljivo.

Pošto postoji ORM relacija `Order.customer`, SQLAlchemy može da izvede isti uslov iz mapiranja:

```python
statement = (
    select(
        Order.order_id,
        Order.order_date,
        Customer.first_name,
        Customer.last_name,
    )
    .join(Order.customer)
    .order_by(Order.order_id)
    .limit(10)
)
```

Ovaj oblik zahteva da su klase `Order` i `Customer` i `select` već uvezene kao u prethodnom primeru. Relacija olakšava pisanje upita, ali je korisno razumeti da se iza nje i dalje izvršava JOIN preko ključeva.

---

### Porudžbine, stavke i proizvodi: lanac od tri tabele

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, OrderItem, Product

statement = (
    select(
        Order.order_id,
        Product.product_name,
        OrderItem.quantity,
        OrderItem.unit_price,
    )
    .join(Order.items)
    .join(OrderItem.product)
    .where(Order.order_id == 10500)
    .order_by(OrderItem.line_no)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

U početnoj Brightwater kopiji rezultat je `(10500, 'Linen Napkins Set of 4', 2, 24.0)`. `Order.items` povezuje porudžbinu sa stavkama, a `OrderItem.product` povezuje svaku stavku sa proizvodom. Više stavki može dati više rezultujućih redova za isti `order_id`; JOIN ih ne sabira i ne uklanja.

---

### Proveri razumevanje

1. Uporedi eksplicitni `.join(Customer, ...)` sa `.join(Order.customer)`. Da li oba vraćaju iste redove?
2. Zašto primer od tri tabele prolazi kroz `OrderItem`, umesto da direktno spaja `Order` sa `Product`?
3. Koja je razlika između `OrderItem.unit_price` i `Product.unit_price` u ovakvom izveštaju?
4. Šta bi se desilo sa porudžbinom bez kupca u primeru koji koristi `.join(Order.customer)`?

---

## Spoljašnja spajanja

`outerjoin()` pravi `LEFT OUTER JOIN`: zadržava sve redove sa leve strane upita, a kada nema poklapanja, kolone druge tabele u rezultatu su `None` u Python-u. Kao i kod prethodnih primera, `SessionLocal` koristi read-only Brightwater kopiju.

---

### Proizvodi bez stavki porudžbine

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import OrderItem, Product

statement = (
    select(Product.product_id, Product.product_name, OrderItem.order_id)
    .outerjoin(Product.order_items)
    .where(OrderItem.order_id.is_(None))
    .order_by(Product.product_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

U početnoj kopiji se vraćaju `Picture Frame 8x10` i `Soap Dispenser Stone`. `OrderItem.order_id` je deo primarnog ključa i ne može biti `NULL` u stvarnom redu; zato je dobar pokazatelj da nije pronađena stavka.

---

### Uslov za desnu tabelu u `ON`

Da zadržiš sve kupce, ali prikažeš samo porudžbine iz oktobra 2026, dodaj filter kao uslov veze:

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order

statement = (
    select(Customer.customer_id, Customer.first_name, Order.order_id, Order.order_date)
    .outerjoin(Customer.orders.and_(Order.order_date.like("2026-10%")))
    .order_by(Customer.customer_id, Order.order_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

Ovaj upit daje 520 redova: svih 500 kupaca, 119 poklapanja sa oktobarskim porudžbinama i redove sa `None` za 401 kupca bez takve porudžbine. Više porudžbina jednog kupca može dati više redova.

Ako bi uslov bio dodat kroz `.where(Order.order_date.like("2026-10%"))` posle običnog `.outerjoin(Customer.orders)`, redovi bez oktobarske porudžbine bi bili uklonjeni; dobio bi 119 poklapanja, ne sve kupce. `WHERE` filtrira rezultat posle spajanja, dok `and_()` u relaciji dopunjuje uslov koji SQLAlchemy stavi u `ON`.

---

### RIGHT JOIN i zamena redosleda

SQLAlchemy ORM vežba može izraziti isti rezultat kao `customers RIGHT JOIN orders` tako što krene od `Order` i uradi LEFT JOIN ka kupcu:

```python
statement = (
    select(Order.order_id, Customer.customer_id, Customer.first_name)
    .select_from(Order)
    .outerjoin(Order.customer)
    .order_by(Order.order_id)
)
```

`Order` je sada leva, sačuvana strana. Upit vraća svih 3413 porudžbina u početnoj kopiji; za 472 porudžbine bez kupca, kolone kupca imaju `None`. SQLAlchemy-jev uobičajeni `.outerjoin()` je LEFT JOIN, pa zamena redosleda tabela često bude jasnija od pokušaja da se piše RIGHT JOIN.

---

### FULL OUTER JOIN

SQLAlchemy podržava puni spoljni spoj sa `full=True`:

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Product, Supplier

statement = (
    select(Product.product_id, Product.product_name, Supplier.supplier_id, Supplier.supplier_name)
    .select_from(Product)
    .join(Supplier, Supplier.supplier_id == Product.supplier_id, full=True)
    .where(
        Product.product_id.is_(None)
        | Supplier.supplier_id.is_(None)
    )
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

U proveravanoj kopiji rezultat sadrži proizvod `Bath Robe Waffle` bez dobavljača. SQLite je dodao `RIGHT` i `FULL OUTER JOIN` u verziji 3.39.0; proveri `SELECT sqlite_version()` u klijentu koji će izvršiti upit. Projektni Python koristi SQLite 3.45.1, pa podržava ovaj primer.

---

## Self joins i cross joins

### Zaposleni i rukovodioci

`Employee.manager_id` upućuje na `Employee.employee_id` u istoj tabeli. `aliased()` daje drugoj ORM referenci ime rukovodioca:

```python
from sqlalchemy import select
from sqlalchemy.orm import aliased

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee

manager = aliased(Employee, name="manager")

statement = (
    select(
        Employee.employee_id,
        Employee.first_name,
        Employee.last_name,
        Employee.job_title,
        manager.first_name.label("manager_first_name"),
        manager.last_name.label("manager_last_name"),
    )
    .select_from(Employee)
    .outerjoin(manager, Employee.manager_id == manager.employee_id)
    .order_by(Employee.employee_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`Employee` je zaposleni, a `manager` je druga referenca na isti model. `outerjoin()` zadržava i Grace Okafor, jedinu osobu u početnoj kopiji bez rukovodioca; njene kolone rukovodioca su `None`.

---

### Kategorije i roditeljske kategorije

Ista tehnika radi za samoreferentnu vezu `Category.parent_id`:

```python
from sqlalchemy import select
from sqlalchemy.orm import aliased

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category

parent = aliased(Category, name="parent")

statement = (
    select(
        Category.category_id,
        Category.category_name,
        parent.category_name.label("parent_category"),
    )
    .select_from(Category)
    .outerjoin(parent, Category.parent_id == parent.category_id)
    .order_by(Category.category_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

Ovo prikazuje neposrednog roditelja, ne sve nivoe hijerarhije. `aliased()` utiče samo na konstrukciju upita; ne pravi novu tabelu niti menja bazu.

---

### CROSS JOIN prodavnica i jedinstvenih kanala

```python
from sqlalchemy import select, true

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, Store

channels = (
    select(Order.channel.label("channel"))
    .distinct()
    .subquery("channels")
)

statement = (
    select(Store.store_name, channels.c.channel)
    .select_from(Store)
    .join(channels, true())
    .order_by(Store.store_name, channels.c.channel)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

Podupit vraća tri jedinstvena kanala. `.join(channels, true())` ne odbacuje nijedan par, pa se dobijaju svih 6 × 3 = 18 kombinacija. To je mreža za analizu, ne dokaz da svaka prodavnica ima prodaju kroz svaki kanal.

---

## Agregatne funkcije

`func.count`, `func.sum`, `func.avg`, `func.min` i `func.max` generišu SQL agregate. Njihovo ponašanje prema `NULL`, `DISTINCT` i praznom skupu određuje baza, ne Python:

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import OrderItem

statement = select(
    func.count().label("order_lines"),
    func.sum(OrderItem.quantity).label("units"),
    func.round(
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        ),
        2,
    ).label("sales"),
    func.round(func.avg(OrderItem.unit_price), 2).label("average_line_price"),
    func.min(OrderItem.unit_price).label("minimum_line_price"),
    func.max(OrderItem.unit_price).label("maximum_line_price"),
)

with SessionLocal() as session:
    summary = session.execute(statement).one()
    print(summary)
```

U proveravanoj kopiji rezultat sadrži 6826 linija, 17067 jedinica, prodaju `1135477.02`, prosečnu cenu linije `67.33`, minimum `12` i maksimum `899`. `func.count()` broji sve ulazne redove; `func.count(Order.customer_id)` bi brojao samo redove sa kupcem.

---

### Broj porudžbina sa kupcem i jedinstveni kupci

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order

statement = select(
    func.count(Order.customer_id).label("orders_with_customer"),
    func.count(func.distinct(Order.customer_id)).label("unique_customers_in_orders"),
)

with SessionLocal() as session:
    print(session.execute(statement).one())
```

`COUNT(column)` preskače `NULL`, a `COUNT(DISTINCT column)` dodatno broji svaku nenultu vrednost samo jednom. U ovoj kopiji to je 2941 porudžbina sa kupcem i 496 različitih kupaca među porudžbinama.

---

### Prosek površine prodavnica i nedostajući podatak

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Store

statement = select(
    func.count().label("store_rows"),
    func.count(Store.sq_ft).label("sizes_present"),
    func.avg(Store.sq_ft).label("average_known_size"),
    (func.sum(Store.sq_ft) / 6.0).label("sum_divided_by_six"),
)

with SessionLocal() as session:
    print(session.execute(statement).one())
```

U kopiji su 6 prodavnica, ali samo 5 poznatih veličina. `AVG(Store.sq_ft)` daje `11400`; zbir podeljen sa šest daje `9500`, što pretpostavlja da nedostajuću veličinu treba tretirati kao nulu. SQLAlchemy ne uklanja tu razliku u značenju.

---

### Količina i prosečan popust za proizvod

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import OrderItem, Product

statement = (
    select(
        Product.product_id,
        Product.product_name,
        func.count().label("order_lines"),
        func.sum(OrderItem.quantity).label("units_sold"),
        func.round(func.avg(OrderItem.discount) * 100, 2).label(
            "average_discount_percent"
        ),
    )
    .select_from(OrderItem)
    .join(Product, Product.product_id == OrderItem.product_id)
    .where(Product.product_id == 7)
    .group_by(Product.product_id, Product.product_name)
)

with SessionLocal() as session:
    print(session.execute(statement).one())
```

U proveravanoj kopiji proizvod 7 je `Dutch Oven 6qt`; ima 89 linija, ukupno 199 jedinica i prosečan popust po liniji od `2.08%`. Ako želiš prosek ponderisan količinom, koristi `SUM(quantity * discount) / SUM(quantity)` umesto `AVG(discount)`.

---

## Grupisanje, HAVING i GROUP_CONCAT

`group_by()` pravi grupe, a `having()` filtrira grupe prema agregatnim rezultatima. `where()` i dalje filtrira pojedinačne redove pre grupisanja:

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee, Order, Store

orders_by_channel = (
    select(Order.channel, func.count().label("order_count"))
    .group_by(Order.channel)
    .order_by(func.count().desc(), Order.channel)
)

frequent_customers = (
    select(Order.customer_id, func.count().label("order_count"))
    .where(Order.customer_id.is_not(None))
    .group_by(Order.customer_id)
    .having(func.count() >= 12)
    .order_by(func.count().desc(), Order.customer_id)
)

teams_by_store = (
    select(
        Store.store_id,
        Store.store_name,
        func.count(Employee.employee_id).label("employee_count"),
        func.group_concat(Employee.first_name, ", ").label("team"),
    )
    .select_from(Store)
    .outerjoin(Store.employees)
    .group_by(Store.store_id, Store.store_name)
    .order_by(Store.store_id)
)

with SessionLocal() as session:
    print(session.execute(orders_by_channel).all())
    print(session.execute(frequent_customers).all())
    print(session.execute(teams_by_store).all())
```

U proveravanoj kopiji prvi upit vraća `Store: 1883`, `Online: 1360` i `Phone: 170`. Upit za kupce vraća deset ID-jeva sa najmanje 12 porudžbina. Transkript navodi 1083 Store porudžbine, ali taj broj ne odgovara radnoj kopiji. `GROUP_CONCAT()` pravi po jedan string zaposlenih za svaku prodavnicu; bez `ORDER BY` unutar agregata redosled imena nije garantovan. Za sortiranje elemenata koristi SQLite sintaksu `GROUP_CONCAT(value, ', ' ORDER BY sort_key)`, dostupnu od SQLite 3.44.0; ORM primer iznad namerno prikazuje osnovni poziv funkcije.

---

## Podupiti

> Podupiti omogućavaju kreiranje upita koji zavise od rezultata drugih upita. Oni se često koriste za filtriranje, agregaciju ili proveru postojanja povezanih podataka.
>
> Postoje različite vrste podupita: skalarni podupiti koji vraćaju jednu vrednost, podupiti koji vraćaju više redova i kolona, i `EXISTS`/`NOT EXISTS` podupiti koji proveravaju postojanje povezanih zapisa.

---

### Skalarni podupit i lista za `IN`

`.scalar_subquery()` pretvara `SELECT` koji vraća jednu vrednost u skalarni izraz. `IN` prima `SELECT` koji vraća jednu kolonu i može da vrati više redova:

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, Product

average_price = select(func.avg(Product.unit_price)).scalar_subquery()
above_average_products = (
    select(Product.product_id, Product.product_name, Product.unit_price)
    .where(Product.unit_price > average_price)
    .order_by(Product.unit_price.desc(), Product.product_id)
)

returned_customer_ids = (
    select(Order.customer_id)
    .where(
        Order.status == "Returned",
        Order.customer_id.is_not(None),
    )
)
returned_customers = (
    select(Customer.customer_id, Customer.first_name, Customer.last_name)
    .where(Customer.customer_id.in_(returned_customer_ids))
    .order_by(Customer.customer_id)
    .limit(10)
)

with SessionLocal() as session:
    print(session.execute(above_average_products).all())
    print(session.execute(returned_customers).all())
```

U proveravanoj kopiji 17 proizvoda su iznad prosečne cene; 78 kupaca imaju bar jednu vraćenu porudžbinu. `LIMIT 10` je na spoljašnjem upitu i prikazuje prvih deset kupaca prema `customer_id`.

---

### `NOT EXISTS` za nepostojeće veze

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, OrderItem, Product

customer_has_order = (
    select(1)
    .select_from(Order)
    .where(Order.customer_id == Customer.customer_id)
    .exists()
)
customers_without_orders = (
    select(Customer.customer_id, Customer.first_name, Customer.last_name)
    .where(~customer_has_order)
    .order_by(Customer.customer_id)
)

product_has_order = (
    select(1)
    .select_from(OrderItem)
    .where(OrderItem.product_id == Product.product_id)
    .exists()
)
products_never_ordered = (
    select(Product.product_id, Product.product_name)
    .where(~product_has_order)
    .order_by(Product.product_id)
)

with SessionLocal() as session:
    print(session.execute(customers_without_orders).all())
    print(session.execute(products_never_ordered).all())
```

Negacija sa `~` primenjena na `Exists` izražava `NOT EXISTS`. U ovom paketu `orders.customer_id` može biti `NULL`, zato `NOT IN (select customer_id from orders)` ne bi bio zamena: `NULL` bi učinio rezultat poređenja nepoznatim. Provera je read-only.

---

### Izvedena tabela i maksimum po kategoriji

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Order, Product

per_customer = (
    select(
        Order.customer_id.label("customer_id"),
        func.count().label("order_count"),
    )
    .where(Order.customer_id.is_not(None))
    .group_by(Order.customer_id)
    .subquery("per_customer")
)
average_orders = select(func.round(func.avg(per_customer.c.order_count), 3))

max_per_category = (
    select(
        Product.category_id.label("category_id"),
        func.max(Product.unit_price).label("max_price"),
    )
    .group_by(Product.category_id)
    .subquery("max_per_category")
)
most_expensive_products = (
    select(
        Category.category_name,
        Product.product_id,
        Product.product_name,
        Product.unit_price,
    )
    .join(Product, Product.category_id == Category.category_id)
    .join(
        max_per_category,
        (Product.category_id == max_per_category.c.category_id)
        & (Product.unit_price == max_per_category.c.max_price),
    )
    .order_by(Category.category_id, Product.product_id)
)

with SessionLocal() as session:
    print(session.execute(average_orders).scalar_one())
    print(session.execute(most_expensive_products).all())
```

`.subquery()` daje izvedenoj tabeli ime; njene kolone se koriste preko `.c`, na primer `per_customer.c.order_count`. Prosek je `5.929` porudžbina za 496 kupaca. Upit za maksimum vraća 13 kategorija sa proizvodima; ako više proizvoda deli maksimalnu cenu, biće vraćeni svi. Kategorija `Kitchen` trenutno nema proizvode.

---

## Common Table Expressions (CTE)

Običan CTE pravi se pomoću `.cte("ime")`; rekurzivni CTE počinje sa `.cte("ime", recursive=True)` i dobija svoj rekurzivni deo preko `.union_all(...)`. Primer ispod sažima prihod po prodavnici, pa rekurzivno pravi putanje kategorija i broji zaposlene po nivou:

```python
from sqlalchemy import func, literal, select
from sqlalchemy.orm import aliased

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Employee, Order, OrderItem, Store

store_sales = (
    select(
        Order.store_id.label("store_id"),
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        ).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.store_id.is_not(None), Order.status != "Cancelled")
    .group_by(Order.store_id)
    .cte("store_sales")
)
sales_by_store = (
    select(Store.store_name, func.round(store_sales.c.revenue, 2).label("revenue"))
    .join(store_sales, store_sales.c.store_id == Store.store_id)
    .order_by(store_sales.c.revenue.desc(), Store.store_id)
)

category_tree = (
    select(
        Category.category_id.label("category_id"),
        Category.category_name.label("path"),
        literal(0).label("depth"),
    )
    .where(Category.parent_id.is_(None))
    .cte("category_tree", recursive=True)
)
child = aliased(Category, name="child")
category_tree = category_tree.union_all(
    select(
        child.category_id,
        category_tree.c.path + " > " + child.category_name,
        category_tree.c.depth + 1,
    )
    .select_from(child)
    .join(category_tree, child.parent_id == category_tree.c.category_id)
)
category_paths = (
    select(category_tree.c.category_id, category_tree.c.path, category_tree.c.depth)
    .order_by(category_tree.c.path)
)

employee_chain = (
    select(Employee.employee_id.label("employee_id"), literal(0).label("level"))
    .where(Employee.manager_id.is_(None))
    .cte("employee_chain", recursive=True)
)
report = aliased(Employee, name="report")
employee_chain = employee_chain.union_all(
    select(report.employee_id, employee_chain.c.level + 1)
    .select_from(report)
    .join(employee_chain, report.manager_id == employee_chain.c.employee_id)
)
employees_per_level = (
    select(employee_chain.c.level, func.count().label("employee_count"))
    .group_by(employee_chain.c.level)
    .order_by(employee_chain.c.level)
)

with SessionLocal() as session:
    print(session.execute(sales_by_store).all())
    print(session.execute(category_paths).all())
    print(session.execute(employees_per_level).all())
```

U proveravanoj kopiji prodaja po prodavnicama počinje sa Austin `134744.59`; kategorija CTE vraća 14 redova, a najdublji nivo je 2. Broj zaposlenih po nivoima je `1, 2, 7, 31` za nivoe `0–3`. Kao i kod SQL-a, CTE nije trajna tabela, a rekurzivni CTE mora imati pravilnu vezu i strategiju za sprečavanje ciklusa kada su podaci potencijalno ciklični.

---

## Set operatori

SQLAlchemy 2.0 kombinuje `Select` objekte pomoću `.union()`, `.union_all()`, `.intersect()` i `.except_()`. Svaki `SELECT` mora da izloži isti broj kolona istim redosledom, kao i u običnom SQL-u:

```python
from sqlalchemy import literal, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import (
    Customer,
    Employee,
    OrderItem,
    Product,
    Store,
)

store_locations = select(
    Store.city.label("city"),
    Store.state.label("state"),
)
customer_locations = select(Customer.city, Customer.state)
locations = store_locations.union(customer_locations).subquery("locations")
first_locations = (
    select(locations.c.city, locations.c.state)
    .order_by(locations.c.state, locations.c.city)
    .limit(15)
)

employee_rows = select(
    Employee.first_name.label("first_name"),
    Employee.last_name.label("last_name"),
    literal("employee").label("person_type"),
)
customer_rows = select(
    Customer.first_name,
    Customer.last_name,
    literal("customer").label("person_type"),
)
people = employee_rows.union_all(customer_rows).subquery("people")
people_list = (
    select(people.c.first_name, people.c.last_name, people.c.person_type)
    .order_by(people.c.last_name, people.c.first_name, people.c.person_type)
)

store_cities = (
    select(Store.city.label("city"))
    .intersect(select(Customer.city))
    .subquery("store_cities")
)
common_cities = select(store_cities.c.city).order_by(store_cities.c.city)

unsold_products = (
    select(Product.product_id.label("product_id"))
    .except_(select(OrderItem.product_id))
    .subquery("unsold_products")
)
products_never_sold = select(unsold_products.c.product_id).order_by(
    unsold_products.c.product_id
)

with SessionLocal() as session:
    print(session.execute(first_locations).all())
    print(session.execute(people_list).all())
    print(session.execute(common_cities).all())
    print(session.execute(products_never_sold).all())
```

U Brightwater kopiji `UNION` daje 21 jedinstvenu lokaciju, `UNION ALL` spaja 541 osobu, `INTERSECT` vraća šest zajedničkih gradova, a `EXCEPT` vraća proizvode 46 i 56. `.subquery()` omogućava da se compound rezultat koristi kao izvor kolona za spoljašnji `SELECT` i da mu se doda završni `ORDER BY` ili `LIMIT`. Rezultat set operatora i dalje određuju pravila SQLite-a.

---

## Projekt 2: analiza prodaje

Ovi upiti odgovaraju zadacima iz [završnog projekta oblasti 09](../09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md):

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Order, OrderItem, Product, Store

line_revenue = (
    OrderItem.quantity
    * OrderItem.unit_price
    * (1 - OrderItem.discount)
)
month = func.strftime("%Y-%m", Order.order_date)

monthly_sales = (
    select(
        month.label("month"),
        func.round(func.sum(line_revenue), 2).label("revenue"),
        func.count(func.distinct(Order.order_id)).label("order_count"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(
        Order.status != "Cancelled",
        Order.order_date >= "2025-01-01",
    )
    .group_by(month)
    .order_by(month)
)

category_sales = (
    select(
        Category.category_id,
        Category.category_name,
        func.round(func.sum(line_revenue), 2).label("revenue"),
    )
    .select_from(OrderItem)
    .join(Product, Product.product_id == OrderItem.product_id)
    .join(Category, Category.category_id == Product.category_id)
    .join(Order, Order.order_id == OrderItem.order_id)
    .where(Order.status != "Cancelled")
    .group_by(Category.category_id, Category.category_name)
    .order_by(func.sum(line_revenue).desc(), Category.category_id)
)

total_orders = select(func.count()).select_from(Order).scalar_subquery()
channel_share = (
    select(
        Order.channel,
        func.count().label("order_count"),
        func.round(func.count() * 100.0 / total_orders, 1).label("share_percent"),
    )
    .group_by(Order.channel)
    .order_by(func.count().desc(), Order.channel)
)

year = func.strftime("%Y", Order.order_date)
store_year_sales = (
    select(
        Order.store_id.label("store_id"),
        year.label("year"),
        func.sum(line_revenue).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.store_id.is_not(None), Order.status != "Cancelled")
    .group_by(Order.store_id, year)
    .cte("store_year_sales")
)
store_year_report = (
    select(
        Store.store_name,
        store_year_sales.c.year,
        func.round(store_year_sales.c.revenue, 2).label("revenue"),
    )
    .join(store_year_sales, store_year_sales.c.store_id == Store.store_id)
    .order_by(store_year_sales.c.year, Store.store_id)
)

with SessionLocal() as session:
    print(session.execute(monthly_sales).all())
    print(session.execute(category_sales).all())
    print(session.execute(channel_share).all())
    print(session.execute(store_year_report).all())
```

Proverena Brightwater kopija daje 22 mesečna reda (`2025-01` do `2026-10`), 13 kategorija, kanalske udele `Store 55.2%`, `Online 39.8%`, `Phone 5.0%` i 12 redova prodavnica/godina. `COUNT(DISTINCT Order.order_id)` je potreban zato što JOIN sa `OrderItem` daje po jedan red za svaku stavku. Udeo kanala izračunat je nad svim porudžbinama, dok prihod isključuje samo otkazane i uključuje vraćene porudžbine prema definiciji projekta.

---

## Provera

Iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -m pytest -q \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/tests/test_models.py
```

Testovi čitaju šemu referentne baze read-only; upise i provere ograničenja pristupa rade u memorijskoj ili pytest privremenoj bazi, ne nad Brightwater ili Chinook bazama.

---
