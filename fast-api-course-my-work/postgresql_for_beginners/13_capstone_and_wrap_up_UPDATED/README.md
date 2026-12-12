# Oblast 13 — Završni projekat i sledeći koraci

Završna oblast prati SQLite capstone i okuplja veštine iz celog PostgreSQL kursa. Projekat treba da pokaže ne samo da upiti daju rezultate, već i da su model, integritet podataka, migracije, bezbednost, rezervna kopija i način predaje proverljivi.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                                           | SQLite izvor                                                                                                                                 |
| --: | --------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [Capstone, prvi deo: Brightwater loyalty program](./01_postgresql_brightwater_loyalty_capstone.md)  | [SQLite capstone, prvi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) |
|   2 | [Capstone, drugi deo: predaja zdrave PostgreSQL baze](./02_postgresql_healthy_database_handover.md) | [SQLite capstone, drugi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md)  |
|   3 | Sledeći koraci i povezivanje gradiva sa projektima                                                  | [SQLite sledeći koraci](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/03_next_steps.md)                                         |

## Status i bezbedan cilj

Lekcija 01 ima [teoriju](./01_postgresql_brightwater_loyalty_capstone.md), [SQL](../sql/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.sql), [psql ulazni fajl](../playground/cli/22_postgresql_brightwater_loyalty_capstone.txt) i [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.py); view se kreira samo u `brightwater_restore_capstone_13_01`. Lekcija 02 ima [teoriju](./02_postgresql_healthy_database_handover.md), [preflight SQL](../sql/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.sql), [verzionisanu migraciju](../sql/13_capstone_and_wrap_up_UPDATED/migrations/1302_0001_add_customer_new_tier.sql), [read-only verifikaciju](../sql/13_capstone_and_wrap_up_UPDATED/03_postgresql_handover_verification.sql), [psql ulazni fajl](../playground/cli/23_postgresql_brightwater_healthy_handover.txt), [backup runner](../playground/cli/24_postgresql_create_capstone_handover_backup.sh), [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.py) i [predložak za predaju](./02_postgresql_handover_note_template.md). Ona koristi zasebnu restore kopiju `brightwater_restore_handover_13_02`; nije kreirana tokom pripreme materijala. `brightwater_postgresql_practice` ostaje read-only, a lekcija 03 ostaje za narednu etapu.

## Očekivani obuhvat projekta

- Koristi Brightwater podatke za poslovni problem, uz upite koji objedinjuju `JOIN`, agregacije, `CASE`, CTE-jeve i prozorske funkcije gde su opravdani.
- Napravi capstone tabele i izmene kroz ponovljive migracije u zasebnoj bazi projekta; sačuvaj `brightwater_postgresql_practice` kao izvor za čitanje i proveru.
- Uključi SQL rešenja, SQLAlchemy 2.0 pristup tamo gde je koristan, testove integriteta, indeksiranje i objašnjenje važnih planova upita.
- Predaja treba da sadrži uputstva za pokretanje, potrebne migracije, postupak backup/restore provere i listu ograničenja; ne uključuj lozinke, tokene ili stvarne tajne.

## Veza sa ranijim oblastima

Projekat zavisi od upita iz oblasti 08, spajanja i analize iz oblasti 09, modelovanja i transakcija iz oblasti 10, modernih mogućnosti iz oblasti 11 i administracije iz oblasti 12. Lekcije se pripremaju jednu po jednu; u ovoj etapi obrađene su lekcije 01–02, svaka u zasebnoj restore kopiji. Izvorna Brightwater baza se ne menja.
