# Oblast 13 — Završni projekat i sledeći koraci

Završna oblast prati SQLite capstone i okuplja veštine iz celog PostgreSQL kursa. Projekat treba da pokaže ne samo da upiti daju rezultate, već i da su model, integritet podataka, migracije, bezbednost, rezervna kopija i način predaje proverljivi.

## Plan lekcija

|   # | Planirana PostgreSQL tema                                                                          | SQLite izvor                                                                                                                                 |
| --: | -------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
|   1 | [Capstone, prvi deo: Brightwater loyalty program](./01_postgresql_brightwater_loyalty_capstone.md) | [SQLite capstone, prvi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) |
|   2 | Capstone, drugi deo: predaja zdrave baze                                                           | [SQLite capstone, drugi deo](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md)  |
|   3 | Sledeći koraci i povezivanje gradiva sa projektima                                                 | [SQLite sledeći koraci](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/03_next_steps.md)                                         |

## Status i bezbedan cilj

Materijal za lekciju 01 je pripremljen: uključuje [teoriju](./01_postgresql_brightwater_loyalty_capstone.md), [SQL](../sql/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.sql), [psql ulazni fajl](../playground/cli/22_postgresql_brightwater_loyalty_capstone.txt) i [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.py). `brightwater_postgresql_practice` ostaje izvor samo za čitanje; view se kreira u zasebnoj kopiji `brightwater_restore_capstone_13_01`, pripremljenoj postojećim backup/restore alatima oblasti 12. Lekcije 02–03 ostaju za naredne etape.

## Očekivani obuhvat projekta

- Koristi Brightwater podatke za poslovni problem, uz upite koji objedinjuju `JOIN`, agregacije, `CASE`, CTE-jeve i prozorske funkcije gde su opravdani.
- Napravi capstone tabele i izmene kroz ponovljive migracije u zasebnoj bazi projekta; sačuvaj `brightwater_postgresql_practice` kao izvor za čitanje i proveru.
- Uključi SQL rešenja, SQLAlchemy 2.0 pristup tamo gde je koristan, testove integriteta, indeksiranje i objašnjenje važnih planova upita.
- Predaja treba da sadrži uputstva za pokretanje, potrebne migracije, postupak backup/restore provere i listu ograničenja; ne uključuj lozinke, tokene ili stvarne tajne.

## Veza sa ranijim oblastima

Projekat zavisi od upita iz oblasti 08, spajanja i analize iz oblasti 09, modelovanja i transakcija iz oblasti 10, modernih mogućnosti iz oblasti 11 i administracije iz oblasti 12. Lekcije se pripremaju jednu po jednu; dok traje ova etapa, radi se samo lekcija 01. Za nju se koristi posebna restore kopija, a ne izvorna Brightwater baza.
