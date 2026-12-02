# 03 — `IN`, `BETWEEN`, `LIKE` i `GLOB`

## Cilj lekcije

U prethodnoj lekciji kombinovali smo uslove pomoću `WHERE`, `AND`, `OR` i zagrada. Sada upoznajemo četiri operatora koja izražavaju česte zadatke:

- `IN` — vrednost pripada zadatom skupu;
- `BETWEEN` — vrednost je u opsegu, uključujući granice;
- `LIKE` — tekst odgovara obrascu sa `%` i `_`;
- `GLOB` — SQLite obrazac sa `*`, `?` i skupovima znakova.

Koristimo Brightwater bazu i na kraju iste operatore povezujemo sa **SQLAlchemy 2.0**. Poredićemo ih i sa [ranijom oblašću o operatorima](../04_some_sqlite_operators/README.md).

Primeri prate [kursnu skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/07_in_between_like_glob.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz proveru rezultata i dodatne rubne slučajeve.

Prethodna lekcija: [WHERE, AND, OR i zagrade](./02_filtering_with_WHERE_AND_OR_and_brackets.md).

Sledeća lekcija: [`NULL` — nedostajuća vrednost](./04_NULL_the_missing_value.md).

---

## 1. Priprema baze

U integrisanom WSL terminalu VS Code-a, iz korena repozitorijuma, u **Bash** promptu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U SQLite CLI promptu:

```text
.databases
.mode table
.nullvalue [NULL]
```

Svi primeri u ovoj lekciji su za čitanje. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati i brojevi ispod odnose se na **početnu Brightwater kopiju**; mogu se promeniti ako se kopija kasnije namerno izmeni.

SQL naredbe završavamo sa `;`. Dot-komande pripadaju SQLite CLI-ju i ne završavaju se tačka-zarezom.

---

## 2. `IN` — jedna vrednost iz skupa

Zadatak: pronaći kupce iz saveznih država Teksas, Kolorado i Džordžija:

```sql
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state IN ('TX', 'CO', 'GA')
ORDER BY customer_id;
```

U početnoj kopiji upit vraća **225 kupaca**. `IN` proverava da li se `state` poklapa sa nekom vrednošću iz navedene liste; tekstualni kodovi su u jednostrukim navodnicima.

Za isti izbor redova u ovom konkretnom primeru mogli bismo napisati:

```sql
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state = 'TX' OR state = 'CO' OR state = 'GA'
ORDER BY customer_id;
```

`IN` je kraći i pregledniji kada više puta poredimo istu kolonu. Duplikat u listi ne umnožava red rezultata: `IN ('TX', 'TX')` ne prikazuje svakog kupca iz Teksasa dva puta. `ORDER BY` određuje redosled prikaza; bez njega nije garantovan.

### `NOT IN` i `NULL`

Za isključivanje navedenih država možeš koristiti `NOT IN`, ali obrati pažnju na nedostajuće vrednosti:

```sql
SELECT customer_id, state
FROM customers
WHERE state NOT IN ('TX', 'CO', 'GA')
ORDER BY customer_id;
```

Kupac čiji je `state` `NULL` ne prolazi ovaj uslov: rezultat poređenja je `UNKNOWN`, ne `TRUE`. Ako želiš da uključiš i redove bez navedene države, dodaj `OR state IS NULL` i proveri da li to odgovara poslovnom pitanju.

Druga zamka je `NULL` u samoj listi:

```sql
SELECT
    3 IN (1, 2, NULL) AS in_sa_null,
    3 NOT IN (1, 2, NULL) AS not_in_sa_null,
    1 IN (1, 2, NULL) AS pronadjeno;
```

Prva dva izraza daju `NULL` (`UNKNOWN`), a treći daje `1` (`TRUE`): kada postoji poklapanje sa `1`, ono je dovoljno za `IN`. U `WHERE` uslovu ni `FALSE` ni `UNKNOWN` ne prolaze. Ovo je posebno važno kod podupita koji može vratiti `NULL`; nekad se `NULL` filtrira iz podupita ili se koristi `NOT EXISTS`, uz posebnu odluku o tome kako tretirati `NULL` na levoj strani.

SQLite dopušta i praznu listu `IN ()`, ali mnogi drugi DBMS-ovi je ne prihvataju. U aplikaciji unapred odluči šta prazan spisak treba da znači, umesto da se oslanjaš na SQLite-specifičnu sintaksu.

---

## 3. `BETWEEN` — opseg sa uključenim granicama

Zadatak: porudžbine iz januara 2026:

```sql
SELECT order_id, order_date, status
FROM orders
WHERE order_date BETWEEN '2026-01-01' AND '2026-01-31'
ORDER BY order_date, order_id;
```

U početnoj kopiji ima **148** takvih porudžbina. Obe granice su uključene: `2026-01-01` i `2026-01-31` mogu biti deo rezultata.

Za ovaj primer isti izbor može se zapisati kao:

```sql
SELECT order_id, order_date, status
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date <= '2026-01-31'
ORDER BY order_date, order_id;
```

`BETWEEN`-ov `AND` razdvaja donju i gornju granicu. Dodatni uslov, na primer `AND status = 'Delivered'`, stavlja se posle celog izraza. Ako navedeš granice obrnutim redom, SQLite ih ne preuređuje automatski.

### Zašto poređenje tekstualnih datuma ovde radi?

U Brightwater bazi `order_date` je `TEXT` u doslednom obliku `YYYY-MM-DD`. Za tako zapisane datume tekstualni redosled odgovara kalendarskom redosledu. To nije opšte pravilo za proizvoljne zapise kao što su `1/2/2026`, niti je `TEXT` sam po sebi garancija ispravnog datuma.

### Ako kolona sadrži i vreme

Za vrednost kao `'2026-01-31 13:30:00'` tekstualni zapis je duži od `'2026-01-31'`, pa poređenje sa gornjom granicom samo `'2026-01-31'` može izostaviti poslednji dan. Za dosledne timestampove često je praktičniji **poluotvoren opseg**:

```sql
SELECT order_id, order_date, status
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01'
ORDER BY order_date, order_id;
```

U početnoj Brightwater bazi, gde su vrednosti samo datumi u opisanom obliku, i ovaj upit nalazi istih **148** redova. Kod timestampova treba voditi računa i o doslednom formatu i vremenskoj zoni: poluotvorene granice ne rešavaju automatski mešane formate ili zone.

### `BETWEEN`, `NOT BETWEEN` i `NULL`

Ako je poređena vrednost `NULL`, rezultat poređenja obično je `UNKNOWN`, pa `WHERE` ne bira red ni pomoću `BETWEEN` ni pomoću `NOT BETWEEN`. Ako je neka granica `NULL`, rezultat zavisi i od druge provere: na primer, u SQLite-u `5 BETWEEN 10 AND NULL` daje `FALSE`, dok `5 BETWEEN 1 AND NULL` daje `UNKNOWN`. Važi logika iz prethodne lekcije: `FALSE AND UNKNOWN` je `FALSE`.

---

## 4. `LIKE` — tekstualni obrazac

Zadatak: pronaći nazive proizvoda koji sadrže `pan`:

```sql
SELECT product_name, unit_price
FROM products
WHERE product_name LIKE '%pan%'
ORDER BY product_id;
```

U početnoj kopiji rezultat ima **5 proizvoda**: dve `Frying Pan` stavke, dva `Saucepan` proizvoda i `Copper Saucepan Set`.

| Znak u `LIKE` obrascu | Značenje              | Primer                               |
| --------------------- | --------------------- | ------------------------------------ |
| `%`                   | nula ili više znakova | `'%pan%'` — `pan` može biti bilo gde |
| `_`                   | tačno jedan znak      | `'P_n'` — na mestu `_` je jedan znak |

Obrazac se poredi sa celim tekstom; `%` omogućava dodatne znakove pre i posle `pan`. Zato `LIKE 'pan'` nije isto što i `LIKE '%pan%'`.

### Velika i mala slova i Unicode

Ugrađeni SQLite `LIKE` **podrazumevano** zanemaruje veličinu običnih ASCII slova. Zato obrazac `'%pan%'` pronalazi i `Pan` u nazivu. To ne znači punu Unicode pretragu: na primer, ugrađeni `LIKE` podrazumevano ne izjednačava `Č` i `č`.

Ponašanje može zavisiti od SQLite podešavanja ili zamenjene implementacije funkcije. Ne pretpostavljaj da `LIKE` ili kolacije u drugim DBMS-ovima rade identično. SQLite `GLOB` opisujemo odvojeno jer ima druga pravila i druge džokere.

### Doslovni `%` i `_`

Ako želiš da `%` ili `_` predstavlja **stvarni znak**, a ne džoker, možeš odabrati escape znak:

```sql
SELECT
    'popust 100%' LIKE '%!%%' ESCAPE '!' AS doslovni_procenat,
    'item_1' LIKE 'item!_1' ESCAPE '!' AS doslovna_donja_crta;
```

Oba rezultata su `1`. `!%` i `!_` znače doslovni `%` i `_`, dok ostali `%` u obrascu zadržavaju svoje značenje džokera. Escape znak je u ovom primeru `!`; moraš ga i sam pravilno obraditi ako se javlja u korisničkom tekstu.

**Parametrizacija i escape nisu isto:** vezani parametri odvajaju vrednosti od SQL strukture, ali `%` i `_` unutar parametra i dalje imaju značenje obrasca ako ih ne escapuješ.

---

## 5. `GLOB` — SQLite obrazac osetljiv na veličinu slova

Sličan pokušaj sa `GLOB`:

```sql
SELECT product_name, unit_price
FROM products
WHERE product_name GLOB '*pan*'
ORDER BY product_id;
```

Rezultat ima samo **3 proizvoda**. `GLOB` razlikuje velika i mala slova, pa `'*pan*'` ne pronalazi `Pan` sa velikim `P` u nazivima dve `Frying Pan` stavke.

Ispravka koja prihvata oba prikazana ASCII oblika:

```sql
SELECT product_name, unit_price
FROM products
WHERE product_name GLOB '*[Pp]an*'
ORDER BY product_id;
```

`[Pp]` odgovara jednom znaku, velikom `P` ili malom `p`; rezultat sada ima **5 proizvoda**. To ne čini čitav obrazac neosetljivim na veličinu slova: `a` i `n` su i dalje zadati kao mala slova.

| Znak u `GLOB` obrascu | Značenje                       | Primer         |
| --------------------- | ------------------------------ | -------------- |
| `*`                   | nula ili više znakova          | `'*pan*'`      |
| `?`                   | tačno jedan znak               | `'P?n'`        |
| `[Pp]`                | jedan znak iz navedenog skupa  | `'[Pp]an'`     |
| `[0-9]`               | jedan znak iz navedenog opsega | `'BW-0[0-9]*'` |

`GLOB` nije prenosiva SQL osobina: pri prelasku na drugi DBMS proveri koju sintaksu on podržava. Nema `ESCAPE` klauzulu kao `LIKE`; za doslovni `*` može se koristiti `[*]`, a za doslovni `?` `[?]`.

### Sažeto poređenje

| Osobina                            | SQLite `LIKE`                 | SQLite `GLOB`            |
| ---------------------------------- | ----------------------------- | ------------------------ |
| Više znakova                       | `%`                           | `*`                      |
| Jedan znak                         | `_`                           | `?`                      |
| Skupovi poput `[Pp]`               | nisu standardni `LIKE` džoker | podržani                 |
| Podrazumevana veličina ASCII slova | uglavnom neosetljiv           | osetljiv                 |
| Doslovni džoker                    | `ESCAPE`                      | skup znakova, npr. `[*]` |

Ako je vrednost `NULL`, ni `LIKE`, ni `NOT LIKE`, ni `GLOB`, ni `NOT GLOB` ne daju `TRUE`; proveri `IS NULL` zasebno kada je potrebno.

Obrasci koji počinju džokerom, kao `'%pan%'` ili `'*pan*'`, uglavnom nisu obična indeksna pretraga prefiksa. Za velike tabele proveravaju se stvarni plan upita i podaci; indeks ne treba pretpostaviti unapred.

---

## 6. Vežbe iz kursa

### 6.1. SKU koji počinje sa `BW-07`

Prvo pokušaj samostalno. Rešenje iz kursnog materijala, uz dodatno sortiranje:

```sql
SELECT sku, product_name
FROM products
WHERE sku LIKE 'BW-07%'
ORDER BY sku;
```

U početnoj kopiji ima **7 proizvoda**. `%` znači da posle prefiksa može slediti bilo koji broj znakova, uključujući nula. Ne mešaj `LIKE` obrazac sa regularnim izrazom.

### 6.2. Porudžbine od 1. do 7. marta 2026-e

```sql
SELECT order_id, order_date
FROM orders
WHERE order_date BETWEEN '2026-03-01' AND '2026-03-07'
ORDER BY order_date, order_id;
```

U početnoj kopiji ima **34 porudžbine**; oba dana su uključena. Da kolona sadrži vreme, razmotri poluotvoren opseg od `>= '2026-03-01'` do `< '2026-03-08'`, uz odgovarajući format.

---

## 7. Provera razumevanja i dodatne vežbe

1. **Da li `IN ('TX', 'TX')` duplira red?** Ne. Proverava članstvo; jedan izvorni red ne postaje dva samo zbog duplikata u listi.
2. **Da li `NOT IN ('TX', NULL)` vraća sve druge države?** Ne nužno. Kod nepodudarne vrednosti `NULL` u listi može dovesti do `UNKNOWN`.
3. **Da li `BETWEEN` uključuje krajnje vrednosti?** Da, obe granice.
4. **Zašto gornja granica `'2026-01-31'` može izostaviti timestamp tog dana?** Tekst sa dodatim vremenom može biti veći od samog datuma kao teksta.
5. **Koja je razlika između `%` i `*`?** U obrascu `LIKE` više znakova označava `%`, a u `GLOB` obrascu `*`.
6. **Da li `LIKE` u SQLite-u rešava sve Unicode razlike u velikim i malim slovima?** Ne. Podrazumevano ne pruža potpuno Unicode poređenje.
7. **Zašto `*[Pp]an*` pronalazi više redova od `*pan*`?** Dozvoljava i `P` i `p` na prvom mestu, dok `GLOB` inače razlikuje veličinu slova.

Dodatno, u read-only konekciji:

1. Uporedi broj kupaca iz `('TX', 'CO', 'GA')` sa istim uslovima povezanim pomoću `OR`.
2. Prikaži martovske porudžbine do 7. marta pomoću `BETWEEN`, a zatim pomoću poluotvorenog opsega do 8. marta.
3. Uporedi rezultate `LIKE '%pan%'`, `GLOB '*pan*'` i `GLOB '*[Pp]an*'`.
4. Napiši uslov za kodove koji počinju sa `BW-07` i prebroj rezultate.
5. Objasni razliku između `NOT IN` sa `NULL` u listi i izričite provere `IS NULL`.

---

## 8. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [03_IN_BETWEEN_LIKE_and_GLOB.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Koristi `.in_()`, `.between()` i `.like()` u zasebnim upitima; proveri uključivost granica i uporedi `LIKE` sa SQLite `GLOB`.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### `IN` i `BETWEEN`

U Python promptu:

```python
from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, Product

customers = select(func.count()).select_from(Customer).where(
    Customer.state.in_(["TX", "CO", "GA"])
)
january = select(func.count()).select_from(Order).where(
    Order.order_date.between("2026-01-01", "2026-01-31")
)

with SessionLocal() as session:
    print("Kupci:", session.scalar(customers))
    print("Januarske porudžbine:", session.scalar(january))
```

Očekivani rezultati u početnoj kopiji su `225` i `148`. `.in_(...)` i `.between(...)` grade SQL uslove; `func.count()` traži broj redova koji ih ispunjavaju. Datumi u ovom modelu su `str`, jer su u postojećoj Brightwater šemi zapisani kao `TEXT`.

SQLAlchemy vrednosti prosleđuje kao parametre. Ipak, prazan Python spisak i `NULL` zahtevaju poslovnu odluku; SQLAlchemy može za praznu listu generisati izraz prilagođen dijalektu, ali time ne odlučuje da li prazna lista u tvojoj aplikaciji znači „ništa“ ili „bez filtera“.

### `LIKE` i SQLite `GLOB`

U istom Python promptu:

```python
like_query = (
    select(Product.product_name, Product.unit_price)
    .where(Product.product_name.like("%pan%"))
    .order_by(Product.product_id)
)
glob_query = (
    select(Product.product_name, Product.unit_price)
    .where(Product.product_name.op("GLOB")("*[Pp]an*"))
    .order_by(Product.product_id)
)

with SessionLocal() as session:
    like_rows = session.execute(like_query).all()
    glob_rows = session.execute(glob_query).all()
    print("LIKE:", len(like_rows), "GLOB:", len(glob_rows))
    for row in like_rows:
        print(row)
```

Na početnoj kopiji oba upita vraćaju po **5** redova. `.like(...)` gradi `LIKE`; `.op("GLOB")` koristi SQLite-specifični operator. SQLAlchemy ne uklanja SQLite razlike u veličini slova ili Unicode obradi, a `GLOB` ne mora biti podržan na drugom DBMS-u.

Ako tražiš korisnički tekst kao doslovni podniz, možeš upotrebiti SQLAlchemy `.contains(tekst, autoescape=True)`, koji escapuje `LIKE` džokere i escape znak u vrednosti. I dalje razmotri kolaciju, SQLite Unicode ograničenja i poslovnu validaciju.

`.all()` učitava sve odgovarajuće redove; `.limit(...)` ograničava broj vraćen iz same baze, dok zaseban `COUNT(*)` računa ukupan broj. Kada završiš, izađi iz Python prompta sa `exit()`.
