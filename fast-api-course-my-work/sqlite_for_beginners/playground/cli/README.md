# SQLite CLI — vežbe i beleške

Ovaj folder sadrži skripte za **SQLite komandni alat** `sqlite3`. One prate teoriju i dopunjuju [SQL playground](../README.md): pored SQL upita sadrže i CLI dot-komande poput `.tables`, `.schema` i `.read`. Nastavak `.txt` ne znači da je fajl namenjen Bash-u ili Python-u.

## Pregled vežbi

| Fajl                                                                                       | Tema i veza sa lekcijom                                                                                                                                     | Gde se pokreće                      |
| ------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------- |
| [01_what_is_sqlite3_tool.txt](./01_what_is_sqlite3_tool.txt)                               | [`sqlite3` alat](../../01_some_basic_sql_commands/01_what_is_sqlite3_tool.md), pregled baze i `PRAGMA`                                                      | Chinook radna kopija, read-only     |
| [02_some_commonly_used_sqlite3_commands.txt](./02_some_commonly_used_sqlite3_commands.txt) | [Česte CLI komande](../../01_some_basic_sql_commands/02_some_commonly_used_sqlite3_commands.md), formatiranje i prazan rezultat                             | Chinook radna kopija, read-only     |
| [03_sqlite_dump_command.txt](./03_sqlite_dump_command.txt)                                 | [`.dump` i provera baze](../../01_some_basic_sql_commands/03_sqlite_dump_command.md); stvarni dump radi se odvojeno prema lekciji                           | Chinook radna kopija, read-only     |
| [04_sqlite_schema_and_drop_table.txt](./04_sqlite_schema_and_drop_table.txt)               | Pregled šeme i `DROP TABLE`/`ROLLBACK` za [oblast 03](../../03_creating_database_tables_updating_data_deleting_records/README.md)                           | Nova, prazna `:memory:` konekcija   |
| [05_brightwater_cli_setup_and_tour.txt](./05_brightwater_cli_setup_and_tour.txt)           | [Otvaranje](../../07_course_updates_intro/03_set_up_sqlite.md) i [pregled Brightwater-a](../../07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md) | Brightwater radna kopija, read-only |
| [06_create_delete_in_memory_database.txt](./06_create_delete_in_memory_database.txt)       | [Kreiranje i brisanje baze](../../07_course_updates_intro/06_create_and_delete_database.md), tabela i transakcija                                           | Nova, prazna `:memory:` konekcija   |

Skripte 04–06 sadrže i `.read` komande za odgovarajuće SQL fajlove. Skripte 04 i 06 kreiraju tabele i podatke u otvorenoj konekciji: **ne pokreći ih nad postojećom bazom**, čak ni nad `sandbox.db`. One ne otvaraju memorijsku bazu same; najpre je otvori kako je opisano ispod.

---

## Kako pokrenuti skriptu

Sve komande pretpostavljaju da si u **korenu repozitorijuma**. Najpre u Bash terminalu otvori Chinook radnu kopiju samo za čitanje:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U SQLite promptu proveri `.databases`, a zatim učitaj, na primer, prvi fajl:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/01_what_is_sqlite3_tool.txt
```

Za skriptu 05 umesto toga otvori Brightwater:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Za skriptu 04 ili 06 pokreni **novu** CLI sesiju u memoriji:

```bash
sqlite3 :memory:
```

Zatim u njenom SQLite promptu učitaj željeni fajl:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/06_create_delete_in_memory_database.txt
```

Za skriptu 04 zameni putanju odgovarajućim imenom iz tabele. `.read` izvršava **ceo fajl u trenutno otvorenoj konekciji**, uključujući eventualne ugnježdene `.read` komande; putanje u ovim primerima su relativne prema radnom direktorijumu CLI procesa. Pregledaj sadržaj i proveri konekciju pre pokretanja. Izađi iz CLI-ja sa `.quit`; zatvaranjem memorijske konekcije nestaju njeni podaci.

---

## Bezbednost i razlike među komandama

- Dot-komande pripadaju SQLite CLI-ju i ne završavaju se tačka-zarezom; SQL naredbe poput `SELECT` i `PRAGMA` završavaju se sa `;`.

- `-readonly` odbija upis u glavnu otvorenu bazu, ali `.output` i `.once` mogu pisati u zaseban fajl. Proveri odredište pre izvoza i ne prepisuj postojeći fajl.

- Primeri sa `CREATE`, `DROP`, `INSERT` ili `ROLLBACK` u skriptama 04 i 06 namenjeni su samo svežoj memorijskoj bazi. `ROLLBACK` ne poništava već potvrđen `COMMIT`.

- Čuvaj referentne i postojeće radne baze; njihove izmene ili zamenu ne radi bez izričitog dogovora. Priprema i namena kopija opisane su u [uputstvu za baze](../databases/README.md).

- CLI i Python mogu koristiti različite verzije SQLite biblioteke. Proveri `SELECT sqlite_version();` u klijentu u kojem radiš.

---
