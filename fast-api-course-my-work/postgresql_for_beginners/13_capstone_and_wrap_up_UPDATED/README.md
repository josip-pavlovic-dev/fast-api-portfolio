# Oblast 13 — Završni projekat i sledeći koraci

Završna oblast prati SQLite capstone i okuplja veštine iz celog PostgreSQL kursa. Projekat treba da pokaže ne samo da upiti daju rezultate, već i da su model, integritet podataka, migracije, bezbednost, rezervna kopija i način predaje proverljivi.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | Capstone, prvi deo: Brightwater loyalty program | [SQLite capstone, prvi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) |
| 2 | Capstone, drugi deo: predaja zdrave baze | [SQLite capstone, drugi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md) |
| 3 | Sledeći koraci i povezivanje gradiva sa projektima | [SQLite sledeći koraci](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/03_next_steps.md) |

## Očekivani obuhvat projekta

- Koristi Brightwater podatke za poslovni problem, uz upite koji objedinjuju `JOIN`, agregacije, `CASE`, CTE-jeve i prozorske funkcije gde su opravdani.
- Napravi capstone tabele i izmene kroz ponovljive migracije u zasebnoj bazi projekta; sačuvaj `brightwater_postgresql_practice` kao izvor za čitanje i proveru.
- Uključi SQL rešenja, SQLAlchemy 2.0 pristup tamo gde je koristan, testove integriteta, indeksiranje i objašnjenje važnih planova upita.
- Predaja treba da sadrži uputstva za pokretanje, potrebne migracije, postupak backup/restore provere i listu ograničenja; ne uključuj lozinke, tokene ili stvarne tajne.

## Veza sa ranijim oblastima

Projekat zavisi od upita iz oblasti 08, spajanja i analize iz oblasti 09, modelovanja i transakcija iz oblasti 10, modernih mogućnosti iz oblasti 11 i administracije iz oblasti 12. Ovaj README je mapa budućeg capstone-a; projekat i njegove SQL/CLI/SQLAlchemy fajlove kreiraj tek kada korisnik stigne do ove oblasti.
