# 07 — Podupiti (`subqueries`)

## Cilj lekcije

Podupit je `SELECT` upit ugnežđen unutar drugog upita. Zavisno od mesta i načina upotrebe, može da obezbedi jednu vrednost, skup vrednosti ili izvedenu tabelu. U ovoj lekciji koristićemo podupite za:

- pronalaženje proizvoda skupljih od prosečne cene;
- izbor kupaca koji imaju bar jednu vraćenu porudžbinu;
- pronalaženje kupaca i proizvoda bez porudžbina;
- računanje prosečnog broja porudžbina po kupcu;
- pronalaženje najskupljeg proizvoda u svakoj kategoriji.

Primeri koriste `brightwater_practice.db` i provereni su read-only.

Prethodna lekcija: [`GROUP BY`, `HAVING` i `GROUP_CONCAT()`](./06_GROUP_BY_HAVING_and_group_concat.md).

Sledeća lekcija: [Common Table Expressions, uključujući rekurzivne CTE-je](./08_common_table_expressions_including_recursive_CTEs.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/07_subqueries_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/20_subqueries.sql>). Rešeni primeri nalaze se u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/07_subqueries.sql).

---

## 1. Šta je podupit?

Podupit je upit unutar zagrada koji se koristi kao deo spoljnog upita. Najčešće se nalazi u:

- `WHERE` uslovu, kao skalarni izraz ili kao izvor vrednosti za `IN`;
- `EXISTS` ili `NOT EXISTS` uslovu;
- `FROM` klauzuli, gde rezultat deluje kao privremena, izvedena tabela.

Podupit može biti **nekorelisan** — ne koristi vrednosti spoljnog upita — ili **korelisan** — referencira kolonu iz spoljnog upita. Ovo opisuje zavisnost između upita; ne treba zaključiti da će SQLite fizički pokrenuti svaki korelisani podupit zasebno za svaki red. Optimizator može da preuredi izvršavanje.

Zagrade određuju granice podupita, a aliasi čine veze između spoljnog i unutrašnjeg upita jasnim. Podupit sam po sebi ne menja bazu; primeri ispod su `SELECT` upiti.

---

## 2. Skalarni podupit: proizvodi iznad prosečne cene

Skalarni podupit koristi se kao jedna vrednost u izrazu. Ovde unutrašnji upit računa prosečnu cenu, a spoljni upit bira proizvode čija je cena veća:

```sql
SELECT
    product_id,
    product_name,
    unit_price
FROM products
WHERE unit_price > (
    SELECT AVG(unit_price)
    FROM products
)
ORDER BY unit_price DESC, product_id;
```

U proveravanoj kopiji prosek cene je približno `233.12`, a iznad njega je 17 proizvoda. Poređenje koristi punu vrednost `AVG(unit_price)`; zaokruženi iznos je prikazan samo radi čitljivosti i nije vrednost kojom se poredi.

Skalarni podupit treba da predstavlja jednu kolonu i jednu vrednost. Agregat bez `GROUP BY`, kao `AVG()` ovde, daje jedan red. U SQLite-u skalarni podupit bez rezultujućih redova daje `NULL`; ako vrati više redova, SQLite koristi prvu kolonu prvog reda. Nemoj se oslanjati na slučajan „prvi red“: konstruši upit tako da rezultat zaista ima jedno značenje i najviše jedan red, na primer agregatom ili eksplicitnim, stabilnim `ORDER BY ... LIMIT 1`.

Ako je vrednost spoljnog izraza `NULL` ili je skalarni podupit vratio `NULL`, poređenje poput `unit_price > NULL` nije tačno niti netačno nego `NULL` (nepoznato). `WHERE` zadržava samo redove za koje je uslov tačan, pa takav red ne prolazi.

---

## 3. Podupit koji vraća listu: `IN`

Podupit u `IN` može da vrati jednu kolonu i više redova. Sledeći primer pronalazi kupce koji imaju najmanje jednu vraćenu porudžbinu:

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier
FROM customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
)
ORDER BY c.customer_id
LIMIT 10;
```

`IN` proverava da li se ID kupca iz spoljnog reda nalazi među ID-jevima iz podupita. U ovoj bazi ima 78 kupaca sa barem jednom porudžbinom statusa `Returned`; gornji upit prikazuje prvih 10 po ID-ju. `LIMIT` je u spoljnjem upitu, zato ograničava prikazane kupce, a ne skup koji podupit proverava. Bez `ORDER BY` deset prikazanih redova ne bi bilo stabilno definisano.

Podupit može vratiti isti ID više puta ako je kupac imao više vraćenih porudžbina. To ne menja članstvo u `IN`: duplikati ne stvaraju duplikat kupca u rezultatu spoljnog upita. `DISTINCT` u podupitu može biti dodat radi čitljivosti ili plana izvršavanja, ali nije potreban za ispravnost ovog oblika.

Kod pozitivnog `IN`, vrednosti `NULL` u podupitu mogu učiniti rezultat poređenja „nepoznatim“ za ID koji se ne poklapa ni sa jednom konkretnom vrednošću. Takav red se i dalje ne zadržava u `WHERE`. U ovom primeru je `customer_id IS NOT NULL` naveden da bi skup ID-jeva bio jasan.

---

## 4. Zašto `NOT IN` može dati pogrešan odgovor kada postoji `NULL`

Na prvi pogled, sledeći upit traži kupce koji nemaju nijednu porudžbinu:

```sql
SELECT COUNT(*) AS customers_never_ordered
FROM customers AS c
WHERE c.customer_id NOT IN (
    SELECT o.customer_id
    FROM orders AS o
);
```

U proveravanoj kopiji rezultat je **0**, iako četiri kupca nemaju porudžbinu. Razlog je što `orders.customer_id` sadrži `NULL` za porudžbine bez poznatog kupca. Kada `NOT IN` poredi ID sa listom koja sadrži `NULL`, poređenje za ID koji se ne poklapa postaje nepoznato. `WHERE` ne smatra nepoznato istinitim, pa izostavlja i kupce koji zaista nisu naručivali.

Pojednostavljena logika:

| Provera                 | Rezultat           |
| ----------------------- | ------------------ |
| `7 IN (1, 7, NULL)`     | tačno              |
| `7 NOT IN (1, 7, NULL)` | netačno            |
| `8 IN (1, 7, NULL)`     | `NULL` / nepoznato |
| `8 NOT IN (1, 7, NULL)` | `NULL` / nepoznato |

Ovo je posledica SQL tro-vrednosne logike (`TRUE`, `FALSE`, `NULL`), a ne posebna osobina koja može da se reši promenom poređenja `=` u `!=`.

### Bezbedan obrazac: `NOT EXISTS`

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.customer_id = c.customer_id
)
ORDER BY c.customer_id;
```

Rezultat su četiri kupca:

| customer_id | first_name | last_name |
| ----------: | ---------- | --------- |
|          84 | Nora       | Young     |
|         418 | Amelia     | Martin    |
|         437 | Carlos     | Garcia    |
|         500 | Zoe        | Wright    |

Ovo je **korelisani podupit**: `o.customer_id = c.customer_id` koristi `c.customer_id` iz spoljnog upita. Za svakog spoljnog kupca uslov pita da li postoji makar jedan odgovarajući red u `orders`; `NOT EXISTS` zadržava kupca samo kada takav red ne postoji. Vrednosti `NULL` u drugim redovima `orders` ne kvare proveru, jer se traži konkretno poklapanje.

`SELECT 1` unutar `EXISTS` je konvencija: `EXISTS` proverava samo da li podupit vraća bar jedan red. Vrednost koju podupit izabere nije bitna, pa su `SELECT *` ili `SELECT o.customer_id` nepotrebni. Nije potrebno dodati ni `LIMIT 1`.

Za ovaj konkretan model možeš takođe ispraviti `NOT IN` tako što ćeš ukloniti `NULL` iz liste:

```sql
WHERE c.customer_id NOT IN (
    SELECT o.customer_id
    FROM orders AS o
    WHERE o.customer_id IS NOT NULL
)
```

`NOT EXISTS` je često jasniji kada je pitanje „ne postoji povezani red“, i ostaje bezbedan ako se u budućnosti promeni nullable stanje podataka. Uvek proveri da li je `NULL` moguć na bilo kojoj strani poređenja.

---

## 5. Podupit u `FROM`: izvedena tabela

Podupit u `FROM` ponaša se kao izvor redova za spoljnji upit. Sledeći primer najpre izračuna broj porudžbina po kupcu, a zatim izračuna prosek tih brojeva:

```sql
SELECT
    ROUND(AVG(per_customer.order_count), 3) AS average_orders_per_customer,
    COUNT(*) AS customers_count
FROM (
    SELECT
        customer_id,
        COUNT(*) AS order_count
    FROM orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
) AS per_customer;
```

Rezultat u proveravanoj kopiji je prosek `5.929` porudžbina za `496` kupaca. Unutrašnji upit daje jedan red po kupcu; spoljni upit računa prosek kolone `order_count` u toj izvedenoj tabeli.

U SQLite-u izvedenoj tabeli dodeli alias (`AS per_customer`). Njene izabrane kolone postaju kolone koje spoljni upit može da koristi, kao `per_customer.order_count`. `WHERE customer_id IS NOT NULL` je bitan za značenje proseka: 472 porudžbine bez poznatog kupca ne predstavljaju dodatnog kupca. Prosek se računa nad prosečnim brojem porudžbina za svakog identifikovanog kupca, a ne nad svim redovima u `orders`.

Prazan unos bi značio da unutrašnji upit ne vraća nijednog kupca; tada agregatni spoljašnji upit i dalje vraća jedan red, ali `AVG(...)` je `NULL`, a `COUNT(*)` je `0`.

---

## 6. Primena: proizvodi koji nikada nisu naručeni

Proizvod je naručen ako postoji stavka porudžbine sa njegovim `product_id`. Zato se provera radi nad `order_items`, a ne samo nad tabelom `orders`:

```sql
SELECT
    p.product_id,
    p.product_name
FROM products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items AS oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;
```

Proveravana kopija vraća `Picture Frame 8x10` i `Soap Dispenser Stone`. Ovo je još jedan korelisani `NOT EXISTS`: spoljni proizvod zadržava se samo kada unutrašnja provera ne nalazi nijednu liniju porudžbine za njega.

Nemoj automatski zameniti `NOT EXISTS` sa `NOT IN` a da ne proveriš mogućnost `NULL` vrednosti. Takođe proveri granicu odnosa: `orders` se povezuje sa proizvodima preko `order_items`, pa pretraga samo tabele `orders` ne bi proverila da li je konkretan proizvod ikada prodat.

---

## 7. Podupit u `FROM`: najskuplji proizvod u svakoj kategoriji

Unutrašnji upit računa najveću cenu po kategoriji. Spoljni upit zatim spaja te vrednosti sa proizvodima koji imaju tu cenu:

```sql
SELECT
    c.category_id,
    c.category_name,
    p.product_id,
    p.product_name,
    p.unit_price
FROM (
    SELECT
        category_id,
        MAX(unit_price) AS max_price
    FROM products
    GROUP BY category_id
) AS maxima
JOIN products AS p
    ON p.category_id = maxima.category_id
   AND p.unit_price = maxima.max_price
JOIN categories AS c
    ON c.category_id = maxima.category_id
ORDER BY c.category_id, p.product_id;
```

Podupit `maxima` daje po jedan maksimum za svaku kategoriju koja ima proizvode. U proveravanoj bazi rezultat obuhvata 13 kategorija; kategorija `Kitchen` nema proizvode, pa nema ni maksimalnu cenu koja bi se mogla izračunati iz `products`.

Spoljni JOIN je važan: ako bi unutrašnji podupit izabrao samo `category_id` i `MAX(unit_price)`, ne bi sadržao ime proizvoda. Spajanjem nazad na `products` pronalazimo redove koji imaju izračunatu maksimalnu cenu. Ako više proizvoda u jednoj kategoriji deli najveću cenu, ovaj oblik vraća sve njih — ne bira proizvoljni pobednički red.

---

## 8. Izbor između `IN`, `EXISTS` i `JOIN`

- Koristi **`IN`** kada spoljnji ključ treba da pripada skupu vrednosti iz jednog stupca podupita.
- Koristi **`EXISTS`** kada te zanima samo da li postoji povezani red; spoljnim upitom ne dobijaš kolone iz podupita.
- Koristi **`NOT EXISTS`** za redove bez odgovarajućeg reda, naročito kada podupit može sadržati `NULL`.
- Koristi **`JOIN`** kada su ti potrebne kolone iz obe tabele. Imaj na umu da više podudaranja može umnožiti spoljne redove, dok `IN` i `EXISTS` samo proveravaju članstvo/postojanje.
- Koristi **podupit u `FROM`** kada je koristan da prvo sažme ili transformiše podatke, a zatim želiš da spoljašnji upit obrađuje taj rezultat kao tabelu.

Ovi oblici nisu uvek međusobno zamenljivi bez promene duplikata ili `NULL` ponašanja. Izaberi ih prema značenju upita, a zatim proveri rezultat i plan izvršavanja ako performanse postanu važne.

---

## 9. Česte greške

- **Podupit za `NOT IN` vraća `NULL`:** nepoklapanja postaju nepoznata i ne prolaze `WHERE`; koristi `NOT EXISTS` ili eksplicitno ukloni `NULL` iz skupa.
- **Ograničiš podupit sa `LIMIT` misleći da ograničava prikaz:** `LIMIT` važi na nivou upita u kojem se nalazi. Za stabilan uzorak obično stavi `ORDER BY ... LIMIT` na spoljašnji upit.
- **Scalar subquery može vratiti više vrednosti:** obezbedi jednu kolonu i jednu logičku vrednost; u SQLite-u se inače koristi prvi red, što često prikriva grešku u upitu.
- **Zaboraviš alias izvedenoj tabeli:** daj alias i kvalifikuj njene kolone.
- **Tražiš proizvod u pogrešnoj tabeli:** prodaja proizvoda se vidi kroz `order_items`.
- **Vraćaš samo jedan red pri izjednačenju maksimuma:** spajanje sa agregatom po kategoriji vraća sve proizvode koji dele maksimalnu cenu.
- **Zaključiš da je podupit nužno izvršen „prvi“ ili jednom po redu:** takav redosled je koristan logički model; optimizator može transformisati upit.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [07_subqueries.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/07_subqueries.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pronađi proizvode skuplje od proseka skalarnim podupitom i kupce bez porudžbina pomoću `NOT EXISTS`. Objasni uticaj `NULL` kod `NOT IN`.

SQLAlchemy 2.0 izražava podupite kroz `select()`. Skalarni podupit pravi se sa `.scalar_subquery()`, a izvedena tabela sa `.subquery()`. `EXISTS` se pravi pozivom `.exists()` i negira se pomoću `~`.

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import (
    Category,
    Customer,
    Order,
    OrderItem,
    Product,
)

average_price = select(func.avg(Product.unit_price)).scalar_subquery()
above_average_products = (
    select(Product.product_id, Product.product_name, Product.unit_price)
    .where(Product.unit_price > average_price)
    .order_by(Product.unit_price.desc(), Product.product_id)
)

returned_customer_ids = (
    select(Order.customer_id)
    .where(
        Order.status == "Returned",
        Order.customer_id.is_not(None),
    )
)
returned_customers = (
    select(Customer.customer_id, Customer.first_name, Customer.last_name)
    .where(Customer.customer_id.in_(returned_customer_ids))
    .order_by(Customer.customer_id)
    .limit(10)
)

customer_has_order = (
    select(1)
    .select_from(Order)
    .where(Order.customer_id == Customer.customer_id)
    .exists()
)
customers_without_orders = (
    select(Customer.customer_id, Customer.first_name, Customer.last_name)
    .where(~customer_has_order)
    .order_by(Customer.customer_id)
)

per_customer = (
    select(
        Order.customer_id.label("customer_id"),
        func.count().label("order_count"),
    )
    .where(Order.customer_id.is_not(None))
    .group_by(Order.customer_id)
    .subquery("per_customer")
)
average_orders_per_customer = select(
    func.round(func.avg(per_customer.c.order_count), 3)
)

product_has_order = (
    select(1)
    .select_from(OrderItem)
    .where(OrderItem.product_id == Product.product_id)
    .exists()
)
products_never_ordered = (
    select(Product.product_id, Product.product_name)
    .where(~product_has_order)
    .order_by(Product.product_id)
)

max_per_category = (
    select(
        Product.category_id.label("category_id"),
        func.max(Product.unit_price).label("max_price"),
    )
    .group_by(Product.category_id)
    .subquery("max_per_category")
)
most_expensive_products = (
    select(
        Category.category_name,
        Product.product_id,
        Product.product_name,
        Product.unit_price,
    )
    .join(Product, Product.category_id == Category.category_id)
    .join(
        max_per_category,
        (Product.category_id == max_per_category.c.category_id)
        & (Product.unit_price == max_per_category.c.max_price),
    )
    .order_by(Category.category_id, Product.product_id)
)

with SessionLocal() as session:
    print(session.execute(above_average_products).all())
    print(session.execute(returned_customers).all())
    print(session.execute(customers_without_orders).all())
    print(session.execute(average_orders_per_customer).scalar_one())
    print(session.execute(products_never_ordered).all())
    print(session.execute(most_expensive_products).all())
```

ORM oblik ne menja semantiku SQLite-a: `NOT IN` i dalje može biti pogođen sa `NULL`, pa je `.exists()` negiran sa `~` prikladan za anti-proveru. SQLAlchemy sesija u ovom paketu koristi Brightwater radnu kopiju read-only.
