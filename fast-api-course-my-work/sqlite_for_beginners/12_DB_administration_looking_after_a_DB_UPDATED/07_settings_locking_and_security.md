# 07 - Settings, locking i security

## Cilj lekcije

---

Brightwater web aplikacija i prodavnički terminali mogu istovremeno koristiti isti SQLite fajl.

Jedna konekcija može čitati podatke dok druga pokušava da piše.

Ako dve konekcije istovremeno traže write lock, druga može dobiti:

```text
database is locked
```

U ovoj lekciji učiš:

- kako SQLite rukuje mnogim konekcijama i jednim writerom;
- šta čini `PRAGMA busy_timeout`;
- razliku između `.timeout` i `PRAGMA busy_timeout`;
- šta je rollback journal;
- kako WAL režim čuva nove write stranicе;
- koje su uloge `.db-wal` i `.db-shm`;
- kako se koristi `PRAGMA foreign_keys`;
- kako `PRAGMA synchronous` utiče na durability;
- kada i kako pokrenuti `PRAGMA optimize`;
- kako read-only konekcija štiti report i analysis upite;
- kako OS permisije i aplikacioni kod štite bazu;
- zašto SQLite nema centralni account i grant sistem;
- kako bound parametri sprečavaju SQL injection;
- kako disk encryption i backup pristup štite sensitive podatke;
- razliku prema PostgreSQL server modelu.

Prethodna lekcija: [06 - Migracije i sigurna promena šeme](./06_migrations.md).

Sledeća oblast: [08 - SQLite for developers](./08_SQLite_for_developers.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/42_settings_locking_security_terminal.sql).

---

## 1. Jedan fajl i više konekcija

SQLite baza je fajl na disk-u.

Svaka aplikacija ili svaki SQLite CLI proces otvara svoju konekciju prema istom fajlu.

Više konekcija može istovremeno čitati.

Ali jedna write transakcija drži writer lock u onom trenutku kada druga konekcija želi da piše.

Uopšteno pravilo je:

```text
više readers
jedan writer
drugi writer mora da čeka
```

Write lock nije isto što i SQL constraint.

SQL constraint, na primer:

```sql
CHECK (status IN ('Active', 'Frozen', 'Expired'))
```

odbija nevalidan red po vrednosti.

Lock odbija write zato što drugi writer trenutno drži write lock.

Rezultat je locking greška, ne constraint greška.

---

### 1.1 Čitanje i pisanje

---

Čitaoci mogu istovremeno da pokreću:

```sql
SELECT COUNT(*)
FROM orders;
```

Pisac može istovremeno da pokrene:

```sql
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
```

Uspešan scenarij zavisi od journal modea i lock transakcije.

U rollback journal režimu writer može blokirati readers tokom commit faze.

U WAL režimu readeri mogu nastaviti da čitaju main podatke dok writer piše u WAL.

Jedan writer se i dalje mora održati u svakom trenutku.

---

### 1.2 Zašto je kratka write transakcija važna

Write transakcija treba da bude kratka:

```text
proveri podatke u aplikaciji
BEGIN
izvrši minimalan write set
COMMIT ili ROLLBACK
zatvori konekciju
```

Ne drži write transakciju dok korisnik popunjava formular ili čeka mrežni API.

Duga transakcija povećava mogućnost:

- `database is locked`;
- lock contention;
- timeout;
- sporih reporta;
- neuspela migration;
- konfliktnih write operacija.

---

## 2. `PRAGMA busy_timeout`

Kad konekcija želi write lock koji drugi writer drži, SQLite može da:

- odmah vrati grešku;
- čeka određeni broj milisekundi;
- ponovo proveri lock.

`PRAGMA busy_timeout` određuje vreme čekanja.

Čitanje:

```sql
PRAGMA busy_timeout;
```

Postavljanje:

```sql
PRAGMA busy_timeout = 5000;
```

`5000` znači 5000 milisekundi, odnosno 5 sekundi.

SQLite CLI dot-komanda:

```sql
.timeout 5000
```

postoji isti praktični cilj za tu konekciju.

Ako writer A završi write lock u roku:

```text
writer B nastavlja
```

Ako lock ostane zauzet duže od 5 sekundi:

```text
database is locked
```

---

### 2.1 Primer čekanja

Connection A:

```sql
PRAGMA busy_timeout = 100;
BEGIN IMMEDIATE;

UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
```

Connection A ne radi COMMIT.

Connection B:

```sql
PRAGMA busy_timeout = 500;

UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 2;
```

Connection B može dobiti:

```text
database is locked
```

posle 500 ms.

Connection A uradi COMMIT.

Connection B ponovo pokrene isti write upit.

---

### 2.2 Busy timeout ne rešava sve

Busy timeout je koristan za kratke write transakcije koje mogu biti blokirane od strane drugih konekcija. Međutim, on ne može da reši probleme koji nastaju zbog dugih ili zaboravljenih transakcija, niti problema sa infrastrukturom.

Busy timeout nije rešenje za:

- Zaboravljen COMMIT;
- Zaboravljen ROLLBACK;
- Transakciju koja ostaje otvorena 10 minuta;
- Migration koja drži write lock;
- VACUUM koji drži write connection;
- Deadlock koji nikad ne završi;
- Disk koji ne može da odgovori;
- Zgrade aplikacije koja ne zatvara konekcije.

Povećati timeout na 60 sekundi samo odlaže grešku.

Prvo proveri:

```text
koja transakcija drži write lock
da li je COMMIT zaboravljen
da li je application thread zaglavljeno
da li se migration i write job pokreću istovremeno
da li je disk pun ili storage zaglavljeno
```

---

### 2.3 Busy timeout je po konekciji

Busy timeout se postavlja za jednu SQLite konekciju.

Jedna konekcija može imati:

```sql
PRAGMA busy_timeout = 5000;
```

Druga konekcija može ostati na drugoj vrednosti.

Python:

```python
sqlite3.connect(database, timeout=5)
```

SQLAlchemy može da postavi:

```python
create_engine(
    "sqlite+pysqlite:///brightwater.db",
    connect_args={"timeout": 5},
)
```

Zavisno od app pool-a, svaka nova konekcija mora da dobije isto podešavanje.

Proveri stvarnu vrednost:

```sql
PRAGMA busy_timeout;
```

Proveri stvarnu vrednost u svakoj konekciji koja ulazi u write.

---

## 3. PRAGMA settings i scope

Neka PRAGMA settings važe po konekciji:

```text
busy_timeout
foreign_keys
locking_mode
synchronous
query_only
cache_size
```

Druga settings mogu biti trajna ili fajl-specifična:

```text
journal_mode
application_id
user_version
auto_vacuum
```

Pre aplikacionog starta proveri:

```sql
PRAGMA busy_timeout;
PRAGMA journal_mode;
PRAGMA locking_mode;
PRAGMA synchronous;
PRAGMA foreign_keys;
PRAGMA cache_size;
PRAGMA query_only;
```

Ne pretpostavi da je isti state u:

- SQLite CLI;
- Python DB-API;
- SQLAlchemy engine;
- DB Browser;
- web app process.

Svaki engine connection može imati početni setup.

---

## 4. Rollback journal

Rollback journal čuva old page data dok se write transakcija izvršava.

Osnovni tok:

```text
writer menja data
old page se čuva u rollback journal
COMMIT potvrđuje novu verziju
journal se brise ili zatvara
```

Ako transakcija ne završi:

```text
ROLLBACK vraća old page
```

SQLite može koristiti rollout journal mode:

```text
delete
truncate
persist
memory
off
```

Vrednost `delete` je kursni podrazumevani primer.

Po transakciji journal fajl:

- može biti obrisan;
- može biti skraćen;
- može ostati za ponovnu upotrebu;
- može biti u memoriji;
- može biti isključen u `off` modeu.

`off` režim smanjuje rollback protection.

Ne koristi se kao "brži" default bez backup i crash testing procesa.

---

## 5. WAL mode

WAL znači Write-Ahead Log.

Umesto da se svaka write stranicа direktno upisuje u glavni `.db` fajl, WAL čuva promene u:

```text
brightwater.db-wal
```

SQLite može imati i:

```text
brightwater.db-shm
```

Što je shared-memory index za WAL.

Tok je:

```text
writer piše promenjenu stranicu u WAL
main db ostaje stabilan do checkpoint-a
WAL prenosi commitovane stranice u main db kroz checkpoint
```

U WAL mode-u:

- readers mogu nastaviti da čitaju;
- writer i readers mogu raditi paralelnije;
- jedan writer se i dalje mora održati;
- drugi writer još mora da čeka lock.

---

### 5.1 Postaviti WAL

Postavljanje:

```sql
PRAGMA journal_mode = WAL;
```

Rezultat:

```text
wal
```

ako storage podržava režim.

Postavka je persistentna u fajlu.

Nova konekcija može nastaviti u WAL modeu.

Ne može se pretpostaviti da svaki network filesystem podržava WAL locking i shared-memory fajl.

---

### 5.2 Kada WAL ima smisla

WAL je režim koji omogućava efikasno paralelno čitanje i pisanje u SQLite bazama, ali dolazi sa određenim ograničenjima i zahtevima za storage i lock mehanizme.

WAL je koristan kada:

- ima više reader konekcija;
- reader report radi dok writer piše;
- write transakcije su kratke;
- web app i CLI istovremeno koriste istu bazu;
- aplikacija želi da readers ne čekaju rollback journal commit.

WAL nije dobra pretpostavka za:

- NFS bez pravog lock/share supporta;
- memory-only storage bez sidecar supporta;
- storage koji ne podržava `.db-shm`;
- live process koji se stalno ruši;
- backup proces koji kopira samo main `.db`.

---

### 5.3 `.db-wal` i `.db-shm`

Ne briši:

```text
.db-wal
.db-shm
```

dok je SQLite proces otvoren i write active.

Ne kopiram samo main `.db` fajl iz live WAL baze kao pouzdanu backup kopiju.

Main `.db` može imati stariji checkpoint.

WAL može sadržati najnovije commitovane podatke.

Pouzdani pristup:

```sql
.backup brightwater_backup.db
```

ili:

```sql
VACUUM INTO 'brightwater_backup.db';
```

Po zatvaranju svih konekcija, SQLite može izvršiti checkpoint i sidecars mogu nestati.

To nije dokaz da su sidecars nikada postojali.

---

### 5.4 `PRAGMA wal_checkpoint`

Checkpoint prenosi WAL stranice u main `.db` fajl.

Modeovi:

```sql
PRAGMA wal_checkpoint(PASSIVE);
PRAGMA wal_checkpoint(FULL);
PRAGMA wal_checkpoint(RESTART);
PRAGMA wal_checkpoint(TRUNCATE);
```

Checkpoint nije backup.

Ne koristi se u sredinom active write workload-a bez planiranog maintenance window.

---

## 6. PRAGMA synchronous

`PRAGMA synchronous` određuje fsync/durability nivo write-a.

Numerički:

```text
0 = OFF
1 = NORMAL
2 = FULL
3 = EXTRA
```

Kursni primer koristi:

```sql
PRAGMA synchronous = NORMAL;
```

u WAL modeu.

NORMAL je balans između performansi i crash protection.

FULL je konzervativniji.

EXTRA je još stroži u pojedinim režimima.

OFF može povećati rizik gubitka commitova pri crash/power loss.

Synchronous je po connection u većini aplikacionog setup-a.

Ne postavljati samo da upit izgleda brži u testu.

Za produkciju koristi backup, crash test i storage monitoring.

---

## 7. PRAGMA foreign_keys

Foreign keys se postavljaju po konekciji:

```sql
PRAGMA foreign_keys;
PRAGMA foreign_keys = ON;
```

Početna vrednost može biti OFF u CLI/Python/SQLAlchemy zavisno od engine setup-a.

Ako je OFF:

- tabela i dalje ima FOREIGN KEY deklaraciju;
- novi FK upis ne mora da se proveri;
- stari orphans ostaju orphans;
- `PRAGMA foreign_key_check` ih može pronaći.

Ako je ON:

- INSERT mora da pronađe parent;
- UPDATE može da promeni FK samo u validan red;
- DELETE može odbiti ili cascadirati zavisno od definicije.

SQLAlchemy connection mora da postavi ON na svakoj novoj konekciji.

Jedan način je engine connect event:

```python
@event.listens_for(engine, "connect")
def set_foreign_keys(dbapi_connection, connection_record):
    cursor = dbapi_connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()
```

Ne pretpostavlja se da je ON samo zato što model koristi `ForeignKey`.

---

## 8. PRAGMA optimize

`PRAGMA optimize` može provjeriti da li SQLite treba da ažurira query planner statistike.

```sql
PRAGMA optimize;
```

Mesto korišćenja je:

- povremeni application shutdown;
- startup maintenance job;
- posle velike data change serije;
- periodični DBA event.

Ne zamenjuje:

- `ANALYZE`;
- `VACUUM`;
- `PRAGMA integrity_check`;
- `PRAGMA foreign_key_check`;
- backup.

Ne koristi se na svakom upitu.

To je održavanje planiraoca, ne locking ili security setting.

---

## 9. Locking mode i transactions

`PRAGMA locking_mode` određuje locking mode same konekcije:

```text
NORMAL
EXCLUSIVE
```

Provera:

```sql
PRAGMA locking_mode;
```

Postavljanje:

```sql
PRAGMA locking_mode = NORMAL;
```

NORMAL je standardno.

EXCLUSIVE zadržava lock i ne treba ga postavljati u svakom web processu.

Poželjno je za namenjene maintenance konekcije koje znače da druge konekcije ne bi trebalo da rade.

---

### 9.1 `BEGIN DEFERRED`

`BEGIN DEFERRED` čeka write lock:

```sql
BEGIN DEFERRED;
```

Mora prvo čitati, pa postaje write.

Ako transakcija prvo čita podatke, čeka dugo, pa piše:

- drugi writer može promeniti podataka;
- read-to-write upgrade može dobiti locked grešku;
- busy_timeout može odlučiti koliko se čeka.

---

### 9.2 `BEGIN IMMEDIATE`

`BEGIN IMMEDIATE` traži write rezervaciju pri početku:

```sql
BEGIN IMMEDIATE;
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
COMMIT;
```

Kada application zna da mora da piše:

- bolje je od deferred read-to-write scenaria;
- busy_timeout čeka drugi writer;
- write transakcija ostaje kratka.

---

### 9.3 `BEGIN EXCLUSIVE`

`BEGIN EXCLUSIVE` traži najjaču lock granicu.

Rollback journal mode može blokirati readers i writers.

WAL mode ima drugačiji lock model.

Ne koristi se za normalan HTTP write.

Koristi se za maintenance kada su druge konekcije zaustavljene.

---

### 9.4 Najbolja praksa

Write transakcija mora da bude kratka:

```text
validacija u aplikaciji
BEGIN IMMEDIATE
minimalan write
COMMIT ili ROLLBACK
zatvori connection
```

Ne drži write lock dok korisnik unosi podatke u GUI.

Ne pokreći migration bez maintenance window.

Ne ostavi COMMIT na kasniji request ili network callback.

---

## 10. Busy timeout locking test

Connection A:

```sql
PRAGMA busy_timeout = 100;
BEGIN IMMEDIATE;

UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
```

Ne uradi COMMIT.

Connection B:

```sql
PRAGMA busy_timeout = 500;

UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 2;
```

Connection B može dobiti:

```text
database is locked
```

Connection A uradi COMMIT.

Connection B ponovo pokrene write.

Taj test se mora raditi na probnoj kopiji.

Ne raditi ga nad live Brightwater bazom.

---

## 11. Read-only i query_only

> Read-only pristup omogućava čitanje podataka bez mogućnosti izmene, dok `query_only` ograničava transakcije na samo čitanje unutar jedne konekcije.

---

### 11.1 `sqlite3 -readonly`

Read-only CLI:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Dozvoljava reads:

```sql
SELECT COUNT(*) FROM customers;
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Write pokušaj:

```sql
UPDATE customers
SET loyalty_tier = 'Gold'
WHERE customer_id = 1;
```

vraća:

```text
attempt to write a readonly database
```

SQLAlchemy read-only URI:

```python
database_url = URL.create(
    "sqlite+pysqlite",
    database=practice_database.as_uri(),
    query={"mode": "ro", "uri": "true"},
)
```

`mode=ro` može zavisiti od drivera i URL sintakse.

Testiraj ga u stvarnoj konekciji pre production use.

---

### 11.2 `PRAGMA query_only`

Po konekciji:

```sql
PRAGMA query_only = ON;
```

Konekcija može čitati.

Ne može napraviti:

```sql
INSERT;
UPDATE;
DELETE;
CREATE TABLE;
DROP TABLE;
ALTER TABLE;
```

Ponovo:

```sql
PRAGMA query_only = OFF;
```

| Pojam           | `sqlite3 -readonly`         | `PRAGMA query_only=ON` |
| --------------- | --------------------------- | ---------------------- |
| Scope           | fajl/URI i CLI/engine       | jedna SQLite konekcija |
| File permission | OS + URI mode               | ne menja OS permission |
| Drugi process   | može imati write connection | ne menja drugi process |
| Koristi se za   | read-only report i export   | read-only app endpoint |

Read-only nije zamena za app authorization.

Query_only nije zamena za OS permission.

---

## 12. Security SQLite fajla

SQLite nema centralni SQL server model:

- nema SQL login;
- nema password u baznom serveru;
- nema GRANT/REVOKE;
- nema SQL user role;
- nema centralni row-level security;
- nema centralni audit server.

Svako ko može da čita `.db` fajl može pokrenuti:

```sql
SELECT * FROM customers;
```

Svako ko može da piše u fajl može:

```sql
INSERT;
UPDATE;
DELETE;
DROP TABLE;
```

---

### 12.1 Osnovni security slojevi

```text
operativni sistem permission
  -> direktorijum
  -> database fajl
  -> WAL i journal fajl
  -> backup folder
  -> CSV/JSON/SQL dump
  -> aplikaciona autentikacija
  -> aplikaciona autorizacija
  -> SQL parameterization
  -> audit log
```

Za Windows:

- NTFS ACL;
- Windows account;
- protected backup folder;
- disk encryption ili BitLocker.

Za Linux/macOS:

- dedicated service account;
- owner/group/other permissions;
- 0600 za sensitive database fajl kada je primeren;
- 0700 za protected directory;
- disk encryption/volume.

Čuvaj `.db-wal`, `.db-journal`, `.db-shm`, dump i backup kao sensitive podatke.

---

## 13. SQL injection i parameterized SQL

SQL injection nastaje kada korisnički text postane SQL string.

Loš obrazac:

```python
query = (
    "SELECT * FROM customers "
    "WHERE email = '" + email + "'"
)
```

Ako korisnik unese:

```text
leo@example.com' OR 1=1 --
```

loši string može promeniti WHERE logiku.

Python sqlite3 qmark:

```python
cursor.execute(
    "SELECT * FROM customers "
    "WHERE email = ?",
    (email,),
)
```

SQLAlchemy named parametar:

```python
session.execute(
    text(
        "SELECT * FROM customers "
        "WHERE email = :email"
    ),
    {"email": email},
)
```

Input je vrednost, ne SQL code.

Ne koristi dinamička table/column names iz raw user input.

Ako postoji dinamičko ime:

```python
allowed_tables = {"customers", "orders"}

if table_name not in allowed_tables:
    raise ValueError("Nevažeće ime tabele")
```

Pa tek onda koristi whitelist ime.

---

## 14. Encryption i backup security

Javna SQLite core distribucija ne šifruje `.db` fajl po defaultu.

Bez dodatnog sloja:

- `.db` može biti čitljiv sa OS read permission;
- `.db-wal` može imati osetljive podatke;
- `.sql`, `.csv` i `.json` dump može biti plain text.

Opcije encryption:

1. disk encryption:

```text
BitLocker
LUKS
FileVault
encrypted volume
```

2. SQLCipher ili SQLite encryption edition.

3. application-level field encryption.

4. encrypted backup storage.

Svaki encryption izbor zahteva:

- key management;
- license or support policy;
- performance test;
- migration;
- backup restore test;
- audit.

Disk encryption ne štiti SQL injection.

Disk encryption ne štiti app authorization.

Disk encryption ne štiti plain export koji je već izvezen.

---

## 15. WAL i backup security

Backup može sadržati iste sensitive podatke kao live baza.

Security zahteva:

- restricted backup folder;
- encryption ako je backup offsite;
- retention policy;
- backup restore test;
- audit ko može čitati backup;
- zabranu plain dump u Git;
- uklanjanje temp i test export fajlova.

Pored main `.db` fajla, zaštiti:

```text
.db-wal
.db-journal
.db-shm
.sql dump
.csv export
.json export
maintenance copy
recovery copy
migration copy
```

Za backup koristi:

```sql
.backup brightwater_backup.db
```

ili:

```sql
VACUUM INTO 'brightwater_backup.db';
```

Ne kopiraj samo main `.db` fajl dok live writer ima active WAL changes.

Ne kopiraj `.db-wal` kao jedini backup.

---

## 16. PRAGMA optimize

`PRAGMA optimize` pokušava da ažurira query planner statistike.

```sql
PRAGMA optimize;
```

Ne pokreće:

- VACUUM;
- integrity_check;
- foreign_key_check;
- backup;
- encryption;
- security permission.

Mnoge aplikacije ga pokreću:

- pre zatvaranja connection;
- povremeno u maintenance job-u;
- posle velikog DML batch-a.

Ne zamenjuje explicitan:

```sql
ANALYZE;
```

ako je cela statistika poznati job requirement.

---

## 17. Razlika prema PostgreSQL-u

| Pojam            | SQLite                          | PostgreSQL                            |
| ---------------- | ------------------------------- | ------------------------------------- |
| Storage          | jedan fajl i optional sidecars  | server cluster i WAL                  |
| Konekcija        | embedded library                | network/server process                |
| User/role        | nema centralnog SQL user modela | roles, login i GRANT                  |
| Authorization    | OS + app logic                  | GRANT/REVOKE, RLS/policies            |
| Lock wait        | `busy_timeout`                  | lock_timeout, statement_timeout       |
| Journal          | rollback/WAL sidecars           | WAL/MVCC                              |
| Read-only        | `-readonly`, URI, query_only    | transaction/role permissions          |
| Encryption       | disk/app/extension              | SSL, disk, pgcrypto i managed options |
| Multiple writers | jedan writer u bazi             | MVCC multiwriter server               |

PostgreSQL ima centralni server auth i role sistem.

SQLite mora da se oslanja na:

- OS permissions;
- app auth;
- app authorization;
- backup folder permission;
- read-only connection mode.

Parameter binding i lock-aware short transakcije ostaju dobra praksa u oba sistema.

---

## 18. Vežbe

Sve promene rade na probnoj kopiji.

---

### Vežba 1: busy_timeout

Otvorite probnu kopiju i proverite:

```sql
PRAGMA busy_timeout;
PRAGMA busy_timeout = 5000;
PRAGMA busy_timeout;
```

ILI CLI:

```sql
.timeout 5000
```

Objasni:

- šta čeka;
- šta ne čeka;
- zašto 5000 ne garantuje write success;
- zašto zaboravljen COMMIT ostaje lock problem.

---

### Vežba 2: journal_mode i WAL

Na probnoj kopiji:

```sql
PRAGMA journal_mode;
PRAGMA journal_mode = WAL;
PRAGMA journal_mode;
```

Uradi write:

```sql
BEGIN IMMEDIATE;
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
COMMIT;
```

Prelazi na Bash i proveri:

```bash
ls -l
```

Traži:

```text
brightwater.db-wal
brightwater.db-shm
```

Ne kopiraj sidecars ručno kao backup.

---

### Vežba 3: lock test

Otvorite dve konekcije na istu probnu kopiju.

Prva:

```sql
PRAGMA busy_timeout = 100;
BEGIN IMMEDIATE;
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
```

Ne radi COMMIT.

Druga:

```sql
PRAGMA busy_timeout = 500;
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 2;
```

Očekuj:

```text
database is locked
```

Prva konekcija uradi COMMIT.

Druga ponovo pokrene write.

---

### Vežba 4: locking_mode

Proveri:

```sql
PRAGMA locking_mode;
PRAGMA locking_mode = NORMAL;
PRAGMA locking_mode;
```

Ne postavljaj EXCLUSIVE na live bazu bez jasnog maintenance dogovora.

Objasni:

- šta NORMAL znači;
- šta EXCLUSIVE može blokirati;
- zašto locking_mode ne menja user permissions.

---

### Vežba 5: read-only

Otvorite probnu kopiju:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Pokreni:

```sql
SELECT COUNT(*) FROM customers;

UPDATE customers
SET loyalty_tier = 'Gold'
WHERE customer_id = 1;
```

Očekivana write greška je:

```text
attempt to write a readonly database
```

---

### Vežba 6: query_only

Otvorite bilo koju probnu bazu:

```sql
PRAGMA query_only = ON;
SELECT COUNT(*) FROM customers;
CREATE TABLE test_table(id INTEGER);
PRAGMA query_only = OFF;
```

`CREATE TABLE` mora da dobije readonly write grešku.

Objasni razliku od `sqlite3 -readonly`.

---

### Vežba 7: foreign_keys i synchronous

Proveri:

```sql
PRAGMA foreign_keys;
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;

PRAGMA synchronous;
PRAGMA synchronous = NORMAL;
PRAGMA synchronous;
```

Ne postavljaj synchronous OFF.

Objasni da se foreign_keys i synchronous postavljaju po konekciji.

---

### Vežba 8: PRAGMA optimize

Pokreni:

```sql
ANALYZE;
PRAGMA optimize;
```

Objasni razliku:

```text
ANALYZE
PRAGMA optimize
VACUUM
integrity_check
foreign_key_check
```

---

### Vežba 9: SQL injection

Ne koristi dinamički SQL string:

```python
"SELECT * FROM customers WHERE email = '" + email + "'"
```

Koristi:

```python
cursor.execute(
    "SELECT * FROM customers "
    "WHERE email = ?",
    (email,),
)
```

ili SQLAlchemy:

```python
session.execute(
    text(
        "SELECT * FROM customers "
        "WHERE email = :email"
    ),
    {"email": email},
)
```

Objasni zašto input nije SQL parser text.

---

### Vežba 10: permissions i backup

Proveri:

```text
ko može čitati Brightwater database;
ko može pisati u folder;
ko može čitati backup;
ko može čitati CSV/JSON/SQL dump;
ko može kreirati -wal i -shm.
```

Ne uključi stvarne lozinke ili `.env` u lekcijski fajl.

Rešenja:

- minimalne OS permissions;
- odvojeni protected backup folder;
- encrypted sensitive dump;
- app-level auth i authorization.

Rešenja i kursni SQL primer:

- [Settings, locking i security SQL primer](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/42_settings_locking_security_terminal.sql)
- [CLI settings skripta](../playground/cli/18_settings_locking_security.txt)
- [SQL settings skripta](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.sql)
- [SQLAlchemy settings skripta](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.py)

---

## 21. Samoprovjera

Odgovori bez gledanja rešenja:

1. Zašto više readers može čitati, a samo jedan writer može pisati?
2. Šta čini `PRAGMA busy_timeout` i kako se postavlja?
3. Šta je razlika između `.timeout` i `PRAGMA busy_timeout`?
4. Zašto `busy_timeout=5000` ne garantuje uspešan write?
5. Šta je rollback journal?
6. Šta je WAL i koji su sidecar fajlovi?
7. Zašto se `.db-wal` i `.db-shm` ne kopiraju ručno kao backup?
8. Zašto se `PRAGMA foreign_keys=ON` postavlja po konekciji?
9. Šta čini `PRAGMA synchronous=NORMAL` u WAL modeu?
10. Zašto se `PRAGMA optimize` ne koristi umesto backup-a?
11. Kako se read-only razlikuje od `query_only`?
12. Šta čini `locking_mode=EXCLUSIVE`?
13. Kako bound parametri sprečavaju SQL injection?
14. Zašto SQLite nema centralni SQL user/role sistem?
15. Zašto javna SQLite core distribucija nema transparent encryption?
16. Kako se isti security zadatak razlikuje u PostgreSQL-u?

Ako možeš tačno da objasniš poslednja tri pitanja i demonstriraš WAL, busy timeout i read-only write grešku, lekcija je spremna.
