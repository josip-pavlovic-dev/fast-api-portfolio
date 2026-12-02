# 04 — `NULL`: nedostajuća vrednost

## Cilj lekcije

Marketing želi da sazna koji kupci nemaju unetu email adresu i koliko kupaca ima unet nivo lojalnosti. Na tom primeru učimo:

- šta `NULL` predstavlja, a šta ne predstavlja;
- zašto `= NULL` ne pronalazi nedostajuće vrednosti;
- kako rade `IS NULL` i `IS NOT NULL`;
- kako `COUNT`, `COALESCE` i `IFNULL` postupaju sa `NULL`;
- zašto nedostajuća vrednost utiče na računanje i uslove;
- kako iste upite napisati u **SQLAlchemy 2.0**.

Lekcija prati [transkript](../transcripts/08_querying_data_UPDATED/04_NULL_the_missing_value_transcript.txt), [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/08_null.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz dodatna objašnjenja i proveru rezultata.

Prethodna lekcija: [IN, BETWEEN, LIKE i GLOB](./03_IN_BETWEEN_LIKE_and_GLOB.md). Sledeća lekcija: [ORDER BY, LIMIT, OFFSET i DISTINCT](./05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md).

---

## 1. Priprema baze

U WSL terminalu VS Code-a, iz korena repozitorijuma, pokreni:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim u SQLite CLI promptu:

```text
.databases
.mode table
.nullvalue [NULL]
```

`.nullvalue [NULL]` određuje **prikaz** nedostajuće vrednosti u CLI-ju; ne menja podatke. Tako lakše razlikuješ `NULL` od praznog teksta ili praznog polja u izlazu. Ni to nije savršena oznaka: stvarni tekst može doslovno da sadrži `[NULL]`.

Svi primeri u ovoj lekciji samo čitaju podatke. `-readonly` štiti glavnu bazu te konekcije; ne štiti druge programe ni zasebno priključene baze. Rezultati ispod odnose se na proverenu, početnu Brightwater kopiju i mogu se promeniti ako se kopija kasnije namerno izmeni.

---

## 2. Šta je `NULL`?

`NULL` označava odsustvo poznate ili dostupne vrednosti. Razlog zavisi od situacije: podatak može biti nepoznat, još nije unet ili nije primenljiv. Sam `NULL` ne kaže koji je razlog; ako je taj razlog važan, model podataka mora da ga zabeleži na drugi način.

Na primer, `customers.email IS NULL` znači da u toj koloni **nema upisane email vrednosti**. Ne dokazuje da kupac nema email adresu u stvarnom životu.

| Zapis    | Šta predstavlja                       |
| -------- | ------------------------------------- |
| `NULL`   | odsutna vrednost                      |
| `0`      | poznata numerička vrednost nula       |
| `''`     | poznat tekst dužine nula              |
| `'NULL'` | običan tekst koji sadrži četiri slova |
| `' '`    | tekst sa jednim razmakom              |

Ove razlike nisu samo pitanje prikaza. Recimo, za email su `NULL` i `''` dva različita stanja, mada ih aplikacija može tretirati kao podjednako neupotrebljiva. To je poslovna odluka, a ne automatsko pravilo SQL-a.

---

## 3. Namerno pogrešan upit: `= NULL`

Kurs prvo prikazuje čestu grešku:

```sql
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email = NULL
ORDER BY customer_id;
```

Ovaj upit vraća **0 redova**, iako u tabeli postoje nedostajuće email vrednosti. Obično poređenje `= NULL` ne postaje tačno čak ni kada je `email` `NULL`; rezultat poređenja je `NULL`, odnosno logički **nepoznat**.

SQLite ne javlja grešku jer je sintaksa dozvoljena; problem je u značenju uslova. Ni `email != NULL`, ni `email <> NULL`, ni `email = 'NULL'` nisu ispravna zamena: poslednji upit poredi sa doslovnim tekstom `'NULL'`.

### Trovalentna logika

SQL uslov može biti `TRUE`, `FALSE` ili `UNKNOWN`. SQLite u ovakvim izrazima prikazuje istinu kao `1`, neistinu kao `0`, a nepoznato kao `NULL`. `WHERE` zadržava samo redove za koje je uslov `TRUE`; odbacuje i `FALSE` i `UNKNOWN`.

```sql
SELECT
    NULL = NULL AS jednako,
    NULL <> NULL AS razlicito,
    NULL IS NULL AS nedostaje,
    NULL IS NOT NULL AS postoji;
```

Rezultati redom: `NULL`, `NULL`, `1`, `0`. Posebni operatori `IS NULL` i `IS NOT NULL` daju određen odgovor o tome da li vrednost nedostaje.

`NOT UNKNOWN` ostaje `UNKNOWN`. Kod složenih uslova važe, između ostalog, `FALSE AND UNKNOWN = FALSE` i `TRUE OR UNKNOWN = TRUE`; zato prisustvo `NULL` ne znači da će baš svaki složeni uslov biti nepoznat.

---

## 4. Pronalaženje nedostajućih i postojećih vrednosti

Ispravan upit za nedostajuće adrese:

```sql
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email IS NULL
ORDER BY customer_id;
```

U početnoj kopiji **27 kupaca** nema upisanu vrednost u `email`.

Suprotno, kupci sa vrednošću koja nije `NULL`:

```sql
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email IS NOT NULL
ORDER BY customer_id;
```

Takvih kupaca ima **473**. To samo po sebi ne garantuje da je email ispravan ili da je tekst neprazan. U trenutno proverenoj kopiji nema praznih email stringova, ali druga baza ili kasniji podaci mogu ih sadržati.

Ako poslovno pravilo kaže da i praznu vrednost treba tretirati kao nedostajuću, možeš je izričito uključiti:

```sql
SELECT customer_id, email
FROM customers
WHERE email IS NULL OR email = ''
ORDER BY customer_id;
```

Ovaj uslov ne smatra tekst sa samo razmacima praznim. Za takav zahtev razmotri `TRIM(email) = ''` i jasno definiši šta treba ukloniti; to opet nije potpuna validacija email adrese.

---

## 5. `COUNT(*)` i `COUNT(kolona)`

```sql
SELECT
    COUNT(*) AS svi_redovi,
    COUNT(email) AS sa_emailom,
    COUNT(loyalty_tier) AS sa_nivoom
FROM customers;
```

| Izraz                 | Rezultat | Značenje                                   |
| --------------------- | -------: | ------------------------------------------ |
| `COUNT(*)`            |      500 | broj svih izabranih redova                 |
| `COUNT(email)`        |      473 | broj redova gde `email` nije `NULL`        |
| `COUNT(loyalty_tier)` |      215 | broj redova gde `loyalty_tier` nije `NULL` |

`COUNT(kolona)` broji i prazni string i nulu: oni nisu `NULL`. Takođe, `COUNT(*)` ne proverava da li je neka konkretna kolona popunjena.

Broj nedostajućih vrednosti možemo izračunati iz razlike:

```sql
SELECT
    COUNT(*) - COUNT(email) AS bez_emaila,
    COUNT(*) - COUNT(loyalty_tier) AS bez_nivoa
FROM customers;
```

Rezultati su **27** i **285**. Ako upitu dodaš `WHERE`, obe strane razlike računaju samo redove koji prolaze taj filter.

### Razlika između `COUNT(email)` i `COUNT(DISTINCT email)`

`COUNT(email)` broji sve nenull email vrednosti u izabranim redovima, uključujući eventualna ponavljanja. `COUNT(DISTINCT email)` broji različite nenull vrednosti. To nije isto što i broj kupaca ako više redova ima istu adresu.

---

## 6. `COALESCE` i `IFNULL` za čitljiv prikaz

`COALESCE` vraća **prvi argument koji nije `NULL`**, sleva nadesno:

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    COALESCE(loyalty_tier, 'None yet') AS tier,
    IFNULL(email, '(no email)') AS email_za_prikaz
FROM customers
WHERE loyalty_tier IS NULL OR email IS NULL
ORDER BY customer_id;
```

Ako `loyalty_tier` postoji, prikazuje se njegova vrednost; u suprotnom se prikazuje tekst `'None yet'`. `IFNULL(email, '(no email)')` za email radi analogno.

Razlika u broju argumenata:

- `IFNULL(vrednost, zamena)` u SQLite-u prihvata **tačno dva** argumenta;
- `COALESCE(vrednost1, vrednost2, ..., zamena)` u SQLite-u prihvata **najmanje dva** argumenta. Ako su svi `NULL`, rezultat je `NULL`.

Na primer, `COALESCE(NULL, NULL, 'rezervno')` daje `'rezervno'`. `COALESCE('', 'rezervno')` daje `''`, jer prazan string **nije** `NULL`.

Ove funkcije ovde menjaju samo **rezultat upita**, ne podatke u tabeli. Izabrani tekst je oznaka za prikaz i mogao bi se poklopiti sa stvarnom vrednošću. Ako je važno sačuvati razliku, prikaži i originalnu kolonu ili poseban pokazatelj, umesto da kasnije pretpostavljaš da je svaka takva oznaka nastala iz `NULL`.

### Ispravka broja iz transkripta

Transkript navodi **994** kupca sa najmanje jednom nedostajućom vrednošću. To ne može biti tačno za ovu početnu tabelu od 500 kupaca. Provereni rezultat upita je **294**:

```sql
SELECT
    COUNT(*) AS bar_jedno_nedostaje
FROM customers
WHERE loyalty_tier IS NULL OR email IS NULL;
```

Nije dovoljno sabrati 285 i 27: **18 kupaca** nema ni nivo lojalnosti ni email, pa bi bili prebrojani dva puta. Računica je `285 + 27 - 18 = 294`. `OR` u upitu bira red jednom čak i ako su oba uslova tačna.

```sql
SELECT COUNT(*) AS oba_nedostaju
FROM customers
WHERE loyalty_tier IS NULL AND email IS NULL;
```

---

## 7. Računanje, agregati i `NULL`

```sql
SELECT
    NULL * 2 AS nepoznat_proizvod,
    COALESCE(NULL, 0) * 2 AS sa_zamenom,
    0 * 2 AS stvarna_nula;
```

Rezultati su `NULL`, `0` i `0`. `COALESCE` omogućava računanje sa zamenskom vrednošću, ali time uvodi pretpostavku da je odsutna vrednost jednaka nuli **za taj račun**. Nepoznata cena i stvarna cena od nula nisu isto; odluku treba da opravda poslovno pravilo.

Slično, u SQLite-u spajanje teksta operatorom `||` sa `NULL` daje `NULL`; upotreba `COALESCE` može biti korisna za prikaz, ali ne popunjava izvornu kolonu.

Agregati kao `SUM` i `AVG` uobičajeno ignorišu `NULL` ulaze. `AVG(sq_ft)` zato računa prosek **poznatih** površina, a `AVG(COALESCE(sq_ft, 0))` bi nepoznatu površinu uračunao kao nulu i promenio prosek. U SQLite-u, kada nema nenull ulaza, `SUM` i `AVG` vraćaju `NULL`, dok `COUNT` vraća `0`.

---

## 8. Vežba iz kursa: površina prodavnica

### 8.1. Koje prodavnice nemaju upisanu površinu?

Pokušaj prvo samostalno. Rešenje kursa uz identifikator i sortiranje:

```sql
SELECT store_id, store_name, sq_ft
FROM stores
WHERE sq_ft IS NULL
ORDER BY store_id;
```

U početnoj kopiji postoji jedna takva prodavnica: **Brightwater Chicago**. `sq_ft` označava površinu u kvadratnim stopama.

### 8.2. Prikaži sve prodavnice, uz nulu kao zamenu

```sql
SELECT
    store_id,
    store_name,
    sq_ft AS stvarna_vrednost,
    IFNULL(sq_ft, 0) AS povrsina_za_prikaz
FROM stores
ORDER BY store_id;
```

Prikazuje se svih **6 prodavnica**; Chicago u koloni za prikaz dobija `0`, a originalna vrednost i dalje je `NULL`. Dodali smo originalnu kolonu kako bi se videlo da li je `0` zamena, a ne stvarno izmerena površina.

---

## 9. Još nekoliko važnih slučajeva

- **`NOT IN` i `NULL`:** `NULL` u listi ili podupitu može dovesti do `UNKNOWN` za nepoklapanje. Detalji i izuzetak za praznu listu su u [prethodnoj lekciji](./03_IN_BETWEEN_LIKE_and_GLOB.md).
- **`LEFT JOIN`:** red bez odgovarajućeg partnera dobija `NULL` u kolonama druge tabele. Uslov nad desnom tabelom u `WHERE` može takav red ukloniti; pažljivo odredi da li uslov pripada u `ON` ili `WHERE`.
- **Ograničenja:** `NOT NULL` zabranjuje `NULL` u koloni. U SQLite-u sam `CHECK` ne odbacuje red kada mu izraz daje `NULL`; ako vrednost mora postojati, u pravilu je potrebno i `NOT NULL`.
- **Grupisanje:** `GROUP BY` stavlja redove sa `NULL` u istu grupu, a `SELECT DISTINCT` može prikazati jednu `NULL` vrednost. To ne znači da izraz `NULL = NULL` postaje tačan.

---

## 10. Provera razumevanja

1. **Da li `NULL` znači da je email stvarno nepostojeći?** Ne; znači da vrednost nedostaje u toj koloni. Razlog može biti različit.
2. **Zašto `email = NULL` ne pronalazi ni red sa `NULL`?** Poređenje daje `UNKNOWN`, a `WHERE` zadržava samo `TRUE`.
3. **Da li `IS NOT NULL` dokazuje da je email ispravan?** Ne; vrednost može biti prazna ili neispravnog formata.
4. **Zašto `COUNT(email)` nije isto što i `COUNT(*)`?** Prvi preskače `NULL`, a drugi broji izabrane redove.
5. **Da li `COALESCE` upisuje zamenu u tabelu?** Ne u ovom `SELECT` upitu; menja samo vrednost u rezultatu.
6. **Zašto broj kupaca sa najmanje jednim nedostajućim podatkom nije zbir oba pojedinačna broja?** Neki kupci nedostaju u obe grupe, ali u rezultatu treba da budu brojani samo jednom.
7. **Zašto zamena `NULL` sa `0` u proseku može biti problem?** Nula postaje dodatna numerička vrednost i može promeniti značenje i rezultat proseka.

Za samostalnu vežbu pronađi kupce koji imaju `email`, ali nemaju `loyalty_tier`; zatim izračunaj koliko ih je i uporedi sa grupom kojoj nedostaju oba podatka.

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [04_NULL_the_missing_value.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/04_NULL_the_missing_value.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Prebroj kupce sa gradom `NULL` i bez njega koristeći `.is_(None)` i `.is_not(None)`; uporedi sa `COUNT(city)`.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### Pronalaženje `NULL` vrednosti i brojanje

U Python promptu:

```python
from sqlalchemy import func, or_, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Store

missing_email = (
    select(Customer.customer_id, Customer.first_name, Customer.email)
    .where(Customer.email.is_(None))
    .order_by(Customer.customer_id)
)
counts = select(
    func.count().label("svi_redovi"),
    func.count(Customer.email).label("sa_emailom"),
    func.count(Customer.loyalty_tier).label("sa_nivoom"),
).select_from(Customer)

with SessionLocal() as session:
    rows = session.execute(missing_email).all()
    print("Bez emaila:", len(rows))
    print("Brojevi:", session.execute(counts).one())
```

U početnoj kopiji rezultat je `27` i `(500, 473, 215)`. `.is_(None)` gradi SQL `IS NULL`; `.is_not(None)` gradi `IS NOT NULL`. SQLAlchemy takođe prevodi `Customer.email == None` u `IS NULL`, ali eksplicitni oblik `.is_(None)` jasno pokazuje nameru.

Nemoj koristiti Python `Customer.email is None` za izgradnju SQL uslova: Python `is` odmah proverava identitet Python objekta i **ne gradi** SQL izraz. Python `None` u rezultatima predstavlja SQL `NULL`.

### `COALESCE`, `IFNULL` i `OR`

U istom Python promptu:

```python
report = (
    select(
        Customer.customer_id,
        func.coalesce(Customer.loyalty_tier, "None yet").label("tier"),
        func.ifnull(Customer.email, "(no email)").label("email_za_prikaz"),
    )
    .where(or_(Customer.loyalty_tier.is_(None), Customer.email.is_(None)))
    .order_by(Customer.customer_id)
)
store_sizes = (
    select(Store.store_name, Store.sq_ft, func.ifnull(Store.sq_ft, 0).label("prikaz"))
    .order_by(Store.store_id)
)

with SessionLocal() as session:
    report_rows = session.execute(report).all()
    stores = session.execute(store_sizes).all()
    print("Nedostaje bar jedno:", len(report_rows))
    for store in stores:
        print(store)
```

Izveštaj u početnoj kopiji ima **294 reda**, a među šest prodavnica Chicago ima `None` kao izvornu vrednost i `0` kao prikaz. `or_()` gradi SQL `OR`; ne koristi Python `or` za kombinovanje SQLAlchemy uslova.

U modelu je, na primer, `Customer.email` označen kao `Mapped[str | None]`, a `Store.sq_ft` kao `Mapped[int | None]`: vrednost u Pythonu može biti odgovarajućeg tipa ili `None`. To odgovara postojećim kolonama koje dozvoljavaju `NULL`; samo pisanje anotacije u Pythonu ne menja već postojeću bazu.

SQLAlchemy gradi SQL, ali SQLite i dalje određuje ponašanje `NULL`, funkcija i agregata. Kada završiš, izađi iz Python prompta sa `exit()`.
