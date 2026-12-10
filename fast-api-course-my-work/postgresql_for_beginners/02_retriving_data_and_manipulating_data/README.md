# Oblast 02 — Čitanje i manipulisanje podacima u PostgreSQL-u

Ova oblast prati redosled i ciljeve oblasti 02 iz
[SQLite kursa](../../sqlite_for_beginners/02_retriving_data_and_manipulating_data/README.md),
ali koristi PostgreSQL i bazu
[chinook_postgresql_practice](../chinook/README.md). PostgreSQL primeri neće
kopirati SQLite ograničenja tipova ili ponašanje alata; razlike će biti
objašnjene uz konkretnu lekciju.

## Lekcije

1. [`SELECT`: čitanje podataka i izraza](./01_postgresql_select_statement.md)
2. [Čitanje svih kolona iz tabele](./02_querying_data_from_all_columns_in_a_table.md)
3. [Čitanje određenih kolona](./03_querying_data_from_specific_columns_in_a_table.md)
4. [Sortiranje pomoću `ORDER BY`](./04_sorting_data_using_order_by_clause.md)
5. [Uklanjanje ponovljenih rezultata pomoću `DISTINCT`](./05_removing_duplicate_records_using_distinct_clause.md)
6. [Filtriranje redova pomoću `WHERE`](./06_filtering_data_with_where_clause.md)
7. [Prepoznavanje `NULL` vrednosti](./07_identifying_null_values.md)
8. [Tipovi podataka u PostgreSQL-u](./08_postgresql_data_types.md)
9. [Aliasi kolona i tabela](./09_postgresql_aliases.md)

Za svaku lekciju prvo napiši upit samostalno i pokreni ga u `psql`, zatim
uporedi rezultat sa SQLAlchemy 2.0 primerom iz
[`sqlalchemy_postgresql_chinook`](../sqlalchemy_postgresql_chinook/README.md).

| Lekcija                                                                   | SQL primer                                                                                                                                                        | SQLAlchemy 2.0 primer                                                                                                                |
| ------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| [`SELECT`](./01_postgresql_select_statement.md)                           | [01_postgresql_select_statement.sql](../sql/02_retriving_data_and_manipulating_data/01_postgresql_select_statement.sql)                                           | [01_select.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py)                     |
| [Sve kolone](./02_querying_data_from_all_columns_in_a_table.md)           | [02_querying_data_from_all_columns_in_a_table.sql](../sql/02_retriving_data_and_manipulating_data/02_querying_data_from_all_columns_in_a_table.sql)               | [02_all_columns.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/02_all_columns.py)           |
| [Izabrane kolone](./03_querying_data_from_specific_columns_in_a_table.md) | [03_querying_data_from_specific_columns_in_a_table.sql](../sql/02_retriving_data_and_manipulating_data/03_querying_data_from_specific_columns_in_a_table.sql)     | [03_selected_columns.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/03_selected_columns.py) |
| [`ORDER BY`](./04_sorting_data_using_order_by_clause.md)                  | [04_sorting_data_using_order_by_clause.sql](../sql/02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.sql)                             | [04_order_by.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/04_order_by.py)                 |
| [`DISTINCT`](./05_removing_duplicate_records_using_distinct_clause.md)    | [05_removing_duplicate_records_using_distinct_clause.sql](../sql/02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.sql) | [05_distinct.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py)                 |
| [`WHERE`](./06_filtering_data_with_where_clause.md)                       | [06_filtering_data_with_where_clause.sql](../sql/02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.sql)                                 | [06_where.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/06_where.py)                       |
| [`NULL`](./07_identifying_null_values.md)                                 | [07_identifying_null_values.sql](../sql/02_retriving_data_and_manipulating_data/07_identifying_null_values.sql)                                                   | [07_null_values.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/07_null_values.py)           |
| [Tipovi](./08_postgresql_data_types.md)                                   | [08_postgresql_data_types.sql](../sql/02_retriving_data_and_manipulating_data/08_postgresql_data_types.sql)                                                       | [08_data_types.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/08_data_types.py)             |
| [Aliasi](./09_postgresql_aliases.md)                                      | [09_postgresql_aliases.sql](../sql/02_retriving_data_and_manipulating_data/09_postgresql_aliases.sql)                                                             | [09_aliases.py](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/09_aliases.py)                   |

## Razlike koje će se ponavljati

- PostgreSQL ne koristi SQLite-ov dinamički afinitet kolone: vrednosti moraju
  odgovarati deklarisanom tipu ili biti eksplicitno pretvorive.
- `BOOLEAN` je pravi PostgreSQL tip; `psql` ga prikazuje kao `t`/`f`, dok ga
  SQLite CLI najčešće prikazuje kao `1`/`0`.
- Pri sortiranju PostgreSQL podrazumevano stavlja `NULL` vrednosti poslednje
  kod `ASC` i prve kod `DESC`; SQLite podrazumevane pozicije su obrnute.
  PostgreSQL dozvoljava izričito `NULLS FIRST` i `NULLS LAST`.
- Nequoted PostgreSQL identifikatori se prevode u mala slova. Chinook kolone
  zato koriste `snake_case`, na primer `artist_id`, a ne citirani `"ArtistId"`.
- `LIKE` i `ILIKE` imaju različitu namenu: `ILIKE` je PostgreSQL pogodnost za
  poređenje teksta bez razlikovanja velikih i malih slova. Tačan rezultat i
  sortiranje teksta mogu zavisiti i od kolacije.

Svaka lekcija završava se kratkom vezom sa SQLAlchemy 2.0. ORM primeri koriste
iste PostgreSQL tabele, ali ne zamenjuju vežbanje SQL sintakse u `psql`.

Za važne pojmove koji važe u oba sistema, uključujući opšti oblik upita i
logički redosled klauzula, koristi i dopunsku stazu
[SQL osnove: od SQLite-a do PostgreSQL-a](../../sql_fundamentals_sqlite_to_postgresql/README.md).
