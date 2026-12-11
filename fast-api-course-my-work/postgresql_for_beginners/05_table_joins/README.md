# Oblast 05 — PostgreSQL spajanje tabela

Ova oblast uvodi spajanje redova iz više tabela pomoću `JOIN` operatora. Prati staru SQLite oblast 05 i koristi Chinook za čitanje, uz poseban naglasak na tome kako tip spoja i kardinalnost veza menjaju broj redova u rezultatu.

## Plan lekcija

|   # | Planirana lekcija                                        | SQLite oslonac                                                                           | Status                  |
| --: | -------------------------------------------------------- | ---------------------------------------------------------------------------------------- | ----------------------- |
|   1 | [PostgreSQL `LEFT JOIN`](./01_postgresql_LEFT_join.md)   | [SQLite `LEFT JOIN`](../../sqlite_for_beginners/05_table_joins/01_sqlite_LEFT_join.md)   | Pripremljena za proveru |
|   2 | [PostgreSQL `INNER JOIN`](./02_postgresql_INNER_join.md) | [SQLite `INNER JOIN`](../../sqlite_for_beginners/05_table_joins/02_sqlite_INNER_join.md) | Pripremljena za proveru |
|   3 | [PostgreSQL `CROSS JOIN`](./03_postgresql_CROSS_join.md) | [SQLite `CROSS JOIN`](../../sqlite_for_beginners/05_table_joins/03_sqlite_CROSS_join.md) | Pripremljena za proveru |
|   4 | [PostgreSQL `SELF JOIN`](./04_postgresql_SELF_join.md)   | [SQLite `SELF JOIN`](../../sqlite_for_beginners/05_table_joins/04_sqlite_SELF_join.md)   | Pripremljena za proveru |

## Fokus oblasti

- Za svaki upit prvo odredi šta treba da predstavlja jedan rezultatni red, pa tek onda izaberi tabele i uslov `ON`.
- Proveri kako veze jedan-prema-jedan, jedan-prema-više i više-prema-više utiču na broj rezultata; nemoj uklanjati očekivano umnožavanje pomoću `DISTINCT`.
- Uporedi uslov u `ON` sa filterom u `WHERE`, naročito kod `LEFT JOIN`-a i redova bez poklapanja.
- PostgreSQL podržava i `RIGHT JOIN` i `FULL OUTER JOIN`; njihovo šire poređenje sa spoljnim spojevima pripada ažuriranoj oblasti 09, da se ova oblast ne bi preopteretila.

## Vežbe i baza

Read-only SQL vežbe za oblast su [01_postgresql_LEFT_join.sql](../sql/05_table_joins/01_postgresql_LEFT_join.sql), [02_postgresql_INNER_join.sql](../sql/05_table_joins/02_postgresql_INNER_join.sql), [03_postgresql_CROSS_join.sql](../sql/05_table_joins/03_postgresql_CROSS_join.sql) i [04_postgresql_SELF_join.sql](../sql/05_table_joins/04_postgresql_SELF_join.sql). Čitaj podatke iz `chinook_postgresql_practice` na portu `5433`; ne menjaj šemu ni podatke ove baze. Meta-komande za pregled konekcije pripadaju [CLI vežbama](../playground/cli/README.md), a ne SQL skriptama.

Sve četiri lekcije imaju [SQLAlchemy 2.0 read-only primere](../sqlalchemy_postgresql_chinook/README.md). Uporedi `select().outerjoin()`, `select().join()`, `join(..., true())` i self join pomoću `aliased()`; razdvoji pravljenje SQL spoja od strategije učitavanja povezanih ORM objekata, što će se kasnije detaljnije obrađivati u ažuriranoj oblasti 09.
