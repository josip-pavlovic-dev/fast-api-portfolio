# 08 — Datumi i vreme u SQLite-u

## Cilj lekcije

Online tim želi da sazna koliko u proseku traje slanje porudžbine i koliko je porudžbina primljeno u martu 2026. godine. U ovoj lekciji učimo:

- kako SQLite predstavlja datume i vreme;
- `date`, `datetime`, `strftime` i `julianday`;
- modifikatore i razliku između UTC i lokalnog vremena;
- kako bezbedno odrediti granice perioda;
- kako izračunati vreme do slanja i broj porudžbina subotom;
- kako iste upite izraziti pomoću **SQLAlchemy 2.0**.

Lekcija prati [transkript](../transcripts/08_querying_data_UPDATED/08_dates_and_times_in_SQlite_transcript.txt), [kursnu SQL skriptu](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/1 Querying data/12_dates.sql>) i [rešenja vežbi](<../07_course_updates_intro/SQLite_course_lesson_files/4 Exercise answers/exercise_answers.sql>), uz dodatna objašnjenja i proveru.

Prethodna lekcija: [Tekstualne i numeričke funkcije](./07_text_and_number_functions.md). Sledeća lekcija: [Prvi projekat — izveštaj za prodavnicu](./09_PROJECT_1_the_october_store_report.md).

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

Primeri samo čitaju podatke. `-readonly` štiti glavnu bazu te konekcije, ne druge programe ni zasebno priključene baze. Rezultati nad podacima odnose se na proverenu, početnu Brightwater kopiju; mogu se promeniti ako se kopija kasnije namerno izmeni.

---

## 2. Kako SQLite čuva datum i vreme?

SQLite nema posebnu **klasu skladištenja** za datum ili vreme. Vrednosti se obično predstavljaju na jedan od sledećih načina:

| Predstava | Primer                                     | Šta treba znati                                                                           |
| --------- | ------------------------------------------ | ----------------------------------------------------------------------------------------- |
| `TEXT`    | `'2026-03-07'` ili `'2026-03-07 14:30:00'` | Dosledan redosled od godine do sekunde olakšava poređenje i čitanje.                      |
| `REAL`    | Julijanski dan                             | Broj dana, uključujući decimalni deo za vreme.                                            |
| `INTEGER` | Unix timestamp                             | Broj sekundi od Unix epohe; pri pretvaranju je potrebno navesti odgovarajući modifikator. |

Ovo su načini predstavljanja vrednosti, ne tri nove klase skladištenja. Deklarisanje kolone kao `DATE` u SQLite-u samo po sebi ne uvodi posebnu klasu skladištenja niti automatski garantuje ispravan datum.

U Brightwater bazi `orders.order_date` i `orders.shipped_date` su deklarisani kao `TEXT`. Provereni podaci koriste zapis `YYYY-MM-DD`; `shipped_date` može biti `NULL`.

Kada su svi datumi dosledno zapisani kao `YYYY-MM-DD`, tekstualni redosled odgovara kalendarskom. To ne važi automatski za proizvoljne formate, izostavljene vodeće nule ili pomešane vremenske zone.

---

### Rezultat funkcije nije isto što i skladištenje

Funkcija može pročitati tekst i vratiti izračunatu vrednost bez menjanja originala:

| Funkcija         | Primer rezultata        | SQLite rezultat |
| ---------------- | ----------------------- | --------------- |
| `date(...)`      | `'2026-03-07'`          | `TEXT`          |
| `time(...)`      | `'14:30:00'`            | `TEXT`          |
| `datetime(...)`  | `'2026-03-07 14:30:00'` | `TEXT`          |
| `strftime(...)`  | `'2026-03'`             | `TEXT`          |
| `julianday(...)` | broj dana               | `REAL`          |

Ako funkcija ne može da protumači ulaz, može vratiti `NULL`. Ipak, nemoj smatrati sam poziv `date(...)` potpunom validacijom kalendarskog datuma: ponašanje za neke neobične zapise i normalizaciju može zavisiti od verzije SQLite-a.

---

## 3. Trenutni datum i modifikatori

```sql
SELECT
    date('now') AS danas,
    date('now', '-30 days') AS pre_30_dana,
    date('now', 'start of month') AS pocetak_meseca,
    strftime('%Y', 'now') AS ova_godina;
```

`'now'` traži trenutno vreme od SQLite okruženja. Rezultat zavisi od trenutka izvršavanja, pa ne mora biti isti kao u videu. Podrazumevano se trenutni datum i vreme računaju u **UTC-u**, a ne nužno u lokalnoj zoni WSL sistema.

`'-30 days'` i `'start of month'` su **modifikatori**: obrađuju datum koji im prethodi. Primer sa fiksnim datumom omogućava ponovljivu proveru:

```sql
SELECT
    date('2026-11-10') AS datum,
    date('2026-11-10', '-30 days') AS pre_30_dana,
    date('2026-11-10', 'start of month') AS pocetak_meseca;
```

Rezultati su `2026-11-10`, `2026-10-11` i `2026-11-01`. „Pre 30 dana“ nije uvek isto što i „pre jednog kalendarskog meseca“.

Modifikatori se primenjuju redom. Pri pomeranju za mesec dana mogu nastati dvosmislenosti oko 29, 30. i 31. dana. Za određivanje granice sledećeg meseca praktično je najpre preći na prvi dan tekućeg meseca:

```sql
SELECT
    date('2026-01-31', 'start of month', '+1 month') AS sledeci_mesec,
    datetime('2026-03-07 14:30:00', '+2 hours') AS dva_sata_kasnije;
```

Rezultati su `2026-02-01` i `2026-03-07 16:30:00`. Reč je o transformaciji vrednosti u rezultatu, ne o izmeni baze.

---

### UTC i lokalno vreme

```sql
SELECT
    datetime('now') AS trenutno_utc,
    datetime('now', 'localtime') AS lokalno_vreme;
```

`localtime` koristi lokalnu vremensku zonu konfigurisanog okruženja i pretpostavlja da je ulaz UTC. Na prelazu datuma UTC i lokalni datum mogu se razlikovati. Ne pretpostavljaj da WSL, server i korisnik dele istu zonu; za poslovna pravila, istorijske prelaze letnjeg računanja vremena i nazive zona potrebno je pažljivo izabrati obradu u aplikaciji ili odgovarajućem sistemu. SQLite ne pruža potpunu podršku za izbor proizvoljnih IANA zona kroz ove primere.

---

### Unix timestamp

Numerička vrednost se bez odgovarajuće oznake može tumačiti drugačije nego što očekuješ. Za poznate Unix sekunde navedi `'unixepoch'`:

```sql
SELECT datetime(0, 'unixepoch') AS pocetak_unix_epohe;
```

Rezultat je `1970-01-01 00:00:00` u UTC-u. Modifikator `'auto'` nije uvek bezbedna zamena kada unapred znaš format: neki brojevi iz ranog dela 1970. mogu biti protumačeni kao Julijanski dani.

---

## 4. `strftime`: izdvajanje i formatiranje delova datuma

```sql
SELECT
    order_id,
    order_date,
    strftime('%Y-%m', order_date) AS year_month,
    strftime('%w', order_date) AS weekday_num
FROM orders
ORDER BY order_date, order_id
LIMIT 10;
```

Kursni upit nema `ORDER BY`; dodajemo datum i ID da bi prvih deset redova bilo određeno za isto stanje podataka.

| Oznaka | Značenje                  | Primer                     |
| ------ | ------------------------- | -------------------------- |
| `%Y`   | godina                    | `2025`                     |
| `%m`   | mesec sa dve cifre        | `01`                       |
| `%d`   | dan u mesecu sa dve cifre | `01`                       |
| `%w`   | dan u sedmici             | `0` je nedelja, `6` subota |
| `%H`   | sat                       | `14`                       |
| `%M`   | minut, ne mesec           | `30`                       |
| `%S`   | sekunda                   | `00`                       |

Na primer:

```sql
SELECT
    strftime('%Y-%m', '2025-01-01') AS godina_mesec,
    strftime('%w', '2025-01-01') AS dan_sedmice,
    typeof(strftime('%w', '2025-01-01')) AS tip_rezultata;
```

Rezultati su `'2025-01'`, `'3'` i `'text'`: 1. januar 2025. bio je sreda. Važno je da `%w` vraća **tekst**, zato u filteru koristimo `'6'`, ne pretpostavljamo da je rezultat numerički tip.

Podrška za pojedine formatne oznake zavisi od SQLite verzije. Nepodržana oznaka može dovesti do `NULL`; za našu vežbu koristimo ovde navedene, podržane oznake.

---

## 5. Dani od porudžbine do slanja: `julianday`

```sql
SELECT
    order_id,
    order_date,
    shipped_date,
    julianday(shipped_date) - julianday(order_date) AS days_to_ship
FROM orders
WHERE channel = 'Online'
  AND shipped_date IS NOT NULL
ORDER BY order_id
LIMIT 10;
```

`julianday` pretvara protumačen datum/vreme u broj dana. Oduzimanjem dobijamo razliku u danima: prvi izabrani red, porudžbina `10001`, ima datum porudžbine `2025-01-01`, datum slanja `2025-01-03` i razliku `2.0`.

Pošto Brightwater ovde čuva samo datume, ova razlika predstavlja broj **kalendarskih dana između zapisanih datuma**. To nije automatski broj radnih dana, niti dokaz koliko je stvarnih sati proteklo između događaja. Kada su dostupni i vreme i zona, `julianday` može dati razlomak dana; protumači zone i letnje računanje vremena pre zaključka.

Ako je datum nedostajući ili nečitljiv za funkciju, rezultat može biti `NULL`. Čak ni `shipped_date IS NOT NULL` samo po sebi ne dokazuje da je tekst ispravan datum.

---

## 6. Porudžbine iz marta: pogrešan i ispravan filter

Kurs najpre namerno koristi:

```sql
SELECT COUNT(*) AS broj
FROM orders
WHERE order_date LIKE '%-3-%';
```

Rezultat je **0**: u doslednom zapisu `YYYY-MM-DD` mart je `03`, a ne `3`. Ovakav obrazac takođe ne izražava godinu `2026`. To što je rezultat nula ne dokazuje da porudžbina nema; može značiti da filter ne odgovara formatu.

Kursna ispravka:

```sql
SELECT COUNT(*) AS broj
FROM orders
WHERE strftime('%Y-%m', order_date) = '2026-03';
```

Rezultat je **150**. Izraz poredi dobijeni tekst sa godinom i dvocifrenim mesecom.

---

### Opseg za datum bez vremena

Za datume u opisanom Brightwater formatu može i:

```sql
SELECT COUNT(*) AS broj
FROM orders
WHERE order_date BETWEEN '2026-03-01' AND '2026-03-31';
```

`BETWEEN` uključuje obe granice i u početnoj kopiji daje istih **150** redova.

---

### Poluotvoren opseg za ceo mesec

```sql
SELECT COUNT(*) AS broj
FROM orders
WHERE order_date >= '2026-03-01'
  AND order_date < '2026-04-01';
```

I ovaj upit ovde daje **150**. Donja granica je uključena, a prvi dan narednog meseca isključen. Za dosledno zapisane timestampove ovaj obrazac izbegava problem kada gornja granica samo `'2026-03-31'` izostavi vremena tokom poslednjeg dana.

To nije automatsko rešenje za mešane formate, pomeraje vremenskih zona ili različite formate granularnosti. Izaberi granice i format koji odgovaraju podacima i poslovnoj vremenskoj zoni.

---

### Da li je opseg brži?

Filter po samoj koloni **može** omogućiti upotrebu odgovarajućeg indeksa nad `order_date`, dok izraz `strftime(...)` nad kolonom uglavnom ne koristi običan indeks na isti način. Međutim, to nije garancija: važni su postojeći indeksi, upit, podaci i planer; moguć je i odgovarajući indeks nad izrazom.

U proverenoj početnoj kopiji tabela `orders` nema indeks na datumu i oba gornja oblika imaju plan `SCAN orders`. Zato nije tačno bez dodatnih uslova tvrditi da je jedan baš u ovoj bazi brži. Plan možeš pregledati bez izmena:

```sql
EXPLAIN QUERY PLAN
SELECT COUNT(*)
FROM orders
WHERE order_date >= '2026-03-01'
  AND order_date < '2026-04-01';
```

Nemoj stvarati indeks na postojećoj bazi samo radi ovog primera.

---

## 7. Vežbe iz kursa

> Napomena: Vežbe se odnose na početnu kopiju baze Brightwater. Rezultati se mogu razlikovati u zavisnosti od verzije baze i podataka.
>
> Preporuka: Pre pokretanja vežbi proveri `.tables` i `.schema orders` kako bi se upoznao sa strukturom tabele i tipovima kolona.
> Napomena: Vežbe se odnose na početnu kopiju baze Brightwater. Rezultati se mogu razlikovati u zavisnosti od verzije baze i podataka.
>
> Preporuka: Pre pokretanja vežbi proveri `.tables` i `.schema orders` kako bi se upoznao sa strukturom tabele i tipovima kolona.
>
> Savet: Za datume i vremena koristi dosledan format i vodi računa o potencijalnim `NULL` vrednostima u kolonama koje uključuješ u izračunavanja.
>
> Cilj vežbi je da se upoznaš sa radom sa datumima i vremenskim opsezima u SQLite-u, kao i sa funkcijama `julianday` i `strftime`.

---

### 7.1. Prosečno vreme do slanja online porudžbine

```sql
SELECT
    COUNT(*) AS porudzbina_sa_datumom_slanja,
    COUNT(julianday(shipped_date) - julianday(order_date)) AS izracunatih_razlika,
    ROUND(AVG(julianday(shipped_date) - julianday(order_date)), 1) AS avg_days_to_ship
FROM orders
WHERE channel = 'Online'
  AND shipped_date IS NOT NULL;
```

Rezultat je **1264**, **1264**, **2.7**. Pored proseka iz kursnog rešenja prikazujemo i broj redova i broj izračunatih nenull razlika. `AVG` zanemaruje `NULL`; ako funkcija ne može da protumači neki datum, razlika može biti `NULL` i preskočena, pa ta dva broja ne moraju uvek biti jednaka.

U početnoj kopiji ima ukupno 1360 online porudžbina; 96 nema `shipped_date` i nisu uključene u ovaj prosek. Prosek se zato odnosi na porudžbine sa izračunatom razlikom, ne na sve online porudžbine. Ako nema nijedne nenull razlike, `AVG` vraća `NULL`, ne nulu.

---

### 7.2. Koliko je porudžbina napravljeno subotom?

```sql
SELECT COUNT(*) AS saturday_orders
FROM orders
WHERE strftime('%w', order_date) = '6';
```

U početnoj kopiji rezultat je **496**. Ovo je broj subotnjih porudžbina u **celoj tabeli**, za sve kanale i sve dostupne datume, a ne samo za mart 2026. Za drugi obuhvat dodaj odgovarajući filter.

---

## 8. Provera razumevanja

1. **Da li SQLite ima zasebnu klasu skladištenja `DATE`?** Ne. Datum se može predstaviti tekstom, realnim ili celobrojnim brojem.

2. **Zašto se `YYYY-MM-DD` u ovoj bazi može porediti kao tekst?** Zapis je dosledan, od najveće vremenske jedinice ka najmanjoj, uz vodeće nule.

3. **Koja je razlika između `%m` i `%M`?** `%m` je mesec, a `%M` minut.
4. **Zašto upit sa `'%-3-%'` ne nalazi mart?** Mesec je zapisan kao `03`; obrazac takođe ne određuje godinu.
5. **Da li `julianday` automatski računa radne dane?** Ne; razlika predstavlja protekle dane prema protumačenim vrednostima.
6. **Zašto je `< '2026-04-01'` koristan kao gornja granica?** Omogućava poluotvoren opseg za ceo mart kada je format podataka odgovarajući.

7. **Da li je opseg automatski brži od `strftime` filtera?** Ne nužno; proveri indekse i plan upita.
8. **Da li je `date('now')` uvek današnji datum korisnika?** Ne; podrazumevano je zasnovan na UTC-u, koji se može razlikovati od korisnikove zone.

**Za samostalnu vežbu prebroj subotnje porudžbine samo u martu 2026. i uporedi broj svih online porudžbina sa brojem onih kojima nedostaje datum slanja.**

---

## 9. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [08_dates_and_times_in_SQlite.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Prikaži porudžbine sa datumom slanja i izračunaj proteklo vreme pomoću `julianday()`. Proveri šta se dešava ako datum slanja nedostaje.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only. Iz korena repozitorijuma u Bash terminalu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

---

### Mesec i subota

U Python promptu:

```python
from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order

march = select(func.count()).select_from(Order).where(
    Order.order_date >= "2026-03-01",
    Order.order_date < "2026-04-01",
)
saturdays = select(func.count()).select_from(Order).where(
    func.strftime("%w", Order.order_date) == "6"
)

with SessionLocal() as session:
    print("Mart 2026:", session.scalar(march))
    print("Sve subote:", session.scalar(saturdays))
```

U početnoj kopiji rezultati su `150` i `496`. Više uslova u `.where(...)` povezuje se sa `AND`; `func.strftime(...)` gradi SQL poziv SQLite funkcije. Vrednost `"6"` je tekst jer `strftime` vraća tekst.

---

### Prosečno vreme do slanja

U istom Python promptu:

```python
days_to_ship = func.julianday(Order.shipped_date) - func.julianday(Order.order_date)
shipping_query = (
    select(
        func.count().label("sa_datumom_slanja"),
        func.count(days_to_ship).label("izracunatih_razlika"),
        func.round(func.avg(days_to_ship), 1).label("prosecno_dana"),
    )
    .select_from(Order)
    .where(Order.channel == "Online", Order.shipped_date.is_not(None))
)

with SessionLocal() as session:
    print(session.execute(shipping_query).one())
```

Očekivano je `(1264, 1264, 2.7)`. `.is_not(None)` gradi SQL `IS NOT NULL`; `None` u rezultatu bi predstavljao SQL `NULL`.

U postojećem modelu `Order.order_date` je `Mapped[str]`, a `Order.shipped_date` je `Mapped[str | None]`, jer odgovaraju tekstualnim kolonama postojeće baze. SQLAlchemy gradi SQL, ali SQLite i dalje određuje ponašanje funkcija, modifikatora i datuma. Drugi DBMS može zahtevati drugačije funkcije ili tipove; model i konekcija ne popravljaju automatski mešane formate ili vremenske zone.

Kada završiš, izađi iz Python prompta sa `exit()`.

---
