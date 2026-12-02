# 09 — Projekat 1: oktobarski izveštaj prodavnice

## Cilj projekta

Ovo je završna lekcija oblasti **Querying data**. Umesto jednog novog operatora, povezujemo znanje iz prethodnih lekcija i od poslovnog zahteva pravimo nekoliko proverljivih upita.

Daniel Davis, menadžer prodavnice u Austinu, traži:

1. oktobarske porudžbine svoje prodavnice sa danom u sedmici i oznakom za otkazane ili vraćene porudžbine;
2. problematične porudžbine po prodavnicama;
3. kratak zbirni pregled.

U zadatku koristimo `SELECT`, `WHERE`, `AND`, `IN`, `CASE`, `strftime`, `COUNT`, `MIN`, `MAX` i `ORDER BY`. Na kraju projekat povezujemo sa **SQLAlchemy 2.0**.

Materijal je pripremljen prema [transkriptu](../transcripts/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report_transcript.txt), [projektnom zadatku](<../07_course_updates_intro/SQLite_course_lesson_files/3 Projects and capstone/Project_1_brief.txt>), [kursnom rešenju](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/13_project1.sql>) i [rešenju vežbe](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>).

Prethodna lekcija: [Datumi i vreme u SQLite-u](./08_dates_and_times_in_SQlite.md).

---

## 1. Priprema i plan rada

Najpre pokušaj samostalno na osnovu projektnog zadatka. Zatim uporedi svoja rešenja sa primerima ispod: nije neophodno da SQL izgleda identično ako vraća tražene rezultate i ispravno rešava rubne slučajeve.

U WSL terminalu VS Code-a, iz korena repozitorijuma:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U SQLite CLI promptu:

```text
.databases
.mode table
.nullvalue [NULL]
```

Svi primeri samo čitaju podatke. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati se odnose na proverenu, početnu Brightwater kopiju; mogu se promeniti ako se kopija kasnije namerno izmeni.

---

### Razumemo podatke pre pisanja izveštaja

- Jedan red tabele `orders` predstavlja jednu porudžbinu.
- `store_id = 1` označava Austin, a `store_id = 2` Denver.
- `order_date` je u ovoj bazi tekst u formatu `YYYY-MM-DD`.
- `shipped_date` može biti `NULL`.
- `status` sadrži, između ostalog, `'Cancelled'` i `'Returned'`.

Identifikator i naziv prodavnice možeš proveriti bez menjanja podataka:

```sql
SELECT store_id, store_name, city
FROM stores
ORDER BY store_id;
```

Svaki izveštaj mora jasno odrediti **koje redove broji**: prodavnicu, period i eventualni status. U ovoj vežbi posmatramo datum **porudžbine**, a ne datum slanja.

---

## 2. Prvi izveštaj: Austin u oktobru 2026-e

```sql
SELECT
    order_id,
    order_date,
    CASE strftime('%w', order_date)
        WHEN '0' THEN 'Sun'
        WHEN '1' THEN 'Mon'
        WHEN '2' THEN 'Tue'
        WHEN '3' THEN 'Wed'
        WHEN '4' THEN 'Thu'
        WHEN '5' THEN 'Fri'
        WHEN '6' THEN 'Sat'
        ELSE 'Unknown'
    END AS day,
    status,
    CASE
        WHEN status IN ('Cancelled', 'Returned') THEN 'CHECK'
        ELSE ''
    END AS flag
FROM orders
WHERE store_id = 1
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
ORDER BY order_date, order_id;
```

U početnoj kopiji upit vraća **12 porudžbina**. Dve imaju oznaku `CHECK`:

| order_id | order_date | day | status    | flag  |
| -------: | ---------- | --- | --------- | ----- |
|    13288 | 2026-10-03 | Sat | Cancelled | CHECK |
|    13303 | 2026-10-06 | Tue | Returned  | CHECK |

Ovo su izdvojeni primeri iz rezultata, ne cela tabela.

---

### Kako čitamo upit?

1. `store_id = 1` ograničava rezultat na Austin.
2. `>= '2026-10-01'` i `< '2026-11-01'` određuju oktobar kao **poluotvoren opseg**.
3. `strftime('%w', order_date)` daje tekst od `'0'` za nedelju do `'6'` za subotu.
4. Prvi `CASE` pretvara broj dana u skraćeni naziv.
5. Drugi `CASE` daje `CHECK` kada je status u listi `'Cancelled'`, `'Returned'`; inače vraća prazan tekst.
6. `ORDER BY order_date, order_id` sortira po datumu i jednoznačno uređuje porudžbine sa istim datumom.

Kursno rešenje koristi `BETWEEN '2026-10-01' AND '2026-10-31'`. Za datume `YYYY-MM-DD` u ovoj bazi to daje isti rezultat. Poluotvorena gornja granica je često praktičnija ako podaci kasnije sadrže i vreme, pod uslovom da su format i vremenska zona dosledni.

Kursni `CASE` koristi `ELSE 'Sat'`. Ovde posebno navodimo `WHEN '6' THEN 'Sat'`, a za neprepoznat ili nečitljiv datum koristimo `ELSE 'Unknown'`. Tako nećemo slučajno označiti datum koji `strftime` nije mogao da protumači kao subotu.

`flag = ''` je **prazan tekst**, ne `NULL`. Oznaka u ovom upitu ne menja status niti bilo šta upisuje u tabelu.

---

## 3. Drugi izveštaj: problematične porudžbine po prodavnicama

Kursni projektni zadatak u delu 2 traži porudžbine iz **svih prodavnica**:

```sql
SELECT order_id, order_date, store_id, status
FROM orders
WHERE store_id IS NOT NULL
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
  AND status IN ('Cancelled', 'Returned')
ORDER BY store_id, order_date, order_id;
```

Rezultat u početnoj kopiji ima **7 porudžbina**: dve iz Austina i pet iz drugih prodavnica. `store_id IS NOT NULL` isključuje porudžbine bez dodeljene prodavnice.

---

### „Sve prodavnice“ ili „druge prodavnice“?

Poruka menadžera u transkriptu i projektnom opisu pominje **druge** prodavnice, ali konkretan zadatak 2 i kursni SQL kažu **sve** prodavnice, pa uključuju i Austin. To su različiti zahtevi:

| Tumačenje                     | Dodatni uslov               | Broj u početnoj kopiji |
| ----------------------------- | --------------------------- | ---------------------: |
| Sve prodavnice                | samo `store_id IS NOT NULL` |                      7 |
| Druge prodavnice, bez Austina | dodatno `store_id <> 1`     |                      5 |

Ako je poslovni zahtev zaista „druge prodavnice“, u prethodni `WHERE` dodaj `AND store_id <> 1`. Ako je cilj verno pratiti kursni zadatak 2, ostavi svih sedam. U stvarnom projektu ovakvu razliku treba razjasniti pre predaje izveštaja.

---

### Prodavnica i kanal nisu automatski isto

Transkript navodi da online i telefonske porudžbine nemaju prodavnicu. U ovoj kopiji to se zaista poklapa: svi redovi `Online` i `Phone` imaju `store_id IS NULL`, a svi redovi kanala `Store` imaju `store_id`. Ipak, šema sama ovde ne nameće takvu vezu između `channel` i `store_id`.

Zato `store_id IS NOT NULL` doslovno znači **postoji upisan ID prodavnice**, a ne opštu garanciju da porudžbina pripada kanalu `Store`. Ako zahtev izričito ograničava kanal, proveri poslovno pravilo i dodaj odgovarajući filter.

---

## 4. Treći izveštaj: sažetak za Austin

```sql
SELECT
    COUNT(*) AS october_orders,
    COUNT(shipped_date) AS with_shipped_date,
    MIN(order_date) AS first_order,
    MAX(order_date) AS last_order
FROM orders
WHERE store_id = 1
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01';
```

| october_orders | with_shipped_date | first_order | last_order |
| -------------: | ----------------: | ----------- | ---------- |
|             12 |                11 | 2026-10-01  | 2026-10-30 |

- `COUNT(*)` broji sve izabrane porudžbine.
- `COUNT(shipped_date)` broji redove sa datumom slanja koji nije `NULL`.
- `MIN(order_date)` i `MAX(order_date)` nalaze prvi i poslednji zapis datuma u izabranom skupu. Poređenje je ovde smisleno jer su datumi dosledni `YYYY-MM-DD` tekstovi.

---

### Važno: datum slanja nije isto što i status

U kursu je kolona nazvana `shipped` i opisuje se kao broj poslatih porudžbina. **Doslovno**, `COUNT(shipped_date)` meri broj redova gde je datum slanja upisan; ne proverava kolonu `status`.

U ovoj kopiji među 11 redova sa upisanim datumom nalazi se i jedan sa statusom `Processing` i jedan sa statusom `Returned`. Zbog toga smo alias nazvali `with_shipped_date`. Ako poslovno pitanje glasi „trenutno imaju status `Shipped`“, potreban je poseban uslov za taj status; ako znači „ikad poslate“, treba razjasniti značenje datuma i životni ciklus statusa.

Kada filter ne pronađe nijednu porudžbinu, agregatni upit bez `GROUP BY` i dalje vraća jedan red: oba `COUNT` su `0`, a `MIN` i `MAX` su `NULL`.

---

## 5. Namerno pogrešan datum filter

```sql
SELECT COUNT(*) AS broj
FROM orders
WHERE order_date LIKE '10%';
```

U ovoj kopiji rezultat je **0**. Obrazac traži tekst koji **počinje** sa `10`, a naši datumi počinju četvorocifrenom godinom, poput `2026-10-01`. Nula ovde ne znači da oktobarskih porudžbina nema.

Nemoj se oslanjati samo na broj meseca bez godine: ako upit treba oktobar 2026, iskaži i godinu i granice perioda. Oblik `LIKE '2026-10-%'` odgovara predvidivom tekstualnom formatu, ali opseg iz prethodnih upita jasnije izražava interval i može biti koristan za indeksiranje kada postoji odgovarajući indeks.

---

## 6. Vežba: Denver u septembru 2026-e

Kurs traži da napraviš sličan izveštaj za prodavnicu **2**, za septembar 2026, i da sačuvaš tri upita u fajlu `project1.sql`. Predlog:

1. Prikaži sve Denver porudžbine sa danom u sedmici i `CHECK` oznakom;
2. Izdvoji Denver porudžbine sa statusom `Cancelled` ili `Returned`;
3. Izračunaj broj porudžbina, broj upisanih datuma slanja i prvi/poslednji datum.

Ovo drugo je verzija iz kursnog **rešenja vežbe**: filtrira samo Denver. Ako bi umesto toga želeo problematične porudžbine svih prodavnica u septembru, morao bi promeniti taj filter.

Pokušaj najpre samostalno. Svoje upite možeš sačuvati u novom fajlu unutar [playground/sql](../playground/sql/), bez prepisivanja postojeće datoteke. VS Code koristi za uređivanje, a CLI za izvršavanje upita nad read-only konekcijom.

---

### Moguće rešenje vežbe

```sql
SELECT
    order_id,
    order_date,
    CASE strftime('%w', order_date)
        WHEN '0' THEN 'Sun'
        WHEN '1' THEN 'Mon'
        WHEN '2' THEN 'Tue'
        WHEN '3' THEN 'Wed'
        WHEN '4' THEN 'Thu'
        WHEN '5' THEN 'Fri'
        WHEN '6' THEN 'Sat'
        ELSE 'Unknown'
    END AS day,
    status,
    CASE WHEN status IN ('Cancelled', 'Returned') THEN 'CHECK' ELSE '' END AS flag
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01'
ORDER BY order_date, order_id;
```

```sql
SELECT order_id, order_date, status
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01'
  AND status IN ('Cancelled', 'Returned')
ORDER BY order_date, order_id;
```

```sql
SELECT
    COUNT(*) AS september_orders,
    COUNT(shipped_date) AS with_shipped_date,
    MIN(order_date) AS first_order,
    MAX(order_date) AS last_order
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01';
```

Za proverenu početnu kopiju rezultata:

- Prvi upit vraća **19** redova;
- Drugi vraća **0** redova: nema Denver porudžbina sa ta dva statusa u tom periodu;
- Treći vraća `19`, `19`, `2026-09-03`, `2026-09-30`.

Prazan drugi rezultat ne znači da je upit pogrešan. Uporedi uslove i podatke pre nego što doneseš zaključak.

Kada samostalno sačuvaš sva tri upita, možeš ih pokrenuti iz **Bash** prompta, iz korena repozitorijuma:

```bash
sqlite3 -readonly -header -column fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db < fast-api-course-my-work/sqlite_for_beginners/playground/sql/project1.sql
```

Ova komanda pretpostavlja da si upravo na toj putanji sam sačuvao fajl. Pre pokretanja pregledaj njegov sadržaj: `-readonly` štiti glavnu bazu otvorene konekcije, ali nije zamena za proveru nepoznate skripte.

---

## 7. Kontrolna lista i završetak oblasti

Pre nego što smatraš izveštaj završenim, proveri:

1. **Opseg:** da li tražimo Austin, sve prodavnice ili samo druge prodavnice?
2. **Period:** da li je ograničena i godina, i da li su granice meseca ispravne?
3. **Značenje kolona:** da li brojimo upisane datume slanja ili određeni status?
4. **`NULL`:** šta se dešava ako prodavnica, datum slanja ili protumačen dan nedostaje?
5. **Redosled:** da li isti datumi imaju dodatni kriterijum poput `order_id`?
6. **Doslednost:** da li se broj detaljnih redova poklapa sa `COUNT(*)` za isti filter?
7. **Prazan rezultat:** razlikujemo li „nema redova“ od pogrešnog filtera?

Ovde završavamo oblast **Querying data**: povezali smo izbor kolona, filtriranje, `NULL`, sortiranje, `CASE`, funkcije i agregate u jednu celinu.

---

## 8. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [09_PROJECT_1_the_october_store_report.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pokreni sva tri izveštaja, pa prilagodi period i prodavnicu prema Denver zadatku. Proveri opseg drugog upita i uporedi broj i datume sa SQL rezultatima.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

---

### Ista tri izveštaja u SQLAlchemy-ju

U Python promptu:

```python
from sqlalchemy import case, func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order

october = (Order.order_date >= "2026-10-01", Order.order_date < "2026-11-01")
problem_statuses = ("Cancelled", "Returned")
weekday = case(
    {
        "0": "Sun", "1": "Mon", "2": "Tue", "3": "Wed",
        "4": "Thu", "5": "Fri", "6": "Sat",
    },
    value=func.strftime("%w", Order.order_date),
    else_="Unknown",
).label("day")
flag = case(
    (Order.status.in_(problem_statuses), "CHECK"),
    else_="",
).label("flag")

detail = (
    select(Order.order_id, Order.order_date, weekday, Order.status, flag)
    .where(Order.store_id == 1, *october)
    .order_by(Order.order_date, Order.order_id)
)
problems = (
    select(Order.order_id, Order.order_date, Order.store_id, Order.status)
    .where(Order.store_id.is_not(None), *october, Order.status.in_(problem_statuses))
    .order_by(Order.store_id, Order.order_date, Order.order_id)
)
summary = (
    select(
        func.count().label("october_orders"),
        func.count(Order.shipped_date).label("with_shipped_date"),
        func.min(Order.order_date).label("first_order"),
        func.max(Order.order_date).label("last_order"),
    )
    .select_from(Order)
    .where(Order.store_id == 1, *october)
)

with SessionLocal() as session:
    detail_rows = session.execute(detail).all()
    problem_rows = session.execute(problems).all()
    summary_row = session.execute(summary).one()
    print("Austin:", len(detail_rows))
    print("Sve prodavnice, problemi:", len(problem_rows))
    print("Sažetak:", summary_row)
```

U početnoj kopiji očekujemo `12`, `7` i `(12, 11, '2026-10-01', '2026-10-30')`. Za samo druge prodavnice dodaj uslov `Order.store_id != 1` u upit `problems`.

`case(...)` gradi SQL `CASE`, `func.strftime(...)` i agregatne funkcije izvršava SQLite, a `.in_(...)` gradi `IN`. `*october` prosleđuje oba Python izraza kao zasebna uslova u `.where(...)`, koji ih povezuje sa `AND`.

`Order.order_date` i `Order.shipped_date` u modelu predstavljaju tekstualne vrednosti postojeće baze; SQLAlchemy ne pretvara automatski kursni izveštaj u vremensku zonu korisnika i ne menja značenje `COUNT(shipped_date)`. Za Denver treba promeniti prodavnicu i obe granice perioda, kao i opseg drugog upita prema zadatku.

Kada završiš, izađi iz Python prompta sa `exit()`.

---
