# 13/02 - Brightwater: rukovanje zdravom bazom i handover

## Cilj lekcije

Mei Tanaka je odobrila predlog novih loyalty tierova.

Pre nego što website tim bude povezan sa Brightwater bazom, Sam traži da baza bude spremna za produkcionu upotrebu.

Ovaj capstone deo povezuje sve oblasti kursa:

- sigurnosni backup pre bilo kakve promene;
- `PRAGMA integrity_check` i `PRAGMA foreign_key_check`;
- `EXPLAIN QUERY PLAN`;
- jedinstveni composite index;
- `ANALYZE` i statistika query plana;
- rebuild migration;
- `PRAGMA user_version`;
- migration guard i ponovni poziv;
- `VACUUM INTO`;
- `.restore` i poređenje redova;
- WAL režim;
- handover dokumentacija;
- SQLAlchemy 2.0 Core implementacija;
- granice `sqlite3`, `sqldiff` i restore procesa.

Ova lekcija se ne oslanja samo na očekivani kursni ispis.

Svaki korak mora da se verifikuje nad konkretnom radnom kopijom i nad krajnjim stanjem baze.

Prethodna lekcija: [13/01 - Brightwater Loyalty Programme](./01_capstone_part_1_brightwaters_loyalty_programme.md).

Sledeća lekcija: [13/03 - Sledeći koraci](./03_next_steps.md).

Materijal je napravljen prema [transkriptu](../transcripts/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database_transcript.txt), [Capstone brief-om](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_brief.txt), [Capstone handover template-om](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_handover_note_template.txt), [kursnim SQL primerom](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/46_capstone_part2_terminal.sql) i [migration skriptom](../07_course_updates_intro/SQLite_course_lesson_files/migration_001.sql).

## 1. Šta znači „healthy database“

Healthy baza nije samo baza koja se uspešno otvara.

Za ovu lekciju „healthy“ znači da su istovremeno zadovoljeni:

```text
1. fizički integritet fajla;
2. strani ključevi i reference;
3. poznati migration user_version;
4. stabilna i proverena šema;
5. indeksiran upit koji se stvarno koristi;
6. backup pre migracije;
7. dokaz da backup može da se restore-uje;
8. pravilan concurrency režim;
9. dostupan handover postupak i rezultati.
```

Svaki od ovih uslova govori drugačije:

- `integrity_check` govori o B-tree, stranama, redovima i internom SQLite integritetu;
- `foreign_key_check` govori o strani ključevima;
- `user_version` govori o aplikacionoj migraciji;
- `EXPLAIN QUERY PLAN` govori o planu upita;
- backup i restore govori o recover procesu;
- WAL govori o reader/writer concurrency modelu;
- handover note govori o operativnom procesu.

Jedan pojedinačan status indikator ne menja ostale provere.

Na primer, baza može imati `integrity_check = ok`, ali da nema potreban index.

Baza može imati index, ali da je migration skripta pokrenuta dva puta.

Baza može imati migration1, ali restore test nije uspeo.

## 2. Šta se ne menja u ovoj lekciji

Ne menja se originalni lesson fajl:

```text
07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
```

Koristi se sveža radna kopija:

```text
playground/capstone/13_02/brightwater_handover.db
```

Ova radna kopija ostaje zasebna od:

- `brightwater_practice.db`;
- 13/01 `brightwater_capstone.db`;
- backup fajlova;
- restore test fajla;
- kursne referentne baze.

Praktični workflow je:

```text
izvorna brightwater.db
  -> nova brightwater_handover.db kopija
  -> backup pre migration
  -> health check
  -> index i ANALYZE
  -> migration1
  -> post-migration health check
  -> backup posle migration
  -> restore test
  -> WAL
  -> handover note
```

Verifikovana početna radna kopija:

```text
customers = 500
orders = 3413
order_items = 6826
integrity_check = ok
PRAGMA user_version = 0
```

Verifikovani final:

```text
customers = 500
orders = 3413
order_items = 6826
integrity_check = ok
PRAGMA foreign_key_check = no rows
PRAGMA user_version = 1
view v_loyalty_proposal = 473 rows
```

Verifikovani `new_tier` count posle migration1:

```text
NULL    27
Bronze  359
Gold    11
Silver  103
```

`27 NULL` rezultata nisu duplikati i nisu migracioni gubitak.

Svaki customer red ostaje u tabeli.

Za tih 27 kupaca loyalty view nema novi tier jer nema realne prodaje u 12-mesečnom cutoff prozoru, ili im nije moguće izvesti iznos po kursnom pravilu.

## 3. Safety backup sa `VACUUM INTO`

Prvi korak je backup pre migracije:

```sql
VACUUM INTO 'playground/capstone/13_02/brightwater_before_loyalty.db';
```

`VACUUM INTO` pravi:

- novi i nefragmentiran database fajl;
- konsistentni snapshot;
- backup iz zatvorenog ili aktivnog consistent state-a;
- izlazni fajl koji ne sme postojati pre poziva.

Ako izlazni fajl već postoji, `VACUUM INTO` se neće prepisivati.

Pre ponovnog pokretanja skripte moraš namerno obrisati samo stari, jasno označeni testni backup.

Ne koristiš:

```text
brightwater.db copy2 brightwater_backup.db
```

kada baza radi u WAL režimu.

Fizičko kopiranje samo `.db` fajla može da preskoči sadržaj koji još nije checkpointovan u `-wal` fajlu.

Bez kontrole procesa i lockova, kopija može biti nekompletna.

`VACUUM INTO` je siguran snapshot mehanizam jer ga izvodi SQLite.

Backup nije isto što i migracija:

```text
backup čuva prethodno stanje
migracija transformiše stanje
```

Dobar handover čuva bar jedan backup:

- pre migracije;
- posle testiranja;
- sa datumom;
- van originalnog direktorijuma ili u odvojenoj lokaciji.

## 4. `PRAGMA integrity_check`

Health check se pokreće nad radnom kopijom:

```sql
PRAGMA integrity_check;
```

Očekivani rezultat je jedan red:

```text
ok
```

`integrity_check` proverava:

- strukturu stranica;
- freelist i page reference;
- redove i indeks;
- UNIQUE i NOT NULL provere koje su dostupne u fajlu;
- određene B-tree i constraint provere.

`integrity_check` nije isto što i poslovna validnost.

Može vratiti `ok` iako:

- tierovi nisu pravilno izračunati;
- 27 kupaca imaju `NULL new_tier`;
- postoji stari `customer_id` bez realne porudžbine;
- statusi i nazivi nisu konzistentni;
- upit koristi lošu poslovnu definiciju.

Za brži, površniji signal koristi se:

```sql
PRAGMA quick_check;
```

`quick_check` ne radi sve provere koje rade `integrity_check`.

Za handover se koristi puni `integrity_check`.

Ako SQLite vrati više redova grešaka:

```text
0 rows = no problem
1 or more = inspect and restore, do not migrate
```

Ne nastavi sa migration1 ako `integrity_check` nije `ok`.

Najsigurniji put je:

```text
zaustavi aplikaciju
  -> očitaj backup
  -> restore provernu kopiju
  -> revidiraj original
  -> ponovi.
```

## 5. `PRAGMA foreign_key_check`

`foreign_keys = ON` nije trajna osobina baze.

Mora se postaviti u svakoj konačnoj aplikacionoj konekciji:

```sql
PRAGMA foreign_keys = ON;
```

Za migration skriptu se često privremeno isključuje:

```sql
PRAGMA foreign_keys = OFF;
```

To omogućava rebuild tablice.

Posle rebuild-a se ponovo uključuje i koristi se:

```sql
PRAGMA foreign_key_check;
```

Očekivani rezultat je nula redova.

Svaki red koji nastane opisuje foreign-key prekršaj:

```text
table
rowid
parent
fk_index
```

Ako postoje redovi:

- ne potvrđuj migraciju;
- ne postavljaj `user_version`;
- rollback transakcije;
- revidiraj copy i primerke;
- ponovi rebuild.

Foreign key check nije isto što i automatsko čišćenje.

Ne uklanja redove i ne popravlja referentni problem.

## 6. Loyalty query i `EXPLAIN QUERY PLAN`

Upit koji se koristi u capstone part 1 ima filter po:

```text
customer_id
order_date
status
customer_id IS NOT NULL
```

Tipična forma:

```sql
SELECT
    o.customer_id,
    SUM(
        oi.quantity
        * oi.unit_price
        * (1 - oi.discount)
    )
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL
  AND o.status <> 'Cancelled'
  AND o.order_date >= '2025-10-31'
GROUP BY o.customer_id;
```

Pre indexa je u ovoj Brightwater kopiji plan:

```text
SCAN oi
SEARCH o USING INTEGER PRIMARY KEY (rowid=?)
USE TEMP B-TREE FOR GROUP BY
```

Plan znači da SQLite koristi 6826 `order_items` redova kao glavni scanner.

Zatim za svaku stavku traži pripadajuću porudžbinu preko primary key-a.

To nije izabran operator za svaki veličinski plan.

Veća baza može biti mnogo sporija.

Novi composite index je:

```sql
CREATE INDEX idx_orders_cust_date
ON orders(customer_id, order_date);
```

Poredak kolona je važan.

`customer_id` je prvo jer upit ga koristi u joinu i filtrira u loyalty CTE-u.

`order_date` je drugo jer upit koristi opseg:

```sql
order_date >= '2025-10-31'
```

Nakon indexa plan je:

```text
SEARCH o USING INDEX idx_orders_cust_date (customer_id>?)
SEARCH oi USING INDEX sqlite_autoindex_order_items_1 (order_id=?)
```

Plan više ne skenira sve `order_items` kao početnu tablu.

Pokreće search nad `orders`, zatim search za stavke po `order_id`.

Za existing `order_items` primary key, SQLite ima `sqlite_autoindex_order_items_1`.

Zato nije potreban novi index na `order_items.order_id`.

Dodavanje duplog indexa troši disk prostor i povećava trošak pisanja.

Može usporiti INSERT/UPDATE/DELETE operacije.

`EXPLAIN QUERY PLAN` je samo plan za trenutnu statistiku i broj podataka.

Ako se podaci značajno promene:

```text
ponovo pokreni EXPLAIN;
ponovo pokreni ANALYZE;
uporedi actual duration;
proveri realan dataset.
```

`ANALYZE` prikuplja statistike koje SQLite query planner koristi:

```sql
ANALYZE;
```

`PRAGMA optimize` može da izabere slična automatska podešavanja, ali ne zamenjuje sve:

- query plan review;
- index review;
- workload test;
- plan test u drugim environmentima;
- root-cause analiza spora.

Nije potrebno dodati index na svaku kolonu iz upita.

Dobar index mora da odgovara:

```text
join
filter
sort
group
version
data volume
```

## 7. `ANALYZE` i `PRAGMA optimize`

Posle indexa se pokreće:

```sql
ANALYZE;
PRAGMA optimize;
```

`ANALYZE` puni:

```text
sqlite_stat1
sqlite_stat4 (ako je uključen u buildu)
```

SQLite build u kursnom runtime-u može imati različite statističke tabele i opciona podešavanja.

Ne pretpostavljaj da je `sqlite_stat4` aktivan samo na osnovu jednog doma.

`ANALYZE` ne optimizuje podatke u tuple sense.

On daje query planneru procene raspodele vrednosti i veličine.

Na malom kursnom fajlu rezultat može biti isti zbog malog dataset-a.

Na velikom dataset-u statistika može imati veliki uticaj.

`PRAGMA optimize` je preporučeno povremeno pokretanje, ne komanda koja se mora pokretati posle svake transakcije.

Često je pozvati pri normalnom app shutdownu ili iz maintenance job-a.

Za handover neću pretpostaviti da je `ANALYZE` jednokratni proces koji se nikada ponovo ne pokreće.

Ako se podaci drastično menjaju, ponovi maintenance.

## 8. Rebuild migration i `PRAGMA user_version`

Migration1 dodaje:

```text
customers.new_tier
```

Tip je:

```sql
TEXT CHECK (new_tier IN ('Gold', 'Silver', 'Bronze'))
```

CHECK ne dodaje `NOT NULL`.

Zato je 27 redova sa `NULL` dozvoljeno.

Redovi koji nemaju loyalty proposal ostaju u tabeli bez nove procene.

`ALTER TABLE ADD COLUMN` ne može da postavi složeno polje sa tierom i automatskim popunjavanjem iz view-a.

Zato se koristi rebuild method:

```text
1. čuvaj podatke i derived tiers u TEMP tabeli;
2. kreiraj novu tabelu;
3. kopiraj podatke;
4. odbaci staru tabelu;
5. preimenuj novu tabelu;
6. rekreiraj indexe i view;
7. proveri foreign keys;
8. postavi novu user_version;
9. commit.
```

`PRAGMA user_version` čuva broj migracije u database fajlu:

```sql
PRAGMA user_version;
PRAGMA user_version = 1;
```

Početna vrednost je `0`.

`PRAGMA user_version = 1` ne pokreće migraciju sam po sebi.

Samo beleži broj koji je skripta izabrala.

Migraciona skripta mora da proveri početnu verziju.

Zato migration1 koristi temp guard tabelu:

```sql
CREATE TEMP TABLE IF NOT EXISTS _guard (
    v INTEGER,
    CONSTRAINT "migration 001 already applied"
    CHECK (v = 0)
);

INSERT INTO _guard
SELECT user_version
FROM pragma_user_version;
```

Ako je verzija:

```text
0 -> insert prolazi
1 -> CHECK constraint fails
```

Verifikovana greška pri drugom pokretanju je:

```text
CHECK constraint failed: migration 001 already applied
exit_status=1
```

`.bail on` zaustavlja čitanje CLI skripte na prvoj grešci.

Bez guard-a skripta bi mogla:

- ponovo da pokuša rebuild;
- ponovo da učita view;
- dropnutu staru tabelu;
- započeti transakciju koja možda nije potpuna;
- promenu koja nije idempotentna;
- zavesti handover dokumentaciju.

Guard je mali mehanizam koji štiti korisnika od pogrešne migracije.

## 9. Redosled rebuild migracije

Migration1 je pažljivo podeljen u redoslede operacija.

### Korak 1: Save new tiers

View se kreira ako ne postoji:

```sql
CREATE VIEW IF NOT EXISTS v_loyalty_proposal AS
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    cu.loyalty_tier AS current_tier,
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    ROUND(spend, 2) AS spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id;
```

`CREATE TEMP TABLE tiers AS`
sadrži:

```text
customer_id
new_tier
```

`new_tier` se čuva u privremenoj tabeli pre nego što se tabela `customers` zamenjuje.

Bez toga, može se izgubiti računati tier u procesu.

### Korak 2: Drop view

View zavisi od `customers`.

Pre dropa tabele mora se ukloniti view:

```sql
DROP VIEW v_loyalty_proposal;
```

Ako view ostane i migration promeni ime ili tabelu, može doći do `no such table` greške pri kasnijem izvršavanju.

### Korak 3: Create customers_new

Nova tabela ima isti skup kolona plus:

```sql
new_tier TEXT CHECK (
    new_tier IN ('Gold', 'Silver', 'Bronze')
)
```

Customer primary key ostaje:

```sql
customer_id INTEGER PRIMARY KEY
```

NOT NULL pravila postojeći kolona ostaju ista.

### Korak 4: Copy data

Upit koristi `LEFT JOIN`:

```sql
INSERT INTO customers_new
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.phone,
    c.city,
    c.state,
    c.joined_on,
    c.loyalty_tier,
    t.new_tier
FROM customers AS c
LEFT JOIN temp.tiers AS t
  ON t.customer_id = c.customer_id;
```

`LEFT JOIN` je važan.

Kupci bez view reda imaju `NULL new_tier` umesto da se izbace iz nove tabele.

### Korak 5: Swap table

Redosled je:

```sql
DROP TABLE customers;
ALTER TABLE customers_new RENAME TO customers;
```

Sa `PRAGMA legacy_alter_table = ON`, rename ne čuva stara imena u zavisnim view-ovima i triggerima nepredvidivo.

Sa `PRAGMA foreign_keys = OFF`, rebuild ne blokira stranim referencama koje privremeno zaglave.

U realnom projektu moraš da:

- izračunaš sve zavisne objekte;
- rekreiraš sve relevantne triggere;
- rekreiraš sve relevantne indekse;
- proveriš view;
- validiraš ostatak relacija;
- koristiš backup;
- koristiš transakciju;
- testiraš rollback.

## 10. Transakcija i `COMMIT`

Rebuild operacije moraju biti u transakciji:

```sql
BEGIN;

-- čuvanje
-- rebuild
-- copy
-- rename
-- view
-- foreign_key_check
-- user_version

COMMIT;
```

Ako jedan korak ne uspe:

```sql
ROLLBACK;
```

Problem je u tome što SQLite i neki external process mogu imati locking ograničenja.

Čuvaj aplikaciju dok se migracija ne završi.

Za live migraciju:

1. najavim maintenance window;
2. zaustavi app write traffic;
3. proveri WAL i busy timeout;
4. napravi backup;
5. pokreni migraciju;
6. proveri integrity i foreign keys;
7. proveri redove i user_version;
8. pokreni app smoke test;
9. tek onda otpusti write traffic.

Ako app i dalje radi dok se tabela dropuje i preimenuje:

- postojeće statement objekti mogu biti zastareli;
- aplikacija može imati stale schema cache;
- connection može ponovo koristiti stari view;
- drugi proces može videti privremene lockove;
- rollback i commit moraju imati jasno pravilo.

## 11. Post-migration backup i restore

Posle migracije treba novi dated snapshot:

```sql
VACUUM INTO 'brightwater_2026_12_03.db';
```

To nije isti backup kao safety backup.

Safety backup čuva pre-migration stanje.

Dated backup čuva finalno handover stanje.

Poređenje restore-a:

```text
live customers       500
restore customers    500

live orders          3413
restore orders       3413

live order_items     6826
restore order_items  6826

live proposal_rows   473
restore proposal_rows 473
```

Provera restore je data-level, ali ne i jedini test.

Još se proverava:

- `integrity_check`;
- `foreign_key_check`;
- `PRAGMA user_version`;
- schema objekti;
- view;
- index;
- kritični app upiti;
- select i write smoke test;
- rollback scenarije.

Princip je:

```text
restore test is a recovery proof,
not a promise that application can connect.
```

`.restore` se koristi nad novom, praznom ili posebnom restore datotekom.

Ne restoreuj pre live fajl dok se app i dalje konektuje.

Tipičan postupak:

```text
1. stop app;
2. make backup;
3. open restore_check.db;
4. restore backup;
5. integrity_check;
6. compare counts;
7. open live or copy;
8. rename live files only after verification;
9. restart app;
10. smoke test.
```

## 12. WAL režim

Na kraju se handover baza prebaca u WAL režim:

```sql
PRAGMA journal_mode = WAL;
```

Očekivani rezultat je:

```text
wal
```

WAL znači:

- čitaoci ne moraju da čekaju pisce u normalnom toku;
- pisci i čitaoci mogu istovremeno raditi;
- promene se najpre upisuju u WAL;
- checkpoint prenosi promene u glavni `.db` fajl;
- reader i writer operacije zavise od aktivnih konekcija i lockova.

WAL se ne menja tako što se ručno kopiraju ili brišu:

```text
brightwater.db
brightwater.db-wal
brightwater.db-shm
```

Ne kopiraj samo `.db` fajl dok su promene u WAL-i.

Ne briši `-wal` i `-shm` dok su konekcije aktivne.

U normalnom zatvaranju poslednja konekcija može da uradi checkpoint i ukloni WAL fajlove.

`PRAGMA wal_checkpoint(PASSIVE)` se može koristiti za proveru:

```sql
PRAGMA wal_checkpoint(PASSIVE);
```

Režim WAL se čuva u fajlu i mora biti postavljen na live database-u.

Svaka konekcija:

```sql
PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;
```

Pri normalnom zatvaranju aplikacije:

```sql
PRAGMA optimize;
```

Ako se koristi network filesystem ili shared folder:

- WAL locking može imati ograničenja;
- SQLite nije centralni server;
- NFS i file share locking može da se razlikuje;
- produkcioni server mora da bude testiran pre handover-a.

## 13. Handover dokumentacija

Handover note mora da sadrži realne vrednosti, ne prazne ili generičke.

Za ovaj capstone:

```text
Database: brightwater_handover.db
Location: playground/capstone/13_02/
Prepared by: SQLite course student
Date: 2026-12-03
```

Potrebna polja:

```text
PRAGMA user_version
migration applied
SQLite version
integrity_check
foreign_key_check
indexes
journal mode
foreign_keys setting
busy timeout
backup names
backup location
retention
restore test date
restored row counts
known issues
```

Verifikovane vrednosti za kursnu radnu kopiju:

```text
SQLite runtime = 3.54.1
user_version = 1
integrity_check = ok
foreign_key_check = no rows
journal_mode = wal
idx_orders_cust_date = orders(customer_id, order_date)
customers = 500
orders = 3413
order_items = 6826
proposal_rows = 473
```

Poznata ograničenja:

```text
27 customers new_tier = NULL
27 customers are not included in 12-month proposal
v_loyalty_proposal is query-based view
no production email or marketing automation
no current application connection test
```

Ne piši da je baza „production-ready“ samo zato što `integrity_check` i view postoje.

Production readiness zavisi od:

- restore procedure;
- observability;
- monitoring;
- backup schedule;
- migration ownership;
- access control;
- app smoke test;
- load test;
- runbook;
- rollback procedure.

## 14. SQLAlchemy 2.0 pristup

SQLAlchemy paket koristi isti Brightwater handover tok.

Python script:

1. pravi svežu capstone kopiju iz lesson source-a;
2. otvara SQLAlchemy engine;
3. radi `integrity_check`;
4. pokreće pre-plan;
5. kreira index;
6. pokreće post-plan;
7. pokreće `ANALYZE`;
8. guarduje i radi migration1;
9. pravi dated backup;
10. restore test u separate copy;
11. postavlja WAL;
12. ispisuje verifikovane vrednosti.

SQLAlchemy primer koristi:

```python
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
```

Primer:

```python
engine = create_engine(
    URL.create(
        "sqlite+pysqlite",
        database=str(handover_db),
    )
)

with engine.connect() as connection:
    integrity = connection.exec_driver_sql(
        "PRAGMA integrity_check"
    ).scalar()
```

Za named parametre može da se koristi:

```python
statement = text("""
    SELECT ...
    WHERE o.order_date >= :cutoff
""")

rows = connection.execute(
    statement,
    {"cutoff": "2025-10-31"},
).mappings().all()
```

Za DDL i rebuild:

```python
with engine.begin() as connection:
    connection.exec_driver_sql(
        "PRAGMA foreign_keys = OFF"
    )
    connection.exec_driver_sql(
        "CREATE INDEX IF NOT EXISTS ..."
    )
    connection.exec_driver_sql(
        "PRAGMA user_version = 1"
    )
```

Ali `PRAGMA foreign_keys = OFF` mora da bude van aktivne write transakcije.

U skripti se prvo postavlja:

```text
foreign_keys OFF
legacy_alter_table ON
```

pa se tek zatim startuje transakcija.

SQLAlchemy ne menja migracioni problem.

SQLAlchemy je Python API koji šalje isti SQLite SQL.

Ako se migracija radi samo u SQLAlchemy DDL-u bez backup-a i guard-a, ona i dalje može da bude nebezbedna.

Za ove kursne skripte je zaključano pravilo:

- SQLAlchemy za prosece i plan;
- transakcija za rebuild;
- backup pre promene;
- restore test posle promene;
- guard za ponovni poziv;
- originalne baze ostaju neizmenjene.

## 15. Česte greške

### Greška 1: backup posle migracije

Ako se safety backup napravi tek posle migracije, nema povratka na staru šemu.

Backup mora da bude pre promenom.

### Greška 2: migracija bez guard-a

Drugi poziv može da pokuša ponovnu rekonstrukciju.

`PRAGMA user_version` mora da se proveri ili guard mora da povrati postojan error.

### Greška 3: `DROP TABLE customers` bez view-a i foreign-key pripreme

View, triggeri i indeksi mogu zavisiti od tabele.

Moraju se rekreirati ili sačuvati pre live promene.

### Greška 4: kopiranje svega bez `LEFT JOIN`

`INSERT INTO customers_new SELECT ... FROM customers JOIN tiers`

izbacuje kupce bez loyalty view reda.

Očekivani skup mora da sadrži svih 500 kupaca.

### Greška 5: preskakanje `foreign_key_check`

Rebuild može da promeni `DROP TABLE` i primary key redosled.

Provera stranih ključeva mora da se pokrene pre commit-a ili odmah posle u drugoj transakciji.

### Greška 6: ručno brisanje WAL fajlova

Ako postoje aktivne konekcije, `.db-wal` i `.db-shm` nisu bezbedni za ručno uklanjanje.

Koristi normalno zatvaranje, checkpoint i SQLite backup mehanizam.

### Greška 7: korišćenje read-only baze za migraciju

Migracija zahteva write engine.

Koristi radnu kopiju i nikada referentni lesson fajl.

Read-only engine može da ispiše plan i health, ali ne može da kreira index.

### Greška 8: index samo po `customer_id`

Upit koristi i opseg po `order_date`.

Composite index:

```text
(customer_id, order_date)
```

bolje prati sekvencu filtera nego dva odvojena indexa u ovom kursnom primeru.

To ne znači da je svaki composite index najbolji za sve workload-ove.

Prvo se proverava plan i actual usage.

### Greška 9: verovanje samo u `integrity_check`

`integrity_check` ne dokazuje da je:

- migracija 1 bila pravilna;
- view računa novu politiku;
- index se koristi;
- backup se može restore-ovati;
- aplikacija može da se poveže;
- WAL concurrency prolazi stres test.

Sve to zahteva odvojene provere.

### Greška 10: `sqldiff` kao jedina razlika

`sqldiff` ne dolazi u svakoj SQLite instalaciji.

U ovom runtime-u:

```text
sqldiff nije dostupna
sqlite3_rsync nije dostupna
```

Ipak se mogu izvršiti:

- count i schema razlike;
- content diff tabele;
- view check;
- foreign key check;
- backup restore test;
- verzija i handover report.

Ako je `sqldiff` instaliran u drugoj okolini, kursno upoređivanje je:

```bash
sqldiff --summary brightwater_before_loyalty.db brightwater.db
```

Ne pretpostavi da je samo summary dovoljan za slanje u produkciju.

Summary mora da se poveže sa planiranim migration1.

## 16. Tvoj zadatak

Iz korena repozitorijuma pripremi svežu radnu kopiju:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02
cp fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_handover.db
```

Pokreni CLI skriptu:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_handover.db
```

U promptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/23_brightwater_healthy_handover.txt
```

Pokreni čisti SQL:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_handover.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/sql/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.sql"
```

Pokreni SQLAlchemy 2.0:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
.venv/bin/python \
fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.py
```

Zatim proveri finalna stanja:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA user_version;
PRAGMA journal_mode;
PRAGMA index_list('orders');
SELECT new_tier, COUNT(*) AS customers
FROM customers
GROUP BY new_tier;
SELECT COUNT(*) AS proposal_rows
FROM v_loyalty_proposal;
```

Očekivani rezultat:

```text
integrity_check = ok
foreign_key_check = no rows
user_version = 1
journal_mode = wal
new_tier counts = 27 NULL, 359 Bronze, 11 Gold, 103 Silver
proposal_rows = 473
```

Izvrši drugi migracioni poziv samo nad kopijom.

Očekivana greška je:

```text
CHECK constraint failed: migration 001 already applied
```

Ta greška potvrđuje da guard radi.

Nakon toga popuni [handover note](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_handover_note_template.txt) sa stvarnim rezultatima.
