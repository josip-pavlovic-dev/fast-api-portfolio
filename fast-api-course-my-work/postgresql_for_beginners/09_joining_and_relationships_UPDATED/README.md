# Oblast 09 — Spajanja, veze i sumiranje podataka

Ova oblast koristi Brightwater za složenije analize i prati ažuriranu SQLite oblast 09. Veže se na osnove ključeva iz oblasti 03, spojeve iz oblasti 05 i agregacije iz oblasti 06; cilj je da objedini te veštine u upitima koji odgovaraju poslovnim pitanjima.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                       | SQLite izvor                                                                                                                                                                                               |
| --: | ------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [Tabele, ključevi i relacije](./01_postgresql_tables_keys_and_relationships.md) | [SQLite lekcija 01](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                     |
|   2 | [`INNER JOIN`](./02_postgresql_inner_join.md)                                   | [SQLite lekcija 02](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/02_INNER_JOIN.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                                        |
|   3 | `LEFT`, `RIGHT` i `FULL OUTER JOIN`                                             | [SQLite lekcija 03](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                    |
|   4 | `SELF JOIN` i `CROSS JOIN`                                                      | [SQLite lekcija 04](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                        |
|   5 | Agregatne funkcije `COUNT`, `SUM`, `AVG`, `MIN` i `MAX`                         | [SQLite lekcija 05](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.     |
|   6 | `GROUP BY`, `HAVING` i `STRING_AGG()`                                           | [SQLite lekcija 06](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                  |
|   7 | Podupiti                                                                        | [SQLite lekcija 07](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/07_subqueries.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                                        |
|   8 | CTE-jevi, uključujući rekurzivne CTE-jeve                                       | [SQLite lekcija 08](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni. |
|   9 | `UNION`, `INTERSECT` i `EXCEPT`                                                 | [SQLite lekcija 09](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md); PostgreSQL teorija, SQL i SQLAlchemy primer su pripremljeni.                        |
|  10 | [Projekat 2: analiza prodaje za rukovodioca maloprodaje](./10_postgresql_project_2_sales_analysis_for_the_head_of_retail.md) | [SQLite projekat](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md); [PostgreSQL SQL](../sql/09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.sql); [SQLAlchemy](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/10_project_2_sales_analysis_for_the_head_of_retail.py). |

## Fokus oblasti

- Kod svakog spoja prati kardinalnost i proveri da li filter pripada u `ON` ili `WHERE`; `RIGHT` i `FULL OUTER JOIN` postoje u PostgreSQL-u i biće obrađeni kao SQL funkcionalnosti, ne kao SQLite ograničenja.
- Prilikom agregiranja odredi šta predstavlja jedan ulazni red. Više veza jedan-prema-više može umnožiti vrednosti pre agregacije.
- Uporedi `STRING_AGG()` sa SQLite `GROUP_CONCAT()`, a zatim razdvoji agregaciju u `GROUP BY` od naknadnog filtriranja pomoću `HAVING`.
- Uporedi podupit sa CTE-jem po čitljivosti i nameni; CTE nije automatski brži od ekvivalentnog upita.
- Skupovne operacije zahtevaju usklađen broj i kompatibilnost tipova kolona u svim granama.

## Vežbe i baza

SQL skripte se nalaze u `../sql/09_joining_and_relationships_UPDATED/` i koriste `brightwater_postgresql_practice` na portu `5433` za čitanje. Prva lekcija pregleda šemu, ključeve i postojeće redove; ne menja bazu. SQLAlchemy 2.0 primeri razlikuju SQL spojeve, ORM `relationship()` mapiranja i strategije učitavanja povezanih objekata; uključi ih tamo gde razjašnjavaju taj odnos, ne kao zamenu za SQL.

## Lekcija 01 — Tabele, ključevi i relacije

Pročitaj [teoriju](./01_postgresql_tables_keys_and_relationships.md), pokreni read-only [SQL skriptu](../sql/09_joining_and_relationships_UPDATED/01_postgresql_tables_keys_and_relationships.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py). Vežba koristi PostgreSQL `information_schema` i `pg_catalog` za pregled PK/FK ograničenja i prati porudžbinu 10500 do kupca i stavki. Poseban CLI fajl nije potreban; `psql` komande `\d+` su samo opcionalna prečica za pregled šeme.

## Lekcija 02 — `INNER JOIN`

Pročitaj [teoriju](./02_postgresql_inner_join.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/02_postgresql_inner_join.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/02_inner_join.py). Primeri spajaju porudžbine sa kupcima, stavke sa proizvodima i proizvode sa kategorijama; uključuju broj redova, nullable ključeve i razrešavanje dvosmislenog `unit_price`. Zaseban CLI `.txt` fajl nije potreban jer se koristi samo običan SQL, koji se pokreće preko **Run Selected Query** ili `psql`.

## Lekcija 03 — `LEFT`, `RIGHT` i `FULL OUTER JOIN`

Pročitaj [teoriju](./03_postgresql_left_right_and_full_outer_join.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/03_postgresql_left_right_and_full_outer_join.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/03_left_right_and_full_outer_join.py). Primeri čuvaju proizvode bez stavki, sve kupce uz oktobarske porudžbine, sve porudžbine bez kupca i nepoklopljene redove proizvoda/dobavljača; objašnjavaju zašto se datumski uslov za spoljašnji spoj stavlja u `ON`, a ne u `WHERE`. PostgreSQL `order_date` je tipa `date`, pa se oktobar bira poluotvorenim datumskim opsegom. Zaseban CLI `.txt` fajl nije potreban jer se koriste samo SQL upiti i standardni `psql`.

## Lekcija 04 — `SELF JOIN` i `CROSS JOIN`

Pročitaj [teoriju](./04_postgresql_self_joins_and_cross_joins.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/04_postgresql_self_joins_and_cross_joins.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py). Samospojevi povezuju zaposlene sa rukovodiocima i kategorije sa roditeljima, dok `CROSS JOIN` pravi mrežu prodavnica i jedinstvenih kanala; završni upit čuva kombinacije bez porudžbina i poredi `COUNT(o.order_id)` sa `COUNT(*)`. Poseban CLI `.txt` fajl nije potreban jer se koriste obični SQL upiti, bez novih `psql` meta-komandi.

## Lekcija 05 — Agregatne funkcije

Pročitaj [teoriju](./05_postgresql_aggregate_functions_count_sum_avg_min_and_max.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/05_postgresql_aggregate_functions_count_sum_avg_min_and_max.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_count_sum_avg_min_and_max.py). Primeri računaju broj stavki i jedinica, prodaju nakon popusta, prosek po redu i ponderisanu vrednost po jedinici, agregate nad `NULL` veličinama prodavnica i brojeve kupaca; objašnjavaju PostgreSQL rezultatne tipove i celobrojno deljenje. Poseban CLI `.txt` fajl nije potreban jer se koriste obični SQL upiti.

## Lekcija 06 — `GROUP BY`, `HAVING` i `STRING_AGG()`

Pročitaj [teoriju](./06_postgresql_group_by_having_and_string_agg.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/06_postgresql_group_by_having_and_string_agg.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/06_group_by_having_and_string_agg.py). Primeri grupišu porudžbine po kanalu i statusu, koriste `WHERE` pre agregiranja i `HAVING` nakon njega, prikazuju `NULL` grupu kupaca i prave uređene timske liste preko PostgreSQL `STRING_AGG()` i `aggregate_order_by`. Poseban CLI `.txt` fajl nije potreban jer se koriste obični read-only upiti.

## Lekcija 07 — Podupiti

Pročitaj [teoriju](./07_postgresql_subqueries.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/07_postgresql_subqueries.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/07_subqueries.py). Primeri pokrivaju skalarne podupite, `IN`, zamku `NOT IN` sa `NULL`, korelisani `NOT EXISTS`, podupite u `SELECT` i `FROM`, prosečan broj porudžbina po kupcu i sve proizvode izjednačene za maksimalnu cenu u kategoriji. Zaseban CLI `.txt` fajl nije potreban jer lekcija koristi samo read-only `SELECT` upite.

## Lekcija 08 — CTE-jevi i rekurzivni CTE-jevi

Pročitaj [teoriju](./08_postgresql_common_table_expressions_including_recursive_ctes.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/08_postgresql_common_table_expressions_including_recursive_ctes.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_ctes.py). Primeri izdvajaju prihod prodavnica i česte kupce u obične CTE-jeve, grade putanju kategorija i nivoe zaposlenih rekurzivno, a zatim pokazuju PostgreSQL `CYCLE` i ručnu zaštitu putanje nizom ID-jeva. Nije potreban CLI fajl jer se koriste samo `SELECT` upiti.

## Lekcija 09 — `UNION`, `INTERSECT` i `EXCEPT`

Pročitaj [teoriju](./09_postgresql_union_intersect_and_except.md), pokreni read-only [SQL vežbu](../sql/09_joining_and_relationships_UPDATED/09_postgresql_union_intersect_and_except.sql) i zatim [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/09_union_intersect_and_except.py). Primeri kombinuju lokacije i osobe, presecaju zajedničke gradove, pronalaze neprodate proizvode i pokazuju `INTERSECT ALL`/`EXCEPT ALL`, PostgreSQL prioritet operatora i različit redosled `NULL` vrednosti u odnosu na SQLite. Poseban CLI fajl nije potreban jer se koriste samo `SELECT` upiti.
