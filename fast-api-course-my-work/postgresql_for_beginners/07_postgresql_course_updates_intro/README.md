# Oblast 07 — Uvod u ažurirani kurs i Brightwater

Ova oblast je most ka ažuriranom delu SQLite kursa, u kojem je Brightwater primarna nastavna baza. PostgreSQL uvodne teme o serveru, konekciji i `psql`-u već pripadaju [oblasti 00](../00_intro/README.md) i [oblasti 01](../01_some_basic_sql_commands/README.md), pa ih ovde treba povezati sa novim okruženjem, a ne ponavljati.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor | Plan obrade |
| -: | --- | --- | --- |
| 1 | Orijentacija u ažuriranoj stazi, bazama i redosledu rada | [Dobro došli u ažurirani kurs](../../sqlite_for_beginners/07_course_updates_intro/01_welcome_to_updated_course.md) | Uvesti Brightwater i objasniti kako se novi deo nadovezuje na stare oblasti. |
| 2 | Gde se SQLite i PostgreSQL koriste | [Šta je SQLite i gde se koristi](../../sqlite_for_beginners/07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.md) | Uputiti na već obrađeni [PostgreSQL uvod](../00_intro/README.md); ne praviti dupliranu lekciju. |
| 3 | Podešavanje klijenta i veze sa PostgreSQL-om | [Podešavanje SQLite-a](../../sqlite_for_beginners/07_course_updates_intro/03_set_up_sqlite.md) | Povezati sa postojećim PostgreSQL 19 okruženjem i uputstvima iz oblasti 00–01. |
| 4 | Povezivanje sa Brightwater PostgreSQL bazom | [Otvaranje Brightwater baze](../../sqlite_for_beginners/07_course_updates_intro/04_open_the_brightwater_database.md) | Prikazati bezbedno povezivanje sa lokalnom radnom kopijom. |
| 5 | Pregled Brightwater šeme u `psql`-u i VS Code-u | [Pregled DB Browser-a](../../sqlite_for_beginners/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md) | Zameniti SQLite-specifični DB Browser pregledom pomoću PostgreSQL alata. |
| 6 | Kreiranje i uklanjanje izolovane PostgreSQL baze | [Kreiranje i brisanje baze](../../sqlite_for_beginners/07_course_updates_intro/06_create_and_delete_database.md) | Objasniti razliku između datoteke SQLite baze i baze unutar PostgreSQL klastera. |

## Fokus oblasti

- PostgreSQL baza `brightwater_postgresql_practice` je već pripremljena na portu `5433`; koristi je za povezivanje i pregled, a ne za ponovno izvršavanje šeme ili uvoznika.
- `psql` meta-komande i rad sa lokalnim klijentom ostaju u CLI materijalima; obični SQL upiti pripadaju SQL skriptama.
- Kreiranje i uklanjanje baze u PostgreSQL-u deluje na nivou klastera. Praktične primere ograniči na izričito izdvojenu probnu bazu; nikada ne usmeravaj `DROP DATABASE` ka Brightwater, Chinook ili bazi aplikacije.
- ORM vežbe nisu potrebne za ovu orijentacionu oblast; SQLAlchemy 2.0 uvod ostaje u odgovarajućim oblastima za upite i izmenu podataka.

PostgreSQL Brightwater šema, tipovi, veza i pravila za postojeću radnu kopiju opisani su u [README-u baze](../brightwater/README.md). Nastavni sadržaj i vežbe za ovu oblast dodavaće se pojedinačno; ovaj README je mapa, ne zamena za lekcije.
