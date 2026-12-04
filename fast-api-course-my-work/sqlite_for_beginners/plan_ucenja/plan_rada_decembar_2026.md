# Plan rada za decembar 2026

## Osnovna svrha

Ovaj plan je praktičan put od SQLite osnova do radne baze u PostgreSQL-u, a zatim do naprednog SQLAlchemy 2.0 kursa i dva FastAPI projekta.

Datum početka je **3. decembar 2026.** Cilj je da se glavni SQLite kurs završi najkasnije u roku od dve nedelje, potom da se izabere odgovarajući Udemy PostgreSQL kurs i da se taj kurs obavi pre daljeg rada na TodoApp i PortfolioItemsAPI.

Plan ne menja proces učenja:

1. Prvo se čita teorija iz generisanih materijala;
2. Zatim se vežba SQL u datom blok notes/`.sql` fajlu;
3. Zatim se ista logika pravi u SQLAlchemy Core ili ORM-u;
4. Tek na kraju se otvaraju rešenja i upoređuje pristup;
5. Tokom vežbe se posebnu pažnju poklanja razlici SQLite/PostgreSQL.

---

## Trenutna polazna tačka — 4. decembar 2026

Trenutno ponavljam [oblast 02 — čitanje i manipulisanje podacima](../02_retriving_data_and_manipulating_data/README.md) i tek počinjem da vežbam u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/README.md). Ranije beleške o prolasku kroz oblasti ne znače da je sadašnje ponavljanje ili samostalno savladavanje završeno. Pripremljeni primeri za kasnije oblasti nisu dokaz da su te oblasti uvežbane.

- Dosad su obrađivani `SELECT`, izbor kolona, `DISTINCT`, `ORDER BY`, `NULL`, kolacije i aliasi, kao i pitanja o SQLite tipovima. Primer povezivanja `tracks` i `albums` poslužio je kao rani uvod; ne znači da je oblast `JOIN` već završena.

- Za SQL vežbe koristi [SQL playground oblasti 02](../playground/sql/02_retriving_data_and_manipulating_data/); za istu nameru u SQLAlchemy-ju koristi [Python vežbe oblasti 02](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/). Najpre pokušaj samostalno, pa uporedi i izvrši rešenja.

- Dosadašnja objašnjenja i primeri su u [Danu 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md) i [Danu 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md); pitanja o SQLAlchemy početku i odgovori za ovaj nastavak su u [Danu 12](../pitanja_i_odgovori/dan_12_sqlalchemy_chinook_playground.md).

- Oblast 02 je spremna za nastavak kada samostalno mogu da sastavim i objasnim upite sa izborom kolona, filtriranjem, `DISTINCT`, `IS NULL`, sortiranjem i aliasima, kao i da proverim njihove rezultate i povežem ih sa SQLAlchemy izrazima. `JOIN` nije obavezan deo te završne provere; obrađuje se zasebno u oblasti 05.

- Nakon oblasti 02 nastavljam sa oblašću 03, proveravam šta još treba uvežbati, a zatim radim oblasti 04–06 na Chinook-u. Tek po završetku starog dela kursa prelazim na oblast 07 i naredne: Brightwater je tada primarna, a Chinook sekundarna baza.

Originalne Chinook i Brightwater baze ostaju referentne i ne menjaju se. Za upite se koriste njihove radne kopije preko read-only konekcija; vežbe koje menjaju podatke ili šemu rade se u zasebnoj `:memory:` ili namenskoj probnoj bazi. Pre upisa treba proveriti koja je baza zaista otvorena; postojeće baze se ne prepisuju bez izričitog dogovora.

Raspored od 3. decembra nadalje je **plan, ne dokaz napretka**. Ako su prethodne oblasti ili vežbe još u toku, pomeri datume i nastavi od stvarnog stanja; razumevanje i samostalna provera imaju prednost nad rokom.

---

### Koliko duboko učiti

Prema [prioritetima učenja](./sta_je_vazno.md), temeljno usvoji prenosive osnove: SQL upite i CRUD, relacije i ključeve, ograničenja, transakcije, indekse i osnovni plan upita, kao i pristup bazi iz aplikacije. SQLite specifičnosti — na primer afinitet tipova, `PRAGMA`, backup i zaključavanje — razumi dovoljno da znaš kada i kako utiču na praksu, bez potrebe da pamtiš unutrašnju implementaciju. Razlike u PostgreSQL-u proveravaju se u kontekstu konkretne teme; SQLAlchemy ih ne uklanja automatski.

---

## Pravilo dnevnog rada — 4 sata

| Blok              | Trajanje | Obaveza                                                |
| ----------------- | -------: | ------------------------------------------------------ |
| Priprema i cilj   |   30 min | Ponavljanje bez beleški, određivanje jedne ciljne teme |
| Teorija           |   60 min | Čitanje lekcije i odgovori na vlastita pitanja u Q&A   |
| Praktični rad     |  120 min | Samostalni `.sql` i SQLAlchemy zadaci                  |
| Provera i beleška |   30 min | Pokrenuti kod, zabeležiti greške i sledeću nejasnoću   |

Ako je dan previše obiman, pomera se ceo blok, ne preskaču se vežbe. Vežbe su ključne za razumevanje.

Svaki blok treba da završava sledećim zapisom:

- Tačna tema lekcije;
- Nova stvar koja je sada razumljiva;
- Greška koja je napravljena;
- SQL rezultat koji je potvrdio razumevanje;
- Razlika u odnosu na PostgreSQL;
- Sledeći zadatak koji se radi bez rešenja.

---

## Kriterijum završetka glavnog SQLite dela

Glavni SQLite deo nije završen samo kada se neki `.md` fajl pročita. Kriterijum je:

- Sve lekcije planirane za dan su pročitane i razjašnjene sve nejasnoće
- Odgovarajuća SQL skripta je pokrenuta i rezultati su provereni
- Memorijske baze se koriste za `DDL` i `DML` promene u toku vežbi

- `DDL`(Skraćeno za Data Definition Language) se koristi za definisanje šeme baze u toku vežbi (npr. kreiranje tabela, indeksa i ograničenja), dok se `DML` (Data Manipulation Language) koristi za manipulaciju podacima (npr. umetanje, ažuriranje i brisanje redova)

- `Brightwater` i `Chinook` baze su `read-only` kopije i ne menjaju se u toku vežbi
- Korisnik može objasniti `WHERE`, `join`, `agregaciju`, `tip`, `ključ`, `transakciju` i `migraciju` svojim rečima i dati primere iz prakse

- `PostgreSQL` razlike su zabeležene u svakoj relevantnoj lekciji i upoređene sa `SQLite` ponašanjem kada je to potrebno

Postojeće `.db` radne kopije ostaju read-only. Menjanje šeme i podataka radi se u `:memory:` bazi, testnoj kopiji ili dedikovanoj probnoj bazi.

---

## Gate 1 — proveri staru oblast pre nastavka

Pre nego što nastaviš oblast 10 kao glavni deo, proveri da li su stare oblasti 04–06 završene:

- [ ] 04 — SQLite operatori i `LIMIT`;
- [ ] 05 — `JOIN` i kardinalnost;
- [ ] 06 — agregatne funkcije, `GROUP BY`, `HAVING`.

Ako nisu završene, koristi sledeća tri dana kao okvir za proveru, a po potrebi produži rad bez preskakanja vežbi:

| Dan       | Cilj                                        |
| --------- | ------------------------------------------- |
| Prvi dan  | proveri 04 i 05, uradi sve rubne slučajeve  |
| Drugi dan | proveri 06 i pripremi 5 agregatnih zadataka |
| Treći dan | reši mešovit mini-test bez gledanja rešenja |

Rezultat Gate-a mora da bude rečima: „znam koje upite iz oblasti 04–06 bezbedno mogu ponovo da izvedem i gde se razlikuju SQLite i PostgreSQL.“

Ovo je važno jer glavni ažurirani kurs ponavlja isti red: Brightwater primarno, Chinook sekundarno.

---

## Nedelja 1 — 3. do 9. decembar 2026

---

### Cilj prve nedelje

Cilj prve nedelje je da se korisnik upozna sa naprednim konceptima SQLite-a, razume razlike u ponašanju u odnosu na PostgreSQL i pripremi podatke za eventualnu migraciju između ovih sistema. Fokus je na praktičnom razumevanju tipova podataka, ograničenja, transakcija i generisanih kolona, kao i na sposobnosti da se kreiraju i manipulišu tabelama u skladu sa najboljim praksama.

Korisnik treba da bude sposoban da praktično primeni ove koncepte kroz kreiranje i manipulaciju tabelama, kao i da razume kako se specifičnosti SQLite-a odražavaju na migraciju podataka u PostgreSQL.

Završiti oblast 10 i razumeti kako se jedan model podataka priprema za migraciju iz SQLite-a u PostgreSQL, uključujući identifikaciju potencijalnih problema i prilagođavanje šeme i podataka kako bi se osigurala konzistentnost i integritet u ciljanom sistemu.

| Datumi        | Oblast i lekcije                                                                                                                                                                             | Krajnji ishod                                                            |
| ------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| 3–4. decembar | [Oblast 10 — lekcija 01](../10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md)                                                                          | Razlikovanje storage class, afiniteta, tipa, ograničenja i STRICT režima |
| 5. decembar   | [Oblast 10/02](../10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md)                                                                                          | Kreiranje tabele sa primarnim/stranim ključevima i ograničenjima         |
| 6. decembar   | [Oblast 10/03](../10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md)                                                                                       | `INSERT`, `UPDATE`, `DELETE`, `RETURNING` i transakcioni pokušaj         |
| 7. decembar   | [Oblast 10/04](../10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md)                                                                                           | `UPSERT`, konflikt i ponašanje jedinstvenosti                            |
| 8. decembar   | [Oblast 10/05](../10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md)                                                                                  | `ALTER TABLE`, `DROP TABLE` i generated columns                          |
| 9. decembar   | [Oblast 10/06](../10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md) i [10/07](../10_building_and_changing_data_UPDATED/07_views_and_triggers.md) | Transakcije i pregledi/trigeri kao granice SQL posla                     |

Pre kraja prve nedelje potrebno je da umeš da objasniš:

- Šta je SQLite storage class i kako se koristi
- Šta je tip afinitet i kako se primenjuje
- Šta je `STRICT` i kada ga koristiš u kreiranju tabela
- Zašto `REAL` nije tačan novac i kako se pravilno čuvaju decimalni iznosi
- Zašto se `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE` i `CHECK` ne mešaju i kako se pravilno koriste
- Kako `RETURNING` i `UPSERT` izgledaju u SQLAlchemy Core-u i kako se koriste u praksi
- Koje je veći deo ove lekcije SQLite-specifičan, a šta se prenosi na PostgreSQL i druge SQL baze i kako se prilagođava za različite sisteme

---

### Obavezni zadatak prve nedelje

Napravi namenski **gift-card projekt u memorijskoj bazi**:

```text
# Tabela gift_cards u memorijskoj bazi
gift_cards
- identifikator kartice (PRIMARY KEY)
- identifikator kupca (FOREIGN KEY)
- jedinstven kod kartice (UNIQUE)
- saldo u cente ili jasno definisan decimalni iznos (CHECK)
- datum izdavanja
- status (CHECK)
- datum isteka
```

Zadatak mora biti rešen u tri sloja:

1. `SQLAlchemy Core` ili `Pydantic` ulaz podataka sa validacijom i tipovima podataka (input layer)
2. SQL DDL sa ograničenjima (definisanje tabela i kolona sa pravilnim tipovima i ograničenjima)
3. `INSERT`/`UPDATE`/`SELECT` i transakcija (manipulacija podacima uz poštovanje ograničenja i integriteta).

Ne pokreći ga nad `Brightwater` radnom kopijom. Razlog je što se radi o namenskom projektu koji može menjati strukturu i podatke baze, pa je važno koristiti izolovanu memorijsku bazu za vežbu.

---

## Nedelja 2 — 10. do 16. decembar 2026

---

### 10. do 12. decembar

Pripremiti oblast 11:

- [11/01](../11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md) i [11/02](../11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md) — **window funkcije**
- [11/03](../11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md) — **JSON i JSON5/JSONB razlika**
- [11/04](../11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md) — **FTS5 i njegov SQLite-specifičan model**;
- [11/05](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md) — **indeksi i `EXPLAIN QUERY PLAN`**.

Završetak oblasti 11 znači da možeš da:

- Rangiraš redove bez `agregacije` (grupisanja podataka po kolonama uz pomoć funkcija prozora)
- Praviš kumulativne iznose i prozore i razumeš kada je prikladno koristiti ove funkcionalnosti u SQL upitima.

- Čitaš JSON u SQL-u (parsiranje i ekstrakcija podataka iz JSON kolona) i razumeš razlike između JSON i JSONB tipova u različitim bazama.

- Razlikuješ tekst pretrage u SQLite i PostgreSQL-u (FTS5 u SQLite vs. full-text search u PostgreSQL-u) i razumeš kada je prikladno koristiti ove metode pretrage u različitim bazama.

- Pročitaš osnovni query plan (razumevanje kako SQLite izvršava upite i koristi indekse).

---

### 13. do 15. decembar

Pripremiti oblast 12:

- [12/01](../12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md) — **uvoz i izvoz CSV i JSON fajlova**, staging tabele i read-only/memory pravila.
- [12/02](../12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md) — **automatski report i `.read`/čuvane skripte**, `.bail on`, dinamični period i zakazivanje.
- [12/03](../12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md) — **backup i restore baze**, `.backup`, `VACUUM INTO`, `.dump`, RPO/RTO i provera restore-a.
- [12/04](../12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md) — **health checks i repair**, `integrity_check`, `quick_check`, `foreign_key_check`, load-test i `.recover`.
- [12/05](../12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md) — **maintenance**, `page_count`, `freelist_count`, `VACUUM`, `ANALYZE`, `PRAGMA optimize` i `sqlite3_analyzer`.
- [12/06](../12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md) — **migracije i rebuild method**, `PRAGMA user_version`, guard, `gift_cards` i SQLAlchemy migracioni primer.
- [12/07](../12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md) — **settings, locking i security**, `busy_timeout`, journal/WAL, read-only, `query_only`, permissions i SQL injection.
- [12/08](../12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md) — **SQLite for developers**, named parameter, SQL injection, batch transakcije i `RETURNING`.
- [12/09](../12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md) — **rad sa više baza**, `ATTACH`, `DETACH`, qualified table names, set operators, sqldiff i sqlite3_rsync.
- [12/10](../12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md) — **data cleaning**, staging, profiling, normalizacija, duplikati, validacija i siguran insert.

- `data cleaning` baza podataka uz pravilno identifikovanje i ispravljanje neispravnih ili nedostajućih podataka

Ne znači da moraš zapamtiti sve `PRAGMA` komande. Moraš razumeti:

- Razliku između backup-a i fizičke kopije otvorene baze;
- Zašto journal/WAL fajlovi ne smeju biti ručno obrisani u slučaju aktivnog rada;
- Kako se proverava stanje baze;
- Zašto se migracija ne radi menjanjem `.db` fajla bez kopije i provere;
- Kako se identifikuje tačna baza pre upisa.

---

### 16. decembar

Završi oblast 13:

- [13/01](../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) — **Brightwater loyalty capstone**, rank, current tier check, proposed 12-month tiers, reusable view i SQLAlchemy rešenje;
- [13/02](../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md) — **healthy database handover**, backup, health check, index, migration i restore;
- [13/03](../13_capstone_and_wrap_up_UPDATED/03_next_steps.md) — **sledeći koraci i završni pregled**, portfolio, AI vežba, PostgreSQL i napredni SQLAlchemy.

Ne nastavljaj dok ne možeš da objasniš rezultat bez čitanja rešenja.

---

## Datum prelaska na sledeći kurs

Planirani završetak osnovnog ažuriranog SQLite dela je **16. ili 17. decembar 2026.**

Ako oblast 10–13 ne završi do 17. decembra, ne bira se novi kurs. Najpre se završava SQLite, jer PostgreSQL i napredni SQLAlchemy grade logiku koja se mora primeniti na stvarnoj bazi.

Završetak se meri projektom, ne brojem obrađenih lekcija:

- Napraviš `poklon-kartice` i normalizovan `report` tabelu
- Uradiš `SELECT/INSERT/UPDATE/DELETE` upite
- Rešavaš `transakciju` i `konflikt`
- Koristiš `view`, `CTE` ili `prozor` gde je prikladno za analizu podataka
- Proveravaš `čistoću` i `integritet`
- Modeliraš isto u `SQLAlchemy 2.0`

---

## Redosled kurseva posle SQLite-a

### 1. PostgreSQL kurs

Posle SQLite-a naredni kurs je **PostgreSQL**, jer cilj nije samo novi SQL editor, već rad sa mrežnom relacionom bazom i drugim drajverom.

Postojeći repozitorijum nema PostgreSQL kursni materijal. Izbor kursa se radi zajedno kada SQLite cilj dodigmo, ne danas nasumično.

Kurs treba da obuhvata:

- PostgreSQL instalaciju i konekciju sa serverom i bazom pre kreiranja tabela i upita
- `CREATE TABLE`, tipove i constraints;
- `SERIAL`/identity ili PostgreSQL standard generisanja ID-a;
- `NUMERIC`, `BOOLEAN`, `DATE/TIME/TZ`, `UUID`, `JSONB`, `BYTEA`;
- `transakcije` i `ACID` principe;
- `indekse` i `EXPLAIN`;
- `import` i `backup`;
- SQLAlchemy i psycopg3/psycopg integraciju;
- `FastAPI` dependency i zatvaranje sesije;
- `Alembic` migracije;
- Docker ili drugi lokalni postgres pristup ako je kurs praktičan.

Ne biraj kurs koji samo prikazuje SQLAlchemy 1.x `.query()`. Prioritet je SQLAlchemy 2.0 moderni stil:

- `select()`;
- `Mapped[...]`;
- `mapped_column()`;
- `Session.scalars()` i `Session.execute()`;
- `begin`/`commit`/`rollback`;
- `IntegrityError`;
- Alembic.

---

### 2. Napredni SQLAlchemy 2.0 kurs

Posle osnova PostgreSQL-a nastavlja se rad na naprednom SQLAlchemy 2.0.

1. Priprema: Python klase i instance;
2. Priprema: osnovni SQL;
3. Priprema: transakcije;
4. Glavni kurs, lekcije 01–10;
5. ORM relacije i napredni session životni vek;
6. Migracije i Alembic;
7. Testovi i FastAPI dependency.

Folder [teorija_sqlalchemy_2](../../teorija_sqlalchemy_2/priprema_za_kurs/README.md) nije samo zbirka tekstova — to je most od prethodno naučenog SQL-a do projektnog korišćenja.

---

### 3. PortfolioItemsAPI

PortfolioItemsAPI je sledeći praktični projekat. [Njegov README](../../PortfolioItemsAPI/README.md) jasno prikazuje šta nedostaje:

- Pydantic ulazne i izlazne šeme;
- CRUD router-i;
- foreign-key enforcement u osnovnom engine-u;
- testovi;
- Alembic migracije;
- PostgreSQL URL i drajver;
- Povezivanje `models1.py`/`main1.py` ideja sa čistom šemom.

Predloženi redosled rada:

1. Uskladiti postojeću šemu i normalizaciju;
2. Dodati Pydantic modele;
3. Dodati CRUD rute;
4. Uključiti SQLite FK proveru;
5. Testirati izolovanu bazu;
6. Migrirati na PostgreSQL;
7. Dodati Alembic migracije;
8. Tek onda dodavati novu funkcionalnost.

`create_all()` ostaje pomoćna komanda za brze početne tabele. Ona nije zamena za Alembic kada projekat ima trajne podatke i promenljive šeme.

---

### 4. TodoApp

TodoApp se završava posle PortfolioItemsAPI-a i naprednog SQLAlchemy kursa.

Prvo se uspostavlja ispravno stanje projekta:

- ORM modelima se podešava jasno `nullable` i `default` pravilo;
- `.query()` upiti se postepeno prebacuju na `select()` i `Session.scalars()`;
- ownership filter ostaje na svakoj todo operaciji;
- autentifikacija i owner identitet ostaju odvojeni;
- `create_all()` se proverava i prelazi na migracioni sistem;
- SQLite putanja i postojeća baza postaju eksplicitne;
- testovi pokrivaju vlasništvo, 404, 201/204 ponašanje i transakcijske greške;
- u PostgreSQL verziji se proverava `UUID`/integer ID, vreme i tip podataka.

Samo zamena sintakse nije završetak TodoApp refaktorizacije. Cilj je da svaka ruta bude bezbedna i da rezultat bude isti na SQLite-u i PostgreSQL-u.

---

## Kako se radi SQLAlchemy u svakoj oblasti

Svaka oblast rada sa SQLAlchemy-jem mora imati jasno definisan tok od SQL pitanja do implementacije u FastAPI-ju i testovima.

Za svaku lekciju mora postojati jasna veza:

```text
SQL pitanje
    -> SQL upit
    -> SQLAlchemy Core ili ORM iskaz
    -> isti podaci u read-only bazi
    -> odvajanje SQLite-specifičnosti
    -> napomena za PostgreSQL
```

Primer za tipove:

```text
obična SQLite tabela + INTEGER afinitet
    -> klasa storage
    -> STRICT ili ograničenje na nivou baze
SQLAlchemy Integer
    -> Mapped[int] sa `nullable` i `default` pravilom
PostgreSQL INTEGER
    -> isti Python tip, drugačije pravilo servera
```

Ne treba biti potpuno isti kod u svim bazama. Promene treba raditi po slojevima:

- SQL vežba;
- SQLAlchemy mapping;
- Pydantic validacija;
- FastAPI ruta;
- test;
- migracija;
- PostgreSQL.

---

## PostgreSQL kriterijum za izbor kursa

`PostgreSQL` kurs ne birati po broju lekcija ili trajanju. Mora da pokriva sve ključne aspekte rada sa PostgreSQL-om u kontekstu FastAPI-ja.

Najbitnije je da kurs sadrži i objašnjava:

- tekuću PostgreSQL verziju i jasne instrukcije za `Docker` ili `lokalni server`
- SQLAlchemy 2.0 primere sa `psycopg` driver-om
- razliku između `SERIAL` i `IDENTITY`;
- zaštićenu upotrebu `NUMERIC` za novac;
- `JSONB`, `UUID`, `BYTEA`, `TIMESTAMPTZ` i njihovu pravilnu upotrebu u kontekstu FastAPI-ja
- transakcije i `ON CONFLICT` u kontekstu FastAPI-ja
- indeksiranje i `EXPLAIN` u kontekstu FastAPI-ja
- alembic ili ekvivalent za migracije u kontekstu FastAPI-ja
- FastAPI testovi u kontekstu PostgreSQL-a
- engleski ili srpski materijal, pošto teorija i Q&A ostaju na srpskoj latinici.

Kurs koji pokriva samo instalaciju i osnovni `SELECT` nije dovoljan za cilj. Kurs koji odmah ide u napredne optimizacije bez šema, transakcija i migracija takođe nije glavni izbor.

Kada završiš SQLite i zatvoriš Gate, izabraćemo kurs zajedno na osnovu trajanja, kvaliteta lekcija i realne upotrebe sa FastAPI-jem.

---

## Konačan cilj decembarskog plana

Do kraja decembra:

- [ ] završene su relevantne lekcije i vežbe oblasti 10–13;
- [ ] svi memorijski i radni testovi su odvojeni;
- [ ] `STRICT`, migracije i transakcije su razumljive;
- [ ] SQLAlchemy Core i ORM su povezani sa istim SQL lekcijama;
- [ ] izabran je PostgreSQL kurs;
- [ ] SQLAlchemy pripremni materijali imaju jasnu statusnu tačku;
- [ ] PortfolioItemsAPI i TodoApp imaju definisan sledeći realan zadatak, bez pokušaja da se sve završi istog dana.

---
