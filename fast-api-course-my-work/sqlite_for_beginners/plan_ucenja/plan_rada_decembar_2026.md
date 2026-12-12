# Plan rada za decembar 2026

## Osnovna svrha

Ovaj plan vodi paralelno učenje SQL-a i baza podataka, sa **PostgreSQL-om kao glavnim kursom** i SQLite-om kao dopunskom stazom za ponavljanje i poređenje. PostgreSQL kursni materijali su završeni; plan beleži njihovo proučavanje i ne podrazumeva izradu novih PostgreSQL lekcija. PostgreSQL pitanja i odgovori upisuju se u [PostgreSQL Q&A folder](../../postgresql_for_beginners/pitanja_i_odgovori_postgresql/), a SQLite pitanja nastavljaju se u [SQLite Q&A folderu](../pitanja_i_odgovori/).

Datumi su orijentiri, a ne rokovi. Napredak se određuje prema razumevanju i samostalnom rešavanju, ne prema kalendaru. PostgreSQL redosled vodi glavnu stazu; završetak odgovarajuće SQLite teme nije preduslov za nastavak PostgreSQL kursa.

Za svaku temu koristi ovaj tok:

1. Pročitaj PostgreSQL lekciju i razjasni pojmove;
2. Pokušaj zadatak samostalno u PostgreSQL-u i proveri ga u predviđenoj bazi;
3. Uporedi istu SQL nameru sa SQLite-om kada postoji smislen ekvivalent;
4. Zabeleži prenosivi koncept, stvarne razlike i pitanja u odgovarajućem Q&A fajlu;
5. Kada je tema u obimu SQLAlchemy vežbi, uporedi Core/ORM primere nakon samostalnog SQL pokušaja;
6. Tek zatim otvori rešenja i proveri svoj pristup.

Ako tema nema direktan ekvivalent u SQLite-u, nastavi PostgreSQL lekciju i zabeleži najbliže poređenje umesto da forsiraš lažnu ekvivalenciju.

---

## Trenutna polazna tačka — 12. decembar 2026

Sada počinje proučavanje [PostgreSQL kursa](../../postgresql_for_beginners/README.md) od njegovog početka; on je glavni tok učenja. Materijali kursa već su završeni, pa se radi prema postojećim lekcijama i ne izrađuju nove. SQLite se nastavlja paralelno od poslednje zabeležene tačke: ponavljanje oblasti 02 i početak SQLAlchemy Chinook vežbi. Taj SQLite status je zabeležen 4. decembra i treba ga pomeriti kada stvarni napredak bude drugačiji.

- Ranije su u SQLite oblasti 02 obrađivani `SELECT`, izbor kolona, `DISTINCT`, `ORDER BY`, `NULL`, kolacije i aliasi, kao i pitanja o SQLite tipovima. Primer povezivanja `tracks` i `albums` bio je rani uvod; ne znači da je oblast `JOIN` završena.

- SQLite vežbe za oblast 02 nalaze se u [playground oblasti 02](../playground/sql/02_retriving_data_and_manipulating_data/). PostgreSQL lekcije i preporučeni početni redosled nalaze se u [PostgreSQL pregledu kursa](../../postgresql_for_beginners/README.md); za svaku PostgreSQL vežbu koristi predviđenu PostgreSQL bazu, ne SQLite fajl.

- Za SQLAlchemy poređenje koristi [SQLite Chinook vežbe](../sqlalchemy_chinook/README.md) i [PostgreSQL Chinook vežbe](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md) kada su relevantne za proučavanu temu. Najpre pokušaj samostalno, pa uporedi i pokreni rešenja.

- Dosadašnja SQLite objašnjenja i primeri za oblast 02 nalaze se u [Danu 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md), [Danu 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md) i [Danu 12](../pitanja_i_odgovori/dan_12_sqlalchemy_chinook_playground.md). Nova PostgreSQL pitanja i odgovori pripadaju PostgreSQL Q&A folderu; SQLite Q&A nastavlja se po dosadašnjem načinu rada.

- **Početna kontrolna tačka:** kreni redom kroz PostgreSQL kurs, počevši od prve oblasti. SQLite oblast 02 i SQLAlchemy Chinook vežbe nastavi kao paralelni rad; ne preskači početne PostgreSQL oblasti da bi se prvo završile SQLite oblasti.

- Kada dođeš do PostgreSQL oblasti 02, možeš porediti njene `SELECT`, filtriranje, `DISTINCT`, sortiranje i alias teme sa SQLite oblašću 02. `JOIN` nije uslov za oblast 02; obrađuje se u odgovarajućoj kasnijoj oblasti.

Originalne `Chinook` i `Brightwater` baze ostaju referentne i ne menjaju se. Za upite koristi predviđene radne baze i `read-only` pristup kada je tako navedeno u README-ju oblasti. Za vežbe koje menjaju podatke ili šemu koristi zasebnu SQLite `:memory:` bazu ili namensku PostgreSQL probnu bazu prema uputstvima kursa.

**NAPOMENA:** Pre upisa proveri koja je baza zaista otvorena. Ne prepisuj postojeće baze bez izričitog dogovora i potvrde da je to zaista namera korisnika.

Ovaj status je polazna tačka plana, ne dokaz da su navedene lekcije već završene. Nastavi od stvarnog stanja; razumevanje i samostalna provera imaju prednost nad datumom.

---

### Koliko duboko učiti

Prema [prioritetima učenja](./sta_je_vazno.md), PostgreSQL je glavni tok, pa temeljno prouči njegove kursne teme, tipove, transakcije, alate i praktične vežbe. Prenosive SQL osnove i relacioni model razumi i proveri u oba sistema kada je poređenje smisleno.

SQLite specifičnosti — na primer afinitet tipova, `PRAGMA`, backup i zaključavanje — uči do praktičnog nivoa potrebnog da razumeš rezultat, bez memorisanja unutrašnje implementacije. SQLAlchemy olakšava rad kroz Python, ali ne uklanja razlike između PostgreSQL-a i SQLite-a.

---

## Pravilo dnevnog rada — 4 sata

| Blok               | Trajanje | Obaveza                                                                               |
| ------------------ | -------: | ------------------------------------------------------------------------------------- |
| Priprema i cilj    |   30 min | Priseti se prethodnog gradiva i odredi cilj dana, počevši od glavne PostgreSQL staze. |
| PostgreSQL teorija |   60 min | Prouči postojeću lekciju i zapiši ključne pojmove i pitanja.                          |
| PostgreSQL praksa  |  120 min | Samostalno rešavaj vežbe nad predviđenom PostgreSQL bazom i proveri rezultate.        |
| SQLite poređenje   |   30 min | Uporedi SQLite kada postoji ekvivalent; zabeleži razliku, pitanje ili naredni korak.  |

Praktično vreme može se prilagoditi težini teme, ali PostgreSQL ostaje glavni fokus. Ako dan postane preobiman, pomeri blok umesto da preskočiš PostgreSQL proveru ili pređeš na novu oblast bez razumevanja.

Svaki blok treba da završava sledećim zapisom:

- Tačna **tema** lekcije;
- **Nova stvar** koja je sada razumljiva;
- **Greška** koja je napravljena;
- **SQL rezultat** u oba sistema kada je koncept uporediv;
- **Razlika** u odnosu na drugi sistem ili objašnjenje zašto direktan par ne postoji;
- **Sledeći zadatak** koji se radi bez rešenja.

---

## Kriterijum završetka oblasti

Oblast nije završena samo zato što je pročitana lekcija ili izvršen jedan upit. Za svaku PostgreSQL oblast važi:

- Pročitaj postojeću PostgreSQL lekciju, samostalno pokušaj njene vežbe i proveri rezultat u predviđenoj bazi.
- Kada je tema prenosiva i postoji smislen SQLite ekvivalent, proveri i uporedi ga; SQLite vežba nije uslov za napredovanje u PostgreSQL-u.
- Zabeleži proverene razlike u tipovima, identifikatorima, kolacijama, `NULL` ponašanju ili funkcijama kada su relevantne.
- Kada je SQLAlchemy u obimu oblasti, prvo pokušaj SQL, pa uporedi Core/ORM primere; ORM ne zamenjuje razumevanje upita.
- `DDL` vežbe definišu šemu, a `DML` vežbe manipulišu podacima. Izmene radi samo u namenskom sandbox-u ili radnoj bazi.
- Referentne `Brightwater` i `Chinook` baze ostaju netaknute; menjanje šeme i podataka radi u izolovanoj SQLite `:memory:` bazi ili namenskoj PostgreSQL probnoj bazi.

**Glavni kriterijum:** umeš svojim rečima da objasniš temu, samostalno napišeš i proveriš osnovni PostgreSQL primer i, gde je korisno, navedeš šta se razlikuje u SQLite-u.

---

## Kontrolna tačka — SQLite oblasti 04–06, bez blokiranja PostgreSQL toka

Oblasti 04–06 ostaju važne za nastavak SQLite kursa i korisne su za uporednu proveru, ali njihovo dovršavanje nije preduslov za proučavanje PostgreSQL-a. Kada do njih dođeš u odgovarajućim tokovima, proveri:

- [ ] 04 — operatori i `LIMIT`;
- [ ] 05 — `JOIN` i kardinalnost;
- [ ] 06 — agregatne funkcije, `GROUP BY` i `HAVING`.

Za svaku temu pokušaj najpre PostgreSQL lekciju, a zatim SQLite poređenje ako postoji odgovarajući materijal. Oblasti 08 i 09 mogu poslužiti kao dodatna konsolidacija kada budu obrađene; nijedna od ovih SQLite kontrolnih tačaka ne zaustavlja glavni PostgreSQL redosled.

---

## Plan rada od 12. decembra 2026. — faze, ne rokovi

Datumi označavaju početak plana. Svaku fazu završavamo prema kriterijumima razumevanja. Ne pokušavamo da uguramo sve oblasti u unapred zadat broj dana.

### Faza 0 — početak PostgreSQL kursa

Započni od prve oblasti postojećeg [PostgreSQL kursa](../../postgresql_for_beginners/README.md) i prati njegov preporučeni redosled. Materijali su već pripremljeni, zato se fokusiraj na teoriju, samostalne vežbe, proveru rezultata i beleženje pitanja. Ne preskači početne PostgreSQL oblasti da bi se prvo završilo SQLite gradivo.

### Faza 1 — PostgreSQL oblast 02 i SQLite nastavak oblasti 02

Kada dođeš do PostgreSQL oblasti 02, prouči odgovarajuću temu u [PostgreSQL oblasti 02](../../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md). Paralelno nastavi poslednju zabeleženu SQLite tačku — ponavljanje [SQLite oblasti 02](../02_retriving_data_and_manipulating_data/README.md) i početak SQLAlchemy Chinook vežbi.

- Koristi beleške iz [Dana 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md) i [Dana 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md). SQLAlchemy primere iz [SQLite](../sqlalchemy_chinook/README.md) i [PostgreSQL Chinook playground-a](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md) uporedi kada odgovaraju već obrađenoj SQL temi.

- Zaštiti referentne baze; u PostgreSQL-u koristi predviđenu radnu bazu i prati port/konekciju iz uputstava kursa.

SQLite oblast 02 nije uslov za napredovanje PostgreSQL kursom. Kada se proučava PostgreSQL oblast 02, uporedi odgovarajuće upite, rezultate i relevantne razlike; `JOIN` ostaje za odgovarajuću kasniju oblast.

---

### Faza 2 — PostgreSQL oblasti 03–06, SQLite paralelno

Nastavi PostgreSQL kurs svojim redosledom kroz oblasti 03–06. SQLite oblasti 03–06 ostaju paralelna staza za vežbanje istih ili srodnih prenosivih koncepata. PostgreSQL lekcije i vežbe su već pripremljene; ako tema nema direktan SQLite par, nastavi PostgreSQL rad i zabeleži razliku umesto da izrađuješ novu kursnu lekciju.

Posebno obrati pažnju na operatore, `LIMIT`, `JOIN` kardinalnost, agregacije, `GROUP BY` i `HAVING`. SQLite kontrolna tačka 04–06 prati napredak SQLite stazom, ali ne blokira PostgreSQL tok.

---

### Faza 3 — PostgreSQL oblasti 07–09; SQLite po svom redosledu

PostgreSQL kopija Brightwater-a, zajedno sa šemom, uvozom i ERD-om, nalazi se u
[postgresql_for_beginners/brightwater](../../postgresql_for_beginners/brightwater/README.md).

Nastavi PostgreSQL kurs redom kroz oblasti 07–09, koristeći bazu koju navodi odgovarajuća lekcija. SQLite prati sopstveni redosled: prvo završi stari deo kursa, oblasti 00–06 na Chinook-u, pa tek onda nastavi ažuriranim delom od oblasti 07. Ako PostgreSQL stigne do 07–09 dok SQLite još radi stare oblasti, PostgreSQL se nastavlja, a SQLite ostaje na svojoj trenutnoj tački. Ovaj redosled je uslov samo za prelazak na ažurirani SQLite deo, ne za napredovanje u PostgreSQL-u. Od SQLite oblasti 07 nadalje `Brightwater` je primarna, a `Chinook` sekundarna baza.

---

### Faze 4–7 — oblasti 10–13

Oblasti ispod dolaze nakon odgovarajućih prethodnih oblasti u PostgreSQL kursu. Nastavi glavni tok kroz postojeće PostgreSQL lekcije i vežbe. SQLite lekcije povezane u nastavku koristi kada SQLite staza, nakon završetka svog starog dela i oblasti 07–09, stigne do tih tema. Za SQLite-specifične alate i mogućnosti objasni PostgreSQL alternativu, ako postoji, bez pretvaranja da su identični.

---

#### Faza 4 — oblast 10: kreiranje i menjanje podataka

Kada do nje stigneš u glavnom PostgreSQL toku, prvo obradi odgovarajuću postojeću PostgreSQL oblast 10. Zatim koristi sledeće SQLite lekcije kao uporedni materijal:

| Lekcija                                                                                                                                                                               | Tema i ishod                                                                                                        |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| [10/01](../10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md)                                                                                    | Razlikovanje SQLite storage class, afiniteta, tipa, ograničenja i `STRICT` režima; poređenje sa PostgreSQL tipovima |
| [10/02](../10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md)                                                                                          | Kreiranje tabela sa primarnim/stranim ključevima i ograničenjima u oba sistema                                      |
| [10/03](../10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md)                                                                                       | `INSERT`, `UPDATE`, `DELETE`, `RETURNING` i transakcioni pokušaj                                                    |
| [10/04](../10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md)                                                                                           | `UPSERT`, konflikt i ponašanje jedinstvenosti                                                                       |
| [10/05](../10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md)                                                                                  | `ALTER TABLE`, `DROP TABLE` i generated columns                                                                     |
| [10/06](../10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md) i [10/07](../10_building_and_changing_data_UPDATED/07_views_and_triggers.md) | Transakcije, pregledi i trigeri kao granice SQL posla                                                               |

Pri radu treba razumeti:

- Šta su SQLite storage class i afinitet i kako se ponašaju u praksi;
- Šta je `STRICT` i kako se razlikuje od PostgreSQL tipova i ograničenja;
- Zašto `REAL` nije tačan novac i kako se pravilno čuvaju decimalni iznosi;
- Zašto se `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE` i `CHECK` ne mešaju;
- Kako se `RETURNING`, `UPSERT` i transakcije razlikuju između sistema i kako izgledaju u `SQLAlchemy Core`-u.

---

### Obavezni zadatak oblasti 10

Napravi namenski **gift-card projekat u izolovanom okruženju**:

```text
# Tabela gift_cards u izolovanom okruženju
gift_cards
- identifikator kartice (PRIMARY KEY)
- identifikator kupca (FOREIGN KEY)
- jedinstven kod kartice (UNIQUE)
- saldo u centima ili jasno definisan decimalni iznos (CHECK)
- datum izdavanja
- status (CHECK)
- datum isteka
```

Zadatak mora biti rešen u tri sloja:

1. `SQLAlchemy Core` ili `Pydantic` ulaz podataka sa validacijom i tipovima podataka (input layer)
2. SQL DDL sa ograničenjima (definisanje tabela i kolona sa pravilnim tipovima i ograničenjima)
3. `INSERT`/`UPDATE`/`SELECT` i transakcija (manipulacija podacima uz poštovanje ograničenja i integriteta).

Ne pokreći ga nad `Brightwater` radnom kopijom. SQLite verziju radi u `:memory:` bazi, a PostgreSQL verziju u zasebnoj probnoj šemi/bazi; projekat može menjati strukturu i podatke.

---

#### Faza 5 — oblast 11: PostgreSQL napredne teme i SQLite poređenje

Kada dođeš do PostgreSQL oblasti 11, prvo obradi postojeće PostgreSQL lekcije i vežbe. Sledeće SQLite lekcije su paralelni materijal za upoređivanje:

- [11/01](../11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md) i [11/02](../11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md) — **window funkcije**
- [11/03](../11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md) — **JSON i JSON5/JSONB razlika**

- [11/04](../11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md) — **FTS5 i njegov SQLite-specifičan model**;

- [11/05](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md) — **indeksi i `EXPLAIN QUERY PLAN`**.

Oblast se smatra savladanom kada mogu da:

- Rangiraš redove bez grupisanja pomoću prozorskih funkcija u PostgreSQL-u, a zatim uporediš sintaksu i ponašanje u SQLite-u.

- Praviš kumulativne iznose i prozore i umeš da objasniš kada su prikladni.

- Čitaš JSON u PostgreSQL-u i razumeš razliku između JSON/JSONB i SQLite JSON funkcionalnosti.

- Razlikuješ PostgreSQL full-text search od SQLite FTS5 i umeš da izabereš odgovarajući pristup.

- Pročitaš osnovni PostgreSQL `EXPLAIN` izlaz i uporediš ga sa SQLite `EXPLAIN QUERY PLAN`, bez izjednačavanja njihovog formata.

---

#### Faza 6 — oblast 12: administracija i rad sa bazama

Kada dođeš do oblasti 12 u glavnom PostgreSQL toku, prvo prouči pripremljene PostgreSQL administrativne lekcije. Sledeće SQLite lekcije dopunjuju temu svojim CLI alatima i datotečnim ponašanjem:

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

- Razliku između `backup`-a i **fizičke kopije otvorene baze** i kada je prikladno koristiti svaku od ovih metoda.

- Zašto `journal/WAL` fajlovi ne smeju biti **ručno obrisani u slučaju aktivnog rada** i kako se pravilno upravlja ovim fajlovima u praksi.

- Kako se **proverava stanje baze** i kada je potrebno izvršiti `PRAGMA integrity_check` u praksi.

- Zašto se **migracija ne radi menjanjem `.db` fajla bez kopije i provere** i kako se pravilno sprovodi migracija u praksi i u realnim scenarijima.

- Kako se **identifikuje tačna baza pre upisa** i kako se **osigurava da se podaci upisuju u ispravnu bazu.**

---

#### Faza 7 — oblast 13: capstone i završni pregled

U PostgreSQL kursu prvo obradi oblast 13 i pripremljene kapstone materijale; sledeće SQLite lekcije služe za paralelnu vežbu i poređenje:

- [13/01](../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) — **Brightwater loyalty capstone**, rank, current tier check, proposed 12-month tiers, reusable view i SQLAlchemy rešenje;
- [13/02](../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md) — **healthy database handover**, backup, health check, index, migration i restore;
- [13/03](../13_capstone_and_wrap_up_UPDATED/03_next_steps.md) — **sledeći koraci i završni pregled**, portfolio, AI vežba, PostgreSQL i napredni SQLAlchemy.

Ne nastavljaj dok ne možeš da objasniš rezultat bez čitanja rešenja.

---

## Kada preći na sledeću fazu

PostgreSQL je glavni tok i napreduje se redom postojećeg kursa; svaka faza se završava prema razumevanju i samostalnoj proveri, ne prema datumu. Nije potrebno završiti ceo SQLite kurs pre nastavka PostgreSQL-a. SQLite poređenje se radi uz odgovarajuće teme i može se nastaviti odvojeno ako za to ima smisla.

Završetak se meri projektom, ne brojem obrađenih lekcija:

- Napraviš `poklon-kartice` i normalizovanu `report` tabelu u izolovanim vežbama;
- Uradiš `SELECT/INSERT/UPDATE/DELETE` upite u oba sistema;
- Rešavaš `transakciju` i `konflikt`;
- Koristiš `view`, `CTE` ili prozor kada je prikladno za analizu podataka;
- Proveravaš čistoću podataka i integritet;
- Modeliraš isto u `SQLAlchemy 2.0` i objasniš razlike između SQLite i PostgreSQL dijalekata.

---

## Sledeće faze posle kursnih osnova

### 1. PostgreSQL for Beginners — glavni kurs u toku

PostgreSQL kursne lekcije i prateći materijali u repozitorijumu su završeni. Sada ih proučavaj redom prema [glavnom pregledu kursa](../../postgresql_for_beginners/README.md), sa vežbama nad predviđenim PostgreSQL bazama. Ne treba birati drugi PostgreSQL kurs niti izrađivati nove kursne lekcije za postojeće oblasti.

Svako novo PostgreSQL pitanje i detaljan odgovor zabeleži u [PostgreSQL Q&A folderu](../../postgresql_for_beginners/pitanja_i_odgovori_postgresql/). SQLite se nastavlja u [SQLite Q&A folderu](../pitanja_i_odgovori/) po dosadašnjem načinu rada. [SQL osnove: od SQLite-a do PostgreSQL-a](../../sql_fundamentals_sqlite_to_postgresql/README.md) koristi kao dopunski materijal za prenosive koncepte i direktna poređenja.

Kada učenje kursa bude dovoljno napredovalo, naredne planirane oblasti su napredni SQLAlchemy 2.0 i primena u projektima.

---

### 2. Napredni SQLAlchemy 2.0 kurs

Kada PostgreSQL kursne osnove budu dovoljno čvrste za praktičan rad sa aplikacijom, nastavlja se napredni SQLAlchemy 2.0. SQLite poređenje može da se nastavi paralelno; nije uslov za početak ove faze.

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

Kada je SQLAlchemy u obimu oblasti, PostgreSQL je glavni dijalekt za proučavanje i proveru, a SQLite služi kao uporedni primer kada je koristan. SQLAlchemy olakšava izražavanje upita kroz Python, ali ne uklanja razlike u tipovima, funkcijama i ponašanju baza.

Za svaku lekciju koristi ovaj tok:

```text
ista SQL namera
    -> PostgreSQL upit i provera
    -> SQLite poređenje kada postoji smislen ekvivalent
    -> poređenje sintakse, tipova i rezultata
    -> SQLAlchemy Core ili ORM iskaz
    -> provera dijalekta i ponašanja nad odgovarajućom bazom
    -> napomena o PostgreSQL/SQLite specifičnostima
```

Primer za tipove:

```text
PostgreSQL INTEGER
    -> konkretan server-side tip i ograničenja
SQLAlchemy Integer
    -> Mapped[int] uz jasno `nullable` i `default` pravilo
SQLite INTEGER afinitet
    -> provera storage class ponašanja i relevantnih razlika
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

## Kriterijum za proučavanje PostgreSQL kursa

Kurs je već izabran, a pripremljeni materijali su završeni. Sada je cilj da ih proučavaš redom, samostalno rešavaš predviđene vežbe i proveravaš rezultate u ispravnom PostgreSQL okruženju. Ne preskači oblasti zbog SQLite redosleda i ne tretiraj PostgreSQL kao samo prevod SQLite sintakse.

Kada u lekciji nešto nije jasno, postavi pitanje i zabeleži pitanje i detaljan odgovor u odgovarajućem fajlu u [PostgreSQL Q&A folderu](../../postgresql_for_beginners/pitanja_i_odgovori_postgresql/). Pitanja o SQLite nastavku nastavljaju se u [SQLite Q&A folderu](../pitanja_i_odgovori/). Dodatni formalni PostgreSQL kurs nije naredni korak u ovom planu.

---

## Cilj decembarskog plana

Glavni cilj je započeti i održivo proučavati PostgreSQL kao glavni kurs, uz SQLite paralelno:

- [ ] započeti PostgreSQL kurs od njegove prve oblasti i nastaviti prema README redosledu;
- [ ] nastaviti SQLite oblast 02 i početne SQLAlchemy Chinook vežbe od poslednje zabeležene tačke;
- [ ] porediti iste SQL teme kada postoji smislen SQLite ekvivalent, bez uslova da se oba toka završe istovremeno;
- [ ] beležiti PostgreSQL pitanja u PostgreSQL Q&A, a SQLite pitanja u SQLite Q&A;
- [ ] povezati SQLAlchemy Core/ORM sa samostalno proverenim SQL primerima kada su relevantni;
- [ ] koristiti izolovane baze i sačuvati referentne baze;
- [ ] meriti napredak razumevanjem, ne završetkom do unapred određenog decembarskog roka.

---
