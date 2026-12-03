# 06 - Migracije i sigurna promena šeme

## Cilj lekcije

---

Finansijski tim želi dve promene nad Brightwater tabelom `gift_cards`:

```text
1. card_code mora ostati TEXT u STRICT tabeli;
2. expires_on mora dobiti vrednost i mora biti NOT NULL.
```

Posle toga sledeća promena dodaje CHECK pravilo za `status`:

```text
Active
Frozen
Expired
```

Te promene ne treba da se upisuju ručno u svaku bazu.

Treba da se testiraju na kopiji, čuvaju kao script, primenjuju istom vrstom i zabeleže koju verziju baza već ima.

U ovoj lekciji učiš:

- šta je migracija i čime se razlikuje od backup-a;
- šta je `PRAGMA user_version`;
- kako migracija čuva odigranu i neodigranu verziju;
- kako guard sprečava dvostruko pokretanje;
- kako `CREATE TABLE new`, copy, drop, rename i recreate rade rebuild method;
- zašto se FOREIGN KEY i legacy ALTER pragme koriste u određenom redosledu;
- kako dodati `NOT NULL`, `STRICT` i `CHECK` promenama koje `ALTER TABLE` ne može direktno;
- kako se rekreiraju indexi, trigere i view-ovi;
- kako testirati migraciju na kopiji;
- kako ponoviti migration1 i migration2 bez dvostrukog čitanja;
- kako SQLAlchemy 2.0 može pokrenuti migracioni skript;
- razliku prema Alembic-u i PostgreSQL migracijama;
- koje rubne slučajeve moraju biti pokriveni pre live promene.

Prethodna lekcija: [05 - Održavanje baze](./05_maintenance.md).

Sledeća lekcija: [07 - Settings, locking i security](./07_settings_locking_and_security.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations_transcript.txt), kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/41_migrations_terminal.sql) i migration fajlovima:

- [migration_001.sql](../07_course_updates_intro/SQLite_course_lesson_files/migration_001.sql);
- [migration_gift_cards.sql](../07_course_updates_intro/SQLite_course_lesson_files/migration_gift_cards.sql);
- [migration_002_answer.sql](../07_course_updates_intro/SQLite_course_lesson_files/4%20Exercise%20answers/migration_002_answer.sql).

---

## 1. Šta je migracija

Migracija je skripta koja menja bazu iz poznate prethodne verzije u poznatu sledeću verziju.

Primer:

```text
verzija 0
  -> migration 1
  -> verzija 1
  -> migration 2
  -> verzija 2
```

Migracija može da menja:

- `CREATE TABLE`;
- `DROP TABLE`;
- `ALTER TABLE`;
- `CREATE INDEX`;
- `DROP INDEX`;
- `CREATE VIEW`;
- `CREATE TRIGGER`;
- postojeće podatke;
- constraints;
- početne ili strane ključeve;
- šemu i data cleanup.

Migracija nije samo SQL backup.

Backup čuva stanje podatka i šeme.

Migracija opisuje transformaciju jedne šeme u drugu.

Dobra migraciona skripta mora da radi samo iz poznatog početnog stanja.

To znači da ne sme:

- pretpostaviti da kolona ne postoji;
- pretpostaviti da je tabela već promenjena;
- ponoviti `INSERT` koji duplira podatke;
- preskočiti proveru stranih ključeva;
- biti zavisna od ručno izvršenog `ALTER TABLE`;
- menjati live bazu bez probne i backup kopije.

---

## 2. Zašto se struktura ne menja ručno

Ako se u produkcionom fajlu ručno otvori SQLite CLI i unese:

```sql
ALTER TABLE gift_cards
ADD COLUMN expires_on TEXT;
```

to ne stvara isti proces u svim bazama.

Ako tri baze imaju različite verzije:

```text
SAM laptop:    verzija 0
website:       verzija 1
store server:  još nije poznato
```

svako može imati drugačije stanje.

Migracija:

1. čita trenutnu verziju;
2. proverava da li je ova migracija valjana;
3. radi strukture u transakciji;
4. kopira podatke;
5. proverava referentne i fizičke integritete;
6. postavlja sledeću verziju;
7. potvrđuje promenu.

Ako je skripta pokrenuta u svim bazama, svaka kopija može završiti istu verziju.

---

## 3. `PRAGMA user_version`

SQLite ima fajl-specifičan user-defined schema version:

```sql
PRAGMA user_version;
```

`PRAGMA user_version` vraća integer koji aplikacija definiše.

Početna vrednost novog ili nepromenjenog schema fajla je:

```text
0
```

Promena se radi:

```sql
PRAGMA user_version = 1;
PRAGMA user_version = 2;
```

User version ne izvodi migracije automatski.

On samo čuva broj koji definisali korisnik i skripta.

Nisu isto:

```text
PRAGMA user_version
```

i:

```text
PRAGMA schema_version
```

`PRAGMA schema_version` je interno SQLite counter za semantičke šeme.

Ne koristi se kao aplikaciona migration guard vrednost.

Za kursni migracioni sistem koristimo `PRAGMA user_version`.

---

### 3.1 Primer stanja

Pre migracija:

```text
user_version = 0
```

Posle migration 001:

```text
user_version = 1
gift_cards is STRICT
gift_cards.expires_on EXISTS and is NOT NULL
```

Posle migration 002:

```text
user_version = 2
gift_cards.status ima CHECK ograničenje
```

Ako baza ima:

```text
user_version = 2
```

migration 001 mora da se preskoči.

Ako se pokrene, guard mora da odbije promenu.

---

## 4. Guard migracije

Guard proverava početnu verziju.

Jedan kursni obrazac je:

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

Ako je user_version 0:

```text
CHECK v=0 prolazi
```

Ako je user_version 1:

```text
CHECK constraint failed
```

Migracija se ne nastavlja.

Guard može da se koristi u:

- `CREATE TEMP TABLE`;
- transaction state;
- aplikacionoj Python veri;
- shell wrapperu.

Alembic i drugi migration alati obično imaju vlastitu tabela istorije.

U kursu koristimo `PRAGMA user_version`.

---

### 4.1 Zašto je `CHECK` korisniji od notice printa

Print:

```sql
.print Migration already applied
```

može da bude samo informacija.

Ako se skripta nastavlja posle toga, može da ponovo:

- kreira tabelu;
- kopira podatke;
- postavi verziju;
- završi delimično.

Temp guard sa CHECK ne dopušta pokušaj user_version 1 u migration 001.

Istom logikom:

```text
migration 002 guard zahteva user_version 1
```

Ako je verzija 0:

- migration1 još nije urađena;
- migration2 mora da stane.

Ako je verzija 2:

- migration2 je već urađena;
- ponavljanje mora da stane.

---

## 5. Gift cards setup

---

Osnovna Brightwater baza nema kursnu `gift_cards` tabelu.

Setup tabele u lekciji stvara:

```sql
CREATE TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active'
);
```

Podaci u setupu su:

```text
BW-GC-0002, customer 12, Frozen
BW-GC-0003, customer 48, Active
BW-GC-0004, customer 101, Active
```

Setup se pokreće nad probnom kopijom.

Ne pokreći `gift_cards_setup.sql` nad referentnom Brightwater bazom bez izričitog zahteva.

Setup je data preparation za vežbu.

Nije migration 001.

---

### 5.1 Customer tabele u setupu

Setup može biti pokrenut u bazi sa postojećim `customers` modelom.

Ako se pokreće u potpuno praznoj memorijskoj bazi bez `customers`, foreign key deklaracija i `foreign_key_check` mogu dati mismatch ili missing table grešku.

Zato kursna vežba koristi:

1. punu Brightwater probnu kopiju; ili
2. memorijsku bazu sa ispravnom `customers` primarnom šemom.

Ne koristi `CREATE TABLE customers AS SELECT *` kao test šeme za foreign-key rebuild jer to ne reprodukuje primarni ključ i customer constraint.

---

## 6. Migration 001 cilj

Prva migracija menja:

```text
gift_cards
  -> STRICT tabela
  -> expires_on TEXT NOT NULL
  -> expires_on = issued_on + 2 godine
```

Zove se migration 001.

Početna verzija:

```text
PRAGMA user_version = 0
```

Krajnja verzija:

```text
PRAGMA user_version = 1
```

Primer novo promenjene šeme:

```sql
CREATE TABLE gift_cards_new (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active',
    expires_on TEXT NOT NULL
) STRICT;
```

Novi redovi treba da sadrže:

```text
issued_on 2026-09-14 -> expires_on 2028-09-14
issued_on 2026-10-02 -> expires_on 2028-10-02
issued_on 2026-10-20 -> expires_on 2028-10-20
```

To se dobija:

```sql
date(issued_on, '+2 years')
```

---

## 7. Rebuild method

SQLite može da uradi `ALTER TABLE ADD COLUMN`.

Ne može lako da promeni:

- postojeći column type u STRICT tabu;
- NOT NULL bez specifične procedure;
- CHECK constraint tako što se samo menja šema;
- UNIQUE/FOREIGN KEY dizajn na postojećoj tabeli;
- neki složeni constraints bez rekonstrukcije.

Zato se koristi rebuild method.

---

### 7.1 Devet koraka

1. `PRAGMA foreign_keys = OFF`;
2. `PRAGMA legacy_alter_table = ON`;
3. `BEGIN`;
4. kreiraj `gift_cards_new`;
5. kopiraj podatke;
6. baci staru `gift_cards`;
7. rename `gift_cards_new` u `gift_cards`;
8. rekreiraj indexes, triggere i views;
9. `PRAGMA foreign_key_check`, setuj user_version i `COMMIT`.

Ovaj redosled nije slučajan.

---

### 7.2 `foreign_keys = OFF`

U toku rebuild-a drop stara tabela može imati referentne veze.

Sa uključenim foreign keys:

- DROP može pokrenuti ili odbiti zavisnosti;
- rename može promeniti view/trigger lookup;
- transakciono stanje može biti drugačije.

Zato migration isključuje enforce:

```sql
PRAGMA foreign_keys = OFF;
```

`PRAGMA foreign_keys` mora da bude OFF pre `BEGIN`.

Ako se postavi unutar active transakcije, promena se ne primenjuje pre transaction commit.

Posle rebuild-a i foreign key check-a:

```sql
PRAGMA foreign_keys = ON;
```

---

### 7.3 `legacy_alter_table = ON`

`ALTER TABLE gift_cards_new RENAME TO gift_cards` može promeniti SQL objekte koji referišu staru tabelu.

Legacy flag pomaže da postojeće view/trigger referentne tekstove ne prepisuje automatski tokom rename.

Po završetku:

```sql
PRAGMA legacy_alter_table = OFF;
```

Ovaj flag nije zamena za backup.

Takođe ne eliminiše potrebu da se indexi, triggere i view-ovi eksplicitno rekreiraju ako migracija zahteva odgovarajuće objekte.

---

### 7.4 `BEGIN`

Sve strukture i data copy moraju biti u istoj transakciji:

```sql
BEGIN;
...
COMMIT;
```

Ako jedan korak padne:

```text
ROLLBACK
```

treba da vrati:

- novu tabelu;
- obrisanu staru tabelu;
- INSERT podatke;
- rename stanja;
- user_version ako je bio promenjen unutar transakcije.

U automatizovanom skript najčešće se koristi `.bail on`, pa se SQL greška zaustavi pre COMMIT.

Ako transakcija ostane otvorena posle greške, aplikacija ili CLI mora da pokrene `ROLLBACK`.

---

## 8. Data copy

Prva migration kopira sve postojeće redove i izračunava expires_on:

```sql
INSERT INTO gift_cards_new(
    card_id,
    customer_id,
    card_code,
    balance,
    issued_on,
    status,
    expires_on
)
SELECT
    card_id,
    customer_id,
    card_code,
    balance,
    issued_on,
    status,
    date(issued_on, '+2 years')
FROM gift_cards;
```

Copy treba da bude idempotentan samo u okviru guard.

Ako se migration1 pokrene ponovo:

```text
guard CHECK puca na user_version != 0
copy se ne radi
```

Data copy nije sam po sebi dovoljno idempotentan.

Guard i transakcija čine postupak sigurnim.

---

### 8.1 Rupe u izvoru

Ako postoji `issued_on = NULL` u staroj tabeli:

```text
NOT NULL CHECK može odbiti data
```

ako se ne sredi.

Ako je datum nevažeći:

```text
date(issued_on, '+2 years') može vratiti NULL
```

a nova kolona je NOT NULL.

Migration treba da:

- proveri sve izvorne vrednosti;
- napravi eksplicitnu policy za NULL;
- loguje izvorne pogrešne redove;
- ne koristi fiksni fake datum bez business odluke.

Za lekciju svi postojeci datumi su validni.

---

## 9. Recreate indexa, trigera i viewova

Kad se stara tabela dropuje, postojeći objekti mogu biti povezani sa:

- tabelnim constraints;
- viewovima;
- trigerima;
- automatskim autoindexima;
- eksplicitnim imenovanim indeksima.

`DROP TABLE gift_cards` ne brise sve logičke objekte automatski.

Ako migrate tabela ima:

```sql
CREATE INDEX idx_gift_cards_customer
ON gift_cards(customer_id);
```

rebuild mora da rekreira index:

```sql
CREATE INDEX idx_gift_cards_customer
ON gift_cards(customer_id);
```

Trigger mora da se rekreira posle rename ako je bio dropovan ili invalidiran.

View može da ostane sa tekstom starog imena.

Ako view nije uzrokovanog rename flagom i treba ga snapovati pre `DROP`, view se rekreira posle:

```sql
CREATE VIEW ...
```

Migration script mora da čuva celu šemu, ne samo tabelu.

---

## 10. `PRAGMA foreign_key_check`

Posle table rebuild-a:

```sql
PRAGMA foreign_key_check;
```

vrati nula redova ako su svi strani ključevi validni.

U ovoj kursnoj bazi sve card customer ID-ovi postoje:

```text
12
48
101
```

Zato je očekivani rezultat:

```text
foreign_key_check nema redova
```

Ako PRAGMA vrati red:

- ne postavi user_version;
- ne COMMIT;
- ne smatra migraciju uspešnom;
- proveri data copy i originalne roditelje.

`PRAGMA foreign_key_check` je drugačiji od `integrity_check`.

Ne proverava fizičke page strukture.

Samo referentni constraints.

---

## 11. Migration 002

Druga migracija rešava:

```text
status mora biti Active, Frozen ili Expired
```

Početna verzija:

```text
user_version = 1
```

Krajnja:

```text
user_version = 2
```

Migration2 koristi isti rebuild method:

```sql
CREATE TABLE gift_cards_new (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active'
        CHECK (status IN ('Active', 'Frozen', 'Expired')),
    expires_on TEXT NOT NULL
) STRICT;
```

Postojeći podaci u lekciji imaju validan status:

```text
Frozen
Active
Active
```

Nakon copy, drop i rename, status CHECK je primenjen na buduće redove.

Ako izvor ima:

```text
'Closed'
```

migration2 će pratiti insert grešku.

Tada se loša vrednost mora ispraviti ili mapirati pre rekonstrukcije.

Primena migration2 se ne može uvek jednostavno izvesti samo pomoću `ALTER TABLE`.

Rebuild čuva isti data redosled i dodaje constraint.

---

### 11.1 Invalid status test

Posle migration2 validan je:

```sql
INSERT INTO gift_cards(..., status)
VALUES (..., 'Active');
```

Nevalidan je:

```sql
INSERT INTO gift_cards(..., status)
VALUES (..., 'Unknown');
```

Očekivana greška je:

```text
CHECK constraint failed: status IN ('Active', 'Frozen', 'Expired')
```

Ne treba pokretati taj insert u live bazi kao korekciju.

Koristi se u probnoj migracijskoj kopiji.

---

## 12. Ponovno pokretanje migracije

Verifikovane guard greške su:

```text
migration1 ponovo na user_version 2
-> CHECK constraint failed: migration 001 already applied

migration2 ponovo na user_version 2
-> CHECK constraint failed: migration 002 needs version 1

migration2 na user_version 0
-> CHECK constraint failed: migration 002 needs version 1
```

Ovo je guard zaštita.

Bez njega migration1 može da:

- napravi `gift_cards_new` koja već postoji;
- pokušava da kopira `expires_on` koja možda već postoji;
- dobije duplikat šeme;
- počne replace starih podataka.

Migration1 ne sme da koristi “CREATE TABLE IF NOT EXISTS gift_cards_new” kao jedini zaštitni mehanizam jer to ne proverava version.

Guard mora da se koristi na početku.

---

### 12.1 Automatski migration runner

U realnom projektu migracije se pokreću iz runnera:

```text
čitaj user_version
izaberi migration_001 ako je 0
izaberi migration_002 ako je 1
potvrdi finalnu verziju
zapiši log
zaustavi ako je greška
```

SQLAlchemy može da pokrene skript, ali same migracije ne bi trebalo da se implicitno pokreću svakim importom aplikacije.

Sažeta pravila:

- startup može da proveri verziju;
- pre pokretanja live procesa migracija se eksplicitno pokrene;
- ne pokreći migraciju u `@app.on_event("startup")` bez locka;
- koristi deployment migration job;
- ako više instance pokrene istu verziju, prevaziđi race condition.

SQLite lock i transakcija moraju da budu dovoljno zabrani race.

---

## 13. Testiranje migracije na kopiji

Minimalni test procesa je:

```text
1. napravi backup ili VACUUM INTO kopiju;
2. pokreni setup;
3. pokreni migration001;
4. pokreni migration002;
5. proveri user_version;
6. proveri table_info;
7. proveri data count;
8. proveri expires_on;
9. proveri status;
10. PRAGMA foreign_key_check;
11. PRAGMA integrity_check;
12. ponovi migration i proveri guard;
13. testiraj invalid status;
14. tek onda pokreni live.
```

Čuvaj se .db restore fajlova u .gitignore.

Migration test fajl treba da ima samo probne podatke.

Ne pokreći setup i migration na originalnom Brightwater fajlu.

---

### 13.1 Backup pre migracije

Pre live migracije se napravi:

```bash
sqlite3 brightwater.db ".backup brightwater_before_migration.db"
```

ili dokumentovani `VACUUM INTO`.

Backup i migration mogu da se rade u istom maintenance prozoru.

Backup mora da se testira pre live deployment-a.

Ako migration padne:

```text
restore backup
ili rollback i ispravi skript
```

Ne ostavljaj live tabelu u delimično rebuild stanju.

SQLite transakcija pomaže, ali dump ili backup štiti od nepredviđenih skripti i disk grešaka.

---

## 14. SQLAlchemy 2.0 pristup

SQLAlchemy 2.0 ne pokreće određeni user_version guard automatski.

SQLAlchemy može:

- otvoriti engine;
- procitati `PRAGMA user_version`;
- pokrenuti migracioni SQL;
- proveriti strukturu;
- pokrenuti table_info/foreign_key_check;
- testirati invalid data.

Primer guard checka:

```python
from sqlalchemy import text

version = connection.execute(
    text("PRAGMA user_version")
).scalar_one()

if version != 0:
    raise RuntimeError(
        "migration 001 zahteva user_version = 0"
    )
```

Za telo migracije koriste se raw sqlite3 script ili `exec_driver_sql()`:

```python
connection.exec_driver_sql(
    migration_sql
)
```

Za više SQL stavki upotrebite Python `sqlite3.Connection.executescript` ili odvojene SQLAlchemy execute pozive u transakciji.

Primer provere posle:

```python
foreign_keys = connection.execute(
    text("PRAGMA foreign_key_check")
).fetchall()

integrity = connection.execute(
    text("PRAGMA integrity_check")
).scalars().all()
```

Za setup koristite probnu kopiju.

Kompletna skripta je:

- [SQLAlchemy migration primer 12/06](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py)

Pokretanje iz korena:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py
```

---

### 14.1 `create_all()` nije migracija

U SQLAlchemy:

```python
Base.metadata.create_all(engine)
```

kreira tabelu koja ne postoji.

Ne menja postojeću kolonu:

- iz no strict u strict;
- dodaje expires_on sa NOT NULL;
- dodaje CHECK status;
- rekreira foreign key.

Zato `create_all()` nije migration sistem.

Za realan projekat koristi:

- Alembic;
- migracione SQL fajlove;
- schema snapshot;
- test migration;
- upgrade/downgrade.

Alembic koristi migration chain i redosled, ali SQLite posebnosti ostaju:

- `batch_alter_table`;
- rebuild method;
- legacy_alter_table gde treba;
- foreign key off;
- view/trigger index handling.

---

## 15. Razlika prema PostgreSQL-u

Osnovna migraciona ideja je ista:

```text
versioned migration
  -> safe forward change
  -> tested on copy
  -> guard
  -> backup
  -> run
  -> verify
```

Glavne razlike:

| Pojam            | SQLite                                           | PostgreSQL                                           |
| ---------------- | ------------------------------------------------ | ---------------------------------------------------- |
| Šema change      | `ALTER TABLE` ili rebuild                        | server-side `ALTER TABLE` sa type/constraint locking |
| Strict table     | SQLite STRICT table                              | PostgreSQL domenski/typed columns                    |
| User version     | `PRAGMA user_version` primer                     | migration metadata u tabela ili Alembic              |
| Migration method | rebuild/rename u transakciji                     | native DDL, lock i constraint strategy               |
| Foreign keys     | `PRAGMA` enforcement i rebuild                   | server FK constraints i validation                   |
| Check status     | table rebuild ili CHECK                          | `ALTER TABLE ... ADD CONSTRAINT`                     |
| Migration tools  | SQL scripts, user_version, Alembic za SQLAlchemy | Alembic, Flyway, Liquibase, custom SQL               |

PostgreSQL može da:

- koristi `ALTER TABLE ... ADD COLUMN`;
- koristi `NOT VALID` i kasnije constraint validation;
- koristi concurrent index i lock inspection;
- prevaziđe samo rebuild.

SQLite migracija mora da razmišlja o fizičkom rebuild-u i legacy rename flagu.

PostgreSQL migracija mora da razmišlja o locks i transaction size.

Obe moraju da imaju guard i rollback plan.

---

## 16. Rubni slučajevi

> Rubni slučajevi su situacije koje se retko dešavaju, ali mogu izazvati probleme tokom migracije.
>
> U ovim slučajevima, migracioni skripti moraju biti posebno pažljivi kako bi se izbegli gubici podataka ili nevalidne šeme.
>
> Rubni slučajevi često uključuju situacije kao što su:
>
> - Migracija koja se pokreće više puta;
> - Migracija koja se prekida usred promene;
> - Nevalidni strani ključevi;
> - Promene koje zahtevaju fizički rebuild tabele;
> - Postojanje view-a ili trigger-a koji zavise od promena.
>
> U ovim slučajevima, migracioni skripti moraju biti pažljivo napisani kako bi se osiguralo da se sve zavisnosti pravilno obrađuju i da se ne naruši integritet baze.

---

### 16.1 Migration se pokreće dva puta

Koristi user_version guard.

`bail on` može da zaustavi skripta sa CHECK greškom.

Ne nastavljaj migraciju posle failed guard.

---

### 16.2 Migracija stopira usred change

Ako je sve u jednoj transaction:

```sql
ROLLBACK;
```

vraća originalnu šemu i podatke.

Ako transaction nije aktivna ili skripta ima COMMIT pre svih proverа, restore backup je potreban.

---

### 16.3 Foreign key check nije prazan

Ne postavi user_version.

Ne COMMIT.

Find missing parents.

Fix data.

Ponovo pokreni check.

---

### 16.4 `ALTER TABLE` nije dovoljan

Koristi rebuild.

Čuvaj stari view, trigger i index plan.

Ne koristi samo `DROP TABLE` bez backup-a i data copy.

---

### 16.5 Customer FK nije validan

Card setup mora da se pokrene nad bazom sa validnim customer redovima.

Puna Brightwater kopija ima customer 12,48,101.

Memorijski setup bez `customers` može dati `foreign key mismatch`.

---

### 16.6 Status ima nepoznatu vrednost

Migration2 insert puca ili copy ne može da stavi CHECK.

Prvo prebaci:

```text
Unknown -> Frozen/Expired/Active
```

po poslovnom pravilu.

Ne pretpostavljaj mapiranje.

---

### 16.7 Postoji `view` ili `trigger`

Migration treba da:

1. sačuva SQL view/trigger;
2. dropuje zavisne objekte ako treba;
3. rekreira ih posle rename;
4. proveri da novi view/trigger rade.

---

## 17. Vežbe

> U ovom poglavlju ćete vežbati različite scenarije migracija i kako se nositi sa greškama i ograničenjima u SQLite bazi.
>
> Fokusiraćemo se na scenarije kao što su ponovljene migracije, nevalidni strani ključevi, promene koje zahtevaju rebuild tabele, i kako se nositi sa view-ima i trigger-ima koji zavise od promena.
>
> Napomena: Vežbe su dizajnirane tako da simuliraju realne situacije u kojima migracije mogu da naiđu na probleme, i kako ih pravilno rešavati bez gubitka podataka.
>
> Pre nego što počnete sa vežbama, uverite se da imate backup baze i da razumete trenutnu strukturu tabela i ograničenja.

---

### Vežba 1: Setup gift_cards

Napravi probnu kopiju ili otvori memorijsku bazu sa punom customer šemom.

Pokrenite lokalni setup:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_setup.sql
```

Proverite:

```sql
PRAGMA user_version;
PRAGMA table_info(gift_cards);
SELECT * FROM gift_cards;
```

---

### Vežba 2: Migration 001

Na verziji 0 pokrenite:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql
```

Proverite:

```sql
PRAGMA user_version;
PRAGMA table_info(gift_cards);
SELECT card_code, expires_on FROM gift_cards;
PRAGMA foreign_key_check;
```

Očekivano je:

```text
user_version = 1
expires_on je NOT NULL
datum isticanja je pomeren za +2 godine
foreign_key_check nema redova
```

---

### Vežba 3: Migration 001 guard

Na verziji 1 ponovo pokrenite migration1.

Očekivana greška:

```text
CHECK constraint failed: migration 001 already applied
```

Ne nastavljaјte skriptu posle greške.

---

### Vežba 4: Migration 002

Na verziji 1 pokrenite:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql
```

Očekivano:

```text
user_version = 2
status ima CHECK
3 gift cards ostaju
```

---

### Vežba 5: Migration 002 guard

Ponovi migration2 na verziji 2.

Očekivana greška:

```text
CHECK constraint failed: migration 002 needs version 1
```

Pokreni migration2 na verziji 0 u drugoj bazi.

Dobija se ista guard greška.

---

### Vežba 6: Invalid status

U transakciji probaj:

```sql
BEGIN;
INSERT INTO gift_cards(
    card_id,
    customer_id,
    card_code,
    balance,
    issued_on,
    status,
    expires_on
) VALUES (
    4,
    12,
    'BW-GC-INVALID',
    10,
    '2026-12-03',
    'Unknown',
    '2028-12-03'
);
ROLLBACK;
```

Očekivana CHECK greška je:

```text
status IN ('Active', 'Frozen', 'Expired')
```

---

### Vežba 7: SQLAlchemy migration runner

Pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py
```

Proveri:

- setup verziju 0;
- migration1 verziju 1;
- migration2 verziju 2;
- restart guard greške;
- status CHECK grešku;
- integritet i foreign key rezultat.

Rešenja i skripte:

- [Setup gift_cards](../playground/migrations/12_06/gift_cards_setup.sql)
- [Migration 001](../playground/migrations/12_06/migration_001.sql)
- [Migration 002](../playground/migrations/12_06/migration_002.sql)
- [SQL migration skripta](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.sql)
- [CLI migration skripta](../playground/cli/17_migrations.txt)
- [SQLAlchemy migration skripta](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py)

---

## 18. Samoprovera

Odgovori bez gledanja rešenja:

**1. Šta je migracija?**

- Migracija je skripta koja definiše promene u strukturi baze podataka, kao što su dodavanje, izmena ili brisanje tabela, kolona, indeksa i ograničenja.

- Migracija omogućava kontrolisano i ponovljivo primenjivanje promena na bazu podataka, čime se izbegavaju ručne greške i gubi se konzistentnost između različitih okruženja.

**2. Zašto nije dovoljno ručno pokrenuti `ALTER TABLE` na live bazi?**

- Ručno pokretanje `ALTER TABLE` na live bazi je rizično jer može dovesti do grešaka, gubitka podataka i nekonzistentnosti između različitih okruženja. Migracije omogućavaju kontrolisano i ponovljivo primenjivanje promena, uz praćenje verzija i mogućnost vraćanja unazad.

**3. Šta čuva `PRAGMA user_version`?**

- `PRAGMA user_version` čuva verziju šeme baze podataka. Svaka migracija može povećati ovu verziju kako bi se pratilo koja je verzija šeme trenutno primenjena na bazu. Ovo omogućava migracionom sistemu da zna koje migracije su već primenjene i koje još treba izvršiti.

**4. Zašto se koristi guard migration?**

- Guard migration se koristi kako bi se osiguralo da se određena migracija izvrši samo jednom. On proverava trenutnu verziju šeme baze podataka (`PRAGMA user_version`) i upoređuje je sa verzijom migracije. Ako je migracija već primenjena, guard je preskače, čime se sprečava ponovljeno izvršavanje i potencijalne greške.

**5. Kako se razlikuje migration guard od samo print poruke?**

- `migration guard` proverava trenutnu verziju šeme baze podataka i upoređuje je sa verzijom migracije. Ako je migracija već primenjena, guard je preskače. Samo print poruka ne sprečava ponovljeno izvršavanje migracije, već samo informiše korisnika o statusu.

- Dakle, migration guard je mehanizam zaštite koji osigurava da se svaka migracija izvrši tačno jednom, dok print poruka služi samo za informisanje korisnika o tome šta se dešava.

**6. Šta je rebuild method?**

- Rebuild method je tehnika koja se koristi za rekonstrukciju tabele u SQLite-u kada je potrebno izvršiti promene koje `ALTER TABLE` ne podržava direktno, kao što su brisanje kolone ili promena tipa kolone. Proces obično uključuje kreiranje nove tabele sa željenom strukturom, kopiranje podataka iz stare tabele u novu, brisanje stare tabele i preimenovanje nove tabele u originalno ime.

- Rebuild method se koristi kada je potrebno izvršiti promene koje `ALTER TABLE` ne podržava direktno, kao što su brisanje kolone ili promena tipa kolone. Proces obično uključuje sledeće korake:
  1. Kreiranje nove tabele sa željenom strukturom.
  2. Kopiranje podataka iz stare tabele u novu.
  3. Brisanje stare tabele.
  4. Preimenovanje nove tabele u originalno ime.
  5. Rekreiranje view-ova, trigger-a i indeksa koji su zavisili od stare tabele.

**7. Zašto se `foreign_keys` isključuje pre BEGIN?**

- `foreign_keys` se isključuje pre BEGIN kako bi se izbegli problemi sa ograničenjima stranih ključeva tokom rekonstrukcije tabele. Ako su strani ključevi uključeni, SQLite bi mogao da blokira brisanje ili preimenovanje tabele zbog postojećih referenci. Nakon završetka rebuild-a, strani ključevi se ponovo uključuju i proveravaju integritet podataka.

**8. Zašto je `legacy_alter_table=ON` relevantan za rename?**

- `legacy_alter_table=ON` omogućava SQLite-u da koristi stariji mehanizam za `ALTER TABLE` operacije, što može biti relevantno prilikom preimenovanja kolona ili tabela. Kada je ova opcija uključena, SQLite može da izvrši rename operacije na način koji je kompatibilan sa starijim verzijama, čime se smanjuje rizik od problema tokom rebuild-a.

**9. Zašto se data copy radi pre DROP/RENAME?**

- Data copy se radi pre DROP/RENAME kako bi se osigurala sigurnost podataka. Prvo se kreira nova tabela sa željenom strukturom i kopiraju se podaci iz stare tabele. Tek nakon što su podaci uspešno prebačeni, stara tabela se briše ili preimenuje. Ovaj redosled minimizira rizik od gubitka podataka u slučaju greške tokom rekonstrukcije tabele.

**10. Kako se rekreira view, trigger i index posle rebuild-a?**

- Nakon što je stara tabela zamenjena novom, potrebno je ponovo kreirati sve view-ove, trigger-e i indekse koji su zavisili od stare tabele. Ovo se obično radi tako što se izvršavaju SQL komande za kreiranje view-ova, trigger-a i indeksa, koristeći novu tabelu. Na taj način se obezbeđuje da svi zavisni objekti funkcionišu ispravno sa novom strukturom tabele.

**11. Zašto se `PRAGMA foreign_key_check` pokreće posle rekonstrukcije?**

- `PRAGMA foreign_key_check` se pokreće nakon rekonstrukcije tabele kako bi se proverilo da li svi strani ključevi i dalje zadovoljavaju integritet podataka. Pošto su strani ključevi bili isključeni tokom rebuild-a, potrebno je izvršiti ovu proveru da bi se osiguralo da nova tabela ne krši ograničenja stranih ključeva i da su svi podaci konzistentni.

**12. Šta migration2 dodaje?**

- Migration2 dodaje dodatni sloj kontrole nad migracijama, omogućavajući praćenje i primenu promena u bazi podataka na strukturisan način. Obično uključuje mehanizme za verzionisanje, čuvanje istorije migracija i primenu samo onih migracija koje još nisu izvršene, čime se smanjuje rizik od grešaka i ponovnog izvršavanja istih promena.

**13. Kako migration guard sprečava ponavljanje?**

- Migration guard funkcioniše tako što prati koje su migracije već primenjene na bazu podataka. Pre nego što se nova migracija izvrši, guard proverava da li je ista već primenjena i, ukoliko jeste, sprečava njeno ponavljanje. Na taj način se obezbeđuje da se svaka migracija izvrši samo jednom, čime se izbegavaju konflikti i redundantne promene u bazi podataka.

**14. Zašto je validan status CHECK test u probnoj kopiji?**

- Validan status CHECK test u probnoj kopiji je važan jer omogućava proveru integriteta podataka pre nego što se promene primene na glavnu bazu. Na taj način se može detektovati potencijalni problem sa stranim ključevima ili drugim ograničenjima, čime se smanjuje rizik od grešaka prilikom stvarne migracije.

**15. Zašto `Base.metadata.create_all()` nije migracija?**

- `Base.metadata.create_all()` nije migracija jer samo kreira tabele koje još ne postoje u bazi podataka, bez praćenja ili primene promena na već postojeće tabele. Drugim rečima, ne vrši verzionisanje ili kontrolu nad promenama u strukturi baze, već samo inicijalizuje osnovnu strukturu prema definisanim modelima.

**16. Kako se isti zadatak razlikuje u PostgreSQL-u?**

- U `PostgreSQL`-u, migracije se obično vrše pomoću alata kao što su Alembic ili Django migrations, koji omogućavaju verzionisanje i primenu promena na bazi podataka. Za razliku od SQLite-a, PostgreSQL podržava kompleksnije operacije nad tabelama, uključujući ALTER TABLE sa više opcija, i ima ugrađenu podršku za transakcije tokom migracija. Takođe, PostgreSQL automatski proverava integritet stranih ključeva i drugih ograničenja, pa nije potrebno ručno pokretati ekvivalent `PRAGMA foreign_key_check`.

**Napomena:** Ako možeš tačno da objasniš poslednja tri pitanja i demonstriraš dve migracije sa guardima, prelazak na lekciju 12/07 je spreman.
