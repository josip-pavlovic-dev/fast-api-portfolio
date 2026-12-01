# SQLite for Beginners

Ovaj folder sadrži nastavne beleške i vežbe za kurs SQLite for Beginners. Materijali su na srpskoj latinici, prilagođeni radu u VS Code-u i dopunjeni savremenim napomenama tamo gde je to važno za ispravno korišćenje SQLite-a.

Cilj je da izgradiš čvrste osnove SQL-a i relacionih baza, a zatim ih povežeš sa SQLAlchemy 2.0 i FastAPI-jem.

## Preporučeni redosled

Prođi oblasti ovim redosledom:

1. [00 — Uvod](./00_intro/README.md)
2. [01 — Osnovne SQLite komande](./01_some_basic_sql_commands/README.md)
3. [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/README.md)
4. [03 — Kreiranje tabela, izmena podataka i brisanje zapisa](./03_creating_database_tables_updating_data_deleting_records/README.md)
5. [04 — Neki SQLite operatori](./04_some_sqlite_operators/README.md)
6. [05 — Spajanje tabela](./05_table_joins/README.md)
7. [06 — SQLite agregatne funkcije](./06_sqlite_aggregate_functions/README.md)

Svaka oblast ima svoj README sa pregledom, ciljevima, važnim rubnim slučajevima i linkovima ka lekcijama. Oblasti 00–06 su pripremljene; dnevni raspored u planu učenja trenutno pokriva uvod, SQLite CLI i oblast 02. Za dalje učenje koristi navedeni redosled oblasti i posebna uputstva u README-u svake oblasti.

## Plan učenja

Za dnevni raspored od četiri sata pogledaj [plan učenja po danima](./plan_ucenja/README.md). Za prioritete i razliku između prenosivih SQL koncepata i SQLite specifičnosti pogledaj [šta je važno naučiti](./plan_ucenja/sta_je_vazno.md).

## Vežbanje u VS Code-u

Koristi folder [`playground/`](./playground/) za svoje `.sql` fajlove i ostale rezultate vežbanja. Možeš da ih organizuješ po lekcijama, na primer `01_select.sql`, `04_order_by.sql` ili `06_where.sql`.

Za pripremu baza, predloženu strukturu fajlova i postupak rada sa vežbama pogledaj [README za playground](./playground/README.md). Originalna nastavna baza nalazi se u `chinook/`; baze u `playground/databases/` su radne kopije i probne baze.

Za upite koji čitaju Chinook podatke, iz root-a repozitorijuma otvori radnu kopiju u read-only režimu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U SQLite shell-u pokreni svoju SQL datoteku pomoću `.read` komande, na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.sql
```

Možeš koristiti i SQLite ekstenziju u VS Code-u. Za vežbe koje menjaju šemu ili podatke izaberi probnu bazu prema uputstvima oblasti; oblast 03 predviđa novu `:memory:` bazu ili praznu `sandbox.db`, ne Chinook bazu. Sačuvaj originalni `chinook/chinook.db` kao referentnu bazu. SQLite datoteke i njihove WAL/journal prateće datoteke u `playground/` isključene su iz Git-a; tvoje `.sql` vežbe ostaju verzionisane.

## Materijali

- [`chinook/chinook.db`](./chinook/chinook.db) — primer baze korišćen u lekcijama.
- [`chinook/ERD.drawio`](./chinook/ERD.drawio) — uređivi dijagram tabela i veza.
- [`chinook/db_schema.jpg`](./chinook/db_schema.jpg) — izvorna slika šeme.
- [`transcripts/`](./transcripts/) — transkripti koji služe kao izvor za nastavne beleške.
- [`playground/`](./playground/) — prostor za tvoje upite i rezultate vežbanja.
- [`sqlalchemy_chinook/`](./sqlalchemy_chinook/README.md) — SQLAlchemy 2.0 modeli i sesija za vežbanje nad Chinook radnom kopijom.
- [`sqlalchemy_brightwater/`](./sqlalchemy_brightwater/README.md) — SQLAlchemy 2.0 modeli i sesija za vežbanje nad Brightwater radnom kopijom.

Materijali trenutno obuhvataju oblasti 00–06: uvod, SQLite CLI, čitanje i manipulisanje podacima, kreiranje i izmenu podataka, operatore, spajanje tabela i agregatne funkcije.
