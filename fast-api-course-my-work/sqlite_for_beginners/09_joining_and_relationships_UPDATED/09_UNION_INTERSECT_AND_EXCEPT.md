# 09 — `UNION`, `INTERSECT` i `EXCEPT`

## Cilj lekcije

Set operatori kombinuju rezultatne redove dva ili više `SELECT` upita. Za razliku od `JOIN`-a, koji povezuje kolone iz redova različitih tabela, set operatori slažu rezultatne redove jedan ispod drugog ili zadržavaju/isključuju redove prema tome da li se pojavljuju u oba skupa.

U ovoj lekciji ćemo:

- spojiti lokacije prodavnica i kupaca;
- razlikovati `UNION` od `UNION ALL`;
- pronaći zajedničke gradove pomoću `INTERSECT`;
- izdvojiti proizvode koji se ne pojavljuju u stavkama porudžbina pomoću `EXCEPT`;
- spojiti zaposlene i kupce u jednu listu.

Primeri su provereni read-only nad `brightwater_practice.db`.

Prethodna lekcija: [Common Table Expressions (CTE)](./08_common_table_expressions_including_recursive_CTEs.md).

Sledeća lekcija: [Project 2 — sales analysis for the head of retail](./10_PROJECT_2_sales_analysis_for_the_head_of_retail.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/22_set_operators.sql>). Rešeni upiti su u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql).

---

## 1. Set operatori kombinuju cele redove

Opšti oblik je:

```sql
SELECT izraz_1, izraz_2
FROM tabela_1

UNION | UNION ALL | INTERSECT | EXCEPT

SELECT izraz_1, izraz_2
FROM tabela_2;
```

Oba `SELECT` dela moraju da vrate isti broj kolona, u istom redosledu, sa istim značenjem po poziciji. Na primer, prva kolona u levom upitu poredi se sa prvom kolonom desnog upita. SQL naziv kolone iz rezultata uglavnom preuzima od prvog `SELECT` dela.

SQLite koristi fleksibilno tipiziranje, pa ne zahteva deklarisane tipove kao neki strože tipizirani sistemi. To ne znači da je smisleno kombinovati nepovezane podatke: `city` treba kombinovati sa `city`, a `state` sa `state`. Ako se tipovi vrednosti razlikuju, razmotri eksplicitan `CAST()` i proveri kako se vrednosti porede.

Set operatori porede **ceo red** izabranih kolona. Ako izabereš `(city, state)`, ista vrednost grada u dve različite države predstavlja dva različita reda.

---

## 2. `UNION` uklanja duplikate

Sledeći upit pravi skup jedinstvenih parova `(city, state)` koji se pojavljuju među prodavnicama ili kupcima:

```sql
SELECT city, state
FROM stores

UNION

SELECT city, state
FROM customers
ORDER BY state, city
LIMIT 15;
```

`UNION` uklanja duplirane cele redove iz kombinovanog rezultata. U proveravanoj kopiji svih šest prodavnica i 500 kupaca ima ukupno 506 ulaznih redova, ali samo 21 različit par grada i države. `LIMIT 15` ograničava konačan kombinovani rezultat, ne svaki `SELECT` zasebno. `ORDER BY` takođe sortira konačan rezultat.

Neke vrednosti `city` su `NULL`; zato se u prikazu pojavljuju redovi sa praznim gradom. U ovoj bazi postoji pet različitih redova sa `NULL` gradom po kombinaciji sa državom. `UNION` tretira dva `NULL`-a kao jednaka pri uklanjanju duplikata u set rezultatu, ali se redovi `(NULL, 'CO')` i `(NULL, 'FL')` razlikuju jer druga kolona nije ista. Ovo pravilo za deduplikaciju ne menja uobičajenu logiku `NULL = NULL`, koja i dalje nije tačna.

### `UNION ALL` čuva sve redove

```sql
SELECT city, state
FROM stores

UNION ALL

SELECT city, state
FROM customers;
```

`UNION ALL` čuva duplikate, uključujući duplikate unutar jednog izvornog upita i one između izvora. Za ove dve tabele vraća 506 redova. Obično izbegava posao uklanjanja duplikata, ali „uvek brži“ nije garancija: važnije je da rezultat odgovara značenju podataka.

Koristi `UNION ALL` kada je svaki ulazni red važan ili znaš da se duplikati ne mogu pojaviti. Koristi `UNION` kada želiš jedinstvene rezultatne redove. Ne zamenjuj jedan drugim samo zato što je izlaz na malom uzorku slučajno isti.

---

## 3. `INTERSECT` zadržava redove prisutne u oba upita

Gradovi u kojima postoje i prodavnica i kupac:

```sql
SELECT city
FROM stores

INTERSECT

SELECT city
FROM customers
ORDER BY city;
```

Rezultat u ovoj kopiji je šest gradova: `Atlanta`, `Austin`, `Boston`, `Chicago`, `Denver` i `Portland`. `INTERSECT` vraća zajedničke **različite** redove; ponovljeni kupci iz istog grada ne prave ponovljene rezultate.

Ako značenje lokacije zavisi od države, bolje je porediti oba polja:

```sql
SELECT city, state
FROM stores

INTERSECT

SELECT city, state
FROM customers
ORDER BY state, city;
```

I ovaj upit vraća šest lokacija u proveravanoj kopiji. Poređenje samo `city` može pogrešno spojiti gradove istog imena iz različitih država.

---

## 4. `EXCEPT` zadržava redove samo iz levog skupa

Koji proizvodi se ne pojavljuju ni u jednoj stavci porudžbine?

```sql
SELECT product_id
FROM products

EXCEPT

SELECT product_id
FROM order_items
ORDER BY product_id;
```

Rezultat su ID-jevi proizvoda `46` i `56` — `Picture Frame 8x10` i `Soap Dispenser Stone`. `EXCEPT` vraća različite redove koji postoje u levom upitu, a ne postoje u desnom.

Redosled je važan:

```sql
SELECT product_id FROM products
EXCEPT
SELECT product_id FROM order_items;
```

znači „proizvodi koji se ne pojavljuju u stavkama“, dok obrnuta verzija znači „ID-jevi stavki koji ne postoje među proizvodima“. To nisu ista pitanja. Duplikati u bilo kojem ulaznom skupu ne stvaraju duplikate u rezultatu `EXCEPT`.

`EXCEPT` je jedna od mogućnosti za poređenje skupova; prethodna lekcija je pokazala korelisani `NOT EXISTS` za proveru da li povezan red ne postoji. Izbor između njih zavisi od toga da li porediš projekcije redova ili izražavaš uslov postojanja, kao i od `NULL` semantike.

---

## 5. Spajanje rezultata sa oznakom izvora

Vežba iz transkripta traži jednu listu zaposlenih i kupaca sa imenom, prezimenom i vrstom osobe:

```sql
SELECT
    first_name,
    last_name,
    'employee' AS person_type
FROM employees

UNION ALL

SELECT
    first_name,
    last_name,
    'customer' AS person_type
FROM customers
ORDER BY last_name, first_name, person_type;
```

Ovaj rezultat sadrži 541 red: 41 zaposlenog i 500 kupaca. `UNION ALL` je nameran jer svaki red predstavlja osobu iz izvornog skupa. Čak i kada se ime zaposlenog i kupca poklopi, treća kolona ih razlikuje; `UNION` bi ipak mogao ukloniti ponovljena imena unutar iste vrste osobe. Alias `person_type`, kao i nazivi izlaznih kolona, potiče od prvog `SELECT` dela.

---

## 6. Pravila redosleda, limita i grupisanja operatora

### `ORDER BY` i `LIMIT` važe za ceo compound rezultat

Kod compound upita `ORDER BY` i `LIMIT` stavi na kraj:

```sql
SELECT city, state FROM stores
UNION
SELECT city, state FROM customers
ORDER BY state, city
LIMIT 15;
```

To sortira i ograničava spojeni rezultat. Bez spoljnog `ORDER BY`, redosled nije garantovan — ni `UNION` ne obećava da će vratiti abecedno sortirane redove.

U SQLite-u `ORDER BY` u compound upitu treba da se odnosi na izlaznu kolonu (najčešće alias iz prvog `SELECT`-a ili njen redni broj). Ako ti treba sortiranje po izrazu koji nije deo rezultata, obavij compound upit u podupit pa sortiraj u spoljašnjem `SELECT`-u.

Ako svaka strana treba da ima sopstveni `ORDER BY` ili `LIMIT`, obavij je u podupit ili CTE pa zatim kombinuј rezultate. U suprotnom `LIMIT` na kraju odnosi se na ceo compound upit.

### Kolone moraju biti usklađene po broju i poziciji

Ovaj primer je neispravan jer prvi `SELECT` vraća dve kolone, a drugi jednu:

```sql
-- Neispravno: broj rezultatnih kolona nije isti.
SELECT city, state FROM stores
UNION
SELECT city FROM customers;
```

SQLite javlja grešku da upiti sa obe strane operatora nemaju isti broj rezultatnih kolona. Popravi projekcije tako da oba upita vraćaju, na primer, `city, state` tim redosledom.

### Kombinovanje više operatora

U SQLite-u se operatori compound upita grupišu sleva nadesno. Kada kombinuješ više vrsta set operatora i nameravana logika nije očigledna, koristi podupite ili CTE-je da eksplicitno odrediš redosled grupisanja, umesto da se oslanjaš na pretpostavku o prioritetu.

SQLite podržava `UNION ALL`, ali ne i `INTERSECT ALL` ili `EXCEPT ALL`. `INTERSECT` i `EXCEPT` vraćaju različite cele redove.

---

## 7. Set operatori naspram `JOIN`-a

- **Set operator** kombinuje rezultatne redove vertikalno; obe projekcije moraju imati usklađen broj i redosled kolona.
- **`JOIN`** kombinuje kolone vodoravno na osnovu uslova povezivanja; jedan red može proizvesti više redova ako postoji više poklapanja.
- `UNION` uklanja duplirane cele redove, a `JOIN` ih ne uklanja automatski.
- Ako želiš da sačuvaš svako pojavljivanje iz izvora, koristi `UNION ALL`; ako želiš samo da proveriš postojanje podudaranja, razmotri `EXISTS` ili `INTERSECT` u skladu sa oblikom rezultata.

---

## 8. Česte greške

- **Različit broj kolona na levoj i desnoj strani:** svaki `SELECT` mora vratiti isti broj izraza.
- **Isti broj, ali pogrešan redosled:** vrednosti se porede po poziciji, ne po nazivu.
- **Izostaviš državu kada je bitna za identitet grada:** `Austin` bez `state` može predstavljati više lokacija.
- **Očekuješ da `UNION ALL` uklanja duplikate:** on namerno čuva svaki red.
- **Očekuješ da `INTERSECT` ili `EXCEPT` čuvaju multiplicitet:** SQLite vraća različite redove.
- **Pretpostaviš da `EXCEPT` može da se obrne bez promene značenja:** levi skup je skup kandidata, desni skup oduzima redove.
- **Staviš `LIMIT` na kraj misleći da važi samo za poslednji `SELECT`:** važi za ceo compound rezultat.
- **Očekuješ sortiranje bez `ORDER BY`:** nijedan set operator ne garantuje redosled.
- **Zaboraviš `NULL` i tipove:** `NULL` se tretira kao jednak `NULL` pri deduplikaciji compound rezultata, ali obično poređenje `NULL = NULL` i dalje daje `NULL`.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [09_UNION_INTERSECT_AND_EXCEPT.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Uporedi `UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT` na gradovima iz primera. Objasni koje operacije uklanjaju duplikate.

SQLAlchemy 2.0 može da kombinuje `Select` objekte pomoću `.union()`, `.union_all()`, `.intersect()` i `.except_()`. Rezultat je `CompoundSelect`; možeš ga koristiti kao podupit pomoću `.subquery()` ako želiš da nad njim primeniš `ORDER BY`, `LIMIT` ili dodatnu projekciju.

```python
from sqlalchemy import func, literal, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import (
    Customer,
    Employee,
    OrderItem,
    Product,
    Store,
)

store_locations = select(
    Store.city.label("city"),
    Store.state.label("state"),
)
customer_locations = select(Customer.city, Customer.state)
locations = store_locations.union(customer_locations).subquery("locations")
first_locations = (
    select(locations.c.city, locations.c.state)
    .order_by(locations.c.state, locations.c.city)
    .limit(15)
)

employee_rows = select(
    Employee.first_name.label("first_name"),
    Employee.last_name.label("last_name"),
    literal("employee").label("person_type"),
)
customer_rows = select(
    Customer.first_name,
    Customer.last_name,
    literal("customer").label("person_type"),
)
people = employee_rows.union_all(customer_rows).subquery("people")
people_list = (
    select(people.c.first_name, people.c.last_name, people.c.person_type)
    .order_by(people.c.last_name, people.c.first_name, people.c.person_type)
)

store_cities = select(Store.city.label("city")).intersect(
    select(Customer.city)
).subquery("store_cities")
common_cities = select(store_cities.c.city).order_by(store_cities.c.city)

unsold_products = (
    select(Product.product_id.label("product_id"))
    .except_(select(OrderItem.product_id))
    .subquery("unsold_products")
)
products_never_sold = select(unsold_products.c.product_id).order_by(
    unsold_products.c.product_id
)

with SessionLocal() as session:
    print(session.execute(first_locations).all())
    print(session.execute(people_list).all())
    print(session.execute(common_cities).all())
    print(session.execute(products_never_sold).all())
```

Primeri odgovaraju rezultatima SQLite-a: 21 jedinstvena lokacija (`UNION`), 541 osoba uz `UNION ALL`, šest zajedničkih gradova i proizvodi `46` i `56` uz `EXCEPT`. SQLAlchemy ne menja pravila baze: redosled, uklanjanje duplikata i obrada `NULL` i dalje zavise od SQL operatora i SQLite-a. Svi upiti koriste read-only `SessionLocal`.
