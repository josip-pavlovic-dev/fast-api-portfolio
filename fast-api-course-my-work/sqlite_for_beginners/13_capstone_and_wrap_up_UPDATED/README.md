# Oblast 13 — Capstone i završni koraci

Ova završna oblast primenjuje Brightwater upite u poslovnom zadatku, a zatim ih povezuje sa zdravljem baze, performansama, migracijom, backup/restore i dokumentovanom predajom. Završna lekcija pomaže da od capstone iskustva napraviš sledeći plan učenja i portfolio korake.

## Lekcije i prateći materijali

|   # | Lekcija                                                                                                                   | SQL                                                                                                                                           | CLI                                                                                    | SQLAlchemy 2.0                                                                                                                                        |
| --: | ------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [Brightwater Loyalty Programme — analiza i predlog novih tierova](./01_capstone_part_1_brightwaters_loyalty_programme.md) | [SQL upiti i loyalty view](../playground/sql/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.sql)           | [Capstone CLI](../playground/cli/22_brightwater_loyalty_capstone.txt)                  | [SQLAlchemy primer](../sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.py)        |
|   2 | [Predaja zdrave Brightwater baze](./02_capstone_part_2_hand_over_a_healthy_database.md)                                   | [Health check, index i migration demo](../playground/sql/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.sql) | [Healthy database handover CLI](../playground/cli/23_brightwater_healthy_handover.txt) | [SQLAlchemy handover primer](../sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.py) |
|   3 | [Sledeći koraci](./03_next_steps.md)                                                                                      | —                                                                                                                                             | —                                                                                      | —                                                                                                                                                     |

Prvi deo odgovara na poslovno pitanje o postojećim loyalty tierovima: definiše realnu prodaju, rangira kupce, poredi postojeće tierove sa potrošnjom, predlaže Gold/Silver/Bronze granice i pravi ponovo upotrebljiv `v_loyalty_proposal` view. Drugi deo priprema zasebnu bazu za predaju: proverava integritet, plan upita i indekse, primenjuje verzionisanu rebuild migraciju, proverava backup/restore i dokumentuje WAL i operativni handover. Treći deo zatvara SQLite kurs i predlaže naredne korake.

## Redosled rada i bezbednost baze

1. Za lekciju 13/01 koristi svežu radnu kopiju `playground/capstone/13_01/brightwater_capstone.db`; izvorni `brightwater.db` ostaje neizmenjen.
2. Za lekciju 13/02 napravi drugu, svežu kopiju `playground/capstone/13_02/brightwater_handover.db`. Migracija očekuje `PRAGMA user_version = 0`, zato nemoj kao njen ulaz koristiti kopiju iz 13/01 ili već migriranu bazu.
3. Pokreni primere samo nad odgovarajućom radnom kopijom. Pre izvršavanja proveri aktivnu putanju, `PRAGMA integrity_check` i verziju baze.
4. Sačuvaj stvarne rezultate u handover template-u; primeri i očekivani brojevi ne zamenjuju proveru nad tvojom kopijom.

SQLite kursni izvor je [Brightwater `brightwater.db`](../07_course_updates_intro/SQLite_course_lesson_files/brightwater.db). To je referentna datoteka, ne capstone cilj. Radne kopije za 13/01 i 13/02 su odvojene od `brightwater_practice.db`, Chinook kopija i jedna od druge. Nemoj prepisivati postojeći capstone fajl bez namernog resetovanja; za ponovni prolaz napravi novu kopiju izvora u odgovarajućem folderu.

## Pokretanje

Sve komande pretpostavljaju da je trenutni direktorijum koren repozitorijuma. Kreiraj radnu kopiju samo ako ciljni fajl još ne postoji; ako već postoji, proveri da li želiš da nastaviš sa njom ili da napraviš novu, a ne da je slepo prepisuješ.

Primer za prvi deo:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01
cp fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
```

U SQLite CLI promptu pokreni:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/22_brightwater_loyalty_capstone.txt
```

Za drugi deo napravi posebnu svežu kopiju u `playground/capstone/13_02/brightwater_handover.db`, pa učitaj [23_brightwater_healthy_handover.txt](../playground/cli/23_brightwater_healthy_handover.txt) ili prateću SQL/SQLAlchemy vežbu prema uputstvima lekcije 13/02.

SQLAlchemy primeri pokreću se iz korena repozitorijuma preko `.venv` interpretera:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.py
```

Za lekciju 13/02 promeni putanju na `02_capstone_part_2_hand_over_a_healthy_database.py`; taj primer koristi zasebnu `13_02` kopiju. SQL skripte imaju `-- @block` oznake: u SQLTools-u pokreći pojedinačne upite sa **Run Selected Query**, a SQLite dot-komande (`.read`, `.restore`) izvršavaj isključivo kroz SQLite CLI.

## Izvorni kursni materijali

- [Capstone brief](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_brief.txt) definiše poslovne zadatke i produkcioni handover.
- [Handover note template](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_handover_note_template.txt) popunjava se stvarnim rezultatima lekcije 13/02.
- [Transkript 13/01](../transcripts/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme_transcript.txt) i [transkript 13/02](../transcripts/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database_transcript.txt) prate video materijal.
- Originalni kursni primeri su [SQL za loyalty capstone](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/45_capstone_part1.sql), [SQL za handover](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/46_capstone_part2_terminal.sql) i [migration_001.sql](../07_course_updates_intro/SQLite_course_lesson_files/migration_001.sql).

Za PostgreSQL parove lekcija i razlike u radu sa server bazom pogledaj [PostgreSQL oblast 13](../../postgresql_for_beginners/13_capstone_and_wrap_up_UPDATED/README.md). Za pregled svih SQLite oblasti vrati se na [glavni SQLite README](../README.md).
