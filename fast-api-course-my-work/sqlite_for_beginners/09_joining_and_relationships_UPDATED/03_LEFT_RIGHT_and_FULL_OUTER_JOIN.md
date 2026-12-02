# 03 — LEFT, RIGHT i FULL OUTER JOIN

## Cilj lekcije

`INNER JOIN` iz prethodne lekcije prikazuje samo redove koji imaju poklapanje. Ali poslovna pitanja često traže i ono što **nema** odgovarajući red: proizvode bez stavki prodaje, kupce bez porudžbine u izabranom periodu ili porudžbine bez registrovanog kupca.

U ovoj lekciji učimo:

- šta čuva `LEFT JOIN`, `RIGHT JOIN` i `FULL OUTER JOIN`;
- kako prepoznati nepoklopljene redove pomoću `IS NULL`;
- zašto je kod `LEFT JOIN`-a bitno da li uslov stoji u `ON` ili `WHERE`;
- kako rezultat može imati više redova po roditeljskom zapisu;
- koje verzije SQLite-a podržavaju `RIGHT` i `FULL OUTER JOIN`.

Prethodna lekcija: [INNER JOIN](./02_INNER_JOIN.md).

Sledeća lekcija: [Self joins i cross joins](./04_self_joins_and_cross_joins.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN_transcript.txt) i [kursnom SQL primeru za spoljašnja spajanja](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/16_outer_joins.sql>). Rešeni SQL primeri su u [playground skripti](../playground/sql/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.sql). Primeri nad podacima provereni su read-only.

---

## 1. Šta znači „spoljašnje spajanje“?

Spoljašnja spajanja vraćaju uparene redove, ali čuvaju i određenu stranu spajanja čak i kada za nju nema poklapanja. U rezultatu se nepoklopljenoj strani dopunjuju kolone vrednošću `NULL`. To je `NULL` napravljen za rezultat upita; ne znači da je SQLite izmenio ili dodao red u tabelu.

| Vrsta spajanja | Koja strana se čuva bez poklapanja? |
| --- | --- |
| `LEFT JOIN` | Svaki red iz izvora levo od `JOIN`-a, odnosno sa leve strane. |
| `RIGHT JOIN` | Svaki red iz izvora desno od `JOIN`-a, odnosno sa desne strane. |
| `FULL OUTER JOIN` | Svaki red sa obe strane; nepoklopljeni redovi se dopunjuju sa `NULL` na suprotnoj strani. |

`LEFT JOIN` i `LEFT OUTER JOIN` znače isto; reč `OUTER` je opciona. Isto tako, možeš pisati `RIGHT JOIN` ili `RIGHT OUTER JOIN`. U sledećim primerima koristimo `LEFT JOIN` i eksplicitno `FULL OUTER JOIN`.

### Kako se pravi rezultat?

Za svaki red sa sačuvane strane SQLite traži sva poklapanja na drugoj strani prema uslovu `ON`:

- ako postoji jedno poklapanje, dobijamo jedan spojeni red;
- ako postoji više poklapanja, dobijamo po jedan red za svako;
- ako ne postoji nijedno, red sa sačuvane strane ipak se vraća, a kolone druge strane su `NULL`.

Zato JOIN ne znači „jedan red iz svake tabele“. Broj redova zavisi od veza i poklapanja. Spajanje ne sabira, ne uklanja i ne menja izvorne redove.

---

## 2. `LEFT JOIN`: zadrži sve redove sa leve strane

Tim za nabavku pita da li postoje proizvodi koji se nikada nisu pojavili ni u jednoj stavci porudžbine. Počinjemo od `products`, jer želimo sačuvati **svaki proizvod**, pa povezujemo stavke:

```sql
SELECT
    p.product_id,
    p.product_name,
    oi.order_id
FROM products AS p
LEFT JOIN order_items AS oi
    ON oi.product_id = p.product_id
ORDER BY p.product_id, oi.order_id;
```

Ovaj upit prikazuje sve proizvode i pronađene stavke. Proizvod bez ijedne stavke ipak se prikaže; njegove kolone iz `order_items` imaju `NULL`.

Da izdvojimo samo proizvode bez poklapanja, dodajemo uslov:

```sql
SELECT
    p.product_id,
    p.product_name,
    oi.order_id
FROM products AS p
LEFT JOIN order_items AS oi
    ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL
ORDER BY p.product_id;
```

U proveravanoj kopiji rezultat je:

| product_id | product_name | order_id |
| ---------: | ------------ | -------- |
| 46 | Picture Frame 8x10 | `NULL` |
| 56 | Soap Dispenser Stone | `NULL` |

### Zašto proveravamo `oi.order_id IS NULL`?

Posle `LEFT JOIN`-a postoje dve moguće situacije:

1. stavka postoji i `oi.order_id` sadrži ključ porudžbine;
2. nijedna stavka nije pronađena, pa `oi.order_id` u rezultujućem redu dobija `NULL`.

`order_id` je deo primarnog ključa stavke i u stvarnom redu ne može biti `NULL`. Zato je dobar pokazatelj da poklapanja nije bilo. Nemoj naslepo proveravati neku proizvoljnu desnu kolonu: ako ta kolona može legitimno biti `NULL`, možeš pogrešno označiti postojeće poklapanje kao nedostajuće.

Obrazac `LEFT JOIN ... WHERE desna_tabela.primarni_ključ IS NULL` često se zove **anti-join**: koristi se za pronalaženje redova iz leve tabele za koje ne postoji odgovarajući red u desnoj.

Važno je i poslovno značenje: ovaj konkretan upit pronalazi proizvode bez ijednog reda u `order_items`. Ne proverava status porudžbine. Ako bi „prodat“ značilo „nalazi se u nezakazanoj ili realizovanoj porudžbini“, trebalo bi dodati i `orders` u lanac i precizirati pravilo za `status`.

---

## 3. Važna razlika: uslov u `ON` ili u `WHERE`?

Marketing želi listu **svih kupaca** i eventualnih porudžbina iz oktobra 2026. Datum porudžbine u ovoj bazi je tekst u obliku `YYYY-MM-DD`, pa se oktobar izdvaja prefiksom `2026-10`.

### Sintaksno ispravno, ali pogrešno za traženi rezultat

```sql
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
WHERE o.order_date LIKE '2026-10%'
ORDER BY c.customer_id, o.order_id;
```

Ovaj upit vraća samo redove za koje je `o.order_date LIKE '2026-10%'` istinito. Za kupca bez odgovarajuće oktobarske porudžbine, desne kolone su `NULL`; poređenje `NULL LIKE ...` ne postaje istinito, pa `WHERE` uklanja taj red. U proveravanoj kopiji upit vraća **119 porudžbina koje se poklapaju**, pripadajući **99 kupaca** — ne svih 500 kupaca.

Upit se izvršava bez sintaksne greške, ali ne odgovara zahtevu „prikaži svakog kupca“. Uslov u `WHERE`-u poništio je praktičan efekat očuvanja nepoklopljenih kupaca.

### Uslov za oktobar stavi u `ON`

```sql
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date LIKE '2026-10%'
ORDER BY c.customer_id, o.order_id;
```

Sada uslov za datum određuje **koje porudžbine smeju da se poklope** sa kupcem. Ako kupac nema takvu porudžbinu, red kupca i dalje ostaje, a kolone `o.*` su `NULL`.

U proveravanoj kopiji rezultat ima:

- **520 redova** ukupno;
- svih **500** kupaca;
- **119** redova sa poklopljenom oktobarskom porudžbinom;
- **401** red kupca bez oktobarske porudžbine.

Zašto 520 redova, a ne 500? Kupac sa više oktobarskih porudžbina ima više redova u rezultatu. Ukupan broj redova nije isto što i broj jedinstvenih kupaca. Kada je cilj prikazati svaku porudžbinu i kupca, to ponavljanje je očekivano.

### Pravilo koje treba razumeti, a ne samo zapamtiti

- `ON` određuje uslove prema kojima se desni redovi pridružuju levima.
- `WHERE` filtrira već sastavljen rezultat.
- Ako želiš da sačuvaš sve leve redove, a ograničiš koje desne redove smatraš poklapanjem, uslov za desnu tabelu obično ide u `ON`.
- `WHERE` uslov za desnu tabelu je ispravan kada namerno želiš da odbaciš leve redove bez takvog poklapanja.

Uslovi koji se odnose samo na levu tabelu mogu se stavljati u `WHERE` kada želiš da ograničiš i skup sačuvanih redova. Nije pravilo da se svaki uslov u svakom `LEFT JOIN`-u mora nalaziti u `ON`; mesto uslova zavisi od pitanja na koje upit odgovara.

Ako želiš izdvojiti baš kupce **bez** oktobarske porudžbine, možeš ostaviti oktobarski uslov u `ON`, a zatim proveriti nenullabilni ključ porudžbine:

```sql
SELECT
    c.customer_id,
    c.first_name
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date LIKE '2026-10%'
WHERE o.order_id IS NULL
ORDER BY c.customer_id;
```

U proveravanoj kopiji ovo vraća 401 kupca. I ovde `o.order_id` je pouzdan pokazatelj da nije nađena odgovarajuća oktobarska porudžbina.

---

## 4. `RIGHT JOIN`: sačuvaj desnu stranu

`RIGHT JOIN` je ogledalo `LEFT JOIN`-a: sačuva svaki red iz tabele desno od `RIGHT JOIN`, a za nepostojeće leve redove vrati `NULL` kolone sa leve strane.

Primer koji čuva svaku porudžbinu, uključujući i onu bez registrovanog kupca:

```sql
SELECT
    o.order_id,
    c.customer_id,
    c.first_name,
    c.last_name
FROM customers AS c
RIGHT JOIN orders AS o
    ON o.customer_id = c.customer_id
ORDER BY o.order_id
LIMIT 10;
```

Zato što je `orders` desna strana, porudžbine ostaju u rezultatu čak i kada je `customer_id` `NULL` ili nema odgovarajućeg reda kupca.

U Brightwater kopiji ovo spajanje čuva svih **3413** porudžbina: **2941** se poklapa sa kupcem, dok je kod **472** kupaca nema. Ti redovi imaju `NULL` u kolonama `c.*`.

### `RIGHT JOIN` često može da se napiše kao `LEFT JOIN`

Prethodni upit je ekvivalentan sledećem:

```sql
SELECT
    o.order_id,
    c.customer_id,
    c.first_name,
    c.last_name
FROM orders AS o
LEFT JOIN customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;
```

Zamenili smo redosled tabela, pa je željena sačuvana strana sada leva. Mnogi timovi daju prednost ovom obliku jer se lakše prati koja je tabela sačuvana.

### Verzija SQLite-a

SQLite podržava `RIGHT JOIN` i `FULL OUTER JOIN` počev od **3.39.0**. Transkript navodi 3.19; to je greška u transkriptu. U ovoj proveri `sqlite3` CLI koristi verziju `3.54.1`, a projektni Python SQLite `3.45.1`, pa oba okruženja podržavaju naredne primere. Verzija SQLite-a u CLI-ju i Python-u može se razlikovati; proveri klijent koji stvarno izvršava upit:

```sql
SELECT sqlite_version();
```

Zvanična napomena o promeni: [SQLite 3.39.0 release notes](https://sqlite.org/releaselog/3_39_0.html).

---

## 5. `FULL OUTER JOIN`: sačuvaj obe strane

`FULL OUTER JOIN` vraća:

1. sve kombinacije koje zadovoljavaju `ON`;
2. leve redove bez poklapanja, sa `NULL` kolonama desne strane;
3. desne redove bez poklapanja, sa `NULL` kolonama leve strane.

Pregledaj proizvode i dobavljače, pa izdvoji samo nepoklopljene:

```sql
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM products AS p
FULL OUTER JOIN suppliers AS s
    ON s.supplier_id = p.supplier_id
WHERE p.product_id IS NULL
   OR s.supplier_id IS NULL
ORDER BY p.product_id, s.supplier_id;
```

U proveravanoj kopiji rezultat je jedan proizvod bez dobavljača:

| product_id | product_name | supplier_id | supplier_name |
| ---------: | ------------ | ----------- | ------------- |
| 58 | Bath Robe Waffle | `NULL` | `NULL` |

U ovoj verziji podataka svaki dobavljač ima bar jedan proizvod, pa nema reda koji predstavlja dobavljača bez proizvoda. Ako bi postojala takva strana, `FULL OUTER JOIN` bi je sačuvao sa `p.* = NULL`.

Uslov `WHERE p.product_id IS NULL OR s.supplier_id IS NULL` koristi primarne ključeve kao pokazatelje nepoklapanja. Ako ukloniš `WHERE`, videćeš i poklopljene proizvode i dobavljače. `OR` je važan jer želimo nepoklopljene redove sa **bilo koje** strane.

---

## 6. Vežba iz transkripta: prodavnice i zaposleni

Upit treba da prikaže svaku prodavnicu i zaposlene koji su joj dodeljeni:

```sql
SELECT
    s.store_id,
    s.store_name,
    e.employee_id,
    e.first_name,
    e.last_name
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
ORDER BY s.store_id, e.employee_id;
```

U proveravanoj kopiji se prikažu svih šest prodavnica i 37 redova zaposlenih koji su povezani sa njima. Ako bi prodavnica bila bez zaposlenih, ona bi se i dalje pojavila jednom, sa `NULL` u kolonama `e.*`.

Tražimo li samo prodavnice bez zaposlenih, dodajemo:

```sql
SELECT
    s.store_id,
    s.store_name
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
WHERE e.employee_id IS NULL
ORDER BY s.store_id;
```

Ovaj upit u proveravanoj kopiji ne vraća redove: sve prodavnice imaju bar jednog povezanog zaposlenog. Prazan rezultat je validan odgovor, ne SQL greška.

---

## 7. Česte greške i rubni slučajevi

### Proveri nenullabilnu kolonu desne tabele

Za anti-join testiraj primarni ključ desne tabele ili drugu kolonu za koju znaš da ne može biti `NULL` u stvarnom redu. Ako proveravaš opcionu kolonu, kao `shipped_date`, red može postojati a ta vrednost biti `NULL`; pogrešno bi ga proglasio nepoklopljenim.

### `COUNT(*)` i broj poklapanja nisu isto

Kod `LEFT JOIN`-a nepoklopljeni levi red i dalje postoji u rezultatu, pa ga `COUNT(*)` broji. `COUNT(desna_tabela.primarni_ključ)` ne broji `NULL` i zato može da posluži kao broj poklopljenih redova. Ipak, ako se desna strana poklapa više puta, oba broja rade nad rezultujućim redovima, ne automatski nad jedinstvenim roditeljima.

### Filtriranje desne tabele može promeniti značenje

`WHERE right_table.column = ...` uklanja redove gde je ta desna kolona `NULL`. Ako je zahtev da se sačuvaju svi levi redovi, proveri da li filter pripada u `ON`. Nemoj premeštati uslov mehanički: nekad je cilj baš da ostanu samo redovi sa poklapanjem.

### `FULL OUTER JOIN` plus `WHERE` može suziti rezultat

Puni spoljni spoj sa `WHERE p.id IS NULL OR s.id IS NULL` namerno vraća samo nepoklopljene redove. To nije isto što i pun rezultat `FULL OUTER JOIN`-a. Ako izostaviš uslov, videćeš sva poklapanja i sve nepoklopljene redove.

### Podaci mogu da se razlikuju

Brojevi i primeri sa kupcima, proizvodima i dobavljačima odnose se na trenutno proverenu Brightwater kopiju. U drugoj verziji baze proveri šemu, verziju SQLite-a i stvarne rezultate; ne zaključuj da prazan rezultat znači da je sam obrazac pogrešan.

---

## Sažetak

- `LEFT JOIN` čuva sve redove sa leve strane; nepoklopljene desne kolone postaju `NULL`.
- `RIGHT JOIN` čuva desnu stranu; često se može jasnije napisati zamenom strana i korišćenjem `LEFT JOIN`.
- `FULL OUTER JOIN` čuva nepoklopljene redove sa obe strane.
- `LEFT JOIN ... WHERE desni_primarni_ključ IS NULL` pronalazi leve redove bez poklapanja.
- Kod `LEFT JOIN`-a filter u `ON` ograničava poklapanja, a `WHERE` filtrira rezultat; položaj uslova menja značenje.
- SQLite podržava `RIGHT` i `FULL OUTER JOIN` od verzije 3.39.0.

---

## Vežbe

Vežbaj nad Brightwater radnom kopijom u read-only režimu:

1. Prikaži sve proizvode i njihove stavke porudžbine. Zatim izdvoji proizvode bez stavki. Zašto proveravaš `oi.order_id IS NULL`, a ne neku proizvoljnu kolonu?
2. Pokreni oba upita za kupce i porudžbine iz oktobra 2026. Objasni razliku između 119 i 520 redova i utvrdi koliko jedinstvenih kupaca se pojavljuje u svakom rezultatu.
3. Prepravi `customers RIGHT JOIN orders` kao `orders LEFT JOIN customers`. Koja strana ostaje sačuvana?
4. Upotrebi `FULL OUTER JOIN` za poređenje proizvoda i dobavljača. Koji redovi su nepoklopljeni i zašto je u `WHERE` uslovu `OR`, a ne `AND`?
5. Prikaži sve prodavnice i njihove zaposlene, pa izdvoji prodavnice bez zaposlenih. Šta znači ako drugi upit ne vrati redove?
6. Pre nego što koristiš `RIGHT` ili `FULL OUTER JOIN`, proveri `sqlite_version()` u SQLite CLI-ju i u Python konekciji. Zašto te verzije ne moraju biti iste?

Playground skripta sadrži proverene SQL odgovore. Zaseban CLI `.txt` fajl nije potreban jer ova lekcija nema CLI-specifične komande.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [03_LEFT_RIGHT_and_FULL_OUTER_JOIN.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Uporedi uslov oktobarskog datuma u `ON` i u `WHERE` kod levog spoja. Zatim proveri rezultate obrnutog LEFT JOIN-a i punog spoja.

Za SQLAlchemy primer koristi postojeće modele i `SessionLocal` iz [Brightwater paketa](../sqlalchemy_brightwater/README.md). SQLAlchemy `.outerjoin()` pravi levi spoljni spoj; `.join(..., full=True)` traži puni spoljni spoj. Uspeh `FULL OUTER JOIN` upita zavisi i od verzije SQLite biblioteke ispod drajvera.

### Proizvodi bez stavki

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import OrderItem, Product

statement = (
    select(Product.product_id, Product.product_name, OrderItem.order_id)
    .outerjoin(Product.order_items)
    .where(OrderItem.order_id.is_(None))
    .order_by(Product.product_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`Product.order_items` je mapirana relacija. Provera `OrderItem.order_id.is_(None)` se prevodi u SQL `IS NULL`; u početnoj kopiji upit vraća dva proizvoda bez stavki.

### Svi kupci, samo oktobarske porudžbine

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order

statement = (
    select(Customer.customer_id, Customer.first_name, Order.order_id, Order.order_date)
    .outerjoin(Customer.orders.and_(Order.order_date.like("2026-10%")))
    .order_by(Customer.customer_id, Order.order_id)
)

with SessionLocal() as session:
    rows = session.execute(statement).all()

print(len(rows))
```

`Customer.orders.and_(...)` dodaje uslov datuma u `ON`, pa se čuva svih 500 kupaca. Rezultat ima 520 redova jer neki kupci imaju više oktobarskih porudžbina. Ako isti filter staviš u `.where(...)`, dobijaš samo 119 redova sa poklapanjem.

### `RIGHT JOIN` kao obrnuti `LEFT JOIN`

ORM oblik sa `Order` na sačuvanoj strani:

```python
statement = (
    select(Order.order_id, Customer.customer_id, Customer.first_name)
    .select_from(Order)
    .outerjoin(Order.customer)
    .order_by(Order.order_id)
)
```

Ovo čuva sve porudžbine i predstavlja isti izbor redova kao `customers RIGHT JOIN orders`. `Order.customer` navigira mapiranu vezu; ne dodaje ograničenje niti menja podatke.

### `FULL OUTER JOIN`

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Product, Supplier

statement = (
    select(Product.product_id, Product.product_name, Supplier.supplier_id, Supplier.supplier_name)
    .select_from(Product)
    .join(Supplier, Supplier.supplier_id == Product.supplier_id, full=True)
    .where(
        Product.product_id.is_(None)
        | Supplier.supplier_id.is_(None)
    )
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`full=True` generiše `FULL OUTER JOIN`; u početnoj kopiji se vraća `Bath Robe Waffle` bez dobavljača. Proveri SQLite verziju u Python-u pomoću `select(func.sqlite_version())` (uz `func` uvezen iz SQLAlchemy-ja) ili proveri `SELECT sqlite_version()` u odgovarajućem klijentu pre pokretanja primera na drugom okruženju. Ovi primeri samo čitaju radnu kopiju.
