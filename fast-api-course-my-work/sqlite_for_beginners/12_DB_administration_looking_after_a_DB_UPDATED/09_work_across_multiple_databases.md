# 09 - Rad sa više baza podataka

## Cilj lekcije

Brightwater ima tekuće porudžbine u glavnoj bazi i prošlogodišnje porudžbine u posebnoj archive bazi.

Head of Retail želi jedan report koji obuhvata obe baze.

Data administrator mora da zna šta se promenilo u odnosu na backup i kako da sinhronizuje kopiju.

U ovoj lekciji učiš:

- kako jedna SQLite konekcija koristi više database fajlova;
- kako rade `ATTACH DATABASE` i `DETACH DATABASE`;
- šta su `main`, `temp` i attached schema aliasi;
- kako se tabela kvalifikuje kao `main.orders` ili `archive.orders`;
- kako spojiti redove iz dve baze preko `UNION ALL`;
- kako razlikovati `UNION`, `INTERSECT` i `EXCEPT`;
- kako spajati kupce iz jedne baze sa porudžbinama iz druge baze;
- kako računati archive revenue;
- kako kopirati ili premestiti podatke u jednoj transakciji;
- kada attached baza nije isto što i distributed database;
- kako koristiti `sqldiff`;
- kako `sqlite3_rsync` održava efikasnu kopiju;
- kako isti zadatak koristiti u SQLAlchemy 2.0;
- koje edge-caseove moraš proveriti pre produkcije.

Prethodna lekcija: [08 - SQLite for developers](./08_SQLite_for_developers.md).

Sledeća lekcija: [10 - Data cleaning](./10_data_cleaning.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/43_multiple_databases_terminal.sql).

---

## 1. Zašto se koristi više SQLite baza

Jedna SQLite aplikacija obično počinje sa jednim `.db` fajlom.

U realnom projektu može biti potrebno razdvojiti:

- live i archived transakcije;
- report i operational podatke;
- active database i backup;
- migration scratch i production copy;
- lokalni cache i persistent database;
- tenant-specific local data.

U Brightwater primeru:

```text
brightwater.db -> tekuće porudžbine
archive.db -> istorijske porudžbine iz 2024. godine
```

Archive baza ima dve tabele:

```text
orders
order_items
```

Verifikovani podaci:

```text
main.orders     = 3413 redova
archive.orders  = 1275 redova
combined total  = 4688 redova
archive dates   = 2024-01-01 do 2024-12-31
```

Archive ima 2327 stavki u `order_items`.

Archive ne-obrisan/prihodni iznos je dodatno izračunat i verifikovan kao približno:

```text
362960.521
```

Najpre se mora proveriti da li se isti ID nalazi u obe baze.

Verifikovani test je:

```text
main/archive order_id INTERSECT = 0
```

To znači da u kursnom primeru nema zajedničkog `order_id`.

Ne pretpostavljaj isti rezultat u produkciji.

---

## 2. Šta je SQLite konekcija

SQLite nije centralni server koji čuva globalnu listu svih attached baza.

Svaka konekcija ima svoj skup schema aliasa.

Ako jedna CLI sesija izvrši:

```sql
ATTACH DATABASE 'archive.db' AS archive;
```

druga CLI sesija ne zna za `archive`.

Mora ponovo da izvrši attach.

Attached baza važi samo za tu connection.

Zato aplikaciona skripta mora da:

1. otvori bazu;
2. attachuje potrebne baze;
3. izvrši upite;
4. commit/rollback;
5. detachuje;
6. zatvori connection.

Ako view, trigger ili prepared statement očekuje attached bazu, mora biti kreiran u istoj konekciji ili obnovljen posle attach.

---

## 3. `main`, `temp` i attached aliasi

Svaka otvorena SQLite konekcija ima:

```text
main
temp
```

Main je glavni `.db` fajl.

Temp je privremeni ili sesijski schema.

Attached baza dobija ime koje biraš:

```sql
ATTACH DATABASE 'archive.db' AS archive;
```

Kvalifikacija:

```sql
main.orders
archive.orders
temp.combined_orders
```

Main i temp su rezervisana imena.

Ne možeš attachovati bazu pod:

```text
main
temp
```

Alias mora biti jedinstven u toj konekciji.

Detatch:

```sql
DETACH DATABASE archive;
```

ne briše fajl.

---

## 4. `ATTACH DATABASE`

Osnovna sintaksa:

```sql
ATTACH DATABASE 'putanja/do/archive.db' AS archive;
```

Za kursni root direktorijum:

```sql
ATTACH DATABASE 'fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/archive.db'
AS archive;
```

Proveri `.databases`:

```sql
.databases
```

Očekivani rezultat je main + archive.

Ne treba pretpostaviti da attach uspeva samo zato što `.db` fajl postoji.

Proveri:

- exact path;
- tip fajla;
- read/write permission;
- WAL/SHM support;
- attached limit;
- pazi da attach ne kreira novi prazan fajl.

Ako attach read-only:

```sql
ATTACH DATABASE 'file:.../archive.db?mode=ro' AS archive;
```

URI path mora da se shvati kao fajl URI od strane SQLite-a.

Read-only attach može čitati podatke.

Ne može pisati u archive.

Za cross-database copy/move koristi zasebnu writable scratch/target bazu.

---

## 5. Deliberate mistake: neambiguous table name

Ako su i main i archive baze otvorene i obe imaju `orders`:

```sql
SELECT COUNT(*)
FROM orders;
```

rezultat može biti iz main tabele.

Archive porudžbine ne ulaze u rezultat.

To je glavni silent bug:

```text
upit se uspešno izvršava
rezultat izgleda uverljivo
prošlogodišnji redovi su izostavljeni
```

Ispravno:

```sql
SELECT COUNT(*)
FROM main.orders;

SELECT COUNT(*)
FROM archive.orders;
```

Za JOIN:

```sql
SELECT
    c.customer_id,
    c.last_name,
    a.order_id
FROM main.customers AS c
JOIN archive.orders AS a
  ON a.customer_id = c.customer_id;
```

Pre svega upita proveri:

- iz koje baze je tabela;
- koji je glavni;
- koje su duplicate tabele;
- da li je temp tabela priklonjena.

---

## 6. `UNION ALL` across databases

`UNION ALL` spaja redove bez deduplication.

Main and archive order IDs:

```sql
SELECT order_id
FROM main.orders

UNION ALL

SELECT order_id
FROM archive.orders;
```

Broj:

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    UNION ALL
    SELECT order_id FROM archive.orders
) AS combined;
```

Verifikovani rezultat:

```text
4688
```

`UNION ALL` je pravilan ako:

- treba broj svih redova iz oba source-a;
- isti red može postojati u oba source-a;
- order_id se ne deduplicate;
- izveštaj razlikuje main i archive.

Za source kolonu:

```sql
SELECT 'main' AS source, order_id
FROM main.orders

UNION ALL

SELECT 'archive' AS source, order_id
FROM archive.orders;
```

To sprečava miješanje redova bez potka.

---

## 7. `UNION`, `INTERSECT`, `EXCEPT`

> `UNION`, `INTERSECT` i `EXCEPT` omogućavaju rad sa skupovima redova iz više baza, ali je važno razumeti razlike u ponašanju i kada koristiti koji operator.
>
> Svaki od ovih operatora radi sa rezultatima upita kao sa skupovima redova, što znači da eliminiše duplikate osim kada se koristi `UNION ALL`. Takođe, redosled kolona i tipovi podataka moraju biti kompatibilni između upita koji se kombinuju.
>
> Kada se koristi sa više baza, važno je kvalifikovati imena tabela sa odgovarajućim bazama (`main`, `archive`, itd.) kako bi se izbegla nejasnoća i greške u upitima.
>
> **Napomena:** Kada koristite ove set operatore sa više baza, uvek kvalifikujte tabele sa odgovarajućim bazama (`main`, `archive`, itd.) kako biste izbegli nejasnoće i greške.
>
> Takođe, imajte na umu da set operatori rade sa rezultatima upita kao sa skupovima redova, što znači da redosled kolona i tipovi podataka moraju biti kompatibilni između upita koji se kombinuju.
>
> U suprotnom, može doći do neočekivanih rezultata ili grešaka prilikom izvršavanja upita koji kombinuju podatke iz više baza.

---

### 7.1 `UNION`

`UNION` uklanja duplikate:

```sql
SELECT order_id FROM main.orders
UNION
SELECT order_id FROM archive.orders;
```

Ako nema overlap:

```text
4688 jedinstvenih order_id
```

Ako postoji isti `order_id` u obe baze:

- `UNION ALL` broji dva;
- `UNION` vraća jedan.

Ne koristi `UNION` za count profit if duplicate rows represent separate data.

### 7.2 `INTERSECT`

---

Common order IDs:

```sql
SELECT order_id FROM main.orders
INTERSECT
SELECT order_id FROM archive.orders;
```

Verifikovan Brightwater rezultat:

```text
0
```

To znači da archive i main trenutno nemaju zajednički order ID.

`INTERSECT` vraća jedinstvene common vrednosti.

Ne vraća parove ili iznose iz oba reda.

Za full row comparison moraš spojiti više kolona ili join.

---

### 7.3 `EXCEPT`

Redovi u main koji nisu u archive:

```sql
SELECT order_id FROM main.orders
EXCEPT
SELECT order_id FROM archive.orders;
```

Redovi u archive koji nisu u main:

```sql
SELECT order_id FROM archive.orders
EXCEPT
SELECT order_id FROM main.orders;
```

Set operatori čine odličan reconciliation pre move:

- main-only;
- archive-only;
- overlap.

Ne uključi source label ako želiš same ID.

---

## 8. Cross-database JOIN

Main baza ima kupce:

```sql
main.customers
```

Archive baza ima porudžbine:

```sql
archive.orders
```

Join:

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    a.order_id,
    a.order_date,
    a.status
FROM main.customers AS c
JOIN archive.orders AS a
  ON a.customer_id = c.customer_id
ORDER BY a.order_date, a.order_id
LIMIT 20;
```

Oba imena su kvalifikovana:

- `main.customers`;
- `archive.orders`.

Pomoćna tabela može biti iz main:

```sql
main.stores
main.products
```

Archive tabela može biti iz archive:

```sql
archive.orders
archive.order_items
```

Ne očekuj cross-database foreign key constraint.

SQLite ne podržava foreign key referencu iz jedne attached baze u drugu.

Business correctness mora da se proveri SQL-om i app migration policy.

---

## 9. Archive revenue

Archive ima 1275 porudžbina i 2327 line items.

Revenue:

```sql
SELECT
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS archive_revenue
FROM archive.orders AS o
JOIN archive.order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled';
```

Verifikovani rezultat u kursnoj archive bazi je približno:

```text
362960.521
```

Rounded result:

```text
362960.52
```

Za full combined revenue:

```sql
SELECT ROUND(SUM(revenue), 2)
FROM (
    SELECT
        oi.quantity
        * oi.unit_price
        * (1 - oi.discount) AS revenue
    FROM main.orders AS o
    JOIN main.order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'

    UNION ALL

    SELECT
        oi.quantity
        * oi.unit_price
        * (1 - oi.discount) AS revenue
    FROM archive.orders AS o
    JOIN archive.order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
) AS combined_revenue;
```

`UNION ALL` je pravilan jer se sabiraju row-level iznosi iz oba source-a.

`UNION` bi deduplicate isti novčani iznos, što nije isto kao zbrajanje stavki.

---

## 10. Copy podatka iz main u archive

Ako treba premestiti stare porudžbine:

```text
main.orders -> archive.orders
main.order_items -> archive.order_items
```

Ne smije se copyovati samo parent tabela.

Child `order_items` mora da se preselı samo ako parent postoji u archive.

Primer parent:

```sql
BEGIN IMMEDIATE;

INSERT INTO archive.orders(
    order_id,
    customer_id,
    store_id,
    channel,
    order_date,
    status,
    shipped_date
)
SELECT
    order_id,
    customer_id,
    store_id,
    channel,
    order_date,
    status,
    shipped_date
FROM main.orders
WHERE order_date < '2026-01-01';

INSERT INTO archive.order_items(
    order_id,
    line_no,
    product_id,
    quantity,
    unit_price,
    discount
)
SELECT
    oi.order_id,
    oi.line_no,
    oi.product_id,
    oi.quantity,
    oi.unit_price,
    oi.discount
FROM main.order_items AS oi
JOIN main.orders AS o
  ON o.order_id = oi.order_id
WHERE o.order_date < '2026-01-01';

DELETE FROM main.order_items
WHERE order_id IN (
    SELECT order_id
    FROM main.orders
    WHERE order_date < '2026-01-01'
);

DELETE FROM main.orders
WHERE order_date < '2026-01-01';

COMMIT;
```

Ne koristi `INSERT ... SELECT *` bez explicitne šeme.

Explicitni redosled je važan kada:

- se šeme menjaju;
- se dodaje nova kolona;
- se archive tabela ima drugi tip;
- se pojavljuje new primary key.

---

### 10.1 Pre-copy provere

Pre-copy provere uključuju:

- broj redova koji će biti kopirani;
- proveru da li postoje duplikati u archive;
- proveru child redova koji zavise od parent redova;
- proveru integriteta podataka nakon kopiranja.

```sql
SELECT COUNT(*)
FROM main.orders
WHERE order_date < '2026-01-01';
```

Posle kopije proveri archive count:

```sql
SELECT COUNT(*)
FROM archive.orders
WHERE order_date < '2026-01-01';
```

Proveri duplicate:

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id
    FROM archive.orders
    WHERE order_date < '2026-01-01'
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS duplicates;
```

Proveri child:

```sql
SELECT COUNT(*)
FROM archive.order_items AS oi
JOIN archive.orders AS o
  ON o.order_id = oi.order_id
WHERE o.order_date < '2026-01-01';
```

Ako jedan red u main postoji u archive:

- upit mora da izabere idempotentnu strategiju;
- ne duplicira i ne overwrite nepoznatim podacima;
- koristi staging/merge policy.

---

## 11. Transaction across attached databases

Jedan SQL transaction može pokriti dve attached baze.

Primer:

```sql
BEGIN;

INSERT INTO archive.orders
SELECT *
FROM main.orders
WHERE order_date < '2026-01-01';

DELETE FROM main.orders
WHERE order_date < '2026-01-01';

COMMIT;
```

Prednost je:

```text
ili oba write-a završe
ili rollback u supported mode
```

Bitna napomena:

```text
atomic commit across multiple attached databases in WAL mode
nije garantovan
```

Za archive move u WAL modeu:

- koristi backup;
- testiraj crash;
- proveri reconciliation;
- koristi marker/manifest;
- ne pretpostavi da je COMMIT uvijek jednobazno atomic.

Jednodomain scratch test može koristiti rollback journal.

U app designu:

- write move može imati idempotent retry;
- source status marker može zadržati;
- archive duplicate check mora da radi;
- main/archival reconciliation mora da bude job.

---

## 12. `DETACH DATABASE`

Detaching:

```sql
DETACH DATABASE archive;
```

uklanja alias iz te konekcije.

Ne briše fajl.

Ne zatvara drugu konekciju.

Ne briše data.

Ne može detach:

- `main`;
- `temp`;
- attached DB koji ima active transaction;
- attached DB koja ima active prepared statement.

Dettach mora da ide posle:

```text
COMMIT/ROLLBACK
reset/finish SELECT
završi loop
```

Ako nije moguće detach zbog active statement:

- resetuj ili finalize statement;
- zatvori cursor;
- ponovi detach.

App connection mora da zna attach lifecycle.

---

## 13. Read-only attached database

Pre attach read-only:

```sql
ATTACH DATABASE 'file:/path/archive.db?mode=ro' AS archive;
```

Konekcija može čitati:

```sql
SELECT COUNT(*) FROM archive.orders;
```

Ne može pisati:

```sql
INSERT INTO archive.orders ...;
DELETE FROM archive.orders ...;
```

Read-only archive je dobar za:

- report;
- audit;
- reconciliation;
- analyst app;
- external tool.

WAL archive sidecars moraju ostati dostupni.

Ne copy WAL sidecars ručno.

U SQLAlchemy:

```python
connection.exec_driver_sql(
    "ATTACH DATABASE ? AS archive",
    (str(archive_path) + "?mode=ro",),
)
```

Ovaj syntax treba testirati u editor/DB-API environment.

Po potrebi koristi full URI:

```python
archive_path.as_uri() + "?mode=ro"
```

---

## 14. `ATTACH` limit

SQLite ima compile-time limit za attached database.

Ovaj runtime:

```text
MAX_ATTACHED=10
```

To znači da standardna build konfiguracija može da ima 10 attached baza iznad main/temp.

Ali build može da bude drugačiji.

Ne pretpostavi neograničen attach.

Proveri:

```sql
PRAGMA compile_options;
```

Ako app ima desetine baza:

- attach samo required;
- detach posle report;
- koristi staging table;
- razmisli o centralnom report database;
- razmisli o PostgreSQL ili drugi server DBMS.

---

## 15. `sqldiff`

`sqldiff` je standalone utility.

Sintaksa kursa:

```bash
sqldiff brightwater_backup.db brightwater.db
```

Prvi argument je source.

Drugi je destination.

Izlaz je SQL koji bi menjjao prvi fajl u drugi fajl tako da postanu identični.

Ako nema razlika:

```text
nema SQL output-a
```

Sa `--summary`:

```bash
sqldiff --summary brightwater_backup.db brightwater.db
```

dobija se broj changes po tabeli.

Koristi se za:

- backup vs live diff;
- migration verification;
- app change audit;
- data review;
- release review.

Ne koristi se za:

- backup tool;
- live snapshot;
- online replication;
- business reconciliation;
- migration executor.

SQL output mora da se pregleda i validira pre nego što se primeni na bilo koji live database.

Foreign key constraints i table/trigger dependency mogu zahtevati specijalni migration sequence.

---

### 15.1 Dostupnost

Nije svaki OS package instalira `sqldiff`.

Ako:

```bash
command -v sqldiff
```

ne vraća binary:

- utility nije instaliran;
- koristi lokalni package manager;
- koristi fallback SQL diff;
- koristi backup integrity and set operators.

Ne tvrdi da je utility dostupna ako runtime ne sadrži executable.

Na ovom course runtime-u:

```text
sqldiff nije pronađen
sqlite3_rsync nije pronađen
```

---

## 16. `sqlite3_rsync`

`sqlite3_rsync` je sync utility za SQLite database kopije.

Primer kursa:

```bash
sqlite3_rsync brightwater.db backup/brightwater.db
```

Prvi run:

- kopira sav database sadržaj.

Kasniji run:

- šalje samo changed pages.
- ne kopira ceo fajl uvek.

Koristi se za:

- backup drive;
- remote copy;
- local mirroring;
- active database sync;
- efficient incremental copy.

Koristi SQLite API i database state.

Ne treba da se zameni ručno kopiranjem main `.db`, `.wal` i `.shm`.

---

### 16.1 Live database

Ako source mora ostati live:

- utility mora imati SQLite-safe snapshot;
- destination se ne može koristiti dok sync nije završen;
- source check mora da bude validan;
- restore se mora testirati.

Ako utility nije instaliran:

```sql
.backup destination.db
```

je pouzdana kursna alternativa za jedan copy.

Za remote sync:

- koristi rsync over safe `.backup` artifact;
- koristi cloud snapshot;
- koristi WAL archive;
- koristi database-native replica ako je potreban.

Ne koristi shell `cp` za live `.db` u WAL modeu.

---

## 17. SQLAlchemy 2.0 attach

SQLAlchemy može da attacuje kroz DB-API:

```python
connection.exec_driver_sql(
    "ATTACH DATABASE ? AS archive",
    (str(archive_path),),
)
```

Ime alias:

```text
archive
```

ostaje SQL identifier.

Ne veži alias sa parametarom:

```sql
SELECT * FROM :schema.orders
```

nije validan.

Count:

```python
main_count = connection.execute(
    text("SELECT COUNT(*) FROM main.orders")
).scalar_one()

archive_count = connection.execute(
    text("SELECT COUNT(*) FROM archive.orders")
).scalar_one()
```

Union:

```python
total = connection.execute(
    text("""
        SELECT COUNT(*)
        FROM (
            SELECT order_id FROM main.orders
            UNION ALL
            SELECT order_id FROM archive.orders
        )
        """)
).scalar_one()
```

Cross join:

```python
rows = connection.execute(
    text("""
        SELECT
            c.customer_id,
            c.last_name,
            a.order_id
        FROM main.customers AS c
        JOIN archive.orders AS a
          ON a.customer_id = c.customer_id
        LIMIT 20
        """)
).mappings().all()
```

Dettach:

```python
connection.exec_driver_sql(
    "DETACH DATABASE archive",
)
```

Ne detachuj u open transaction.

Ne detachuj ako prepared cursor još koristi archive.

---

## 18. RUBNI slučajevi

### 18.1 Fajl ne postoji

Ako connect ima write permission:

- `ATTACH DATABASE 'new.db' AS archive` može kreirati prazan database.

Verifikuje se pre attach.

Ako je read-only:

- missing fajl može fail.

Python koristi:

```python
if not archive_path.exists():
    raise FileNotFoundError
```

---

### 18.2 Isti table name

Ne koristiti unqualified:

```sql
SELECT * FROM orders;
```

uvek kvalifikuj:

```sql
SELECT * FROM main.orders;
SELECT * FROM archive.orders;
```

### 18.3 Duplicate order ID

---

Pre union i move proveri:

```sql
SELECT order_id, COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    UNION ALL
    SELECT order_id FROM archive.orders
) AS all_ids
GROUP BY order_id
HAVING COUNT(*) > 1;
```

Ako postoji:

- `UNION ALL` će count oba;
- `UNION` će deduplicate;
- report mora imati source policy.

---

### 18.4 Cross-database foreign key

SQLite ne podržava cross-database FOREIGN KEY constraint.

Ako se data spremi iz main u archive:

- verifikuje se parent customer;
- child order_items se proverava;
- archive foreign_key_check nema entire main context.

Jedna cross-db app mora koristiti staging i reconciliation.

---

### 18.5 Attached limit

Runtime može imati:

```text
MAX_ATTACHED=10
```

Ne planiraj neograničen attach.

Attach only needed reports.

Detach after report.

Postojeći server DBMS se može koristiti za 100 attached sources.

---

### 18.6 WAL atomic commit

Cross-database transaction u WAL može imati atomic commit limit.

Ne pretpostavlja se da je `COMMIT` za dva attached WAL fajla uvek atomicki.

Kursna promene treba da se testira:

- backup copy;
- crash recovery;
- reconciliation report;
- idempotent rerun.

---

### 18.7 sqldiff/rsync unavailable

Ako runtime nema utility:

```text
sqldiff nije pronađen
sqlite3_rsync nije pronađen
```

Ne tvrditi da su dostupni.

Koristi:

- `.backup`;
- table count;
- set operators;
- schema introspection;
- SQL dump;
- app-specific row checksum.

---

## 19. Vežbe

### Vežba 1: Attach archive

Iz root-a:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
```

Pa:

```sql
ATTACH DATABASE 'fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/archive.db'
AS archive;

.databases

SELECT COUNT(*) FROM archive.orders;
```

Očekivano:

```text
1275
```

---

### Vežba 2: UNION ALL

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    UNION ALL
    SELECT order_id FROM archive.orders
) AS combined;
```

Očekivano:

```text
4688
```

---

### Vežba 3: UNION

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    UNION
    SELECT order_id FROM archive.orders
) AS combined;
```

Očekivano:

```text
4688
```

ako nema overlap.

---

### Vežba 4: INTERSECT

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    INTERSECT
    SELECT order_id FROM archive.orders
) AS overlap;
```

Očekivano:

```text
0
```

---

### Vežba 5: EXCEPT

```sql
SELECT COUNT(*)
FROM (
    SELECT order_id FROM main.orders
    EXCEPT
    SELECT order_id FROM archive.orders
) AS main_only;

SELECT COUNT(*)
FROM (
    SELECT order_id FROM archive.orders
    EXCEPT
    SELECT order_id FROM main.orders
) AS archive_only;
```

---

### Vežba 6: Cross-database JOIN

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    a.order_id,
    a.order_date
FROM main.customers AS c
JOIN archive.orders AS a
  ON a.customer_id = c.customer_id
LIMIT 20;
```

---

### Vežba 7: Archive revenue

```sql
SELECT
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS archive_revenue
FROM archive.orders AS o
JOIN archive.order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled';
```

Očekivano približno:

```text
362960.52
```

---

### Vežba 8: Temp combined table

```sql
CREATE TEMP TABLE combined_orders AS
SELECT 'main' AS source, order_id, order_date, status
FROM main.orders
UNION ALL
SELECT 'archive' AS source, order_id, order_date, status
FROM archive.orders;

SELECT source, COUNT(*)
FROM combined_orders
GROUP BY source;
```

---

### Vežba 9: Move scratch copy

Napravi writable copy i attach archive:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/multiple/09
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  ".backup fast-api-course-my-work/sqlite_for_beginners/playground/multiple/09/main_copy.db"
```

Testiraj copy:

```sql
ATTACH DATABASE '.../archive.db' AS archive;

BEGIN;
INSERT INTO archive.orders
SELECT * FROM main.orders
WHERE order_date < '2026-01-01';

SELECT changes() AS inserted_parents;
COMMIT;
```

Ne koristi originalnu ili radnu Brightwater bazu za ovaj write.

---

### Vežba 10: SQLAlchemy attach

Pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.py
```

Proveri:

- main 3413;
- archive 1275;
- union all 4688;
- intersect 0;
- archive revenue;
- customer/archive join.

Rešenja i skripte:

- [CLI multiple databases skripta](../playground/cli/20_work_across_multiple_databases.txt)
- [SQL multiple databases skripta](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.sql)
- [SQLAlchemy multiple databases skripta](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.py)

---

## 22. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta radi `ATTACH DATABASE`?
2. Zašto attach važi samo za jednu konekciju?
3. Šta su `main`, `temp` i attached alias?
4. Zašto `orders` nije isto što i `main.orders`?
5. Kada se koristi `UNION ALL`?
6. Kako se razlikuje `UNION`, `INTERSECT` i `EXCEPT`?
7. Kako spojiti main customer sa archive order?
8. Kako se računа archive revenue?
9. Može li se cross-database foreign key koristiti?
10. Kada se copy/move koristi u jednej transakciji?
11. Kako se zove transakcijski connection risk u WAL mode?
12. Zašto je `DETACH` zabranjen u transaction?
13. Kako `sqldiff` radi razliku backup/live?
14. Šta radi `sqlite3_rsync`?
15. Kako SQLAlchemy attachuje archive?
16. Kako se isti zadatak razlikuje u PostgreSQL-u?

Ako možeš da objasniš poslednja tri pitanja i demonstriraš attach, union i detach, lekcija 09 je spremna i sledeća lekcija je data cleaning.
