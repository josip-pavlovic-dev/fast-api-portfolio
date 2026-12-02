# 02 — Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada

## Cilj lekcije

Tim za korisničku podršku želi da pronađe vraćene porudžbine, izdvoji one koje su kupljene putem interneta i proveri vraćene ili otkazane porudžbine prodavnice u Austinu.

U ovoj lekciji:

- ponavljamo kako `WHERE` bira redove;
- kombinujemo uslove pomoću `AND`, `OR` i `NOT`;
- razumemo zašto zagrade menjaju rezultat;
- razlikujemo `FALSE` od `UNKNOWN` kada je prisutan `NULL`;
- na kraju iste upite povezujemo sa **SQLAlchemy 2.0**.

Primeri prate [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/06_where.sql>) i [rešenje vežbe](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz dodatna objašnjenja i provere.

Prethodna lekcija: [SELECT, izrazi i aliasi](./01_SELECT_columns_expressions_and_aliases.md).

Sledeća lekcija: [`IN`, `BETWEEN`, `LIKE` i `GLOB`](./03_IN_BETWEEN_LIKE_and_GLOB.md).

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

Primeri čitaju tabelu `orders`; ne menjaju podatke. Brojevi ispod odnose se na **početnu Brightwater radnu kopiju**. Ako se kopija kasnije namerno izmeni, prebrojavanje može dati drugačije rezultate.

`-readonly` štiti otvorenu glavnu bazu te konekcije; ne štiti druge programe ni zasebno priključene baze. SQL naredbe završavamo sa `;`, a CLI dot-komande ne.

---

## 2. Šta radi `WHERE`?

```sql
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned'
ORDER BY order_id;
```

| Deo upita                   | Uloga                                       |
| --------------------------- | ------------------------------------------- |
| `SELECT`                    | Bira kolone koje će se prikazati.           |
| `FROM orders`               | Bira izvor redova.                          |
| `WHERE status = 'Returned'` | Zadržava redove kod kojih je uslov istinit. |
| `ORDER BY order_id`         | Određuje redosled rezultata.                |

`'Returned'` je tekstualna vrednost, zato je u jednostrukim navodnicima. `status` je naziv kolone. Rezultat je skup redova, a ne izmena tabele: redovi koji ne ispunjavaju uslov ostaju u bazi.

Za proveru broja:

```sql
SELECT COUNT(*) AS broj_vracenih
FROM orders
WHERE status = 'Returned';
```

U početnoj kopiji ima **96** vraćenih porudžbina. `COUNT(*)` ovde broji redove **posle filtriranja**; ne treba ga pomešati sa brojem prikazanih redova kada u upitu koristiš `LIMIT`.

Kod poređenja teksta u SQLite-u važna je kolacija. U ovim primerima koristimo tačne vrednosti iz skupa podataka (`'Returned'`, `'Cancelled'`, `'Online'`, `'Phone'`); nemoj pretpostaviti da je svako poređenje teksta nezavisno od veličine slova ili da druge baze imaju ista pravila.

---

## 3. `AND`: oba uslova moraju biti istinita

```sql
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned'
  AND channel = 'Online'
ORDER BY order_id;
```

Red ostaje u rezultatu ako je porudžbina **vraćena i online**. U početnoj kopiji takvih redova ima **42**.

```sql
SELECT COUNT(*) AS vracene_online
FROM orders
WHERE status = 'Returned'
  AND channel = 'Online';
```

Porudžbina koja je vraćena, ali joj je kanal `Store`, ne prolazi drugi uslov. Online porudžbina sa statusom `Delivered` ne prolazi prvi. `AND` ne znači „izaberi ili jedno ili drugo“.

---

## 4. `OR`: dovoljno je da makar jedan uslov bude istinit

```sql
SELECT order_id, channel, status
FROM orders
WHERE status = 'Returned'
   OR status = 'Cancelled'
ORDER BY order_id;
```

Upit vraća vraćene **ili** otkazane porudžbine, bez ograničenja na prodavnicu ili prodajni kanal. Za `OR` je dovoljno da barem jedan uslov bude istinit; kada su oba istinita, red se i dalje prikazuje jednom, ne dvaput.

Za jednu kolonu `IN` često može biti čitljivija alternativa ovom paru poređenja. Tu sintaksu i njene rubne slučajeve obradimo u sledećoj lekciji.

---

## 5. Namerni problem: `AND` ima prednost nad `OR`

Zadatak glasi: „Prikaži **vraćene ili otkazane** porudžbine **prodavnice 1**.“ Prema podacima, prodavnica 1 je Austin; naziv možeš proveriti sa `SELECT store_id, store_name FROM stores WHERE store_id = 1;`.

Sledeći upit je sintaksno ispravan, ali **ne odgovara nameri**:

```sql
SELECT order_id, store_id, status
FROM orders
WHERE status = 'Returned'
   OR status = 'Cancelled' AND store_id = 1
ORDER BY order_id;
```

Bez dodatnih zagrada SQLite `AND` grupiše pre `OR`, tako da je značenje:

```text
vraćena porudžbina iz bilo koje prodavnice ili kanala
ILI
(otkazana porudžbina prodavnice 1)
```

U početnoj kopiji ovaj upit vraća **117** redova; među njima je **85** redova čiji `store_id` nije 1 ili je `NULL`. Na primer, porudžbina `10027` je `Returned` i ima `store_id` `NULL`, ali prolazi prvi uslov. To nije SQL greška: problem je što je pravilno izvršen **pogrešno grupisan zahtev**.

### Ispravka

```sql
SELECT order_id, store_id, status
FROM orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1
ORDER BY order_id;
```

Sada se uslov `store_id = 1` primenjuje na oba statusa. U početnoj kopiji dobijamo **32** reda i svi imaju `store_id` 1.

| Izraz                                 | Šta znači                                  | Broj u početnoj kopiji |
| ------------------------------------- | ------------------------------------------ | ---------------------: |
| `Returned OR (Cancelled AND store 1)` | Sve vraćene, plus otkazane iz prodavnice 1 |                    117 |
| `(Returned OR Cancelled) AND store 1` | Vraćene ili otkazane, obe iz prodavnice 1  |                     32 |

Kada mešaš `AND` i `OR`, piši zagrade čak i kada bi podrazumevani prioritet već dao željeni rezultat: jasno pokazuju nameru drugom čitaocu i olakšavaju kasnije izmene.

### Kako proveriti broj, a ne samo prvih nekoliko redova?

```sql
SELECT COUNT(*) AS broj_austin
FROM orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1;
```

Provera nekoliko redova korisna je za orijentaciju, ali ne dokazuje da **svi** redovi zadovoljavaju uslov. Posmatraj i ukupni broj, i konkretnu logiku upita, i moguće izuzetke.

---

## 6. Operatori poređenja i `NOT`

| Operator    | Značenje                             | Primer                       |
| ----------- | ------------------------------------ | ---------------------------- |
| `=`         | jednako                              | `store_id = 1`               |
| `<>`        | nije jednako                         | `status <> 'Cancelled'`      |
| `>` / `<`   | veće / manje                         | `store_id > 1`               |
| `>=` / `<=` | veće ili jednako / manje ili jednako | `store_id >= 2`              |
| `NOT`       | logička negacija uslova              | `NOT (status = 'Cancelled')` |

SQLite podržava i `!=` za „nije jednako“ i `==` kao alternativu za `=`. Za prenosive osnovne SQL primere koristimo `=` i `<>`. Brojeve u primerima pišemo bez navodnika, a tekstualne vrednosti sa jednostrukim navodnicima.

```sql
SELECT order_id, status
FROM orders
WHERE NOT (status = 'Cancelled')
ORDER BY order_id
LIMIT 5;
```

Zagrade čine nameru jasnijom. `NOT` ne pretvara automatski nepoznatu vrednost u istinitu: to je važno kod `NULL`.

---

## 7. `NULL` i tri moguća ishoda uslova

`WHERE` zadržava samo redove za koje je uslov **TRUE**. Redove za koje je `FALSE` ili `UNKNOWN` ne prikazuje.

Na primer, u Brightwater-u `store_id` može biti `NULL`:

```sql
SELECT COUNT(*) AS druge_prodavnice
FROM orders
WHERE store_id <> 1;
```

U početnoj kopiji rezultat je **1475**. To ne uključuje **1530** redova sa `store_id IS NULL`: poređenje `NULL <> 1` nije `TRUE`, nego `UNKNOWN`. Takođe, `NOT (store_id = 1)` za `NULL` ostaje `UNKNOWN`, ne postaje `TRUE`.

Ako poslovno pitanje izričito zahteva i redove bez upisane prodavnice:

```sql
SELECT COUNT(*) AS nije_austin_ili_nema_prodavnice
FROM orders
WHERE store_id <> 1 OR store_id IS NULL;
```

U početnoj kopiji rezultat je **3005** (`1475 + 1530`). Preostale **408** porudžbine imaju `store_id = 1`. Značenje `NULL` u konkretnoj koloni proverava se prema podacima i dokumentaciji, ne pretpostavlja se iz samog operatora.

### Istinitosna tabela

`U` znači _unknown_ — nepoznato:

| A     | B     | `A AND B` | `A OR B` |
| ----- | ----- | --------- | -------- |
| TRUE  | TRUE  | TRUE      | TRUE     |
| TRUE  | FALSE | FALSE     | TRUE     |
| TRUE  | U     | U         | TRUE     |
| FALSE | TRUE  | FALSE     | TRUE     |
| FALSE | FALSE | FALSE     | FALSE    |
| FALSE | U     | FALSE     | U        |
| U     | TRUE  | U         | TRUE     |
| U     | FALSE | FALSE     | U        |
| U     | U     | U         | U        |

`NOT TRUE` je `FALSE`, `NOT FALSE` je `TRUE`, a `NOT U` ostaje `U`. Dakle, prisustvo `NULL` **ne znači** da je rezultat svakog složenog uslova nepoznat: na primer, `FALSE AND UNKNOWN` je `FALSE`, a `TRUE OR UNKNOWN` je `TRUE`.

Za proveru nedostajuće vrednosti koristi `IS NULL` ili `IS NOT NULL`, ne `= NULL` ili `<> NULL`. Detaljnije ćemo `NULL` ponoviti u posebnoj lekciji.

---

## 8. Vežba iz kursa

Pronađi sve porudžbine koje su preko telefona **i** imaju status `Cancelled` ili `Returned`. Pre nego što pogledaš rešenje, proveri da svaka prikazana porudžbina ima `channel = 'Phone'`.

Jedno rešenje iz kursnog materijala, uz dodatno sortiranje:

```sql
SELECT order_id, channel, status
FROM orders
WHERE channel = 'Phone'
  AND (status = 'Cancelled' OR status = 'Returned')
ORDER BY order_id;
```

U početnoj kopiji rezultat ima **18** redova: 15 otkazanih i 3 vraćena. Bez zagrada, izraz `channel = 'Phone' AND status = 'Cancelled' OR status = 'Returned'` vraća i sve vraćene porudžbine drugih kanala: ukupno **111**, od čega **93** nisu `Phone`.

---

## 9. Provera razumevanja i dodatne vežbe

1. **Da li `WHERE` briše redove?** Ne. Bira koje redove dati `SELECT` vraća.
2. **Kada `AND` zadržava red?** Kada su oba povezana uslova istinita.
3. **Kada `OR` zadržava red?** Kada je makar jedan povezani uslov istinit.
4. **Zašto je problem iz Austina vratio 117 umesto 32 reda?** Bez zagrada `AND` se grupiše pre `OR`; sve vraćene porudžbine prolaze nezavisno od prodavnice.
5. **Da li `store_id <> 1` uključuje `NULL`?** Ne. Taj uslov za `NULL` daje `UNKNOWN`.
6. **Da li `NOT UNKNOWN` postaje `TRUE`?** Ne, ostaje `UNKNOWN`.
7. **Da li su iste zagrade potrebne u SQLAlchemy izrazima?** Logičko grupisanje je jednako važno; pri korišćenju Python operatora dodatno moraš poštovati i Python prioritet operatora.

Vežbaj samo u read-only konekciji:

1. Prikaži porudžbine sa `status = 'Returned'` i zasebno prebroj one čiji je `channel = 'Online'`.
2. Prikaži vraćene ili otkazane porudžbine prodavnice 1. Proveri broj i uključi `store_id` u rezultat.
3. Napiši pogrešnu varijantu bez zagrada i objasni zašto u njoj može da se pojavi `store_id = NULL`.
4. Uporedi `store_id <> 1` sa `store_id <> 1 OR store_id IS NULL`. Koji redovi su dodati i zbog čega?
5. Napiši filter za telefonske vraćene ili otkazane porudžbine, pa proveri i kanal i status u rezultatu.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [02_filtering_with_WHERE_AND_OR_and_brackets.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Izmeni uslov za status i prodavnicu tako da koristi `or_()` i `.where()`, pa proveri broj redova. Uporedi grupisanje sa SQL zagradama.

Koristimo [Brightwater ORM modele](../sqlalchemy_brightwater/README.md) i njihovu podrazumevanu read-only sesiju. Iz korena repozitorijuma u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

### Vraćene online porudžbine

U Python promptu:

```python
from sqlalchemy import func, or_, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order

statement = (
    select(Order.order_id, Order.channel, Order.order_date, Order.status)
    .where(Order.status == "Returned", Order.channel == "Online")
    .order_by(Order.order_id)
)

with SessionLocal() as session:
    rows = session.execute(statement).all()
    print("Vraćene online:", len(rows))
    for row in rows[:3]:
        print(row)
```

U početnoj kopiji broj je `42`. Više uslova prosleđenih u `.where(...)` kombinuje se sa `AND`. Python operator `==` gradi SQL izraz jednakosti; SQL koji se šalje bazi koristi odgovarajući SQL operator i parametre. `rows[:3]` ograničava samo ispis **nakon** što je `.all()` učitao sve odgovarajuće redove.

### `OR` u zagradama i broj porudžbina

U istom Python promptu:

```python
austin_filter = (
    or_(Order.status == "Returned", Order.status == "Cancelled"),
    Order.store_id == 1,
)

statement = (
    select(Order.order_id, Order.store_id, Order.status)
    .where(*austin_filter)
    .order_by(Order.order_id)
)
count_statement = select(func.count()).select_from(Order).where(*austin_filter)

with SessionLocal() as session:
    print("Austin:", session.scalar(count_statement))
    for row in session.execute(statement.limit(3)):
        print(row)
```

Broj je `32`. `or_(...)` grupiše dva statusa, a oba argumenta u `.where(...)` povezana su sa `AND`. Zvezdica u `.where(*austin_filter)` raspakuje Python tuple uslova; to nije SQL `SELECT *`. Poseban `COUNT(*)` prebrojava sve podudarne redove, dok `.limit(3)` ograničava drugi upit na tri reda.

### Python operatori i `NULL`

Isto grupisanje može se izraziti i pomoću SQLAlchemy operatora `|` i `&`:

```python
condition = (
    ((Order.status == "Returned") | (Order.status == "Cancelled"))
    & (Order.store_id == 1)
)

with SessionLocal() as session:
    count = session.scalar(select(func.count()).select_from(Order).where(condition))
    print("Austin:", count)
```

Zagrade oko pojedinačnih poređenja su važne i zbog **Python** prioriteta operatora. Nemoj koristiti Python `and`, `or` ili `not` za sastavljanje SQLAlchemy SQL izraza: oni nisu SQL operatori. Koristi `and_()`, `or_()`, `not_()` ili pravilno grupisane `&`, `|`, `~`.

Za `NULL` u SQLAlchemy-ju koristi eksplicitne metode:

```python
with SessionLocal() as session:
    count = session.scalar(
        select(func.count()).select_from(Order).where(Order.store_id.is_(None))
    )
    print("Bez prodavnice:", count)
```

U početnoj kopiji broj je `1530`. `.is_(None)` izražava SQL `IS NULL`; za suprotno koristi `.is_not(None)`. Python `is None` nije SQL izraz za filtriranje.

Ovi upiti samo čitaju. SQLAlchemy modeli i sesija ne menjaju značenje SQL `NULL` ili prioriteta operatora. Kada završiš, izađi iz Python prompta sa `exit()`.
