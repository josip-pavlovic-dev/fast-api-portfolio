# 06 — `CASE`: uslovna logika u upitu

## Cilj lekcije

Tim za prodaju želi da svakom proizvodu dodeli oznaku prema ceni: `Premium`, `Mid-range` ili `Budget`. Zatim želi jednostavniji prikaz statusa porudžbina.

U ovoj lekciji učimo:

- kako `CASE` izražava logiku „ako — onda — inače“ u SQL upitu;
- razliku između pretraživanog i jednostavnog oblika `CASE`;
- zašto je redosled uslova važan kada se preklapaju;
- kako `CASE` postupa sa `NULL` vrednostima;
- kako klasifikovati prodavnice i povezati sve sa **SQLAlchemy 2.0**.

Lekcija prati [transkript](../transcripts/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query_transcript.txt), [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/10_case.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz proveru rezultata i dodatna objašnjenja.

Prethodna lekcija: [ORDER BY, LIMIT, OFFSET i DISTINCT](./05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md). Sledeća lekcija: [Tekstualne i numeričke funkcije](./07_text_and_number_functions.md).

---

## 1. Priprema baze

U WSL terminalu VS Code-a, iz korena repozitorijuma:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim u SQLite CLI promptu:

```text
.databases
.mode table
.nullvalue [NULL]
```

Primeri samo čitaju podatke. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati ispod odnose se na proverenu, početnu Brightwater kopiju; mogu se promeniti ako se kopija kasnije namerno izmeni.

---

## 2. Šta je `CASE`?

`CASE` je SQL **izraz** koji bira jednu vrednost na osnovu uslova. Izraz možeš prikazati kao kolonu rezultata, a možeš ga koristiti i u drugim delovima upita gde su izrazi dozvoljeni.

Osnovni oblik sa uslovima:

```sql
CASE
    WHEN uslov_1 THEN vrednost_1
    WHEN uslov_2 THEN vrednost_2
    ELSE podrazumevana_vrednost
END
```

Ovo je šablon, ne samostalni upit: `uslov_1` i ostala imena predstavljaju mesta za stvarne izraze.

SQLite proverava `WHEN` grane redom. Vraća vrednost iz grane prvog uslova koji je `TRUE`; kasnije grane se ne proveravaju. Ako nijedan uslov nije `TRUE`, vraća se `ELSE`. Ako `ELSE` nije naveden i nijedna grana ne odgovara, rezultat je `NULL`.

`CASE` nije Python `if` blok: u ovom primeru on za svaki red izračunava **vrednost izraza**. `AS` daje naziv koloni rezultata; ne stvara novu kolonu u tabeli.

---

## 3. Klasifikacija proizvoda po ceni

Pravila iz kursa:

| Cena              | Oznaka      |
| ----------------- | ----------- |
| `>= 150`          | `Premium`   |
| `>= 50` i `< 150` | `Mid-range` |
| `< 50`            | `Budget`    |

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 150 THEN 'Premium'
        WHEN unit_price >= 50 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_band
FROM products
ORDER BY unit_price DESC, product_id ASC;
```

U početnoj kopiji upit prikazuje svih **60 proizvoda**: 10 `Premium`, 18 `Mid-range` i 32 `Budget`. Sortiranje po ID-u kao drugom kriterijumu određuje redosled proizvoda sa jednakom cenom.

Najskuplji proizvod, `Teak Dining Table 6 Seat`, ima cenu **899.0** i oznaku `Premium`. Transkript beleži `8.99`, ali proverena vrednost u bazi je `899.0`, kao i u prethodnoj lekciji.

Zašto nije potrebno pisati `unit_price < 150` u drugoj grani? Do nje stižemo tek ako prva grana `unit_price >= 150` nije bila tačna. Za poznatu cenu to znači da je manja od 150.

### Proveri granične vrednosti

U trenutnoj tabeli nema proizvoda čija je cena tačno `50` ili `150`, pa primer samo nad tabelom ne dokazuje ponašanje baš na granicama. Možemo ih proveriti bez menjanja baze:

```sql
WITH primeri(cena) AS (
    VALUES (49.99), (50), (149.99), (150), (NULL)
)
SELECT
    cena,
    CASE
        WHEN cena IS NULL THEN 'Nepoznato'
        WHEN cena >= 150 THEN 'Premium'
        WHEN cena >= 50 THEN 'Mid-range'
        ELSE 'Budget'
    END AS grupa
FROM primeri
ORDER BY cena ASC NULLS LAST;
```

Rezultati redom: `49.99 → Budget`, `50 → Mid-range`, `149.99 → Mid-range`, `150 → Premium`, `NULL → Nepoznato`. `WITH ... VALUES` ovde pravi privremeni skup vrednosti **samo za upit**, ne kreira niti menja tabelu. `NULLS LAST` zahteva SQLite 3.30.0 ili noviji.

U stvarnoj Brightwater šemi `products.unit_price` je `NOT NULL`, pa primer sa `NULL` ilustruje situaciju u nekoj drugoj koloni ili bazi.

---

## 4. Namerno pogrešan redosled uslova

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 50 THEN 'Mid-range'
        WHEN unit_price >= 150 THEN 'Premium'
        ELSE 'Budget'
    END AS price_band
FROM products
ORDER BY unit_price DESC, product_id ASC;
```

Cenu `899` zadovoljavaju **oba** uslova, ali prvi uslov `>= 50` već daje `TRUE`, pa je rezultat pogrešno `Mid-range`. Druga grana za `Premium` u ovakvom rasporedu neće biti izabrana: sve cene koje zadovolje `>= 150` već su zadovoljile `>= 50`.

U ovom primeru ispravljamo redosled tako što proveravamo `>= 150` pre `>= 50`. Opštije pravilo nije „uvek prvo najspecifičniji uslov“ bez razmišljanja: napiši uslove u redosledu **poslovnog prioriteta** kada se preklapaju. Ako su uslovi međusobno isključivi, njihov redosled za izbor grane nema isti značaj.

Druga mogućnost je da raspone napišeš eksplicitno, na primer drugi uslov kao `unit_price >= 50 AND unit_price < 150`. I dalje treba proveriti granice i mogući `NULL`.

---

## 5. Jednostavan `CASE`: poređenje jedne vrednosti

Kada istu kolonu porediš sa više konkretnih vrednosti, možeš koristiti kraći oblik:

```sql
SELECT
    order_id,
    order_date,
    status,
    CASE status
        WHEN 'Delivered' THEN 'Done'
        WHEN 'Cancelled' THEN 'Problem'
        WHEN 'Returned' THEN 'Problem'
        ELSE 'In progress'
    END AS stage
FROM orders
WHERE order_date >= '2026-10-25'
ORDER BY order_date, order_id;
```

U početnoj kopiji prikazana je **31 porudžbina**, sa datumima od `2026-10-25` do `2026-10-31`. Filter nema gornju granicu: ako se kasnije dodaju noviji datumi, obuhvatiće i njih. `order_date` je u ovoj bazi dosledan tekstualni zapis `YYYY-MM-DD`.

`CASE status` poredi vrednost `status` sa svakom vrednošću posle `WHEN`:

| `status`    | `stage`       |
| ----------- | ------------- |
| `Delivered` | `Done`        |
| `Cancelled` | `Problem`     |
| `Returned`  | `Problem`     |
| sve ostalo  | `In progress` |

Važno: ovaj konkretni `ELSE` označava kao `In progress` i `Processing` i `Shipped`, ali i **svaki novi, nepoznati status**. To je pojednostavljenje kursa, ne univerzalna istina. Ako novi status treba posebno proveriti, umesto toga možeš izričito mapirati očekivane vrednosti i za `ELSE` koristiti, na primer, `'Unknown status'`.

Vrednosti se moraju poklapati prema pravilima poređenja i kolaciji koja važi za izraz. Ovde je stvarna vrednost u bazi `'Cancelled'`, sa dva slova `l`.

### Ista logika u pretraživanom obliku

```sql
SELECT
    order_id,
    status,
    CASE
        WHEN status = 'Delivered' THEN 'Done'
        WHEN status IN ('Cancelled', 'Returned') THEN 'Problem'
        ELSE 'In progress'
    END AS stage
FROM orders
WHERE order_date >= '2026-10-25'
ORDER BY order_date, order_id;
```

Pretraživani oblik je praktičan i kada uslovi koriste različite kolone, raspone, `AND`, `OR` ili `IS NULL`. Jednostavni oblik je pogodan za poređenje iste vrednosti sa pojedinačnim vrednostima.

---

## 6. `CASE` i `NULL`

Uslov u `WHEN` grani mora biti `TRUE` da bi se grana izabrala. Ako je `FALSE` ili `UNKNOWN`, prelazi se na sledeći uslov. Na primer, `NULL >= 12000` daje `UNKNOWN`, pa ne bira tu granu.

Ako ne proveriš `NULL`, `ELSE` ga može nenamerno smestiti u pogrešnu kategoriju. U vežbi sa površinom prodavnice to bi značilo da se nepoznata površina prikaže kao `Small`.

Za proveru odsustva koristi `IS NULL`:

```sql
SELECT
    CASE NULL
        WHEN NULL THEN 'pronađen NULL'
        ELSE 'nema poklapanja'
    END AS jednostavan_case,
    CASE
        WHEN NULL IS NULL THEN 'pronađen NULL'
        ELSE 'nema poklapanja'
    END AS pretrazivani_case;
```

Prva vrednost je `'nema poklapanja'`, a druga `'pronađen NULL'`. `CASE vrednost WHEN NULL` ne zamenjuje `IS NULL`: jednostavni oblik koristi pravila poređenja sa `NULL`, pa takva grana ne nalazi `NULL`.

### Šta ako izostavimo `ELSE`?

```sql
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft >= 12000 THEN 'Large'
    END AS samo_velike
FROM stores
ORDER BY store_id;
```

Prodavnice koje ne zadovoljavaju uslov, uključujući one sa `NULL` površinom, dobijaju `NULL` kao rezultat izraza. To može biti namerno; koristi `ELSE` kad je potreban drugačiji rezultat. Imaj na umu i da izabrana `THEN` grana sama može vratiti `NULL`.

---

## 7. Vežba iz kursa: veličina prodavnica

Pravila:

1. nedostaje `sq_ft` → `Unknown`;
2. `sq_ft >= 12000` → `Large`;
3. `sq_ft >= 10000` → `Medium`;
4. manja poznata površina → `Small`.

Pokušaj najpre samostalno, pa uporedi sa rešenjem iz kursa:

```sql
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft IS NULL THEN 'Unknown'
        WHEN sq_ft >= 12000 THEN 'Large'
        WHEN sq_ft >= 10000 THEN 'Medium'
        ELSE 'Small'
    END AS size_band
FROM stores
ORDER BY store_id;
```

| Prodavnica           | Površina u kvadratnim stopama | Oznaka  |
| -------------------- | ----------------------------: | ------- |
| Brightwater Austin   |                         12000 | Large   |
| Brightwater Denver   |                         10500 | Medium  |
| Brightwater Boston   |                          9800 | Small   |
| Brightwater Portland |                         11200 | Medium  |
| Brightwater Atlanta  |                         13500 | Large   |
| Brightwater Chicago  |                        `NULL` | Unknown |

`12000` pripada kategoriji `Large` jer `>=` uključuje granicu. `NULL` grana je važna; u ovoj konkretnoj konstrukciji mogla bi stajati i posle numeričkih `WHEN` grana, pre `ELSE`, pošto `NULL` ne zadovoljava numeričke uslove. Provera na početku jasno naglašava poslovno pravilo.

---

## 8. `CASE` i agregatne funkcije

`CASE` može izdvojiti vrednosti koje želimo da prebrojimo:

```sql
SELECT
    COUNT(*) AS svi_proizvodi,
    COUNT(CASE WHEN unit_price >= 150 THEN 1 END) AS premium,
    COUNT(CASE WHEN unit_price >= 150 THEN 1 ELSE 0 END) AS pogresno_brojanje
FROM products;
```

Rezultat je `60`, `10`, `60`. Prvi uslovni `COUNT` broji `1` za premium proizvode; ostali daju `NULL` jer nema `ELSE`, a `COUNT(izraz)` preskače `NULL`. U trećoj koloni su i `1` i `0` nenull vrednosti, pa se broje **svi** proizvodi.

Za ovaj zadatak možeš koristiti i `SUM(CASE WHEN ... THEN 1 ELSE 0 END)`, ali obrati pažnju na praznu tabelu: u SQLite-u `SUM` bez ulaznih redova vraća `NULL`, dok `COUNT` vraća `0`.

---

## 9. Još važnih napomena

- **Rezultat nije promena podataka:** `CASE` u `SELECT` upitu samo izračunava prikaz. Ne ažurira cenu, status ni površinu u bazi.
- **Redosled redova:** redosled `WHEN` grana nije isto što i `ORDER BY`. Prvi bira vrednost izraza, drugi određuje redosled redova rezultata.
- **Tipovi:** SQLite može vratiti različite klase skladištenja za različite izabrane grane. Za jasniji ugovor prema aplikaciji obično je bolje vraćati dosledne tipove; drugi DBMS-ovi mogu zahtevati kompatibilne tipove grana.
- **Kolona i alias:** `AS price_band` je naziv izračunate kolone u rezultatu. Ako ti izračunata vrednost treba na više mesta, podupit ili CTE može učiniti upit preglednijim.
- **Poređenje novčanih iznosa:** Brightwater koristi `REAL` za `unit_price`. Binarni brojevi sa pokretnim zarezom ne predstavljaju svaku decimalnu vrednost tačno; za stvarne finansijske sisteme treba pažljivo izabrati reprezentaciju i pravila zaokruživanja, uzimajući u obzir DBMS.

---

## 10. Provera razumevanja

1. **Da li `CASE` menja originalnu tabelu u ovim primerima?** Ne, samo izračunava vrednost u rezultatu `SELECT` upita.
2. **Šta ako dva `WHEN` uslova istovremeno važe?** Bira se prvi koji je `TRUE`.
3. **Gde pripada cena tačno `150`?** U `Premium`, jer `>= 150` uključuje granicu.
4. **Zašto je `>= 50` pre `>= 150` pogrešno za ova pravila?** Veći opseg prvi zahvati sve cene koje bi inače bile `Premium`.
5. **Šta vraća `CASE` bez `ELSE` kada nijedan uslov nije tačan?** `NULL`.
6. **Zašto `CASE sq_ft WHEN NULL` ne pronalazi nedostajuću površinu?** Poređenje sa `NULL` nije tačno; koristi pretraživani oblik sa `sq_ft IS NULL`.
7. **Zašto `COUNT(CASE WHEN uslov THEN 1 ELSE 0 END)` broji i redove koji ne zadovoljavaju uslov?** I `1` i `0` su vrednosti koje nisu `NULL`.

Za vežbu samostalno prikaži prodavnice sa samo dve oznake: `Known` za unetu površinu i `Unknown` za `NULL`. Zatim osmisli statusni `CASE` koji izričito razdvaja `Shipped` od `Processing`, a za neprepoznat status vraća `Unknown status`.

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [06_CASE_if_then_logic_in_a_query.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Dodaj granu u `case()` izrazu i proveri šta se ispisuje za ostale statusne vrednosti putem `else_`.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### Pretraživani `CASE`

U Python promptu:

```python
from sqlalchemy import case, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, Product, Store

price_band = case(
    (Product.unit_price >= 150, "Premium"),
    (Product.unit_price >= 50, "Mid-range"),
    else_="Budget",
).label("price_band")

products_query = (
    select(Product.product_id, Product.product_name, Product.unit_price, price_band)
    .order_by(Product.unit_price.desc(), Product.product_id.asc())
)

with SessionLocal() as session:
    products = session.execute(products_query).all()
    print("Broj proizvoda:", len(products))
    print("Najskuplji:", products[0])
```

Svaki par `(uslov, rezultat)` predstavlja jednu `WHEN ... THEN ...` granu; redosled ima isto značenje kao u SQL-u. `else_` odgovara `ELSE`, a `.label(...)` odgovara aliasu. Na početnoj kopiji rezultat sadrži 60 redova; prvi proizvod ima cenu `899.0` i oznaku `Premium`.

### Jednostavan `CASE` i obrada `NULL`

U istom Python promptu:

```python
stage = case(
    {
        "Delivered": "Done",
        "Cancelled": "Problem",
        "Returned": "Problem",
    },
    value=Order.status,
    else_="In progress",
).label("stage")

size_band = case(
    (Store.sq_ft.is_(None), "Unknown"),
    (Store.sq_ft >= 12000, "Large"),
    (Store.sq_ft >= 10000, "Medium"),
    else_="Small",
).label("size_band")

orders_query = (
    select(Order.order_id, Order.status, stage)
    .where(Order.order_date >= "2026-10-25")
    .order_by(Order.order_date, Order.order_id)
)
stores_query = select(Store.store_name, Store.sq_ft, size_band).order_by(Store.store_id)

with SessionLocal() as session:
    orders = session.execute(orders_query).all()
    stores = session.execute(stores_query).all()
    print("Porudžbina:", len(orders))
    for store in stores:
        print(store)
```

`value=Order.status` gradi jednostavan `CASE`, a rečnik zadaje parove vrednosti i rezultata. `Store.sq_ft.is_(None)` gradi SQL `IS NULL`; nemoj koristiti Python `is None` kao SQL uslov.

Na početnoj kopiji ima 31 porudžbina u izabranom periodu, a Chicago ima `None` kao izvornu površinu i `Unknown` kao oznaku. SQLAlchemy gradi SQL i prosleđuje vrednosti kao parametre; SQLite i dalje određuje ponašanje izraza. Kada završiš, izađi iz Python prompta sa `exit()`.
