# PostgreSQL for Beginners

Ovaj folder je praktična `PostgreSQL` staza koja prati oblasti iz [SQLite kursa](../sqlite_for_beginners/README.md), ali jasno izdvaja ponašanje koje je specifično za `PostgreSQL`. Cilj je da prvo prepoznaš prenosive `SQL` koncepte, a zatim ih proveriš nad `PostgreSQL` bazom i naučiš razlike **u tipovima, identifikatorima, funkcijama i alatima.**

---

## Okruženje

Vežbe koriste PostgreSQL 19 klaster na portu `5433`. Postojeći PostgreSQL 16 klaster na portu `5432` ostaje odvojen i netaknut. Navedi port pri povezivanju kako ne bi slučajno radio nad pogrešnim klasterom.

```bash
psql -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice
```

`psql` je klijentski alat; `SELECT version()` prikazuje verziju servera na koji si povezan. Lokalna veza koristi `peer` autentifikaciju.

---

## Oblasti

- [00 — Uvod u PostgreSQL](./00_intro/README.md) — četiri uvodne lekcije o serveru, klasteru, bazama, konekciji i `ATTACH` / `\connect` razlici; uključuje `SQL` i `CLI` provere za čitanje.

- [01 — Osnovne psql komande](./01_some_basic_sql_commands/README.md) — PostgreSQL par SQLite oblasti 01; tri lekcije pokrivaju `psql`, meta-komande i `pg_dump` / `pg_restore`.

- [Brightwater Home baza za PostgreSQL](./brightwater/README.md) — PostgreSQL par Brightwater-a koji se koristi u ažuriranom delu SQLite kursa od oblasti 07 nadalje; sadrži šemu, uvoz podataka, ERD i vodič kroz veze i redosled kreiranja tabela.

- [Chinook baza za PostgreSQL](./chinook/README.md) — zasebna PostgreSQL baza popunjena podacima iz SQLite radne kopije.

- [PostgreSQL SQL vežbe](./sql/README.md) — read-only provere za oblasti 00 i 07, uključujući Brightwater podešavanje, konekciju, pregled šeme i database lifecycle preflight; prvih osam lekcija i završni projekat oblasti 08, svih deset lekcija oblasti 09, uključujući projekat analize prodaje, kao i lekcije 01–04 oblasti 11; oblast 12 ima read-only i izolovane scratch primere, a lekcija 13/01 kreira loyalty view samo u posebnoj Brightwater restore kopiji.

- [PostgreSQL CLI vežbe](./playground/cli/README.md) — `psql` primeri odvojeni od čistih SQL skripti, sa terminalskim uputstvom za dump/restore u oblasti 01.

- [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/README.md) — PostgreSQL par oblasti 02 iz SQLite kursa; obuhvata `SELECT`, `INSERT`, `UPDATE` i `DELETE` operacije nad tabelama i praktične razlike u ponašanju u odnosu na SQLite.

- [03 — Kreiranje tabela, izmena podataka i brisanje zapisa](./03_creating_database_tables_updating_data_deleting_records/README.md) — PostgreSQL par SQLite oblasti 03; teorija i SQL vežbe za svih sedam lekcija su pripremljene. Oblast nema zaseban SQLAlchemy materijal.

- [04 — PostgreSQL operatori](./04_postgresql_operators/README.md) — četiri teorijske i praktične lekcije o `BETWEEN`, `IN`/`NOT IN`, `LIKE`/`ILIKE` i alternativama za SQLite `GLOB`.

- [05 — PostgreSQL spajanje tabela](./05_table_joins/README.md) — četiri lekcije o `LEFT`, `INNER`, `CROSS` i `SELF JOIN`, uz read-only SQL i SQLAlchemy vežbe.

- [06 — PostgreSQL agregatne funkcije](./06_postgresql_aggregate_functions/README.md) — svih devet lekcija, od uvoda i agregatnih funkcija do `GROUP BY` i `HAVING`, pripremljeno je za proveru u paru sa SQLite oblašću 06.

- [07 — Uvod u ažurirani kurs i Brightwater](./07_postgresql_course_updates_intro/README.md) — opšta osnova o bazama, priprema PostgreSQL okruženja, pregled Brightwater šeme i bezbedno upravljanje izolovanom probnom bazom; uključuje SQLAlchemy vežbe.

- [08 — Upiti nad podacima u ažuriranom kursu](./08_querying_data_UPDATED/README.md) — PostgreSQL Brightwater plan; prvih osam lekcija o `SELECT`, filtriranju, operatorima, obradi `NULL`, sortiranju, straničenju, `DISTINCT`, `CASE`, tekstualnim i numeričkim funkcijama, datumima i vremenu, kao i završni projekat izveštaja, imaju teoriju, SQL i SQLAlchemy primere.

- [09 — Spajanja, veze i sumiranje podataka](./09_joining_and_relationships_UPDATED/README.md) — svih deset lekcija o tabelama, ključevima, spojevima, agregatima, grupisanju, podupitima, CTE-jevima i skupovnim operacijama, uključujući završni projekat analize prodaje, imaju teoriju, read-only SQL i SQLAlchemy primere.

- [10 — Kreiranje šeme i izmena podataka](./10_building_and_changing_data_UPDATED/README.md) — svih sedam uparenih lekcija obuhvataju PostgreSQL tipove, tabele, constraint-e, DML, `UPSERT`, izmene šeme, transakcije, poglede i okidače, uz izolovane SQL i SQLAlchemy vežbe.

- [11 — Savremene PostgreSQL mogućnosti](./11_modern_postgresql_UPDATED/README.md) — svih pet lekcija obrađuju prozorske funkcije, `JSON`/`JSONB`, full-text search, indekse i planove upita; lekcije 01–04 imaju read-only SQL i SQLAlchemy primere, a lekcija 05 kombinuje privremenu indeksnu vežbu u `sql_learning` sa read-only Brightwater planovima.

- [12 — Administracija i održavanje PostgreSQL baze](./12_postgresql_administration_UPDATED/README.md) — svih deset lekcija pokriva import/export, automatizaciju, backup/restore, health checks, održavanje, migracije, bezbednost, developer obrasce, rad sa više baza i data cleaning, uz read-only izvore i izolovane demonstracije.

- [13 — Završni projekat i sledeći koraci](./13_capstone_and_wrap_up_UPDATED/README.md) — lekcije 01–02 imaju teoriju, SQL, psql i SQLAlchemy primere u odvojenim restore kopijama; lekcija 02 dodaje proveru zdravlja, indeks, verzionisanu migraciju i restore test, a lekcija 03 zatvara kurs završnim pregledom i planom samostalnog rada.

Glavni PostgreSQL kursni materijali završeni su lekcijom 13/03. Dalja pitanja o PostgreSQL kursu beleže se kao pitanja i detaljni odgovori u [pitanja_i_odgovori_postgresql/](./pitanja_i_odgovori_postgresql/); nove kursne lekcije i prateće vežbe nisu planirane. [Junior i Senior cheatsheet-ovi](./00_intro/README.md#referentni-cheatsheet-ovi-za-ceo-kurs-i-šire) ostaju širi referentni izvori i mogu se dopunjavati proverenim PostgreSQL znanjem izvan kursa.

- [Postkursno učenje — Junior i Senior](./post_course_learning/README.md) — zasebna, dodatna staza izvan završenog kursa, sa odvojenim roadmap-ovima, materijalima i bazama za vežbu.

- [PostgreSQL pitanja i odgovori](./pitanja_i_odgovori_postgresql/) — buduća pitanja o završenom kursu i njihovi detaljni odgovori.

- [SQLAlchemy 2.0 sa PostgreSQL Chinook bazom](./sqlalchemy_postgresql_chinook/README.md) — ORM modeli i Python vežbe koje rade nad PostgreSQL bazom. Fokus je na integraciji sa PostgreSQL specifičnostima i pravilnom mapiranju tipova podataka.

- [SQLAlchemy 2.0 sa PostgreSQL Brightwater bazom](./sqlalchemy_postgresql_brightwater/README.md) — PostgreSQL modeli i Python vežbe za oblasti 07–09, lekcije oblasti 11/01–05, 12/01–02 i 12/04–10, kao i capstone 13/01–02; capstone izmene se rade samo u zasebnim restore kopijama, dok originalni Brightwater ostaje read-only.

U trenutnom planu učenja PostgreSQL je glavni kurs, a SQLite se obrađuje paralelno radi poređenja prenosivog SQL-a i razlika u ponašanju. Za strukturu upita, CTE-jeve, skupovne operacije i opšte razlike između sistema pogledaj i [SQL osnove: od SQLite-a do PostgreSQL-a](../sql_fundamentals_sqlite_to_postgresql/README.md).

---
