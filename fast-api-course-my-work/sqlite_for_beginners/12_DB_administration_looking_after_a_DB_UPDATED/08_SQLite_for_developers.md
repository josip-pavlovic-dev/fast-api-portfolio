# 08 - SQLite for developers

## Cilj lekcije

SQLite se najčešće koristi iz aplikacione biblioteke.

App otvara `.db` fajl, šalje SQL i obrađuje rezultate u memoriji.

Korisničke vrednosti dolaze iz:

- URL parametra;
- search forme;
- login forme;
- JSON requesta;
- mobile app screen-a;
- webhook-a;
- scheduled job-a.

U ovoj lekciji učiš:

- kako app otvara SQLite database;
- šta je parameter ili bind value;
- kako `.parameter` radi u SQLite CLI;
- kako Python sqlite3 koristi `?`;
- kako SQLAlchemy koristi named parametar;
- zašto dodavanje korisničkog inputa u SQL pravi SQL injection;
- kako parameter sprečava injection;
- kako se `busy_timeout`, `foreign_keys` i WAL postavljaju u startup;
- kako se batch INSERT stavlja u jednu transakciju;
- kako `INSERT ... RETURNING` vraća novi primary key;
- kako se isti pattern razlikuje u PostgreSQL-u;
- koje developer habits treba primeniti u produkciji.

Prethodna lekcija: [07 - Settings, locking i security](./07_settings_locking_and_security.md).

Sledeća oblast: [13 - Capstone i wrap-up](../13_capstone_and_wrap_up_UPDATED/).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers_transcript.txt).

---

## 1. Kako aplikacija koristi SQLite

App otvara SQLite fajl preko:

- Python sqlite3 biblioteke;
- SQLAlchemy engine-a;
- Android SQLite API-ja;
- iOS SQLite API-ja;
- Node SQLite drajvera;
- .NET SQLite provider-a.

Jedna konekcija obično radi sledeći tok:

```text
otvori database
  -> postavi PRAGMA
  -> pošalji parameter SQL
  -> pročitaj rezultat
  -> potvrdi ili vrati transakciju
  -> zatvori connection
```

SQLite nije centralni SQL server koji kontroliše korisničke login naloge.

On je lokalna biblioteka unutar app procesa.

Sve app procesi moraju da obezbede:

- isti database fajl;
- isti connection timeout;
- isti foreign key startup;
- isti journal mode;
- batch policy;
- migration policy;
- backup policy;
- security policy.

---

## 2. Šta je SQL parameter

Parameter je named ili positional placeholder.

SQLite SQL nije pozicija vrednosti uvek poznata pre runtime-a.

Primer named parametra:

```sql
WHERE customer_id = :CID
```

CLI:

```sql
.parameter set :CID 42
```

Python qmark:

```sql
WHERE customer_id = ?
```

Python tuple:

```python
(42,)
```

SQLAlchemy named:

```sql
WHERE customer_id = :customer_id
```

SQLAlchemy binding:

```python
{"customer_id": 42}
```

Parameter nije string koji se ubacuje u SQL.

Driver i SQL engine:

- čuvaju SQL text;
- čuvaju vrednost odvojeno;
- konvertuju vrednost u SQLite storage tip;
- sprečavaju da quote ili operator postanu SQL sintaksa.

---

### 2.1 SQLite CLI parameter

CLI primer za named parameter u SQLite:

```sql
.parameter init
.parameter set :CID 42
```

Upit:

```sql
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = :CID;
```

Brightwater radna kopija vraća:

```text
42 | Abigail | Garcia | Denver
```

Zatim:

```sql
.parameter set :CID 7
```

Isti upit vraća:

```text
7 | Liam | Walker | Portland
```

SQL text ostaje isti.

Menja se samo vrednost parametra.

To je osnovni pattern za app search i detail page.

---

## 3. Python i SQLAlchemy parameter

Python sqlite3 koristi `?`:

```python
cursor.execute(
    """
    SELECT customer_id, first_name, last_name
    FROM customers
    WHERE customer_id = ?
    """,
    (customer_id,),
)
```

SQLite qmark vezuje:

```text
prvi ? -> prva tuple vrednost
drugi ? -> druga tuple vrednost
```

SQLAlchemy text koristi named parameter:

```python
session.execute(
    text("""
        SELECT customer_id, first_name, last_name
        FROM customers
        WHERE customer_id = :customer_id
        """),
    {"customer_id": customer_id},
)
```

SQLAlchemy ORM expression može biti:

```python
select(Customer).where(
    Customer.customer_id == customer_id
)
```

Ispod engine generiše bind parameter.

Bind parameter:

- nije embedded SQL string;
- može biti cached statement shape;
- može biti lakše auditovan;
- sprečava quote/OR injection;
- čuva tip vrednosti.

Vrednost ne sme da se glui u SQL string.

---

## 4. SQL injection

SQL injection nastaje kada user value postane SQL sintaksa.

Bezbedan upit koristi parametar.

Nešto slično lošem concatenation:

```python
sql = (
    "SELECT * FROM customers "
    "WHERE last_name = '" + surname + "'"
)
```

Ako user upiše:

```text
Smith' OR '1'='1
```

SQL string može postati:

```sql
WHERE last_name = 'Smith' OR '1'='1'
```

`'1'='1'` je uvek tačno.

Upit može vratiti sve customer redove.

---

### 4.1 Kursni primer

Normalan surname:

```sql
SELECT COUNT(*)
FROM customers
WHERE last_name = 'Smith';
```

Brightwater radna kopija vraća:

```text
13
```

Unsafe SQL sa injection textom može vratiti:

```text
500
```

jer uslov postaje tačan za svaki red.

Bezbedan named parameter:

```sql
.parameter set :NAME "Smith' OR '1'='1"

SELECT COUNT(*)
FROM customers
WHERE last_name = :NAME;
```

vraća:

```text
0
```

jer celokupan text postaje jedno prezime.

---

### 4.2 Zašto parameter štiti

Parametar:

- sprečava quote break;
- sprečava OR operator iz user data;
- tretira apostrof kao znak;
- tretira SQL keyword kao data;
- sprečava str period/sintaksa problem;
- čuva input kao vrednost.

Ne sprečava sve bugs.

App i dalje mora da:

- validira length;
- validira format;
- validira allowed value;
- proveri role;
- proveri ownership;
- loguje security event.

---

## 5. Dinamic SQL i whitelist

Parametar štiti vrednosti.

Ne štiti ime tabele ili kolone.

Loše:

```python
f"SELECT * FROM {table_name}"
```

Ako table_name dolazi iz user-a:

- može biti SQL injection;
- može biti nepostojeća tabela;
- može otvoriti druge podatke.

Siguran pristup:

```python
allowed_tables = {"customers", "orders", "products"}

if table_name not in allowed_tables:
    raise ValueError("Nevažeće ime tabele")
```

Zatim koristi whitelist.

Slično za:

- `ORDER BY` kolonu;
- sort direction;
- join table;
- filter operator;
- view name;
- schema name.

Dynamic SQL može biti validan u frameworku.

Ali user input mora proći whitelist.

---

## 6. App startup settings

Svaka write connection treba PRAGMA setup.

Minimalni startup set:

```sql
PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
PRAGMA optimize;
```

Ne znači da sve settings važe globalno u svakoj konekciji.

Neke postave su per connection.

---

### 6.1 `busy_timeout`

Ako drugi writer drži lock:

```sql
PRAGMA busy_timeout = 5000;
```

čeka do 5 sekundi.

Ako lock ostane duže:

```text
database is locked
```

Busy timeout ne reši zaboravljen COMMIT.

---

### 6.2 `foreign_keys`

`foreign_keys` je po konekciji:

```sql
PRAGMA foreign_keys = ON;
```

Mora se postaviti na svakoj new connection.

SQLAlchemy može koristiti connect event:

```python
@event.listens_for(engine, "connect")
def set_foreign_keys(dbapi_connection, connection_record):
    cursor = dbapi_connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()
```

Model deklaracija ne garantuje da je ON.

---

### 6.3 `journal_mode=WAL`

WAL omogućava reader/writer paralelizam:

```sql
PRAGMA journal_mode = WAL;
```

Rezultat:

```text
wal
```

Postavka se čuva u fajlu.

Ne kopira se main `.db` fajl ručno kao backup.

Ne brise se `.db-wal` tokom live writer procesa.

---

### 6.4 `synchronous=NORMAL`

Kursni WAL preporučeni pattern je:

```sql
PRAGMA synchronous = NORMAL;
```

FULL je konzervativniji.

OFF ima veći crash risk.

Synchronous je tradeoff:

- performansa;
- durability;
- disk fsync;
- crash recovery.

---

### 6.5 `PRAGMA optimize`

Pokretanje:

```sql
PRAGMA optimize;
```

može osvežiti query plan statistike.

Ne zamenjuje:

- `ANALYZE`;
- `VACUUM`;
- `PRAGMA integrity_check`;
- `PRAGMA backup`;
- migracije

---

## 7. Batch changes

Ako app izvrši 1000 INSERT upita kao 1000 transakcija:

```text
svaki INSERT ima write journal
svaki COMMIT može biti disk fsync
busy lock se ponavlja
batch može biti spor
```

Jedna transakcija:

```sql
BEGIN;
INSERT ...;
INSERT ...;
INSERT ...;
COMMIT;
```

One write batch je brži i atomic.

Ako jedan red padne:

```sql
ROLLBACK;
```

može vratiti prethodni batch state.

---

### 7.1 Batch u SQL

Memorijski primer:

```sql
CREATE TABLE batch_items(
    id INTEGER PRIMARY KEY,
    value INTEGER NOT NULL
);

BEGIN;

WITH RECURSIVE n(i) AS (
    VALUES(1)
    UNION ALL
    SELECT i + 1
    FROM n
    WHERE i < 1000
)
INSERT INTO batch_items(id, value)
SELECT i, i * 10
FROM n;

COMMIT;

SELECT
    COUNT(*) AS batch_rows,
    SUM(value) AS batch_sum
FROM batch_items;
```

Verifikovani rezultat u kursnom testu:

```text
1000 redova
5005000 suma
```

---

### 7.2 Batch u Pythonu

Python sqlite3:

```python
with connection:
    connection.executemany(
        "INSERT INTO batch_items(id, value) "
        "VALUES (?, ?)",
        [(i, i * 10) for i in range(1, 1001)],
    )
```

SQLAlchemy:

```python
with engine.begin() as connection:
    connection.execute(
        text("""
            INSERT INTO batch_items(id, value)
            VALUES (:id, :value)
            """),
        [{"id": i, "value": i * 10} for i in range(1, 1001)],
    )
```

Batch nije samo performance.

To je transaction decision.

Ako jedan red ne prođe CHECK ili FK:

- cel batch se može rollback;
- batch policy može partial/savepoint;
- app mora logovati koji red je failed.

---

## 8. `INSERT ... RETURNING`

App često treba novi primary key odmah posle insert-a.

SQLite:

```sql
INSERT INTO batch_items(value)
VALUES (10)
RETURNING id;
```

RETURNING vraća red koji je izvršen u statementu.

Može se vratiti:

- primary key;
- generated ID;
- drugi inserted column;
- više redova iz batch insert-a.

Primer:

```sql
INSERT INTO test_items(value)
VALUES (10)
RETURNING id;
```

može vratiti:

```text
1
```

SQLAlchemy:

```python
new_id = connection.execute(
    text("""
        INSERT INTO test_items(value)
        VALUES (:value)
        RETURNING id
        """),
    {"value": 10},
).scalar_one()
```

RETURNING ne zamenjuje:

- foreign key;
- CHECK;
- UNIQUE;
- transaction;
- audit.

Pomaže app-u da dobije novi ID bez dodatnog SELECT.

---

## 9. SQLAlchemy 2.0 app pattern

SQLAlchemy može koristiti named parameter:

```python
session.execute(
    text("""
        SELECT customer_id, first_name, last_name
        FROM customers
        WHERE customer_id = :customer_id
        """),
    {"customer_id": 42},
)
```

ORM select expression:

```python
select(Customer).where(
    Customer.customer_id == 42
)
```

SQLAlchemy engine može imati startup connection event:

```python
@event.listens_for(engine, "connect")
def set_foreign_keys(dbapi_connection, connection_record):
    cursor = dbapi_connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()
```

Batch:

```python
with engine.begin() as connection:
    connection.execute(
        text("""
            INSERT INTO batch_items(id, value)
            VALUES (:id, :value)
            """),
        [{"id": i, "value": i * 10} for i in range(1, 1001)],
    )
```

Read-only engine:

```python
readonly_url = URL.create(
    "sqlite+pysqlite",
    database=practice_database.as_uri(),
    query={"mode": "ro", "uri": "true"},
)

readonly_engine = create_engine(readonly_url)
```

App koristi read-only engine za reports.

Write engine koristi write batch i migration.

---

## 10. Razlika prema PostgreSQL-u

Osnovni developer pattern je isti:

```text
bind parameter
foreign key
short transaction
batch
RETURNING
connection startup settings
read-only role
```

Razlika:

| Pojam               | SQLite                                  | PostgreSQL                             |
| ------------------- | --------------------------------------- | -------------------------------------- |
| Parameter           | `?` ili named bind u SQLAlchemy/driveru | PostgreSQL `$1/$2` ili SQLAlchemy bind |
| Foreign key startup | PRAGMA po connection                    | server FK enforcement                  |
| Writer              | jedan writer po database fajlu          | MVCC multiwriter server                |
| Batch               | executemany/one transaction             | executemany/COPY/one transaction       |
| RETURNING           | SQLite RETURNING                        | PostgreSQL RETURNING                   |
| Read-only           | URI, CLI, query_only                    | role/transaction permissions           |
| Settings            | PRAGMA and connection                   | GUC/session/database settings          |

PostgreSQL ima:

- server role;
- GRANT/REVOKE;
- row-level security;
- connection pool;
- COPY;
- server timeout;
- advisory lock;
- WAL replication.

SQLite ima:

- embedded library;
- OS file;
- busy timeout;
- PRAGMA;
- journal/WAL;
- named/bind parameters;
- RETURNING.

---

## 11. Vežbe

### Vežba 1: parameter 42 i 7

Pokreni u SQLite CLI:

```sql
.parameter init
.parameter set :CID 42

SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = :CID;
```

Zatim:

```sql
.parameter set :CID 7

SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = :CID;
```

Očekivano:

```text
42 | Abigail | Garcia | Denver
7 | Liam | Walker | Portland
```

---

### Vežba 2: SQL injection parameter

Proveri normalan Smith count:

```sql
SELECT COUNT(*)
FROM customers
WHERE last_name = 'Smith';
```

Rezultat je 13.

Zatim:

```sql
.parameter set :NAME "Smith' OR '1'='1"

SELECT COUNT(*)
FROM customers
WHERE last_name = :NAME;
```

Rezultat je 0.

Ne koristi glued unsafe SQL.

---

### Vežba 3: startup settings

Na probnoj kopiji:

```sql
PRAGMA busy_timeout = 5000;
PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;
PRAGMA synchronous = NORMAL;
PRAGMA optimize;
```

Proveri:

```sql
PRAGMA busy_timeout;
PRAGMA journal_mode;
PRAGMA foreign_keys;
PRAGMA synchronous;
```

---

### Vežba 4: batch 1000 redova

U memoriji:

```sql
CREATE TABLE batch_items(
    id INTEGER PRIMARY KEY,
    value INTEGER NOT NULL
);

BEGIN;

WITH RECURSIVE n(i) AS (
    VALUES(1)
    UNION ALL
    SELECT i + 1
    FROM n
    WHERE i < 1000
)
INSERT INTO batch_items(id, value)
SELECT i, i * 10
FROM n;

COMMIT;

SELECT COUNT(*), SUM(value)
FROM batch_items;
```

Očekivano:

```text
1000 redova
5005000 suma
```

---

### Vežba 5: RETURNING

U memoriji:

```sql
CREATE TABLE test_items(
    id INTEGER PRIMARY KEY,
    value INTEGER NOT NULL
);

INSERT INTO test_items(value)
VALUES (10)
RETURNING id;
```

Zatim:

```sql
SELECT * FROM test_items;
```

---

### Vežba 6: SQLAlchemy parameter i batch

Pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.py
```

Proveri:

- customer 42;
- customer 7;
- Smith count;
- injection parameter count;
- batch count;
- batch sum;
- RETURNING ID;
- foreign key check.

Rešenja i skripte:

- [CLI SQLite for developers skripta](../playground/cli/19_SQLite_for_developers.txt)
- [SQL SQLite for developers skripta](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.sql)
- [SQLAlchemy SQLite for developers skripta](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.py)

---

## 12. Samoprovera

Odgovori bez gledanja rešenja:

1. Kako app otvara SQLite bazu?
2. Šta je SQL parameter?
3. Kako `.parameter set` koristi isti upit za više ID vrednosti?
4. Zašto se user input ne glui u SQL string?
5. Šta je SQL injection?
6. Zašto injection tekst kao parameter vraća nula umesto svih customer redova?
7. Zašto se foreign_keys postavlja na svakoj konekciji?
8. Zašto se busy_timeout postavlja na svakoj konekciji?
9. Zašto se WAL postavlja u fajl?
10. Zašto batch koristi jednu transakciju?
11. Šta vraća `INSERT ... RETURNING`?
12. Kako SQLAlchemy koristi named parameter?
13. Kako se isti pattern razlikuje u PostgreSQL-u?
14. Zašto qmark i named bind sprečavaju SQL injection?
15. Kako app proverava uspešan batch?
16. Koji developer startup settings treba usvojiti?

Ako možeš tačno da objasniš poslednja tri pitanja i demonstriraš parameter, injection i batch vežbu, oblast 12 je završena i sledeća oblast je capstone.
