# Oblast 07 — Uvod u ažurirani SQLite kurs

Ova oblast otvara ažurirani deo kursa i uvodi Brightwater kao glavni poslovni primer, alate i način rada. U odnosu na ranije lekcije sa Chinook bazom, sada će Brightwater biti primarna baza, a Chinook ostaje sekundaran za poređenje.

## Ciljevi

- Razumeti gde se SQLite uklapa kao sistem baze podataka i kako se razlikuje od zasebnog serverskog DBMS-a.
- Pripremiti lokalno SQLite okruženje i otvoriti Brightwater bazu kroz CLI, DB Browser i VS Code.
- Upoznati strukturu Brightwater skupa podataka i pravila bezbednog rada sa bazama.
- Razlikovati otvaranje postojeće baze od pravljenja nove; vežba kreiranja i zatvaranja baze koristi izolovanu memorijsku konekciju.

## Lekcije i praktični primeri

1. [Dobrodošlica u ažurirani SQLite kurs](./01_welcome_to_updated_course.md) — [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/01_welcome_to_updated_course.py).
2. [Šta je SQLite i gde se koristi](./02_what_sqlite_is_and_where_it_is_used.md) — [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.py).
3. [Priprema SQLite alata i prvi upit](./03_set_up_sqlite.md) — [SQL skripta](../playground/sql/07_course_updates_intro/03_set_up_sqlite.sql) i [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/03_set_up_sqlite.py).
4. [Upoznavanje Brightwater baze](./04_open_the_brightwater_database.md) — [SQL skripta](../playground/sql/07_course_updates_intro/04_open_the_brightwater_database.sql) i [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/04_open_the_brightwater_database.py).
5. [Pregled baze: od DB Browser-a do VS Code-a](./05_tour_of_DB_browser_for_SQlite.md) — [SQL skripta](../playground/sql/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.sql), [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.py) i [SQLite CLI vodič](../playground/cli/05_brightwater_cli_setup_and_tour.txt).
6. [Kreiranje i brisanje SQLite baze](./06_create_and_delete_database.md) — [SQL skripta](../playground/sql/07_course_updates_intro/06_create_and_delete_database.sql), [SQLAlchemy primer](../sqlalchemy_brightwater/playground/07_course_updates_intro/06_create_and_delete_database.py) i [CLI vežba sa memorijskom bazom](../playground/cli/06_create_delete_in_memory_database.txt).

Lekcijama 01–02 odgovaraju SQLAlchemy primeri; pripremljene SQL skripte u `playground/sql/07_course_updates_intro/` počinju od lekcije 03.

## Prateći materijali

- [Uputstvo uz priložene kursne fajlove](./SQLite_course_lesson_files/READ%20ME%20FIRST.txt) objašnjava namenu Brightwater baze, vodiča, skripti, projektnih zadataka i odgovora.
- [Brightwater radna kopija i lokalne baze](../playground/databases/README.md) objašnjavaju kako se bezbedno koriste i pripremaju lokalne baze.
- [README za SQL playground](../playground/README.md) opisuje organizaciju i način pokretanja SQL vežbi.
- [README za SQLAlchemy Brightwater](../sqlalchemy_brightwater/README.md) sadrži uputstva za pokretanje Python primera iz korena repozitorijuma.
- Uparena [PostgreSQL oblast 07](../../postgresql_for_beginners/07_postgresql_course_updates_intro/README.md) poredi okruženje i ulogu Brightwater baze u oba sistema.

## Baza i bezbedan način rada

Izvorni [brightwater.db](./SQLite_course_lesson_files/brightwater.db) je neizmenljiva kursna referenca. Za čitanje koristi lokalnu [brightwater_practice.db](../playground/databases/brightwater_practice.db) kroz read-only konekciju; ako radna kopija ne postoji, prati postupak u README-u lokalnih baza i ne prepisuj postojeći fajl.

Lekcija 06 koristi novu `:memory:` konekciju za demonstraciju nastanka baze. Njeno zatvaranje uklanja tu privremenu bazu; ne briši postojeći `.db` fajl, radnu kopiju niti kursni resurs. Za SQL vežbe u editoru pokreći pojedinačne upite preko **Run Selected Query** i proveri da je otvorena odgovarajuća baza.

Sledeća oblast je [08 — Upiti nad podacima](../08_querying_data_UPDATED/README.md).
