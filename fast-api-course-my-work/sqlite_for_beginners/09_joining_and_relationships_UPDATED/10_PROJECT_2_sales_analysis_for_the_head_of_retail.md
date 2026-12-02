# 10 — Project 2: analiza prodaje za direktora maloprodaje

## Projektni zadatak

Daniel Reyes, direktor maloprodaje Brightwater-a, priprema godišnji plan. Traži:

1. mesečni prihod i broj porudžbina od januara 2025;
2. prihod po kategoriji proizvoda;
3. broj porudžbina i procenat udela svakog kanala;
4. prihod po prodavnici i godini, pomoću CTE-ja;
5. kratku poruku sa glavnim nalazima.

Ovo je završna lekcija oblasti 09. Primeri su provereni read-only nad `playground/databases/brightwater_practice.db`.

Prethodna lekcija: [`UNION`, `INTERSECT` i `EXCEPT`](./09_UNION_INTERSECT_AND_EXCEPT.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail_transcript.txt) i [projektnom brief-u](<../07_course_updates_intro/SQLite_course_lesson_files/3 Projects and capstone/Project_2_brief.txt>). Kursna rešenja su u [SQL primeru 23](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/23_project2.sql>) i u delu za prihod po prodavnici i godini u [odgovorima na vežbe](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>). Rešeni primeri ove lekcije su u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.sql).

---

## 1. Definiši metriku pre pisanja upita

Prema dogovoru iz projektnog brief-a:

- **Prihod** po stavci je `quantity × unit_price × (1 − discount)`.
- Otkazane porudžbine (`Cancelled`) nisu prihod.
- Vraćene porudžbine (`Returned`) se i dalje računaju u prihod u ovom izveštaju; povraćaj novca obrađuje se odvojeno.
- Mesečni izveštaj počinje od `2025-01-01`.

- Udeo kanala meri broj svih porudžbina u svakom kanalu prema broju svih porudžbina. Brief ne traži da se otkazane porudžbine uklone iz ovog broja.

Zato ne treba koristiti isti filter bez razmišljanja u svim delovima izveštaja: prihod izostavlja `Cancelled`, dok je udeo kanala zasnovan na svim redovima `orders`.

Podaci koriste datume u tekstualnom ISO obliku (`YYYY-MM-DD`). SQLite `strftime('%Y-%m', order_date)` može da izdvoji mesec iz tog oblika. Proveri format i opseg datuma kada upit preneseš na drugu bazu; neispravan ili `NULL` datum može dati `NULL` grupni ključ.

---

## 2. Mesečni prihod i broj porudžbina

```sql
SELECT
    strftime('%Y-%m', o.order_date) AS month,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    COUNT(DISTINCT o.order_id) AS order_count
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= '2025-01-01'
GROUP BY strftime('%Y-%m', o.order_date)
ORDER BY month;
```

---

### Zašto je `COUNT(DISTINCT o.order_id)` važan?

Jedna porudžbina može imati više redova u `order_items`. Posle JOIN-a isti `order_id` se pojavljuje po jednom za svaku stavku, zato bi `COUNT(*)` brojao **stavke porudžbine**, a ne porudžbine. `COUNT(DISTINCT o.order_id)` broji svaki ID jednom, dok `SUM(...)` namerno sabira prihod svih redova stavki.

U proveravanoj kopiji nema porudžbina bez stavki, pa `JOIN` ne izostavlja nijednu postojeću porudžbinu. U drugoj bazi, ako takvi redovi postoje i treba ih uključiti u broj porudžbina, razmotri `LEFT JOIN`; prihod za porudžbinu bez stavki bi i dalje bio `NULL`/bez iznosa i zahtevao bi jasno poslovno pravilo.

---

### Rezultati i period

Upit vraća 22 meseca — od januara 2025. do oktobra 2026. Poslednji datum porudžbine u ovoj kopiji je `2026-10-31`, pa je 2026. nepotpuna godina.

| Period              |    Prihod |
| ------------------- | --------: |
| 2025, puna godina   | 626570.54 |
| januar–oktobar 2026 | 442467.68 |

Najveći meseci u proveravanoj kopiji su:

| Mesec   |   Prihod | Porudžbine |
| ------- | -------: | ---------: |
| 2025-12 | 77564.27 |        228 |
| 2025-11 | 75111.06 |        229 |
| 2025-05 | 67876.03 |        181 |

Brief prikazuje godišnje iznose približno zaokružene na cele dolare (`626570` i `442468`). Tačan rezultat agregacije u ovoj bazi je `626570.54` i `442467.68`; prikaži broj decimala primereno publici, ali nemoj menjati izračun kako bi se uklopio u približan primer.

`ROUND(..., 2)` služi prikazu dve decimale; SQLite-ov tip `REAL` i dalje koristi binarnu pokretnu zareznu aritmetiku, a ne tačnu decimalnu valutu. Za finansijsko knjigovodstvo produkcionog sistema koristi dogovoreni decimalni model (često celi najmanji novčani iznosi) i precizno definisano pravilo zaokruživanja.

**Važna ispravka u odnosu na kursni SQL primer:** brief traži mesece od januara 2025, a dostavljeni primer ne sadrži eksplicitan uslov za datum. Trenutna radna kopija počinje `2025-01-01`, zato primer slučajno vraća očekivani period; upit u ovoj lekciji dodaje `o.order_date >= '2025-01-01'` da bi zahtev ostao tačan i ako se podaci prošire unazad.

---

## 3. Prihod po kategoriji proizvoda

```sql
SELECT
    c.category_id,
    c.category_name,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue
FROM order_items AS oi
JOIN products AS p
    ON p.product_id = oi.product_id
JOIN categories AS c
    ON c.category_id = p.category_id
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY revenue DESC, c.category_id;
```

Svaka stavka porudžbine se povezuje sa svojim proizvodom, kategorijom i porudžbinom. Filtriranje `Cancelled` porudžbina pre grupisanja uklanja njihove stavke iz prihoda. Vraćene stavke ostaju uključene jer tako definiše projekat.

Kategorije grupišemo po ID-ju i nazivu, ne samo po nazivu: ID je ključ kategorije i sprečava spajanje različitih kategorija ako bi imale isto ime. U ovoj kopiji najviše prihoda ostvaruje:

| Kategorija       |    Prihod |
| ---------------- | --------: |
| Bedding          | 168266.20 |
| Garden Furniture | 114573.85 |
| Living Room      | 114293.65 |

Upit obuhvata ceo period dostupan u tabeli (u ovoj kopiji od januara 2025. do oktobra 2026.), jer zadatak za kategorije ne propisuje zaseban datum. Ako menadžment želi kategorije za isti ograničeni period ili samo za jednu godinu, dodaj odgovarajući uslov na `o.order_date`.

---

## 4. Udeo kanala u broju porudžbina

```sql
SELECT
    channel,
    COUNT(*) AS order_count,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders),
        1
    ) AS order_share_percent
FROM orders
GROUP BY channel
ORDER BY order_count DESC, channel;
```

Rezultat u ovoj kopiji:

| Kanal      | Porudžbine |       Udeo |
| ---------- | ---------: | ---------: |
| Store      |       1883 |      55.2% |
| Online     |       1360 |      39.8% |
| Phone      |        170 |       5.0% |
| **Ukupno** |   **3413** | **100.0%** |

Podupit vraća ukupan broj redova u `orders`, a spoljašnji upit broji porudžbine po kanalu. Nema filtera za status ni u brojilacu ni u imeniocu, pa udeo znači „deo svih porudžbina“ — uključujući otkazane. Ako se poslovno pitanje promeni u „udeo neotkazanih porudžbina“, isti uslov mora da se primeni i na numerator i na denominator.

`100.0` je nameran: realan operand sprečava celobrojno deljenje. `ROUND(..., 1)` zaokružuje procenat na jednu decimalu. `channel` nema `NULL` vrednosti u ovoj kopiji; ako bi ih bilo, `GROUP BY` bi napravio dodatnu grupu za nepoznat kanal.

---

## 5. Vežba: prihod po prodavnici i godini pomoću CTE-ja

CTE prvo računa prihod po kombinaciji prodavnice i godine; glavni upit dodaje naziv prodavnice:

```sql
WITH store_year_sales AS (
    SELECT
        o.store_id,
        strftime('%Y', o.order_date) AS year,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id, strftime('%Y', o.order_date)
)
SELECT
    s.store_name,
    store_year_sales.year,
    ROUND(store_year_sales.revenue, 2) AS revenue
FROM store_year_sales
JOIN stores AS s
    ON s.store_id = store_year_sales.store_id
ORDER BY store_year_sales.year, s.store_id;
```

Ovaj rezultat sadrži po jedan red za svaku kombinaciju prodavnice i godine. U proveravanoj kopiji ima 12 redova: šest prodavnica u 2025. i šest u 2026. Vrednosti za 2026. pokrivaju samo januar–oktobar, ne celu godinu; nemoj ih porediti sa punom 2025. godinom bez tog upozorenja.

`store_id IS NOT NULL` izostavlja porudžbine koje nisu dodeljene konkretnoj prodavnici. Grupisanje po ID-ju i godini je stabilnije od samog grupisanja po nazivu, dok završni JOIN dodaje naziv za čitljiv prikaz.

---

## 6. Kratka poruka Danielu

Primer odgovora na osnovu proverenih podataka:

> Zdravo Daniel,
>
> 1. Prihod je bio **$626,570.54 tokom 2025.** i **$442,467.68 od januara do oktobra 2026.**; 2026. je nepotpuna godina.
> 2. **Novembar i decembar 2025.** bili su dva najjača meseca, sa prihodima od **$75,111.06** i **$77,564.27**. Vredi planirati zalihe i osoblje za praznični period.
> 3. **Bedding** je najveća kategorija sa **$168,266.20**, ispred Garden Furniture i Living Room.
>
> Po broju svih porudžbina, kanali su Store **55.2%**, Online **39.8%** i Phone **5.0%**.
>
> Pozdrav,
> Sam

Ovo je kratak sažetak, ne zamena za upite: svaki broj treba da odgovara unapred definisanoj metrici i periodu.

---

## 7. Česte greške

- **Brojiš `COUNT(*)` posle JOIN-a sa stavkama:** time brojiš redove stavki; za porudžbine koristi `COUNT(DISTINCT o.order_id)`.

- **Isključuješ vraćene porudžbine iz prihoda bez dogovora:** brief kaže da se vraćene porudžbine računaju, a povraćaj se vodi odvojeno.

- **Zaboraviš `Cancelled` filter na prihodu:** otkazane porudžbine nisu prihod.
- **Koristiš isti status filter za udeo kanala bez provere definicije:** ovde se dele sve porudžbine; otkazane ostaju u brojilacu i imeniocu.

- **Udeo računaš celobrojnom aritmetikom:** koristi `100.0`, ne samo `100`.
- **Filtriraš mesece rečima umesto datumom:** `strftime('%Y-%m', ...)` grupiše mesec, a eksplicitan datum u `WHERE` ograničava period.

- **Izostaviš godinu iz grupisanja:** `GROUP BY strftime('%m', order_date)` bi spojio januar iz različitih godina.
- **Porediš punu godinu sa delom godine:** 2026. podaci ovde završavaju se 31. oktobra.
- **Grupišeš kategoriju samo po nazivu:** uključi ključ kategorije radi pouzdanog identiteta.
- **Pretpostaviš da rezultat ima poznat redosled:** dodaj završni `ORDER BY`.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [10_PROJECT_2_sales_analysis_for_the_head_of_retail.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Proveri mesečni prihod, kategorije i udeo kanala; uporedi rezultate sa SQL izveštajem i proveri tretman otkazanih porudžbina.

Isti izveštaj može se napraviti sa `select()`, `func`, `.join()`, `.group_by()`, skalarnim podupitom i `.cte()`:

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Order, OrderItem, Product, Store

line_revenue = (
    OrderItem.quantity
    * OrderItem.unit_price
    * (1 - OrderItem.discount)
)
month = func.strftime("%Y-%m", Order.order_date)

monthly_sales = (
    select(
        month.label("month"),
        func.round(func.sum(line_revenue), 2).label("revenue"),
        func.count(func.distinct(Order.order_id)).label("order_count"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(
        Order.status != "Cancelled",
        Order.order_date >= "2025-01-01",
    )
    .group_by(month)
    .order_by(month)
)

category_sales = (
    select(
        Category.category_id,
        Category.category_name,
        func.round(func.sum(line_revenue), 2).label("revenue"),
    )
    .select_from(OrderItem)
    .join(Product, Product.product_id == OrderItem.product_id)
    .join(Category, Category.category_id == Product.category_id)
    .join(Order, Order.order_id == OrderItem.order_id)
    .where(Order.status != "Cancelled")
    .group_by(Category.category_id, Category.category_name)
    .order_by(func.sum(line_revenue).desc(), Category.category_id)
)

total_orders = select(func.count()).select_from(Order).scalar_subquery()
channel_share = (
    select(
        Order.channel,
        func.count().label("order_count"),
        func.round(func.count() * 100.0 / total_orders, 1).label("share_percent"),
    )
    .group_by(Order.channel)
    .order_by(func.count().desc(), Order.channel)
)

year = func.strftime("%Y", Order.order_date)
store_year_sales = (
    select(
        Order.store_id.label("store_id"),
        year.label("year"),
        func.sum(line_revenue).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.store_id.is_not(None), Order.status != "Cancelled")
    .group_by(Order.store_id, year)
    .cte("store_year_sales")
)
store_year_report = (
    select(
        Store.store_name,
        store_year_sales.c.year,
        func.round(store_year_sales.c.revenue, 2).label("revenue"),
    )
    .join(store_year_sales, store_year_sales.c.store_id == Store.store_id)
    .order_by(store_year_sales.c.year, Store.store_id)
)

with SessionLocal() as session:
    print(session.execute(monthly_sales).all())
    print(session.execute(category_sales).all())
    print(session.execute(channel_share).all())
    print(session.execute(store_year_report).all())
```

ORM oblik ne menja pravila baze: JOIN i dalje umnožava porudžbine po stavkama, pa je za broj porudžbina potreban `func.count(func.distinct(Order.order_id))`. Scalar subquery za ukupan broj kanalskih porudžbina vraća jednu vrednost, a CTE za prodavnicu i godinu izlaže kolone preko `.c`. Podrazumevana `SessionLocal` koristi Brightwater radnu bazu read-only.

---

## Napomene

- `monthly_sales` prikazuje prihod po mesecima za porudžbine koje nisu otkazane i koje su od 2025-01-01 nadalje.
- `category_sales` sumira prihod po kategorijama proizvoda, isključujući otkazane porudžbine.
- `channel_share` računa udeo kanala u ukupnom broju porudžbina koristeći scalar subquery za ukupan broj porudžbina.
- `store_year_sales` je CTE koji agregira prihod po prodavnici i godini, a `store_year_report` ga koristi za prikaz sa nazivom prodavnice.
- Za broj porudžbina koristi se `func.count(func.distinct(Order.order_id))` da bi se izbeglo umnožavanje zbog JOIN-a sa stavkama.
- Rezultati su za Brightwater radnu bazu i podrazumevaju read-only `SessionLocal`.

---
