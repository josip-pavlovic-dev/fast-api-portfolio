# 04 — Operatori u PostgreSQL-u

Ovaj folder prati teme iz [SQLite oblasti 04](../../sqlite_for_beginners/04_some_sqlite_operators/README.md),
ali ih objašnjava prema PostgreSQL pravilima umesto da samo preimenuje SQLite
primere. Redosled prati SQLite oblast i lekcije se pripremaju jednu po jednu.
Počinjemo sa `BETWEEN`; `IN` i `NOT IN` su sledeći.

## Veza između SQLite tema i PostgreSQL-a

| SQLite tema        | PostgreSQL pristup                                                                                                                                             |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `BETWEEN`          | PostgreSQL uključuje obe granice. Lekcija dodaje `BETWEEN SYMMETRIC` i objašnjava tipizirane `date`, `timestamp` i `timestamptz` opsege.                       |
| `IN` i `NOT IN`    | Ista osnovna SQL namena, uz važne razlike za tipove, `NULL`, praznu listu i PostgreSQL nizove.                                                                 |
| `LIKE` i `ILIKE`   | `LIKE` je obrazac koji uobičajeno razlikuje velika i mala slova; `ILIKE` je PostgreSQL proširenje za poređenje bez te razlike.                                 |
| `GLOB`             | PostgreSQL nema SQLite-ov operator `GLOB`; poredićemo obrasce sa `LIKE`, `SIMILAR TO` i POSIX regularnim izrazima. To nisu uvek međusobno zamenljive sintakse. |
| `LIMIT` i `OFFSET` | PostgreSQL ih podržava; stabilno straničenje zahteva dobro izabran `ORDER BY`. Obradićemo i standardnu sintaksu `FETCH FIRST`.                                 |

Ovo je teorijski i praktični par oblasti 04, a ne PostgreSQL obrada oblasti 03
za kreiranje i promenu podataka. Tu oblast za sada preskačemo, u skladu sa
planom učenja.

## Pripremljene lekcije

1. [`BETWEEN` u PostgreSQL-u](./01_postgresql_BETWEEN_operator.md)
2. [`IN` i `NOT IN` u PostgreSQL-u](./02_postgresql_IN_operator.md)

`BETWEEN SYMMETRIC` pripada lekciji o opsezima i ne zahteva zasebnu lekciju.
PostgreSQL obrasci `ILIKE`, `SIMILAR TO` i regularni izrazi biće obrađeni uz
`LIKE`/`GLOB`, jer su to odgovarajuće teme iz ove oblasti. Ostale lekcije
dodaćemo u narednim etapama, bez generisanja cele oblasti odjednom.
