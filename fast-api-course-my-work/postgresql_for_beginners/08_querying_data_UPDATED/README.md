# Oblast 08 — Upiti nad podacima u ažuriranom kursu

Ova oblast primenjuje PostgreSQL na Brightwater poslovne upite i prati ažuriranu SQLite oblast 08. Osnove `SELECT`, `WHERE`, `NULL`, operatora i sortiranja već se obrađuju u PostgreSQL oblastima 02 i 04; ovde ih ponovo koristiš u kontekstu izveštavanja, uz fokus na nove izraze i PostgreSQL razlike.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | `SELECT`: kolone, izrazi i aliasi | [SQLite lekcija 01](../../sqlite_for_beginners/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md) |
| 2 | Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada | [SQLite lekcija 02](../../sqlite_for_beginners/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.md) |
| 3 | `IN`, `BETWEEN` i tekstualni obrasci | [SQLite lekcija 03](../../sqlite_for_beginners/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.md) |
| 4 | `NULL` kao nedostajuća vrednost | [SQLite lekcija 04](../../sqlite_for_beginners/08_querying_data_UPDATED/04_NULL_the_missing_value.md) |
| 5 | `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT` | [SQLite lekcija 05](../../sqlite_for_beginners/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md) |
| 6 | Uslovna logika pomoću `CASE` | [SQLite lekcija 06](../../sqlite_for_beginners/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.md) |
| 7 | Tekstualne i numeričke funkcije | [SQLite lekcija 07](../../sqlite_for_beginners/08_querying_data_UPDATED/07_text_and_number_functions.md) |
| 8 | Datumi i vreme | [SQLite lekcija 08](../../sqlite_for_beginners/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md) |
| 9 | Projekat 1: izveštaj prodavnice | [SQLite projekat 1](../../sqlite_for_beginners/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md) |

## Fokus oblasti

- Stare lekcije koristite kao preduslov, ne kao razlog da ponovo ispisujete iste osnove. U Brightwater upitima naglasi stvarne PostgreSQL tipove, datume, funkcije i pravila sortiranja.
- SQLite `GLOB` nema isti PostgreSQL operator; uporedi ga sa odgovarajućim PostgreSQL obrascima (`LIKE`, `ILIKE`, `SIMILAR TO` ili regularnim izrazima) samo kada je razlika bitna za zadatak.
- Razdvoji `date`, `timestamp` i `timestamptz`, vremenske zone i aritmetiku nad intervalima; nemoj prenositi SQLite tekstualne datume kao da imaju isti tip.
- Projekat treba da proveri stabilno sortiranje i granice stranice, ne samo da upit vrati očekivani broj redova.

## Vežbe i baza

Brightwater je primarna baza za upite ove oblasti. SQL skripte će biti grupisane u `../sql/08_querying_data_UPDATED/` i izvršavaće se nad `brightwater_postgresql_practice` na portu `5433` u read-only režimu. SQLAlchemy 2.0 izraze za selekciju, filtriranje, funkcije i datume dodaj tamo gde daju koristan kontrast sa čistim SQL-om.
