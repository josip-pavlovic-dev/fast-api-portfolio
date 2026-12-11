# Oblast 01 — Osnovne `psql` komande

Ova oblast prati CLI ciljeve [SQLite oblasti 01](../../sqlite_for_beginners/01_some_basic_sql_commands/README.md), ali koristi PostgreSQL klijentski alat `psql`. Naučićeš da razlikuješ SQL koji se šalje serveru od `psql` meta-komandi koje izvršava klijent, da se krećeš kroz interaktivnu sesiju i da pokrećeš pregledane skripte.

PostgreSQL komande ove oblasti nisu SQL upiti za folder [`sql/`](../sql/README.md): meta-komande kao `\dt` izvršava `psql`, a pomoćni alati kao `pg_dump` pokreću se odvojeno iz terminala. Za čiste SQL provere pogledaj skripte [oblasti 00](../sql/00_intro/).

## Plan lekcija

| #   | Lekcija                                                                         | Veza sa SQLite oblašću 01                                          | Status                  |
| --- | ------------------------------------------------------------------------------- | ------------------------------------------------------------------ | ----------------------- |
| 1   | [Šta je `psql` alat](./01_what_is_psql_tool.md)                                 | SQLite CLI, prompt i SQL naspram komandi alata                     | Pripremljena za proveru |
| 2   | [Često korišćene `psql` meta-komande](./02_commonly_used_psql_meta_commands.md) | Pregled objekata, izlaz i čitanje skripti                          | Pripremljena za proveru |
| 3   | [Izvoz i vraćanje PostgreSQL baze](./03_postgresql_dump_and_restore.md)         | PostgreSQL `pg_dump`/`pg_restore` naspram SQLite `.dump`/`.backup` | Pripremljena za proveru |

## CLI vežbe

Prva vežba je [05_what_is_psql_tool.txt](../playground/cli/05_what_is_psql_tool.txt); druga je [06_common_psql_meta_commands.txt](../playground/cli/06_common_psql_meta_commands.txt). Vežba 05 koristi `sql_learning`, a vežba 06 koristi postojeću `chinook_postgresql_practice` bazu za pregled `public` šeme. Obe su read-only; CSV primer u drugoj vežbi šalje redove na standardni izlaz i ne pravi fajl. Treća lekcija koristi Bash terminalske alate `pg_dump`, `pg_restore` i `createdb`, pa su bezbedan postupak i komande objašnjeni u samoj [lekciji 03](./03_postgresql_dump_and_restore.md), a ne u `psql` `.txt` skripti.

Iz korena repozitorijuma poveži se sa bazom i učitaj vežbu:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

```text
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
```

Možeš je pokrenuti i direktno iz terminala:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
```

Skripta sadrži `psql` meta-komande, zato je pokreni kroz `psql`, ne kao Bash skriptu ili SQLTools upit.

Za drugu vežbu poveži se sa Chinook bazom, jer `sql_learning` nema kursne `artists` tabele:

```bash
psql -X -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/06_common_psql_meta_commands.txt
```
