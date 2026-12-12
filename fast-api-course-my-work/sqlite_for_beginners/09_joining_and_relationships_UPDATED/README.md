# Oblast 09 — Spajanja, relacije i sumiranje podataka

Ova oblast koristi Brightwater šemu da poveže podatke iz više tabela, sažme ih i odgovori na složenija poslovna pitanja. Počinje ključevima i relacijama, a zatim obrađuje vrste `JOIN`-ova, agregacije, podupite, CTE-jeve i skupovne operacije pre završnog projekta analize prodaje.

## Preduslovi i ciljevi

Pre početka završi [oblast 08 — Upiti nad podacima](../08_querying_data_UPDATED/README.md). Nauči da prepoznaš ključeve i kardinalnost veza, predvidiš koje redove čuva svaki spoj, izbegneš umnožavanje redova pri agregiranju i izabereš između podupita, CTE-ja i skupovnih operatora.

## Lekcije i praktični primeri

1. [Tabele, ključevi i relacije](./01_tables_keys_and_relationships.md) — [SQLAlchemy primer](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py). Ova lekcija pregleda postojeću šemu; nema zasebne SQL skripte u folderu vežbi.
2. [`INNER JOIN`: spajanje povezanih redova](./02_INNER_JOIN.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/02_INNER_JOIN.py).
3. [`LEFT`, `RIGHT` i `FULL OUTER JOIN`](./03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.py).
4. [`SELF JOIN` i `CROSS JOIN`](./04_self_joins_and_cross_joins.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py).
5. [Agregatne funkcije `COUNT`, `SUM`, `AVG`, `MIN` i `MAX`](./05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.py).
6. [`GROUP BY`, `HAVING` i `GROUP_CONCAT()`](./06_GROUP_BY_HAVING_and_group_concat.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.py).
7. [Podupiti (`subqueries`)](./07_subqueries.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/07_subqueries.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/07_subqueries.py).
8. [CTE-jevi, uključujući rekurzivne CTE-jeve](./08_common_table_expressions_including_recursive_CTEs.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.py).
9. [`UNION`, `INTERSECT` i `EXCEPT`](./09_UNION_INTERSECT_AND_EXCEPT.md) — [SQL](../playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql) i [SQLAlchemy](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.py).
10. [Projekat 2: analiza prodaje za rukovodioca maloprodaje](./10_PROJECT_2_sales_analysis_for_the_head_of_retail.md) — [SQL izveštaji](../playground/sql/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.sql), [SQLAlchemy rešenje](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.py) i [projektni zadatak](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Project_2_brief.txt).

## Baza i pokretanje vežbi

Koristi Brightwater kao primarnu bazu, a Chinook samo kao sekundarni primer. Originalne baze su neizmenljive; upite pokreći nad [Brightwater radnom kopijom](../playground/databases/brightwater_practice.db) kroz read-only konekciju. U lekciji 01 se proučava postojeća struktura — primeri ove oblasti ne menjaju tabele ni podatke.

Iz korena repozitorijuma otvori read-only SQLite CLI:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U CLI-ju učitaj SQL lekcije komandom `.read`, a u SQL editoru pokreći samo izabrani blok pomoću **Run Selected Query**. Na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql
```

`RIGHT JOIN` i `FULL OUTER JOIN` zahtevaju SQLite **3.39.0 ili noviji**. Proveri `SELECT sqlite_version()` u konkretnom klijentu koji pokreće upit; verzija SQLite-a koju koristi Python može se razlikovati od CLI verzije. Primeri SQLAlchemy-a i uputstva za njihovo pokretanje nalaze se u [Brightwater README-u](../sqlalchemy_brightwater/README.md).

Uparena [PostgreSQL oblast 09](../../postgresql_for_beginners/09_joining_and_relationships_UPDATED/README.md) obrađuje iste teme uz objašnjenje razlika specifičnih za PostgreSQL. Za oblast 07–09 Brightwater ostaje primarni kontekst, dok je Chinook sekundaran.
