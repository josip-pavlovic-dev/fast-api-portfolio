# 02 - Window funkcije 2: kumulativni ukupci, pokretni proseci, `LAG` i `LEAD`

## Cilj lekcije

Head of Retail želi da prati mesečne prodaje u Brightwater-u.

Tri pitanja su određena kao cilj ove lekcije:

- Koliki je kumulativni ukupan prihod od početka perioda do svakog meseca?
- Koliki je pokretni prosek prodaje poslednja tri meseca?
- Koliki je prihod u odnosu na prethodni i sledeći red, na primer za proizvod 7?

U ovoj lekciji učiš:

- kumulativni `SUM() OVER`;
- pokretni `AVG() OVER`;
- `ROWS BETWEEN` frame;
- razliku između kumulativnog proseka i pokretnog proseka;
- `LAG()` i `LEAD()`;
- `NULL` u prvom i poslednjem redu;
- poređenje perioda i procenat rasta;
- `PARTITION BY` u prozoru za više prodavnica;
- SQLAlchemy 2.0 CTE i window izraze;
- razliku između SQLite frame-a i PostgreSQL window prozora.

Prethodna lekcija: [01 - Window funkcije: `ROW_NUMBER`, `RANK`, `DENSE_RANK` i Top-N po grupi](./01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md).

Sledeća lekcija: `03 - JSON u SQLite-u`.

Materijal je napravljen prema [transkriptu](../transcripts/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/4%20Modern%20SQLite/32_window_functions_2.sql).

---

## 1. Priprema podataka po mesecima

Najpre treba dobiti jedan red za svaki mesec.

Window funkcija ne treba da zamenjuje agregaciju na početku.

U višejezičnom smislu:

```text
1. Grupisanjem dobija se revenue po mesecu.
2. Window funkcijom upoređujemo mesečne vrednosti.
```

Prvo CTE:

```sql
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT *
FROM m
ORDER BY month;
```

`month` je tekst u obliku `YYYY-MM`.

Takav format je poštuje hronološki redosled leksikografski i numerički u praktičnom upitu.

`status <> 'Cancelled'` isključuje otkazane porudžbine iz prihoda.

`SUM(...)` je agregatni izračun po mesecu.

`m` ima jedan red po mesecu.

To je dobar ulazni format za window funkcije.

---

## 2. Šta window funkcija računa

Window funkcija računa vrednost za svaki red koristeći drugi skup redova.

Znači da se prozor ne moraju ukloniti.

Izlaz ostaje po jednom redu po mesecu.

Osnovni prozor je:

```sql
SUM(revenue) OVER (
    ORDER BY month
)
```

U ovom primeru prozor počinje od prvog reda i završava se na trenutnom redu.

SQLite podrazumeva kumulativni prozor kada se koristi `ORDER BY` bez eksplicitnog frame-a.

Preciznije je koristiti frame:

```sql
SUM(revenue) OVER (
    ORDER BY month
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
)
```

Oba izraza imaju isto uobičajeno ponašanje za jedinstvene mesečne redove.

Eksplicitni frame čini namjeru jasnijom i smanjuje rizik pogrešne interpretacije.

---

## 3. Kumulativni ukupac

---

### SQL primer

```sql
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_total
FROM m
ORDER BY month;
```

U januaru kumulativni ukupac je prvomesečni prihod.

U februaru kumulativni ukupac je januar + februar.

U martu je januar + februar + mart.

Ovaj obrazac nastavlja se za svaki sledeći red.

---

### Primer iz stvarne radne kopije

Prema proveri nad radnom Brightwater kopijom:

| month   |  revenue | running_total |
| ------- | -------: | ------------: |
| 2025-01 | 42859.71 |      42859.71 |
| 2025-02 | 45481.94 |      88341.66 |
| 2025-03 | 42966.67 |     131308.33 |
| 2025-05 | 67876.03 |     247766.33 |

Tabelarni zaključci zavise od radne kopije.

Ako se podaci dodaju ili promene, vrednosti mogu biti drugačije.

---

### Dodatni redovi ne moraju početi brojem

Frame počinje od:

```text
UNBOUNDED PRECEDING
```

do:

```text
CURRENT ROW
```

`UNBOUNDED` znači da nema niže granice.

`CURRENT ROW` znači trenutni red u sortiranom prozoru.

---

## 4. Frame i `ROWS`

Window funkcija može imati:

```sql
ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
```

`ROWS` broji konkretne redove.

Primer:

```text
januar: 1 red
februar: 2 reda
mart: 3 reda
april: mart-april? poslednja tri
```

Za pokretni prosek tri meseca:

```text
mart = januar, februar, mart
april = februar, mart, april
maj = mart, april, maj
```

Frame se pomera sa trenutnim redom.

---

### Razlika između `ROWS` i `RANGE`

SQLite window funkcije podržavaju frame:

- `ROWS`;
- `RANGE`;
- `GROUPS` zavisno od verzije i use case-a.

Za lekciju koristimo `ROWS`.

`ROWS` broji redove.

`RANGE` može grupisati redove prema vrednosti u `ORDER BY`.

Ako je redosled jedinstveni mesec `YYYY-MM`, mogu se dobiti isti praktični rezultati u oba oblik, ali `ROWS` je jasniji za „three month rolling average“.

---

## 5. Pokretni prosek tri meseca

SQL:

```sql
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_avg_3m
FROM m
ORDER BY month;
```

U prvom mesecu frame ima samo jedan red.

U drugom mesecu ima dva reda.

Od trećeg meseca ima tri reda.

To je zato što nema dovoljno prethodnih redova na početku.

Da bi se obezbedila tačno tri reda tokom čitave serije, mora se imati dovoljno istorije ili koristiti posebnu logiku za početne mesece.

---

### 5.1 Razlika kumulativni prosek i pokretni prosek

Kumulativni prosek:

```sql
AVG(revenue) OVER (ORDER BY month)
```

koristi sve prethodne redove i trenutni red.

Pokretni prosek:

```sql
AVG(revenue) OVER (
    ORDER BY month
    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
)
```

koristi najviše tri redova.

Primer:

```text
mart:
    running avg = avg januar,februar,mart

mart, 3-month moving avg:
    avg januar,februar,mart

april:
    running avg = avg januar,februar,mart,april
    moving avg = avg februar,mart,april
```

Frame je uvek važan kada se želi značiti specifičan broj prethodnih perioda.

---

### 5.2 Pravi primer iz Brightwater radne kopije

Provereni rezultati nekih meseci:

| month   |  revenue | moving_avg_3m |
| ------- | -------: | ------------: |
| 2025-01 | 42859.71 |      42859.71 |
| 2025-02 | 45481.94 |      44170.83 |
| 2025-03 | 42966.67 |      43769.44 |
| 2025-04 | 48581.96 |      45676.86 |
| 2025-05 | 67876.03 |      53141.56 |
| 2025-06 | 49019.06 |      55159.02 |

Ovo je konkretan rezultat radne kopije.

Transkript pominje približne vrednosti koje mogu da se razlikuju po snapshotu ili zaokruživanju.

---

## 6. `LAG`

`LAG(revenue) OVER (ORDER BY month)` vraća prethodni red u sortiranom prozoru.

Prvi red nema prethodni red.

Zato prva vrednost može biti `NULL`.

Primer:

```sql
WITH m AS (...)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        LAG(revenue) OVER (ORDER BY month),
        2
    ) AS prev_month
FROM m
ORDER BY month;
```

Rezultat:

```text
2025-01 -> revenue 42859.71 -> prev_month NULL
2025-02 -> revenue 45481.94 -> prev_month 42859.71
2025-03 -> revenue 42966.67 -> prev_month 45481.94
```

`LAG` ne računa samo prethodni red po fizičkom redosledu baze.

On koristi prozor u CTE ili upitu:

```text
PARTITION BY
ORDER BY
OFFSET
```

Bez `PARTITION BY` rezultat je globalno prek id mesečno.

Sa `PARTITION BY store_id` prethodni red može biti prethodni mesec unutar svake prodavnica.

---

### 6.1 `LAG` sa offsetom

Podrazumevani offset je 1:

```sql
LAG(revenue) OVER (ORDER BY month)
```

Proširi se na prethodni red.

Može se koristiti offset:

```sql
LAG(revenue, 2) OVER (ORDER BY month)
```

da se dobije vrednost dva reda unazad.

Treci argument može biti podrazumevana vrednost:

```sql
LAG(revenue, 1, 0) OVER (ORDER BY month)
```

Ako nema prethodnog reda, vraća se 0 umesto `NULL`.

Ali to menja semantiku: januar može biti tretiran kao da prethodni prihod nije 0 umesto nedostajućeg podatka.

Za kursne poređenje ostavi standardni `LAG(revenue)` i tretiraj prvi red kao `NULL`.

---

## 7. Rast u procentima

Prvo uzmi prethodni prihod:

```sql
LAG(revenue) OVER (ORDER BY month)
```

Zatim izračunaj:

```sql
(revenue - prev_month) * 100.0 / prev_month
```

SQL primer:

```sql
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        LAG(revenue) OVER (ORDER BY month),
        2
    ) AS prev_month,
    ROUND(
        (
            revenue
            - LAG(revenue) OVER (ORDER BY month)
        )
        * 100.0
        / NULLIF(
            LAG(revenue) OVER (ORDER BY month),
            0
        ),
        1
    ) AS growth_pct
FROM m
ORDER BY month;
```

`NULLIF(..., 0)` sprečava deljenje nulom.

Ako nema prethodnog reda:

- `LAG` vraća `NULL`;
- razlika postaje `NULL`;
- procenat postaje `NULL`.

Ako je prethodni prihod nula:

- `NULLIF` vraća `NULL`;
- SQLite deljenje ne daje grešku nego `NULL`.

`100.0` obezbeđuje realno deljenje umesto celobrojnog deljenja.

---

### 7.1 Primeri iz radne kopije

Proverena percent formula daje:

| month   |  revenue | prev_month | growth_pct |
| ------- | -------: | ---------: | ---------: |
| 2025-01 | 42859.71 |       NULL |       NULL |
| 2025-02 | 45481.94 |   42859.71 |        6.1 |
| 2025-03 | 42966.67 |   45481.94 |       -5.5 |
| 2025-05 | 67876.03 |   48581.96 |       39.7 |
| 2025-06 | 49019.06 |   67876.03 |      -27.8 |

Ove vrednosti potvrđuju transkript u glavnim promenama.

---

## 8. `LEAD`

`LEAD(revenue) OVER (ORDER BY month)` vraća sledeći red u prozoru.

Primer:

```sql
SELECT
    month,
    revenue,
    LEAD(revenue) OVER (ORDER BY month) AS next_month
FROM m;
```

Poslednji red nema sledeći red i ima `NULL`.

Korisno je za poređenje trenutnog i sledećeg događaja.

---

### 8.1 Primer cena proizvoda 7

Transkript koristi:

```sql
SELECT
    oi.order_id,
    o.order_date,
    oi.unit_price,
    LEAD(oi.unit_price) OVER (
        ORDER BY o.order_date, oi.order_id
    ) AS next_price
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE oi.product_id = 7
  AND o.order_date BETWEEN '2026-02-20' AND '2026-03-15';
```

Provereni redovi u radnoj kopiji su:

| order_id | order_date | unit_price | next_price |
| -------: | ---------- | ---------: | ---------: |
|    12198 | 2026-02-21 |      79.99 |      79.99 |
|    12199 | 2026-02-21 |      79.99 |      79.99 |
|    12225 | 2026-02-27 |      79.99 |      86.39 |
|    12280 | 2026-03-10 |      86.39 |       NULL |

Prvi sledeći red u istom sortiranom prozoru može biti drugo pražnjenje iste cene.

Na 12225 sledeća cena je 86.39.

To jasno pokazuje promenu cene nakon 27. februara i sledeći red koji je 10. mart.

---

### 8.2 `LEAD` za period bez stavki

Ako prozor nema sledeći red, LEAD vraća `NULL`.

Ako želimo podrazumevanu vrednost:

```sql
LEAD(unit_price, 1, unit_price) OVER (...)
```

mada treća argument mora da odgovara tipu i semantički treba pažljivo izabrati.

Za ovaj kurs ostavi standardni `LEAD` i tretiraj poslednji red kao `NULL`.

---

## 9. Kumulativni broj porudžbina po prodavnici

Veežba iz transkripta je kumulativni broj porudžbina po prodavnici.

Najpre napravi mesečni broj:

```sql
WITH monthly_store AS (
    SELECT
        o.store_id,
        strftime('%Y-%m', o.order_date) AS month,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    WHERE o.status <> 'Cancelled'
      AND o.store_id IS NOT NULL
    GROUP BY
        o.store_id,
        strftime('%Y-%m', o.order_date)
)
SELECT
    store_id,
    month,
    order_count,
    SUM(order_count) OVER (
        PARTITION BY store_id
        ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_order_count
FROM monthly_store
ORDER BY store_id, month;
```

Bez `PARTITION BY store_id` svi meseci svih prodavnica sumirali bi se u jedan prozor.

Sa `PARTITION BY` prozor počinje ponovo za svaku prodavnicu.

Primer mentalnog modela:

```text
store 1
    januar = 5
    februar = 5 + 8

store 2
    januar = 4
    februar = 4 + 6
```

Prozor store 2 počinje opet sa nultim početkom.

---

## 10. Window frame i default frame

Tri česta frame-a:

```sql
ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
```

kumulativni zbroj.

```sql
ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
```

poslednja tri reda.

```sql
ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING
```

trenutni i svi sledeći redovi.

Bez eksplcitnog frame-a:

```sql
SUM(revenue) OVER (ORDER BY month)
```

SQLite koristi kumulativni default frame jer postoji `ORDER BY`.

Za `AVG` može default frame biti isti kao kumulativni prosek ako nema eksplicitnog frame-a.

Zato je:

```sql
AVG(revenue) OVER (ORDER BY month)
```

kumulativni prosek, ne pokretni prosek od tri meseca.

---

### 10.1 Frame se izrađuje nad redovima, ne preko vrednosti

`ROWS` frame gleda broj redova.

Ako mjesec nedostaje u podacima:

```text
januar
mart
april
```

`2 PRECEDING` za april može biti mart i januar, čak i ako nema februara.

Za stvarni tro-mesečni vremenski prozor treba drugačiji vremenski frame ili provera perioda.

Ako su meseci neprekidni u CTE, `ROWS BETWEEN 2 PRECEDING` odgovara tri meseca.

Ako imamo prazne mesece, oni moraju biti dodati u seriji ili treba koristiti temporalni RANGE/kalendarski pristup.

---

## 11. SQLAlchemy 2.0

SQLAlchemy može napraviti isti window upit kroz:

```python
from sqlalchemy import func

func.sum(monthly.c.revenue).over(
    order_by=monthly.c.month
)
```

Za frame:

```python
func.avg(monthly.c.revenue).over(
    order_by=monthly.c.month,
    rows=(-2, 0),
)
```

SQLAlchemy `rows=(-2, 0)` tretira:

- -2 kao 2 PRECEDING;
- 0 kao CURRENT ROW.

Za `UNBOUNDED` se mogu koristiti SQLAlchemy window opcije, ali u kursnom primeru koristimo eksplicitan SQL ili provere koje odgovaraju verifikovanom dijalektu.

---

### 11.1 CTE running total

```python
month = func.strftime("%Y-%m", Order.order_date)
line_revenue = (
    OrderItem.quantity
    * OrderItem.unit_price
    * (1 - OrderItem.discount)
)

monthly = (
    select(
        month.label("month"),
        func.sum(line_revenue).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.status != "Cancelled")
    .group_by(month)
    .cte("monthly_revenue")
)

running = (
    select(
        monthly.c.month,
        func.round(monthly.c.revenue, 2).label("revenue"),
        func.round(
            func.sum(monthly.c.revenue).over(
                order_by=monthly.c.month
            ),
            2,
        ).label("running_total"),
    )
    .order_by(monthly.c.month)
)
```

`monthly.c.revenue` je referenca na CTE kolonu.

`func.sum(...)` je window funkcija jer ima `.over(...)`.

Bez `.over(...)` to bi bio agregat u spoljnjem upitu.

---

### 11.2 Moving average u SQLAlchemy

```python
moving_avg = (
    func.avg(monthly.c.revenue)
    .over(
        order_by=monthly.c.month,
        rows=(-2, 0),
    )
)
```

SQLAlchemy može generisati:

```sql
ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
```

Za sigurnost treba pokrenuti `statement.compile(dialect=sqlite.dialect())` ili stvarno izvršiti upit.

Ne tvrdimo da je prozor poslat u PostgreSQL dijalektu isto dok ga ne proverimo u toj bazi.

---

### 11.3 `LAG` i `LEAD`

SQLAlchemy:

```python
previous_revenue = (
    func.lag(monthly.c.revenue)
    .over(order_by=monthly.c.month)
)

next_price = (
    func.lead(OrderItem.unit_price)
    .over(order_by=(Order.order_date, OrderItem.order_id))
)
```

`lag` i `lead` vraćaju `NULL` na mestima bez prethodnog ili sledećeg reda.

Ako se koristi u procentu:

```python
(monthly.c.revenue - previous_revenue)
* 100.0
/ func.nullif(previous_revenue, 0)
```

`func.nullif` sprečava deljenje nulom.

---

### 11.4 PARTITION by store

SQLAlchemy prozor po prodavnici:

```python
running_store = (
    func.sum(monthly_store.c.order_count)
    .over(
        partition_by=monthly_store.c.store_id,
        order_by=monthly_store.c.month,
    )
)
```

Generisani SQL mora imati `PARTITION BY store_id`.

Bez ovog `partition_by`, kumulativni broj porudžbina sumirao bi sve prodavnice u jednoj seriji.

---

## 12. PostgreSQL razlike

Window funkcije su standardni SQL koncept i sintaksa je slična u SQLite i PostgreSQL-u.

Glavne razlike:

| Pojem                | SQLite                         | PostgreSQL                       |
| -------------------- | ------------------------------ | -------------------------------- |
| Cumulative SUM       | isti matematički koncept       | isti koncept sa server planom    |
| Moving frames        | ROWS/RANGE frame               | bogatiji RANGE/GROUPS/ROWS model |
| LAG/LEAD             | dostupni u modernoj verziji    | standardno dostupni              |
| NULLIF i procenti    | treba izričit zaštititi 0      | isto pravilo                     |
| Vremenski datumi     | često TEXT i strftime          | DATE, TIMESTAMP i intervali      |
| Konkurentnost        | fajlno-zaključavanje           | MVCC i veliki server prozor      |
| Numerička preciznost | REAL je približan              | NUMERIC može biti tačan          |
| Mesečni redosled     | TEXT YYYY-MM ili date function | native date/time i to_char       |

SQL:

```sql
SUM(revenue) OVER (
    ORDER BY month
)
```

može ostati isto u oba sistema.

Ali pretvorba datuma i rezultata mora se koristiti iz tipa ciljne baze.

SQLite `strftime('%Y-%m', ...)` se ne prenosi doslovno u PostgreSQL. PostgreSQL koristi:

```sql
date_trunc('month', order_date)
```

ili `to_char(order_date, 'YYYY-MM')`.

PostgreSQL tip `NUMERIC` je bolji za novčane prozore; SQLite `REAL` može prikazati približnu vrednost.

---

## 13. Vežbe

Sve SQL i SQLAlchemy primerе pokreni nad Brightwater radnom kopijom u read-only režimu.

---

### 13.1 Kumulativni ukupac

Napiši CTE `m` i running total:

```sql
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_total
FROM m
ORDER BY month;
```

Prvi red u radnoj kopiji treba biti oko januara 2025 sa running_total jednakim revenue.

---

### 13.2 Pokretni prosek tri meseca

```sql
WITH m AS (...)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_avg_3m
FROM m
ORDER BY month;
```

Prva dva reda imaju manje od tri meseca u frame-u.

Od trećeg reda frame sadrži tri prethodna redosleda.

---

### 13.3 Poređenje running average i moving average

Dodaj:

```sql
ROUND(
    AVG(revenue) OVER (ORDER BY month),
    2
) AS running_average
```

u isti upit.

Uporedira rezultat sa tri-mesečnim frame-om.

Objasni razliku u proseku:

```text
kumulativni avg dodaje sve prethodne mesece
pokretni avg dodaje samo poslednja tri
```

---

### 13.4 `LAG` i procenat rasta

```sql
WITH m AS (...)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        LAG(revenue) OVER (ORDER BY month),
        2
    ) AS prev_month,
    ROUND(
        (
            revenue
            - LAG(revenue) OVER (ORDER BY month)
        )
        * 100.0
        / NULLIF(
            LAG(revenue) OVER (ORDER BY month),
            0
        ),
        1
    ) AS growth_pct
FROM m
ORDER BY month;
```

Prvi mesec ima `prev_month = NULL` i `growth_pct = NULL`.

Proveri vrednosti 6.1%, -5.5%, 39.7% i -27.8% u radnoj kopiji.

---

### 13.5 `LEAD` za cenu proizvoda 7

```sql
SELECT
    oi.order_id,
    o.order_date,
    oi.unit_price,
    LEAD(oi.unit_price) OVER (
        ORDER BY o.order_date, oi.order_id
    ) AS next_price
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE oi.product_id = 7
  AND o.order_date BETWEEN '2026-02-20' AND '2026-03-15'
ORDER BY o.order_date, oi.order_id;
```

Proveri da je sledeća cena nakon 79.99 jednaka 86.39.

---

### 13.6 Running porudžbina po prodavnici

```sql
WITH monthly_store AS (
    SELECT
        o.store_id,
        strftime('%Y-%m', o.order_date) AS month,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    WHERE o.status <> 'Cancelled'
      AND o.store_id IS NOT NULL
    GROUP BY
        o.store_id,
        strftime('%Y-%m', o.order_date)
)
SELECT
    store_id,
    month,
    order_count,
    SUM(order_count) OVER (
        PARTITION BY store_id
        ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_order_count
FROM monthly_store
ORDER BY store_id, month;
```

Bez `PARTITION BY store_id`, kumulativni broj sumirao bi sve prodavnice u jednoj seriji.

---

### 13.7 SQLAlchemy vežba

Izvršivi zadatak mora:

1. otvoriti Brightwater SessionLocal read-only;
2. napraviti CTE mesečnog prihoda;
3. izračunati running total;
4. izračunati tro-mesečni pokretni prosek;
5. izračunati LAG i growth;
6. izračunati LEAD za proizvod 7;
7. izračunati running broj porudžbina po prodavnici;
8. ispisati ograničen broj redova i rezultat.

Rešenja:

- [SQL vežba 11/02](../playground/sql/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.sql)
- [SQLAlchemy vežba 11/02](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.py)

---

## 14. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta je kumulativni ukupac?
2. Zašto je pokretni prosek drugčiji od running average?
3. Šta označava `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW`?
4. Kada se koristi `PARTITION BY` u running totalu?
5. Šta vraća `LAG` u prvom redu?
6. Kako izračunavaš rast u procentima?
7. Zašto se koristi `NULLIF` kod deljenja?
8. Šta vraća `LEAD` u poslednjem redu prozora?
9. Kako se frame razlikuje kada nedostaju meseci?
10. Kako SQLAlchemy gradi CTE i window over izraz?

---
