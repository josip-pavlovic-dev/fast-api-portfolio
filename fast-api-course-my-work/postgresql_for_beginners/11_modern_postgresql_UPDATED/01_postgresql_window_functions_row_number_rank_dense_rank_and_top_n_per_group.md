# 01 — Prozorske funkcije u PostgreSQL-u: `ROW_NUMBER`, `RANK`, `DENSE_RANK` i Top-N po grupi

## Cilj lekcije

Tim merchandisinga želi da izdvoji dva najskuplja proizvoda iz svake kategorije. Potrebno je rangirati svaki proizvod, sačuvati sve redove do trenutka filtriranja i unapred odlučiti šta se dešava kada više proizvoda ima istu cenu.

U ovoj lekciji učiš šta je prozorska funkcija, kako `OVER` definiše prozor, kako `PARTITION BY` deli redove u nezavisne grupe, po čemu se razlikuju `ROW_NUMBER()`, `RANK()` i `DENSE_RANK()`, zašto se rezultat prozorske funkcije filtrira spoljnim upitom ili CTE-jem i kako se isti obrasci izražavaju u PostgreSQL-u i SQLAlchemy 2.0.

SQLite par je [lekcija 01 oblasti Moderni SQLite](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md). Ovde su primeri prilagođeni stvarnim PostgreSQL tipovima i Brightwater šemi.

## Bezbedna priprema

Svi SQL upiti u ovoj lekciji su `SELECT` upiti i čitaju postojeću bazu `brightwater_postgresql_practice` na PostgreSQL 19 portu `5433`. SQLAlchemy paket koristi read-only engine. Ova lekcija ne kreira, ne menja i ne briše objekte.

Poveži se sa bazom iz korena repozitorijuma:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Za izvršavanje cele SQL datoteke možeš koristiti `psql -f`; u SQLTools-u izaberi pojedinačnu naredbu i koristi **Run Selected Query**. Nije potreban poseban `.txt` CLI fajl: upiti su običan SQL, a `ROW_NUMBER()`, `RANK()`, `WITH` i `EXPLAIN` nisu `psql` meta-komande.

## 1. Šta je prozorska funkcija

**Prozorska funkcija** izračunava vrednost za svaki red koristeći i druge redove iz rezultata. Skup redova nad kojima funkcija računa zove se **prozor**. Za razliku od `GROUP BY`, prozorska funkcija ne sažima sve redove grupe u jedan red.

```sql
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS row_num
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 12;
```

Svaki proizvod ostaje u rezultatu i dobija svoj redni broj. U ovom upitu postoje dva različita redosleda: `ORDER BY` unutar `OVER` određuje kako se izračunava `row_num`, dok završni `ORDER BY` određuje kojim redom se redovi prikazuju.

```mermaid
flowchart LR
    A["Ulazni redovi"] --> B["OVER: prozor i redosled"]
    B --> C["Vrednost za svaki red"]
    C --> D["Redovi ostaju u rezultatu"]
    A --> E["GROUP BY i agregat"]
    E --> F["Jedan agregatni red po grupi"]
```

Kod agregata `GROUP BY category_id` tipično dobijaš jedan rezultatni red po kategoriji. Kod `AVG(unit_price) OVER (PARTITION BY category_id)` dobijaš svaki proizvod, uz dodatnu kolonu sa prosečnom cenom njegove kategorije. Prozorska funkcija i grupni agregat rešavaju različita pitanja, pa jedan nije zamena za drugi.

## 2. `OVER`, particije i redosled

Klauzula `OVER (...)` govori funkciji nad kojim skupom redova radi i kojim redosledom ih posmatra. Može sadržati `PARTITION BY`, `ORDER BY` i okvir prozora (_window frame_). Ova lekcija koristi prve dve komponente; okviri kao `ROWS BETWEEN` obrađuju se u sledećoj lekciji ove oblasti, u paru sa [SQLite lekcijom 02](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md), koja je posvećena tekućim zbirovima i pokretnim prosecima.

```sql
ROW_NUMBER() OVER (
    PARTITION BY category_id
    ORDER BY unit_price DESC, product_id
)
```

`PARTITION BY category_id` deli proizvode na prozore prema kategoriji. `ORDER BY unit_price DESC` sortira proizvode unutar svakog prozora od najskupljeg ka najjeftinijem. Kada se pređe na novu kategoriju, brojanje počinje ponovo.

`PARTITION BY` ne uklanja duplikate i ne sažima redove; samo određuje koje redove funkcija razmatra zajedno. Može se navesti više kolona, na primer `PARTITION BY store_id, customer_id`, kada rangiranje treba resetovati za svaku kombinaciju prodavnice i kupca.

## 3. `ROW_NUMBER()` i predvidiv redosled

`ROW_NUMBER()` dodeljuje svakom redu jedinstven broj počevši od 1. Ako su vrednosti po kojima se sortira jednake, baza i dalje mora da odredi koji red dobija manji broj. Bez dodatnog tie-breaker-a njihov međusobni redosled nije garantovan.

U Brightwater bazi `product_id` je jedinstven, pa je ovaj redosled stabilan:

```sql
ROW_NUMBER() OVER (
    ORDER BY unit_price DESC, product_id
)
```

Prvi kriterijum bira višu cenu, a drugi razrešava jednakosti pomoću stabilnog identifikatora. `product_id` se dodaje u prozor za `ROW_NUMBER()` zato što svaki proizvod treba da dobije poseban, ponovljiv broj.

## 4. `ROW_NUMBER()`, `RANK()` i `DENSE_RANK()`

Ove tri funkcije se razlikuju u načinu na koji tretiraju jednake vrednosti. PostgreSQL Brightwater podaci imaju dva proizvoda po ceni `249.00`, pa se njihova razlika može proveriti direktno:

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
    ) AS dense_rank
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 7;
```

Rezultat za prvih sedam proizvoda u trenutno pripremljenoj bazi:

| `product_name`           | `unit_price` | `row_num` | `rnk` | `dense_rank` |
| ------------------------ | -----------: | --------: | ----: | -----------: |
| Teak Dining Table 6 Seat |       899.00 |         1 |     1 |            1 |
| Coffee Table Oak         |       399.00 |         2 |     2 |            2 |
| Teak Garden Bench        |       349.00 |         3 |     3 |            3 |
| Copper Saucepan Set      |       249.00 |         4 |     4 |            4 |
| Bedside Table Walnut     |       249.00 |         5 |     4 |            4 |
| Outdoor Lounge Chair     |       229.00 |         6 |     6 |            5 |
| Fire Pit Steel           |       199.00 |         7 |     7 |            6 |

`ROW_NUMBER()` se ne ponavlja; proizvodima iste cene dodeljuje različite brojeve jer koristi `product_id` kao dodatni kriterijum. `RANK()` dodeljuje jednakim cenama isti rang, a zatim preskače rangove. `DENSE_RANK()` takođe daje jednake vrednosti za jednake cene, ali ne pravi prazninu u narednom rangu.

| Funkcija       | Rezultat za tie                          | Sledeća pozicija posle dve cene `249.00` |
| -------------- | ---------------------------------------- | ---------------------------------------: |
| `ROW_NUMBER()` | Svaki red dobija poseban broj            |                                        6 |
| `RANK()`       | Ista cena dobija isti rang               |                                        6 |
| `DENSE_RANK()` | Ista cena dobija isti rang, bez praznine |                                        5 |

Redosled unutar `OVER` određuje šta se smatra jednakim za rangiranje. Ako se u `RANK()` doda jedinstveni `product_id`, dve različite vrste proizvoda više neće biti tie, čak i ako im je cena ista. Zato `RANK()` i `DENSE_RANK()` u ovom primeru sortiraju samo po ceni, dok završni `ORDER BY` dodaje ID radi stabilnog prikaza.

## 5. Najvećih N redova po grupi

Za najviše dva proizvoda po kategoriji koristi se `ROW_NUMBER()` sa `PARTITION BY`, a zatim se rang filtrira u spoljnjem upitu:

```sql
WITH ranked_products AS (
    SELECT
        p.product_id,
        p.product_name,
        c.category_name,
        p.category_id,
        p.unit_price,
        ROW_NUMBER() OVER (
            PARTITION BY p.category_id
            ORDER BY p.unit_price DESC, p.product_id
        ) AS rn
    FROM products AS p
    JOIN categories AS c
        ON c.category_id = p.category_id
)
SELECT
    category_id,
    category_name,
    product_id,
    product_name,
    unit_price,
    rn
FROM ranked_products
WHERE rn <= 2
ORDER BY category_id, rn;
```

CTE `ranked_products` izračunava `rn` odvojeno za svaku kategoriju. Spoljni upit zatim vidi `rn` kao običnu kolonu i zadržava samo prva dva reda. U trenutno pripremljenoj Brightwater bazi rezultat ima 26 redova u 13 kategorija koje imaju proizvode; kategorija bez proizvoda nema red koji bi mogao biti rangiran.

Za kategoriju `Living Room`, prva dva proizvoda su `Coffee Table Oak` (`399.00`) i `Wall Mirror Round` (`149.00`). Ta vrednost je vezana za trenutno pripremljene podatke, a ne za samu definiciju window funkcije.

## 6. Zašto filter zahteva spoljašnji upit

Sledeći oblik nije validan:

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

PostgreSQL izračunava prozorske funkcije nakon `FROM`, `WHERE`, `GROUP BY` i `HAVING` faza upita. Kada se obrađuje `WHERE`, window vrednost još nije dostupna, pa alias `rn` ne može biti upotrebljen u tom `WHERE`-u. To nije greška u nazivu funkcije niti ograničenje samo SQLAlchemy-a; to je posledica redosleda obrade SQL upita.

CTE ili podupit pravi granicu između dva upita: unutrašnji deo računa window vrednost, a spoljašnji deo je filtrira. CTE je imenovani rezultat upita i ne znači da je trajna tabela napravljena u bazi.

```text
unutrašnji SELECT: izračunaj rn za svaki proizvod
        ↓
CTE ranked_products izlaže rn kao kolonu
        ↓
spoljni SELECT: WHERE rn <= 2
```

Isti obrazac se koristi za Top-N po kategoriji, najnovije porudžbine po kupcu i druge probleme u kojima se filtrira po rangu.

## 7. Kako tie menja značenje Top-N

Pre izbora funkcije preciziraj da li „top 2“ znači najviše dva reda ili prva dva nivoa vrednosti.

| Poslovno značenje                                                        | Funkcija i uslov    | Mogući broj redova po kategoriji |
| ------------------------------------------------------------------------ | ------------------- | -------------------------------: |
| Najviše dva konkretna proizvoda                                          | `ROW_NUMBER() <= 2` |                        Najviše 2 |
| Svi proizvodi u prva dva rang-vrednosna mesta, sa prazninama posle tie-a | `RANK() <= 2`       |              Može biti više od 2 |
| Svi proizvodi na dva najveća različita nivoa cene                        | `DENSE_RANK() <= 2` |              Može biti više od 2 |

Za listu „dva proizvoda po kategoriji“ `ROW_NUMBER()` je prirodan izbor kada se želi najviše dva reda. Za pitanje „svi proizvodi koji dele prva dva mesta“ odgovaraju `RANK()` ili `DENSE_RANK()`, ali poslovni zahtev mora odrediti koje značenje ranga je ispravno.

## 8. Najnovije tri porudžbine po kupcu

Isti obrazac radi i nad porudžbinama. `customer_id` deli kupce u prozore, a kombinacija datuma i ID-ja daje predvidiv redosled kada više porudžbina ima isti datum:

```sql
WITH ranked_orders AS (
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
FROM ranked_orders
WHERE rn <= 3
ORDER BY customer_id, rn;
```

U unutrašnjem upitu `customer_id IS NOT NULL` izbacuje redove koji ne pripadaju kupcu pre nego što se dodele redni brojevi. Zatim se najnoviji datum sortira prvi, a `order_id DESC` razrešava porudžbine sa istim datumom. Ako kupac ima manje od tri porudžbine, rezultat sadrži samo njegove postojeće redove.

Trenutna baza vraća 1.448 porudžbina za 496 kupaca koji imaju bar jednu porudžbinu. To je manje od `496 × 3`, jer neki kupci imaju manje od tri porudžbine.

## 9. PostgreSQL u poređenju sa SQLite-om

Osnovna sintaksa `ROW_NUMBER() OVER (...)`, `RANK()`, `DENSE_RANK()`, `PARTITION BY` i CTE obrasca je ista u PostgreSQL-u i SQLite-u. Najvažnije je razumeti prenosivu SQL semantiku: prozor ne sažima redove, tie pravila dolaze iz funkcije i izraza u `ORDER BY`, a window rezultat se filtrira u spoljnjem upitu.

PostgreSQL Brightwater šema koristi `numeric(10,2)` za `unit_price`, `date` za `order_date` i celobrojne primarne ključeve. SQLAlchemy zato vraća cenu kao Python `Decimal`, datum kao `datetime.date`, a identifikatore kao `int`; nemoj pretpostaviti da je svaka baza ili drajver mapira na iste Python tipove.

PostgreSQL podrazumevano stavlja `NULL` vrednosti na početak sortiranja `DESC` izraza (`NULLS FIRST`), dok SQLite za `DESC` raspoređuje `NULL` posle običnih vrednosti. Kolona `unit_price` u ovoj vežbi nije nullable, pa razlika ne utiče na rangiranje proizvoda. Ako rangiraš nullable izraz i želiš da nedostajuće vrednosti budu poslednje u oba sistema, navedi nameru eksplicitno, na primer `ORDER BY some_value DESC NULLS LAST`.

Za rezultate koji uključuju tie, uvek razdvoji kriterijume rangiranja od kriterijuma prikaza. Dodaj jedinstveni ID u `ROW_NUMBER()` ako želiš stabilan redni broj, ali ga nemoj dodati u `RANK()` ili `DENSE_RANK()` kada jednake cene treba da dele rang.

## 10. Vežbe i samoprovjera

Izvršivi primeri su u [SQL vežbi za lekciju 11/01](../sql/11_modern_postgresql_UPDATED/01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.sql) i [SQLAlchemy vežbi za lekciju 11/01](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.py). SQL fajl sadrži globalno rangiranje, poređenje tie funkcija, Top-2 po kategoriji, broj redova i Top-3 porudžbina po kupcu.

Samostalno proveri:

1. Zašto window funkcija ostavlja svaki ulazni red, dok `GROUP BY` obično vraća jedan red po grupi?
2. Koju ulogu imaju `PARTITION BY` i `ORDER BY` unutar `OVER`?
3. Koja je razlika između `ROW_NUMBER()`, `RANK()` i `DENSE_RANK()` kada su dve cene jednake?
4. Zašto dodavanje `product_id` u `RANK()` redosled uklanja tie između različitih proizvoda?
5. Zašto `WHERE rn <= 2` nije dozvoljen u istom nivou upita?
6. Kada Top-2 vraća više od dva reda po kategoriji?
7. Zašto je `order_id` koristan kao dodatni kriterijum za redosled porudžbina sa istim datumom?
8. Šta se dešava ako kategorija nema nijedan proizvod ili kupac ima manje od tri porudžbine?

Za ovu lekciju temeljno savladaj prenosivi obrazac `OVER` + `PARTITION BY` + `ORDER BY`, razliku između rang-funkcija, stabilne tie-breaker-e i CTE filtriranje. PostgreSQL detalj koji treba zapamtiti u praksi jeste eksplicitno uređivanje `NULL` vrednosti kada su rangirani izrazi nullable.

## 11. Veza sa SQLAlchemy 2.0

SQLAlchemy Core gradi window izraz pomoću `func` i `.over()`. `func.row_number()` predstavlja PostgreSQL `ROW_NUMBER()`, `partition_by` prenosi particiju, `order_by` definiše redosled, a `.label("rn")` daje rezultatu ime kolone.

```python
from sqlalchemy import func, select
from sqlalchemy_postgresql_brightwater.models import Product

row_number = (
    func.row_number()
    .over(
        partition_by=Product.category_id,
        order_by=(Product.unit_price.desc(), Product.product_id),
    )
    .label("rn")
)

ranked_products = (
    select(
        Product.product_id,
        Product.product_name,
        Product.category_id,
        Product.unit_price,
        row_number,
    )
    .cte("ranked_products")
)

top_two = (
    select(ranked_products)
    .where(ranked_products.c.rn <= 2)
    .order_by(ranked_products.c.category_id, ranked_products.c.rn)
)
```

Filtriranje se namerno radi nad `ranked_products.c.rn`, a ne nad `row_number` u istom SELECT-u. Time SQLAlchemy generiše istu granicu CTE/spoljnog upita kao SQL verzija. Za rangiranje tie vrednosti koristi `func.rank().over(order_by=Product.unit_price.desc())` ili `func.dense_rank().over(order_by=Product.unit_price.desc())`.

Pokreni primer iz korena repozitorijuma sa `.venv/bin/python` i `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners`, kako je opisano u [README-u SQLAlchemy Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md). Primer koristi postojeće modele i read-only sesiju; nemoj pozivati `Base.metadata.create_all()` nad Brightwater bazom.
