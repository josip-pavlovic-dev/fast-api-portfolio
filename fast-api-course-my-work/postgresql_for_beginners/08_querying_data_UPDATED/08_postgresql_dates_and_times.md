# 08 — Datumi i vreme u PostgreSQL-u

## Cilj lekcije

Online tim želi da zna koliko kalendarskih dana obično prođe od poručivanja do slanja, koliko je porudžbina napravljeno u martu 2026. i koliko ih je napravljeno subotom. Ova lekcija pokazuje kako PostgreSQL čuva datume i vremenske oznake pomoću posebnih tipova, kako iz njih izdvaja delove i računa razlike, i zašto vremenska zona mora biti deo poslovnog pravila kada podaci predstavljaju stvarne trenutke.

Ovo je PostgreSQL par SQLite [lekcije 08](../../sqlite_for_beginners/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md). Važna razlika je u tome što SQLite u ovoj Brightwater kopiji datume čuva kao tekst `YYYY-MM-DD` i koristi funkcije kao `strftime()` i `julianday()`, dok PostgreSQL kolone `orders.order_date` i `orders.shipped_date` imaju tip `date`. Zato je u PostgreSQL-u oduzimanje dva datuma direktno i vraća ceo broj dana.

Prethodna lekcija: [Tekstualne i numeričke funkcije](./07_postgresql_text_and_number_functions.md). Sledeće u planu SQLite oblasti: [projekat — izveštaj za prodavnicu](../../sqlite_for_beginners/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md); PostgreSQL projekat obrađivaće se zasebno.

## 1. Povezivanje sa pravom bazom

Primeri su samo za čitanje i ciljaju bazu `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Iz korena repozitorijuma poveži se ovako:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Pre izvršavanja potvrdi bazu, port i vremensku zonu sesije:

```sql
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    current_setting('TimeZone') AS session_timezone,
    version();
```

SQL skripta je podeljena komentarima `-- @block`; u SQLTools-u koristi **Run Selected Query**, a iz `psql`-a možeš učitati datoteku pomoću `\i`. Poseban CLI fajl nije potreban jer lekcija ne uvodi nove `psql` meta-komande ni administrativne programe. Postavka read-only važi za SQLAlchemy `SessionLocal`, dok skripta sadrži samo `SELECT` i `EXPLAIN`.

## 2. Datumi i vreme imaju PostgreSQL tipove

SQLite nema posebnu klasu skladištenja za datume i vreme. Uobičajeno ih predstavlja kao `TEXT`, Unix vreme u `INTEGER` obliku ili Julijanski dan u `REAL` obliku, a zatim ih obrađuje ugrađenim funkcijama. PostgreSQL umesto toga ima namensku porodicu tipova; tip određuje koje se operacije mogu raditi i kako baza tumači vrednost.

| PostgreSQL tip | Šta predstavlja | Primer |
| --- | --- | --- |
| `date` | Kalendarski datum bez sata i vremenske zone. | `DATE '2026-03-07'` |
| `time` ili `time without time zone` | Vreme na satu, bez datuma i bez zone; samo po sebi ne određuje jedinstven trenutak. | `TIME '14:30:00'` |
| `timestamp` ili `timestamp without time zone` | Datum i vreme na satu, ali bez informacije o zoni i bez jednoznačnog UTC trenutka. | `TIMESTAMP '2026-03-07 14:30:00'` |
| `timestamptz` ili `timestamp with time zone` | Jedinstven trenutak; PostgreSQL ga interno normalizuje, a prikazuje u zoni sesije. | `TIMESTAMPTZ '2026-03-07 14:30:00-05'` |
| `interval` | Količinu vremena, predstavljenu poljima kao što su meseci, dani i sati. | `INTERVAL '2 days 3 hours'` |

`timestamptz` je skraćeni naziv za `timestamp with time zone`, ali ne znači da PostgreSQL uz svaki red sačuva ime zone ili originalni UTC pomeraj. Ulazno vreme sa pomerajem konvertuje se u trenutak, a pri prikazu se taj trenutak pretvara u podešenu zonu sesije. Ako je važno sačuvati koju je zonu korisnik uneo, sačuvaj je odvojeno od trenutka.

`timestamp without time zone` predstavlja lokalno vreme na satu, ne UTC vreme. Ako u takvu vrednost uneseš tekst koji sadrži `-05`, PostgreSQL taj pomeraj ignoriše. Zato za događaj koji mora označavati isti trenutak širom sveta koristi `timestamptz` i eksplicitno zonirano ulazno vreme; za datum poslovnog događaja koji nema sat, kao datum porudžbine u ovoj bazi, koristi `date`.

U stvarnoj Brightwater PostgreSQL šemi `orders.order_date` je `date NOT NULL`, a `orders.shipped_date` je `date` koji može biti `NULL`. I druge kolone kao `customers.joined_on`, `employees.hire_date` i `stores.opened_on` su `date`. Podaci ovde ne sadrže vreme slanja ni vremensku zonu, pa iz njih možemo izračunati samo kalendarske dane između datuma, ne broj proteklih sati.

Za ponovljive primere koristi eksplicitne ISO datumske literale:

```sql
SELECT
    DATE '2026-03-07' AS order_day,
    TIME '14:30:00' AS local_clock_time,
    TIMESTAMP '2026-03-07 14:30:00' AS local_datetime,
    TIMESTAMPTZ '2026-03-07 14:30:00-05' AS zoned_instant;
```

Oznake `DATE`, `TIME`, `TIMESTAMP` i `TIMESTAMPTZ` određuju tip izraza, umesto da se oslanjaju na nagađanje o tekstu. PostgreSQL odbacuje nemoguć datum kao što je 30. februar, dok tekstualna kolona u SQLite-u može sadržati bilo koji string; sama činjenica da string liči na datum ne garantuje da je ispravan kalendarski datum.

## 3. Trenutni datum, trenutak i vremenska zona sesije

`CURRENT_DATE` vraća datum u vremenskoj zoni trenutne sesije. `CURRENT_TIMESTAMP` i `now()` vraćaju `timestamptz` trenutak početka tekuće transakcije; `statement_timestamp()` označava početak tekuće SQL naredbe, a `clock_timestamp()` čita stvarni sat i može se promeniti i unutar jedne naredbe. Uobičajeni rezultat za ove funkcije zavisi od trenutka pokretanja.

```sql
SELECT
    current_date AS session_date,
    current_timestamp AS transaction_started_at,
    statement_timestamp() AS statement_started_at,
    clock_timestamp() AS wall_clock_now,
    current_setting('TimeZone') AS session_timezone;
```

`CURRENT_DATE` ostaje stabilan tokom iste transakcije, a njegovo kalendarsko značenje određuje `TimeZone` sesije. Zato serverov datum nije automatski datum u lokalnoj zoni svakog korisnika. U SQLite-u `date('now')` se podrazumevano računa u UTC-u; PostgreSQL `CURRENT_DATE` računa se u zoni sesije. Kad poslovni dan zavisi od konkretne prodavnice ili korisnika, definiši tu vremensku zonu izričito umesto da pretpostaviš da su svi sistemi podešeni jednako.

## 4. Izdvajanje delova datuma i njihovo formatiranje

`EXTRACT(polje FROM vrednost)` izdvaja numerički deo datuma ili vremena, na primer godinu, mesec, dan ili dan u sedmici. PostgreSQL vraća tip `numeric` za `EXTRACT`; time se razlikuje od SQLite `strftime()`, koji u ovim primerima vraća tekst. `EXTRACT` je pogodan za izračunavanje i grupisanje po numeričkim delovima, ali rezultat sam po sebi nije formatirani datum.

```sql
SELECT
    order_date,
    EXTRACT(YEAR FROM order_date) AS order_year,
    EXTRACT(MONTH FROM order_date) AS order_month,
    EXTRACT(DOW FROM order_date) AS dow,
    EXTRACT(ISODOW FROM order_date) AS isodow
FROM public.orders
ORDER BY order_date, order_id
LIMIT 5;
```

`DOW` koristi nedelju kao `0`, ponedeljak kao `1` i subotu kao `6`, pa se poklapa sa SQLite `strftime('%w', ...)`. `ISODOW` prati ISO numerisanje: ponedeljak je `1`, a nedelja `7`; subota je i dalje `6`. Izaberi jedan sistem numerisanja i dosledno ga koristi, jer je nedelja jedini dan čiji se broj razlikuje između ova dva polja.

`EXTRACT(WEEK FROM datum)` koristi ISO nedelje, koje počinju ponedeljkom. Oko Nove godine ISO godina može biti različita od kalendarske godine: na primer, 1. januar može pripadati poslednjoj ISO nedelji prethodne godine. Ako prikazuješ ISO nedelju, upari je sa `EXTRACT(ISOYEAR FROM datum)`, a ne sa običnim `YEAR`.

`DATE_TRUNC(polje, vrednost)` spušta datum ili vremensku oznaku na početak izabranog perioda, što je korisno pri grupisanju po mesecu. Funkcija vraća vremensku vrednost, ne tekst. Kada je ulaz `timestamptz`, početak perioda zavisi od vremenske zone sesije, osim ako se navede posebna zona. Za Brightwater `date` eksplicitno ga pretvori u `timestamp without time zone`, a zatim nazad u `date`, kako bi kalendarski početak meseca bio nezavisan od zone:

```sql
SELECT
    order_date,
    date_trunc('month', order_date::timestamp)::date AS month_start_date
FROM public.orders
ORDER BY order_date, order_id
LIMIT 5;
```

`order_date::timestamp` je PostgreSQL skraćenica za `CAST(order_date AS timestamp without time zone)`. U PostgreSQL 19 poziv `date_trunc('month', DATE '2026-03-15')` bez eksplicitnog cast-a u ovom okruženju razrešava se u `timestamp with time zone`; zato je cast važan ako želiš striktno kalendarski rezultat bez uticaja vremenske zone.

`TO_CHAR(vrednost, obrazac)` pravi tekstualni prikaz. Na primer, `TO_CHAR(order_date, 'YYYY-MM')` vraća string kao `'2026-03'`; ne vraća `date`. Ime meseca u formatnom izlazu može zavisiti od lokalnog podešavanja jezika, zato numerički `YYYY-MM` prikladniji je za stabilan ključ izveštaja nego lokalizovan naziv meseca.

| SQLite izraz | PostgreSQL izraz | Tip rezultata i namena |
| --- | --- | --- |
| `strftime('%Y', order_date)` | `EXTRACT(YEAR FROM order_date)` | Numerička godina za računanje ili poređenje. |
| `strftime('%w', order_date)` | `EXTRACT(DOW FROM order_date)` | Numerički dan u sedmici po SQLite/DOW numerisanju. |
| `strftime('%Y-%m', order_date)` | `TO_CHAR(order_date, 'YYYY-MM')` | Tekstualna oznaka perioda za prikaz. |
| grupisanje po mesecu pomoću teksta | `DATE_TRUNC('month', order_date::timestamp)::date` | Vrednost tipa `date` koja predstavlja početak meseca. |

## 5. Filtriranje celog meseca bez propuštanja redova

Za mart 2026. koristi donju granicu koja je uključiva i gornju granicu koja je isključiva:

```sql
SELECT COUNT(*) AS march_orders
FROM public.orders
WHERE order_date >= DATE '2026-03-01'
  AND order_date < DATE '2026-04-01';
```

U početnoj Brightwater kopiji rezultat je `150`. Ovaj poluotvoreni opseg uključuje 1. mart, a isključuje 1. april i sve nakon njega. Pošto je `order_date` tipa `date`, mogao bi da napišeš i `BETWEEN DATE '2026-03-01' AND DATE '2026-03-31'`; `BETWEEN` uključuje obe granice. Poluotvoreni obrazac je lakše preneti na kolone tipa `timestamp`, gde granica `'2026-03-31'` znači ponoć na početku 31. marta, ne ceo taj dan.

Za vremensku oznaku bez zone možeš koristiti iste poluotvorene granice i tipizovane vremenske vrednosti:

```sql
WHERE event_time >= TIMESTAMP '2026-03-01 00:00:00'
  AND event_time < TIMESTAMP '2026-04-01 00:00:00'
```

Ako je kolona `timestamptz` i mesec se definiše prema poslovnoj zoni, prvo pretvori lokalne ponoći te zone u trenutke, pa ih poredi sa kolonom:

```sql
WHERE event_at >= (
        TIMESTAMP '2026-03-01 00:00:00'
        AT TIME ZONE 'America/New_York'
    )
  AND event_at < (
        TIMESTAMP '2026-04-01 00:00:00'
        AT TIME ZONE 'America/New_York'
    )
```

Ovo je važno kad period obuhvata prelaz na letnje računanje vremena: lokalni mesec ne mora imati isti broj UTC sati kao mesec u drugoj vremenskoj zoni.

Možeš dobiti isti broj tako što izdvajaš godinu i mesec:

```sql
SELECT COUNT(*) AS march_orders
FROM public.orders
WHERE EXTRACT(YEAR FROM order_date) = 2026
  AND EXTRACT(MONTH FROM order_date) = 3;
```

Ovaj izraz jasno prikazuje pravilo, ali izračunava funkcije nad kolonom. Ako postoji običan B-tree indeks nad `order_date`, direktan opseg nad kolonom obično je pogodniji za korišćenje tog indeksa od `EXTRACT` ili `TO_CHAR` nad svakim redom. To nije garancija bržeg plana: planer, selektivnost i stvarni indeksi su bitni. U postojećoj Brightwater šemi nema indeksa na `orders.order_date`, a provereni plan za opseg je zato `Seq Scan`; ni ovaj mali skup ne opravdava tvrdnju da će opseg uvek biti brži. `EXPLAIN` proverava plan bez izvršavanja izmene podataka.

Za grupisanje svih meseci u izveštaju možeš koristiti isti eksplicitno tipizovani početak meseca:

```sql
SELECT
    date_trunc('month', order_date::timestamp)::date AS order_month,
    COUNT(*) AS orders
FROM public.orders
GROUP BY date_trunc('month', order_date::timestamp)::date
ORDER BY order_month;
```

Koristi `DATE_TRUNC` za grupisanje i prikaz perioda, a direktan opseg `>= početak AND < sledeći početak` za selekciju konkretnog perioda; oba izraza imaju svrhu, ali nisu međusobno zamenljiva po tipu rezultata ni potencijalnoj upotrebi indeksa.

## 6. Aritmetika: dani, meseci i intervali

PostgreSQL rezultat aritmetike zavisi od tipova operanada:

| Izraz | Rezultat | Primer |
| --- | --- | --- |
| `date + integer` | `date`, uz dodavanje broja kalendarskih dana. | `DATE '2026-03-07' + 2` daje `2026-03-09`. |
| `date - integer` | `date`, uz oduzimanje broja kalendarskih dana. | `DATE '2026-03-07' - 2` daje `2026-03-05`. |
| `date - date` | `integer`, broj dana između datuma. | `DATE '2026-03-09' - DATE '2026-03-07'` daje `2`. |
| `timestamp - timestamp` | `interval`, razlika između lokalnih vremenskih oznaka. | Može sadržati dane i sate. |
| `timestamptz - timestamptz` | `interval`, proteklo vreme između dva trenutka. | Oduzimanje uzima u obzir UTC trenutke. |
| `date + interval` | `timestamp without time zone`. | Ponoć na izračunatom datumu može biti deo rezultata. |

Za `orders.shipped_date - orders.order_date` PostgreSQL ne mora da parsira tekst niti da poziva `julianday()`: oba operanda su validirani `date` podaci, pa je rezultat celobrojni broj kalendarskih dana. Taj broj nije broj radnih dana i ne govori koliko je sati prošlo unutar dana.

`INTERVAL` može sadržati mesece, dane ili sate, ali mesec nije trajanje fiksnog broja dana. U PostgreSQL-u `DATE '2026-01-31' + INTERVAL '1 month'` daje `2026-02-28 00:00:00`; rezultat je `timestamp without time zone`, jer je datum sabran sa intervalom. Lokalni SQLite 3.45.1 daje `2026-03-03` za `date('2026-01-31', '+1 month')`, što pokazuje zašto ne treba mehanički preneti mesečnu aritmetiku između sistema. Kad poslovno pravilo traži „poslednji dan sledećeg meseca“ ili „isti dan sledećeg meseca“, definiši ponašanje za 29, 30. i 31. dan eksplicitno.

`AGE(datum_kasnije, datum_ranije)` vraća simbolički kalendarski interval u godinama, mesecima i danima. Na primer, razlika između 28. februara i 31. marta 2026. je `31` stvarni kalendarski dan po `date - date`, dok `AGE` vraća `1 mon 3 days`. To nisu iste mere i `AGE` nije zamena za tačan broj dana ili sekundi.

## 7. Koliko dana prođe do slanja?

U SQLite lekciji razlika se računa sa `julianday(shipped_date) - julianday(order_date)`, jer su tamo vrednosti tekst. U PostgreSQL-u su datumi pravi `date` tipovi, pa se razlika računa direktno:

```sql
SELECT
    COUNT(*) AS online_orders,
    COUNT(shipped_date) AS orders_with_ship_date,
    COUNT(*) FILTER (WHERE shipped_date IS NULL) AS orders_without_ship_date,
    COUNT(shipped_date - order_date) AS calculated_day_differences,
    ROUND(AVG(shipped_date - order_date), 1) AS avg_days_to_ship
FROM public.orders
WHERE channel = 'Online';
```

U proveravanoj kopiji rezultat je `1360`, `1264`, `96`, `1264` i `2.7`. `COUNT(shipped_date)` broji samo nenull datume, a `AVG` preskače `NULL`; ovde `order_date` je obavezan, pa je izračunata razlika za svaku porudžbinu koja ima datum slanja. `AVG(integer)` u PostgreSQL-u vraća `numeric`, tako da je `ROUND(..., 1)` decimalno zaokruživanje prosečnog broja dana. Ako bi ulaz ostao neispravan tekst, kao u SQLite-u, datumsku funkciju bi prvo trebalo parsirati, a nepretumačivi tekst bi mogao biti razlog za `NULL`.

Prosek `2.7` opisuje redove sa datumom slanja; 96 online porudžbina bez datuma slanja nije deo tog proseka. Ako nema nijedne porudžbine sa datumom slanja, `AVG` vraća `NULL`, ne nulu. To je razlika između „nema izmerenih vrednosti“ i „izmerena vrednost je nula dana“.

## 8. Dan u sedmici i martovski podskup

Za subote PostgreSQL polje `DOW` koristi broj `6`, kao i SQLite `%w`; `ISODOW` takođe koristi `6` za subotu, ali druge dane numeriše po ISO redosledu:

```sql
SELECT
    COUNT(*) FILTER (WHERE EXTRACT(DOW FROM order_date) = 6) AS saturday_dow,
    COUNT(*) FILTER (WHERE EXTRACT(ISODOW FROM order_date) = 6) AS saturday_isodow
FROM public.orders;
```

Obe kolone daju `496` u početnoj kopiji. Za broj subota samo u martu prvo primeni poluotvoreni datumski opseg, pa zatim dan u sedmici:

```sql
SELECT COUNT(*) AS march_saturday_orders
FROM public.orders
WHERE order_date >= DATE '2026-03-01'
  AND order_date < DATE '2026-04-01'
  AND EXTRACT(ISODOW FROM order_date) = 6;
```

U martu 2026. rezultat je `21`. Filter dana u sedmici sam po sebi obuhvata sve datume u tabeli; da bi pitanje „subote u martu 2026.“ bilo precizno, potrebna su oba uslova.

## 9. Vremenske zone i prelazak na letnje računanje vremena

**Vremenska zona** je skup pravila koji za određeni region mapira lokalno vreme na UTC pomeraj, uključujući istorijske promene i letnje računanje vremena. Fiksni pomeraj poput `-05` ne sadrži sva pravila zone `America/New_York`; zona je zato pouzdanija kada se obrađuju lokalni događaji kroz datume kada se pomeraj menja.

`AT TIME ZONE` ima ponašanje koje zavisi od ulaznog tipa. Nad `timestamp without time zone` tumači lokalno vreme kao vreme u navedenoj zoni i vraća `timestamptz`. Nad `timestamptz` prikazuje taj trenutak kao lokalni `timestamp without time zone` u navedenoj zoni:

```sql
SELECT
    TIMESTAMP '2026-03-07 12:00:00'
        AT TIME ZONE 'America/New_York' AS interpreted_in_new_york,
    TIMESTAMPTZ '2026-03-07 12:00:00-05'
        AT TIME ZONE 'America/New_York' AS local_wall_time;
```

Rezultat prve kolone je trenutak koji zavisi od prikazne zone sesije, dok druga kolona daje lokalno vreme `2026-03-07 12:00:00`. Eksplicitno pozovi `AT TIME ZONE` kada želiš rezultat u određenoj zoni; nemoj zaključivati vremensku zonu samo na osnovu formata prikazanog `timestamptz` rezultata.

Dodavanje jednog kalendarskog dana vremenu na satu nije uvek isto što i dodavanje 24 protekla sata. U New Yorku je 8. marta 2026. prelazak na letnje računanje vremena:

```sql
WITH base AS (
    SELECT TIMESTAMP '2026-03-07 12:00:00'
        AT TIME ZONE 'America/New_York' AS instant
)
SELECT
    instant AT TIME ZONE 'America/New_York' AS local_start,
    (instant AT TIME ZONE 'America/New_York') + INTERVAL '1 day'
        AS next_calendar_day_at_same_local_time,
    (instant + INTERVAL '24 hours') AT TIME ZONE 'America/New_York'
        AS local_time_after_24_elapsed_hours
FROM base;
```

Lokalni početak je podne 7. marta; sledeći kalendarski dan u isto vreme na satu je podne 8. marta, ali 24 stvarna sata kasnije lokalni sat pokazuje 13:00. Kalendarsko zakazivanje i merenje trajanja su različiti zadaci: za „sutra u 09:00 po vremenu prodavnice“ koristi lokalnu zonu i kalendarsku aritmetiku, a za „koliko je tačno sekundi proteklo“ oduzmi dva `timestamptz` trenutka i izvuci sekunde iz intervala.

## 10. Uobičajene greške i bezbedan izbor

- Poređenje neformatiranih tekstualnih datuma proizvoljnog formata: koristi PostgreSQL tip `date` ili vremenski tip koji odgovara podatku.
- Slanje vremenske oznake sa pomerajem u `timestamp without time zone`: taj tip ne predstavlja trenutak, a pomeraj može biti ignorisan.
- Pretpostavka da `CURRENT_DATE` znači datum korisnika: rezultat zavisi od vremenske zone sesije i početka transakcije.
- Korišćenje `TO_CHAR` ili `EXTRACT` u filteru za period bez potrebe: direktan poluotvoreni opseg nad datumskom kolonom je jednostavniji i može odgovarati indeksu.
- Korišćenje `BETWEEN` sa datumskim gornjim krajem za kolonu sa vremenom: granica na ponoć ne obuhvata ostatak poslednjeg dana.
- Tumačenje `date - date` kao radnih dana ili sati: rezultat je broj kalendarskih dana.
- Tumačenje `AGE` kao tačnog broja dana: vraća simbolički kalendarski interval.
- Pretpostavka da mesec ili dan uvek znači fiksno trajanje u sekundama: dužina meseca i prelazak vremenske zone mogu promeniti proteklo vreme.
- Prenošenje SQLite `%w`, `julianday` ili modifikatora direktno u PostgreSQL: preoblikuj izraz prema PostgreSQL tipovima i potvrdno uporedi rezultat.

## 11. Šta treba razumeti za ovu temu

Prenosivo i važno je da znaš razliku između kalendarskog datuma, lokalnog vremena na satu i jednoznačnog trenutka; da biraš tip prema značenju podatka; da prepoznaješ `NULL`; i da koristiš granicu uključivanja i isključivanja za precizne periode. Razumi i da oduzimanje datuma daje kalendarske dane, dok oduzimanje vremenskih oznaka može dati interval.

Praktično prepoznaj PostgreSQL specifičnosti `EXTRACT`, `DATE_TRUNC`, `TO_CHAR`, `AT TIME ZONE` i `INTERVAL`, a u SQLite-u `strftime`, `julianday` i tekstualne prikaze. Za ovu lekciju nije potrebno učiti interne memorijske reprezentacije datuma u SQLite-u ili PostgreSQL-u; dovoljno je znati koji tip i funkcija izražavaju poslovno pravilo i proveriti rezultat nad stvarnom bazom.

## 12. Provera razumevanja

1. Koji je tip Brightwater PostgreSQL `orders.order_date`, i da li sadrži zonu ili sat?
2. Zašto `timestamptz` odgovara trenutku događaja bolje nego `timestamp without time zone`?
3. Koja je razlika između `EXTRACT(DOW ...)` i `EXTRACT(ISODOW ...)` za nedelju?
4. Zašto `order_date >= DATE '2026-03-01' AND order_date < DATE '2026-04-01'` koristi poluotvoreni opseg?
5. Šta vraća `date - date`, a šta `timestamp - timestamp`?
6. Zašto `AGE()` nije pouzdana zamena za tačan broj proteklih dana?
7. Zašto `CURRENT_DATE` možda nije isti datum kao kod korisnika u drugoj zoni?
8. Zašto 24 sata posle podne 7. marta u New Yorku može lokalno biti 13:00, a ne 12:00?
9. Zašto se u SQLAlchemy upitu koriste Python `date` objekti umesto stringova za granice?

Samostalno: izračunaj broj nedeljnih online porudžbina u martu 2026, zatim prikaži prosečan i najveći broj dana do slanja. Uslov za mart ograniči poluotvorenim opsegom, a dan u sedmici izaberi pomoću `ISODOW`.

## 13. Veza sa SQLAlchemy 2.0

SQLAlchemy treba da pošalje vrednost odgovarajućeg Python tipa i izgradi SQL koji PostgreSQL izvršava. U Brightwater modelu `Order.order_date` je `Mapped[date]`, a `Order.shipped_date` je `Mapped[date | None]`; to odgovara stvarnim PostgreSQL kolonama `date` i `date NULL`. Zato granice datuma predstavljaju `datetime.date` objekti, a ne tekstualni stringovi.

Izvršivi primer [08_dates_and_times.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/08_dates_and_times.py) gradi datumski opseg, filter za subotu i prosek dana do slanja:

```python
from datetime import date

from sqlalchemy import extract, func, select

from sqlalchemy_postgresql_brightwater.models import Order

march_start = date(2026, 3, 1)
april_start = date(2026, 4, 1)
march_orders = (
    select(func.count())
    .select_from(Order)
    .where(
        Order.order_date >= march_start,
        Order.order_date < april_start,
    )
)
saturdays = (
    select(func.count())
    .select_from(Order)
    .where(extract("isodow", Order.order_date) == 6)
)
days_to_ship = Order.shipped_date - Order.order_date
shipping_average = (
    select(
        func.count(days_to_ship),
        func.round(func.avg(days_to_ship), 1),
    )
    .select_from(Order)
    .where(
        Order.channel == "Online",
        Order.shipped_date.is_not(None),
    )
)
```

`extract("isodow", Order.order_date)` postaje `EXTRACT(ISODOW FROM order_date)`. Python `date` vrednosti vezuju se kao datumski parametri; ORM ne pretvara ih u PostgreSQL tekstualne kolone. Izraz oduzimanja datuma ostaje PostgreSQL `date - date`, a SQLAlchemy `func` pozivi za `avg()` i `round()` pozivaju funkcije servera.

Ako model sadrži stvaran vremenski trenutak, SQLAlchemy tip `DateTime(timezone=True)` mapira se na PostgreSQL `timestamptz`; koristi timezone-aware Python `datetime`, na primer `datetime(2026, 3, 7, 12, 0, tzinfo=ZoneInfo("America/New_York"))`. Nemoj proslediti naive `datetime` kao da njegova vremenska zona može biti zaključena iz vrednosti. Brightwater trenutni model nema nijednu vremensku oznaku sa satom, pa izvršivi primer ograničen je na `date` operacije.

Primeri su read-only i koriste `SessionLocal`; nemoj pokretati `Base.metadata.create_all()` niti bilo koju DDL/DML operaciju nad kursnom bazom. Pokretanje je opisano u [README-u SQLAlchemy Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md).
