# Senior putanja — PostgreSQL iznutra i u produkcionom radu

Senior putanja obrađuje kako PostgreSQL donosi odluke i kakve posledice te odluke imaju na pouzdanost, performanse, bezbednost i operacije. Nije samo zbir naprednih komandi: svaki modul treba da poveže mehanizam, merljiv simptom, kompromis i bezbedan način provere.

Koristi bazu `senior_learning` i SQLTools konekciju `PostgreSQL Senior Learning`. Pre vežbe potvrdi kontekst:

```sql
SELECT current_database(), current_user, current_setting('server_version');
```

## Roadmap

| #   | Tema                                                      | Materijal                                                                                                                  | Status                  |
| --- | --------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| 01  | Arhitektura PostgreSQL-a, MVCC i WAL                      | [01_architecture_mvcc_and_wal.md](./01_architecture_mvcc_and_wal.md) · [SQL vežba](./sql/01_architecture_mvcc_and_wal.sql) | Pripremljeno za pregled |
| 02  | Vacuum, bloat, transakcioni horizonti i zadržavanje WAL-a | Nije kreirano                                                                                                              | Planirano               |
| 03  | Planer, statistike, indeksi i rad sa `EXPLAIN`-om         | Nije kreirano                                                                                                              | Planirano               |
| 04  | Izolacija, zaključavanja, deadlock i bezbedan retry       | Nije kreirano                                                                                                              | Planirano               |
| 05  | Particionisanje i životni ciklus podataka                 | Nije kreirano                                                                                                              | Planirano               |
| 06  | RLS, privilegije i bezbedno izvršavanje funkcija          | Nije kreirano                                                                                                              | Planirano               |
| 07  | Monitoring, konekcije i operativni kapacitet              | Nije kreirano                                                                                                              | Planirano               |
| 08  | Backup, PITR, replikacija i dostupnost                    | Nije kreirano                                                                                                              | Planirano               |

Ovo je roadmap, ne najava da su svi moduli već napisani. Napredne teme dodajemo jednu po jednu i proveravamo ih nad namenskom bazom `senior_learning`, ne nad kursnim ili produkcionim bazama.

## SQL praksa

Primeri su u [sql/](./sql/) i namenjeni su konekciji `PostgreSQL Senior Learning`. Pokreni samo izabrani upit pomoću **Run Selected Query**; oznake `-- @block` grupišu blokove. Prvi fajl postavlja malu demonstracionu tabelu u `senior_lab` i sadrži read-only upite nad sesijama i statistikama.

MVCC demonstracija zahteva dve istovremene konekcije ka istoj bazi. Pokreni je samo kada si proverio da su oba SQLTools prozora povezana na `senior_learning`.
