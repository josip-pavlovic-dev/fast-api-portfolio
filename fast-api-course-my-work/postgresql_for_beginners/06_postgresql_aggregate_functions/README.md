# Oblast 06 — PostgreSQL agregatne funkcije

Ova oblast prati SQLite oblast 06 i obrađuje izračunavanje vrednosti nad skupom redova, grupisanje i filtriranje grupa. Vežbe nad Chinook bazom ostaju read-only; teorija će naglasiti razlike u tipovima rezultata, numeričkoj preciznosti i agregiranju teksta.

## Plan lekcija

|   # | Lekcija                                                                                        | SQLite oslonac                                                                                                                                | Status                  |
| --: | ---------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------- |
|   1 | [Uvod u PostgreSQL agregatne funkcije](./01_introduction_to_postgresql_aggregate_functions.md) | [Uvod u SQLite agregatne funkcije](../../sqlite_for_beginners/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.md) | Pripremljena za proveru |
|   2 | [`AVG()`](./02_postgresql_AVG_function.md)                                                     | [SQLite `AVG()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/02_sqlite_AVG_function.md)                                          | Pripremljena za proveru |
|   3 | [`COUNT()`](./03_postgresql_COUNT_function.md)                                                 | [SQLite `COUNT()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/03_sqlite_COUNT_function.md)                                      | Pripremljena za proveru |
|   4 | [`SUM()`](./04_postgresql_SUM_function.md)                                                     | [SQLite `SUM()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/04_sqlite_SUM_function.md)                                          | Pripremljena za proveru |
|   5 | [`MAX()`](./05_postgresql_MAX_function.md)                                                     | [SQLite `MAX()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/05_sqlite_MAX_function.md)                                          | Pripremljena za proveru |
|   6 | [`MIN()`](./06_postgresql_MIN_function.md)                                                     | [SQLite `MIN()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/06_sqlite_MIN_function.md)                                          | Pripremljena za proveru |
|   7 | [`STRING_AGG()`](./07_postgresql_STRING_AGG_function.md)                                       | [SQLite `GROUP_CONCAT()`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/07_sqlite_GROUP_CONCAT_function.md)                        | Pripremljena za proveru |
|   8 | [`GROUP BY`](./08_postgresql_GROUP_BY_clause.md)                                               | [SQLite `GROUP BY`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/08_sqlite_GROUP_BY_clause.md)                                    | Pripremljena za proveru |
|   9 | [`HAVING`](./09_postgresql_HAVING_clause.md)                                                   | [SQLite `HAVING`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/09_sqlite_HAVING_clause.md)                                        | Pripremljena za proveru |

## Fokus oblasti

- Razlikuj `COUNT(*)`, `COUNT(izraz)` i `COUNT(DISTINCT izraz)` i objasni kako `NULL` utiče na svaki oblik.
- Proveri šta agregat vraća za prazan skup i za grupu čije vrednosti su sve `NULL`; ne pretpostavljaj da je rezultat uvek nula.
- Razlikuj `WHERE`, koje filtrira ulazne redove, od `HAVING`, koje filtrira već formirane grupe.
- Uporedi PostgreSQL `STRING_AGG()` sa SQLite `GROUP_CONCAT()`, uključujući separator, redosled elemenata i ponašanje sa `NULL`.
- Za `STRING_AGG()` navedi separator, unutrašnji redosled i ponašanje `DISTINCT`; razlikuj `NULL` od praznog teksta i proveri da li `JOIN` umnožava elemente.
- Za `GROUP BY` razlikuj jedan grupni ključ od kombinacije više izraza, proveri grupisanje `NULL` ključeva i praznog ulaza, pravila za izabrane kolone i uticaj `JOIN`-a.
- Za `HAVING` razdvoj uslove nad ulaznim redovima i grupama, proveri agregate koji nisu u `SELECT` listi, `FILTER`, `NULL`, praznu implicitnu grupu i brojanje posle `LEFT JOIN`-a.
- Prati tipove i preciznost rezultata `AVG()` i `SUM()`; posebno obrati pažnju na `numeric` naspram tipova sa pokretnim zarezom i na agregate posle `JOIN`-a.
- Za `AVG()` razlikuj deljenje pre agregiranja od deljenja posle agregiranja i prosek grupnih proseka od ponderisanog proseka.
- Za `COUNT()` razlikuj broj ulaznih redova, broj nenultih vrednosti i broj različitih vrednosti, naročito posle `LEFT JOIN`-a.
- Za `SUM()` proveri tip rezultata, ponašanje nad praznim skupom, razliku između `numeric` i floating-point vrednosti i umnožavanje redova posle `JOIN`-a.
- Za `MAX()` razlikuj ekstremnu vrednost od reda koji je sadrži, proveri kako se rešavaju izjednačenja i imaj na umu uticaj kolacije na tekstualni maksimum.
- Za `MIN()` primeni ista pravila za izjednačene redove, `NULL` i kolaciju kao kod `MAX()`, uz posebnu pažnju na celobrojno deljenje kratkih trajanja i skalarni `LEAST()`.

## Vežbe i baza

Read-only SQL vežbe za uvodnu lekciju, `AVG()`, `COUNT()`, `SUM()`, `MAX()`, `MIN()`, `STRING_AGG()`, `GROUP BY` i `HAVING` nalaze se u [SQL folderu za oblast 06](../sql/06_postgresql_aggregate_functions/), a povezani ORM primeri u [SQLAlchemy playground folderu za oblast 06](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/). Ove vežbe koriste `chinook_postgresql_practice` na PostgreSQL portu `5433` i ne menjaju podatke ni šemu; SQLAlchemy primeri koriste postojeći `SessionLocal` podešen za read-only transakcije.
