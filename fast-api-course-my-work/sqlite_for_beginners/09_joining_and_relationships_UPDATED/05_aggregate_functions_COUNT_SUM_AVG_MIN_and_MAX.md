# 05 — Agregatne funkcije: COUNT, SUM, AVG, MIN i MAX

## Cilj lekcije

U prethodnim lekcijama rezultat je uglavnom imao po jedan red za svaki red ili kombinaciju redova iz tabela. Agregatne funkcije sabijaju više ulaznih vrednosti u sažet rezultat:

- `COUNT()` broji redove ili nenulte vrednosti;
- `SUM()` sabira vrednosti;
- `AVG()` računa aritmetičku sredinu;
- `MIN()` i `MAX()` pronalaze najmanju i najveću vrednost.

Koristićemo `order_items`, `stores` i `orders` iz Brightwater baze da bismo izračunali broj stavki, prodate jedinice, prodaju, prosečne cene i broj kupaca. Posebnu pažnju posvetićemo `NULL` vrednostima, jer one menjaju i brojilac i imenilac agregacije.

Prethodna lekcija: [SELF JOIN i CROSS JOIN](./04_self_joins_and_cross_joins.md).

Sledeća lekcija: [GROUP BY, HAVING i GROUP_CONCAT](./06_GROUP_BY_HAVING_and_group_concat.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/18_aggregates.sql>). Za opširniji uvod u prazne skupove, tipove i dodatne rubne slučajeve pogledaj [lekciju o agregatima u oblasti 06](../06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.md). Rešeni primeri ove lekcije su u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql); baza je proverena read-only.

---

## 1. Kako rade agregatne funkcije?

Agregat prima vrednosti iz skupa ulaznih redova i izračunava rezultat. Bez `GROUP BY`, svi redovi koji prođu `WHERE` uslov pripadaju jednoj grupi, pa upit vraća jedan rezultatni red — čak i kada u tom redu ima više različitih agregatnih kolona.

```sql
SELECT
    COUNT(*) AS row_count,
    SUM(quantity) AS units
FROM order_items;
```

Ovaj upit ne vraća 6826 redova stavki: vraća jedan red sa brojem ulaznih redova i zbirom količina. U sledećoj lekciji `GROUP BY` će podeliti ulaz u više grupa, pa ćemo dobiti po jedan agregatni rezultat za svaku grupu.

`WHERE` filtrira ulazne redove **pre** nego što agregat računa rezultat. `ORDER BY` sortira izlazne redove; on ne menja koje vrednosti ulaze u zbir ili prosek. `HAVING`, koji filtrira grupe prema agregatnom rezultatu, obrađuje se uz `GROUP BY`.

| Oblik               | Šta računa                                                    |
| ------------------- | ------------------------------------------------------------- |
| `COUNT(*)`          | Sve ulazne redove, uključujući one čije kolone sadrže `NULL`. |
| `COUNT(X)`          | Redove u kojima izraz `X` nije `NULL`.                        |
| `COUNT(DISTINCT X)` | Različite vrednosti izraza `X` koje nisu `NULL`.              |
| `SUM(X)`            | Zbir vrednosti `X` koje nisu `NULL`.                          |
| `AVG(X)`            | Aritmetičku sredinu vrednosti `X` koje nisu `NULL`.           |
| `MIN(X)` / `MAX(X)` | Najmanju / najveću vrednost `X` koja nije `NULL`.             |

`NULL` nije nula, prazan tekst ili „vrednost koja se može ignorisati po želji“. Svaka funkcija ima svoje pravilo za njega; najvažniji izuzetak za početak je da `COUNT(*)` broji red bez obzira na `NULL`, dok ostale navedene funkcije zanemaruju `NULL` argumente.

---

## 2. Broj stavki, jedinice i zbir prodaje

Izveštaj za upravu traži ukupan broj redova stavki, ukupnu količinu i osnovne statistike cena:

```sql
SELECT
    COUNT(*) AS order_lines,
    SUM(quantity) AS units,
    ROUND(SUM(quantity * unit_price * (1 - discount)), 2) AS sales,
    ROUND(AVG(unit_price), 2) AS average_line_price,
    MIN(unit_price) AS minimum_line_price,
    MAX(unit_price) AS maximum_line_price
FROM order_items;
```

U proveravanoj kopiji rezultat je:

| order_lines | units |      sales | average_line_price | minimum_line_price | maximum_line_price |
| ----------: | ----: | ---------: | -----------------: | -----------------: | -----------------: |
|        6826 | 17067 | 1135477.02 |              67.33 |               12.0 |              899.0 |

Kako čitati izraze:

- `COUNT(*)` broji redove u `order_items` — ovde linije porudžbina, a ne broj porudžbina.
- `SUM(quantity)` sabira količine, zato je 17067 veće od 6826 redova stavki.
- `SUM(quantity * unit_price * (1 - discount))` računa prodaju posle popusta na svaku stavku. U ovoj bazi popust je razlomak: `0.10` znači 10%, pa se plaćeni deo cene računa kao `1 - discount`.
- `AVG(unit_price)` računa prosečnu jediničnu cenu po **redu stavke**. Ne uzima u obzir količinu kao težinu i ne primenjuje popust.
- `MIN` i `MAX` traže najmanju i najveću jediničnu cenu stavke; ne sabiraju cenu sa količinom.

`ROUND(..., 2)` zaokružuje izračunatu numeričku vrednost na dve decimale radi prikaza. Ne pretvara je u tekst sa garantovano dve završne nule i ne čini binarnu `REAL` aritmetiku tačnom decimalnom aritmetikom.

### Razlika u transkriptu: maksimum cene

Transkript navodi da je najveća cena `$809`. Pokretanjem istog `MAX(unit_price)` nad Brightwater radnom kopijom dobijamo **899**; taj iznos pripada `Teak Dining Table 6 Seat`. Zato je u ovom materijalu prikazan rezultat proverene kopije, ne vrednost iz transkripta. Ako se koristi druga verzija baze, ponovo pokreni upit jer se agregatni rezultati zavise od podataka.

### Prosek po redu naspram proseka po jedinici

`AVG(unit_price)` daje prosečnu cenu reda stavke; svaki red ima jednaku težinu. Ako želiš prosečan iznos plaćen **po jedinici**, koristi ponderisani izračun:

```sql
SELECT
    AVG(unit_price) AS average_line_price,
    SUM(quantity * unit_price * (1 - discount)) / SUM(quantity) AS weighted_paid_per_unit
FROM order_items;
```

U ovoj kopiji je prosek po redu približno `67.33`, a ponderisani plaćeni iznos po jedinici približno `66.53`. To su različiti pokazatelji, ne različita zaokruživanja istog izračuna.

---

## 3. AVG i NULL: primer veličine prodavnica

Šest prodavnica ima kolonu `sq_ft`, ali veličina prodavnice u Čikagu nije zabeležena:

```sql
SELECT
    COUNT(*) AS store_rows,
    COUNT(sq_ft) AS sizes_present,
    SUM(sq_ft) AS known_square_feet,
    AVG(sq_ft) AS average_known_size,
    SUM(sq_ft) / 6.0 AS total_divided_by_six
FROM stores;
```

U proveravanoj kopiji rezultat je `6 | 5 | 57000 | 11400 | 9500`.

- `COUNT(*) = 6`: postoji šest redova prodavnica.
- `COUNT(sq_ft) = 5`: samo pet redova imaju zabeleženu površinu.
- `AVG(sq_ft) = 11400`: SQLite sabira pet poznatih površina i deli sa pet, jer `AVG` ignoriše `NULL`.
- `SUM(sq_ft) / 6.0 = 9500`: zbir poznatih površina deli se sa šest, uključujući broj prodavnica sa nedostajućom površinom u ručno zadatom imeniocu.

Ova dva proseka odgovaraju različitim pretpostavkama. `11400` je prosek poznatih veličina. `9500` je prosek šest vrednosti samo ako se nepoznata veličina računa kao nula. Bez takvog poslovnog pravila ne treba predstavljati `NULL` kao nulu; nepoznata vrednost nije dokaz da je površina prodavnice nula.

Uopšteno, imenilac za prosek treba da bude broj vrednosti koje stvarno učestvuju u tom proseku. Koristi `AVG(kolona)` kada želiš da SQLite to uradi automatski. Ručni `SUM(kolona) / broj` može promeniti značenje, a delilac sa `.0` obezbeđuje realno deljenje kada su ulazni brojevi celi.

---

## 4. COUNT(\*) naspram COUNT(kolone) i COUNT(DISTINCT ...)

Koliko porudžbina ima kupca, i koliko različitih kupaca se pojavljuje u tabeli `orders`?

```sql
SELECT
    COUNT(*) AS all_orders,
    COUNT(customer_id) AS orders_with_customer,
    COUNT(DISTINCT customer_id) AS unique_customers_in_orders
FROM orders;
```

U proveravanoj kopiji rezultat je `3413 | 2941 | 496`.

- `COUNT(*)` broji svih 3413 redova porudžbina.
- `COUNT(customer_id)` broji samo redove gde `customer_id` nije `NULL`; ovde je 2941.
- `COUNT(DISTINCT customer_id)` broji različite nenulte ID-jeve kupaca; ponovljene porudžbine istog kupca ne povećavaju rezultat. Ovde ih je 496.

`COUNT(DISTINCT customer_id)` ne znači „broj redova u tabeli customers“. Broji jedinstvene ID-jeve koji se pojavljuju u filtriranom skupu `orders`; kupac bez porudžbine ne ulazi u taj skup. Ako ti treba broj svih kupaca, broji redove iz `customers`.

`DISTINCT` unutar agregata menja koje **vrednosti** funkcija prima, ne uklanja redove iz tabele i ne popravlja slučajno umnožavanje nastalo pogrešnim `JOIN`-om. Na primer, `SUM(DISTINCT quantity)` sabira različite količine jednom; to obično nije isto što i ukupna prodata količina.

---

## 5. Zadatak iz transkripta: proizvod 7

Da saberemo količine prodate za Dutch Oven 6qt i izračunamo prosečan popust po redu stavke:

```sql
SELECT
    p.product_id,
    p.product_name,
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units_sold,
    AVG(oi.discount) AS average_discount_fraction,
    ROUND(AVG(oi.discount) * 100, 2) AS average_discount_percent
FROM order_items AS oi
INNER JOIN products AS p
    ON p.product_id = oi.product_id
WHERE p.product_id = 7
GROUP BY p.product_id, p.product_name;
```

U proveravanoj kopiji proizvod 7 je `Dutch Oven 6qt`; rezultat ima 89 linija, 199 prodatih jedinica i prosečan popust po liniji od približno `2.08%`. `AVG(discount)` računa prosek od 89 vrednosti popusta — svaki red stavke ima jednaku težinu.

Ako je poslovno pitanje prosečan popust **po jedinici**, to je drugačiji, ponderisani izračun:

```sql
SUM(oi.quantity * oi.discount) / SUM(oi.quantity)
```

Za proizvod 7 je prosek po jedinici približno `1.66%`. Nemoj menjati prosek po liniji u ponderisani prosek, ili obrnuto, dok ne odrediš šta konkretan izveštaj treba da meri.

---

## 6. Prazan skup, NULL i tipovi rezultata

Agregatni upit bez `GROUP BY` vraća jedan rezultatni red čak i kada `WHERE` ne pronađe nijedan ulazni red:

```sql
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value,
    TOTAL(value) AS sqlite_total
FROM (
    SELECT 1 AS value
    WHERE 0
);
```

`COUNT(*)` i `COUNT(value)` daju `0`; `SUM`, `AVG`, `MIN` i `MAX` daju `NULL`; SQLite-ova posebna funkcija `TOTAL` daje `0.0`. `TOTAL` nije isto što i `SUM` i nije prenosiva SQL funkcija.

Imaj na umu:

- Ako ulazni redovi postoje, ali je svaki argument `NULL`, `COUNT(*)` i dalje broji redove, `COUNT(value)` je nula, a ostali agregati nad `value` vraćaju `NULL`.
- `SUM` nad celobrojnim vrednostima može prijaviti integer overflow; sa `REAL` vrednostima rezultat je približan floating-point broj.
- `AVG` vraća približan numerički rezultat i zanemaruje `NULL`. SQLite-ovo fleksibilno tipiziranje može neispravan tekst protumačiti kao nulu pri `AVG`/`SUM`; agregacija nije zamena za validaciju podataka.
- `MIN` i `MAX` koriste SQLite redosled poređenja. Za tekst ili mešane storage klase rezultat možda neće odgovarati numeričkom značenju koje očekuješ.
- `ROUND(x, 2)` zaokružuje vrednost, ali prikaz poput `4.5` ne postaje automatski tekst `4.50`. Formatiraj izlaz u klijentu ako su završne nule važne.

Detaljnije o ovim slučajevima, uključujući `TOTAL`, prazne grupe i dinamičke tipove, pogledaj [uvod u agregate iz oblasti 06](../06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.md).

---

## 7. Česte greške

- **Koristiš `COUNT(kolona)` umesto `COUNT(*)`:** redovi gde je ta kolona `NULL` neće biti uračunati.
- **Tumačiš `COUNT(DISTINCT foreign_key)` kao ukupan broj roditelja:** to broji samo nenulte ključeve prisutne u filtriranim redovima.
- **Pretvaraš `NULL` u nulu bez poslovnog razloga:** to menja broj vrednosti u proseku i može dati pogrešan zaključak.
- **Pretpostaviš da je `AVG(unit_price)` ponderisan količinom:** svaki red ulazi jednom; za prosek po jedinici koristi težine kao `quantity`.
- **Mešaš broj linija i broj jedinica:** `COUNT(*)` broji zapise stavki, `SUM(quantity)` broji količinu.
- **Koristiš `SUM(DISTINCT ...)` da popraviš pogrešan JOIN:** prvo razumi koliko puta se svaki izvorni red pojavljuje posle spajanja.
- **Zaboravljaš da je vrednost iz agregata zavisna od filtera:** `WHERE` menja skup ulaznih redova pre izračunavanja.
- **Dodaješ neagregisanu kolonu bez `GROUP BY`:** SQLite može prihvatiti takav upit i prikazati vrednost iz proizvoljnog reda. Navedi samo agregate za ukupni sažetak ili grupiši sve neagregisane izraze.
- **Mešaš zaokruživanje sa tačnom finansijskom aritmetikom:** Brightwater cene su `REAL`; `ROUND` je koristan za prikaz, ali ne menja način čuvanja decimalnih iznosa.

---

## Sažetak

- Bez `GROUP BY`, jedan agregatni upit sabira sve redove koji prođu filter u jedan rezultatni red.
- `COUNT(*)` broji redove; `COUNT(X)` i `COUNT(DISTINCT X)` preskaču `NULL`.
- `SUM`, `AVG`, `MIN` i `MAX` ignorišu `NULL`; na praznom skupu vraćaju `NULL`.
- `AVG` deli sa brojem nenultih vrednosti, ne nužno sa brojem svih redova.
- `AVG(unit_price)` daje prosek po liniji; ponderisan prosek po jedinici zahteva eksplicitne težine.
- `DISTINCT` unutar agregata radi nad ulaznim vrednostima, ne nad redovima kao poslovnim događajima.
- Stvarni rezultat zavisi od ulaznih podataka i uslova; proveri kopiju baze koju koristiš.

---

## Vežbe

Koristi Brightwater radnu kopiju u read-only režimu:

1. Izračunaj broj linija, broj jedinica, prodaju posle popusta, prosečnu cenu i minimum/maksimum cene nad `order_items`.
2. Zašto se `COUNT(*)` i `SUM(quantity)` razlikuju? Koje pitanje odgovara svaka vrednost?
3. Uporedi `AVG(sq_ft)` i `SUM(sq_ft) / 6.0`. Koja površina nedostaje i koju pretpostavku podrazumeva ručni delilac?
4. Uporedi `COUNT(*)`, `COUNT(customer_id)` i `COUNT(DISTINCT customer_id)` nad `orders`. Zašto poslednji broj nije nužno broj kupaca u tabeli `customers`?
5. Za proizvod 7 izračunaj prodate jedinice i prosečan popust po liniji. Zatim izračunaj ponderisani prosek popusta po jedinici i uporedi ih.
6. Izvrši agregate nad praznim ulaznim skupom. Koje funkcije vraćaju `0`, a koje `NULL`?
7. Uporedi `AVG(unit_price)` sa ukupnom prodajom podeljenom sa ukupnom količinom. Objasni zašto dobijeni brojevi nisu jednaki.

Rešeni upiti i proverene vrednosti nalaze se u [playground skripti](../playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql).

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Uporedi `COUNT(*)` i `COUNT` opcione kolone, zatim izračunaj zbir i prosek. Proveri koje redove agregati ignorišu.

U SQLAlchemy-ju agregatne funkcije se pozivaju preko `func`. Izrazi se prevode u SQL agregate, pa ista pravila za `NULL`, `DISTINCT`, težine i prazne ulaze i dalje važe. Primeri za Brightwater nalaze se i u [SQLAlchemy Brightwater README-u](../sqlalchemy_brightwater/README.md).

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, OrderItem

statement = select(
    func.count().label("order_lines"),
    func.sum(OrderItem.quantity).label("units"),
    func.round(
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        ),
        2,
    ).label("sales"),
    func.round(func.avg(OrderItem.unit_price), 2).label("average_line_price"),
    func.min(OrderItem.unit_price).label("minimum_line_price"),
    func.max(OrderItem.unit_price).label("maximum_line_price"),
)

with SessionLocal() as session:
    summary = session.execute(statement).one()
    print(summary)
```

`func.count()` generiše brojanje svih ulaznih redova; `func.count(Order.customer_id)` bi brojao samo nenulte kupce, a `func.count(func.distinct(Order.customer_id))` njihove jedinstvene ID-jeve. ORM primeri ne menjaju agregatnu semantiku SQLite-a. `SessionLocal` koristi read-only Brightwater bazu.
