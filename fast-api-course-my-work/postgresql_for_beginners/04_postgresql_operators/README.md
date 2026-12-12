# 04 — Operatori u PostgreSQL-u

Ovaj folder prati teme iz [SQLite oblasti 04](../../sqlite_for_beginners/04_some_sqlite_operators/README.md),
ali ih objašnjava prema PostgreSQL pravilima umesto da samo preimenuje SQLite
primere. Redosled prati SQLite oblast i lekcije se pripremaju jednu po jednu:
`BETWEEN`, `IN`/`NOT IN`, `LIKE`/`ILIKE`, PostgreSQL alternative za `GLOB`, pa
`LIMIT`/`OFFSET`.

## Veza između SQLite tema i PostgreSQL-a

| SQLite tema        | PostgreSQL pristup                                                                                                                                             |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `BETWEEN`          | PostgreSQL uključuje obe granice. Lekcija dodaje `BETWEEN SYMMETRIC` i objašnjava tipizirane `date`, `timestamp` i `timestamptz` opsege.                       |
| `IN` i `NOT IN`    | Ista osnovna SQL namena, uz važne razlike za tipove, `NULL`, praznu listu i PostgreSQL nizove.                                                                 |
| `LIKE` i `ILIKE`   | Džokeri `%`/`_`, poklapanje celog teksta, `ESCAPE`, razlike u osetljivosti na velika i mala slova i PostgreSQL `ILIKE` proširenje.                             |
| `GLOB`             | PostgreSQL nema SQLite-ov operator `GLOB`; poredićemo obrasce sa `LIKE`, `SIMILAR TO` i POSIX regularnim izrazima. To nisu uvek međusobno zamenljive sintakse. |
| `LIMIT` i `OFFSET` | PostgreSQL ih podržava; stabilno straničenje zahteva dobro izabran `ORDER BY`. Obradićemo i standardnu sintaksu `FETCH FIRST`.                                 |

Ovo je teorijski i praktični par oblasti 04. PostgreSQL oblast 03 za kreiranje tabela, izmenu podataka i brisanje zapisa priprema se zasebno u [svom folderu](../03_creating_database_tables_updating_data_deleting_records/README.md).

---

## Pripremljene lekcije

1. [`BETWEEN` u PostgreSQL-u](./01_postgresql_BETWEEN_operator.md)
2. [`IN` i `NOT IN` u PostgreSQL-u](./02_postgresql_IN_operator.md)
3. [`LIKE` i `ILIKE` u PostgreSQL-u](./03_postgresql_LIKE_operator.md)
4. [PostgreSQL alternative za SQLite `GLOB`](./04_postgresql_GLOB_alternatives.md)

`BETWEEN SYMMETRIC` pripada lekciji o opsezima i ne zahteva zasebnu lekciju. `ILIKE` je obrađen uz `LIKE`; lekcija o SQLite `GLOB` poredi ga sa PostgreSQL `SIMILAR TO` i POSIX regularnim izrazima. Ove četiri lekcije čine završni PostgreSQL materijal ove oblasti; buduća pitanja o operatorima beleže se u [PostgreSQL Q&A folderu](../pitanja_i_odgovori_postgresql/).

---

## SQL i SQLAlchemy vežbe

SQL skripte se nalaze u [PostgreSQL `sql` folderu](../sql/README.md), a ORM primeri koriste istu Chinook bazu kroz [SQLAlchemy PostgreSQL paket](../sqlalchemy_postgresql_chinook/README.md).

| Lekcija                                                       | SQL skripta                                                                                               | SQLAlchemy 2.0                                                                                                         |
| ------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| [`BETWEEN`](./01_postgresql_BETWEEN_operator.md)              | [01_postgresql_BETWEEN_operator.sql](../sql/04_postgresql_operators/01_postgresql_BETWEEN_operator.sql)   | [01_between.py](../sqlalchemy_postgresql_chinook/playground/04_postgresql_operators/01_between.py)                     |
| [`IN` i `NOT IN`](./02_postgresql_IN_operator.md)             | [02_postgresql_IN_operator.sql](../sql/04_postgresql_operators/02_postgresql_IN_operator.sql)             | [02_in.py](../sqlalchemy_postgresql_chinook/playground/04_postgresql_operators/02_in.py)                               |
| [`LIKE` i `ILIKE`](./03_postgresql_LIKE_operator.md)          | [03_postgresql_LIKE_operator.sql](../sql/04_postgresql_operators/03_postgresql_LIKE_operator.sql)         | [03_like.py](../sqlalchemy_postgresql_chinook/playground/04_postgresql_operators/03_like.py)                           |
| [Alternative za `GLOB`](./04_postgresql_GLOB_alternatives.md) | [04_postgresql_GLOB_alternatives.sql](../sql/04_postgresql_operators/04_postgresql_GLOB_alternatives.sql) | [04_glob_alternatives.py](../sqlalchemy_postgresql_chinook/playground/04_postgresql_operators/04_glob_alternatives.py) |

---

## Napomena

Skripte i primeri su organizovani tako da se lako mogu pratiti kroz lekcije. Preporučuje se da se prvo prođu SQL skripte, a zatim odgovarajući SQLAlchemy primeri kako bi se razumela primena operatora u ORM kontekstu.

Ukoliko se tokom rada pojave nejasnoće ili greške, preporučuje se vraćanje na teorijski deo lekcije i proveravanje sintakse i logike upita. Na taj način se osigurava pravilno razumevanje i primena PostgreSQL operatora u različitim scenarijima.

Takođe, preporučuje se eksperimentisanje sa sopstvenim upitima i kombinacijama operatora kako bi se steklo praktično iskustvo i bolje razumevanje njihovog ponašanja u realnim situacijama.

---
