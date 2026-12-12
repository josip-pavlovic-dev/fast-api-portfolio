# PostgreSQL SQL vežbe

Ovaj folder sadrži SQL skripte povezane sa lekcijama PostgreSQL kursa. Izvršive skripte oblasti 02, 04, 05 i svih devet lekcija oblasti 06 koriste bazu `chinook_postgresql_practice` na portu `5433` i ne menjaju podatke niti šemu. Skripte svih sedam lekcija u oblasti 03 koriste isključivo privremene tabele. Skripte oblasti 07 su read-only: lekcije 03–05 koriste
`brightwater_postgresql_practice` na portu `5433`, a lekcija 06 proverava privilegije i postojeće baze iz maintenance baze `postgres`. Nijedna od njih ne kreira niti briše bazu. Devet skripti oblasti 08 su read-only Brightwater vežbe za `SELECT`, filtriranje, operatore, obradu `NULL`, sortiranje, straničenje, `CASE`, tekstualne i numeričke funkcije, datume i vreme, kao i završni projekat sa oktobarskim izveštajem prodavnice. Deset read-only Brightwater vežbi oblasti 09 obrađuju pregled ključeva i relacija, spojeve, agregatne funkcije, `GROUP BY`, `HAVING`, `STRING_AGG()`, podupite, CTE-jeve, skupovne operacije i završni projekat analize prodaje.

## Struktura

| Oblast                                                                                                                    | Skripte                                                                                                                                                                                       |
| ------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [00 — Uvod u PostgreSQL](./00_intro/)                                                                                     | Četiri read-only skripte za server, bazu, šeme, role i konekciju.                                                                                                                             |
| [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/)                                       | Devet skripti, po jedna za svaku PostgreSQL lekciju.                                                                                                                                          |
| [03 — Kreiranje tabela, izmena podataka i brisanje zapisa](./03_creating_database_tables_updating_data_deleting_records/) | Sedam izvršivih skripti sa `TEMP TABLE`.                                                                                                                                                      |
| [04 — PostgreSQL operatori](./04_postgresql_operators/)                                                                   | `BETWEEN`, `IN`, `LIKE`/`ILIKE` i PostgreSQL alternative za SQLite `GLOB`.                                                                                                                    |
| [05 — PostgreSQL spajanje tabela](./05_table_joins/)                                                                      | Read-only `LEFT JOIN`, `INNER JOIN`, `CROSS JOIN` i `SELF JOIN` vežbe za Chinook.                                                                                                             |
| [06 — PostgreSQL agregatne funkcije](./06_postgresql_aggregate_functions/)                                                | Read-only uvod, agregatne funkcije, `GROUP BY` i `HAVING` primeri za grupe, filtriranje, `NULL`, `JOIN` i prazne ulaze.                                                                       |
| [07 — Uvod u ažurirani kurs i Brightwater](./07_postgresql_course_updates_intro/)                                         | Četiri read-only skripte: podešavanje, konekcija, pregled šeme i provera uslova za database lifecycle.                                                                                        |
| [08 — Upiti nad podacima u ažuriranom kursu](./08_querying_data_UPDATED/)                                                 | Devet read-only Brightwater skripti: osam lekcija i završni projekat izveštaja prodavnice.                                                                                                    |
| [09 — Spajanja, veze i sumiranje podataka](./09_joining_and_relationships_UPDATED/)                                       | Deset read-only Brightwater vežbi, uključujući završni projekat analize prodaje.                                                                                                              |
| [10 — Kreiranje šeme i izmena podataka](./10_building_and_changing_data_UPDATED/)                                         | Lekcija 01 čita PostgreSQL tipove iz Brightwater-a; lekcije 02–07 koriste privremene objekte u `sql_learning` i uklanjaju ih na kraju.                                                        |
| [11 — Savremene PostgreSQL mogućnosti](./11_modern_postgresql_UPDATED/)                                                   | Lekcije 01–04: read-only prozorski, JSON/JSONB i full-text upiti nad Brightwater-om; lekcija 05: izolovana indeksna vežba sa privremenom tabelom i `ROLLBACK`-om u `sql_learning`.            |
| [12 — Administracija i održavanje](./12_postgresql_administration_UPDATED/)                                               | Lekcija 01: read-only `COPY TO STDOUT`, JSON agregacija i provere parsiranja za Brightwater. CSV import demonstrira se zasebnim `psql \copy` fajlom nad privremenom tabelom u `sql_learning`. |

SQL skripte oblasti 00 su samo za čitanje: **fajlovi 01–03** koriste bazu `sql_learning`, a fajl 04 zahteva bazu `chinook_postgresql_practice`. Oblast 01 je CLI-orijentisana i zato nema SQL skripte: `psql` meta-komande koje počinju znakom `\` nalaze se u [CLI folderu](../playground/cli/README.md), a `pg_dump`, `pg_restore` i `createdb` su zasebni terminalski programi opisani u [lekciji o dump-u i restore-u](../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md). Nijedna od tih komandi nije SQL za SQLTools upitnik.

Skripte iz oblasti 04 imaju uparene [SQLAlchemy 2.0 primere](../sqlalchemy_postgresql_chinook/README.md).
Lekcije `LEFT JOIN`, `INNER JOIN`, `CROSS JOIN` i `SELF JOIN` iz oblasti 05 imaju i [SQLAlchemy 2.0 read-only primere](../sqlalchemy_postgresql_chinook/README.md). Uvodna lekcija, `AVG()`, `COUNT()`, `SUM()`, `MAX()`, `MIN()`, `STRING_AGG()` i `GROUP BY` i `HAVING` iz oblasti 06 imaju SQLAlchemy primere agregata, grupisanja, PostgreSQL tipova, pronalaženja redova koji odgovaraju ekstremnoj vrednosti, uređenih tekstualnih lista, grupnih ključeva, uslova nad grupama, `FILTER`, `NULL`, praznih ulaza i `LEFT JOIN`-a; naredne ORM primere dodavaćemo samo tamo gde su korisni za poređenje. Oblast 03 nema SQLAlchemy materijal. Skripte sa primerima koji menjaju šemu ili podatke pokreći u bazi `sql_learning` na portu `5433`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md), a ne u `chinook_postgresql_practice` ili bazi aplikacije. Vežba za `LIMIT` i `OFFSET` nalazi se u oblasti 08.

Prva lekcija oblasti 09 ima i [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/README.md) koji koristi `inspect()` i postojeće ORM relacije bez izmene šeme ili podataka. Druga lekcija dodaje `INNER JOIN` upite, a treća `LEFT`, `RIGHT` i `FULL OUTER JOIN`; pripadajući SQLAlchemy primeri nalaze se u [README-u Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md). Četvrta lekcija obrađuje samospojeve i kartezijanske proizvode nad Brightwater podacima; SQLAlchemy primer koristi `aliased()` i `true()` za te obrasce. Peta lekcija dodaje `COUNT`, `SUM`, `AVG`, `MIN` i `MAX`, uz proveru `NULL`, PostgreSQL rezultatnih tipova i ponderisanih proseka. Šesta lekcija dopunjuje oblast grupisanjem i filtriranjem grupa pomoću `GROUP BY`/`HAVING`, uz PostgreSQL `STRING_AGG()` i uređeni SQLAlchemy izraz. Sedma lekcija pokazuje skalarne, korelisane i izvedene podupite, uključujući bezbednu anti-proveru pomoću `NOT EXISTS`.

Osma lekcija koristi obične CTE-jeve za prihod prodavnica i česte kupce, a rekurzivne CTE-jeve za kategorije i organizacionu strukturu. SQL skripta pokazuje PostgreSQL `CYCLE` i zaštitu putanje nizom ID-jeva na sintetičkom cikličnom grafu; SQLAlchemy primer izražava ciklusnu zaštitu kroz PostgreSQL `ARRAY` i `ANY`.

Deveta lekcija poredi `UNION`, `INTERSECT` i `EXCEPT` nad Brightwater lokacijama i proizvodima, uz `UNION ALL` za spajanje liste osoba. Posebne sintetičke vrednosti pokazuju PostgreSQL `INTERSECT ALL`/`EXCEPT ALL` i prioritet `INTERSECT`; SQLAlchemy primer kombinuje `Select` izraze i podupite.

## Plan za preostale oblasti

Oblast 11 ne zahteva posebne `.txt` CLI fajlove: prozorske funkcije, JSON, full-text search, indeksi i `EXPLAIN` su SQL teme, a postojeće SQL skripte mogu se pokretati kroz SQLTools ili `psql`.

Mape PostgreSQL oblasti 05–13 nalaze se u [glavnom README-u kursa](../README.md). SQL podfolderi i skripte za te oblasti kreiraće se uz odgovarajuće lekcije, bez praznih placeholder fajlova. Oblast 01 ostaje CLI-orijentisana; u oblasti 07 i 12 koristiće se CLI tamo gde su komande vezane za konekciju, bazu ili administraciju, dok će čisti SQL primeri biti odvojeni u ovaj folder.

## Povezivanje i pokretanje

Iz korena repozitorijuma poveži se sa odgovarajućim PostgreSQL klasterom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice
```

U `psql` možeš učitati pojedinačnu datoteku, na primer:

```text
\i fast-api-course-my-work/postgresql_for_beginners/sql/02_retriving_data_and_manipulating_data/01_postgresql_select_statement.sql
```

Izvršive skripte koriste `-- @block` oznake za razdvajanje vežbi. U SQLTools-u izaberi SQL naredbu i koristi **Run Selected Query**. CodeLens **Run on active connection** može izvršiti ceo označeni blok bez obzira na selekciju; ako želiš da pokreneš samo SQL naredbu tim načinom, privremeno ukloni objašnjavajuće komentare, a sačuvaj `-- @block` oznaku.

---
