# PostgreSQL for Beginners

Ovaj folder je praktična `PostgreSQL` staza koja prati oblasti iz [SQLite kursa](../sqlite_for_beginners/README.md), ali jasno izdvaja ponašanje koje je specifično za `PostgreSQL`. Cilj je da prvo prepoznaš prenosive `SQL` koncepte, a zatim ih proveriš nad `PostgreSQL` bazom i naučiš razlike **u tipovima, identifikatorima, funkcijama i alatima.**

---

## Okruženje

Vežbe koriste PostgreSQL 19 klaster na portu `5433`. Postojeći PostgreSQL 16 klaster na portu `5432` ostaje odvojen i netaknut. Navedi port pri povezivanju kako ne bi slučajno radio nad pogrešnim klasterom.

```bash
psql -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice
```

`psql` je klijentski alat; `SELECT version()` prikazuje verziju servera na koji si povezan. Lokalna veza koristi `peer` autentifikaciju.

---

## Oblasti

- [00 — Uvod u PostgreSQL](./00_intro/README.md) — četiri uvodne lekcije o serveru, klasteru, bazama, konekciji i `ATTACH`/`\connect` razlici; uključuje SQL i CLI provere za čitanje.

- [01 — Osnovne `psql` komande](./01_some_basic_sql_commands/README.md) — PostgreSQL par SQLite oblasti 01; lekcije o `psql` alatu, meta-komandama i dump/restore alatima pripremaju se pojedinačno.

- [Brightwater Home baza za PostgreSQL](./brightwater/README.md) — PostgreSQL par Brightwater-a koji se koristi u ažuriranom delu SQLite kursa od oblasti 07 nadalje; sadrži šemu, uvoz podataka, ERD i vodič kroz veze i redosled kreiranja tabela.

- [Chinook baza za PostgreSQL](./chinook/README.md) — zasebna PostgreSQL baza popunjena podacima iz SQLite radne kopije.

- [PostgreSQL SQL vežbe](./sql/README.md) — read-only provere za oblast 00, izvršive skripte za oblasti 02 i 04, kao i svih sedam vežbi iz oblasti 03.

- [PostgreSQL CLI vežbe](./playground/cli/README.md) — `psql` primeri odvojeni od čistih SQL skripti; obuhvataju uvodne provere i prvu lekciju oblasti 01.

- [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/README.md) — PostgreSQL par oblasti 02 iz SQLite kursa; obuhvata `SELECT`, `INSERT`, `UPDATE` i `DELETE` operacije nad tabelama.

- [03 — Kreiranje tabela, izmena podataka i brisanje zapisa](./03_creating_database_tables_updating_data_deleting_records/README.md) — PostgreSQL par SQLite oblasti 03; teorija i SQL vežbe za svih sedam lekcija su pripremljene. Oblast nema zaseban SQLAlchemy materijal.

- [04 — PostgreSQL operatori](./04_postgresql_operators/README.md) — teorijski par operatora iz SQLite oblasti 04; lekcije se dodaju postepeno, počevši od `BETWEEN`, zatim `IN` i `NOT IN`.

- [SQLAlchemy 2.0 sa PostgreSQL Chinook bazom](./sqlalchemy_postgresql_chinook/README.md) — ORM modeli i Python vežbe koje rade nad PostgreSQL bazom. Fokus je na integraciji sa PostgreSQL specifičnostima i pravilnom mapiranju tipova podataka.

Ova staza je dopuna SQLite kursu, a ne zamena za njega. Za strukturu upita, CTE-jeve, skupovne operacije i opšte razlike između sistema pogledaj i [SQL osnove: od SQLite-a do PostgreSQL-a](../sql_fundamentals_sqlite_to_postgresql/README.md).

---
