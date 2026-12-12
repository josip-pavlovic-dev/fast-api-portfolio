# Beleška o predaji PostgreSQL Brightwater baze

Popuni ovaj izveštaj nakon izvršavanja lekcije 13/02. Unesi samo proverene rezultate; za korak koji nije izvršen napiši „nije provereno”. Ne unosi lozinke, tokene, connection string tajne ili podatke koji nisu potrebni za predaju.

## 1. Okruženje i verzija

| Polje                           | Vrednost                             |
| ------------------------------- | ------------------------------------ |
| Izvorna baza — samo za čitanje  | `brightwater_postgresql_practice`    |
| Radna restore baza              | `brightwater_restore_handover_13_02` |
| PostgreSQL major verzija / port | PostgreSQL 19 / `5433`               |
| Datum provere                   |                                      |
| Osoba koja je proveru izvršila  |                                      |
| Handover timu / korisniku       |                                      |

## 2. Početno stanje i health provere

| Provera                   |                             Očekivano za kursni snapshot | Stvarni rezultat |
| ------------------------- | -------------------------------------------------------: | ---------------- |
| `customers`               |                                                      500 |                  |
| `orders`                  |                                                     3413 |                  |
| `order_items`             |                                                     6826 |                  |
| Najnoviji `order_date`    |                                             `2026-10-31` |                  |
| FK anti-join provere      |                                               0 siročadi |                  |
| Nevalidirani constraint-i |                                                        0 |                  |
| `pg_amcheck`              | Nije pokrenut u ovoj vežbi; ne instalirati bez odobrenja |                  |

Ove SQL provere ne predstavljaju potpunu potvrdu fizičkog integriteta PostgreSQL klastera. Zabeleži odvojeno svaki dodatni administratorom odobren alat i njegov izlaz.

## 3. Migracija i indeks

| Polje                           | Vrednost                                                                            |
| ------------------------------- | ----------------------------------------------------------------------------------- |
| Migracija                       | `13_02_001`                                                                         |
| Tabela evidencije               | `public.course_migration_history`                                                   |
| Očekivani broj tierova          | 359 Bronze, 103 Silver, 11 Gold, 27 `NULL`                                          |
| Očekivani broj redova u view-u  | 473                                                                                 |
| Indeks                          | `ix_orders_order_date_customer_id`                                                  |
| Indeks na                       | `orders(order_date, customer_id)`                                                   |
| `ANALYZE public.orders` izvršen |                                                                                     |
| Plan pre/posle                  | Zabeleži stvarni plan; sekvencijalno čitanje može biti racionalno za mali snapshot. |

`new_tier` je predlog; migracija ne menja postojeći `loyalty_tier`. Pre upotrebe tierova u aplikaciji potrebna je poslovna potvrda politike za kupce bez kupovine u periodu.

## 4. Backup i restore proba

| Polje                    | Pre migracije      | Posle migracije   |
| ------------------------ | ------------------ | ----------------- |
| Backup label             | `before_migration` | `after_migration` |
| Putanja do custom arhive |                    |                   |
| `pg_restore --list`      |                    |                   |
| SHA-256 provera          |                    |                   |
| `COMPLETE` marker        |                    |                   |

| Restore provera                               | Rezultat                                     |
| --------------------------------------------- | -------------------------------------------- |
| Nova restore baza                             |                                              |
| Brojevi redova i migration version odgovaraju |                                              |
| Tierovi, view, constraint i indeks odgovaraju |                                              |
| Dodatni aplikacioni smoke test                | Nije deo ove vežbe / zabeleži ako je izvršen |

Dump, checksum manifest i restore baze treba čuvati na lokaciji i u roku koji odredi vlasnik sistema. Backup koji postoji samo na istom disku kao izvor ne štiti od kvara tog diska.

## 5. WAL i oporavak

Zabeleži vrednosti iz ciljnog okruženja, nemoj ih menjati kao deo ove vežbe.

| PostgreSQL postavka  | Stvarni rezultat |
| -------------------- | ---------------- |
| `wal_level`          |                  |
| `archive_mode`       |                  |
| `synchronous_commit` |                  |

`archive_mode=off` znači da ovom vežbom nije potvrđeno WAL arhiviranje ni point-in-time recovery. `pg_dump` i uspešan restore test potvrđuju logički restore odabrane baze, ne oporavak celog klastera ili do proizvoljnog trenutka.

## 6. Poznata ograničenja i sledeće akcije

- Backup politika, retention, off-site kopija, enkripcija i nadzor neuspelog backup posla: ********\_\_\_\_********
- WAL arhiviranje / PITR plan i odgovorni administrator: ********\_\_\_\_********
- Role, privilegije i aplikacioni smoke test: ********\_\_\_\_********
- Poslovna potvrda pragova i postupanja sa 27 kupaca bez novog tier predloga: ********\_\_\_\_********
- Ostale napomene ili otvoreni rizici: ********\_\_\_\_********
