# 01 — Tabele, ključevi i relacije

## Cilj lekcije

Menadžer pita: „Ko je postavio porudžbinu 10500 i gde taj kupac živi?“ Tabela `orders` sadrži identifikator kupca, ali ne i njegovo ime i grad. Da bismo odgovorili, povezujemo podatke iz odvojenih tabela pomoću ključeva.

U ovoj lekciji učimo:

- zašto se povezani podaci organizuju u više tabela;
- šta primarni i strani ključevi znače i kako se razlikuju;
- kako čitati veze jedan-prema-više i više-prema-više;
- zašto `order_items` povezuje porudžbine i proizvode;
- kako pratiti vezu pomoću podupita pre nego što naučimo `JOIN`;
- šta `NULL` u stranom ključu govori, a šta ne govori;
- zašto deklarisani strani ključ ne garantuje da ga SQLite trenutno sprovodi.

Prethodna lekcija: [Projekat 1 — oktobarski izveštaj prodavnice](../08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md).

Sledeća lekcija: [INNER JOIN](./02_INNER_JOIN.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships_transcript.txt) i [kursnom SQL primeru za ključeve](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/14_keys.sql>). Primeri podataka provereni su u Brightwater radnoj kopiji, samo za čitanje.

---

## 1. Priprema: Brightwater samo za čitanje

Iz root-a repozitorijuma, u Bash-u:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U SQLite CLI promptu možeš uključiti čitljiv prikaz:

```text
.headers on
.mode column
.nullvalue [NULL]
```

U nastavku su samo `SELECT` upiti i `PRAGMA` provere. Ne menjaju ni izvornu Brightwater bazu ni njenu radnu kopiju.

---

## 2. Zašto ne držimo sve u jednoj velikoj tabeli?

Zamisli tabelu u kojoj je svaki red porudžbine ponavljao ime, email, grad i adresu kupca:

| order_id | customer_id | customer_name | customer_email | customer_city | order_date |
| -------: | ----------: | ------------- | -------------- | ------------- | ---------- |
|    10500 |          93 | Chloe Allen   | ...            | Austin        | 2025-04-18 |
|    10520 |          93 | Chloe Allen   | ...            | Austin        | 2025-04-20 |

Ako isti kupac ima četrnaest porudžbina, njegovi podaci bi se ponovili četrnaest puta. To stvara anomalije:

- **Anomalija ažuriranja:** promena email-a mora da se uradi u svakom redu. Ako se neki propusti, baza sadrži dve verzije email-a.

- **Anomalija umetanja:** u dizajnu koji zahteva porudžbinu možda ne možeš da sačuvaš novog kupca pre nego što kupac nešto naruči.

- **Anomalija brisanja:** brisanje poslednje porudžbine moglo bi da ukloni i jedinu kopiju podataka o kupcu.

Umesto toga, kupac se čuva u `customers`, a porudžbina u `orders`. U porudžbini ostaje `customer_id` — ključ koji omogućava da dođemo do reda kupca.

Ovakva organizacija je deo **normalizacije**: odvojiti činjenice o različitim vrstama entiteta kako bi se umanjilo nepotrebno ponavljanje i rizik od nedoslednosti. To ne znači da je svako ponavljanje pogrešno. Na primer, `order_items.unit_price` može namerno čuvati cenu naplaćenu u trenutku kupovine. To je istorijski podatak o transakciji, a ne nužno kopija cene koju danas prikazuje katalog proizvoda.

---

## 3. Primarni ključ: kako prepoznati jedan red?

**Primarni ključ** (primary key, PK) je kolona ili skup kolona koji identifikuje red u tabeli. Vrednost ključa mora biti jedinstvena, a ključ ne predstavlja nedostajući podatak.

U Brightwater bazi:

- `customers.customer_id` identifikuje kupca;
- `orders.order_id` identifikuje porudžbinu;
- `stores.store_id` identifikuje prodavnicu;
- `products.product_id` identifikuje proizvod.

Na primer, ime nije dobar primarni ključ za kupca: dve osobe mogu imati isto ime, a istoj osobi ime može da se promeni. Identifikator je stabilniji izbor. Takav identifikator se često zove **surrogate key** (surogatni ključ); vrednost nema poslovno značenje osim identifikacije reda.

---

### Ključ ne mora biti jedna kolona

Primarni ključ može biti **kompozitni** — sastavljen od više kolona. Tabela `order_items` predstavlja redove stavki unutar porudžbine. Njena šema koristi:

```text
PRIMARY KEY (order_id, line_no)
```

To znači da broj reda `line_no` mora biti jedinstven unutar porudžbine; isti `line_no` sme se pojaviti u drugoj porudžbini.

Zajedno, `order_id` i `line_no` identifikuju tačno jednu stavku. Zato nije tačno da svaka tabela mora imati jednu kolonu čiji naziv završava na `_id`.

U ovom primeru možeš pregledati deklaracije:

```sql
PRAGMA table_info(orders);
PRAGMA table_info(order_items);
```

U rezultatu `PRAGMA table_info`, vrednost `pk` označava primarni ključ; kod kompozitnog ključa redosledni brojevi pokazuju koje kolone učestvuju. `notnull` prikazuje deklaraciju `NOT NULL`, ali SQLite ima i posebna pravila za `INTEGER PRIMARY KEY`.

U običnoj SQLite tabeli te kolone je alias za `rowid`; kada se za nju unese `NULL`, SQLite automatski dodeljuje identifikator umesto da sačuva `NULL`.

Više detalja: [SQLite tipovi podataka — `INTEGER PRIMARY KEY`](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

## 4. Strani ključ: veza ka drugom redu

**Strani ključ** (foreign key, FK) je kolona ili skup kolona čija vrednost upućuje na ključ u drugoj tabeli. U šemi Brightwater baze:

| Tabela sa FK (child) | Kolona FK     | Tabela na koju upućuje (parent) | Ciljna kolona |
| -------------------- | ------------- | ------------------------------- | ------------- |
| `orders`             | `customer_id` | `customers`                     | `customer_id` |
| `orders`             | `store_id`    | `stores`                        | `store_id`    |
| `order_items`        | `order_id`    | `orders`                        | `order_id`    |
| `order_items`        | `product_id`  | `products`                      | `product_id`  |

Nazivi child i parent opisuju smer zavisnosti: porudžbina sadrži `customer_id` i može da referencira kupca; kupac ne mora da sadrži listu svih svojih porudžbina u istoj koloni.

Deklaracije možeš pregledati bez menjanja baze:

```sql
PRAGMA foreign_key_list(orders);
PRAGMA foreign_key_list(order_items);
```

To pokazuje veze zapisane u DDL-u. Samo poklapanje naziva kolona — na primer, dve kolone nazvane `customer_id` — nije dovoljno da baza ima strani ključ. Veza mora biti deklarisana kroz `REFERENCES` ili odgovarajuće ograničenje.

Roditeljski ključ na koji se referencira mora biti `PRIMARY KEY` ili imati `UNIQUE` ograničenje/indeks. Strani ključ zato ne može bezbedno pokazivati na kolonu koja ima ponovljene vrednosti.

---

### `NULL` u stranom ključu

U `orders`, kolone `customer_id` i `store_id` nisu obavezne (`NOT NULL` nije deklarisan). Zato red porudžbine može postojati bez poznatog ili dodeljenog kupca, prodavnice, ili oba. `NULL` ne znači da postoji roditeljski red čiji ID glasi NULL; znači da vrednost veze nedostaje, pa nije moguće pratiti tu vezu.

Provera početne Brightwater kopije:

```sql
SELECT
    COUNT(*) AS all_orders,
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS without_customer,
    SUM(CASE WHEN store_id IS NULL THEN 1 ELSE 0 END) AS without_store
FROM orders;
```

U kopiji korišćenoj za proveru rezultat je `3413`, `472`, `1530`. To su podaci ove kopije, ne pravilo za sve Brightwater verzije. Da bi sačuvao redove sa nedostajućim ključem prilikom spajanja tabela, upit mora izričito uzeti u obzir `NULL`; temu obrađuju naredne lekcije o join-ovima.

---

### Deklarisan FK nije isto što i aktivna provera

SQLite može da ima `REFERENCES` ograničenje u šemi, a da provera stranih ključeva nije uključena za trenutnu konekciju. Proveri stanje:

```sql
PRAGMA foreign_keys;
PRAGMA foreign_key_check;
```

`PRAGMA foreign_keys` prikazuje da li se ograničenja proveravaju u **ovoj konekciji**. U konekcijama korišćenim za proveru Brightwater kopije vrednost je bila `0`; to ne dokazuje da je uvek isključeno u svakoj SQLite instalaciji. SQLite verzija ili konfiguracija mogu uticati na podrazumevano ponašanje, zato proveravaj konkretnu konekciju. `PRAGMA foreign_key_check` proverava postojeće redove i pri ispravnoj kopiji bez prekršaja ne vraća redove.

Za aplikaciju treba uključiti proveru na svakoj novoj SQLite konekciji, obično sa `PRAGMA foreign_keys = ON` pre otvaranja transakcije. Ovo je podešavanje konekcije, ne izmena samih podataka. Takođe, nemoj pretpostaviti da se pri brisanju roditeljskog reda deca automatski brišu: ponašanje određuju `ON DELETE` pravila. U Brightwater deklaracijama prikazan je `NO ACTION`, ne `ON DELETE CASCADE`.

---

## 5. Veze jedan-prema-više

U `orders`, `customer_id` je jedna vrednost po porudžbini. Pošto nije jedinstven u tabeli `orders`, više porudžbina može referencirati istog kupca:

```text
customers (jedan kupac)  ─────  (nula ili više porudžbina) orders
```

Precizno čitanje za ovaj model:

- Jedna porudžbina po modelu može referencirati **nula ili jednog** kupca: nula kada je `customer_id IS NULL`, inače jednog; ako je provera FK uključena, zadati ID mora odgovarati postojećem kupcu u tabeli `customers` i ne može postojati nevažeći `customer_id`.

- Jedan kupac može imati **nula ili više** porudžbina u tabeli `orders`.

To je veza **jedan-prema-više** (one-to-many). Strani ključ stoji na strani „više“ — u `orders`.

Isto važi za `stores` i `orders`: jedna prodavnica može biti povezana sa više porudžbina, a `orders.store_id` može biti `NULL`.

---

## 6. Veze više-prema-više i spojna tabela

Jedna porudžbina može sadržati više proizvoda, a isti proizvod može se pojaviti u mnogo porudžbina. To je **više-prema-više** (many-to-many) veza:

```text
orders  ─── više stavki ─── order_items ─── više stavki ─── products
```

Relacione baze obično razlažu tu vezu na dve veze jedan-prema-više pomoću **spojne tabele** (junction/bridge table) `order_items`:

- `order_items.order_id` upućuje na porudžbinu u tabeli `orders`
- `order_items.product_id` upućuje na proizvod u tabeli `products`
- `quantity`, `unit_price` i `discount` opisuju samu stavku porudžbine.

Spojna tabela je ovde više od spiska veza. Ona sadrži **atribute konkretne kupovine** (stavke porudžbine `order_items`).

`unit_price` može da čuva cenu koja je važila na računu u trenutku porudžbine (tj. kada je porudžbina kreirana pomoću `INSERT` u tabelu `orders`), iako se cena u katalogu `products` kasnije može promeniti i menja se u budućnosti što je logično. Za istorijske podatke važno je sačuvati tu vrednost cene **koja je važila** u trenutku porudžbine. Ne treba automatski zameniti tu istorijsku cenu trenutnom cenom proizvoda.

---

## 7. Ručno praćenje veze pomoću dva upita

Najpre pronađi strane ključeve za porudžbinu `10500`:

```sql
SELECT order_id, customer_id, store_id, order_date
FROM orders
WHERE order_id = 10500;
```

U proveravanoj kopiji dobijaš `customer_id = 93`, `store_id = 1` i datum `2025-04-18`. Zatim ručno upotrebi `customer_id` da pronađeš kupca:

```sql
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = 93;
```

Kupac je Chloe Allen iz Austina. Grad kupca i grad prodavnice su odvojena svojstva; mogu slučajno biti isti, ali ne treba pretpostaviti da će uvek biti.

---

## 8. Pojednostavi pretragu podupitom

Umesto da ručno prepisuješ `93`, unutrašnji upit može pronaći ključ, a spoljašnji upit koristiti ga:

```sql
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = (
    SELECT customer_id
    FROM orders
    WHERE order_id = 10500
);
```

Upit u zagradama je **skalarni podupit**: u ovom primeru vraća jednu vrednost `customer_id`. To je bezbedno zato što `order_id` primarni ključ ograničava rezultat na najviše jedan red.

Ako porudžbina ne postoji ili njen `customer_id` jeste `NULL`, podupit daje `NULL`, a spoljašnje poređenje `customer_id = NULL` ne vraća red. U SQLite-u `skalarni podupit` koji bi vratio više redova uzima **prvu vrednost** tj. red koji bi bio prvi po redosledu bez `ORDER BY` koji nije definisan. Nemoj se oslanjati na taj slučaj — za lookup koristi ključ ili drugi uslov koji garantuje najviše jedan red.

Istu tehniku koristi za nalaženje grada prodavnice. Porudžbina `10004` u proveravanoj kopiji ima `store_id = 2`:

```sql
SELECT store_id, store_name, city
FROM stores
WHERE store_id = (
    SELECT store_id
    FROM orders
    WHERE order_id = 10004
);
```

Rezultat je `Brightwater Denver`, grad `Denver`. Ovaj primer pokazuje jedan način da ispratiš relaciju; u sledećoj lekciji `INNER JOIN` će prikazati kolone iz povezanih tabela u jednom upitu.

---

## 9. Napomena o brojevima u transkriptu

U transkriptu se pominju porudžbine `2500` i `1777`. U dostavljenoj Brightwater bazi i njenoj radnoj kopiji `orders.order_id` ima opseg `10001`–`13413`; ta dva ID-ja nisu pronađena. Priloženi kursni SQL koristi `10500`, što se poklapa sa kupcem 93 i datumom 18. aprila 2025. Zato u objašnjenju koristimo provereni `10500`, a za vežbu sa prodavnicom provereni `10004`. Ako dobiješ drugu verziju baze, prvo proveri da li navedeni ID postoji.

Ovo neslaganje je važno: ako podupit nad ID-jem koji ne postoji vrati `NULL`, prazan rezultat ne dokazuje da relacija ne postoji u šemi — možda samo nema tog reda u ovoj verziji podataka.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [01_tables_keys_and_relationships.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pregledaj ključeve `orders` i `order_items` pomoću `inspect()` i prati porudžbinu `10500` do kupca i stavki. Zašto ključ stavke ima dve kolone?

U SQLAlchemy-ju treba razlikovati dve stvari:

1. `ForeignKey(...)` opisuje vezu na nivou šeme baze i omogućava SQLAlchemy-ju da generiše ili razume DDL.
2. `relationship(...)` opisuje kako ORM objekti navigiraju između povezanih instanci. Sama po sebi ne zamenjuje SQL strani ključ niti ga uključuje u SQLite konekciji.

Pojednostavljen SQLAlchemy 2.0 model za vezu kupac–porudžbina:

```python
from __future__ import annotations

from sqlalchemy import ForeignKey
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


class Base(DeclarativeBase):
    pass


class Customer(Base):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(primary_key=True)
    orders: Mapped[list[Order]] = relationship(back_populates="customer")


class Order(Base):
    __tablename__ = "orders"

    order_id: Mapped[int] = mapped_column(primary_key=True)
    customer_id: Mapped[int | None] = mapped_column(
        ForeignKey("customers.customer_id")
    )
    customer: Mapped[Customer | None] = relationship(back_populates="orders")
```

`Order.customer_id` je opcionalan, što je iskazano tipom `int | None`; jedna instanca `Order` zato može imati `customer is None`. `Customer.orders` je kolekcija jer jednom kupcu može pripadati više porudžbina. `back_populates` povezuje dve ORM strane iste relacije; ne dodaje kolonu u bazu.

U modelu `OrderItem` bi `order_id` i `line_no` bili kompozitni primarni ključ, a `order_id` i `product_id` bi referencirali roditeljske tabele. Pošto `order_items` nosi i `quantity`, cenu i popust, obično se mapira kao **association object** (klasa stavke porudžbine), a ne kao nevidljiva spojna tabela bez atributa.

Kod SQLite-ja, ako želiš da baza proverava FK ograničenja, SQLAlchemy aplikacija mora da uključi `PRAGMA foreign_keys=ON` na svakoj DBAPI konekciji. ORM `relationship()` može da navigira kroz Python objekte i kada provera stranih ključeva u SQLite-u nije uključena — zato mapiranje i integritet baze nisu isto.

---

## Vežbe

1. U `orders` pronađi primarni ključ, oba strana ključa i kolone koje mogu biti `NULL`. Potvrdi odgovor pomoću `PRAGMA table_info(orders);` i `PRAGMA foreign_key_list(orders);`.

2. Prati porudžbinu `10500` do kupca prvo pomoću dva odvojena upita, a zatim jednim upitom sa skalarnim podupitom. Uporedi rezultate.

3. Prati porudžbinu `10004` do prodavnice. Zašto upotreba `10004` daje rezultat, a transkriptni `1777` ne daje red u ovoj kopiji?

4. Pregledaj `PRAGMA table_info(order_items);` i `PRAGMA foreign_key_list(order_items);`. Objasni kompozitni primarni ključ i ulogu kolona `order_id` i `product_id`.

5. Zašto su `quantity` i `unit_price` atributi `order_items`, a ne samo atributi proizvoda? Kako bi se izveštaj promenio kada bi umesto istorijske cene stavke koristio današnju cenu iz `products`?

6. Proveri `PRAGMA foreign_keys;`. Šta možeš zaključiti iz rezultata, a šta ne možeš zaključiti samo na osnovu toga da se `REFERENCES` pojavljuje u DDL-u?

Za naredne lekcije, rešeni SQL upiti nalaze se u [playground SQL skriptama oblasti 09](../playground/sql/09_joining_and_relationships_UPDATED/), a ORM primeri za spajanja, agregate, podupite, CTE-je, set operatore i projekat nalaze se u [SQLAlchemy Brightwater README-u](../sqlalchemy_brightwater/README.md). Model iznad je namerno pojednostavljen; stvarna mapiranja za sve tabele nalaze se u [models.py](../sqlalchemy_brightwater/models.py). Ova uvodna lekcija se usredsređuje na ključeve, `PRAGMA` provere i modelovanje relacija.

---
