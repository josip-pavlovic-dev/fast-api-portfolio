# 02 — INNER JOIN: spajanje povezanih redova

## Cilj lekcije

U prethodnoj lekciji pratili smo vezu između porudžbine i kupca u dva upita. Sada ćemo ih povezati u jednom rezultatu, a zatim povezati porudžbinu, njene stavke i proizvode.

U ovoj lekciji učimo:

- šta `INNER JOIN` vraća i koje redove izostavlja;
- kako `ON` određuje koji se redovi poklapaju;
- kako aliasi tabela skraćuju upit i pomažu da se kolone jasno identifikuju;
- zašto treba kvalifikovati kolone kada upit koristi više tabela;
- kako povezati tri tabele u lancu;
- kako spojiti proizvod sa njegovom kategorijom.

Prethodna lekcija: [Tabele, ključevi i relacije](./01_tables_keys_and_relationships.md).

Sledeća lekcija: [LEFT, RIGHT i FULL OUTER JOIN](./03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/02_INNER_JOIN_transcript.txt) i [kursnom SQL primeru za `INNER JOIN`](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/15_inner_join.sql>). Rešeni SQL primeri su u [playground skripti](../playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql); upiti su provereni samo za čitanje nad Brightwater radnom kopijom.

---

## 1. Šta radi `INNER JOIN`?

`JOIN` povezuje redove iz dve ili više tabela u rezultatu jednog upita. Ne spaja trajno tabele i ne menja bazu. SQLite za svaki red sa jedne strane proverava redove sa druge strane i vraća kombinacije za koje uslov u `ON` važi.

Osnovni oblik:

```sql
SELECT kolone
FROM prva_tabela
INNER JOIN druga_tabela
    ON uslov_poklapanja;
```

`INNER JOIN` vraća samo kombinacije koje imaju poklapanje. Red bez odgovarajućeg reda sa druge strane izostaje. U SQLite-u i `JOIN` bez reči `INNER` znači unutrašnje spajanje:

```sql
FROM orders AS o
JOIN customers AS c
    ON c.customer_id = o.customer_id
```

U lekciji ćemo uglavnom pisati `INNER JOIN` kada želimo da naglasimo tip spajanja. `ON` nije ukras: tu navodimo koje vrednosti povezuju redove. SQLite može dozvoliti `JOIN` bez uslova, što daje kartezijanski proizvod — sve kombinacije redova — pa nemoj slučajno izostaviti `ON`.

### Uslov mora da bude istinit

Za svaki par redova izraz u `ON` se procenjuje. Par ulazi u rezultat samo kada je uslov istinit. Ako je uslov netačan ili `NULL`, taj par se ne vraća.

Na primer, ako je `orders.customer_id` `NULL`, poređenje:

```sql
c.customer_id = o.customer_id
```

ne postaje istinito; SQL poređenje sa `NULL` daje nepoznatu vrednost. Zato porudžbina bez `customer_id` nema poklapanje u ovom `INNER JOIN`-u.

### Veza u šemi ne izvršava JOIN umesto tebe

Strani ključ u šemi opisuje nameravanu vezu, ali SQL upit i dalje mora da navede tabele i uslov spajanja. SQLite ne bira automatski koje tabele da poveže samo zato što imaju kolone sličnih naziva ili deklarisani `REFERENCES`.

U ovoj radnoj kopiji `PRAGMA foreign_keys` je isključen za proveravanu konekciju, ali `JOIN` i dalje radi poređenjem vrednosti. Provera stranih ključeva i spajanje redova su različite stvari. U podacima ove kopije `PRAGMA foreign_key_check` nije pronašao neispravne veze.

---

## 2. Poveži porudžbine sa kupcima

Tabela `orders` sadrži `customer_id`, a tabela `customers` sadrži ime i prezime. Povežimo ih preko kolona koje opisuju tu vezu:

```sql
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM orders AS o
INNER JOIN customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;
```

| order_id | order_date | first_name | last_name |
| -------: | ---------- | ---------- | --------- |
|    10001 | 2025-01-01 | Mia        | Rivera    |
|    10002 | 2025-01-01 | Daniel     | Hall      |
|    10003 | 2025-01-01 | Hiroshi    | Turner    |
|    10004 | 2025-01-01 | Jacob      | Hall      |
|    10005 | 2025-01-02 | Hiroshi    | Patel     |

Ovo je prvih pet redova rezultata kada se sortiraju po `order_id`; upit vraća najviše deset. `ORDER BY` je dodat radi ponovljivog prikaza — bez njega redosled nije garantovan, čak i ako se jedanput prikaže očekivanim redom.

Čitanje upita:

1. `FROM orders AS o` bira `orders` i daje joj kratak alias `o`.
2. `INNER JOIN customers AS c` dodaje drugu tabelu i alias `c`.
3. `ON c.customer_id = o.customer_id` navodi par ključeva koji povezuje kupca i porudžbinu.
4. `SELECT` bira kolone iz obe tabele; prefiks `o.` ili `c.` pokazuje izvor svake kolone.

`AS` za alias može da se izostavi (`FROM orders o`). Alias važi samo u tom upitu i ne menja ime tabele u bazi. Kada dodeliš alias, koristi ga za kvalifikovanje kolona u ostatku upita.

### Zašto rezultat ima manje porudžbina?

U proveravanoj Brightwater kopiji ima 3413 redova u `orders`, a 2941 porudžbina se poklapa sa redom u `customers`. Preostalih 472 redova imaju `customer_id IS NULL`; unutrašnje spajanje ih izostavlja jer nemaju kupca sa kojim bi se poklopili. Provera kopije nije pronašla ne-null `customer_id` vrednosti koje nemaju odgovarajućeg kupca.

To su rezultati ove verzije podataka, ne pravilo za svaku bazu. Uopšteno, `INNER JOIN` izostavlja i red sa ne-`NULL` ključem ako odgovarajući red na drugoj strani ne postoji. To važi čak i kada bi očekivano strani ključ trebalo da spreči takav podatak, jer spajanje samo po sebi ne proverava ograničenja.

Ako je cilj da se zadrže i porudžbine bez kupca, `INNER JOIN` nije odgovarajući izbor; naredna lekcija obrađuje spoljašnja spajanja koja mogu sačuvati nepoklopljene redove.

---

## 3. `ON` i `WHERE` imaju različite uloge

U prethodnom upitu `ON` određuje kako se redovi kupca i porudžbine poklapaju. `WHERE` se koristi kada nakon spajanja želimo da izdvojimo deo rezultata, na primer jednu porudžbinu:

```sql
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM orders AS o
INNER JOIN customers AS c
    ON c.customer_id = o.customer_id
WHERE o.order_id = 10500;
```

U rezultatu se prikazuju samo kolone porudžbine `10500` i njenog kupca Chloe Allen. U ovom upitu:

- `ON` kaže **koji redovi su međusobno povezani**;
- `WHERE` kaže **koje od povezanih redova želimo da zadržimo**.

Kod jednostavnog `INNER JOIN`-a neki filteri mogu dati isti rezultat kada se stave u `ON` ili `WHERE`, ali je korisno zadržati ove uloge jasnim. Kod `OUTER JOIN`-a, koji sledi, premeštanje uslova između `ON` i `WHERE` može promeniti koji se nepoklopljeni redovi sačuvaju.

---

## 4. Poveži tri tabele u lancu

Porudžbina ne sadrži direktno nazive proizvoda. Do njih dolazimo kroz stavke:

```text
orders.order_id
    → order_items.order_id
    → order_items.product_id
    → products.product_id
```

Upit za proizvode iz porudžbine `10500`:

```sql
SELECT
    o.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM orders AS o
INNER JOIN order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10500
ORDER BY oi.line_no;
```

U proveravanoj kopiji rezultat je:

| order_id | product_name           | quantity | unit_price |
| -------: | ---------------------- | -------: | ---------: |
|    10500 | Linen Napkins Set of 4 |        2 |       24.0 |

Porudžbina sadrži dve jedinice tog proizvoda, a `oi.unit_price` je cena po jedinici zabeležena na stavci. U `products` postoji i `p.unit_price`, ali ta vrednost pripada katalogu. Pošto obe tabele imaju kolonu `unit_price`, treba izričito navesti da je ovde reč o `oi.unit_price`.

Svaki `JOIN` u lancu ima svoj uslov:

- `oi.order_id = o.order_id` povezuje stavku sa njenom porudžbinom;
- `p.product_id = oi.product_id` povezuje stavku sa proizvodom.

Nije dovoljno spajati `orders` direktno sa `products`: tabela `orders` nema `product_id`, pa je `order_items` neophodna veza između njih.

### Jedna porudžbina može dati više rezultujućih redova

Jedna porudžbina može imati više stavki. Kada se `orders` spoji sa `order_items`, ista vrednost `o.order_id` zato može da se pojavi u više redova — po jednom za svaku odgovarajuću stavku. To je očekivani rezultat, ne duplikat koji JOIN treba automatski da ukloni.

Zbog toga `COUNT(*)` nad spojenim rezultatom broji rezultujuće kombinacije, a ne nužno jedinstvene porudžbine. Pre brojanja uvek utvrdi šta jedan red rezultata predstavlja. Nemoj dodavati `DISTINCT` samo da bi sakrio ponovljene porudžbine: možeš tako izgubiti legitimne stavke ili druge razlike između redova.

---

## 5. Aliasima izbegni dvosmislene nazive kolona

Kursni primer namerno izvršava neispravan upit:

```sql
SELECT order_id, product_name, quantity, unit_price
FROM order_items AS oi
INNER JOIN products AS p
    ON p.product_id = oi.product_id;
```

SQLite prijavljuje `ambiguous column name: unit_price`, jer i `order_items` i `products` sadrže kolonu tog imena. Bez prefiksa ne zna koju vrednost treba prikazati.

Rešenje je da kvalifikuješ kolone aliasom tabele:

```sql
SELECT
    oi.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM order_items AS oi
INNER JOIN products AS p
    ON p.product_id = oi.product_id
ORDER BY oi.order_id, oi.line_no
LIMIT 10;
```

`oi.unit_price` označava cenu sa stavke porudžbine, a `p.unit_price` bi označavao cenu kataloga. Izbor između njih nije samo sintaksno pitanje: mora odgovarati poslovnom značenju koje upit treba da prikaže.

Neke kolone iz primera, poput `product_name`, postoje samo u jednoj od dve tabele i SQLite može da ih razreši bez prefiksa. Ipak, prefiksiranje **svih** kolona u upitu sa više tabela je dobra navika: uklanja nejasnoće čitaocu i štiti upit ako kasnije druga tabela dobije istoimenu kolonu.

---

## 6. Proizvodi i njihove kategorije

Vežba iz transkripta traži naziv svakog proizvoda i njegove kategorije:

```sql
SELECT
    p.product_name,
    c.category_name
FROM products AS p
INNER JOIN categories AS c
    ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;
```

U ovoj Brightwater kopiji svih 60 proizvoda ima odgovarajuću kategoriju, pa svi ulaze u rezultat. Prvi kriterijum sortira po kategoriji, a drugi po proizvodu unutar iste kategorije.

Da proveriš pokrivenost bez ispisivanja svih redova, možeš porediti broj proizvoda sa brojem poklapanja:

```sql
SELECT COUNT(*) AS matched_product_rows
FROM products AS p
INNER JOIN categories AS c
    ON c.category_id = p.category_id;
```

Ovde je rezultat `60`. Ako bi neki proizvod imao `category_id` koji je `NULL` ili nema odgovarajuću kategoriju, unutrašnje spajanje bi ga izostavilo. Da li je to ispravno zavisi od pitanja; ako treba prikazati i proizvode bez kategorije, odgovarajuće spoljašnje spajanje obrađujemo u sledećoj lekciji.

---

## 7. Pravila i rubni slučajevi za proveru

### JOIN ne podrazumeva jedinstvenost rezultata

JOIN vraća po jedan red za **svaku kombinaciju** koja zadovoljava `ON`. Ako se ključ sa leve strane poklapa sa više redova desno, levi red se ponavlja. Primarni ključ na roditeljskoj strani obično obezbeđuje najviše jedno poklapanje po tom ključu; spajanje preko pogrešne ili nejedinstvene kolone može neočekivano umnožiti redove.

Zato pre nego što tumačiš broj redova, pitaj: „Šta predstavlja jedan red rezultata — porudžbinu, stavku ili kombinaciju porudžbine i kupca?“

### `NULL` se ne poklapa pomoću `=`

Uslov `c.customer_id = o.customer_id` ne poklapa dve `NULL` vrednosti. `NULL` označava nedostajuću ili nepoznatu vrednost, a ne običan ID koji se može povezati. U praksi se strane ključeve tipično spaja sa `=`, a ne pokušava se uparivanje nedostajućih ključeva.

### JOIN uslov i filtriranje ne zamenjuju jedno drugo

Ako zaboraviš `ON`, možeš dobiti mnogo više kombinacija nego što očekuješ. Ako izabereš pogrešnu kolonu za `ON`, upit može da se izvrši bez greške, a ipak poveže pogrešne entitete. Zato proveri:

1. koje tabele su potrebne da se odgovori na pitanje;
2. koja kolona povezuje svaku susednu tabelu;
3. šta jedan red rezultata predstavlja;
4. da li su izostavljeni nepoklopljeni redovi namerno izostavljeni.

---

## 8. Sažetak

- `INNER JOIN` vraća samo kombinacije redova koje zadovoljavaju uslov `ON`.
- `JOIN` bez `INNER` je u SQLite-u takođe unutrašnje spajanje.
- Veza se ne pogađa po nazivima tabela: napiši eksplicitan uslov za odgovarajuće ključeve.
- Aliasima skraćujemo nazive tabela; prefiksiranjem kolona uklanjamo dvosmislenost.
- Za tri tabele navedi uslov za svaku kariku lanca.
- Jedna porudžbina sa više stavki može se pojaviti u više redova rezultata.
- `INNER JOIN` izostavlja redove sa `NULL` ili nepoklopljenim ključem; za njih će nam trebati `OUTER JOIN`.

---

## Vežbe

Koristi Brightwater radnu kopiju otvorenu u **read-only** režimu:

1. Prikaži `order_id`, datum porudžbine, ime i prezime kupca. Spoji `orders` i `customers`, prefiksiraj kolone aliasima i sortiraj rezultat po `order_id`.
2. Izmeri koliko porudžbina se vrati pri spajanju sa kupcima. Uporedi rezultat sa ukupnim brojem redova u `orders` i objasni zašto se brojevi razlikuju.
3. Prati porudžbinu `10500` kroz `orders`, `order_items` i `products`. Prikaži broj porudžbine, naziv proizvoda, količinu i cenu stavke.
4. Pokreni namerno dvosmisleni primer iz odeljka 5. Koja kolona izaziva grešku i zašto? Zatim ispravi upit prefiksiranjem kolona.
5. Prikaži proizvode i nazive njihovih kategorija. Da li svaki proizvod ima odgovarajući red u `categories` u tvojoj kopiji? Potkrepi odgovor upitom, ne pretpostavkom.
6. Objasni zašto se porudžbina bez `customer_id` ne pojavljuje u upitu sa `INNER JOIN customers`. Da li bi bilo dovoljno samo dodati `WHERE customer_id IS NOT NULL` da se potvrdi postojanje kupca?
7. Ako bi u upitu nad `orders` i `order_items` video isti `order_id` više puta, da li bi to nužno bila greška? Objasni prema značenju jednog reda u svakoj tabeli.

Za ovu lekciju postoji SQL playground skripta. Zaseban CLI `.txt` fajl nije potreban jer lekcija ne uvodi posebne dot-komande; koristi se samo standardno otvaranje Brightwater kopije u read-only režimu i učitavanje `.sql` fajla.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [02_INNER_JOIN.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/02_INNER_JOIN.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Uporedi eksplicitni JOIN sa JOIN-om preko relacije i prikaži stavke porudžbine `10500`. Zašto INNER JOIN izostavlja porudžbine bez kupca?

SQLAlchemy može da izvede JOIN iz mapirane relacije ili da dobije uslov eksplicitno. U oba slučaja baza izvršava spajanje; ORM ne menja pravilo da se `INNER JOIN`-om izostavljaju redovi bez poklapanja.

Za primer ispod, iz korena repozitorijuma pokreni projektni Python:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U Python promptu koristi postojeće Brightwater modele i read-only `SessionLocal`:

```python
from sqlalchemy import select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order

statement = (
    select(
        Order.order_id,
        Order.order_date,
        Customer.first_name,
        Customer.last_name,
    )
    .join(Customer, Customer.customer_id == Order.customer_id)
    .order_by(Order.order_id)
    .limit(10)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

Ovaj `.join()` sadrži eksplicitan uslov, odgovarajući SQL `ON c.customer_id = o.customer_id`. Pošto je reč o unutrašnjem spajanju, porudžbine bez odgovarajućeg kupca nisu u rezultatu.

Ako mapirana relacija postoji, može se osloniti i na nju:

```python
statement = select(Order.order_id, Customer.first_name).join(Order.customer)
```

`Order.customer` povezuje dve ORM klase prema relaciji definisanoj u modelima. To ne menja šemu niti dodaje strani ključ u bazu. Za lanac porudžbina–stavke–proizvod možeš pratiti mapirane veze:

```python
from sqlalchemy_brightwater.models import OrderItem, Product

statement = (
    select(Order.order_id, Product.product_name, OrderItem.quantity, OrderItem.unit_price)
    .join(Order.items)
    .join(OrderItem.product)
    .where(Order.order_id == 10500)
    .order_by(OrderItem.line_no)
)
```

`Order.items` i `OrderItem.product` su ORM relacije iz postojećeg modela. SQLAlchemy ih koristi da sastavi JOIN uslove; za razumevanje rezultata i dalje je važno znati koje kolone i tabele se povezuju. Kada završiš primer, sesija se zatvara izlaskom iz `with` bloka; čitanje ne menja bazu.
