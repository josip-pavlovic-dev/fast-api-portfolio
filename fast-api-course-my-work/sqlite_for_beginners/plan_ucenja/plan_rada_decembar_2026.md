# Plan rada za decembar 2026

## Osnovna svrha

Ovaj plan je praktičan put kroz SQL u SQLite-u i PostgreSQL-u, a zatim kroz SQLAlchemy 2.0 i dva FastAPI projekta. Od **7. decembra 2026.** ponavljanje oblasti 02 u SQLite-u ide paralelno sa obradom iste teme u PostgreSQL-u. Isti pristup primenjuje se na svaku sledeću oblast; ne čeka se da se završi ceo SQLite kurs pre početka rada u PostgreSQL-u.

Datumi su orijentiri za početak i redosled, a ne rokovi za završetak. Napredak se određuje prema razumevanju i samostalnom rešavanju, ne prema kalendaru.

Za svaku oblast koristi ovaj tok:

1. Pročitaj teoriju i razjasni pojmove;
2. Pokušaj odgovarajući SQL zadatak u SQLite-u;
3. Obradi isti koncept u PostgreSQL-u, uz njegovu sintaksu, tipove i ponašanje;
4. Uporedi rezultate i zabeleži prenosivo pravilo i razlike između sistema;
5. Kada je tema u obimu SQLAlchemy vežbi, uporedi i odgovarajuće Core/ORM primere;
6. Tek nakon samostalnog pokušaja otvori rešenja i proveri pristup.

Ako tema nema direktan ekvivalent u jednom od sistema, zabeleži to jasno i objasni najbližu odgovarajuću mogućnost umesto da forsiraš lažnu ekvivalenciju.

---

## Trenutna polazna tačka — 7. decembar 2026

Od danas ponavljam [oblast 02 — čitanje i manipulisanje podacima u SQLite-u](../02_retriving_data_and_manipulating_data/README.md) i istovremeno počinjem [oblast 02 u PostgreSQL-u](../../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md). Ovo je početak uparenog načina rada koji ćemo nastaviti u svakoj oblasti. Ranije beleške o prolasku kroz oblasti ne znače da je sadašnje ponavljanje ili samostalno savladavanje završeno.

- Dosad su obrađivani `SELECT`, izbor kolona, `DISTINCT`, `ORDER BY`, `NULL`, kolacije i aliasi, kao i pitanja o SQLite tipovima. Primer povezivanja `tracks` i `albums` poslužio je kao rani uvod; ne znači da je oblast `JOIN` već završena.

- Za `SQLite SQL` varijantu koristi [playground oblasti 02](../playground/sql/02_retriving_data_and_manipulating_data/). PostgreSQL lekcije i uputstva za vežbanje nalaze se u [PostgreSQL oblasti 02](../../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md) i njenoj [Chinook bazi](../../postgresql_for_beginners/chinook/README.md). PostgreSQL vežbe pokreći nad odgovarajućom PostgreSQL bazom, a ne nad SQLite fajlom.

- Za `SQLAlchemy` poređenje koristi [SQLite Chinook vežbe](../sqlalchemy_chinook/README.md) i pripremljene [PostgreSQL Chinook vežbe](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md). Najpre **pokušaj samostalno**, pa uporedi i izvrši rešenja.

- Dosadašnja objašnjenja i primeri su u [Danu 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md) i [Danu 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md); pitanja o `SQLAlchemy` početku i odgovori za ovaj nastavak, uključujući upoređivanje sa SQLite primerima, kao i praktične primere i vežbe, su u [Danu 12](../pitanja_i_odgovori/dan_12_sqlalchemy_chinook_playground.md).

- **Oblast 02** je spremna za nastavak kada samostalno mogu da sastavim i objasnim upite sa izborom kolona, filtriranjem, `DISTINCT`, `IS NULL`, sortiranjem i aliasima u oba sistema, kao i da objasnim njihove važne razlike (na primer tipove, velika/mala slova i podrazumevano sortiranje `NULL` vrednosti). `JOIN` nije obavezan deo te provere; obrađuje se zasebno u oblasti 05.

- Nakon uparene **oblasti 02** nastavljam oblastima po redosledu `SQLite` **kursa:** Najpre se **oblast 03**, zatim **04–06** na `Chinook`-u, pa od oblasti `07-13` na `Brightwater` bazi. Za svaku oblast obrađuješ `SQLite/PostgreSQL` par pre nego što smatram **temu završenom.** Tek nakon **starog dela kursa** (oblast `01–06`) prelazim na oblast `07` i naredne: `Brightwater` baza je tada **primarna**, a `Chinook` **sekundarna baza.**

Originalne `Chinook` i `Brightwater` baze ostaju **referentne i ne menjaju se.** Za upite se koriste njihove **radne kopije preko `read-only` konekcija**. Za vežbe koje **menjaju podatke ili šemu** koristi zasebnu `:memory:` bazu ili namensku probnu bazu, kako bi se izbeglo nenamerno menjanje originalnih podataka.

**NAPOMENA:** Pre upisa treba proveriti koja je baza zaista otvorena. Postojeće baze se ne prepisuju bez izričitog dogovora i potvrde da je to zaista namera korisnika.

Raspored od **7. decembra** nadalje je plan, ne dokaz napretka. Ako su lekcije ili vežbe još u toku, nastavi od stvarnog stanja; razumevanje i samostalna provera imaju prednost nad datumom.

---

### Koliko duboko učiti

Prema [prioritetima učenja](./sta_je_vazno.md), temeljno usvoji **prenosive osnove:**

- `SQL` upite i `CRUD` operacije -- razumevanje osnovnih operacija nad podacima u bazi.
- **Relacije** i **ključeve** -- razumevanje kako se podaci povezuju i kako se identifikuju jedinstveni zapisi.

- **Ograničenja** -- razumevanje pravila koja baza primenjuje na podatke, kao što su jedinstvenost, referencijalni integritet i provere vrednosti.

- **Transakcije** -- razumevanje kako se promene u bazi grupišu i potvrđuju ili poništavaju.
- **Indekse** -- razumevanje kako indeksi utiču na performanse upita i kada ih koristiti.
- **Osnovni plan upita** -- razumevanje kako baza izvršava upite i optimizacija performansi.
- **Pristup bazi iz aplikacije** -- razumevanje kako aplikacija komunicira sa bazom podataka.

`SQLite` **specifičnosti** — na primer **afinitet tipova**, `PRAGMA`, **backup** i **zaključavanje** — razumi dovoljno da **znaš kada i kako utiču na praksu**, bez potrebe da pamtiš unutrašnju implementaciju.

`PostgreSQL` razlike **uči uz istu temu**, a ne kao zasebnu celinu tek po završetku `SQLite`-a. `SQLAlchemy` te razlike **ne uklanja automatski**.

---

## Pravilo dnevnog rada — 4 sata

| Blok              | Trajanje | Obaveza                                                                      |
| ----------------- | -------: | ---------------------------------------------------------------------------- |
| Priprema i cilj   |   30 min | Ponavljanje bez beleški, određivanje jedne ciljne teme                       |
| Teorija           |   60 min | Čitanje lekcije/lekcija i odgovori na vlastita pitanja u Q&A                 |
| Praktični rad     |  120 min | Pokušaj u SQLite-u i PostgreSQL-u; SQLAlchemy kada je primer u obimu oblasti |
| Provera i beleška |   30 min | Pokrenuti kod, uporediti ponašanje i zabeležiti sledeću nejasnoću            |

Praktično vreme deli se prema **težini teme**. Ne mora svaki dan sadržati **isti broj zadataka iz obe baze**. Ako je dan **previše obiman**, pomera se ceo blok, **ne preskače se `PostgreSQL` poređenje niti se prelazi na novu oblast bez provere razumevanja.**

Svaki blok treba da završava sledećim zapisom:

- Tačna **tema** lekcije;
- **Nova stvar** koja je sada razumljiva;
- **Greška** koja je napravljena;
- **SQL rezultat** u oba sistema kada je koncept uporediv;
- **Razlika** u odnosu na drugi sistem ili objašnjenje zašto direktan par ne postoji;
- **Sledeći zadatak** koji se radi bez rešenja.

---

## Kriterijum završetka oblasti u uparenoj stazi

Oblast nije završena samo zato što je pročitana SQLite lekcija ili izvršen jedan upit. Za svaku oblast važi:

- Pročitane su **SQLite** lekcija i odgovarajuća **PostgreSQL** lekcija; ako nema direktne parne teme, razlika i najbliži ekvivalent su objašnjeni.

- **Odgovarajući SQL** je prvo pokušan samostalno, pa izvršen u radnim bazama oba sistema kada je tema uporediva.

- **Rezultati** i razlike u tipovima, identifikatorima, kolacijama, `NULL` ponašanju ili funkcijama su provereni i zabeleženi.

- Kada je **SQLAlchemy** u obimu oblasti, primeri su upoređeni nakon samostalnog SQL pokušaja; ORM ne zamenjuje razumevanje upita.

- **`DDL`** (Data Definition Language) vežbe definišu šemu, a **`DML`** (Data Manipulation Language) vežbe manipulišu podacima. Vežbe se rade samo u **namenskom sandbox-u ili radnoj bazi**.

- `Brightwater` i izvorne `Chinook` baze ostaju netaknute. Postojeće `.db` radne kopije se ne menjaju. Menjanje šeme i podataka se radi u `:memory:` bazi, testnoj kopiji ili namenskoj probnoj bazi.

**GLAVNI KRITERIJUM:** Korisnik može **svojim rečima** objasniti prenosivu ideju i, po potrebi, napisati osnovni primer u oba sistema i navesti gde se sistemi razlikuju. `PostgreSQL` **poređenje** radi se uz svaku relevantnu oblast, a **ne tek na kraju `SQLite` kursa.**

---

## Gate 1 — proveri staru oblast pre nastavka

Pre nego što pređeš na **oblast 10** kao glavni deo, proveri da li su **stare oblasti 04–06 završene u `SQLite`-u i da li je ista tema proverena u `PostgreSQL`-u:**

- [ ] 04 — `SQLite` operatori i `LIMIT`, uz `PostgreSQL` poređenje;
- [ ] 05 — `JOIN` i **kardinalnost** u oba sistema;
- [ ] 06 — **agregatne funkcije**, `GROUP BY`, `HAVING` i odgovarajuće `PostgreSQL` ponašanje;

Ako nisu završene, koristi sledeća tri radna bloka kao okvir za proveru, a po potrebi produži rad bez preskakanja vežbi:

| Radni blok | Cilj                                                                     |
| ---------- | ------------------------------------------------------------------------ |
| Prvi       | proveri 04 i 05 u SQLite-u, pa uporedi odgovarajuće upite u PostgreSQL-u |
| Drugi      | proveri 06 u oba sistema i pripremi 5 agregatnih zadataka                |
| Treći      | reši mešovit mini-test bez gledanja rešenja i objasni razlike            |

Rezultat `Gate`-a mora da bude rezultat razumevanja najpre oblasti `04–06` u oba sistema. Bez tog razumevanja **nije moguće** pravilno pristupiti **oblasti `10`.** Oblasti `08` i `09` takođe pokrivaju iste koncepte ali na naprednijem nivou. Ove oblasti treba koristiti kao dodatnu proveru i konsolidaciju znanja posle završetka oblesti `04–06`.

Korisnik treba da bude sposoban da samostalno identifikuje razlike u ponašanju i sintaksi između `SQLite`-a i `PostgreSQL`-a za sve ključne koncepte iz oblasti `04–06` i da ih primeni u praktičnim zadacima.

U formi rečenice korisnik treba da može da kaže: **„Znam koje upite iz oblasti `04–06` mogu ponovo da izvedem u `SQLite`-u i `PostgreSQL`-u i gde se njihovo ponašanje razlikuje.“**

Ovo je važno jer glavni ažurirani kurs ponavlja isti red: `Brightwater` bazu primarno, `Chinook` bazu kao sekundarnu za upoređivanje i praktične vežbe.

---

## Plan rada od 7. decembra 2026. — faze, ne rokovi

Datumi označavaju početak plana. Svaku fazu završavamo prema kriterijumima razumevanja. Ne pokušavamo da uguramo sve oblasti u unapred zadat broj dana.

### Faza 1 — oblast 02: SQLite ponavljanje i PostgreSQL uvođenje

Počni 7. decembra sa istom temom u oba sistema:

- Prođi po redosledu [SQLite lekcije oblasti 02](../02_retriving_data_and_manipulating_data/README.md) i pripadajuće beleške iz [Dana 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md) i [Dana 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md).

- Za svaku lekciju uradi odgovarajuću temu u [PostgreSQL oblasti 02](../../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md), pokreni SQL u PostgreSQL-u i zabeleži samo stvarne razlike.

- Kada je korisno, uporedi SQL sa pripadajućim SQLAlchemy 2.0 primerom iz oba [SQLite](../sqlalchemy_chinook/README.md) i [PostgreSQL Chinook playground-a](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md).

- Zaštiti referentne baze; u PostgreSQL-u koristi namensku `chinook_postgresql_practice` bazu i eksplicitni port `5433`.

Ova faza se završava kada mogu samostalno da napišem upite iz oblasti 02 u oba sistema, proverim rezultate i objasnim prenosive SQL koncepte naspram PostgreSQL/SQLite specifičnosti. `JOIN` ostaje za oblast 05.

---

### Faza 2 — oblast 03, zatim oblasti 04–06

Nastavi po redosledu učenja: oblast 03, zatim stare oblasti 04–06 na Chinook-u. Za svaku temu ponovi isti upareni tok. Ako PostgreSQL par još nema pripremljenu lekciju ili vežbu, pripremićemo je kada oblast dođe na red, umesto da preskočimo PostgreSQL poređenje.

Gate 1 iznad proverava da li su oblasti 04–06 dovoljno uvežbane u oba sistema pre prelaska na oblast 10. Posebno obrati pažnju na razlike kod operatora, `LIMIT`, `JOIN` kardinalnosti, agregacija, `GROUP BY` i `HAVING`.

---

### Faza 3 — nastavak kursa, oblasti 07–09

PostgreSQL kopija Brightwater-a, zajedno sa šemom, uvozom i ERD-om, nalazi se u
[postgresql_for_beginners/brightwater](../../postgresql_for_beginners/brightwater/README.md).

Posle starog dela kursa 04–06 nastavi preostale oblasti redom, bez preskakanja između 06 i 10. Od oblasti 07 nadalje `Brightwater` je primarna baza, a `Chinook` sekundarna. Za svaku oblast uporedi SQLite materijal sa PostgreSQL ekvivalentom; ako je ponašanje specifično za SQLite, prouči ga praktično i zabeleži PostgreSQL alternativu ili razliku.

---

### Faze 4–7 — oblasti 10–13

Oblasti ispod dolaze nakon prethodnih oblasti po redosledu kursa. I u njima nastavi isti upareni pristup: prvo razumi konkretnu SQLite temu, zatim proveri kako se ista namera ostvaruje ili razlikuje u PostgreSQL-u. Za SQLite-specifične alate i mogućnosti objasni PostgreSQL alternativu, ako postoji, bez pretvaranja da su identični.

---

#### Faza 4 — oblast 10: kreiranje i menjanje podataka

Kada se do nje stigne, obradi lekcije oblasti 10 i zatim uporedi odgovarajuće koncepte sa PostgreSQL-om:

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

#### Faza 5 — oblast 11: moderni SQLite i PostgreSQL poređenje

Obradi oblast 11 kada dođe na red:

- [11/01](../11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md) i [11/02](../11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md) — **window funkcije**
- [11/03](../11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md) — **JSON i JSON5/JSONB razlika**

- [11/04](../11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md) — **FTS5 i njegov SQLite-specifičan model**;

- [11/05](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md) — **indeksi i `EXPLAIN QUERY PLAN`**.

**Oblast 11** je završena kada mogu da:

- **Rangiraš redove bez `agregacije`** (grupisanja podataka po kolonama uz pomoć funkcija prozora) i razumeš kada je prikladno koristiti ove funkcionalnosti.

- **Praviš kumulativne iznose i prozore** i razumeš kada je prikladno koristiti ove funkcionalnosti u SQL upitima.

- **Čitaš JSON u SQL-u** (parsiranje i ekstrakcija podataka iz JSON kolona) i razumeš razlike između JSON i JSONB tipova u različitim bazama, kao i kada je prikladno koristiti ove tipove.

- **Razlikuješ tekst pretrage u SQLite i PostgreSQL-u** (`FTS5` u `SQLite` vs. `full-text search` u `PostgreSQL`-u) i razumeš kada je prikladno koristiti ove metode pretrage u različitim bazama.

- **Pročitaš osnovni query plan** (razumevanje kako `SQLite` izvršava upite i **koristi indekse**) i razumeš kada je potrebno **optimizovati upite** pomoću indeksa i drugih tehnika optimizacije.

---

#### Faza 6 — oblast 12: administracija i rad sa bazama

Obradi **oblast 12** kada dođe na red:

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

Obradi oblast 13 kada dođe na red:

- [13/01](../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md) — **Brightwater loyalty capstone**, rank, current tier check, proposed 12-month tiers, reusable view i SQLAlchemy rešenje;
- [13/02](../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md) — **healthy database handover**, backup, health check, index, migration i restore;
- [13/03](../13_capstone_and_wrap_up_UPDATED/03_next_steps.md) — **sledeći koraci i završni pregled**, portfolio, AI vežba, PostgreSQL i napredni SQLAlchemy.

Ne nastavljaj dok ne možeš da objasniš rezultat bez čitanja rešenja.

---

## Kada preći na sledeću fazu

Rad u PostgreSQL-u već počinje paralelno sa ponavljanjem SQLite-a. Ne postoji fiksni datum do kog moraju biti završene oblasti 10–13 niti uslov da se čitav SQLite kurs završi pre PostgreSQL vežbi. Sledeće formalne kurseve biramo kada osnovne teme budu dovoljno proverene u oba sistema i kada bude jasno koje znanje još nedostaje.

Završetak se meri projektom, ne brojem obrađenih lekcija:

- Napraviš `poklon-kartice` i normalizovanu `report` tabelu u izolovanim vežbama;
- Uradiš `SELECT/INSERT/UPDATE/DELETE` upite u oba sistema;
- Rešavaš `transakciju` i `konflikt`;
- Koristiš `view`, `CTE` ili prozor kada je prikladno za analizu podataka;
- Proveravaš čistoću podataka i integritet;
- Modeliraš isto u `SQLAlchemy 2.0` i objasniš razlike između SQLite i PostgreSQL dijalekata.

---

## Sledeće faze posle paralelnih SQL osnova

### 1. Dodatni sistematičan PostgreSQL kurs

PostgreSQL učenje počinje već uz ponavljanje SQLite oblasti 02. Za sada koristimo postojeću [praktičnu PostgreSQL stazu](../../postgresql_for_beginners/README.md) i dopunsku [stazu SQL osnova od SQLite-a do PostgreSQL-a](../../sql_fundamentals_sqlite_to_postgresql/README.md). Cilj je da ista tema bude proverena u oba sistema, a ne da se PostgreSQL odloži dok se ne završi ceo SQLite kurs.

Poseban, celovit Udemy PostgreSQL kurs je moguća kasnija dopuna, ne preduslov za sadašnje vežbe. Izbor ćemo napraviti zajedno kada uparene osnove budu dovoljno obrađene i kada budemo znali koje teme nedostaju.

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

Kada prenosive SQL teme budu proverene u oba sistema i PostgreSQL osnove budu dovoljno čvrste, nastavlja se rad na naprednom SQLAlchemy 2.0.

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

Kada je SQLAlchemy u obimu oblasti, vežba prati oba dijalekta. SQLAlchemy olakšava izražavanje upita kroz Python, ali ne uklanja razlike u tipovima, funkcijama i ponašanju baza.

Za svaku lekciju mora postojati jasna veza:

```text
ista SQL namera
    -> SQLite upit i provera
    -> PostgreSQL upit i provera
    -> poređenje sintakse, tipova i rezultata
    -> SQLAlchemy Core ili ORM iskaz
    -> provera dijalekta i ponašanja nad odgovarajućom bazom
    -> napomena o SQLite/PostgreSQL specifičnostima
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

Kada uparene osnove budu dovoljno proverene i Gate bude zatvoren, izabraćemo dodatni kurs zajedno na osnovu trajanja, kvaliteta lekcija i realne upotrebe sa FastAPI-jem. To ne zaustavlja tekuće učenje PostgreSQL-a uz SQLite.

---

## Cilj decembarskog plana

Glavni cilj je uspostaviti održiv ritam u kome se svaka SQL oblast uči i proverava u paru:

- [ ] oblast 02 se ponavlja u SQLite-u i obrađuje u PostgreSQL-u;
- [ ] sledeće oblasti nastavljaju se istim redosledom i uparenim pristupom;
- [ ] razlike između sistema beleže se uz konkretnu temu, bez pokušaja da se nauče svi interni detalji;
- [ ] SQLAlchemy Core i ORM povezuju se sa SQL primerima kada su relevantni;
- [ ] za dalji rad koriste se izolovane baze i ne menjaju se referentne baze;
- [ ] oblasti 10–13 i izbor dodatnog formalnog kursa ostaju kasnije faze, bez veštačkog roka za završetak u decembru.

---
