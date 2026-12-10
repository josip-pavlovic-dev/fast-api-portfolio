# PostgreSQL SQL vežbe

Ovaj folder sadrži izvršive `SELECT` skripte povezane sa trenutno obrađenim
lekcijama PostgreSQL kursa. Upiti koriste bazu `chinook_postgresql_practice`
na portu `5433`; ne menjaju podatke niti šemu.

## Struktura

| Oblast                                                                              | Skripte                                                                    |
| ----------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/) | Devet skripti, po jedna za svaku PostgreSQL lekciju.                       |
| [04 — PostgreSQL operatori](./04_postgresql_operators/)                             | `BETWEEN`, `IN`, `LIKE`/`ILIKE` i PostgreSQL alternative za SQLite `GLOB`. |

Skripte iz oblasti 04 imaju uparene
[SQLAlchemy 2.0 primere](../sqlalchemy_postgresql_chinook/README.md).
Oblast 03 za sada nije deo plana, a lekcija o `LIMIT`/`OFFSET` još nije
pripremljena, pa za te teme nema skripti u ovom folderu.

## Povezivanje i pokretanje

Iz korena repozitorijuma poveži se sa odgovarajućim PostgreSQL klasterom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice
```

U `psql` možeš učitati pojedinačnu datoteku, na primer:

```text
\i fast-api-course-my-work/postgresql_for_beginners/sql/02_retriving_data_and_manipulating_data/01_postgresql_select_statement.sql
```

Skripte koriste `-- @block` oznake za razdvajanje vežbi. U SQLTools-u izaberi
SQL naredbu i koristi **Run Selected Query**. CodeLens **Run on active
connection** može izvršiti ceo označeni blok bez obzira na selekciju; ako želiš
da pokreneš samo SQL naredbu tim načinom, privremeno ukloni objašnjavajuće
komentare, a sačuvaj `-- @block` oznaku.

---
