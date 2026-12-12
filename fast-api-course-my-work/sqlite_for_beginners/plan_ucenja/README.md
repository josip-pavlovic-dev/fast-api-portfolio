# Plan učenja po danima

Prvobitni raspored pokriva uvod, SQLite CLI i oblast 02, počevši od **19. novembra 2026.**, uz planirana četiri sata fokusiranog rada dnevno. Sačuvan je kao istorijski okvir, ne kao dokaz trenutnog napretka.

**Aktuelno stanje — 12. decembar 2026:** PostgreSQL je glavni kurs i sada počinje njegovo proučavanje, prateći redosled iz [PostgreSQL pregleda kursa](../../postgresql_for_beginners/README.md). Materijali tog kursa su završeni; nova PostgreSQL lekcija se ne izrađuje, a pitanja i odgovori beleže se u [PostgreSQL Q&A folderu](../../postgresql_for_beginners/pitanja_i_odgovori_postgresql/). SQLite se nastavlja paralelno kao dopuna i poređenje. Poslednji zabeleženi SQLite napredak je ponavljanje oblasti 02 i početak SQLAlchemy Chinook vežbi; ažuriraj taj status kada se promeni.

Aktuelni redosled, radni ritam i sledeće korake prati u [decembarskom planu](./plan_rada_decembar_2026.md#trenutna-polazna-tačka--12-decembar-2026). SQLite ne mora biti završen pre napredovanja kroz PostgreSQL; poređenje radi uz odgovarajuću temu kada postoji smislen SQLite ekvivalent. Datume prilagođavaj stvarnom tempu.

Za SQLite SQL skripte i lokalne baze koristi [playground](../playground/README.md). Vežbaj na `playground/databases/chinook_practice.db`, a ne na originalnoj bazi. Vežbe koje koriste SQLite CLI komande pokreći u CLI-ju; one nisu obični SQL upiti.

---

## Detaljni plan za decembar 2026

Za aktuelni redosled oblasti, kriterijume razumevanja i faze rada pogledaj [plan rada za decembar](./plan_rada_decembar_2026.md). PostgreSQL određuje glavni tok učenja; SQLite se koristi paralelno za ponavljanje i poređenje. Za preporučenu dubinu pojedinih tema pogledaj [šta je važno naučiti](./sta_je_vazno.md).

Planirani fokus ostaje četiri sata dnevno. Kratke pauze pravi između blokova i ne računaj ih u četiri sata.

---

## Ritam za svaki dan — 4 sata

| Vreme   | Aktivnost                                                                                                                 |
| ------- | ------------------------------------------------------------------------------------------------------------------------- |
| 30 min  | Priseti se gradiva, prvo iz glavne PostgreSQL staze, i postavi cilj dana.                                                 |
| 60 min  | Prouči PostgreSQL lekciju i zapiši ključne pojmove i pitanja.                                                             |
| 120 min | Samostalno rešavaj PostgreSQL vežbe u odgovarajućem playground-u; to je glavni praktični blok.                            |
| 30 min  | Uporedi istu nameru sa SQLite-om kada postoji smislen ekvivalent, proveri rezultate i zabeleži pitanje ili sledeći korak. |

Ako tema nema smislen SQLite ekvivalent, iskoristi završni blok za dodatnu proveru PostgreSQL rešenja ili zapis pitanja u odgovarajući Q&A fajl.

**NAPOMENA:** Ne preskači vežbe da bi završio sa čitanjem teorije ranije. Cilj je da samostalno napišeš i proveriš upite!

---

## Raspored

| Dan i datum                       | Fokus i materijali                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| --------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **1 — četvrtak, 19. novembar**    | Upoznavanje sa SQLite-om i primer bazom: [Šta je SQLite](../00_intro/01_what_is_sqlite.md) i [Povezivanje primer baze sa SQLite-om](../00_intro/02_attaching_sample_database_to_sqlite.md). Otvori Chinook kopiju, pregledaj tabele i uporedi ih sa [ERD dijagramom](../chinook/ERD.drawio).                                                                                                                                                                                                                                                                                                                               |
| **2 — petak, 20. novembar**       | Konekcije i relacioni pojmovi: [Povezivanje sa SQLite bazom](../00_intro/03_how_to_connect_to_sqlite.md) i [Osnovni pojmovi baza podataka](../00_intro/04_database_concepts.md). Pronađi primere tabela, redova, kolona i veza u Chinook bazi.                                                                                                                                                                                                                                                                                                                                                                             |
| **3 — subota, 21. novembar**      | SQLite komandni alat: [Šta je `sqlite3` alat](../01_some_basic_sql_commands/01_what_is_sqlite3_tool.md). Vežbaj otvaranje baze, proveru putanje i razliku između trajne i privremene baze.                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| **4 — nedelja, 22. novembar**     | Pregled baze kroz CLI: [Često korišćene SQLite komande](../01_some_basic_sql_commands/02_some_commonly_used_sqlite3_commands.md). Vežbaj `.tables`, `.schema`, `.mode`, `.headers`, `.read`, `.once` i `.output`.                                                                                                                                                                                                                                                                                                                                                                                                          |
| **5 — ponedeljak, 23. novembar**  | Izvoz i obnavljanje: [SQLite `.dump` komanda](../01_some_basic_sql_commands/03_sqlite_dump_command.md). Napravi dump, vrati ga u novu lokalnu bazu i uporedi dump sa kopijom baze. Ne prepisuj originalni Chinook fajl.                                                                                                                                                                                                                                                                                                                                                                                                    |
| **6 — utorak, 24. novembar**      | Osnove `SELECT`: [SQLite `SELECT` naredba](../02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md) i [Upit nad svim kolonama](../02_retriving_data_and_manipulating_data/02_querying_data_from_all_columns_in_a_table.md). Vežbaj čitanje rezultata i izbor tabele.                                                                                                                                                                                                                                                                                                                                      |
| **7 — sreda, 25. novembar**       | Izbor i redosled kolona: [Odabir konkretnih kolona](../02_retriving_data_and_manipulating_data/03_querying_data_from_specific_columns_in_a_table.md) i [Sortiranje pomoću `ORDER BY`](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md). Napiši upite sa više ključeva sortiranja.                                                                                                                                                                                                                                                                                                      |
| **8 — četvrtak, 26. novembar**    | Jedinstvene vrednosti i uslovi: [`DISTINCT`](../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md) i [`WHERE`](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md). Kombinuj poređenja i uslove, a rezultate proveri u bazi.                                                                                                                                                                                                                                                                                                                   |
| **9 — petak, 27. novembar**       | Nedostajuće vrednosti: [Prepoznavanje `NULL` vrednosti](../02_retriving_data_and_manipulating_data/07_identifying_null_values.md). Uporedi `NULL`, prazan tekst i obične vrednosti; reši vežbe za `Company` i `Composer`.                                                                                                                                                                                                                                                                                                                                                                                                  |
| **10 — subota, 28. novembar**     | SQLite tipovi: [SQLite tipovi podataka](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md). Proveri `typeof()`, afinitet tipova i razliku između običnih i `STRICT` tabela. Ponovi primere bez menjanja Chinook šeme.                                                                                                                                                                                                                                                                                                                                                                                    |
| **11 — nedelja, 29. novembar**    | Čitljivi rezultati i reference na tabele: [SQLite aliasi](../02_retriving_data_and_manipulating_data/09_sqlite_aliases.md). Vežbaj alias kolone i tabele, pa ponovi teme koje su ti bile najteže.                                                                                                                                                                                                                                                                                                                                                                                                                          |
| **12 — ponedeljak, 30. novembar** | Ponavljanje oblasti 02: izbor kolona, `WHERE`, `DISTINCT`, `IS NULL`, `ORDER BY` i aliasi nad tabelama `customers`, `tracks` i `albums`, uz povezivanje SQL upita sa SQLAlchemy izrazima.                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| **Raniji zapis od 2. decembra**   | Ponavljanje oblasti 02 i 03 tada je bilo zabeleženo kao završeno. **Poslednji zabeleženi SQLite status od 4. decembra:** oblast 02 se ponavlja, a SQLAlchemy Chinook vežbe tek počinju. Za trenutno stanje i glavni PostgreSQL redosled prati [decembarski plan](./plan_rada_decembar_2026.md#trenutna-polazna-tačka--12-decembar-2026). Oblast 03 ima [SQL vežbe](../playground/sql/03_creating_database_tables_updating_data_deleting_records/), [teoriju](../03_creating_database_tables_updating_data_deleting_records/README.md) i izolovane SQLAlchemy primere u lekcijama, bez zasebnog Chinook playground foldera. |

---

### Kako su korišćene baze

Primeri iz **oblasti 02** se izvršavaju nad radnom [Chinook kopijom](../playground/databases/chinook_practice.db) kursne baze `chinook` preko `read-only` konekcije.

Iz korena REPO-a:

```bash
INPUTRC="$HOME/.config/sqlite-cli/sqlite3-inputrc" rlwrap -a -N -c -i -A -f "$HOME/.config/sqlite-cli/sqlite3
-completions" sqlite3 -cmdline-edit off -readonly ./fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U **oblasti 03** primeri koji kreiraju tabele ili menjaju podatke koriste zasebnu memorijsku bazu, a ne postojeću Chinook bazu. Detalji su u [SQLAlchemy Chinook vodiču](../sqlalchemy_chinook/README.md#kako-su-podeljeni-sql-i-sqlalchemy-playground).

**Sledeće:** započni PostgreSQL kurs njegovom prvom oblašću, a SQLite nastavi od poslednje zabeležene tačke u oblasti 02 i SQLAlchemy Chinook vežbama. Zatim nastavi PostgreSQL redom, uz SQLite poređenje kada obrađuješ odgovarajuću temu; ne čekaj da se završi ceo SQLite kurs.

---

## Pravila napretka

- Reši vežbe pre nego što pogledaš primere ponovo; zatim proveri rezultat izvršavanjem upita.
- Ako ne završiš gradivo za četiri sata, nastavi ga sledećeg dana i pomeri datume. Razumevanje je važnije od praćenja kalendara.
- Sačuvaj vežbe u odgovarajućim PostgreSQL i SQLite playground fajlovima i dodaj kratku napomenu o greškama koje si ispravio.
- Redovno proveravaj rezultate i beleži nejasnoće: PostgreSQL pitanja idu u PostgreSQL Q&A folder, a SQLite pitanja u postojeći SQLite Q&A folder.
- Pre prelaska na narednu PostgreSQL oblast proveri razumevanje; nedovršena SQLite paralelna vežba nije uslov za napredovanje.

---
