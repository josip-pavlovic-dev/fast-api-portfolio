# SQLite CLI — vežbe i beleške

Ovaj folder sadrži skripte za **SQLite komandni alat** `sqlite3`. One prate teoriju i dopunjuju [SQL playground](../README.md): pored SQL upita sadrže i CLI dot-komande poput `.tables`, `.schema` i `.read`. Nastavak `.txt` ne znači da je fajl namenjen Bash-u ili Python-u.

Za pregled SQLite komandi i obrazaca kroz ceo kurs pogledaj [junior](../../00_intro/sqlite_cheatsheet_junior.md) i [senior cheatsheet](../../00_intro/sqlite_cheatsheet_senior.md). CLI dot-komande se pokreću kroz `sqlite3`, dok se SQL upiti izvršavaju nad izabranom konekcijom.

## Pregled vežbi

| Fajl                                                                                       | Tema i veza sa lekcijom                                                                                                                                          | Gde se pokreće                       |
| ------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------ |
| [01_what_is_sqlite3_tool.txt](./01_what_is_sqlite3_tool.txt)                               | [`sqlite3` alat](../../01_some_basic_sql_commands/01_what_is_sqlite3_tool.md), pregled baze i `PRAGMA`                                                           | Chinook radna kopija, read-only      |
| [02_some_commonly_used_sqlite3_commands.txt](./02_some_commonly_used_sqlite3_commands.txt) | [Česte CLI komande](../../01_some_basic_sql_commands/02_some_commonly_used_sqlite3_commands.md), formatiranje i prazan rezultat                                  | Chinook radna kopija, read-only      |
| [03_sqlite_dump_command.txt](./03_sqlite_dump_command.txt)                                 | [`.dump` i provera baze](../../01_some_basic_sql_commands/03_sqlite_dump_command.md); stvarni dump radi se odvojeno prema lekciji                                | Chinook radna kopija, read-only      |
| [04_sqlite_schema_and_drop_table.txt](./04_sqlite_schema_and_drop_table.txt)               | Pregled šeme i `DROP TABLE`/`ROLLBACK` za [oblast 03](../../03_creating_database_tables_updating_data_deleting_records/README.md)                                | Nova, prazna `:memory:` konekcija    |
| [05_brightwater_cli_setup_and_tour.txt](./05_brightwater_cli_setup_and_tour.txt)           | [Otvaranje](../../07_course_updates_intro/03_set_up_sqlite.md) i [pregled Brightwater-a](../../07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md)      | Brightwater radna kopija, read-only  |
| [06_create_delete_in_memory_database.txt](./06_create_delete_in_memory_database.txt)       | [Kreiranje i brisanje baze](../../07_course_updates_intro/06_create_and_delete_database.md), tabela i transakcija                                                | Nova, prazna `:memory:` konekcija    |
| [07_export_CSV_and_JSON.txt](./07_export_CSV_and_JSON.txt)                                 | [Lekcija 12/01](../../12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md), `.headers`, `.mode`, `.once` i CSV/JSON izvoz | Brightwater radna kopija, read-only  |
| [08_import_CSV_staging_in_memory.txt](./08_import_CSV_staging_in_memory.txt)               | [Lekcija 12/01](../../12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md), `.import --csv`, header i staging tabela      | Nova, prazna `:memory:` konekcija    |
| [09_weekly_report.txt](./09_weekly_report.txt)                                             | [Lekcija 12/02](../../12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md), weekly sales report i `.bail on`           | Brightwater radna kopija, read-only  |
| [10_stock_check.txt](./10_stock_check.txt)                                                 | [Lekcija 12/02](../../12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md), export discontinued proizvoda              | Brightwater radna kopija, read-only  |
| [11_create_backups.txt](./11_create_backups.txt)                                           | [Lekcija 12/03](../../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md), `.backup`, `VACUUM INTO` i `.dump`                             | Brightwater radna kopija, read-only  |
| [12_restore_binary_backup.txt](./12_restore_binary_backup.txt)                             | [Lekcija 12/03](../../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md), `.restore` binary backup-a                                     | Nova restore baza                    |
| [13_restore_from_dump.txt](./13_restore_from_dump.txt)                                     | [Lekcija 12/03](../../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md), `.read` SQL dump-a i integrity provere                         | Nova restore baza                    |
| [14_health_checks.txt](./14_health_checks.txt)                                             | [Lekcija 12/04](../../12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md), quick/integrity i foreign-key checks                      | Brightwater radna kopija, read-only  |
| [15_recover_damaged.txt](./15_recover_damaged.txt)                                         | [Lekcija 12/04](../../12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md), recover i provera nove oštećene kopije                    | Nova recovered baza                  |
| [16_maintenance.txt](./16_maintenance.txt)                                                 | [Lekcija 12/05](../../12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md), DELETE, page/freelist measures, VACUUM i ANALYZE                       | Nova maintenance baza                |
| [17_migrations.txt](./17_migrations.txt)                                                   | [Lekcija 12/06](../../12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md), gift_cards rebuild, user_version i guard                                | Nova migration baza                  |
| [18_settings_locking_security.txt](./18_settings_locking_security.txt)                     | [Lekcija 12/07](../../12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md), busy_timeout, WAL, locking i security                | Brightwater probna baza              |
| [19_SQLite_for_developers.txt](./19_SQLite_for_developers.txt)                             | [Lekcija 12/08](../../12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md), named parameter, batch i RETURNING                           | Brightwater probna/memorijska baza   |
| [20_work_across_multiple_databases.txt](./20_work_across_multiple_databases.txt)           | [Lekcija 12/09](../../12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md), ATTACH, UNION, JOIN i archive                       | Main + archive read-only             |
| [21_data_cleaning.txt](./21_data_cleaning.txt)                                             | [Lekcija 12/10](../../12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md), CSV staging, validacija i deduplikacija                              | Brightwater read-only + TEMP staging |
| [22_brightwater_loyalty_capstone.txt](./22_brightwater_loyalty_capstone.txt)               | [Lekcija 13/01](../../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md), ranking, tierovi i loyalty view                     | Brightwater capstone radna kopija    |
| [23_brightwater_healthy_handover.txt](./23_brightwater_healthy_handover.txt)               | [Lekcija 13/02](../../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md), backup, index, migration i restore                    | Brightwater handover radna kopija    |

Skripte 04–06 sadrže i `.read` komande za odgovarajuće SQL fajlove. Skripte 04 i 06 kreiraju tabele i podatke u otvorenoj konekciji: **ne pokreći ih nad postojećom bazom**, čak ni nad `sandbox.db`. One ne otvaraju memorijsku bazu same; najpre je otvori kako je opisano ispod.

---

## Kako pokrenuti skriptu

Sve komande pretpostavljaju da si u **korenu repozitorijuma**. Najpre u Bash terminalu otvori Chinook radnu kopiju samo za čitanje:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U SQLite promptu proveri `.databases`, a zatim učitaj, na primer, prvi fajl:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/01_what_is_sqlite3_tool.txt
```

Za skriptu 05 umesto toga otvori Brightwater:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Za skriptu 04 ili 06 pokreni **novu** CLI sesiju u memoriji:

```bash
sqlite3 :memory:
```

Zatim u njenom SQLite promptu učitaj željeni fajl:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/06_create_delete_in_memory_database.txt
```

Za CSV i JSON izvoz lekcije 12/01 otvori Brightwater read-only i učitaj skriptu 07:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/07_export_CSV_and_JSON.txt
```

Za CSV uvoz i staging lekcije 12/01 otvori potpuno odvojenu memorijsku sesiju i učitaj skriptu 08:

```bash
sqlite3 :memory:
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/08_import_CSV_staging_in_memory.txt
```

Za weekly report i stock check lekcije 12/02 otvori Brightwater u read-only režimu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim učitaj jednu od skripti:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt
```

Isti report možeš pokrenuti bez interaktivnog prompta iz root-a:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt"
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt"
```

Za lekciju 12/03 prvo napravi backup folder i otvori Brightwater read-only:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim učitaj:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/11_create_backups.txt
```

Za binary restore otvori potpuno novu bazu:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_backup.db
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/12_restore_binary_backup.txt
```

Za dump restore otvori drugu novu bazu:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_dump.db
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/13_restore_from_dump.txt
```

Za lekciju 12/05 napravi maintenance folder i probnu kopiju iz originalne Brightwater baze:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
```

U read-only promptu napravi probnu kopiju i otvori je:

```sql
.backup fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
.open fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/16_maintenance.txt
```

Skripta 16 meri `page_count`, `freelist_count` i veličinu, pa briše stare redove i stavke u probnoj kopiji, pokreće `VACUUM`, `ANALYZE` i `PRAGMA optimize`. Ne pokreći je nad originalnom ili radnom Brightwater bazom.

Za lekciju 12/06 napravi odvojenu probnu migration bazu:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_migration.db
```

Zatim učitaj setup i dve migracije:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_setup.sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql
```

Migration 001 zahteva početnu verziju 0 i postavlja verziju 1. Migration 002 zahteva verziju 1 i postavlja verziju 2. Ponovljena migration skripta mora da padne preko temp guard `CHECK` uslova.

Za lekciju 12/06 koristi novu probnu migration bazu:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_migration.db
```

Zatim učitaj:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_setup.sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql
```

Migration 001 zahteva `PRAGMA user_version=0`, a Migration 002 zahteva `PRAGMA user_version=1`. Ponovljena migracija mora da padne guard CHECK greškom.

Za lekciju 12/07 koristi probnu settings kopiju ili memorijsku bazu:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/settings/12_07
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/settings/12_07/brightwater_settings.db
```

Učitaj settings skriptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/18_settings_locking_security.txt
```

Za lekciju 12/08 koristi read-only Brightwater kopiju za parameter i injection provere:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim učitaj:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/19_SQLite_for_developers.txt
```

Batch i RETURNING deo se ponavlja u novoj memorijskoj sesiji:

```bash
sqlite3 :memory:
```

Za skriptu 04 zameni putanju odgovarajućim imenom iz tabele. `.read` izvršava **ceo fajl u trenutno otvorenoj konekciji**, uključujući eventualne ugnježdene `.read` komande; putanje u ovim primerima su relativne prema radnom direktorijumu CLI procesa. Pregledaj sadržaj i proveri konekciju pre pokretanja. Izađi iz CLI-ja sa `.quit`; zatvaranjem memorijske konekcije nestaju njeni podaci.

---

## Bezbednost i razlike među komandama

- Dot-komande pripadaju SQLite CLI-ju i ne završavaju se tačka-zarezom; SQL naredbe poput `SELECT` i `PRAGMA` završavaju se sa `;`.

- `-readonly` odbija upis u glavnu otvorenu bazu, ali `.output` i `.once` mogu pisati u zaseban fajl. Proveri odredište pre izvoza i ne prepisuj postojeći fajl.

- Primeri sa `CREATE`, `DROP`, `INSERT` ili `ROLLBACK` u skriptama 04 i 06 namenjeni su samo svežoj memorijskoj bazi. `ROLLBACK` ne poništava već potvrđen `COMMIT`.

- Skripta 07 izvozi fajlove iz read-only Brightwater baze i ne sme da uvozi podatke u bazu. Skripta 08 uvozi CSV samo u otvorenu `:memory:` bazu i mora da se pokrene u odvojenoј sesiji.

- Čuvaj referentne i postojeće radne baze; njihove izmene ili zamenu ne radi bez izričitog dogovora. Priprema i namena kopija opisane su u [uputstvu za baze](../databases/README.md).

- CLI i Python mogu koristiti različite verzije SQLite biblioteke. Proveri `SELECT sqlite_version();` u klijentu u kojem radiš.

---
