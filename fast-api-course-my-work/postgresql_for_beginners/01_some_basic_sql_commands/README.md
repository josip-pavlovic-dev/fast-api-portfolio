# Oblast 01 — Osnovne `psql` komande

Ova oblast prati CLI ciljeve [SQLite oblasti 01](../../sqlite_for_beginners/01_some_basic_sql_commands/README.md), ali koristi PostgreSQL klijentski alat `psql`. Naučićeš da razlikuješ SQL koji se šalje serveru od `psql` meta-komandi koje izvršava klijent, da se krećeš kroz interaktivnu sesiju i da pokrećeš pregledane skripte.

PostgreSQL komande ove oblasti nisu SQL upiti za folder [`sql/`](../sql/README.md): `psql` meta-komande i pomoćni alati kao `pg_dump` rade iz terminala ili `psql` klijenta. Za čiste SQL provere pogledaj skripte [oblasti 00](../sql/00_intro/).

## Plan lekcija

| #   | Lekcija                                         | Veza sa SQLite oblašću 01                                          | Status                                      |
| --- | ----------------------------------------------- | ------------------------------------------------------------------ | ------------------------------------------- |
| 1   | [Šta je `psql` alat](./01_what_is_psql_tool.md) | SQLite CLI, prompt i SQL naspram komandi alata                     | Pripremljena za proveru                     |
| 2   | Često korišćene `psql` meta-komande             | Pomoć, pregled objekata, izlaz i čitanje skripti                   | Priprema se nakon provere prethodne lekcije |
| 3   | Izvoz i vraćanje PostgreSQL baze                | PostgreSQL `pg_dump`/`pg_restore` naspram SQLite `.dump`/`.backup` | Priprema se nakon provere prethodne lekcije |

Ne postoje prazni fajlovi za planirane lekcije; dodavaće se pojedinačno nakon provere prethodne.

## CLI vežbe

Prva vežba je [05_what_is_psql_tool.txt](../playground/cli/05_what_is_psql_tool.txt). Ona pokreće `psql` meta-komande za pomoć i konekciju, a zatim izvršava samo upite za čitanje nad bazom `sql_learning` u PostgreSQL 19 klasteru na portu `5433`.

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
