# SQLite for Beginners

Ovaj folder sadrži nastavne beleške i vežbe za kurs SQLite for Beginners. Materijali su na srpskoj latinici, prilagođeni radu u VS Code-u i dopunjeni savremenim napomenama tamo gde je to važno za ispravno korišćenje SQLite-a.

Cilj je da izgradiš čvrste osnove SQL-a i relacionih baza, a zatim ih povežeš sa SQLAlchemy 2.0 i FastAPI-jem.

---

## Preporučeni redosled

Prođi oblasti ovim redosledom:

1. [00 — Uvod](./00_intro/README.md)
2. [01 — Osnovne SQLite komande](./01_some_basic_sql_commands/README.md)
3. [02 — Čitanje i manipulisanje podacima](./02_retriving_data_and_manipulating_data/README.md)
4. [03 — Kreiranje tabela, izmena podataka i brisanje zapisa](./03_creating_database_tables_updating_data_deleting_records/README.md)
5. [04 — Neki SQLite operatori](./04_some_sqlite_operators/README.md)
6. [05 — Spajanje tabela](./05_table_joins/README.md)
7. [06 — SQLite agregatne funkcije](./06_sqlite_aggregate_functions/README.md)

Ovo je **stari deo kursa**: završi oblasti 00–06 na Chinook bazi pre prelaska na ažurirani deo. Svaka od ovih oblasti ima svoj README sa pregledom i linkovima ka lekcijama.

Zatim nastavi sa ažuriranim delom kursa:

8. [07 — Uvod u ažurirani kurs](./07_course_updates_intro/) — upoznavanje Brightwater baze i alata.
9. [08 — Upiti nad podacima](./08_querying_data_UPDATED/) — filtriranje, funkcije i prvi projekat.
10. [09 — Spajanja i relacije](./09_joining_and_relationships_UPDATED/) — JOIN, agregati, podupiti, CTE, skupovne operacije i drugi projekat.

Za oblasti 07–09 teorijske lekcije, SQL i SQLAlchemy primeri su pripremljeni. Primarna baza je Brightwater, a Chinook je sekundarna baza za poređenje. Uvodne i CLI vežbe ponekad koriste zasebnu memorijsku bazu, što je naznačeno uz konkretnu vežbu.

Folderi [10](./10_building_and_changing_data_UPDATED/), [11](./11_modern_SQLite_UPDATED/), [12](./12_DB_administration_looking_after_a_DB_UPDATED/) i [13](./13_capstone_and_wrap_up_UPDATED/) sadrže **prazne fajlove lekcija** za kasniji rad, a ne gotovu teoriju ili vežbe. Dnevni raspored u planu učenja trenutno pokriva uvod, SQLite CLI i oblast 02.

---

## Plan učenja

Za dnevni raspored od četiri sata pogledaj [plan učenja po danima](./plan_ucenja/README.md). Za prioritete i razliku između prenosivih SQL koncepata i SQLite specifičnosti pogledaj [šta je važno naučiti](./plan_ucenja/sta_je_vazno.md).

---

## Vežbanje u VS Code-u

Koristi folder [`playground/`](./playground/) za svoje `.sql` fajlove i ostale rezultate vežbanja. Možeš da ih organizuješ po lekcijama, na primer `01_select.sql`, `04_order_by.sql` ili `06_where.sql`.

Za pripremu baza, predloženu strukturu fajlova i postupak rada sa vežbama pogledaj [README za playground](./playground/README.md). Referentne baze su u `chinook/` i kursnim materijalima oblasti 07; u `playground/databases/` nalaze se lokalne radne kopije i probne baze.

Za upite koji čitaju Chinook podatke, iz root-a repozitorijuma otvori radnu kopiju u read-only režimu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U SQLite shell-u pokreni svoju SQL datoteku pomoću `.read` komande, na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.sql
```

Za Brightwater upite koristi zasebnu read-only konekciju:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Možeš koristiti i SQLite ekstenziju u VS Code-u, ali proveri koju bazu i režim pristupa koristi: sam editor ne garantuje read-only vezu. Vežbe koje menjaju šemu ili podatke radi u novoj `:memory:` bazi ili namenskoj probnoj bazi prema uputstvu lekcije; postojeće baze ne menjaj i ne prepisuj bez prethodnog izričitog dogovora. SQLite datoteke i njihove WAL/journal prateće datoteke u `playground/` isključene su iz Git-a; `.sql` vežbe ostaju verzionisane.

---

## Materijali

- [`chinook/chinook.db`](./chinook/chinook.db) — primer baze korišćen u lekcijama.
- [`chinook/ERD.drawio`](./chinook/ERD.drawio) — uređivi dijagram tabela i veza.
- [`chinook/db_schema.jpg`](./chinook/db_schema.jpg) — izvorna slika šeme.
- [Brightwater i priloženi kursni materijali](./07_course_updates_intro/SQLite_course_lesson_files/) — referentna baza, vodiči, SQL primeri i projektni zadaci.

- [`transcripts/`](./transcripts/) — transkripti koji služe kao izvor za nastavne beleške.
- [`pitanja_i_odgovori/`](./pitanja_i_odgovori/) — dnevni odgovori i dodatna objašnjenja.
- [`playground/`](./playground/) — prostor za tvoje upite i rezultate vežbanja.
- [CLI vežbe](./playground/cli/README.md) — kada i kako učitati `.txt` skripte u SQLite komandni alat.
- [Lokalne baze](./playground/databases/README.md) — namena baza i bezbedna priprema radnih kopija.
- [`sqlalchemy_chinook/`](./sqlalchemy_chinook/README.md) — modeli, sesija i izvršivi primeri za oblasti 02, 04, 05 i 06; oblast 03 ima izolovane primere u teoriji.

- [`sqlalchemy_brightwater/`](./sqlalchemy_brightwater/README.md) — modeli, sesija i izvršivi primeri za lekcije oblasti 07–09.

---
