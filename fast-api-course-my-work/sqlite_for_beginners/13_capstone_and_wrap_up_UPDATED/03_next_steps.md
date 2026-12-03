# 13/03 - Sledeći koraci i završni pregled kursa

## Cilj lekcije

Čestitam — završio si glavni deo Brightwater i Chinook SQLite kursa.

Ova lekcija nije nova tehnika i nije još jedna SQL sintaksa.

Ona objedinjuje kako da nastaviš samostalno:

- kako da koristiš veštačku inteligenciju kao partnera za vežbu;
- kako da ostaneš samostalan u vežbi bez mešanja rešenja i prostog kopiranja;
- kako da pretvoriš project vežbe u GitHub portfolio;
- kako da izabereš pravi prvi javni dataset;
- kako da pređeš sa SQLite-a na PostgreSQL;
- kako da povežeš SQL sa Pythonom i SQLAlchemy 2.0;
- kako da organizuješ sledeća 30 dana;
- kako da znaš kada si zaista spreman za sledeći kurs.

Prethodna lekcija: [13/02 - Brightwater handover](./02_capstone_part_2_hand_over_a_healthy_database.md).

Materijal je napravljen prema [transkriptu](../transcripts/13_capstone_and_wrap_up_UPDATED/03_next_steps_transcript.txt).

Kraj ove lekcije znači kraj glavnog SQLite kursa.

Naredni korak je novi kurs, novi sistem i novi mehanizam pokretanja baza, ne ponavljanje istih lekcija iznova.

---

## 1. Šta si sada naučio

Brightwater i Chinook nisu bili samo primeri SQL funkcija.

Kroz kurs je izgrađena kompletna veština rada sa podacima i bazama.

Moraš da znaš razliku između sledećih nivoa:

| Nivo             | Primer pitanje                                  | Šta moraš da uradiš                                     |
| ---------------- | ----------------------------------------------- | ------------------------------------------------------- |
| Čitanje          | Koji kupci kupuju u tržištu?                    | `SELECT`, filter, sortiranje i `LIMIT`                  |
| Spajanje         | Odakle redovi dolaze?                           | `JOIN`, vrste spajanja i duplicate rizik                |
| Sažimanje        | Koliko je prodaja po kategoriji?                | `SUM`, `COUNT`, `GROUP BY` i `HAVING`                   |
| Vremenski red    | Kako se potrošnja menja mesečno?                | datum, window, `LAG`, `LEAD` i rolling period           |
| Promena šeme     | Kako dodati polje bez gubitka podataka?         | `ALTER TABLE`, rebuild metoda i migracija               |
| Promena podataka | Kako promeniti 1000 redova bez polutransakcije? | `UPDATE`, `INSERT`, `DELETE`, `RETURNING` i transakcija |
| Kvalitet         | Da li baza ima referentne greške?               | `integrity_check` i `foreign_key_check`                 |
| Performanse      | Zašto upit čita svaku rednu stavku?             | `EXPLAIN QUERY PLAN`, indeks i statistika               |
| Održivost        | Kako predati bazu drugom timu?                  | backup, restore, migration, WAL i handover note         |

Pitanje „znam li SQL“ nije samo da li znaš naredbu.

Znaš SQL kada možeš da:

1. prevedeš poslovno pitanje u tabele i filtere;
2. napišeš upit bez gledanja rešenja;
3. odrediš dimenzije, meru i granicu perioda;
4. predvidiš duplikate posle `JOIN`;
5. proveriš rezultat poznatim ručno izračunatim primerom;
6. objasniš zašto upit vraća određeni broj redova;
7. proveriš rezultat u drugom jeziku, npr. SQLAlchemy Core;
8. povežeš upit sa šemom i korisničkom transakcijom;
9. prepoznaš problem sa semantikom, ne samo sa sintaksom.

Ako možeš da objasniš svaki korak svojim rečima, kurs je uspešno savladan.

Ako samo prepisuješ upite i ne znaš šta će se dogoditi posle `JOIN`, treba još ponavljanja.

---

## 2. Kursni materijal koji treba da razumemo bez obzira na alat

Većina SQL-a je portabilna.

SQLite razlika je u tome kako se izvršava baza i u detaljima sintakse.

Osnovni skup prenosi se na PostgreSQL i druge SQL servere:

```text
SELECT
WHERE
JOIN
aggregate
GROUP BY
HAVING
CTE
window functions
CASE
subquery
set operators
transaction
index
view
foreign key
constraint
```

Ostala pravila treba ponovo provesti u novom sistemu:

| Tema            | SQLite                                                          | PostgreSQL / mrežni SQL server                                         |
| --------------- | --------------------------------------------------------------- | ---------------------------------------------------------------------- |
| Tipovi          | `INTEGER`, `TEXT`, `REAL`, `NUMERIC`; dynamic typing i affinity | stroži server tipovi i domaći `INTEGER`, `NUMERIC`, `BOOLEAN`, `JSONB` |
| Decimalni novac | `REAL` zahteva posebnu pažnju i zaokruživanje                   | `NUMERIC` ili `DECIMAL` sa preciznošću                                 |
| ID              | `INTEGER PRIMARY KEY` ili drugi kursni model                    | `IDENTITY`, `SERIAL` ili drugo generisanje                             |
| JSON            | JSON funkcije i JSON text provere                               | native `JSONB` operatori i indeksi                                     |
| Full text       | FTS3/FTS4/FTS5 moduli                                           | PostgreSQL `tsvector`, `tsquery` i rangiranje                          |
| Konekcija       | fajl i lokalni proces                                           | server proces, TCP, role, database i user                              |
| Pisanje         | jedan glavni writer po SQLite modelu                            | server lock, transactions i connection pool                            |
| Pogledi         | view i temp tabela                                              | view, materialized view i saved plan                                   |
| Migracija       | rebuild, `user_version`, script                                 | schema migration tool, npr. Alembic                                    |

Tablica ne znači da je isti upit uvek identičan.

Ona znači da je logički princip isti.

Moraš da znaš šta je SQL standard, a šta implementaciona specifikacija.

Primer:

```sql
SELECT
    customer_id,
    COUNT(*) AS orders
FROM orders
WHERE status <> 'Cancelled'
GROUP BY customer_id;
```

Ovaj upit se prenosi bez problema.

Detalji se menjaju kada:

- timestamp ima vremensku zonu;
- JSON koristi JSONB operator;
- upsert koristi `ON CONFLICT`;
- generated/identity kolona koristi drugačiji SQL;
- full-text koristi drugi parser;
- network timeout i connection pool utiču na transakciju.

---

## 3. AI kao practice partner

AI može da ubrza učenje, ali ne sme da zameni vežbu.

Najbolji tok je:

```text
business pitanje
  -> tabele i kolone
  -> ručni plan upita
  -> tvoj prvi upit
  -> execution
  -> known-answer check
  -> AI proveri razlika i greške
  -> novi upit bez rešenja
```

AI nije pouzdana zamena za poznatu testnu vrednost.

Pre nego što tražiš rešenje, navedi mu:

- ime tabele;
- nazive relevantnih kolona;
- business definiciju;
- očekivani period;
- kako se računa iznos;
- koje redove treba isključiti;
- poznati rezultat koji može da se proveri.

Primer dobrog promta:

```text
Ne daj mi SQL rešenje odmah.
Postavi mi jedno Brightwater pitanje koje koristi JOIN i aggregate.
Ne otkrivaj rešenje i ne piši SQL.
Posle što pošaljem svoj upit, proveri:
1. da li je join tačan;
2. da li su filtri pre/grupe tačni;
3. da li se otkazane porudžbine isključuju;
4. da li COUNT broj ima duplikate;
5. da li rezultat ima poznati edge-case koji može da se testira.
```

Ako AI napiše upit koji izgleda tačno, nemoj ga odmah pokrenuti kao ispravan.

Najpre proveri:

- da li naziv kolone postoji;
- da li se join radi na primary/foreign key;
- da li su tipovi i datumi ispravni;
- da li je `ORDER BY` stabilan;
- da li `LEFT JOIN` omogućava redove bez spajanja;
- da li `COUNT` meri redove, porudžbine ili kupce;
- da li se filtrira realan period;
- da li je `NULL` tretiran ispravno;
- da li je rezultujući broj poznat iz čitanja baze.

Promt za proveru rešenog upita:

```text
Evo moj upit:
<ovde ubaci upit>

Ne menjaj ga u moj posao.
Objasni šta upit vraća po svakoj tabeli i joinu.
Pronađi:
1. sintaksnu grešku;
2. semantičku grešku;
3. rizik od duplikata;
4. rizik od pogrešnog NULL ponašanja;
5. jedan edge-case kojim mogu da proverim ispravnost.
Nakon toga daj jedan drugi, korišćen obrazac, ali ne moje konačno rešenje.
```

Najgora navika je da se AI upit kopira bez pokretanja.

Najlošiji prompt je:

```text
Napiši rešenje za sve zadatke.
```

Tada AI može da zameni razumevanje sa prosečnim tekstom i SQL koji izgleda uvjerljivo.

---

## 4. Poznati odgovori i testovi

Svaki upit mora da ima proveru koja se može očekivati.

Primeri poznatih odgovora u kursu:

```text
Brightwater customers = 500
Brightwater orders = 3413
Brightwater order_items = 6826
main/archive combined orders = 4688
new_signups staging = 14
new_signups posle deduplikacije = 11
loyalty proposed rows = 473
migration1 = 500 customer rows
```

Ako upit za `customer_count` kaže 472 umesto 473, moraš da nađeš razlog.

Ne vraćaj se na rešenje i preskočiš grešku.

Koristi najmanje tri vrste provere:

1. **Count check**:

```sql
SELECT COUNT(*) FROM rezultat;
```

2. **Boundary check**:

```sql
SELECT *
FROM rezultat
WHERE granica = 1500
   OR granica = 4000;
```

3. **Known row check**:

```sql
SELECT *
FROM rezultat
WHERE customer_id = poznati_id;
```

Za learning upit s `UNION`:

- pokreni `UNION ALL`;
- pokreni `UNION`;
- broj zajedničkih `INTERSECT` redova;
- proveri da li duplikati nastaju iz stvarnog duplikata ili iz loše grupe.

Za learning upit sa `JOIN`:

- pokreni levi upit;
- proveri redove sa `NULL`;
- proveri da li se isti red ponavlja;
- uporedi `COUNT(*)` pre i posle join-a;
- proveri jedan poznati primary key.

Za migration:

- proveri početni `user_version`;
- napravi backup;
- proveri countove posle migracije;
- ponovo pokreni skripta i proveri guard;
- restoreuj u novu bazu;
- proveri finalne countove.

---

## 5. Project 1: The October Store Report

Prvi portfolio project je [Project 1 — October Store Report](../08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md).

Poslovni cilj je jasan:

- lista Austin oktobarskih porudžbina;
- dan u nedelji;
- flag za Cancelled/Returned;
- problem porudžbine iz ostalih prodavnica;
- dnevni/mesečni sažetak.

Predlog GitHub README-a:

```text
# October Store Report

Business question
- Which orders need attention and how did Austin perform in October?

Data
- Brightwater database
- orders and stores tables

SQL skills
- WHERE
- CASE
- strftime
- COUNT
- MIN and MAX
- ORDER BY

Key findings
- 3 or 4 concrete findings with verified numbers

Files
- project1.sql
- project1_summary.md
- screenshot

Data limitation
- Online orders have no store ID
- Returned and Cancelled are flagged differently
```

Snimak rezultata mora da prikazuje sliku upita i važeću output tabelu.

Ne postavljaj samo sliku.

Postavi i SQL koji je generisao sliku.

---

## 6. Project 2: Sales Analysis

Drugi portfolio project je [Project 2 — Sales Analysis for Head of Retail](../09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md).

Poslovni cilj je:

- mesečni prihodi;
- broj porudžbina;
- prihod po kategoriji;
- udeo channel-a;
- kratka poslovna poruka.

Kursne definicije moraju ostati jasne:

- Cancelled nije prihod;
- Returned se u kursnom reportu i dalje računa;
- refund se obrađuje odvojenim pravilom;
- revenue je quantity × unit_price × `(1 - discount)`.

GitHub README mora da objasni:

- šta je prihoda;
- šta je red porudžbine;
- kako se računa cena;
- da li se koristi `COUNT(*)` ili `COUNT(DISTINCT order_id)`;
- kako su obrađeni NULL i Cancelled;
- šta su glavna tri nalaza.

U portfolio projektu ne koristi samo dugačku SQL datoteku.

Dodaj kratku business summary sekciju koja povezuje broj sa odluku.

Primer:

```text
Stores ostvaruju 55.2% porudžbina,
Online 39.8%,
Phone 5.0%.

Decision implication:
plan staffing and fulfillment around store and online demand,
not based on row counts alone.
```

---

## 7. Brightwater Loyalty Capstone

Capstone je najvažniji portfolio deo jer kombinuje više lekcija.

Prvi deo je [13/01 — Loyalty analysis](./01_capstone_part_1_brightwaters_loyalty_programme.md).

Drugi deo je [13/02 — Healthy handover](./02_capstone_part_2_hand_over_a_healthy_database.md).

Portfolio README može imati:

```text
# Brightwater Loyalty Capstone

Business request
- Are existing loyalty tiers aligned with actual 12-month spend?

Analysis
- CTE
- joins
- cancel and walk-in filters
- ranking
- CASE tiers
- view

Data quality
- walk-in and Cancelled rules
- cutoff 2026-10-31
- 473 proposed customer rows

Handover
- pre-migration backup
- integrity and foreign-key checks
- index and query plan
- rebuild migration
- restore test
- WAL

Main finding
- current tier averages do not match a clean spend ranking

Main recommendation
- consider 4000/1500 tier thresholds
- test 3500 alternative
- review 27 NULL proposal customers
```

Capstone nije samo SQL.

Capstone pokazuje da znaš da povežeš:

- poslovni zahtev;
- šemu;
- upit;
- rezultat;
- migraciju;
- backup;
- restore;
- dokumentaciju;
- dalja odluka.

---

## 8. GitHub portfolio struktura

Kursne fajlove ne postavljaj kao gomilu `.sql` i screenshot-a.

Preporučena struktura:

```text
sqlite-brightwater-portfolio/
├── README.md
├── project-1-october-store-report/
│   ├── project1.sql
│   ├── findings.md
│   └── screenshots/
├── project-2-sales-analysis/
│   ├── project2.sql
│   ├── findings.md
│   └── screenshots/
├── brightwater-loyalty-capstone/
│   ├── 01_loyalty_analysis.sql
│   ├── 02_healthcheck.sql
│   ├── migration_001.sql
│   ├── handover_note.md
│   └── screenshots/
└── tests/
    └── known_answer_checks.md
```

Glavni `README.md` treba da odgovori na:

- šta repo demonstrira;
- koja je baza;
- koji SQL koncept pokriva;
- koje su definicije;
- kako pokrenuti upite;
- koji su verified findings;
- gde su output screenshot-i;
- koje su poznate ogranicenosti;
- kako se radi read-only igra;
- koje je radna kopija i koji je izvorni fajl.

Ne postavljaj `.db` fajlove ako ne znaš licencu i osjetljivost podataka.

Za Brightwater kursni dataset:

- čuvaj radnu kopiju u lokalnom folderu;
- ne commituj backup koji sadrži private ili stvarne podatke;
- ne commituj `-wal` i `-shm`;
- ne commituj lozinke ili server kredencijale;
- ne commituj dobiveni API key.

Ako izvorni dataset ne sme da se objavi:

- ne objavljuj ceo fajl;
- objavi SQL, rezultat, schema opis i agregirane nalaze;
- koristi sintetski ili javni dataset za portfelj.

---

## 9. Javni dataset kao sledeći projekat

Izaberi javni dataset koji te zaista zanima.

Primeri oblasti:

- gradske saobraćajne nesreće;
- sporti;
- filmovi;
- otvoreni finansijski podaci;
- javni transport;
- vremenske stanice;
- energetska potrošnja;
- kulturni događaji;
- istraživački ankete.

Dataset nije dobar samo zato što ima mnogo redova.

Dobar dataset ima:

- jasne kolone;
- dokumentaciju;
- licencu;
- stabilnu verziju;
- osnovni ključ ili logičan identifikator;
- poznat datum;
- opis kako su vrednosti prikupljene;
- barem nekoliko kvalitetnih pitanja.

Pre uvoza proveri:

```text
source
licenca
datum update-a
vlasnik
encoding
header
duplicate policy
NULL policy
decimalna polja
timezone
datum format
```

Sledeći redosled:

```text
1. pročitaj data dictionary;
2. napravi staging tabelu;
3. importuj raw data bez pretpostavljanja;
4. profiluj redove i kolone;
5. izaberi ključ;
6. normalizuj values;
7. napravi CLEAN tabelu;
8. postavi constraints;
9. pokreni 5 poslovnih pitanja;
10. pored svakog upita dodaj poznati očekivani test;
11. napiši 3 nalaza;
12. objavi SQL i agregirane rezultate.
```

Nemoj počet da prepravljajuš i modeluješ podatke bez poznatog data dictionary-a.

Isti dataset može biti početak PostgreSQL verzije kasnije.

---

## 10. Prelazak na PostgreSQL

PostgreSQL je sledeći prirodni sistem jer je mrežna relaciona baza.

SQLite i PostgreSQL koriste isti SQL jezik, ali rešavaju različite probleme.

SQLite je embedded engine u fajlu.

PostgreSQL je server sa bazama, role-ima i konekcijama.

Prva PostgreSQL lekcija treba da obuhvati:

- Docker ili lokalni server;
- kreiranje database i usera;
- connection string;
- `psql`;
- `CREATE TABLE`;
- `SERIAL`/`IDENTITY`;
- `NUMERIC`;
- `BOOLEAN`;
- `DATE`, `TIMESTAMP` i timezone;
- `UUID`;
- `JSONB`;
- foreign keys;
- transaction;
- `ON CONFLICT`;
- index;
- `EXPLAIN`;
- migration tool;
- SQLAlchemy driver;
- test konekciju i rollback.

Ne počinji sa naprednim optimizacijama.

Najpre migriraj jedan mali, poznati dataset.

Preporučeni prvi zadatak:

```text
uzmi Chinook ili mali javni dataset
  -> napravi šemu u PostgreSQL
  -> uvedi podatke
  -> pokreni poznati 10-upit test
  -> uporedi row count
  -> uporedi aggregate
  -> uporedi NULL i decimal
  -> dodaj foreign keys
  -> pokreni EXPLAIN
  -> napravi Alembic migration
```

Najveći rizik je ne samo syntaksa.

Najveći rizici su:

- drugačiji tipovi;
- drugačije generisanje ključa;
- timezone;
- decimal i zaokruživanje;
- varchar i constraint semantika;
- full-text sintaksa;
- JSON vs JSONB;
- locked table i network konekcija;
- transakcije i server roles;
- migration status i aplikacioni pool.

Izvorni [plan učenja](../plan_ucenja/plan_rada_decembar_2026.md) detaljno definiše kriterijum za PostgreSQL kurs.

Ne biraj kurs samo po broju lekcija.

Kurs mora da pokrije server, SQLAlchemy 2.0, migracije i testove, ne samo osnovni `SELECT`.

---

## 11. SQLAlchemy 2.0 sledeći korak

SQLAlchemy nije zamena za SQL.

SQLAlchemy pretvara SQL ili ORM logiku u Python API.

Treba da znaš:

- engine i connection;
- Session;
- mapped class;
- DeclarativeBase;
- column i relationship;
- select;
- Core insert/update/delete;
- named parameter;
- transaction;
- relationship lazy loading;
- eager loading;
- migration.

Postojeći [Brightwater SQLAlchemy README](../sqlalchemy_brightwater/README.md) pokriva paket iz oblasti 07–13.

Sledeći redosled je:

```text
Python klasa i instance
  -> SQLAlchemy ORM model
  -> SQLite engine i Session
  -> Core select i DML
  -> ORM select i JOIN
  -> transakcije i rollback
  -> test database
  -> PostgreSQL engine
  -> psycopg drajver
  -> Alembic migration
  -> FastAPI route i test
```

Prvo ne menjaj celokupni FastAPI projekat.

Prvo uradi mali odvojeni primer:

```python
from sqlalchemy import text
from sqlalchemy import create_engine

engine = create_engine("sqlite+pysqlite:///practice.db")

with engine.connect() as connection:
    rows = connection.execute(
        text("""
            SELECT customer_id, COUNT(*) AS orders
            FROM orders
            WHERE status <> :cancelled
            GROUP BY customer_id
        """),
        {"cancelled": "Cancelled"},
    ).mappings().all()

for row in rows:
    print(dict(row))
```

To nije samo SQLAlchemy primer.

To je isti SQL sa:

- bind parametrima;
- konekcijom;
- Mappings;
- Python outputom;
- bez ručne konkatenacije stringa.

Posle toga isti upit treba da radi kao ORM:

```python
session.execute(
    select(Customer.customer_id, func.count(Order.order_id))
    .join(Order, Customer.customer_id == Order.customer_id)
    .where(Order.status != "Cancelled")
    .group_by(Customer.customer_id)
)
```

ORM nije dokaz da razumeš SQL.

Isti upit mora da se može objasniti u SQL-u i ORM-u.

Ako ORM vraća neočekivani broj redova:

- proveri join;
- proveri relationship;
- proveri distinct;
- proveri lazy/eager loading;
- proveri session state;
- proveri SQL koji SQLAlchemy izvršava;
- proveri taj isti upit direktno u SQL editoru.

---

## 12. FastAPI i aplikacioni sloj

Posle SQLAlchemy osnova sledeći aplikacioni korak je:

```text
engine
  -> SessionLocal
  -> dependency
  -> route
  -> Pydantic response
  -> test
  -> migration
  -> PostgreSQL
```

Ne koristi `Base.metadata.create_all()` kao zamenu za migracije.

`create_all()` može da kreira tabele koje ne postoje, ali ne izvršava dokumentovane šeme izmene za postojeće baze.

Za produkciju koristi:

- Alembic ili drugi migration sistem;
- testnu PostgreSQL bazu;
- transakcioni rollback;
- foreign-key enforcement;
- konekcioni pool;
- timeout;
- structured logging;
- health endpoint;
- backup i restore runbook.

PortfolioItemsAPI i TodoApp ne moraju da budu kompletni istog dana.

Ostavi jedan realan zadatak po ponedeljak:

```text
model
  -> migration
  -> route
  -> test
  -> PostgreSQL run
```

Taj redosled je sigurniji od simultanog dodavanja svih funkcija.

---

## 13. Power BI i reporting

SQL je osnova za report sistem.

Ako želiš da učiš Power BI:

- počni sa exportovanom čistom tabelom;
- poveži dimenzije i činjenice;
- koristi star model gde je prikladno;
- proveri zavisnosti po ključevima;
- proveri agregat sa SQL izvorištem;
- dokumentuj filter i period;
- ne sakrivaj Cancelled i NULL pravilo;
- odvoj business measure od raw tabela.

Power BI neće ispraviti loš SQL model.

Ako revenue upit ne radi u SQL-u, dashboard samo prikazuje pogrešan rezultat u vizuelnom obliku.

Najbolji redosled je:

```text
SQL result
  -> known answer
  -> clean export
  -> relationship model
  -> measure
  -> Power BI visual
  -> dashboard test
```

---

## 14. Kursni practice test i challenge

Transkript preporučuje course review i challenge.

Ako LMS ne čuva lokalnu verziju, napravi svoju proveru u `pitanja_i_odgovori` ili posebnom testnom fajlu.

Krajnji ispit ne treba da bude memorisanje sintakse.

Svrha završnog self-review je da proveriš svoje razumevanje ključnih koncepata pre prelaska na PostgreSQL.

---

### Test oblasti

| Oblast        | Znanje koje mora da se pokaže                |
| ------------- | -------------------------------------------- |
| SELECT        | izbor kolona, alias, izrazi                  |
| WHERE         | filteri, `NULL`, `LIKE`, `IN`, `BETWEEN`     |
| JOIN          | `INNER`, `LEFT`, `RIGHT`, `FULL`, self/cross |
| Aggregate     | `SUM`, `COUNT`, `AVG`, `MIN`, `MAX`          |
| GROUP/HAVING  | grupisanje i filter grupe                    |
| CTE           | reusable logika i rewrite                    |
| Window        | rank, lag/lead, running/rolling              |
| DML           | insert, update, delete, returning            |
| Šema          | tip, constraint, key, strict                 |
| Transakcija   | begin, commit, rollback, savepoint           |
| Migracija     | `user_version`, guard, rebuild               |
| Admin         | backup, restore, integrity, maintenance      |
| Security      | parameter, read-only, locking                |
| Modern SQLite | JSON, FTS5, index, `EXPLAIN`                 |
| Capstone      | poslovno pitanje i handover                  |

---

### Challenge format

Za svaki challenge daj sebi:

```text
1. one-sentence business request;
2. expected input tables;
3. filtering rules;
4. definition of the measure;
5. expected output columns;
6. 3 known-answer examples;
7. SQL solution;
8. SQLAlchemy solution;
9. edge-case test;
10. short business summary.
```

Challenge je uspešan ako možeš da objasniš svaki rezultat bez pregleda rešenja.

---

## 15. Završni self-review

Pre prelaska na PostgreSQL odgovori na sledeća pitanja bez čitanja kursa:

1. Kako `COUNT(*)` i `COUNT(column)` razmenjuju `NULL`?
2. Kada koristiš `INNER JOIN`, a kada `LEFT JOIN`?
3. Kako se izračunava revenue sa `quantity`, `unit_price` i `discount`?
4. Šta `HAVING` razlikuje od `WHERE`?
5. Kada koristiš CTE umesto podupita?
6. Kako `ROW_NUMBER`, `RANK` i `DENSE_RANK` razlikuju tie?
7. Šta je `STRICT` tabela i kada je korisna?
8. Zašto se rebuild metoda koristi za određene šeme promene?
9. Šta transakcija garantuje i šta ne garantuje?
10. Kako se sprečava SQL injection?
11. Kada kreiraš indeks i šta proveravaš posle?
12. Kako `VACUUM INTO` razlikuješ od fizičke kopije?
13. Zašto `integrity_check` ne zamjenjuje `foreign_key_check`?
14. Kako `ATTACH` razdvaja baze u jednoj konekciji?
15. Zašto view nije kopija podataka?
16. Šta `PRAGMA user_version` čuva i čemu ne odgovara?
17. Kako se zatvoren backup restore proverava?
18. Zašto se WAL i `-wal` ne kopiraju ručno?
19. Kako radiš iste upite u SQLAlchemy Core?
20. Kako planiraš sledeći projekat i portfolio?

Ako 15 ili više odgovora možeš da objasniš konkretnim primerom iz baze, približavaš se gotovosti za PostgreSQL.

Ako manje od 15, ponovi:

- `JOIN`;
- agregate i CTE;
- transakcije i migracije;
- jedna capstone lekcija;
- jedan SQLAlchemy primer.

Ne ponavljaj ceo kurs od početka.

Ponovi samo slabu oblast i proveri ju na novom upitu.

---

## 16. Preporučeni 30-dnevni plan

### Nedelja 1: portfolio i auto-provera

- dan 1–2: čist Project 1 repo i README;
- dan 3–4: čist Project 2 repo i findings;
- dan 5–6: dovedi 13/01 i 13/02 capstone nalaze;
- dan 7: kursni mini-test bez gledanja rešenja.

---

### Nedelja 2: javni dataset

- dan 8: izaberi jedan javni dataset;
- dan 9: profiluj i očisti staging;
- dan 10: dodaj tabele i ključ;
- dan 11: napiši 5 SQL pitanja;
- dan 12: proveri known answers;
- dan 13: dodaj SQLAlchemy 2.0 verziju;
- dan 14: objavi agregirani nalaz i README.

---

### Nedelja 3: PostgreSQL osnovni izbor i setup

- dan 15: uspostavi local/Docker server;
- dan 16: napravi database i role;
- dan 17: napravi poznatu malu šemu;
- dan 18: importuj podatke;
- dan 19: ponovi SELECT i JOIN;
- dan 20: uporedi SQLite i PostgreSQL tipove;
- dan 21: dodaj index i test EXPLAIN.

---

### Nedelja 4: SQLAlchemy i FastAPI

- dan 22: Python model i Session;
- dan 23: Core `select` i DML;
- dan 24: ORM JOIN i relationship;
- dan 25: transaction i rollback;
- dan 26: testna baza;
- dan 27: Alembic migration;
- dan 28: jedan FastAPI route;
- dan 29: PostgreSQL smoke test;
- dan 30: portfolio review i sledeći fokus.

Plan nije memorisanje.

Svaki dan mora da ima:

- rezultat;
- grešku;
- ispravnu vrednost;
- poznati test;
- sledeći zadatak.

---

## 17. Kada si spreman za PostgreSQL kurs

Kriterijum nije samo završena poslednja lekcija.

Spreman si ako možeš da:

- napišeš upit bez kucanja rešenja;
- objasniš join redosled;
- prepoznaš side-effect duplog reda;
- znaš razliku između realne i agregatne tabele;
- napišeš transakciju sa rollback testom;
- napraviš sigurnu migration kopiju;
- proveriš backup restore;
- napišeš isti upit u SQLAlchemy Core;
- objasniš razliku između SQLite fajla i PostgreSQL servera;
- znaš da ne preuzimaš AI upit bez izvršavanja;
- možeš da objasniš tri nalaza iz projekta.

PostgreSQL kurs ne treba da ponavlja čitav osnovni SQL.

Treba da pomeri:

- od fajl-a ka serveru;
- od lokalnog procesa ka role-ima i konekcijama;
- od SQLite tipova ka strožim tipovima;
- od ručne migracije ka Alembic sistemu;
- od memorijske vežbe ka testnoj i produkcionoj bazi;
- od upita ka FastAPI aplikaciji i API testovima.

---

## 18. Završni ishod

Naučio si da ne postavljaš upit samo da bi dobio tabelu.

Postavljaš upit da bi dobio odgovornu poslovnu odluku.

Naučio si da ne menjaš šemu bez backup-a.

Ne menjaš podatke bez poznate granice.

Ne indeksiraš sve dok plan ne pokaže problem.

Ne resetuješ bazu jer je upit sporen.

Ne predaješ rezultat bez `row count`, `integrity_check`, test perioda i pogleda na rubne slučajeve.

Isti obrazac važi u sledećem kursu:

```text
SQL
  -> model
  -> application
  -> migration
  -> PostgreSQL
  -> test
  -> FastAPI
  -> portfolio
```

U sledećem kursu nastavljaš isti način razmišljanja, samo sa drugim serverom i drugim mehanizmom.

---

## 19. Ocena i povratna informacija

Ako želiš da pomogneš drugim učenicima i autoru kursa, po završetku možeš da ostaviš kratku ocenu i review.

Dobar review nije samo „fantastičan kurs“.

Najkorisnija povratna informacija objašnjava:

- koja oblast je bila najkorisnija;
- koji primer je svezao prethodnu logiku;
- gde je kurs bio prebrz;
- gde je bila nedovoljna ilustracija;
- da li su Brightwater primeri i capstone jasni;
- da li je SQLAlchemy dodatak bio dovoljno povezan sa SQL-om;
- koji prvi praktični zadatak želiš sledeći.

Ne moraš da ostaviš poverljive podatke o kompaniji, bazama ili poslodavcu.

U javnom reviewu nemoj objaviti:

- privatnu IP adresu;
- API ključ;
- server lozinku;
- prodajne podatke iz stvarnog sistema;
- lične podatke;
- ključeve, token vrednosti ili connection string.

Zahvalnost i kratki opis iskustva pomažu drugima da nađu kurs i autoru da poboljša redosled, primere i testove.

Hvala ti što si radio sa Brightwater i Chinook bazama.

Nastavi sa upitima.

---
