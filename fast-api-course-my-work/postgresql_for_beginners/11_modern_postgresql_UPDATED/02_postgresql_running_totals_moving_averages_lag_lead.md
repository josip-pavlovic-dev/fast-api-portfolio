# 02 — Tekući zbirovi, pokretni proseci, `LAG` i `LEAD` u PostgreSQL-u

## Cilj lekcije

Head of Retail želi mesečni izveštaj koji pokazuje prihod, kumulativni prihod od početka serije, pokretni prosek poslednja tri meseca i procenat promene u odnosu na prethodni mesec. Dodatno želi da prati promene cena proizvoda i kumulativan broj porudžbina za svaku prodavnicu.

U ovoj lekciji učiš zašto prvo agregiramo stavke u jedan red po mesecu, kako se `SUM()` i `AVG()` koriste kao window funkcije, kako se određuje frame pomoću `ROWS BETWEEN`, zašto `ROWS` nije isto što i broj kalendarskih meseci, kako `LAG()` i `LEAD()` pristupaju susednim redovima i kako `PARTITION BY` pokreće odvojene vremenske serije.

SQLite par je [lekcija 02 oblasti Moderni SQLite](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md). PostgreSQL primeri koriste stvarne tipove i podatke iz Brightwater šeme.

## Bezbedna priprema

Svi primeri čitaju `brightwater_postgresql_practice` na PostgreSQL 19 portu `5433`; SQLAlchemy engine je podešen kao read-only. Lekcija ne kreira niti menja tabele, indekse ili podatke. Pojedinačni SQL blokovi mogu se pokretati u SQLTools-u sa **Run Selected Query**, a cela datoteka kroz `psql -f`.

Iz korena repozitorijuma poveži se sa odgovarajućom bazom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Ovo su obični SQL upiti, pa nisu potrebni zasebni `.txt` CLI fajlovi. `psql` je samo jedan od klijenata koji može da ih izvrši.

## 1. Najpre agregiraj stavke po mesecu

**Agregacija** sažima više izvornih redova u jedan rezultat za svaku grupu. Tabela `order_items` sadrži stavke porudžbina, zato najpre sabiramo iznos svake stavke u mesečni prihod, a tek onda window funkcijom računamo vrednosti kroz mesece.

U PostgreSQL-u je `order_date` tipa `date`. `date_trunc('month', ...)` pronalazi početak meseca, a konverzija u `date` čuva mesečni ključ kao pravi datum umesto kao tekst.

```sql
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue
FROM monthly_revenue
ORDER BY month_start;
```

`unit_price` i `discount` su PostgreSQL `numeric` vrednosti; `quantity` je ceo broj. Izraz računa cenu nakon popusta za svaku stavku, a `SUM` sabira stavke porudžbina koje nisu otkazane. CTE `monthly_revenue` zato sadrži jedan red po mesecu. `to_char` se koristi samo za prikaz `YYYY-MM`; sortiranje ostaje po pravom datumu `month_start`.

```mermaid
flowchart LR
    A["orders + order_items"] --> B["Filtriraj otkazane porudžbine"]
    B --> C["GROUP BY: jedan red po mesecu"]
    C --> D["Window funkcija preko mesečnih redova"]
    D --> E["Prihod, tekući zbir ili prosek"]
```

Ovaj redosled je važan: kada bismo window funkciju primenili direktno na stavke, računala bi preko redova stavki, a ne preko već sabranih mesečnih prihoda.

## 2. Šta je frame prozora

**Window frame** je podskup redova unutar particije koji je dostupan window agregatu za trenutni red. Klauzula `OVER` određuje particiju i redosled, a frame određuje koliko prethodnih ili narednih redova ulazi u račun.

```sql
SUM(revenue) OVER (
    ORDER BY month_start
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
)
```

`UNBOUNDED PRECEDING` počinje od prvog reda particije, a `CURRENT ROW` završava na redu za koji se vrednost trenutno računa. Zato svaki naredni red uključuje sve prethodne mesece i tekući mesec.

U narednom primeru okvir obuhvata najviše tri reda:

```sql
AVG(revenue) OVER (
    ORDER BY month_start
    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
)
```

`2 PRECEDING` označava dva prethodna reda, a uz njih se uključuje i trenutni red. Prvi mesec zato računa prosek jednog meseca, drugi prosek dva, a od trećeg reda nadalje prosek najviše tri reda.

```mermaid
flowchart LR
    A["Mesec 1"] --> B["Mesec 2"]
    B --> C["Mesec 3"]
    C --> D["Mesec 4"]
    E["Frame za mesec 4"] -.-> B
    E -.-> C
    E -.-> D
```

## 3. Kumulativni prihod

**Kumulativni zbir** (_running total_) sabira vrednost trenutnog reda sa svim prethodnim vrednostima u seriji. Za prihod po mesecu:

```sql
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_total
FROM monthly_revenue
ORDER BY month_start;
```

Januarski zbir jednak je januarskom prihodu. Februarski zbir je januar plus februar, a martovski je zbir januara, februara i marta. Eksplicitni `ROWS` frame čini poslovnu nameru jasnom i sprečava da se oslonimo na podrazumevano ponašanje.

Nekoliko proverenih redova iz trenutno pripremljene PostgreSQL baze:

| Mesec   |   Prihod | Kumulativni prihod |
| ------- | -------: | -----------------: |
| 2025-01 | 42859.72 |           42859.72 |
| 2025-02 | 45481.94 |           88341.66 |
| 2025-03 | 42966.67 |          131308.33 |
| 2025-04 | 48581.96 |          179890.29 |
| 2025-05 | 67876.03 |          247766.33 |

Ovo su rezultati trenutnog Brightwater snapshot-a, ne konstante SQL izraza. U bazi trenutno postoji 22 uzastopnih meseci sa prihodima, od januara 2025. do oktobra 2026.

## 4. Pokretni prosek tri meseca

**Pokretni prosek** (_moving average_) zaglađuje kratkoročna kolebanja tako što računa prosek nad ograničenim brojem redova oko trenutnog reda. Frame `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW` koristi tekući i dva prethodna mesečna reda:

```sql
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_avg_3m
FROM monthly_revenue
ORDER BY month_start;
```

Za april prosek obuhvata februar, mart i april. Za maj obuhvata mart, april i maj. Pošto na početku serije nema dva prethodna reda, prvi i drugi prosek računaju se nad manjim frame-om; to nije `NULL`, jer trenutni red ipak postoji.

| Mesec   |   Prihod | Pokretni prosek 3 reda |
| ------- | -------: | ---------------------: |
| 2025-01 | 42859.72 |               42859.72 |
| 2025-02 | 45481.94 |               44170.83 |
| 2025-03 | 42966.67 |               43769.44 |
| 2025-04 | 48581.96 |               45676.86 |
| 2025-05 | 67876.03 |               53141.56 |
| 2025-06 | 49019.06 |               55159.02 |

## 5. Kumulativni prosek nije isto što i pokretni prosek

Kumulativni prosek koristi sve mesece od početka serije do trenutnog meseca. Pokretni prosek sa frame-om od tri reda koristi samo trenutni mesec i do dva prethodna reda.

```sql
AVG(revenue) OVER (
    ORDER BY month_start
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS running_average
```

Ovo je kumulativni prosek. U maju uključuje januar, februar, mart, april i maj.

```sql
AVG(revenue) OVER (
    ORDER BY month_start
    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
) AS moving_average_3m
```

Ovo je pokretni prosek. U maju uključuje mart, april i maj. Oba izraza koriste `AVG`, ali različit frame daje različito poslovno značenje.

Za prvi kvartal se vrednosti poklapaju jer kumulativni prosek i tro-mesečni pokretni prosek obuhvataju iste redove. Od četvrtog meseca kumulativni prosek nastavlja da uključuje celu istoriju, dok pokretni prosek izbacuje redove koji su izvan tro-rednog frame-a.

## 6. Podrazumevani `RANGE` frame i redovi sa istom vrednošću

Kada window agregat ima `ORDER BY`, PostgreSQL podrazumevano koristi okvir koji se ponaša kao `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`. `RANGE` uključuje i **peer redove** — redove koji imaju iste vrednosti u svim izrazima iz window `ORDER BY`.

Sledeći mali, read-only primer poredi podrazumevani frame sa eksplicitnim `ROWS` frame-om:

```sql
WITH events(event_id, event_day, amount) AS (
    VALUES
        (1, DATE '2026-01-01', 10::numeric),
        (2, DATE '2026-01-01', 20::numeric),
        (3, DATE '2026-01-02', 5::numeric)
)
SELECT
    event_id,
    event_day,
    amount,
    SUM(amount) OVER (
        ORDER BY event_day
    ) AS default_range_total,
    SUM(amount) OVER (
        ORDER BY event_day, event_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS explicit_rows_total
FROM events
ORDER BY event_day, event_id;
```

| `event_id` | `event_day` | `amount` | Podrazumevani `RANGE` zbir | Eksplicitni `ROWS` zbir |
| ---------: | ----------- | -------: | -------------------------: | ----------------------: |
|          1 | 2026-01-01  |       10 |                         30 |                      10 |
|          2 | 2026-01-01  |       20 |                         30 |                      30 |
|          3 | 2026-01-02  |        5 |                         35 |                      35 |

`RANGE` tretira prva dva reda kao peers jer im je `event_day` jednak, pa oba dobijaju zbir koji uključuje oba reda. `ROWS` napreduje red po red; zato dodajemo `event_id` kao tie-breaker da redosled bude predvidiv. Mesečni CTE u ovoj lekciji ima najviše jedan red po `month_start`, pa se podrazumevani i eksplicitni kumulativni zbir trenutno poklapaju. Eksplicitni `ROWS` ipak bolje dokumentuje da računamo kroz redove i ostaje ispravan ako se oblik ulaznih podataka kasnije promeni.

## 7. Prethodna vrednost pomoću `LAG()`

`LAG(expression)` vraća vrednost iz prethodnog reda u uređenoј particiji. Podrazumevani pomak je jedan red; prvi red nema prethodnika i zato vraća `NULL`.

```sql
LAG(revenue) OVER (
    ORDER BY month_start
)
```

`LAG` ne gleda fizički redosled u tabeli. Koristi redosled iz `OVER`, a `PARTITION BY` može da ograniči poređenje na jednu seriju, na primer `PARTITION BY store_id`. Bez particije, prethodni red pripada celoj mesečnoj seriji.

Za procenat promene koristi se:

```text
(tekući prihod - prethodni prihod) / prethodni prihod * 100
```

U SQL-u prethodnu vrednost izdvajamo u CTE da bismo izbegli ponavljanje `LAG()` izraza:

```sql
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
),
monthly_with_previous AS (
    SELECT
        month_start,
        revenue,
        LAG(revenue) OVER (
            ORDER BY month_start
        ) AS previous_revenue
    FROM monthly_revenue
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(previous_revenue, 2) AS previous_revenue,
    ROUND(
        (revenue - previous_revenue)
        * 100
        / NULLIF(previous_revenue, 0),
        1
    ) AS growth_pct
FROM monthly_with_previous
ORDER BY month_start;
```

`NULLIF(previous_revenue, 0)` vraća `NULL` umesto nule kada prethodni prihod iznosi nula, pa deljenje nulom ne može da se desi. Za prvi mesec `previous_revenue` je već `NULL`, tako da je i `growth_pct` `NULL`; to znači „nema prethodne vrednosti za poređenje“, a ne nulti rast.

Nekoliko vrednosti iz trenutno pripremljene baze:

| Mesec   | Prethodni prihod | Promena |
| ------- | ---------------: | ------: |
| 2025-01 |           `NULL` |  `NULL` |
| 2025-02 |         42859.72 |    6.1% |
| 2025-03 |         45481.94 |   -5.5% |
| 2025-04 |         42966.67 |   13.1% |
| 2025-05 |         48581.96 |   39.7% |
| 2025-06 |         67876.03 |  -27.8% |

## 8. Sledeća vrednost pomoću `LEAD()`

`LEAD(expression)` radi suprotno od `LAG()`: vraća vrednost iz narednog reda u uređenoj particiji. Poslednji red nema narednog reda i vraća `NULL`. Pomeraj je broj redova, ne broj dana ili meseci.

Ovaj primer prati prodajnu cenu proizvoda 7 u datom periodu:

```sql
SELECT
    oi.order_id,
    oi.line_no,
    o.order_date,
    oi.unit_price,
    LEAD(oi.unit_price) OVER (
        ORDER BY o.order_date, oi.order_id, oi.line_no
    ) AS next_price
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE oi.product_id = 7
  AND o.order_date BETWEEN DATE '2026-02-20' AND DATE '2026-03-15'
ORDER BY o.order_date, oi.order_id, oi.line_no;
```

`line_no` je deo ključa stavke porudžbine i dopunjuje datum i `order_id`, tako da je i redosled stavki iz iste porudžbine stabilan. Provereni redovi su:

| `order_id` | `line_no` | `order_date` | `unit_price` | `next_price` |
| ---------: | --------: | ------------ | -----------: | -----------: |
|      12198 |         2 | 2026-02-21   |        79.99 |        79.99 |
|      12199 |         1 | 2026-02-21   |        79.99 |        79.99 |
|      12225 |         1 | 2026-02-27   |        79.99 |        86.39 |
|      12280 |         4 | 2026-03-10   |        86.39 |       `NULL` |

Filter za datum nalazi se u istom upitu kao `LEAD`, pa window funkcija vidi samo redove iz tog opsega. Ako želiš da rezultat poslednjeg dana porediš sa narednom prodajom i izvan opsega datuma, prvo izračunaj `LEAD` u CTE-ju nad punom istorijom, a zatim u spoljnjem upitu filtriraj datume. Redosled filtriranja menja koje redove funkcija može da vidi.

## 9. Kumulativan broj porudžbina po prodavnici

`PARTITION BY` pokreće novu seriju za svaku prodavnicu. Najpre brojimo porudžbine po prodavnici i mesecu, a zatim sabiramo mesečne brojeve unutar prodavnice:

```sql
WITH monthly_store_orders AS (
    SELECT
        store_id,
        date_trunc('month', order_date)::date AS month_start,
        COUNT(*) AS order_count
    FROM orders
    WHERE status <> 'Cancelled'
      AND store_id IS NOT NULL
    GROUP BY
        store_id,
        date_trunc('month', order_date)::date
)
SELECT
    store_id,
    to_char(month_start, 'YYYY-MM') AS month,
    order_count,
    SUM(order_count) OVER (
        PARTITION BY store_id
        ORDER BY month_start
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_order_count
FROM monthly_store_orders
ORDER BY store_id, month_start;
```

Za prodavnicu 1 trenutni podaci počinju sa 21 porudžbinom u januaru 2025. i 13 u februaru; kumulativne vrednosti su zato 21, zatim 34. Kada počne prodavnica 2, `PARTITION BY store_id` započinje novu seriju, a zbir ne prenosi porudžbine prodavnice 1.

## 10. Važna granica: redovi naspram kalendarskih perioda

`ROWS BETWEEN 2 PRECEDING AND CURRENT ROW` broji dva prethodna reda u sortiranom rezultatu, a ne dva kalendarska meseca. Ako serija sadrži januar, mart i april, frame za april obuhvata mart i januar, jer su to dva prethodna reda.

U trenutno pripremljenoj Brightwater bazi prihodi postoje u svih 22 meseca od januara 2025. do oktobra 2026, pa frame od tri reda odgovara trima uzastopnim mesecima. U drugim podacima, ako mesec nema nijednu uključenu porudžbinu, red može izostati i `LAG()` će pokazati prethodni mesec sa podacima, ne nužno prethodni kalendarski mesec.

Ako poslovno pitanje zahteva po jedan red za svaki kalendarski mesec, čak i bez prodaje, prvo napravi kalendar, na primer PostgreSQL funkcijom `generate_series`, pa ga spoji sa agregatima. Zatim odluči da li prazan mesec treba da bude nula (`COALESCE`) ili nepoznata vrednost (`NULL`); te dve odluke daju različite proseke i stope rasta.

## 11. PostgreSQL u poređenju sa SQLite-om

| Tema           | SQLite primer                                        | PostgreSQL primer                                                                    |
| -------------- | ---------------------------------------------------- | ------------------------------------------------------------------------------------ |
| Mesečni ključ  | `strftime('%Y-%m', order_date)` vraća tekst          | `date_trunc('month', order_date)::date` vraća `date`                                 |
| Novčani tipovi | Brightwater vežba računa nad vrednostima tipa `REAL` | `unit_price` i `discount` su `numeric`                                               |
| Prosek         | Matematički obrazac je isti                          | `AVG(numeric)` vraća `numeric`                                                       |
| `LAG` i `LEAD` | Prethodni/sledeći red u sortiranom prozoru           | Isti koncept, uz PostgreSQL tipove i eksplicitan tie-breaker                         |
| Window frame   | `ROWS BETWEEN ...`                                   | Ista sintaksa; PostgreSQL podrazumeva `RANGE` kada je naveden `ORDER BY` bez frame-a |

SQLite radna kopija trenutno prikazuje januarski prihod `42859.71` kao `REAL`, dok PostgreSQL `numeric` upit vraća `42859.72`. To je konkretan primer zašto decimalni rezultat nije nužno identičan kada se jedna baza oslanja na približnu binarnu reprezentaciju, a druga na decimalni `numeric`; proveri tip i pravilo zaokruživanja pre poređenja finansijskih iznosa.

Prenosivi koncepti koje treba dobro savladati su agregacija pre window računanja, `OVER`, frame granice, `PARTITION BY`, `LAG`, `LEAD` i obrada nedostajućih vrednosti. PostgreSQL detalji za ovu lekciju su tipizovani `date`/`numeric` podaci, `date_trunc` i ponašanje peer redova u podrazumevanom `RANGE` frame-u.

## 12. Vežbe

SQL skripta sadrži sedam blokova: mesečni prihod, kumulativni zbir, pokretni i kumulativni prosek, demonstraciju peer redova i frame-a, `LAG` i procenat rasta, `LEAD` za cenu proizvoda 7 i kumulativne porudžbine po prodavnici. Uporedi rezultate sa SQLAlchemy primerom; obe vežbe su read-only.

Odgovori bez gledanja rešenja:

1. Zašto se prihod prvo grupiše po mesecu, a tek zatim koristi kao ulaz u window agregat?
2. Šta obuhvata `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW`?
3. Zašto prva dva reda pokretnog proseka mogu koristiti manje od tri vrednosti?
4. Kako se kumulativni prosek razlikuje od pokretnog proseka?
5. Zašto podrazumevani `RANGE` uključuje peers sa istom vrednošću u `ORDER BY`?
6. Šta vraća `LAG()` na prvom, a `LEAD()` na poslednjem redu?
7. Kako `NULLIF(previous_revenue, 0)` štiti izračun rasta?
8. Zašto `ROWS` ne garantuje tri kalendarska meseca kada meseci nedostaju?
9. Šta radi `PARTITION BY store_id` u kumulativnom zbiru?
10. Kako bi izračunao sledeću cenu izvan filtriranog datumskog opsega?

## 13. Veza sa SQLAlchemy 2.0

SQLAlchemy Core izražava mesečnu agregaciju kao CTE, a window funkcije pomoću `.over()`. `rows=(None, 0)` označava `UNBOUNDED PRECEDING` do `CURRENT ROW`; `rows=(-2, 0)` označava dva prethodna reda do trenutnog. Negativna granica predstavlja `PRECEDING`, `0` predstavlja `CURRENT ROW`, a `None` predstavlja neograničenu granicu.

```python
from decimal import Decimal

from sqlalchemy import Date, Numeric, func, literal, select
from sqlalchemy_postgresql_brightwater.models import Order, OrderItem

month_start = func.date_trunc("month", Order.order_date).cast(Date)
discount_factor = (
    literal(Decimal("1.00"), type_=Numeric(5, 2))
    - OrderItem.discount
)
line_revenue = OrderItem.quantity * OrderItem.unit_price * discount_factor

monthly_revenue = (
    select(
        month_start.label("month_start"),
        func.sum(line_revenue).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.status != "Cancelled")
    .group_by(month_start)
    .cte("monthly_revenue")
)

monthly_windows = select(
    monthly_revenue.c.month_start,
    func.round(monthly_revenue.c.revenue, 2).label("revenue"),
    func.round(
        func.sum(monthly_revenue.c.revenue).over(
            order_by=monthly_revenue.c.month_start,
            rows=(None, 0),
        ),
        2,
    ).label("running_total"),
    func.round(
        func.avg(monthly_revenue.c.revenue).over(
            order_by=monthly_revenue.c.month_start,
            rows=(-2, 0),
        ),
        2,
    ).label("moving_avg_3m"),
).order_by(monthly_revenue.c.month_start)
```

Za poređenje `LAG` i `LEAD`, SQLAlchemy koristi `func.lag(...)` i `func.lead(...)`, sa istim `order_by` i `partition_by` pravilima kao SQL. Kada se prethodna vrednost koristi u procentu rasta, CTE može da je izloži kao kolonu pre nego što se izračuna izraz sa `func.nullif()`. Za prodajne iznose koristi `Decimal` i PostgreSQL `Numeric`, ne Python `float`.

Pokreni [SQLAlchemy vežbu 11/02](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/02_running_totals_moving_averages_lag_lead.py) iz korena repozitorijuma koristeći `.venv/bin/python` i `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners`. Primer koristi `SessionLocal` iz read-only Brightwater paketa i ne menja bazu.
