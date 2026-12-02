# 07 — Tekstualne i numeričke funkcije

## Cilj lekcije

Marketing želi puna imena kupaca i domene email adresa, dok drugi tim želi pregled telefonskih brojeva i odnos troška proizvoda prema prodajnoj ceni.

U ovoj lekciji učimo:

- spajanje teksta pomoću `||`;
- `UPPER`, `LOWER`, `LENGTH`, `INSTR`, `SUBSTR`, `REPLACE` i `TRIM`;
- celobrojno i decimalno deljenje, kao i funkcije `ROUND` i `ABS`;
- kako na rezultate utiču `NULL`, Unicode i neispravni ulazni podaci;
- kako iste izraze napisati pomoću **SQLAlchemy 2.0**.

Lekcija prati [transkript](../transcripts/08_querying_data_UPDATED/07_text_and_number_functions_transcript.txt), [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/11_text_number_functions.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz dodatna objašnjenja i proveru.

Prethodna lekcija: [CASE — uslovna logika](./06_CASE_if_then_logic_in_a_query.md). Sledeća lekcija: [Datumi i vreme u SQLite-u](./08_dates_and_times_in_SQlite.md).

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

Primeri samo čitaju podatke. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati se odnose na proverenu, početnu Brightwater kopiju; mogu se promeniti ako se kopija kasnije namerno izmeni.

---

## 2. Spajanje teksta: `||`

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name AS full_name
FROM customers
ORDER BY customer_id
LIMIT 10;
```

`||` spaja tekst: ime, jedan razmak i prezime. Navodnici oko `' '` označavaju tekstualnu vrednost koja sadrži razmak. `AS full_name` imenuje **izračunatu kolonu rezultata**; ne dodaje kolonu u tabelu.

Kursni primer koristi samo `LIMIT 10`. Dodali smo `ORDER BY customer_id` da bi izbor i redosled deset redova bili određeni za isto stanje podataka.

### Šta ako deo nedostaje?

U SQLite-u, spajanje operatorom `||` sa `NULL` daje `NULL`. U Brightwater tabeli `first_name` i `last_name` su `NOT NULL`, ali druga šema može dozvoliti nedostajući deo imena.

```sql
SELECT
    'Ana' || ' ' || NULL AS sa_null,
    'Ana' || ' ' || COALESCE(NULL, '(prezime nije uneto)') AS sa_zamenom;
```

Prvi rezultat je `NULL`, drugi je `'Ana (prezime nije uneto)'`. `COALESCE` koristi zamenu za prikaz; sam po sebi ne menja podatke. Izbor zamene i rukovanje suvišnim razmacima zavise od poslovnog pravila.

---

## 3. Velika i mala slova i dužina

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    UPPER(last_name) AS last_upper,
    LOWER(last_name) AS last_lower,
    LENGTH(first_name) AS name_len
FROM customers
ORDER BY customer_id
LIMIT 10;
```

- `UPPER(tekst)` vraća tekst sa velikim slovima prema mogućnostima SQLite implementacije.
- `LOWER(tekst)` vraća tekst sa malim slovima.
- `LENGTH(tekst)` vraća dužinu teksta, ne dužinu naziva kolone.

### Važno za srpska slova i Unicode

Ugrađeni SQLite `UPPER` i `LOWER` podrazumevano menjaju veličinu **ASCII** slova, ali ne pružaju potpunu Unicode konverziju. Na primer:

```sql
SELECT
    UPPER('čaj') AS velika_slova,
    LOWER('ČAJ') AS mala_slova,
    LENGTH('čaj') AS broj_znakova;
```

U podrazumevanoj implementaciji rezultati su `'čAJ'`, `'Čaj'` i `3`. Dostupna proširenja ili prilagođene funkcije mogu promeniti ponašanje. Ne pretpostavljaj da `UPPER` rešava srpsku latinicu, ćirilicu ili punu Unicode pretragu; proveri konkretno okruženje i poslovne zahteve.

Za tekst `LENGTH` broji Unicode kodne tačke do prvog `U+0000`, ne UTF-8 bajtove niti nužno znakove koje korisnik vizuelno doživljava kao jednu celinu: kombinovani znakovi mogu obuhvatiti više kodnih tačaka. Za `BLOB` vraća broj bajtova. Za `NULL` vraća `NULL`.

---

## 4. `INSTR` i `SUBSTR`: izdvajanje dela teksta

`INSTR(tekst, trazeni_tekst)` vraća poziciju prvog pojavljivanja. Pozicije u SQLite tekstualnim funkcijama kreću od **1**, a ne od 0 kao Python indeksi. Ako traženi tekst ne postoji, `INSTR` vraća `0`; ako je argument `NULL`, rezultat je `NULL`.

`SUBSTR(tekst, pocetak)` vraća deo od date pozicije do kraja. Treći argument može zadati broj znakova, na primer `SUBSTR('Brightwater', 1, 6)` vraća `'Bright'`. Moguće su i negativne pozicije za brojanje od kraja; za složenije slučajeve proveri SQLite pravila umesto da pretpostaviš Python slicing.

Kurs izdvaja domen posle `@`:

```sql
SELECT
    customer_id,
    email,
    INSTR(email, '@') AS pozicija_at,
    SUBSTR(email, INSTR(email, '@') + 1) AS email_domain
FROM customers
ORDER BY customer_id
LIMIT 10;
```

Na primer, za izmišljeni tekst `'ana@example.test'`, `INSTR` nalazi `@`, `+ 1` preskače ga, a `SUBSTR` vraća `'example.test'`. U proverenoj kopiji svih 473 nenull email vrednosti sadrže `@`; to **ne dokazuje** da su adrese validne.

### Zamka: `@` ne postoji

Ako nema `@`, `INSTR` vraća `0`, pa `SUBSTR(email, 0 + 1)` vraća ceo ulazni tekst, ne „nema domena“. Sigurniji prikaz za ovaj konkretni slučaj može biti:

```sql
WITH primeri(email) AS (
    VALUES ('ana@example.test'), ('nema-at'), ('ime@'), (NULL)
)
SELECT
    email,
    CASE
        WHEN INSTR(email, '@') > 0
        THEN SUBSTR(email, INSTR(email, '@') + 1)
        ELSE NULL
    END AS domen
FROM primeri;
```

Rezultati su redom `'example.test'`, `NULL`, prazan tekst `''` i `NULL`. Ovaj primer proverava samo postojanje `@`; ne proverava prazan domen, više znakova `@`, ispravnost adrese ili stvarno postojanje domena. Za validaciju je potreban jasno definisan skup pravila, najčešće u aplikaciji.

`WITH ... VALUES` ovde pravi skup primera samo za trajanje upita, bez upisa u bazu.

---

## 5. `REPLACE`: uklanjanje znakova iz telefonskog broja

Najpre pogledaj unete brojeve:

```sql
SELECT customer_id, phone
FROM customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;
```

`REPLACE(tekst, sta_trazimo, cime_menjamo)` zamenjuje pojavljivanja teksta drugim tekstom. Prazan tekst `''` znači da pronađeni deo uklanjamo **iz rezultata izraza**.

```sql
SELECT
    customer_id,
    phone,
    REPLACE(
        REPLACE(
            REPLACE(
                REPLACE(phone, '(', ''),
                ')', ''
            ),
            ' ', ''
        ),
        '-', ''
    ) AS digits
FROM customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;
```

Unutrašnji `REPLACE` uklanja `(`; njegov rezultat prelazi u sledeći poziv, koji uklanja `)`, pa zatim razmak i `-`. Izvorni `phone` ostaje nepromenjen.

U početnoj kopiji **401 kupac ima unet telefon**, a 99 ima `NULL`. Proverom je utvrđeno da svih 401 nenull vrednosti posle ovih zamena imaju po 10 znakova i da su svi ti znakovi cifre `0–9`. To je činjenica o ovoj kopiji, ne opšta garancija:

- `+`, tačke, kose crte, slova ili oznake lokala ovde nisu uklonjeni;
- deset cifara ne dokazuje da je broj stvaran, ispravan ili međunarodno upotrebljiv;
- uklanjanje znakova bez očuvanja pozivnog broja može promeniti značenje broja.

Za pravo čišćenje i validaciju prvo definiši podržane formate, pozivne brojeve i pravila aplikacije. Funkcija `REPLACE` sama ne vrši validaciju.

---

## 6. `TRIM`, `ABS` i još nekoliko osnovnih slučajeva

```sql
SELECT
    TRIM('  SQLite  ') AS uklonjeni_razmaci,
    TRIM('  SQL  Lite  ') AS unutrasnji_ostaju,
    ABS(-12.5) AS apsolutna_vrednost;
```

`TRIM` podrazumevano uklanja obične razmake sa početka i kraja teksta, ne one u sredini; ne treba pretpostaviti da automatski uklanja sve vrste Unicode belina ili tabulatore. Moguće je eksplicitno zadati skup znakova kao drugi argument.

`ABS` vraća apsolutnu vrednost; na primer, `-12.5` postaje `12.5`. `ABS(NULL)` vraća `NULL`. U SQLite-u `ABS` najmanjeg mogućeg 64-bitnog celog broja izaziva grešku zbog prekoračenja, jer njegova pozitivna vrednost ne staje u isti tip.

---

## 7. Celobrojno deljenje: namerna greška

Kurs prvo pretvara cenu i trošak u cele brojeve:

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    CAST(unit_cost AS INTEGER) / CAST(unit_price AS INTEGER) AS cost_ratio
FROM products
ORDER BY product_id
LIMIT 8;
```

U ovih osam redova rezultat je `0`. Na primer, `Cast Iron Skillet 10in` ima trošak `16.88` i cenu `39.99`. `CAST(... AS INTEGER)` odbacuje decimalni deo: deljenje postaje `16 / 39`, a deljenje dva cela broja u SQLite-u daje celobrojni rezultat kada nema prekoračenja.

To nije matematičko zaokruživanje na najbliži broj: ostatak se odbacuje prema nuli. Na primer, `-7 / 2` daje `-3`. Pretvaranje oba operanda u `INTEGER` pritom gubi podatke **pre** deljenja.

```sql
SELECT
    16 / 39 AS celobrojno,
    16.0 / 39 AS decimalno,
    -7 / 2 AS negativno_celobrojno;
```

Rezultati su `0`, približno `0.410256...` i `-3`. Kada je bar jedan operand `REAL`, SQLite koristi deljenje sa pokretnim zarezom. Ovo je ponašanje SQLite-a za te vrednosti, a ne identično pravilo u svim DBMS-ovima ili programskim jezicima.

---

## 8. Decimalni odnos, `ROUND` i deljenje nulom

U Brightwater šemi `unit_cost` i `unit_price` su `REAL`, pa ih možemo podeliti bez prethodnog `CAST` u `INTEGER`:

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    ROUND(unit_cost / unit_price, 2) AS cost_ratio,
    ROUND(100.0 * unit_cost / unit_price, 2) AS cost_percent
FROM products
ORDER BY product_id
LIMIT 8;
```

Za prvi proizvod odnos zaokružen na dve decimale je `0.42`. Precizniji procenat, izračunat **pre konačnog zaokruživanja**, iznosi `42.21`. Ako najpre zaokružiš odnos na `0.42` i tek onda ga pomnožiš sa 100, dobićeš `42`, odnosno izgubićeš deo preciznosti.

`100.0` je realni operand; kod deljenja celobrojnih vrednosti izraz poput `100.0 * trosak / cena` može obezbediti realnu računicu. Međutim, `100.0 * (trosak / cena)` je prekasno ako su `trosak` i `cena` celi brojevi: celobrojno deljenje u zagradi već je izgubilo decimalni deo.

### Šta radi `ROUND`?

`ROUND(vrednost, broj_decimala)` vraća numeričku zaokruženu vrednost. Bez drugog argumenta zaokružuje na nula decimalnih mesta. SQLite može prikazati rezultat kao `40.0`, a ne kao formatirani tekst `40.00`; prikaz sa tačno dve decimale je zaseban zadatak formatiranja.

`ROUND` ne pretvara binarni `REAL` u tačan decimalni tip novca. U stvarnom finansijskom sistemu posebno biramo reprezentaciju, pravila zaokruživanja i prikaz. `ROUND` u SQLite-u može se razlikovati od Python `round` i drugih DBMS-ova u rubnim slučajevima.

### Deljenje nulom

U SQLite-u deljenje nulom vraća `NULL`, ne beskonačnost:

```sql
SELECT
    10.0 / 0 AS deljenje_nulom,
    10.0 / NULLIF(0, 0) AS sa_nullif;
```

Oba rezultata su `NULL`. `NULLIF(cena, 0)` vraća `NULL` kada je cena nula, inače cenu; često se koristi da se mogućnost deljenja nulom izrazi jasno i u drugim DBMS-ovima. U Brightwater šemi `unit_price` je `NOT NULL` i ima `CHECK (unit_price > 0)`, ali pri radu sa drugim tabelama, izrazima ili izvorima ne pretpostavljaj ta ograničenja.

---

## 9. Vežbe iz kursa

### 9.1. Veliki naziv proizvoda i SKU u zagradi

```sql
SELECT
    product_id,
    UPPER(product_name) || ' (' || sku || ')' AS label
FROM products
ORDER BY product_id;
```

Prvi rezultat je `CAST IRON SKILLET 10IN (BW-13-001)`. Podsetnik: ugrađeni SQLite `UPPER` nije potpuna Unicode konverzija.

### 9.2. Cena zaokružena na najbliži ceo iznos

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    ROUND(unit_price) AS price_rounded
FROM products
ORDER BY product_id;
```

Za prvi proizvod `39.99` se prikazuje kao `40.0`. Originalna cena u rezultatu i u tabeli ostaje `39.99`; `ROUND` u ovom `SELECT` upitu ne menja podatke.

---

## 10. Provera razumevanja

1. **Da li `||` upisuje puno ime u bazu?** Ne, samo spaja vrednosti u rezultatu ovog upita.
2. **Šta ako `INSTR(email, '@')` vrati `0`?** `@` nije pronađen; ako bez provere dodaš `1`, `SUBSTR` počinje od početka teksta.
3. **Da li `UPPER('čaj')` podrazumevano daje `ČAJ`?** Ne u ugrađenoj SQLite implementaciji: daje `čAJ`.
4. **Da li uklanjanje zagrada i crtica dokazuje da je telefon ispravan?** Ne; rezultat i dalje treba proveriti prema dogovorenim pravilima.
5. **Zašto je `16 / 39` u SQLite-u `0`?** Oba operanda su celi brojevi, pa se decimalni deo pri celobrojnom deljenju odbacuje.
6. **Da li `100.0 * (16 / 39)` čuva razlomak?** Ne; deljenje unutar zagrade već je dalo `0`.
7. **Da li `ROUND(..., 2)` garantuje prikaz dve cifre posle decimalne tačke?** Ne; brojčano zaokruživanje i tekstualno formatiranje su odvojene stvari.
8. **Šta se dešava ako je delilac nula u SQLite-u?** Rezultat deljenja je `NULL`.

Za samostalnu vežbu prikaži prva tri znaka `sku`, zatim za svaku poznatu cenu prikaži odnos `unit_cost / unit_price` i procenat uz konačno zaokruživanje na dve decimale. Uporedi rezultat sa namerno pogrešnim celobrojnim deljenjem.

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [07_text_and_number_functions.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/07_text_and_number_functions.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Za proizvode prikaži `upper()` naziva i zaokruženu razliku cene i troška; proveri kako `NULL` utiče na tekstualne izraze.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### Tekstualni izrazi

U Python promptu:

```python
from sqlalchemy import case, func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Product

email_domain = case(
    (func.instr(Customer.email, "@") > 0,
     func.substr(Customer.email, func.instr(Customer.email, "@") + 1)),
    else_=None,
).label("email_domain")

customers_query = (
    select(
        Customer.customer_id,
        (Customer.first_name + " " + Customer.last_name).label("full_name"),
        func.upper(Customer.last_name).label("last_upper"),
        func.length(Customer.first_name).label("name_len"),
        email_domain,
    )
    .order_by(Customer.customer_id)
    .limit(10)
)

with SessionLocal() as session:
    customers = session.execute(customers_query).all()
    for customer in customers:
        print(customer)
```

`func` gradi pozive SQL funkcija koje će izvršiti baza. SQLAlchemy za ove tekstualne kolone operator `+` u SQLite dijalektu prevodi u SQL spajanje pomoću `||`; to nije poziv Python funkcije `upper()` nad učitanim stringom. `case` obrađuje nedostajući `@` kao u SQL primeru, ali i dalje ne validira celu adresu.

### Brojevi i vežba sa SKU

U istom Python promptu:

```python
label = (func.upper(Product.product_name) + " (" + Product.sku + ")").label("label")
ratio = func.round(Product.unit_cost / func.nullif(Product.unit_price, 0), 2)
percentage = func.round(
    100.0 * Product.unit_cost / func.nullif(Product.unit_price, 0), 2
)

products_query = (
    select(
        Product.product_id,
        label,
        func.round(Product.unit_price).label("price_rounded"),
        ratio.label("cost_ratio"),
        percentage.label("cost_percent"),
    )
    .order_by(Product.product_id)
    .limit(8)
)

with SessionLocal() as session:
    products = session.execute(products_query).all()
    for product in products:
        print(product)
```

Rezultat za prvi proizvod sadrži zaokruženu cenu `40.0`, odnos `0.42` i procenat `42.21`. SQLAlchemy-jev operator `/` gradi SQL izraz za **pravo deljenje** i može dodati prilagođavanje tipu ili dijalektu. Zato Python izraz sa SQLAlchemy kolonama ne treba automatski izjednačiti sa doslovnim SQLite upitom `16 / 39`; pogledaj generisani SQL i testiraj na ciljnom DBMS-u.

`.label(...)` imenuje kolonu rezultata, a `NULLIF` štiti izraz od nultog delioca. Kao i kod prethodnih lekcija, SQLAlchemy ne uklanja ograničenja SQLite `UPPER`, numeričke preciznosti ili različitih pravila drugih DBMS-ova. Kada završiš, izađi iz Python prompta sa `exit()`.
