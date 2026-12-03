# 07 - Pogledi i okidači

## Cilj lekcije

Brightwater tim ima dva ponavljajuća problema:

- izveštajni tim stalno ponavlja isti složeni upit za ukupne vrednosti porudžbina;
- svaka promena cene mora ostaviti trag u istoj evidenciji.

U ovoj lekciji učiš:

- šta je SQL pogled (`view`);
- zašto view nije kopija podataka;
- kako view sakriva složenost upita;
- kada view može biti updatable, a kada ne;
- šta je trigger i kada se izvršava;
- šta znače `OLD` i `NEW`;
- kako napraviti dnevnik promena cene;
- kako povezati view i trigger sa SQLAlchemy 2.0;
- koje razlike postoje u PostgreSQL-u.

Prethodna lekcija: [06 - Transakcije: `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](./06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md).

Sledeća oblast: [11 - Moderni SQLite](../11_modern_SQLite_UPDATED/).

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/07_views_and_triggers_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/30_views_triggers.sql).

---

## 1. Dva ponavljajuća problema

Jedan uobičajeni upit može izračunati ukupnu vrednost porudžbine:

```sql
SELECT
    o.order_id,
    o.order_date,
    o.channel,
    o.status,
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS total
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY
    o.order_id,
    o.order_date,
    o.channel,
    o.status;
```

Ovaj upit spaja dve tabele, množi količinu i cenu, primenjuje popust, sumira stavke i zaokružuje ukupnu vrednost.

Ako ga više skripti kopira i svaka ga malo izmeni, mogu nastati različiti rezultati.

Jedan razlog za view je da se složen upit:

```text
napiše jednom
    -> sačuva pod imenom u šemi
    -> ponovo koristi u čitanju i izveštavanju
```

Drugi problem je da svaka promena cene mora ostaviti trag.

Za to se koristi trigger.

---

## 2. Mentalni model view-a

**Pogled** (`view`) je imenovani SQL upit sačuvan u šemi baze.

```sql
CREATE VIEW ime_pogleda AS
SELECT ...;
```

Kada izvršimo:

```sql
SELECT *
FROM ime_pogleda;
```

SQLite ne čita unapred odvojene podatke iz view-a.

Izvršava sačuvan upit nad baznim tabelama i vraća trenutni rezultat.

Zato view:

- nije duplikat podataka;
- ne čuva svoj poseban skup fizičkih redova;
- može automatski prikazati nove redove iz baznih tabela;
- može sadržati složen JOIN ili agregaciju;
- može biti spor ako je upit sporo definisan.

View je zgodan sloj čitanja, ne zamena za indeksiranje i optimizaciju.

---

### 2.1 View i tabela

View se u mnogim upitima koristi kao tabela:

```sql
SELECT *
FROM v_order_totals;
```

Ipak, view nema isti životni ciklus kao fizička tabela.

| Pojam                         | Tabela      | View                                             |
| ----------------------------- | ----------- | ------------------------------------------------ |
| Čuva fizičke redove           | Obično da   | Ne, sačuva SELECT definiciju                     |
| Učestvuje u `INSERT`/`UPDATE` | Obično da   | Samo ako je updatable ili ima INSTEAD OF trigger |
| Mora imati ograničenja        | Da, po šemi | Ne drži ista ograničenja kao baza tabele         |
| Prikazuje trenutne podatke    | Da          | Izračunava iz baznih tabela pri čitanju          |
| Može imati indeks             | Da          | Obično ne kao fizička tabela                     |
| Može imati trigger            | Da          | SQLite može imati INSTEAD OF trigger             |

Ne treba pretpostaviti da je view materijalizacija.

Najjednostavniji view je pogled SELECT upita, a ne kopija.

---

## 3. Pogled za ukupne vrednosti porudžbina

Brightwater primer čuva ukupnu vrednost porudžbine:

```sql
CREATE VIEW v_order_totals AS
SELECT
    o.order_id,
    o.order_date,
    o.channel,
    o.status,
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS total
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY
    o.order_id,
    o.order_date,
    o.channel,
    o.status;
```

`JOIN` kombinuje porudžbine i stavke.

`SUM(...)` izračunava ukupnu vrednost.

`ROUND(..., 2)` kontrolira prikazanu preciznost.

`AS total` daje koloni čitljivo ime.

`GROUP BY` bira jednu stavku po porudžbini u izračunu.

Pogled ne računa porez, dostavu ili druge troškove osim ako ih upit izričito uključi.

---

### 3.1 Korišćenje pogleda

Nakon kreiranja, pogled se koristi kao izvor podataka:

```sql
SELECT
    channel,
    COUNT(*) AS orders,
    ROUND(AVG(total), 2) AS avg_order
FROM v_order_totals
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY channel;
```

Provereni rezultat u Brightwater radnoj kopiji je:

| channel | orders | avg_order |
| ------- | -----: | --------: |
| Online  |   1219 |    333.18 |
| Phone   |    152 |    325.27 |
| Store   |   1726 |    332.91 |

Ovi brojevi su iz trenutne Brightwater radne kopije.

Ako se podaci u `orders` ili `order_items` izmene, sledeći upit nad view-om ponovo izračunava rezultat.

---

### 3.2 Zašto je view korisniji od ponovljenog SQL-a

Pogled služi da:

- skripte koriste isti izračun;
- složeni JOIN i agregacija ne moraju da se ponavljaju;
- izveštajna logika bude odvojena od svake pojedinačne skripte;
- se objasni koja je jedinstvena definicija ukupne porudžbine;
- korisnici mogu videti samo potrebne kolone.

View nije magična optimizacija.

Ako je osnovni upit spor, pogled može ostati spor jer se upit ponovo izvršava.

Indeksi i `EXPLAIN QUERY PLAN` i dalje se moraju analizirati na baznim tabelama.

---

## 4. Pogled kupaca i broj porudžbina

Kupci i porudžbine povezani su preko stranog ključa:

```sql
CREATE VIEW v_customer_orders AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) AS orders
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name;
```

`LEFT JOIN` čuva kupce koji nemaju porudžbine.

`COUNT(o.order_id)` ne broji `NULL`, pa kupac bez porudžbina ima nulu.

Zatim se view filtrira:

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    orders
FROM v_customer_orders
WHERE orders >= 10
ORDER BY orders DESC, customer_id;
```

Provereno je da u Brightwater radnoj kopiji ima 36 kupaca sa 10 ili više porudžbina.

Primer prvih redova:

| customer_id | customer_name | orders |
| ----------: | ------------- | -----: |
|         157 | Emma Martinez |     14 |
|         334 | Chloe Hill    |     14 |
|         496 | James Wilson  |     14 |
|          43 | Evelyn Hall   |     13 |
|         358 | Leo Garcia    |     13 |
|         472 | Henry Thomas  |     13 |

To su primeri iz trenutne radne kopije.

Ako se podaci promene, sledeći upit nad view-om ponovo računa rezultat.

---

### 4.1 Zašto se u view-u koristi `LEFT JOIN`

Običan `INNER JOIN`:

```sql
FROM customers AS c
JOIN orders AS o
    ON o.customer_id = c.customer_id
```

ne prikazuje kupce bez porudžbine.

`LEFT JOIN` čuva kupce i omogućava da `COUNT(o.order_id)` da nulu.

View zato nije samo spisak imena i broja.

To je izričit izbor poslovnog pravila:

- da li se vide kupci bez porudžbine;
- da li se broje porudžbine određenog statusa;
- da li se koristi `COUNT(*)` ili `COUNT(kolona)`.

---

## 5. View nije kopija podataka

View čuva SQL upit u šemi.

Ako se podaci u `orders` ili `order_items` promene, sledeći upit nad view-om izračunava izmenjeni rezultat.

Primer:

```sql
UPDATE order_items
SET quantity = quantity + 1
WHERE order_id = 10500;
```

mogao bi promeniti vrednost koju view izračunava.

Novi `SELECT` nad view-om vidi izmenjene podatke.

`INSERT`, `UPDATE` i `DELETE` nad view-om nisu automatski isti kao nad tabelom.

---

### 5.1 Updatable view

Jednostavan view može biti updatable ako se SQL može preslikati na baznu tabelu:

```sql
CREATE VIEW v_active_products AS
SELECT product_id, product_name, unit_price
FROM products
WHERE discontinued = 0;
```

View ima jednostavnu mapu na `products`.

View sa:

- `GROUP BY`;
- `SUM`;
- `COUNT`;
- `JOIN`;
- `DISTINCT`;
- podupitima;

obično nije direktno updatable.

Za takve view-ove može se koristiti `INSTEAD OF` trigger koji pretvara pokušaj izmene u promenu jedne ili više baznih tabela.

---

## 6. Mentalni model trigera

**Trigger** je SQL kod koji se automatski pokreće kada se dogodi DML događaj nad tabelom.

Najčešći događaji su:

```text
INSERT
UPDATE
DELETE
```

Primer:

```sql
AFTER UPDATE OF unit_price ON products
```

znači:

```text
posle UPDATE izjave koja menja unit_price
    -> pokreni SQL u triggeru
```

Trigger nije:

- ručni poziv iz aplikacije;
- view;
- Python funkcija;
- zamena za validaciju API-ja.

To je automatizovana SQL logika u šemi.

---

### 6.1 Kada se koristi trigger

Trigger je pogodan za:

- audit log;
- automatsko ažuriranje tabele u istoj bazi;
- logovanje brisanja;
- `INSTEAD OF` ponašanje nad view-om;
- pravila koja moraju ostati aktivna i posle različitih klijenata.

Ne treba postaviti svu poslovnu logiku u trigger.

Trigger može biti i komplikovan i teško otklonjiv.

---

## 7. `OLD` i `NEW`

SQLite trigger može pristupiti redu pre i posle promene.

| Događaj  | Dostupno          |
| -------- | ----------------- |
| `INSERT` | `NEW.*`           |
| `UPDATE` | `OLD.*` i `NEW.*` |
| `DELETE` | `OLD.*`           |

Primer:

```sql
OLD.unit_price
NEW.unit_price
```

`OLD.unit_price` je cena pre promene.

`NEW.unit_price` je cena posle promene.

Kod `DELETE` nema `NEW` reda.

Kod `INSERT` nema `OLD` reda.

---

### 7.1 `OLD` i `NEW` nisu Python varijable

`OLD` i `NEW` su pseudo-imena u SQLite triggeru.

Ne koriste se van tela triggera.

SQLAlchemy ne generiše `OLD` i `NEW`; trigger ih mora obraditi u SQL-u.

---

## 8. Sintaksa `CREATE TRIGGER`

Osnovna sintaksa je:

```sql
CREATE TRIGGER ime_triggera
BEFORE | AFTER INSERT | UPDATE | DELETE
[OF kolone]
ON tabela
[WHEN uslov]
BEGIN
    SQL izjava;
    [SQL izjava;]
END;
```

Za cenu proizvoda:

```sql
CREATE TABLE price_log (
    product_id INTEGER,
    old_price REAL,
    new_price REAL,
    changed_at TEXT
);
```

Zatim:

```sql
CREATE TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON products
WHEN OLD.unit_price IS NOT NEW.unit_price
BEGIN
    INSERT INTO price_log (
        product_id,
        old_price,
        new_price,
        changed_at
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price,
        datetime('now')
    );
END;
```

Ovaj trigger:

- se pokreće posle UPDATE-a;
- prati samo kolonu `unit_price`;
- ne dodaje red ako cena nije stvarno promenjena;
- čuva staru i novu cenu;
- dodaje vreme u log.

`WHEN OLD.unit_price IS NOT NEW.unit_price` je korisniji od običnog `<>` kada se razmatraju `NULL` vrednosti. SQLite `IS NOT` može proveriti razliku i za `NULL` u triggeru.

---

### 8.1 Zašto se koristi `AFTER UPDATE`

`AFTER` znači da se red najpre promeni u tabeli, pa se trigger logika izvrši posle.

`BEFORE` omogućava proveru pre prihvatanja promene.

`INSTEAD OF` se koristi za view umesto direktne promene view-a.

Za audit log staroj i novoj ceni:

```text
AFTER UPDATE
```

je prirodan.

---

### 8.2 Ako nema `WHEN`

Bez `WHEN`:

```sql
CREATE TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON products
BEGIN
    ...
END;
```

trigger se pokreće svaki put kada je `unit_price` naveden u `UPDATE`, čak i ako je vrednost ista.

To može napraviti mnogo nepotrebnih logova.

Sa `WHEN OLD.unit_price IS NOT NEW.unit_price` se loguje stvarna promena.

---

## 9. Test triggera u memoriji

Napravi privremene tabele:

```sql
CREATE TEMP TABLE trigger_products (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL
);

CREATE TEMP TABLE price_log (
    product_id INTEGER,
    old_price REAL,
    new_price REAL,
    changed_at TEXT
);
```

Napravi trigger:

```sql
CREATE TEMP TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON trigger_products
WHEN OLD.unit_price IS NOT NEW.unit_price
BEGIN
    INSERT INTO price_log (
        product_id,
        old_price,
        new_price,
        changed_at
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price,
        datetime('now')
    );
END;
```

Dodaj proizvod:

```sql
INSERT INTO trigger_products (product_id, unit_price)
VALUES (1, 39.99);
```

Promeni cenu:

```sql
UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;
```

Pogledaj log:

```sql
SELECT *
FROM price_log;
```

Očekivani obrazac:

```text
product_id = 1
old_price = 39.99
new_price = 42.99
changed_at = trenutni SQLite datum i vreme
```

Posle istog upita iste cene:

```sql
UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;
```

trigger ne dodaje drugi red jer je `42.99 IS NOT 42.99` netačno.

---

### 9.1 Šta se desi ako nema `WHERE`

Ako izostaviš `WHERE`:

```sql
UPDATE trigger_products
SET unit_price = 42.99;
```

svaki proizvod može biti promenjen i trigger za svaki red može dodati log.

Trigger je row-level: pokreće se po svakom pogođenom redu.

---

## 10. `INSTEAD OF` trigger za view

Ako pogled nije direktno updatable, može se napraviti:

```sql
CREATE TRIGGER trg_view_update
INSTEAD OF UPDATE ON v_order_totals
BEGIN
    -- ručno ažuriraj odgovarajuće bazne tabele
END;
```

`INSTEAD OF` se koristi za view.

Kada aplikacija pokuša:

```sql
UPDATE v_order_totals
SET total = ...
WHERE order_id = ...;
```

SQLite ne radi direktni agregatni update nad view-om.

Umesto toga poziva trigger i trigger može proveriti koje bazne tabele treba izmeniti.

Za view koji je direktno updatable:

- nije obavezan `INSTEAD OF` trigger;
- agregatni view obično nije direktno updatable;
- logika mora mapirati red view-a na bazne tabele.

---

## 11. View i SQLAlchemy 2.0

SQLAlchemy ne mora da mapira view u svaku ORM klasu.

View se može čitati pomoću `text()`:

```python
session.execute(
    text(
        """
        SELECT channel, COUNT(*) AS orders
        FROM v_order_totals
        WHERE status = :status
        GROUP BY channel
        """
    ),
    {"status": "Delivered"},
)
```

`:status` je vezani parametar.

SQLAlchemy Core može reflektovati view kao `Table` ako SQLite pruža dovoljno metadata:

```python
from sqlalchemy import MetaData, Table

metadata = MetaData()
order_totals_view = Table(
    "v_order_totals",
    metadata,
    autoload_with=engine,
)
```

View se obično tretira kao read-only izvor za ORM.

Ne treba pretpostaviti da `session.add(ViewObject())` može izmeniti bazne tabele.

---

### 11.1 SQLAlchemy i trigger

Trigger je DDL i može se napraviti kroz:

```python
with engine.begin() as connection:
    connection.exec_driver_sql(
        """
        CREATE TRIGGER trg_price_log
        AFTER UPDATE OF unit_price ON products
        WHEN OLD.unit_price IS NOT NEW.unit_price
        BEGIN
            INSERT INTO price_log (
                product_id,
                old_price,
                new_price,
                changed_at
            )
            VALUES (
                OLD.product_id,
                OLD.unit_price,
                NEW.unit_price,
                datetime('now')
            );
        END;
        """
    )
```

Posle toga ORM update može izvesti trigger:

```python
with Session(engine) as session:
    product = session.get(Product, 1)
    if product is not None:
        product.unit_price = 42.99
        session.commit()
```

SQLAlchemy ne mora imati posebnu Python funkciju koja dodaje log.

Trigger to radi u bazi kada SQLAlchemy flush-uje `UPDATE`.

---

### 11.2 Zašto trigger radi na više načina upisa

Ako se cena menja:

- kroz ORM;
- kroz SQLAlchemy Core upit;
- preko SQLTools-a;
- preko `sqlite3`;

trigger na tabeli može reagovati u svakoj transakciji koja je usklađena sa šemom i trigerom.

Python logiranje u jednoj ruti se ne primenjuje na druge klijente.

Trigger isto mora da se održava i testira.

Ako se tabela migrira ili ime kolone promeni, trigger može postati nekompatibilan i mora se ponovo kreirati.

---

## 12. PostgreSQL razlike

View i trigger postoje u oba sistema, ali sintaksa i tip poziva nisu isti.

| Pojam                | SQLite                                       | PostgreSQL                                       |
| -------------------- | -------------------------------------------- | ------------------------------------------------ |
| Normal view          | sačuvan SELECT                               | sačuvan SELECT                                   |
| Materijalizovan view | nema isti PostgreSQL materialized view model | `CREATE MATERIALIZED VIEW` čuva rezultat         |
| Updatable view       | jednostavan view ponekad može biti updatable | pravila i triggeri mogu kontrolisati izmene      |
| `INSTEAD OF`         | koristi se za view                           | koristi se sa trigger funkcijom                  |
| Trigger logika       | SQL izraz u `BEGIN ... END`                  | trigger poziva funkciju, na primer PL/pgSQL      |
| OLD/NEW              | pseudo-redovi u triggeru                     | `OLD` i `NEW` u trigger funkciji                 |
| Automatska cena      | može biti SQLite trigger                     | može biti PostgreSQL trigger i generisana kolona |

PostgreSQL primer view-a može biti isti SQL:

```sql
CREATE VIEW v_order_totals AS
SELECT
    o.order_id,
    SUM(
        oi.quantity
        * oi.unit_price
        * (1 - oi.discount)
    ) AS total
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY o.order_id;
```

PostgreSQL trigger u opštem obliku je:

```sql
CREATE OR REPLACE FUNCTION log_price_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO price_log (
        product_id,
        old_price,
        new_price
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price
    );
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON products
FOR EACH ROW
EXECUTE FUNCTION log_price_change();
```

Ne pokušavaj doslovno preneti PostgreSQL `$` telo u SQLite.

SQLite i PostgreSQL imaju različite trigger API-je i jezike.

---

## 13. Vežbe

Sve SQL i SQLAlchemy primerе pokreni u memorijskoj ili odvojenoј probnoj bazi.

---

### 13.1 Pogled `v_order_totals`

Napravi view nad probnim ili Brightwater podacima:

```sql
CREATE TEMP VIEW v_order_totals AS
SELECT
    o.order_id,
    o.order_date,
    o.channel,
    o.status,
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS total
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY
    o.order_id,
    o.order_date,
    o.channel,
    o.status;
```

Zatim izračunaj prosečan iznos za isporučene porudžbine:

```sql
SELECT
    channel,
    COUNT(*) AS orders,
    ROUND(AVG(total), 2) AS avg_order
FROM v_order_totals
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY channel;
```

Proveri da očekivani Brightwater rezultat prati:

| channel | orders | avg_order |
| ------- | -----: | --------: |
| Online  |   1219 |    333.18 |
| Phone   |    152 |    325.27 |
| Store   |   1726 |    332.91 |

Ove vrednosti su trenutni rezultat radne kopije.

---

### 13.2 Pogled `v_customer_orders`

Napravi:

```sql
CREATE TEMP VIEW v_customer_orders AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) AS orders
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name;
```

Zatim:

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    orders
FROM v_customer_orders
WHERE orders >= 10
ORDER BY orders DESC, customer_id;
```

Očekivani broj kupaca sa najmanje 10 porudžbina u trenutnoj Brightwater radnoj kopiji je 36.

---

### 13.3 Trigger za promenu cene

Napravi probne tabele:

```sql
CREATE TEMP TABLE trigger_products (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL
);

CREATE TEMP TABLE price_log (
    product_id INTEGER,
    old_price REAL,
    new_price REAL,
    changed_at TEXT
);
```

Napravi trigger sa `WHEN`:

```sql
CREATE TEMP TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON trigger_products
WHEN OLD.unit_price IS NOT NEW.unit_price
BEGIN
    INSERT INTO price_log (
        product_id,
        old_price,
        new_price,
        changed_at
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price,
        datetime('now')
    );
END;
```

Unesi i promeni cenu:

```sql
INSERT INTO trigger_products (product_id, unit_price)
VALUES (1, 39.99);

UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;

UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;

SELECT *
FROM price_log;
```

Prva promena treba da napravi jedan log.

Drugi update iste cene ne treba da napravi drugi log zahvaljujući `WHEN`.

---

### 13.4 SQLAlchemy vežba

SQLAlchemy zadatak treba da:

1. napravi memory engine i probne Customer/Order/OrderItem/PriceLog/Product modele;
2. unese dva kupca i tri porudžbine;
3. napravi view `v_order_totals`;
4. napravi view `v_customer_orders`;
5. izvrši SELECT nad oba view-a;
6. napravi trigger za cenu;
7. promeni cenu jednog proizvoda;
8. ponovi istu cenu i proveri da se trigger ne ponovi zbog `WHEN`;
9. ispiše log.

Rešenja:

- [SQL vežba za lekciju 07](../playground/sql/10_building_and_changing_data_UPDATED/07_views_and_triggers.sql)
- [SQLAlchemy vežba za lekciju 07](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py)

---

## 14. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta view čuva u šemi?
2. Zašto view nije kopija podataka?
3. Kada view ostaje automatski aktuelan?
4. Zašto grupisani view obično nije direktno updatable?
5. Kada se koristi `INSTEAD OF` trigger na view-u?
6. Koja je razlika između `OLD` i `NEW` u triggeru?
7. Kada trigger sa `AFTER UPDATE OF unit_price` radi?
8. Zašto se koristi `WHEN OLD.unit_price IS NOT NEW.unit_price`?
9. Kako SQLAlchemy pristupa view-u i triggeru?
10. Kako se PostgreSQL trigger i normal view razlikuju od SQLite trigera i view-a?

---

---

---
