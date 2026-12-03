# 01 - Window funkcije 1: `ROW_NUMBER`, `RANK`, `DENSE_RANK` i Top-N po grupi

## Cilj lekcije

Tim merchandisinga želi top 2 najskuplja proizvoda iz svake kategorije.

Zadatak je istovremeno praktičan i tipičan za SQL intervjue:

- ne sme se obrisati ili sumirati redove;
- svaka kategorija mora biti obrađena nezavisno;
- redovi moraju imati predvidiv redosled;
- tie brojevi moraju biti tretirani prema izabranom pravilu;
- samo prvi N redova svake grupe sme biti vraćeno.

U ovoj lekciji učiš:

- šta je window funkcija;
- razliku između agregata i window funkcije;
- osnovni `OVER (...)` i redosled prozora;
- `ROW_NUMBER()`;
- `RANK()`;
- `DENSE_RANK()`;
- `PARTITION BY`;
- filter sa CTE zbog redosleda SQL klauzula;
- Top-N po grupi;
- poslednje tri porudžbine po kupcu;
- SQLAlchemy 2.0 izvršavanje i tipove rezultata.

Prethodna lekcija: [07 - Pogledi i okidači](../10_building_and_changing_data_UPDATED/07_views_and_triggers.md).

Sledeća lekcija: `02 - Running totals, moving averages i lag/lead`.

Materijal je napravljen prema [transkriptu](../transcripts/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/4%20Modern%20SQLite/31_window_functions_1.sql).

---

## 1. Proveri Brightwater radnu kopiju

Iz korena repozitorijuma pokreni read-only:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Window funkcije čitaju podatke i ne menjaju bazu. Ipak, prikazani brojevi zavise od trenutnog sadržaja radne kopije.

Trenutno je u radnoj kopiji 60 proizvoda.

---

## 2. Šta je window funkcija

Window funkcija računa vrednost za svaki red koristeći skup povezanih redova koji se zove **window** ili prozor.

Uobičajeno:

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC
    ) AS rn
FROM products;
```

Rezultat i dalje ima svaki proizvod.

`ROW_NUMBER()` ne skuplja redove u jedan rezultat; dodeljuje broj svakom produktu.

Mentalni model je:

```text
SELECT redove
    -> odredi prozor
    -> proveri redosled u prozoru
    -> izračunaj vrednost po svakom redu
    -> ostavi sve redove u izlazu
```

Ovo je glavna razlika od agregata sa `GROUP BY`:

| Operacija          | Broj izlaznih redova           |
| ------------------ | ------------------------------ |
| `GROUP BY` agregat | jedan red po grupi             |
| window funkcija    | svaki ulazni red ostaje u redu |

Primer:

```sql
SELECT category_id, AVG(unit_price)
FROM products
GROUP BY category_id;
```

vratiće jednu vrednost po kategoriji.

Window primer:

```sql
SELECT product_name, AVG(unit_price) OVER (
    PARTITION BY category_id
) AS category_average
FROM products;
```

održava svaki proizvod i prikazuje njegovu prosečnu kategorijsku cenu.

---

## 3. `OVER`

`OVER (...)` definiše prozor window funkcije.

Najjednostavniji primer je celokupan prozor:

```sql
SELECT
    product_name,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC
    ) AS rn
FROM products;
```

`OVER` može imati:

```text
PARTITION BY
    -> podeli redove u grupe

ORDER BY
    -> odredi redosled unutar prozora

frame
    -> ograniči koji deo grupa se uključuje
```

Prva lekcija koristi `PARTITION BY` i `ORDER BY`.

Frame, kao `ROWS BETWEEN ...` i `RANGE`, je tema za sledeću lekciju o kumulativnim sumama i prozorima.

---

## 4. `ROW_NUMBER()`

```sql
ROW_NUMBER() OVER (
    ORDER BY unit_price DESC
) AS rn
```

`ROW_NUMBER()` dodeljuje jedinstven broj svakom redu u prozoru počevši od 1.

Ne ponavlja se.

Primer:

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC
    ) AS rn
FROM products
ORDER BY rn
LIMIT 12;
```

Najskuplji proizvod dobija rn 1.

Sledeći dobija 2.

Ako dva proizvoda imaju istu cenu, `ROW_NUMBER()` mora izabrati jedan tie-breaker. Bez dodatnog ključnog polja, red u tie poziciji nije stabilno određen.

Dodaj:

```sql
ORDER BY unit_price DESC, product_id
```

kada želiš predvidiv broj u jednakim cenama.

Stabilan redosled je važan kada je `LIMIT`, straničenje ili top-N deo izvođenja.

---

## 5. Poređenje ranking funkcija

---

Tri funkcije daju različit rezultat za jednake vrednosti.

### `ROW_NUMBER`

---

Svaki red dobija jedinstven broj:

```text
1, 2, 3, 4, 5, 6
```

Ne ponavlja se.

### `RANK`

---

Jednake vrednosti imaju isti rang:

```text
1, 2, 4, 4, 6
```

Posle dva reda na rangu 4, sledeći rang preskače 5 i dobija 6.

### `DENSE_RANK`

Jednake vrednosti imaju isti rang bez praznih rangova:

```text
1, 2, 4, 4, 5
```

Posle dva reda na rangu 4, sledeći rang dobija 5.

---

### Poređenje na jednakim vrednostima

Primer upita:

```sql
SELECT
    product_name,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS row_num,
    RANK() OVER (
        ORDER BY unit_price DESC
    ) AS rnk,
    DENSE_RANK() OVER (
        ORDER BY unit_price DESC
    ) AS dense
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 15;
```

Ako dva proizvoda imaju istu cenu 249, provera može pokazati:

| product_name         | unit_price | row_num | rnk | dense |
| -------------------- | ---------: | ------: | --: | ----: |
| Bedside Table Walnut |        249 |       4 |   4 |     4 |
| Copper Saucepan Set  |        249 |       5 |   4 |     4 |

Izabrani redosled `ROW_NUMBER` zavisi od `product_id` i po potrebi imena.

`RANK` i `DENSE_RANK` gledaju iste vrednosti cene i ne koriste `ROW_NUMBER` u tie-breakeru.

---

### Kada koju funkciju izabrati

| Cilj                                       | Funkcija                    |
| ------------------------------------------ | --------------------------- |
| Tačno jedan broj po redu                   | `ROW_NUMBER()`              |
| Takmičarski rang sa prazninama posle tie-a | `RANK()`                    |
| Rang bez praznina                          | `DENSE_RANK()`              |
| Top N redova po grupi                      | Obično `ROW_NUMBER()`       |
| Svi redovi koji dele maksimum              | `RANK()` ili `DENSE_RANK()` |

Za „top 2 proizvoda po kategoriji“ obično koristiš `ROW_NUMBER`, jer želiš najviše dva reda po kategoriji čak i kad cene budu jednake.

Za „svi proizvodi sa najvećim stanjem“ koristiš `RANK` ili `DENSE_RANK`, zavisno od željenog broja.

---

## 6. `PARTITION BY`

Bez particije:

```sql
ROW_NUMBER() OVER (
    ORDER BY unit_price DESC
)
```

broji ceo rezultat kao jedan prozor.

Sa particijom:

```sql
ROW_NUMBER() OVER (
    PARTITION BY category_id
    ORDER BY unit_price DESC
)
```

broj počinje ponovo za svaku kategoriju.

Mentalni model:

```text
proizvod
    -> pronađi category_id
    -> sortira samo tu kategoriju po ceni
    -> odredi redni broj u toj grupi
```

Rezultat nije agregiran.

Svaki proizvod ostaje u rezultatu.

---

### Primer particije

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        PARTITION BY category_id
        ORDER BY unit_price DESC, product_id
    ) AS rn
FROM products;
```

Svaka kategorija počinje sa rn = 1.

Proizvod sa najvećom cenom u kategoriji dobija rn = 1.

Sledeći dobija rn = 2.

Prelazak u novu kategoriju ponovo resetuje rn na 1.

---

## 7. Zadatak top N po grupi

Tim želi top 2 proizvoda iz svake kategorije.

Prvo formiraj window funkciju:

```sql
WITH ranked AS (
    SELECT
        product_name,
        category_id,
        unit_price,
        ROW_NUMBER() OVER (
            PARTITION BY category_id
            ORDER BY unit_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT *
FROM ranked
WHERE rn <= 2
ORDER BY category_id, rn;
```

Zašto nije moguće:

```sql
WHERE rn <= 2
```

u istom `SELECT`-u gde je `rn` izračunat?

SQLite SQL redosled logičkog procesiranja je:

```text
FROM
WHERE
GROUP BY
HAVING
SELECT
WINDOW
DISTINCT
ORDER BY
LIMIT
```

Window funkcija se izračunava nakon `WHERE`.

Rezultatski alias `rn` nije postojeć kolonski naziv u izvornoj tablici u fazi `WHERE`.

Zato:

```sql
WHERE rn <= 2
```

daje grešku:

```text
misuse of aliased window function rn
```

---

### 7.1 Zašto CTE rešava problem

CTE `ranked` ostavlja window funkciju kao normalnu kolonu u sledećem upitu:

```sql
WITH ranked AS (
    SELECT ..., ROW_NUMBER() OVER (...) AS rn
    FROM products
)
SELECT *
FROM ranked
WHERE rn <= 2;
```

Logički redosled je razdvojen:

```text
1. CTE calculates rn
2. Outer query filters rn
```

CTE ne dodaje fizičke podatke u bazu.

Ne mora postojati kao trajna tabela.

Može se ponovo koristiti u sledećem upitu.

---

### 7.2 Rezultat top 2 po kategoriji

U Brightwater radnoj kopiji upit vraća 26 redova jer postoji 13 kategorija, po dve pozicije po kategoriji.

Primer kategorije 2:

| category_id | product_name      | unit_price |  rn |
| ----------: | ----------------- | ---------: | --: |
|           2 | Coffee Table Oak  |        399 |   1 |
|           2 | Wall Mirror Round |        149 |   2 |

Najskuplji rezultat u kategoriji 2 nije isti kao najskuplji u celoj bazi.

Za kategoriju 12:

```text
Teak Dining Table 6 Seat - 899
Teak Garden Bench - 349
```

TOP N se računa unutar svake grupe.

---

## 8. Ties i stabilan redosled

---

Tie pravi dvostruki izbor:

```sql
RANK
DENSE_RANK
ROW_NUMBER
```

i tie-breaker redosled.

Za top-N koriste se tri različita pravila:

### Pravilo A: najviše dva reda po kategoriji

---

```sql
ROW_NUMBER() ... rn <= 2
```

Ako postoje četiri proizvoda iste cene, uzima samo dva reda po kriterijumu tie-breakera.

### Pravilo B: svi proizvodi sa dva najveća ranga

---

```sql
RANK() ... <= 2
```

Može vratiti više od dva proizvoda ako više vrednosti ima isti rang.

### Pravilo C: prva dva različita nivoa cene

```sql
DENSE_RANK() ... <= 2
```

Ako postoji više proizvoda na svakoj od dve cene, svi mogu biti vraćeni.

Što se tiče top-N po grupi, najčešće je `ROW_NUMBER`, jer je broj redova jasna poslovna odluka.

---

## 9. Dodatni redosled u ceni

U produkcionom upitu:

```sql
ORDER BY unit_price DESC, product_id
```

definiše:

- prvo cenu opadajuće;
- zatim stabilan ID rastuće.

Ako je isti proizvod u jednoj kategoriji, `product_id` ga jedinstveno identifikuje i preuzima u vezi sa tie.

Bez `product_id`, dva ista cena mogu promeniti redosled u zavisnosti od izvršavanja i planiranja upita.

---

## 10. Važan redosled klauzula

Za window upit sa filterom:

```sql
SELECT
    ...
FROM
    ...
WHERE
    ...
WINDOW
    ...
GROUP BY
    ...
HAVING
    ...
ORDER BY
    ...
LIMIT
    ...
```

Logički poredak je praktičnije zapamtiti kao:

```text
FROM
WHERE
GROUP BY
HAVING
SELECT
WINDOW
DISTINCT
ORDER BY
LIMIT
```

`WHERE rn <= 2` ne vidi aliase iz `SELECT` liste.

Zato se koristi CTE:

```sql
WITH ranked AS (...)
SELECT ...
WHERE rn <= 2;
```

---

## 11. Top 3 poslednje porudžbine po kupcu

Zadatak iz transkripta:

```sql
WITH ranked AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date DESC, order_id DESC
        ) AS rn
    FROM orders
    WHERE customer_id IS NOT NULL
)
SELECT
    customer_id,
    order_id,
    order_date,
    rn
FROM ranked
WHERE rn <= 3
ORDER BY customer_id, rn;
```

U radnoj kopiji ima 496 kupaca sa barem jednom porudžbinom i top-3 upit pokriva ih sve.

Primer prvih kupaca:

| customer_id | order_id | order_date |  rn |
| ----------: | -------: | ---------- | --: |
|           1 |    13243 | 2026-09-22 |   1 |
|           1 |    13239 | 2026-09-21 |   2 |
|           1 |    13073 | 2026-08-15 |   3 |
|           2 |    12752 | 2026-06-10 |   1 |
|           2 |    12535 | 2026-05-04 |   2 |
|           2 |    12498 | 2026-04-27 |   3 |

Redosled je stabilan jer se datum i ID posmatraju kao tie-breaker.

Ako kupac ima tri porudžbine sa istim datumom, `order_id DESC` određuje koji je najnoviji prvi.

Ako neki kupac ima manje od tri porudžbine, `rn` nema redove preko broja koje stvarno postoje.

---

## 12. SQLAlchemy 2.0

SQLAlchemy Core može da napravi isti window upit koristeći SQLite funkcije i SQLAlchemy window API.

Najjednostavnije je koristiti `func.row_number()` i `.over(...)`:

```python
from sqlalchemy import func, select

rn = (
    func.row_number()
    .over(
        partition_by=Product.category_id,
        order_by=(Product.unit_price.desc(), Product.product_id),
    )
    .label("rn")
)
```

Kompletan upit:

```python
statement = select(
    Product.product_name,
    Product.category_id,
    Product.unit_price,
    rn,
)
```

Da bismo filtrirali rn u istoj tabeli, možemo koristiti CTE:

```python
ranked = statement.cte("ranked")

top_two = (
    select(ranked)
    .where(ranked.c.rn <= 2)
    .order_by(ranked.c.category_id, ranked.c.rn)
)
```

Sa `Session`:

```python
with SessionLocal() as session:
    for row in session.execute(top_two):
        print(tuple(row))
```

`ranked.c.rn` je kolona CTE rezultata.

Nemoj pokušati:

```python
select(...).where(rn <= 2)
```

u istom upitu, jer SQLAlchemy može generirati window funkciju u WHERE ili nevalidan SQL zavisno od klauzule.

Koristi CTE kao u SQL-u.

---

### 12.1 `row_number`, `rank` i `dense_rank`

U SQLAlchemy:

```python
row_num = func.row_number().over(
    order_by=Product.unit_price.desc()
).label("row_num")

rank = func.rank().over(
    order_by=Product.unit_price.desc()
).label("rnk")

dense_rank = func.dense_rank().over(
    order_by=Product.unit_price.desc()
).label("dense")
```

`func.rank()` i `func.dense_rank()` su generičke funkcije.

SqlAlchemy ih prevodi u SQLite `RANK()` i `DENSE_RANK()`.

Tip rezultata je uobičajeno `int`, ali proveri ga kroz `Row` i ne pretpostavljaj da je Python tip garantovan bez realnog rezultatnog upita.

---

### 12.2 Top 3 porudžbine po kupcu

SQLAlchemy oblik:

```python
rn = (
    func.row_number()
    .over(
        partition_by=Order.customer_id,
        order_by=(Order.order_date.desc(), Order.order_id.desc()),
    )
    .label("rn")
)

ranked = (
    select(
        Order.customer_id,
        Order.order_id,
        Order.order_date,
        rn,
    )
    .where(Order.customer_id.is_not(None))
    .cte("ranked")
)

top_three = (
    select(ranked)
    .where(ranked.c.rn <= 3)
    .order_by(ranked.c.customer_id, ranked.c.rn)
)
```

Ovo je isti obrazac kao SQL:

```text
izračunaj rn u CTE
    -> filtriraj rn u spoljnjem upitu
```

---

## 13. PostgreSQL razlike

PostgreSQL i SQLite podržavaju isti osnovni obrazac:

```sql
ROW_NUMBER() OVER (
    PARTITION BY category_id
    ORDER BY unit_price DESC
)
```

razlika nije u logici prozora već u tipu, planu i redosledu.

PostgreSQL ima:

- sofisticiraniji query planner;
- bolje indexiranje po particijama i sortiranju;
- poseban `FILTER` rad sa agregatima;
- upotrebu materializacije u složenijim planovima;
- strožiju tipizaciju i veliko user-level izvođenje;
- isti `ROW_NUMBER`, `RANK`, `DENSE_RANK` i CTE obrazac.

Pravilo top-N ostaje:

```text
izračunaj row_number u CTE
    -> filtriraj nakon window izračuna
```

SQLAlchemy 2.0 kod može ostati isti strukturalno, ali PostgreSQL mora testirati:

- ID tip;
- redosled teksta i datuma;
- index plan;
- količinu redova;
- nullability i null redosled.

---

## 14. Vežbe

Sve vežbe pokreni na Brightwater radnoj kopiji samo za čitanje.

---

### 14.1 Globalni broj proizvoda

Napiši upit:

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS rn
FROM products
ORDER BY rn
LIMIT 12;
```

Prvi red u radnoj kopiji je Teak Dining Table 6 Seat sa 899.

---

### 14.2 `ROW_NUMBER`, `RANK`, `DENSE_RANK`

Uporedi tri funkcije:

```sql
SELECT
    product_name,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS row_num,
    RANK() OVER (
        ORDER BY unit_price DESC
    ) AS rnk,
    DENSE_RANK() OVER (
        ORDER BY unit_price DESC
    ) AS dense
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 15;
```

Obrati pažnju na vrednosti 249 i razliku među tri rezultata.

---

### 14.3 Pogrešan filter u istom upitu

Namerno pokušaj:

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        PARTITION BY category_id
        ORDER BY unit_price DESC, product_id
    ) AS rn
FROM products
WHERE rn <= 2;
```

Očekivana greška je misuse of aliased window function.

Zatim ispravi preko CTE.

---

### 14.4 Top 2 po kategoriji

```sql
WITH ranked AS (
    SELECT
        product_name,
        category_id,
        unit_price,
        ROW_NUMBER() OVER (
            PARTITION BY category_id
            ORDER BY unit_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT
    category_id,
    product_name,
    unit_price,
    rn
FROM ranked
WHERE rn <= 2
ORDER BY category_id, rn;
```

Očekivani broj redova je 26 u trenutnoj radnoj kopiji.

Svaka kategorija je predstavljena sa najviše dva reda.

---

### 14.5 Top 3 porudžbine po kupcu

```sql
WITH ranked AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date DESC, order_id DESC
        ) AS rn
    FROM orders
    WHERE customer_id IS NOT NULL
)
SELECT
    customer_id,
    order_id,
    order_date,
    rn
FROM ranked
WHERE rn <= 3
ORDER BY customer_id, rn;
```

Radna kopija ima 496 kupaca sa barem jednom porudžbinom.

Kupci sa manje od tri porudžbine imaju samo stvarne redove.

Kupci sa više od tri imaju samo top tri.

---

### 14.6 SQLAlchemy vežba

Izvršivi zadatak mora:

1. otvarati Brightwater read-only engine;
2. koristiti `func.row_number()` i `.over(...)`;
3. napraviti CTE za top 2 po kategoriji;
4. filtrirati `rn <= 2` u spoljnjem upitu;
5. napraviti drugi CTE za top 3 porudžbine po kupcu;
6. uporediti `ROW_NUMBER`, `RANK` i `DENSE_RANK`;
7. ispisati broj redova i nekoliko primera.

Rešenja:

- [SQL vežba za lekciju 11/01](../playground/sql/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.sql)
- [SQLAlchemy vežba za lekciju 11/01](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.py)

---

## 15. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta je window funkcija i čemu se razlikuje od agregata?
2. Šta `OVER` definiše?
3. Kako `PARTITION BY` resetuje redni broj?
4. Kada koristiš `ROW_NUMBER` umesto `RANK`?
5. Kada koristiš `RANK` umesto `DENSE_RANK`?
6. Zašto top-N filter ne može u istom upitu preko aliasa?
7. Kako CTE rešava top-N problem?
8. Kako stabilizuješ tie upit?
9. Kako se top 3 porudžbine dobijaju po kupcu?
10. Kako se isti obrazac piše u SQLAlchemy 2.0?

---
