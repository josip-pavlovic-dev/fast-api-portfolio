# 05 — `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`

## Cilj lekcije

Menadžer prodaje želi pet najskupljih Brightwater proizvoda za izlog. Nakon toga želi sledećih pet i spisak država u kojima kupci žive.

U ovoj lekciji učimo:

- kako `ORDER BY` određuje redosled rezultata;
- šta rade `LIMIT` i `OFFSET` i zašto je sortiranje važno za straničenje;
- kako dodatni kriterijum rešava nerešen redosled proizvoda sa istom cenom;
- kako `DISTINCT` uklanja ponovljene **redove rezultata**;
- kako isti postupak izraziti u **SQLAlchemy 2.0**.

Lekcija prati [transkript](../transcripts/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT_transcript.txt), [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/09_order_by_limit.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz proveru rezultata i dodatna objašnjenja.

Prethodna lekcija: [NULL — nedostajuća vrednost](./04_NULL_the_missing_value.md). Sledeća lekcija: [CASE — uslovna logika](./06_CASE_if_then_logic_in_a_query.md).

Za ponavljanje na Chinook bazi pogledaj i ranije lekcije [ORDER BY](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md) i [DISTINCT](../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md).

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

Primeri su samo za čitanje. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati i brojevi ispod odnose se na proverenu, početnu Brightwater kopiju; mogu se promeniti ako se kopija kasnije namerno izmeni.

---

## 2. Namerno pogrešan pokušaj: `LIMIT` bez sortiranja

```sql
-- Pet najskupljih proizvoda?
SELECT product_name, unit_price
FROM products
LIMIT 5;
```

`--` započinje komentar do kraja reda. SQLite ne izvršava tekst komentara kao SQL naredbu.

Upit vraća **najviše pet** redova, ali ne kaže koji su najskuplji. Bez `ORDER BY` redosled rezultata nije garantovan: SQLite može vratiti redove redosledom koji odgovara planu izvršavanja. To što neki redovi često izlaze prvi ne daje garanciju za buduće izvršavanje.

`LIMIT` ne sortira niti menja podatke. Za traženje najskupljih proizvoda prvo moramo **zadati** redosled po ceni.

---

## 3. `ORDER BY`: od najveće cene ka najmanjoj

```sql
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

| product_id | product_name             | unit_price |
| ---------: | ------------------------ | ---------: |
|         36 | Teak Dining Table 6 Seat |      899.0 |
|         50 | Coffee Table Oak         |      399.0 |
|         35 | Teak Garden Bench        |      349.0 |
|          6 | Copper Saucepan Set      |      249.0 |
|         51 | Bedside Table Walnut     |      249.0 |

`DESC` znači opadajuće: najviša cena je prva. `ASC` znači rastuće i podrazumeva se ako se smer ne navede. Pravilni oblici su `DESC` i `ASC`.

**Ispravka transkripta:** proverene cene su `899`, `399`, `349` i dve po `249`, a ne `8.99`, `3.99`, `3.49` i `2.49` kako se pojavljuje u tekstu transkripta. Takođe, odgovarajući redovi druge stranice imaju cene od `229` do `159`, ne od `2.29` do `1.59`.

### Zašto dodajemo `product_id`?

Kursni upit sortira samo sa `ORDER BY unit_price DESC`. Dva proizvoda ovde imaju cenu `249`, pa njihov međusobni redosled nije garantovan. Dodatni `product_id ASC` određuje redosled po ID-u kada su cene jednake.

Primarni ključ je u ovom rezultatu jedinstven, pa kombinacija `unit_price DESC, product_id ASC` zadaje jednoznačan redosled svih proizvoda. Ako jednake cene prelaze granicu stranice, dodatni kriterijum odlučuje koji proizvod ide na koju stranicu.

`LIMIT 5` znači **najviše pet redova**; ako nakon filtera postoje samo tri, vratiće tri. Ne podrazumeva „sve proizvode koji dele cenu petog mesta“. Ako posao zahteva i sve izjednačene na granici, potrebno je posebno definisati i napisati takvu logiku.

### Više kriterijuma i smerovi

```sql
SELECT customer_id, state, city
FROM customers
ORDER BY state ASC, city ASC, customer_id ASC
LIMIT 10;
```

Prvi kriterijum je država, drugi uređuje gradove unutar iste države, a treći kupce sa istom državom i gradom. Smer se primenjuje na kriterijum uz koji stoji: `ORDER BY state ASC, city DESC` ne znači da su oba kriterijuma opadajuća.

Sortiranje utiče na rezultat upita, ne premešta redove u tabeli.

---

## 4. Redosled pisanja i logika upita

U ovoj jednostavnoj kombinaciji klauzule pišemo ovim redosledom:

```sql
SELECT product_id, product_name, unit_price
FROM products
WHERE unit_price >= 100
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

Kao mentalni model: `FROM` određuje izvor, `WHERE` uslov za redove, `SELECT` izabrane vrednosti, `ORDER BY` traženi redosled, a `LIMIT` koliko redova iz tog uređenog rezultata uzimamo. To ne propisuje fizički redosled kojim SQLite interno izvršava operacije; planer može izabrati drugačiji, ekvivalentan postupak.

Kada koristimo i `DISTINCT`, pišemo ga odmah posle `SELECT`. Ostale klauzule poput `GROUP BY` i `HAVING` imaju svoja mesta; primer iznad nije potpuna gramatika SQL-a.

---

## 5. `OFFSET`: preskakanje redova

Sledećih pet proizvoda iz istog redosleda:

```sql
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5 OFFSET 5;
```

`OFFSET 5` preskače prvih pet redova uređenog rezultata; `LIMIT 5` uzima najviše narednih pet. To su pozicije **6–10**, a ne proizvodi čiji ID mora biti između 6 i 10.

| product_id | product_name           | unit_price |
| ---------: | ---------------------- | ---------: |
|         37 | Outdoor Lounge Chair   |      229.0 |
|         42 | Fire Pit Steel         |      199.0 |
|         17 | Arc Floor Lamp         |      189.0 |
|         27 | Linen Duvet Cover King |      169.0 |
|         54 | Mattress Topper Queen  |      159.0 |

Za veličinu stranice 5 i numeraciju stranica od **1**:

| Stranica | `LIMIT` | `OFFSET` | Pozicije |
| -------: | ------: | -------: | -------- |
|        1 |       5 |        0 | 1–5      |
|        2 |       5 |        5 | 6–10     |
|        3 |       5 |       10 | 11–15    |

Formula je `offset = (broj_stranice - 1) * velicina_stranice`. Aplikacija treba da validira pozitivnu veličinu stranice i broj stranice pre izračunavanja.

### Rubni slučajevi i ograničenja

- `OFFSET` može preskočiti sve dostupne redove; tada je rezultat prazan.
- U SQLite-u `LIMIT 0` vraća nula redova; negativan `LIMIT` znači bez gornje granice, a negativan `OFFSET` tretira se kao nula. Ne oslanjaj se na negativne vrednosti kao prenosivo ili bezbedno pravilo aplikacije.
- SQLite podržava i `LIMIT offset, broj`, ali redosled brojeva u tom obliku lako zbunjuje. Ovde koristimo čitljiviji `LIMIT broj OFFSET offset`.
- SQLite sintaksa za ove klauzule nije identična u svim DBMS-ovima. Aplikacija treba da koristi validirane, parametrizovane vrednosti, a ne da spaja korisnički unos u SQL tekst.
- Jedinstveno sortiranje rešava neodređen redosled **pri istom stanju podataka**, ali ne garantuje da će stranice ostati iste ako drugi proces u međuvremenu doda, ukloni ili promeni proizvod. Za dosledan pregled može biti potreban odgovarajući snapshot transakcije.
- Veliki `OFFSET` može biti skup jer baza mora da preskoči mnogo redova; stvarne performanse proveravaju se nad konkretnim podacima, indeksima i planom upita.

### Alternativa za narednu stranicu: keyset

Umesto preskakanja, može se nastaviti **posle poslednjeg ključa** prethodne stranice. U našem prvom rezultatu poslednji par je cena `249` i ID `51`:

```sql
SELECT product_id, product_name, unit_price
FROM products
WHERE unit_price < 249
   OR (unit_price = 249 AND product_id > 51)
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

Rezultat odgovara drugoj stranici iz primera. U aplikaciji bi se obe vrednosti preuzele iz prethodnog rezultata i prosledile kao parametri, ne kao nasumično zadati brojevi. Smerovi poređenja prate `DESC` za cenu i `ASC` za ID. Keyset je koristan za kretanje napred, ali ne daje sam po sebi proizvoljan broj stranice ni nepromenljiv snapshot ako se podaci menjaju.

---

## 6. `DISTINCT`: različiti redovi rezultata

Kurs traži države u kojima kupci žive:

```sql
SELECT DISTINCT state
FROM customers
ORDER BY state ASC;
```

U početnoj kopiji dobija se **10** različitih kodova: `AZ`, `CO`, `FL`, `GA`, `IL`, `MA`, `NY`, `OR`, `TX` i `WA`.

`DISTINCT` uklanja ponovljene vrednosti iz **rezultata**, ne briše kupce iz tabele. Bez `ORDER BY` ne treba se oslanjati na redosled kojim će različite vrednosti biti prikazane.

### Više kolona: jedinstvene kombinacije

```sql
SELECT DISTINCT state, city
FROM customers
ORDER BY state ASC, city ASC;
```

Sada se poredi **ceo par** `(state, city)`. Ista država može se pojaviti više puta ako sadrži različite gradove. Kada bi u `SELECT DISTINCT` dodao jedinstveni `customer_id`, različiti kupci ostali bi različiti redovi iako žive u istom gradu.

Za čitljiv i prenosiv izbor, uz `DISTINCT` sortiraj po izabranim izrazima. Sortiranje po dodatnoj koloni koja nije u rezultatu može biti nejasno kada više izvornih redova postane jedan rezultat, a pravila podrške zavise od DBMS-a.

### `NULL`, brojanje i kolacije

U proverenoј kopiji svaki kupac ima unetu državu, ali **12 kupaca nema unet grad**. `SELECT DISTINCT city` može zato prikazati jedan `NULL` među različitim vrednostima; `COUNT(DISTINCT city)` broji samo različite vrednosti koje nisu `NULL`.

```sql
SELECT
    COUNT(DISTINCT city) AS poznatih_razlicitih_gradova,
    COUNT(*) AS ukupno_kupaca,
    COUNT(city) AS sa_unetim_gradom
FROM customers;
```

`DISTINCT` i tekstualne kolacije: koja se dva teksta smatraju jednakim može zavisiti od primenjene kolacije. Isto važi za redosled teksta pri sortiranju. SQLite-ov ugrađeni `NOCASE` ne obezbeđuje potpuno Unicode ili srpsko jezičko sortiranje.

---

## 7. `NULL` u sortiranju

SQLite podrazumevano stavlja `NULL` pre drugih vrednosti pri `ASC`, a posle njih pri `DESC`. Prethodni upit po `state, city` u okviru države može zato prikazati nepoznat grad pre poznatih gradova.

Ako želiš poznate gradove prvo, a nedostajuće poslednje:

```sql
SELECT customer_id, state, city
FROM customers
ORDER BY city ASC NULLS LAST, customer_id ASC
LIMIT 10;
```

`NULLS FIRST` i `NULLS LAST` podržani su u SQLite-u od verzije 3.30.0. Podrazumevano mesto za `NULL` i podrška za ovu sintaksu mogu se razlikovati u drugim DBMS-ovima. Prazan tekst `''` nije `NULL`.

---

## 8. Vežbe iz kursa

### 8.1. Deset najjeftinijih proizvoda

```sql
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price ASC, product_id ASC
LIMIT 10;
```

Najjeftiniji proizvod u početnoj kopiji je `Toothbrush Holder Stone`, cena `12.0`. Deseto mesto ima cenu `24.0`; za dve stavke sa tom cenom ID određuje redosled. Kursno rešenje navodi samo cenu; dodati ID čini redosled jednakih cena određenim.

### 8.2. Različiti statusi porudžbina

```sql
SELECT DISTINCT status
FROM orders
ORDER BY status ASC;
```

Rezultat ima **5** vrednosti: `Cancelled`, `Delivered`, `Processing`, `Returned`, `Shipped`. Kursno rešenje ne dodaje `ORDER BY`; ovde ga koristimo da bi redosled prikaza bio određen.

---

## 9. Provera razumevanja

1. **Da li `LIMIT 5` sam pronalazi pet najskupljih proizvoda?** Ne. Za to prvo treba zadati `ORDER BY unit_price DESC`.
2. **Da li `ORDER BY` menja trajni raspored podataka u tabeli?** Ne; uređuje rezultat upita.
3. **Zašto dodajemo jedinstveni ID kao poslednji kriterijum?** Da bismo uredili i redove sa jednakim prethodnim vrednostima.
4. **Šta radi `OFFSET 5`?** Preskače prvih pet redova rezultata, ne preskače proizvode prema ID-u.
5. **Da li `DISTINCT state, city` vraća samo jednu vrstu po državi?** Ne; vraća jedan red po različitoj kombinaciji države i grada.
6. **Da li `COUNT(DISTINCT city)` broji `NULL`?** Ne, dok `SELECT DISTINCT city` može prikazati jedan `NULL`.
7. **Da li jedinstveno sortiranje sprečava promene stranica kada se podaci menjaju?** Ne; ono određuje redosled za dato stanje, ali promene podataka mogu pomeriti redove.

Samostalno: prikaži treću stranicu proizvoda po ceni uz pet proizvoda po stranici, zatim pronađi različite parove `state, city` samo za državu `CO`. Proveri gde se u tom rezultatu nalazi `NULL` grad.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Prikaži drugu stranicu proizvoda uz stabilan `ORDER BY` i `.offset()`, pa ispitaj različite države pomoću `.distinct()`.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### Sortiranje i straničenje

U Python promptu:

```python
from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, Product

products_by_price = (
    select(Product.product_id, Product.product_name, Product.unit_price)
    .order_by(Product.unit_price.desc(), Product.product_id.asc())
)
first_page = products_by_price.limit(5)
second_page = products_by_price.limit(5).offset(5)

with SessionLocal() as session:
    page_one = session.execute(first_page).all()
    page_two = session.execute(second_page).all()
    print("Prva:", page_one)
    print("Druga:", page_two)
```

`.desc()` i `.asc()` grade smerove sortiranja, a `.limit(5)` i `.offset(5)` grade odgovarajuće SQL klauzule. Na početnoj kopiji prva stranica počinje proizvodom ID `36`, a druga ID `37`.

`select(...)` ovde bira pojedinačne kolone, pa `session.execute(...).all()` vraća redove sa tri vrednosti. Za `select(Product)` mogli bismo koristiti `session.scalars(...).all()` da dobijemo ORM objekte `Product`.

### `DISTINCT` i `NULLS LAST`

U istom Python promptu:

```python
states_query = select(Customer.state).distinct().order_by(Customer.state)
statuses_query = select(Order.status).distinct().order_by(Order.status)
cities_query = (
    select(Customer.customer_id, Customer.city)
    .order_by(Customer.city.asc().nulls_last(), Customer.customer_id.asc())
    .limit(10)
)

with SessionLocal() as session:
    states = session.scalars(states_query).all()
    statuses = session.scalars(statuses_query).all()
    cities = session.execute(cities_query).all()
    print("Države:", states)
    print("Statusi:", statuses)
    print("Kupci:", cities)
```

`.distinct()` primenjuje se na sve izabrane kolone; `.nulls_last()` traži da `NULL` vrednosti idu poslednje. `scalars()` je ovde praktičan za upite koji biraju jednu kolonu: vraća vrednosti te kolone, uključujući eventualni Python `None`.

SQLAlchemy gradi SQL, ali ne uklanja razlike između DBMS-ova u kolaciji, `NULL` sortiranju i sintaksi. Parametre straničenja u aplikaciji proveri pre prosleđivanja. Kada završiš, izađi iz Python prompta sa `exit()`.
