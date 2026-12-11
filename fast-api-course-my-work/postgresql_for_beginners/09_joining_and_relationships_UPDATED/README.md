# Oblast 09 — Spajanja, veze i sumiranje podataka

Ova oblast koristi Brightwater za složenije analize i prati ažuriranu SQLite oblast 09. Veže se na osnove ključeva iz oblasti 03, spojeve iz oblasti 05 i agregacije iz oblasti 06; cilj je da objedini te veštine u upitima koji odgovaraju poslovnim pitanjima.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | Tabele, ključevi i relacije | [SQLite lekcija 01](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.md) |
| 2 | `INNER JOIN` | [SQLite lekcija 02](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/02_INNER_JOIN.md) |
| 3 | `LEFT`, `RIGHT` i `FULL OUTER JOIN` | [SQLite lekcija 03](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md) |
| 4 | `SELF JOIN` i `CROSS JOIN` | [SQLite lekcija 04](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md) |
| 5 | Agregatne funkcije `COUNT`, `SUM`, `AVG`, `MIN` i `MAX` | [SQLite lekcija 05](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md) |
| 6 | `GROUP BY`, `HAVING` i `STRING_AGG()` | [SQLite lekcija 06](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md) |
| 7 | Podupiti | [SQLite lekcija 07](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/07_subqueries.md) |
| 8 | CTE-jevi, uključujući rekurzivne CTE-jeve | [SQLite lekcija 08](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md) |
| 9 | `UNION`, `INTERSECT` i `EXCEPT` | [SQLite lekcija 09](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md) |
| 10 | Projekat 2: analiza prodaje za rukovodioca maloprodaje | [SQLite projekat 2](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md) |

## Fokus oblasti

- Kod svakog spoja prati kardinalnost i proveri da li filter pripada u `ON` ili `WHERE`; `RIGHT` i `FULL OUTER JOIN` postoje u PostgreSQL-u i biće obrađeni kao SQL funkcionalnosti, ne kao SQLite ograničenja.
- Prilikom agregiranja odredi šta predstavlja jedan ulazni red. Više veza jedan-prema-više može umnožiti vrednosti pre agregacije.
- Uporedi `STRING_AGG()` sa SQLite `GROUP_CONCAT()`, a zatim razdvoji agregaciju u `GROUP BY` od naknadnog filtriranja pomoću `HAVING`.
- Uporedi podupit sa CTE-jem po čitljivosti i nameni; CTE nije automatski brži od ekvivalentnog upita.
- Skupovne operacije zahtevaju usklađen broj i kompatibilnost tipova kolona u svim granama.

## Vežbe i baza

SQL skripte će se nalaziti u `../sql/09_joining_and_relationships_UPDATED/` i koristiće `brightwater_postgresql_practice` na portu `5433` za čitanje. SQLAlchemy 2.0 primeri treba da razlikuju SQL spojeve, ORM `relationship()` mapiranja i strategije učitavanja povezanih objekata; uključi ih tamo gde razjašnjavaju taj odnos, ne kao zamenu za SQL.
