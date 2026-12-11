# Oblast 08 — Upiti nad podacima u ažuriranom kursu

Ova oblast primenjuje PostgreSQL na Brightwater poslovne upite i prati ažuriranu SQLite oblast 08. Osnove `SELECT`, `WHERE`, `NULL`, operatora i sortiranja već se obrađuju u PostgreSQL oblastima 02 i 04; ovde ih ponovo koristiš u kontekstu izveštavanja, uz fokus na nove izraze i PostgreSQL razlike.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                                                        | SQLite izvor / status                                                                                                                                                      |
| --: | ---------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [`SELECT`: kolone, izrazi i aliasi](./01_postgresql_select_columns_expressions_and_aliases.md)                   | [SQLite lekcija 01](../../sqlite_for_beginners/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md); teorija, SQL i SQLAlchemy primer su pripremljeni.   |
|   2 | [Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada](./02_postgresql_filtering_with_where_and_or_and_brackets.md) | [SQLite lekcija 02](../../sqlite_for_beginners/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.md); teorija, SQL i SQLAlchemy primer su pripremljeni. |
|   3 | [`IN`, `BETWEEN`, `LIKE` i SQLite `GLOB` u PostgreSQL-u](./03_postgresql_in_between_like_and_glob.md)            | [SQLite lekcija 03](../../sqlite_for_beginners/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.md); teorija, SQL i SQLAlchemy primer su pripremljeni.                 |
|   4 | [`NULL` kao nedostajuća vrednost u PostgreSQL-u](./04_postgresql_null_the_missing_value.md)                      | [SQLite lekcija 04](../../sqlite_for_beginners/08_querying_data_UPDATED/04_NULL_the_missing_value.md); teorija, SQL i SQLAlchemy primer su pripremljeni.                   |
|   5 | [`ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`](./05_postgresql_order_by_limit_offset_and_distinct.md)              | [SQLite lekcija 05](../../sqlite_for_beginners/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md); teorija, SQL i SQLAlchemy primer su pripremljeni.       |
|   6 | [Uslovna logika pomoću `CASE`](./06_postgresql_case_if_then_logic_in_a_query.md)                                 | [SQLite lekcija 06](../../sqlite_for_beginners/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.md); teorija, SQL i SQLAlchemy primer su pripremljeni.            |
|   7 | [Tekstualne i numeričke funkcije](./07_postgresql_text_and_number_functions.md)                                  | [SQLite lekcija 07](../../sqlite_for_beginners/08_querying_data_UPDATED/07_text_and_number_functions.md); teorija, SQL i SQLAlchemy primer su pripremljeni.                |
|   8 | [Datumi i vreme](./08_postgresql_dates_and_times.md)                                                             | [SQLite lekcija 08](../../sqlite_for_beginners/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md); teorija, SQL i SQLAlchemy primer su pripremljeni.                |
|   9 | [Projekat 1](./09_postgresql_project_1_the_october_store_report.md)                                              | [SQLite izvor](../../sqlite_for_beginners/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md); PostgreSQL teorija, SQL i ORM primeri su spremni.            |

## Fokus oblasti

- Stare lekcije koristite kao preduslov, ne kao razlog da ponovo ispisujete iste osnove. U Brightwater upitima naglasi stvarne PostgreSQL tipove, datume, funkcije i pravila sortiranja.
- SQLite `GLOB` nema isti PostgreSQL operator; uporedi ga sa odgovarajućim PostgreSQL obrascima (`LIKE`, `ILIKE`, `SIMILAR TO` ili regularnim izrazima) samo kada je razlika bitna za zadatak.
- Razdvoji `date`, `timestamp` i `timestamptz`, vremenske zone i aritmetiku nad intervalima; nemoj prenositi SQLite tekstualne datume kao da imaju isti tip.
- Projekat proverava stabilno sortiranje, granice datuma i saglasnost detaljnog i zbirnog izveštaja, a ne samo očekivani broj redova.

## Vežbe i baza

Brightwater je primarna baza za upite ove oblasti. SQL skripte se grupišu u `../sql/08_querying_data_UPDATED/` i izvršavaju nad `brightwater_postgresql_practice` na portu `5433`; skripte svih osam lekcija i završnog projekta sadrže samo read-only upite.

## Lekcija 01 — `SELECT`, kolone, izrazi i aliasi

Pročitaj [teoriju](./01_postgresql_select_columns_expressions_and_aliases.md), zatim uporedi [SQL vežbu](../sql/08_querying_data_UPDATED/01_postgresql_select_columns_expressions_and_aliases.sql) sa [SQLAlchemy primerom](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/01_select_columns_expressions_and_aliases.py). Primeri koriste Brightwater `numeric` kolone za cenu i trošak, računaju iznose samo u rezultatu i ne menjaju bazu.

Nije potreban poseban CLI fajl: lekcija ne koristi PostgreSQL meta-komande ni administrativne programe. SQL se može pokrenuti sa **Run Selected Query** ili iz `psql`-a pomoću `\i`; CLI specifične komande nisu deo ovog gradiva.

## Lekcija 02 — `WHERE`, `AND`, `OR` i zagrade

Pročitaj [teoriju](./02_postgresql_filtering_with_where_and_or_and_brackets.md), pa pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/02_postgresql_filtering_with_where_and_or_and_brackets.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/02_filtering_with_where_and_or_and_brackets.py). Primeri proveravaju vraćene porudžbine, grupisanje uslova za Austin, ponašanje `NULL` u `store_id` i telefonske porudžbine. Svi su read-only; poseban CLI fajl nije potreban.

## Lekcija 03 — `IN`, `BETWEEN`, `LIKE` i SQLite `GLOB`

Pročitaj [teoriju](./03_postgresql_in_between_like_and_glob.md), a zatim pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/03_postgresql_in_between_like_and_glob.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/03_in_between_like_and_glob.py). Primeri proveravaju pripadnost državama, uključive datumske granice, `LIKE` naspram `ILIKE` i PostgreSQL zamene za SQLite `GLOB`. Svi upiti su read-only; poseban CLI fajl nije potreban.

## Lekcija 04 — `NULL` kao nedostajuća vrednost

Pročitaj [teoriju](./04_postgresql_null_the_missing_value.md), zatim uporedi [SQL vežbu](../sql/08_querying_data_UPDATED/04_postgresql_null_the_missing_value.sql) sa [SQLAlchemy primerom](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/04_null_the_missing_value.py). Primeri proveravaju `IS NULL`, `COUNT`, `COALESCE`, `NULLIF`, null-bezbedno poređenje, agregate i `LEFT JOIN`. SQL i Python primeri su read-only; poseban CLI fajl nije potreban.

## Lekcija 05 — `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`

Pročitaj [teoriju](./05_postgresql_order_by_limit_offset_and_distinct.md), zatim pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/05_postgresql_order_by_limit_offset_and_distinct.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/05_order_by_limit_offset_and_distinct.py). Primeri prikazuju stabilno sortiranje proizvoda, OFFSET i keyset strane, položaj `NULL`, `DISTINCT` i PostgreSQL `DISTINCT ON`. Sve naredbe su read-only; poseban CLI fajl nije potreban.

## Lekcija 06 — `CASE`: uslovna logika

Pročitaj [teoriju](./06_postgresql_case_if_then_logic_in_a_query.md), zatim pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/06_postgresql_case_if_then_logic_in_a_query.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/06_case_if_then_logic_in_a_query.py). Primeri klasifikuju proizvode i prodavnice, mapiraju statuse porudžbina, proveravaju `NULL` i porede `COUNT(CASE ...)` sa PostgreSQL `FILTER`. Sve naredbe su read-only; poseban CLI fajl nije potreban.

## Lekcija 07 — Tekstualne i numeričke funkcije

Pročitaj [teoriju](./07_postgresql_text_and_number_functions.md), zatim pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/07_postgresql_text_and_number_functions.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/07_text_and_number_functions.py). Primeri upoređuju `STRPOS`/`SUBSTRING` sa SQLite `INSTR`/`SUBSTR`, obrađuju Unicode i `NULL`, čiste tekstualni prikaz telefona i računaju odnose nad `NUMERIC` cenama uz `NULLIF` i `ROUND`. Sve naredbe su read-only; poseban CLI fajl nije potreban.

## Lekcija 08 — Datumi i vreme

Pročitaj [teoriju](./08_postgresql_dates_and_times.md), zatim pokreni [SQL vežbu](../sql/08_querying_data_UPDATED/08_postgresql_dates_and_times.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/08_dates_and_times.py). Primeri koriste PostgreSQL `date`, poluotvoreni mesečni opseg, `EXTRACT`, `DATE_TRUNC`, `TO_CHAR`, aritmetiku datuma, `INTERVAL` i `AT TIME ZONE`; proveravaju i trajanje do slanja i prelazak na letnje računanje vremena. Sve naredbe su read-only; poseban CLI fajl nije potreban.

## Projekat 1 — Oktobarski izveštaj prodavnice

Pročitaj [projektni vodič](./09_postgresql_project_1_the_october_store_report.md), pokreni [read-only SQL izveštaje](../sql/08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.sql) i uporedi ih sa [SQLAlchemy primerom](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/09_project_1_the_october_store_report.py). Projekat obrađuje Austin u oktobru 2026, problematične statuse u svim prodavnicama i Denver u septembru; vodič objašnjava i alternativno tumačenje „drugih prodavnica“. Poseban CLI primer nije potreban.
