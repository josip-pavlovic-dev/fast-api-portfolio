# 07 — Podupiti u PostgreSQL-u

## Cilj lekcije

**Podupit** je `SELECT` upit ugnežđen unutar drugog upita. U zavisnosti od mesta na kom se koristi, može da vrati jednu vrednost, skup vrednosti ili redove koji se u spoljašnjem upitu koriste kao izvedena tabela. Podupiti omogućavaju da se poslovno pitanje izrazi bez privremenog upisa podataka u bazu: na primer, proizvodi skuplji od proseka, kupci sa vraćenim porudžbinama, kupci bez porudžbina i najskuplji proizvodi po kategoriji.

Ova lekcija prati [SQLite lekciju 07](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/07_subqueries.md) i koristi Brightwater PostgreSQL bazu `brightwater_postgresql_practice` na portu `5433`. Prethodna lekcija u oblasti obrađuje [`GROUP BY`, `HAVING` i `STRING_AGG()`](./06_postgresql_group_by_having_and_string_agg.md), a naredna je [PostgreSQL lekcija o CTE-jevima](./08_postgresql_common_table_expressions_including_recursive_ctes.md), u paru sa [SQLite lekcijom 08](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md). Za šire pravilo o trovalentnoj logici `IN` i `NOT IN` pogledaj i [PostgreSQL lekciju o operatorima](../04_postgresql_operators/02_postgresql_IN_operator.md).

## Priprema i pokretanje

Primeri su samo za čitanje. SQL vežba je u [07_postgresql_subqueries.sql](../sql/09_joining_and_relationships_UPDATED/07_postgresql_subqueries.sql), a SQLAlchemy 2.0 primer u [07_subqueries.py](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/07_subqueries.py). Iz korena repozitorijuma pokreni SQL skriptu nad PostgreSQL 19 klasterom ovako:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/07_postgresql_subqueries.sql
```

Port `5433` je važan jer port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Zaseban CLI `.txt` fajl nije potreban; ova lekcija koristi obične `SELECT` upite, bez posebnih `psql` meta-komandi.

## 1. Vrste podupita

Podupit može biti **skalarni** kada služi kao jedna vrednost, **podupit sa skupom vrednosti** kada se koristi uz `IN`, **uslovni podupit** kada se koristi uz `EXISTS`, ili **izvedena tabela** kada se nalazi u `FROM`. Ovo su različiti načini upotrebe rezultata istog osnovnog oblika `SELECT` upita.

```mermaid
flowchart TD
    Outer["Spoljašnji SELECT"] --> Scalar["Skalar: jedna vrednost"]
    Outer --> Set["IN: jedna kolona, nula ili više redova"]
    Outer --> Predicate["EXISTS / NOT EXISTS: postoji li red?"]
    Outer --> Derived["FROM: izvedena tabela sa kolonama"]
    Outer -. "korelacija: unutrašnji upit koristi spoljni alias" .-> Inner["Unutrašnji SELECT"]
```

**Nekorelisan podupit** ne zavisi od reda iz spoljašnjeg upita; prosek cene u sledećem primeru isti je za svaki proizvod. **Korelisani podupit** referencira kolonu iz spoljašnjeg upita, kao kada se za svakog kupca proveravaju njegove porudžbine. Korelacija opisuje logičku zavisnost, ali ne dokazuje da će PostgreSQL fizički izvršiti ceo unutrašnji upit iznova za svaki red; planer može da preuredi ili optimizuje ekvivalentan izraz.

## 2. Skalarni podupit: proizvodi skuplji od proseka

**Skalarni podupit** vraća jednu kolonu i najviše jedan red, pa se njegov rezultat može porediti sa vrednošću iz spoljašnjeg upita. Ovde unutrašnji upit računa prosečnu cenu svih proizvoda, a spoljašnji bira proizvode skuplje od tog proseka:

```sql
SELECT
    p.product_id,
    p.product_name,
    p.unit_price
FROM public.products AS p
WHERE p.unit_price > (
    SELECT AVG(p2.unit_price)
    FROM public.products AS p2
)
ORDER BY p.unit_price DESC, p.product_id;
```

U aktuelnim read-only kopijama `brightwater_practice.db` i `brightwater_postgresql_practice` postoji 60 proizvoda čije cene daju zbir `5790.87` i prosek `96.5145`; 17 proizvoda je iznad tog proseka. SQLite teorijski fajl trenutno navodi prosek `233.12`, ali ta vrednost ne odgovara podacima u proveravanoj radnoj kopiji. Zbog toga SQL iznad koristi stvarnu vrednost koju računa baza, umesto zastarelog broja iz teksta.

Skalarni podupit u PostgreSQL-u mora vratiti jednu kolonu i najviše jedan red. Ako vrati nula redova, njegova vrednost je `NULL`; ako vrati više od jednog reda, PostgreSQL prijavljuje grešku umesto da tiho izabere jedan. SQLite u ovom slučaju koristi prvu kolonu prvog reda, što može prikriti grešku u logici. Agregat bez `GROUP BY`, kao `AVG()` u ovom primeru, daje jedan red; kada nema nenultih ulaznih vrednosti, vrednost `AVG()` u tom redu je ipak `NULL`.

Skalarni podupit može se pojaviti i u `SELECT` listi. Sledeći primer za svakog kupca računa broj njegovih porudžbina:

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    (
        SELECT COUNT(*)
        FROM public.orders AS o
        WHERE o.customer_id = c.customer_id
    ) AS order_count
FROM public.customers AS c
ORDER BY c.customer_id
LIMIT 5;
```

Unutrašnji upit je korelisan zato što koristi `c.customer_id` iz spoljašnjeg reda. `LIMIT 5` je u spoljašnjem upitu i ograničava prikazane kupce; sortiran redosled po ID-ju čini uzorak ponovljivim.

## 3. Podupit sa listom: `IN`

Podupit uz `IN` mora da izabere jednu kolonu, ali može da vrati nula, jedan ili više redova. Sledeći upit proverava da li je ID kupca među ID-jevima kupaca koji imaju bar jednu porudžbinu sa statusom `Returned`:

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier
FROM public.customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM public.orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
)
ORDER BY c.customer_id
LIMIT 10;
```

U proveravanoj kopiji 78 kupaca ima bar jednu vraćenu porudžbinu; gornji upit prikazuje prvih deset. Podupit može vratiti isti `customer_id` više puta ako je kupac imao više vraćenih porudžbina, ali duplikati unutar liste ne dupliraju red kupca u spoljašnjem rezultatu. `DISTINCT` u podupitu zato nije potreban za ispravnost ovog oblika.

`LIMIT` pripada nivou upita na kom je napisan: ovde ograničava spoljašnje kupce, a ne broj ID-jeva koji se traže u podupitu. Ako želiš stabilno ograničen uzorak iz unutrašnjeg upita, `ORDER BY` i `LIMIT` moraju biti unutar tog podupita, uz jasno definisano značenje.

Ako podupit u `IN` vrati `NULL`, nepoklopljena vrednost može dati `UNKNOWN` umesto `FALSE`. `WHERE` zadržava samo `TRUE`, pa se takav red ne prikazuje; detaljniji pregled `IN`, `NOT IN`, `NULL` i praznih skupova nalazi se u [lekciji o PostgreSQL operatoru `IN`](../04_postgresql_operators/02_postgresql_IN_operator.md).

## 4. Zašto `NOT IN` može dati pogrešan odgovor

Na prvi pogled, sledeći upit broji kupce koji se ne pojavljuju među kupcima porudžbina:

```sql
SELECT COUNT(*) AS not_in_result_count
FROM public.customers AS c
WHERE c.customer_id NOT IN (
    SELECT o.customer_id
    FROM public.orders AS o
);
```

U proveravanoj kopiji rezultat je `0`, iako četiri kupca nemaju nijednu porudžbinu. `orders.customer_id` je nullable i podupit sadrži `NULL` za porudžbine bez poznatog kupca. Kada nema konkretnog poklapanja, poređenje sa članom `NULL` ostaje nepoznato; negacija nepoznatog rezultata je i dalje nepoznata, a `WHERE` takav red odbacuje.

| Provera                 | Rezultat           | Razlog                                                              |
| ----------------------- | ------------------ | ------------------------------------------------------------------- |
| `7 IN (1, 7, NULL)`     | `TRUE`             | Nađena je konkretna vrednost `7`.                                   |
| `7 NOT IN (1, 7, NULL)` | `FALSE`            | `NOT` negira tačan rezultat `IN`.                                   |
| `8 IN (1, 7, NULL)`     | `NULL` / `UNKNOWN` | Nijedna vrednost se ne poklapa, a poređenje sa `NULL` nije poznato. |
| `8 NOT IN (1, 7, NULL)` | `NULL` / `UNKNOWN` | Negacija nepoznatog ostaje nepoznata.                               |

Ovo je posledica SQL tro-vrednosne logike `TRUE`, `FALSE` i `UNKNOWN` (`NULL`), a ne specifična greška PostgreSQL-a. Promena `=` u `!=` ne rešava problem.

### `NOT EXISTS` za proveru da povezani red ne postoji

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM public.orders AS o
    WHERE o.customer_id = c.customer_id
)
ORDER BY c.customer_id;
```

Rezultat su četiri kupca: Nora Young, Amelia Martin, Carlos Garcia i Zoe Wright. Ovo je korelisani podupit zato što poredi `o.customer_id` sa ID-jem trenutnog spoljašnjeg kupca. `EXISTS` je tačan kada podupit vrati bar jedan red, a `NOT EXISTS` je tačan kada ne vrati nijedan. Vrednost iz `SELECT` liste unutrašnjeg upita nije bitna, pa je uobičajeno i jasno pisati `SELECT 1`; `LIMIT 1` nije potreban.

Za ovaj konkretan model `NOT IN` bi se mogao popraviti tako što bi se iz unutrašnje liste uklonili `NULL` ključevi pomoću `WHERE o.customer_id IS NOT NULL`. `NOT EXISTS` obično jasnije izražava poslovno pitanje „ne postoji povezani red“ i ne postaje `UNKNOWN` samo zato što nepovezani red sadrži `NULL`. Ipak, ako je spoljašnji ključ sam nullable, običan uslov `o.customer_id = c.customer_id` neće smatrati dve `NULL` vrednosti jednakim; odluči da li takav spoljašnji red treba zadržati i dodaj odgovarajući uslov.

## 5. Podupit u `FROM`: izvedena tabela

Podupit u `FROM` vraća skup redova koji spoljašnji upit koristi kao privremeni izvor. Takav rezultat zove se **izvedena tabela** i u PostgreSQL-u mora imati alias. Sledeći primer prvo broji porudžbine po identifikovanom kupcu, a zatim računa prosek brojeva po kupcu:

```sql
SELECT
    ROUND(AVG(per_customer.order_count), 3) AS average_orders_per_customer,
    COUNT(*) AS customers_count
FROM (
    SELECT
        o.customer_id,
        COUNT(*) AS order_count
    FROM public.orders AS o
    WHERE o.customer_id IS NOT NULL
    GROUP BY o.customer_id
) AS per_customer;
```

Rezultat u proveravanoj kopiji je `5.929` porudžbina u proseku za `496` kupaca. Unutrašnji upit proizvodi jedan red po kupcu; spoljni upit računa prosek nad tim 496 brojeva. Uslov `customer_id IS NOT NULL` znači da se 472 porudžbine bez kupca ne računaju kao dodatni kupac.

Alias `per_customer` daje ime izvedenoj tabeli, a njene izabrane kolone dostupne su spolja kao `per_customer.order_count`. Ako unutrašnji upit ne vrati nijednog kupca, agregatni spoljašnji upit i dalje vraća jedan red: `COUNT(*)` je `0`, a `AVG(...)` je `NULL`. Za razliku od toga, grupisani unutrašnji upit sam ne stvara redove za grupe koje nemaju ulazne podatke.

## 6. Korelisani `NOT EXISTS`: proizvodi bez porudžbina

Provera da li je proizvod naručen mora da prati vezu do stavki porudžbine: proizvod se povezuje sa `orders` preko `order_items`. Sledeći upit zadržava proizvod kada ne postoji nijedna stavka koja se odnosi na njegov ID:

```sql
SELECT
    p.product_id,
    p.product_name
FROM public.products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM public.order_items AS oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;
```

U proveravanoj kopiji rezultat su `Picture Frame 8x10` i `Soap Dispenser Stone`. `NOT EXISTS` proverava svaku konkretnu vezu prema proizvodu; izostanak vrednosti u nekoj drugoj, nepovezanoj stavci ne može slučajno da pokvari rezultat, kao što bi to mogao `NULL` u podupitu za `NOT IN`.

## 7. Izvedena tabela: svi najskuplji proizvodi po kategoriji

Unutrašnji podupit ispod izračunava najveću cenu po kategoriji. Spoljašnji upit spaja taj rezultat sa `products` da bi pronašao pune redove proizvoda koji imaju tu cenu, a zatim sa `categories` radi prikaza naziva:

```sql
SELECT
    c.category_id,
    c.category_name,
    p.product_id,
    p.product_name,
    p.unit_price
FROM (
    SELECT
        p2.category_id,
        MAX(p2.unit_price) AS max_price
    FROM public.products AS p2
    GROUP BY p2.category_id
) AS maxima
JOIN public.products AS p
    ON p.category_id = maxima.category_id
   AND p.unit_price = maxima.max_price
JOIN public.categories AS c
    ON c.category_id = maxima.category_id
ORDER BY c.category_id, p.product_id;
```

U ovoj kopiji rezultat obuhvata 13 kategorija koje imaju proizvode; `Kitchen` nema proizvode, pa nema ni maksimuma koji bi unutrašnji podupit mogao izračunati. Spajanje po kategoriji i maksimalnoj ceni vraća sve proizvode izjednačene na vrhu, umesto da proizvoljno bira samo jedan.

Ovaj obrazac je koristan kada su ti potrebni svi redovi koji odgovaraju agregatnoj granici. Ako bi ti trebao samo najveći iznos, mogao bi prikazati `MAX(unit_price)` bez ponovnog spajanja na `products`; kada su ti potrebni atributi pobedničkih redova, moraš ih povezati sa izračunatim maksimumom ili upotrebiti drugi odgovarajući obrazac.

## 8. Izbor između `IN`, `EXISTS`, `JOIN` i podupita u `FROM`

| Oblik                   | Kada odgovara pitanju                                        | Važno ponašanje                                                               |
| ----------------------- | ------------------------------------------------------------ | ----------------------------------------------------------------------------- |
| Skalarni podupit        | Potrebna je jedna vrednost, na primer globalni prosek.       | Mora vratiti jednu kolonu i najviše jedan red.                                |
| `IN (subquery)`         | Proveravaš da li vrednost pripada skupu iz jedne kolone.     | Duplikati u podupitu ne dupliraju spoljašnje redove.                          |
| `EXISTS` / `NOT EXISTS` | Zanima te da li postoji ili ne postoji povezani red.         | Vrednosti iz unutrašnje `SELECT` liste nisu bitne; uslov može biti korelisan. |
| `JOIN`                  | Potrebne su ti kolone sa obe strane veze.                    | Više poklapanja može umnožiti spoljašnje redove.                              |
| Podupit u `FROM`        | Želiš da spoljašnji upit obradi prethodno izračunate redove. | Daj izvedenoj tabeli alias i imenuj kolone koje ćeš koristiti spolja.         |

Ovi oblici nisu automatski međusobno zamenljivi: mogu različito da tretiraju `NULL`, duplikate i redove bez poklapanja. Biraj sintaksu prema značenju poslovnog pitanja, a ne prema pretpostavci da je jedan oblik uvek brži. PostgreSQL planer može transformisati ekvivalentne upite; ako performanse postanu važne, meri ih i pregledaj plan izvršavanja umesto da zaključuješ samo iz izgleda SQL-a.

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 gradi sve ove oblike pomoću `select()`. Poziv `.scalar_subquery()` predstavlja `SELECT` kao skalarni SQL izraz; `.subquery("alias")` daje izvedenu tabelu čije su kolone dostupne kroz `.c`; `.in_(select_statement)` koristi listu iz jednog stupca; a `.exists()` pravi predikat koji se negira pomoću `~` za `NOT EXISTS`.

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_brightwater.models import Customer, Order, Product

average_price = select(func.avg(Product.unit_price)).scalar_subquery()
above_average_products = (
    select(Product.product_id, Product.product_name, Product.unit_price)
    .where(Product.unit_price > average_price)
    .order_by(Product.unit_price.desc(), Product.product_id)
)

returned_customer_ids = select(Order.customer_id).where(
    Order.status == "Returned",
    Order.customer_id.is_not(None),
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
```

`.scalar_subquery()` označava SQL oblik, ali ne garantuje da će proizvoljan unutrašnji `SELECT` vratiti najviše jedan red; PostgreSQL i dalje prijavljuje grešku ako se to pravilo prekrši tokom izvršavanja. Isti `NULL` oprez važi za `.not_in(...)` kao za SQL `NOT IN`, dok `~exists()` jasno izražava anti-proveru. Kompletan [SQLAlchemy Brightwater primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/07_subqueries.py) izvršava sve oblike nad postojećom read-only sesijom; nemoj pozivati `Base.metadata.create_all()` niti menjati kursnu bazu.
