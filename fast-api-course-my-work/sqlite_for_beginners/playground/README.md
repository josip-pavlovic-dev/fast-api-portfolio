# Playground — prostor za vežbanje

Ovde rešavaj praktične zadatke iz lekcija. Teorijski materijali ostaju u svojim oblastima. Odgovore i upite čuvaj u odgovarajućim fajlovima ispod `sql/` ili `cli/`.

## Struktura

```text
playground/
├── databases/
│   ├── README.md
│   ├── chinook_practice.db            # lokalna kopija Chinook baze
│   ├── brightwater_practice.db        # lokalna kopija Brightwater baze
│   └── sandbox.db                     # lokalna probna baza za eksperimente
├── cli/                               # beleške i vežbe za SQLite CLI alat
│   ├── README.md
│   ├── 01_what_is_sqlite3_tool.txt
│   ├── 02_some_commonly_used_sqlite3_commands.txt
│   ├── 03_sqlite_dump_command.txt
│   ├── 04_sqlite_schema_and_drop_table.txt
│   ├── 05_brightwater_cli_setup_and_tour.txt
│   ├── 06_create_delete_in_memory_database.txt
│   ├── 07_export_CSV_and_JSON.txt
│   ├── 08_import_CSV_staging_in_memory.txt
│   ├── 09_weekly_report.txt
│   ├── 10_stock_check.txt
│   ├── 11_create_backups.txt
│   ├── 12_restore_binary_backup.txt
│   ├── 13_restore_from_dump.txt
│   ├── 14_health_checks.txt
│   ├── 15_recover_damaged.txt
│   ├── 16_maintenance.txt
│   ├── 17_migrations.txt
│   ├── 18_settings_locking_security.txt
│   ├── 19_SQLite_for_developers.txt
│   ├── 20_work_across_multiple_databases.txt
│   ├── 21_data_cleaning.txt
│   └── 22_brightwater_loyalty_capstone.txt
├── capstone/                           # sveže radne kopije završnog projekta
│   ├── 13_01/
│   │   └── brightwater_capstone.db
│   └── 13_02/
│       └── brightwater_handover.db
├── backups/                            # lokalni backup i restore fajlovi oblasti 12
│   └── 12_03/
├── health_repair/                      # lokalne copy i recover baze oblasti 12/04
│   └── 12_04/
├── maintenance/                        # lokalne maintenance baze oblasti 12/05
│   └── 12_05/
├── migrations/                         # lokalne migration i gift_cards baze oblasti 12/06
│   └── 12_06/
└── sql/                               # SQL skripte za vežbe iz lekcija
    ├── 00_intro/
    ├── 02_retriving_data_and_manipulating_data/
    ├── 03_creating_database_tables_updating_data_deleting_records/
    ├── 04_some_sqlite_operators/
    ├── 05_table_joins/
    ├── 06_sqlite_aggregate_functions/
    ├── 07_course_updates_intro/
    ├── 08_querying_data_UPDATED/
    ├── 09_joining_and_relationships_UPDATED/
    ├── 10_building_and_changing_data_UPDATED/
    ├── 11_modern_SQLite_UPDATED/
    ├── 12_DB_administration_looking_after_a_DB_UPDATED/
    └── 13_capstone_and_wrap_up_UPDATED/
```

Fajlovi `sql/` i `cli/` prate lekcije. SQL skripte sadrže proverene primere, rešenja i komentare za samostalnu proveru; prvo pokušaj zadatak bez gledanja rešenja.

Oblasti `02`, `04`, `05` i `06` imaju i uparene ORM primere u [`sqlalchemy_chinook/playground/`](../sqlalchemy_chinook/playground/), koji se izvršavaju nad Chinook kopijom read-only.

Za oblasti `07`, `08`, `09`, `10`, `11` i `12`, SQLAlchemy primeri nalaze se u [Brightwater playground-u](../sqlalchemy_brightwater/playground/) i povezani su sa [SQL ili CLI skriptama](./sql/) iz pojedinačnih lekcija.

Uputstvo za pokretanje je u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**Tekstualne i dijagramske zadatke rešavaj u komentarima ili svojim beleškama.**

---

## Priprema baza

Originalne Chinook i Brightwater baze ostaju neizmenjene. Vežbaj na lokalnim kopijama. Fajlovi baza i njihovi `SQLite journal/WAL` prateći fajlovi su isključeni iz `Git`-a, dok su `SQL skripte` i `README` fajlovi verzionisani što omogućava praćenje promena u vežbama.

Prvi put napravi kopiju i praznu bazu iz root-a repozitorijuma, nakon provere da ciljni fajlovi još ne postoje:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/databases
cp fast-api-course-my-work/sqlite_for_beginners/chinook/chinook.db fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/databases/sandbox.db
```

Poslednja komanda otvara SQLite CLI i kreira `sandbox.db` ako ne postoji. Izađi iz CLI-ja komandom `.quit`. Komanda `cp` prepisuje postojeće odredište; nemoj je ponavljati radi resetovanja bez provere sadržaja i izričitog dogovora.

Detalji o lokalnim bazama i kreiranju Brightwater kopije nalaze se u [databases/README.md](./databases/README.md). Postojeće radne baze ne menjaj niti prepisuj bez prethodne provere i dogovora.

---

## Rad na SQL vežbama

1. Otvori teorijsku lekciju i pročitaj zadatke u odeljku **Vežbe**.
2. Otvori istoimeni `.sql` fajl u odgovarajućem podfolderu `sql/`. Za oblasti 02, 04, 05 i 06 prati i link ka uparenom `.py` primeru u teorijskom fajlu ili [SQLAlchemy Chinook README-u](../sqlalchemy_chinook/README.md).

3. Prvo pokušaj svaki zadatak samostalno. Zatim pokreni odgovarajući SQL blok da proveriš rezultat; tekstualne ili dijagramske odgovore dopiši u komentarima ili svojim beleškama.

4. Izaberi bazu prema vrsti vežbe:
   - **Oblast 00:** `01_what_is_sqlite.sql` i `03_how_to_connect_to_sqlite.sql` su provere za Chinook kopiju; `02_attaching_sample_database_to_sqlite.sql` i `04_database_concepts.sql` pokreći iz root-a u svežoj `:memory:` konekciji. Skripta 02 priključuje postojeće Chinook fajlove kao read-only; skripta 04 pravi i popunjava sopstvene tabele samo u memoriji.

   - **Oblasti 02, 04, 05 i 06** sadrže upite za čitanje **Chinook baze**. Koristi `databases/chinook_practice.db` samo za čitanje. Agregatne funkcije u oblasti 06 uključuju i CTE primere nad privremenim vrednostima, ali ne menjaju bazu.

   - **Oblast 03** kreira tabele i menja ili briše podatke. Za CLI otvori novu memorijsku bazu iz root-a repozitorijuma:

   ```bash
   sqlite3 :memory:
   ```

   U SQLTools-u koristi namensku novu/praznu probnu bazu, nikada Chinook ili bazu aplikacije. Postojeću `databases/sandbox.db` ne smatraj automatski praznom i ne menjaj je ili resetuj bez izričitog dogovora. SQL skripte oblasti 03 nisu namenjene za pokretanje više puta nad istom već popunjenom bazom.

5. U SQLite CLI-ju pokreni odgovarajuću skriptu komandom `.read`, na primer za oblast 02:

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.sql
   ```

   **Primer iz oblasti 03, koji treba pokrenuti u svežoj `:memory:` konekciji:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.sql
   ```

   **Primer iz oblasti 04:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/04_some_sqlite_operators/01_sqlite_BETWEEN_operator.sql
   ```

   **Primer iz oblasti 05:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/05_table_joins/01_sqlite_LEFT_join.sql
   ```

   **Primer iz oblasti 06:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.sql
   ```

   **Primer iz oblasti 09, nakon što je Brightwater radna kopija otvorena read-only:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql
   ```

   **Primer iz oblasti 09, lekcija 03 (SQLite 3.39.0 ili noviji):**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.sql
   ```

   **Primer iz oblasti 09, lekcija 04:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql
   ```

   **Primer iz oblasti 09, lekcija 05:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql
   ```

   **Primer iz oblasti 09, lekcija 06 (SQLite 3.44.0 ili noviji za uređeni `GROUP_CONCAT`):**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.sql
   ```

   **Primer iz oblasti 09, lekcija 07:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/07_subqueries.sql
   ```

   **Primer iz oblasti 09, lekcija 08:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql
   ```

   **Primer iz oblasti 09, lekcija 09:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql
   ```

   **Primer iz oblasti 09, završni projekat:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.sql
   ```

   **Prva lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.sql
   ```

   **Druga lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.sql
   ```

   **Treća lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.sql
   ```

   **Četvrta lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.sql
   ```

   **Peta lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.sql
   ```

   **Šesta lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.sql
   ```

   **Sedma lekcija oblasti 10, memorijska SQL vežba:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/07_views_and_triggers.sql
   ```

   **Prva lekcija oblasti 11, read-only Brightwater SQL vežba:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.sql
   ```

   **Druga lekcija oblasti 11, read-only Brightwater SQL vežba:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.sql
   ```

   **Treća lekcija oblasti 11, read-only Brightwater SQL vežba:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.sql
   ```

   **Četvrta lekcija oblasti 11, memorijska FTS5 vežba:**

   ```sql
   sqlite3 :memory:
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.sql
   ```

   **Peta lekcija oblasti 11, memorijska index EXPLAIN vežba:**

   ```sql
   sqlite3 :memory:
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.sql
   ```

   **Prva lekcija oblasti 12, read-only Brightwater CSV i JSON izvoz:**

   ```bash
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/07_export_CSV_and_JSON.txt
   ```

   **Prva lekcija oblasti 12, memorijski CSV uvoz i staging:**

   ```bash
   sqlite3 :memory:
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/08_import_CSV_staging_in_memory.txt
   ```

   **Druga lekcija oblasti 12, read-only weekly report skripta:**

   ```bash
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt"
   ```

   **Druga lekcija oblasti 12, read-only stock check skripta:**

   ```bash
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt"
   ```

   **Druga lekcija oblasti 12, SQL provere i report upiti:**

   ```bash
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.sql
   ```

   **Treća lekcija oblasti 12, read-only Brightwater backup create:**

   ```bash
   mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/11_create_backups.txt
   ```

   **Treća lekcija oblasti 12, restore u novu binary bazu:**

   ```bash
   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_backup.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/12_restore_binary_backup.txt
   ```

   **Treća lekcija oblasti 12, restore iz dump fajla:**

   ```bash
   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_dump.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/13_restore_from_dump.txt
   ```

   **Peta lekcija oblasti 12, probna maintenance kopija i VACUUM:**

   ```bash
   mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
   ```

   ```sql
   .backup fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
   .open fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/16_maintenance.txt
   ```

   **Šesta lekcija oblasti 12, probne migracije gift_cards tabele:**

   ```bash
   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_migration.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_setup.sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql
   ```

   **Sedma lekcija oblasti 12, settings, locking i security:**

   ```bash
   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   PRAGMA busy_timeout;
   PRAGMA journal_mode;
   PRAGMA locking_mode;
   PRAGMA query_only;
   PRAGMA foreign_keys;
   PRAGMA synchronous;
   PRAGMA cache_size;
   ```

   **Osma lekcija oblasti 12, SQLite for developers:**

   ```bash
   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/cli/19_SQLite_for_developers.txt
   ```

   **Sedma lekcija oblasti 12, settings, locking i security:**

   ```bash
   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
   ```

   ```sql
   PRAGMA busy_timeout;
   PRAGMA journal_mode;
   PRAGMA locking_mode;
   PRAGMA query_only;
   PRAGMA foreign_keys;
   PRAGMA synchronous;
   PRAGMA cache_size;
   ```

6. Materijali za ažurirani kurs:
   - Oblast `07_course_updates_intro` koristi Brightwater radnu kopiju za čitanje.
   - Skripte `03_set_up_sqlite.sql`, `04_open_the_brightwater_database.sql` i `05_tour_of_DB_browser_for_SQlite.sql` su read-only.
     с
   - `06_create_and_delete_database.sql` kreira tabelu i unosi probni red, zato ga pokreći **isključivo u novoj `sqlite3 :memory:` konekciji**.

   - Oblast `08_querying_data_UPDATED` sadrži po jednu read-only SQL skriptu za svaku od devet lekcija. Koristi `brightwater_practice.db` otvorenu sa `-readonly` a **SQL fajlove možeš izvršavati pojedinačno ili učitati pomoću `.read`.**

   - Oblast `09_joining_and_relationships_UPDATED` ima devet SQL skripti **za lekcije 02–10**.

   - **Uvodna lekcija 01** ima provere ključeva u teoriji i SQLAlchemy primer. Otvori `brightwater_practice.db` sa `-readonly`.

   - **Skripta za lekciju 03** koristi `RIGHT JOIN` i `FULL OUTER JOIN`, pa zahteva SQLite 3.39.0 ili noviji.

   - Uređeni `GROUP_CONCAT` u **skripti lekcije 06** zahteva SQLite 3.44.0 ili noviji.

   - Oblast `10_building_and_changing_data_UPDATED` završava memorijskim vežbama tipova, `STRICT` tabela, stranih ključeva, DML operacija, šemskih promena, transakcija, pogleda i trigera. Lekcije 10/01–10/07 i njihovi SQLAlchemy primeri ne otvaraju Brightwater radnu kopiju i ne menjaju je.

   - Oblast `11_modern_SQLite_UPDATED` koristi read-only Brightwater radnu kopiju za window, JSON i početne planove. FTS5 i indeksne vežbe koje kreiraju objekte rade u memoriji ili probnoj kopiji, a ne nad radnom bazom.

   - Oblast `12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files` koristi read-only Brightwater izvoz i zasebnu memorijsku staging tabelu za uvoz. `.once` i `.output` izlazni fajlove pišu u podesiv fajl, ne u bazu.

   - SQLAlchemy primeri oblasti 07–12 koriste read-only Brightwater radnu kopiju, osim izuzetnih lekcija koje namerno koriste zasebnu bazu u memoriji, kao što su 07/06, 10/01, 11/04, 11/05 i 12/01. Koristi komandu i pregled primera iz [Brightwater README-a](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

   - CLI tokovi za upoznavanje Brightwater-a i memorijsku bazu opisani su u `cli/05_brightwater_cli_setup_and_tour.txt` i `cli/06_create_delete_in_memory_database.txt`. Drugi fajl ne otvara niti pravi memorijsku bazu: najpre pokreni `sqlite3 :memory:` iz Bash-a, pa tek onda učitaj `.txt` fajl pomoću `.read`.

   - Lekcija 12/01 koristi dva odvojena CLI toka: `cli/07_export_CSV_and_JSON.txt` nad read-only Brightwater bazom i `cli/08_import_CSV_staging_in_memory.txt` u novoj memorijskoj bazi. Ne učitavaј uvozni `.txt` fajl u read-only bazu.

   - Lekcija 12/02 koristi read-only report skripte `cli/09_weekly_report.txt` i `cli/10_stock_check.txt`. `.bail on`, `.headers on`, `.mode csv` i `.output` čuvaju izvode u `playground/`; skripta ne menja Brightwater bazu.

   - Lekcija 12/03 koristi read-only source bazu za `.backup`, `VACUUM INTO` i `.dump`. Binary i dump restore moraju da idu u novi fajl u `playground/backups/12_03/`; ne restoreuj pre live radnu kopiju.

   - Lekcija 12/04 koristi read-only live/load-test i novu probnu damaged/recovered bazu u `playground/health_repair/12_04/`. Originalne kursne baze ostaju neizmenjene.

   - Lekcija 12/05 koristi probnu maintenance kopiju u `playground/maintenance/12_05/`; `DELETE`, `VACUUM`, `ANALYZE` i `PRAGMA optimize` ne diraju originalnu ili radnu bazu.

   - Lekcija 12/06 koristi probnu gift_cards bazu u `playground/migrations/12_06/`. Migration 001 i 002 rade rebuild method i `PRAGMA user_version`; originalna i radna Brightwater baza ne smeju da se koriste kao migration target.

   - Lekcija 12/07 koristi settings PRAGMA komandе nad probnom konekcijom i prikazuje locking, WAL, read-only i security granice.

   - Lekcija 12/08 koristi bind parametre, batch transakciju i `RETURNING`. Unsafe string concatenation se ne izvodi u skriptama.

   - Lekcija 12/09 koristi read-only Brightwater i archive baze kroz `ATTACH DATABASE`. Set operators, cross-database JOIN i TEMP combined table ne menjaju originalne `.db` fajlove.

   - Lekcija 12/10 koristi read-only Brightwater bazu i TEMP staging tabelu za CSV data cleaning. Skripta ne menja Brightwater `customers` tabelu; prikazuje profile, deduplikaciju, validaciju i `READY` insert listu.

   - Lekcija 13/01 koristi zasebnu Brightwater capstone kopiju i kreira `v_loyalty_proposal` view sa tier rankingom i transition matricom.

   - Lekcija 13/02 koristi zasebnu handover kopiju za safety backup, health check, loyalty index, rebuild migration, restore test i WAL režim.

---

## SQLAlchemy 2.0 vežbe za oblast 02

Devet Python primera u `../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/` prati devet teorijskih lekcija oblasti 02. Svaki `.py` fajl je ORM pandan istoimenoj SQL vežbi: pokreni ga iz korena repozitorijuma preko komande iz [SQLAlchemy Chinook README-a](../sqlalchemy_chinook/README.md). Primeri koriste `SessionLocal` i `chinook_practice.db` u read-only režimu; ne prosleđuj im drugu bazu i ne pozivaju `create_all()`.

**Za oblast 04** postoji pet primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/04_some_sqlite_operators/), po jedan za svaku lekciju. Pokretanje je opisano u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-04--operatori). I oni koriste istu read-only konekciju; SQL skripte i Python primeri dopunjuju jedni druge.

**Za oblast 05** postoji četiri primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/05_table_joins/), po jedan za svaku lekciju. Pogledaj komande u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-05--spajanje-tabela); primeri koriste read-only Chinook `SessionLocal`.

**Za oblast 06** postoji devet primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/06_sqlite_aggregate_functions/), po jedan za svaku lekciju. Pogledaj komandu za pokretanje i opis rubnih slučajeva u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-06--agregatne-funkcije). Primeri koriste read-only Chinook `SessionLocal`; CTE primeri rade nad izrazima u upitu i ne menjaju postojeće tabele.

---

## Pre pokretanja SQL skripti

Pre nego što učitaš SQL skriptu pomoću `.read`, uveri se da je SQLite CLI pokrenut nad odgovarajućom bazom. Ako koristiš memorijsku bazu, pokreni:

```bash
sqlite3 :memory:
```

Zatim možeš učitati skriptu:

```sql
.read putanja/do/tvoje/skripte.sql
```

**NAPOMENA:** Putanje u primerima su date u odnosu na root repozitorijuma. Ako radiš u GUI ekstenziji, otvori `.sql` fajl i izvrši upit nad povezanom bazom. Oblast 01 se vežba kroz fajlove u `cli/`; oni sadrže dot-komande, a ne SQL skripte.

Pre `.read` komande, SQLite CLI mora već biti pokrenut nad bazom. Kada vidiš SQLite prompt, na primer `SQLite>`, možeš odmah uneti SQL upit i pritisnuti Enter:

```sql
SELECT Name
FROM artists
LIMIT 5;
```

SQL naredbu završi tačka-zarezom `;`. `.read` je SQLite CLI komanda koja učitava i izvršava linije iz fajla u toj istoj konekciji; ona nije Bash komanda i ne unosi se pre pokretanja `sqlite3`. Ekstenzija fajla (`.txt` ili `.sql`) sama po sebi ne određuje sadržaj ni ponašanje — važno je da fajl sadrži važeće CLI komande ili SQL naredbe.

---

### SQLTools CodeLens za `.sql` fajlove

U skriptama ostaju objašnjavajući komentari. Za pokretanje upita u SQLTools-u postoje dva načina:

1. **Preporučeno — `Run Selected Query`:** označi samo SQL naredbu, pa iz Command Palette (`Ctrl+Shift+P`) izaberi **SQLTools Connection: Run Selected Query**. Komentari mogu da ostanu u fajlu i van selekcije.
2. **Alternativa — CodeLens `Run on active connection`:** privremeno ukloni sve komentare iz bloka koji pokrećeš, ali ostavi njegov `-- @block` marker. Zatim izaberi CodeLens iznad tog markera. Komentare možeš vratiti nakon izvršavanja; nije potrebno trajno uklanjati objašnjenja iz skripte.

Važno je razlikovati ove komande: **Run Selected Query** izvršava označeni SQL, dok **Run on active connection** izvršava ceo blok do sledećeg `-- @block` markera i ne uzima u obzir selekciju. U kontrolisanom testu komentari posle SQL naredbe izazvali su `SQLITE_MISUSE: not an error` pri pokretanju CodeLens-a; uklanjanjem komentara iz bloka CodeLens je radio. Zato za CodeLens ukloni sve ostale komentare u tom bloku, uključujući objašnjenja pre i posle SQL-a. Ne uklanjaj sam `-- @block` marker.

Prvi `-- @block` u ovim skriptama nalazi se na prvom redu kako tekst zaglavlja ne bi postao zaseban komentarski blok. Svaki blok koji pokrećeš treba da sadrži SQL. Tekstualne vežbe i komentarisane primere očekivanih grešaka ostavi kao obične komentare, bez zasebnog `-- @block`.

U [02_querying_data_from_all_columns_in_a_table.sql](./sql/02_retriving_data_and_manipulating_data/02_querying_data_from_all_columns_in_a_table.sql) objašnjenja su sačuvana kao komentari u skripti. Upit `SELECT * FROM albums;` i dalje vraća sve redove; nemoj mu dodavati `LIMIT` kao zaobilazno rešenje.

Ovaj raspored blokova primenjen je na [00_intro](./sql/00_intro/), [02_retriving_data_and_manipulating_data](./sql/02_retriving_data_and_manipulating_data/) i [03_creating_database_tables_updating_data_deleting_records](./sql/03_creating_database_tables_updating_data_deleting_records/). CodeLens koristi trenutno aktivnu konekciju. Pre pokretanja oblasti 00 ili 03 proveri ograničenja baze iz odeljka „Rad na SQL vežbama“: vežbe koje prave ili menjaju tabele/podatke pokreći samo u odgovarajućoj svežoj probnoj ili memorijskoj bazi, nikada na Chinook ili aplikacionoj bazi.

## Rad na SQLite CLI vežbama

Fajlovi u `cli/` služe za beleženje komandi koje počinju tačkom, kao što su `.tables`, `.schema`, `.mode` i `.dump`. To su komande SQLite alata, a ne SQL naredbe; pokreći ih u SQLite CLI-ju, ne kao obične SQL upite u editoru.

Pregled svake skripte i odgovarajuće konekcije nalazi se u [CLI README-u](./cli/README.md). Možeš ih izvršavati pojedinačno ili učitati tekstualni fajl iz CLI-ja pomoću `.read`, na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/02_some_commonly_used_sqlite3_commands.txt
```

Za vežbe iz oblasti 03, [04_sqlite_schema_and_drop_table.txt](./cli/04_sqlite_schema_and_drop_table.txt) koristi `.tables` i `.schema` za pregled DDL-a, zatim demonstrira `DROP TABLE` unutar transakcije i vraćanje šeme sa `ROLLBACK`. Pokreni je iz nove `sqlite3 :memory:` konekcije.

`01_what_is_sqlite3_tool.txt` i `02_some_commonly_used_sqlite3_commands.txt` sadrže bezbedne provere nad Chinook kopijom; druga skripta uključuje i uspešan upit bez rezultata. \

U CLI-ju 3.54.1 interaktivna kombinacija `.headers on` i praznog CSV rezultata ne prikazuje zaglavlje; teorijska lekcija pokazuje `-header` kao alternativu kada je zaglavlje potrebno.

`03_sqlite_dump_command.txt` proverava bazu, a granični slučaj prazne tabele demonstrira se u odvojenoj memorijskoj sesiji.

Beleške u `cli/` služe za vežbe komandnog alata. Rešenja redovnih SQL vežbi čuvaj u odgovarajućim `.sql` fajlovima u `playground/sql/`; možeš ih pokrenuti pojedinačno na promptu ili učitati pomoću `.read`.

Vežbe koje izvoze fajlove (na primer CSV ili SQL dump) pokreći iz root-a repozitorijuma i čuvaj rezultate u `playground/`. Pre nego što ih dodaš u Git, proveri da ne sadrže nepotrebne ili osetljive podatke.

---

## Napomene

- Uvek proveri da li su fajlovi koje učitavaš u CLI validni i da ne sadrže osetljive podatke.
- Koristi `.read` za učitavanje skripti kako bi se izbegle greške pri ručnom kucanju komandi.
- Za SQL vežbe koristi odvojene `.sql` fajlove i pokreći ih u odgovarajućim sesijama SQLite CLI-ja.

- Kada izvoziš rezultate u fajlove, uvek proveri putanje i sadržaj kako bi izbegao prepisivanje važnih podataka ili curenje osetljivih informacija.

- Redovno proveravaj verziju SQLite CLI-ja koju koristiš, jer se ponašanje komandi i podrška za određene opcije može razlikovati između verzija.

- Uvek testiraj svoje skripte u čistoj sesiji kako bi izbegao neželjene posledice prethodnih komandi ili promena u bazi.
- Prati dobre prakse verzionisanja i čuvanja rezervnih kopija važnih podataka pre izvođenja destruktivnih operacija kao što su `DROP TABLE` ili `DELETE`.

---
