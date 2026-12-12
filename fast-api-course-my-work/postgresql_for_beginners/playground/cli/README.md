# PostgreSQL CLI — vežbe i beleške

Ovaj folder sadrži primere za PostgreSQL klijente i terminalske alate. `.txt` fajlovi mogu da kombinuju `psql` meta-komande, koje počinju znakom `\`, i SQL naredbe; zato ih pokreći kroz `psql`, a ne kao Bash skripte ili SQLTools upite. `.sh` fajlovi su Bash skripte za tokove koji koriste spoljašnje alate kao što su `pg_dump` i `pg_restore`; njih pokreći iz terminala. Čiste SQL vežbe ostaju u [PostgreSQL `sql` folderu](../../sql/README.md).

Za pregled `psql` komandi i SQL obrazaca kroz ceo kurs pogledaj [junior](../../00_intro/postgresql_cheatsheet_junior.md) i [senior cheatsheet](../../00_intro/postgresql_cheatsheet_senior.md). PostgreSQL meta-komande pripadaju `psql` klijentu i nisu SQL.

## Pregled vežbi

| Fajl                                                                                                   | Tema                                                                               | Baza i bezbednost                                                      |
| ------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| [01_postgresql_client_and_server.txt](./01_postgresql_client_and_server.txt)                           | Prva lekcija: psql klijent, konekcija i verzija servera                            | `sql_learning`, port `5433`; samo provere za čitanje                   |
| [02_postgresql_cluster_database_schema_roles.txt](./02_postgresql_cluster_database_schema_roles.txt)   | Druga lekcija: pregled baza, šema, rola i tabela u klasteru                        | `sql_learning`, port `5433`; samo provere za čitanje                   |
| [03_psql_connection_check.txt](./03_psql_connection_check.txt)                                         | Treća lekcija: provera endpoint-a, porta i Unix socket konekcije                   | `sql_learning`, port `5433`; samo provere za čitanje                   |
| [04_switch_databases_with_psql.txt](./04_switch_databases_with_psql.txt)                               | Četvrta lekcija: prelazak između baza pomoću `\connect`                            | `sql_learning` i Chinook; samo `SELECT`                                |
| [05_what_is_psql_tool.txt](./05_what_is_psql_tool.txt)                                                 | Oblast 01, lekcija 01: psql meta-komande i SQL provere                             | `sql_learning`, port `5433`; samo provere za čitanje                   |
| [06_common_psql_meta_commands.txt](./06_common_psql_meta_commands.txt)                                 | Oblast 01, lekcija 02: pregled objekata i formati izlaza                           | Chinook, port `5433`; read-only, CSV ide na STDOUT                     |
| [07_brightwater_connection_check.txt](./07_brightwater_connection_check.txt)                           | Oblast 07, lekcija 04: provera aktivne Brightwater konekcije                       | Brightwater, port `5433`; samo `\conninfo`                             |
| [08_brightwater_schema_tour.txt](./08_brightwater_schema_tour.txt)                                     | Oblast 07, lekcija 05: pregled Brightwater tabela i strukture                      | Brightwater, port `5433`; samo meta-komande                            |
| [09_postgresql_export_csv_and_json.txt](./09_postgresql_export_csv_and_json.txt)                       | Oblast 12, lekcija 01: CSV `\copy` i JSON izlaz preko `\o`                         | Brightwater, port `5433`; baza read-only, fajlovi lokalni              |
| [10_postgresql_import_csv_staging.txt](./10_postgresql_import_csv_staging.txt)                         | Oblast 12, lekcija 01: CSV `HEADER MATCH` i validacija staging-a                   | `sql_learning`, port `5433`; `TEMP`, `ROLLBACK`                        |
| [11_postgresql_weekly_report.txt](./11_postgresql_weekly_report.txt)                                   | Oblast 12, lekcija 02: tri sedmična CSV izveštaja                                  | Brightwater, port `5433`; read-only transakcija                        |
| [12_postgresql_discontinued_products.txt](./12_postgresql_discontinued_products.txt)                   | Oblast 12, lekcija 02: CSV spisak obustavljenih proizvoda                          | Brightwater, port `5433`; read-only transakcija                        |
| [run_brightwater_reports.sh](./run_brightwater_reports.sh)                                             | Oblast 12, lekcija 02: runner za sva četiri CSV izveštaja                          | `psql`; izlaz u novi lokalni UTC direktorijum                          |
| [13_postgresql_create_brightwater_backup.sh](./13_postgresql_create_brightwater_backup.sh)             | Oblast 12, lekcija 03: custom arhiva, plain SQL i checksum                         | Brightwater, port `5433`; izvor se samo čita                           |
| [14_postgresql_restore_brightwater_backup.sh](./14_postgresql_restore_brightwater_backup.sh)           | Oblast 12, lekcija 03: restore custom ili plain formata                            | Samo nova `brightwater_restore_...` baza; bez automatskog brisanja     |
| [15_postgresql_health_checks.sh](./15_postgresql_health_checks.sh)                                     | Oblast 12, lekcija 04: `pg_isready` i read-only SQL dijagnostika                   | Brightwater, port `5433`; bez instaliranja ekstenzija                  |
| [16_postgresql_maintenance.sh](./16_postgresql_maintenance.sh)                                         | Oblast 12, lekcija 05: read-only statistika i `VACUUM`/`ANALYZE` demo              | Brightwater read-only; `TEMP` demo u `sql_learning`, port `5433`       |
| [17_postgresql_migrations.sh](./17_postgresql_migrations.sh)                                           | Oblast 12, lekcija 06: SQL migracije i Alembic revizije                            | `sql_learning`, port `5433`; `TEMP` i transakcija koja se vraća        |
| [18_postgresql_settings_locking_security.sh](./18_postgresql_settings_locking_security.sh)             | Oblast 12, lekcija 07: podešavanja, privilegije i lock timeout                     | Brightwater read-only; advisory lock samo u `sql_learning`, `5433`     |
| [19_postgresql_for_developers.sh](./19_postgresql_for_developers.sh)                                   | Oblast 12, lekcija 08: parametri, batch, FK i `RETURNING`                          | Brightwater read-only; `TEMP` demo u `sql_learning`, port `5433`       |
| [20_postgresql_work_across_multiple_databases.txt](./20_postgresql_work_across_multiple_databases.txt) | Oblast 12, lekcija 09: `psql \connect` i read-only SQL kroz dve baze               | Brightwater i Chinook, port `5433`                                     |
| [20_postgresql_work_across_multiple_databases.sh](./20_postgresql_work_across_multiple_databases.sh)   | Oblast 12, lekcija 09: runner za psql i SQLAlchemy vežbe                           | Dve read-only baze; `TEMP` staging u `sql_learning`                    |
| [21_postgresql_data_cleaning.txt](./21_postgresql_data_cleaning.txt)                                   | Oblast 12, lekcija 10: CSV `\copy`, Brightwater email snapshot i cleaning pipeline | Brightwater read-only; samo `TEMP` tabele u `sql_learning`, `ROLLBACK` |
| [22_postgresql_brightwater_loyalty_capstone.txt](./22_postgresql_brightwater_loyalty_capstone.txt)     | Oblast 13, lekcija 01: loyalty analiza i primena view-a                            | Samo restore kopija `brightwater_restore_capstone_13_01`, port `5433`  |
| [Lekcija 03: dump i restore](../../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md)       | Oblast 01, lekcija 03: `pg_dump`/`pg_restore`                                      | Chinook izvor za čitanje; restore samo u novu bazu                     |

Lekcija 03 sadrži Bash komande za `pg_dump`, `pg_restore` i `createdb`, a lekcija 06 oblasti 07 objašnjava ručni `createdb`/`dropdb` ciklus nad izolovanom bazom. To su zasebni PostgreSQL klijentski alati, a ne `psql` meta-komande; izvršavaju se u terminalu tačno po koracima u teorijskoj lekciji, ne učitavaju se sa `\i` i ne pokreću se kroz SQLTools. `dropdb` se koristi samo nad novom probnom bazom čije ime si proverio; nikada ne nad Brightwater, Chinook ili bazom aplikacije. PostgreSQL CLI komande neće biti kopije SQLite dot-komandi: `\dt` i `\d` pripadaju `psql`-u, dok su `.tables` i `.schema` specifične za SQLite CLI. Oblast 10 ne zahteva zasebne `.txt` CLI fajlove: njene vežbe su SQL i SQLAlchemy, a DDL/DML se pokreće nad izolovanom bazom `sql_learning` na portu `5433` ili namenskom probnom bazom.

Oblast 11 ne zahteva posebne `.txt` fajlove: njene funkcije, `CREATE INDEX` i `EXPLAIN` su običan SQL. `psql` može izvršiti postojeću SQL skriptu, ali nijedan cilj lekcije ne zahteva posebnu `psql` meta-komandu; `\timing` je opcioni alat za merenje, ne obavezni nastavni sadržaj. DDL primere oblasti 11 pokreći samo nad `sql_learning` ili drugom namenskom probnom bazom, nikada nad Brightwater-om.

Lekcija 01 oblasti 12 ima zasebne [CSV/JSON izvozne](./09_postgresql_export_csv_and_json.txt) i [CSV staging uvozne](./10_postgresql_import_csv_staging.txt) vežbe. Izvoz se povezuje sa `brightwater_postgresql_practice`; uvoz se povezuje sa `sql_learning`, stvara samo privremenu tabelu i završava `ROLLBACK`-om. Izlazni fajlovi se upisuju u ignorisanu fasciklu `postgresql_for_beginners/playground/exports/12_01_cli/`. Pre prvog izvoza napravi nov direktorijum; `\copy TO` i `\o` mogu da zamene postojeći fajl.

Lekcija 02 pokreće tri sedmična izveštaja i poseban pregled obustavljenih proizvoda kroz read-only transakcije. Iz korena repozitorijuma pozovi [Bash runner](./run_brightwater_reports.sh); on bira Brightwater na portu `5433`, pravi novi UTC direktorijum i tek posle uspeha dodaje `COMPLETE`. CSV fajlovi se čuvaju pod `postgresql_for_beginners/playground/exports/12_02_cli/`, što je ignorisana fascikla. Za ručno pokretanje `.txt` fajlova koristi `psql` sa `-v "output_dir=/putanja/do/novog/foldera"`; folder mora postojati i biti prazan jer `\o` prepisuje postojeće fajlove.

Lekcija 03 koristi terminalske alate, a ne `psql` meta-komande: [backup skripta](./13_postgresql_create_brightwater_backup.sh) pravi custom arhivu i plain SQL iz istog snapshot-a, proverava arhivu i checksum i piše izlaze u ignorisani `playground/backups/12_03/`. [Restore skripta](./14_postgresql_restore_brightwater_backup.sh) zahteva format, putanju fajla i novo ime baze sa prefiksom `brightwater_restore_`; nikada ne briše postojeću bazu. Za rad nad podacima koristi isključivo sopstveni dump i proveri odredište pre restore-a. Nema `.txt` fajla za ove komande jer `pg_dump`, `pg_restore` i `createdb` nisu `psql` komande.

Lekcija 04 pokreće [health runner](./15_postgresql_health_checks.sh), koji prvo proverava endpoint sa `pg_isready`, zatim potvrđuje Brightwater bazu, port i PostgreSQL verziju, pa čita [read-only SQL dijagnostiku](../../sql/12_postgresql_administration_UPDATED/04_health_checks.sql) u `REPEATABLE READ READ ONLY` transakciji. `pg_amcheck` je dodatni alat za bazu u kojoj je `amcheck` prethodno odobren i instaliran; runner ga ne instalira niti pokreće nad Brightwater-om. FK demonstracija je odvojeni ceo SQL fajl za `sql_learning`, sa privremenim tabelama i završnim `ROLLBACK`-om, ne `psql` `.txt` skripta.

Lekcija 05 koristi [maintenance runner](./16_postgresql_maintenance.sh). On proverava oba cilja, pokreće [read-only pregled](../../sql/12_postgresql_administration_UPDATED/05_maintenance.sql) nad Brightwater-om u `REPEATABLE READ READ ONLY` transakciji, a zatim izvršava [TEMP demonstraciju](../../sql/12_postgresql_administration_UPDATED/05_maintenance_temp_demo.sql) nad `sql_learning`. Druga SQL skripta mora se izvršiti kroz običan `psql -f`, bez `--single-transaction`, jer `VACUUM` ne može da se pokrene unutar transakcionog bloka. Ako se demo prekine, zatvaranje konekcije uklanja privremenu tabelu.

Lekcija 06 koristi [migracioni runner](./17_postgresql_migrations.sh), koji potvrđuje `sql_learning`, PostgreSQL 19 i port `5433`, pokreće [SQL demo](../../sql/12_postgresql_administration_UPDATED/06_migrations_demo.sql) nad privremenim tabelama, pa [Alembic/SQLAlchemy demo](../../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/06_migrations.py). Alembic primer primenjuje dve verzionisane revizije u izolovanoj šemi unutar spoljašnje transakcije i eksplicitno je vraća; runner ne povezuje se sa Brightwater-om i ne koristi produkcionu migracionu konfiguraciju.

Lekcija 07 koristi [settings/security runner](./18_postgresql_settings_locking_security.sh). Runner proverava PostgreSQL 19, port `5433` i obe ciljne baze; Brightwater SQL pokreće u `REPEATABLE READ READ ONLY` transakciji, a `SET LOCAL` demo i dve transaction advisory lock konekcije rade samo u `sql_learning`. Nijedan primer ne menja trajne tabele, privilegije ili serversku konfiguraciju. Ne postoji poseban `.txt` fajl jer lekcija ne zahteva `psql` meta-komande.

Lekcija 08 koristi [developer runner](./19_postgresql_for_developers.sh), koji pokreće server-side `PREPARE` upite nad Brightwater-om u read-only transakciji, a zatim SQLAlchemy parametarske, batch, `RETURNING` i FK primere u `sql_learning`. Scratch kod koristi samo privremene tabele i eksplicitni `ROLLBACK`; zaseban `.txt` CLI fajl nije potreban jer lekcija ne koristi `psql` meta-komande.

Lekcija 09 koristi [psql primer](./20_postgresql_work_across_multiple_databases.txt) zato što je `\connect` klijentska meta-komanda, i [runner](./20_postgresql_work_across_multiple_databases.sh) za preflight i objedinjeni tok. Iz korena repozitorijuma možeš pokrenuti:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/20_postgresql_work_across_multiple_databases.sh
```

`psql` primer čita postojeće Brightwater i Chinook baze odvojenim konekcijama; Python staging piše samo u `TEMP` tabelu `sql_learning` i završava `ROLLBACK`-om. Runner ne instalira `postgres_fdw`, ne kreira bazu i ne menja trajne redove.

Lekcija 10 koristi [psql staging skriptu](./21_postgresql_data_cleaning.txt), koja iz read-only Brightwater sesije prenosi normalizovan email snapshot u psql promenljivu, zatim se povezuje na `sql_learning`, uvozi [kursni CSV](../../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_signups.csv) preko `\copy` i pokreće SQL cleaning blokove. Pokreni ceo fajl iz korena repozitorijuma jednom `psql -f` komandom; nije potreban zaseban `.sh` runner. CSV redovi, snapshot i pregled `READY` ostaju u `TEMP` tabelama, a skripta ih poništava `ROLLBACK`-om. Ako se fajl učitava interaktivno i izvršavanje se prekine pre rollback-a, vrati transakciju sa `ROLLBACK;`.

Lekcija 13/01 koristi [psql ulazni fajl](./22_postgresql_brightwater_loyalty_capstone.txt) da se poveže na zasebnu restore kopiju i pokrene [SQL blokove](../../sql/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.sql) u jednoj transakciji. Pripremi kopiju postojećim [backup](./13_postgresql_create_brightwater_backup.sh) i [restore](./14_postgresql_restore_brightwater_backup.sh) alatima oblasti 12, koristeći cilj `brightwater_restore_capstone_13_01`; nije potrebna nova `.sh` skripta. Izvor `brightwater_postgresql_practice` ostaje nepromenjen, a restore alat nikada ne prepisuje niti briše postojeću bazu.

Lekcija 13/02 koristi [psql ulazni fajl](./23_postgresql_brightwater_healthy_handover.txt) da proveri i migrira svežu `brightwater_restore_handover_13_02` kopiju kroz imenovane [SQL blokove](../../sql/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.sql), [migraciju 13_02_001](../../sql/13_capstone_and_wrap_up_UPDATED/migrations/1302_0001_add_customer_new_tier.sql) i završnu [verifikaciju](../../sql/13_capstone_and_wrap_up_UPDATED/03_postgresql_handover_verification.sql). Postojeći backup alat oblasti 12 čita samo izvornu Brightwater bazu, pa [capstone backup runner](./24_postgresql_create_capstone_handover_backup.sh) pravi proverenu, jedinstvenu custom arhivu pre i posle migracije iz izolovanog cilja; restore test i dalje koristi postojeći [restore alat](./14_postgresql_restore_brightwater_backup.sh) i novu bazu sa prefiksom `brightwater_restore_`. SQLAlchemy primer je alternativa psql toku, ne drugi uzastopni način primene iste migracije. Nijedan runner ne briše postojeće baze ili backup direktorijume.

## Pokretanje

Sve putanje u primeru pretpostavljaju da je trenutni direktorijum koren repozitorijuma. Najpre u terminalu proveri verziju `psql` klijenta i poveži se sa bazom `sql_learning` na PostgreSQL 19 portu `5433`:

```bash
psql --version
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

U `psql` promptu pokreni vežbu:

```text
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/01_postgresql_client_and_server.txt
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/02_postgresql_cluster_database_schema_roles.txt
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/03_psql_connection_check.txt
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/04_switch_databases_with_psql.txt
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
```

Vežba 06 radi nad `chinook_postgresql_practice`. U `psql`-u koji je povezan na port `5433` prvo izaberi tu bazu, pa učitaj fajl:

```text
\connect chinook_postgresql_practice
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/06_common_psql_meta_commands.txt
\connect sql_learning
```

Vežba 07 se povezuje direktno sa već pripremljenom Brightwater bazom; pokreni je iz korena repozitorijuma da bi se izričito izabrao pravi klaster i baza:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/07_brightwater_connection_check.txt \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/07_postgresql_course_updates_intro/04_connecting_to_brightwater_database.sql
```

Vežba 08 pregledava Brightwater šemu. Pokreni je uz prateće SQL upite na istoj eksplicitno izabranoj bazi:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/08_brightwater_schema_tour.txt \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/07_postgresql_course_updates_intro/05_brightwater_schema_tour.sql
```

Vežbe 01–06 možeš pokrenuti i direktno iz terminala:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/01_postgresql_client_and_server.txt
psql -X -h /var/run/postgresql -p 5433 -d sql_learning -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/02_postgresql_cluster_database_schema_roles.txt
psql -X -h /var/run/postgresql -p 5433 -d sql_learning -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/03_psql_connection_check.txt
psql -X -h /var/run/postgresql -p 5433 -d sql_learning -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/04_switch_databases_with_psql.txt
psql -X -h /var/run/postgresql -p 5433 -d sql_learning -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
psql -X -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice -v ON_ERROR_STOP=1 -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/06_common_psql_meta_commands.txt
```

Vežbe 01–06 izvršavaju samo pregledne `psql` meta-komande (`\conninfo`, `\l`, `\dn`, `\du`, `\dt`, `\d`) i SQL upite za čitanje; ne menjaju šemu ni podatke. Vežba 06 šalje CSV rezultat na `STDOUT`, ne upisuje lokalni fajl. Vežba 07 prikazuje endpoint pomoću `\conninfo`, a povezana SQL provera čita samo kontekst konekcije. Vežba 08 koristi samo `\dt`, `\d` i `\d+` za pregled Brightwater šeme; njen prateći SQL fajl čita metapodatke i redove proizvoda. U lekciji 02 je `\dt` naveden kao opcioni test, jer `psql` može prikazati poruku o nepoklapanju kada nema odgovarajućih tabela. Lekcija 03 pravi dump na lokalnom računaru i kreira zasebnu ciljnu bazu za restore; pažljivo proveri ime cilja i nikada ne koristi postojeću kursnu ili aplikacionu bazu. Ne menjaj port i bazu u komandi bez provere da ciljaš odgovarajuću lokalnu instancu. U ovom okruženju port `5433` je PostgreSQL 19, dok je port `5432` odvojena PostgreSQL 16 instanca.

Za vežbe 09–10 napravi novu, praznu izlaznu fasciklu, a zatim pokreni fajlove u odvojenim konekcijama:

```bash
mkdir -p fast-api-course-my-work/postgresql_for_beginners/playground/exports
mkdir fast-api-course-my-work/postgresql_for_beginners/playground/exports/12_01_cli

psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/09_postgresql_export_csv_and_json.txt

psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/10_postgresql_import_csv_staging.txt
```

Komanda `mkdir` za završnu fasciklu namerno ne koristi `-p`: ako direktorijum već postoji, odaberi drugo novo ime ili proveri postojeće fajlove pre pokretanja, jer izvoz može da ih prepiše. Uvoz mora da se izvrši kao ceo fajl u jednoj `psql` sesiji zbog privremene tabele i transakcije. Ako pokrećeš uvoz interaktivno sa `\i` i dođe do greške pre završnog `ROLLBACK`, izvrši `ROLLBACK;` pre nastavka rada.

Vežbu 12/02 pokreni iz korena repozitorijuma; runner bezbedno kreira izlaznu fasciklu i poziva oba `psql` fajla:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/run_brightwater_reports.sh
```

## Razlika između `psql` komandi i SQL-a

`psql` meta-komande kao `\conninfo` izvršava sam klijentski program i ne završavaju se tačka-zarezom. SQL naredbe kao `SELECT version();` i `SHOW server_version;` šalju se PostgreSQL serveru i završavaju se tačka-zarezom. Komanda `psql --version` pokreće se u terminalu, ne unutar `psql` prompta.
