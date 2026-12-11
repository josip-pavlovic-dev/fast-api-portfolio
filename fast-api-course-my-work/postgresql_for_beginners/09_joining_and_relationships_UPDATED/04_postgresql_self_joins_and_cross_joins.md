# 04 — `SELF JOIN` i `CROSS JOIN` u PostgreSQL-u

## Cilj lekcije

`SELF JOIN` je obrazac u kome se ista tabela koristi više puta pod različitim aliasima da bi se povezali njeni međusobno povezani redovi, kao zaposleni i njegov rukovodilac. `CROSS JOIN` radi suprotno od uobičajenog uslovnog spajanja: ne traži poklapanje ključeva, već pravi sve kombinacije redova dve grupe. Ova dva obrasca rešavaju različita pitanja, pa je važno pre upita prepoznati da li želiš da pratiš postojeću vezu ili da namerno napraviš mrežu mogućih parova.

Primeri koriste samoreferentne veze Brightwater šeme (`employees.manager_id` i `categories.parent_id`), kao i prodavnice i prodajne kanale. Podaci se čitaju iz baze `brightwater_postgresql_practice` na portu `5433`; vežbe ne menjaju šemu ni redove.

Prethodna lekcija: [`LEFT`, `RIGHT` i `FULL OUTER JOIN`](./03_postgresql_left_right_and_full_outer_join.md). Ova tema prati [SQLite lekciju 04](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md). Sledeća tema u PostgreSQL planu su agregatne funkcije ([plan oblasti 09](./README.md#plan-lekcija)), u paru sa [SQLite lekcijom 05](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md).

## Priprema i pokretanje

SQL skripta sadrži samo `SELECT` upite i može se pokretati blok po blok pomoću **Run Selected Query**. Iz korena repozitorijuma može se pokrenuti i preko `psql`-a:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/04_postgresql_self_joins_and_cross_joins.sql
```

Navedi port `5433`; port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Zaseban CLI `.txt` fajl nije potreban jer lekcija ne uvodi posebne `psql` meta-komande; koristi postojeći SQL editor ili standardni `psql` poziv.

## 1. `SELF JOIN`: ista tabela, različite uloge

U Brightwater tabeli `employees`, `manager_id` je strani ključ ka `employees.employee_id`. Svaki red zaposlenog zato može da upućuje na drugi red iz iste tabele. **Self join** nije poseban SQL operator: to je običan `JOIN` u kome istu tabelu navedeš više puta, a svakom njenom pojavljivanju dodeliš poseban alias kako bi upit razlikovao uloge.

```sql
SELECT
    e.employee_id,
    e.first_name AS employee_first_name,
    e.last_name AS employee_last_name,
    e.job_title,
    e.manager_id,
    m.employee_id AS manager_employee_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.manager_id
ORDER BY e.employee_id
LIMIT 15;
```

Alias `e` predstavlja red zaposlenog o kome govorimo, dok `m` predstavlja red njegovog rukovodioca. Uslov `m.employee_id = e.manager_id` znači: pronađi red `m` čiji je identifikator jednak identifikatoru rukovodioca zapisanom u redu `e`. Isti izvor tabele se koristi u dve uloge; `e` i `m` nisu nove tabele niti kopije podataka.

U proveravanoj kopiji tabela ima 41 zaposlenog. Grace Okafor, izvršna direktorka sa `employee_id = 1`, jedina nema rukovodioca, pa joj je `manager_id` `NULL`. `LEFT JOIN` čuva svih 41 red zaposlenog, a kolone aliasa `m` za Grace su `NULL`.

### Zašto je ovde važan `LEFT JOIN`?

Ako promenimo `LEFT JOIN` u `INNER JOIN`, u rezultat ulaze samo zaposleni čiji `manager_id` ima poklapanje sa nekim `employee_id`. Grace nema rukovodioca, pa za nju nema reda `m` i unutrašnji spoj je izostavlja. U proveravanoj kopiji `INNER JOIN` vraća 40 redova.

Izbor spoja prati poslovno pitanje:

- „Prikaži svakog zaposlenog i rukovodioca ako postoji“ — sačuvaj zaposlene pomoću `LEFT JOIN`-a.
- „Prikaži samo zaposlene koji imaju postojeći red rukovodioca“ — koristi `INNER JOIN`.

Za svakog zaposlenog postoji najviše jedan rukovodilac jer se `manager_id` poredi sa primarnim ključem. Jedan rukovodilac može, međutim, imati više direktnih izveštaja, pa se njegov ID i ime ponavljaju u više redova. To nije slučajno dupliranje: svaki rezultatni red i dalje opisuje drugog zaposlenog.

```mermaid
flowchart LR
    E["employees AS e<br/>employee_id = 4<br/>manager_id = 3"] -->|"e.manager_id = m.employee_id"| M["employees AS m<br/>employee_id = 3<br/>Mei Tanaka"]
```

### Ista tehnika za kategorije i roditelje

Tabela `categories` takođe sadrži samoreferentni strani ključ: `parent_id` upućuje na `categories.category_id`. Samospojem možeš prikazati svaku kategoriju i njenog neposrednog roditelja:

```sql
SELECT
    c.category_id,
    c.category_name,
    c.parent_id,
    p.category_name AS parent_category
FROM public.categories AS c
LEFT JOIN public.categories AS p
    ON p.category_id = c.parent_id
ORDER BY c.category_id;
```

U Brightwater kopiji ima 14 kategorija, od kojih je pet vršnih: one nemaju roditelja i imaju `parent_id IS NULL`. `LEFT JOIN` zato čuva i vršne kategorije; za njih je `parent_category` `NULL`.

Ovaj upit prikazuje samo jedan nivo veze, odnosno neposrednog roditelja. Ako želiš da pređeš kroz hijerarhiju proizvoljne dubine — na primer od zaposlenog do njegovog rukovodioca, rukovodioca tog rukovodioca i tako dalje — jedan self join nije dovoljan. Takvo ponavljanje nivoa rešava se rekurzivnim CTE-om, koji se obrađuje kasnije u oblasti 09. Samoreferentni strani ključ takođe ne sprečava automatski ciklične veze ako dodatna ograničenja ili poslovna pravila to ne zabranjuju.

### Alias tabele i alias rezultujuće kolone

`employees AS e` i `employees AS m` su aliasi tabele: privremena imena koja razlikuju dve reference na isti izvor. `AS manager_first_name` je alias izlazne kolone koji će se pojaviti u rezultatu. Alias tabele važi samo u tom upitu i ne menja šemu.

Uslov spajanja zasnivaj na ključevima, ne na imenima ljudi ili kategorija. Imena se mogu ponavljati ili menjati; identifikator povezuje konkretne redove. Jasni aliasi rezultujućih kolona takođe sprečavaju dva istoimena izlazna polja, kao što su `first_name` zaposlenog i `first_name` rukovodioca.

## 2. `CROSS JOIN`: svaka kombinacija sa svakom

`CROSS JOIN` pravi **Dekartov proizvod**: svaki red leve grupe kombinuje se sa svakim redom desne grupe. Nema uslova `ON`, zato što se ne traži poklapanje ključeva. Ako leva grupa ima `m` redova, a desna `n`, rezultat ima `m × n` redova; ako je jedna grupa prazna, rezultat ima nula redova.

```sql
SELECT
    s.store_name,
    c.channel
FROM public.stores AS s
CROSS JOIN (
    SELECT DISTINCT o.channel
    FROM public.orders AS o
) AS c
ORDER BY s.store_name, c.channel;
```

U proveravanoj kopiji postoji šest prodavnica i tri različita kanala (`Online`, `Phone`, `Store`), pa ovaj upit pravi `6 × 3 = 18` mogućih parova:

```mermaid
flowchart LR
    S["6 prodavnica"] --> X["CROSS JOIN<br/>svaki red sa svakim"]
    C["3 različita kanala"] --> X
    X --> G["18 mogućih parova<br/>prodavnica × kanal"]
```

Ovih 18 redova čine matricu za planiranje ili polaznu tačku izveštaja; nisu dokaz da je svaka prodavnica ostvarila prodaju preko svakog kanala. `CROSS JOIN` proizvodi kombinacije koje upit zatraži, ne proverava da li ih poslovni podaci potvrđuju.

### Zašto je ovde potreban `DISTINCT`?

Podupit `SELECT DISTINCT channel FROM orders` pravi po jedan red za svaki različit kanal. U Brightwater tabeli `orders` ima 3413 porudžbina, a ne tri. Kada bismo prodavnice ukrstili sa svim redovima porudžbina, rezultat bi imao `6 × 3413 = 20 478` redova, a svaki kanal bi se ponavljao za veliki broj porudžbina. `DISTINCT` priprema odgovarajuću desnu grupu za mrežu mogućih vrednosti kanala.

`DISTINCT` treba da primeniš na ulazne redove pre ukrštanja samo kada poslovno pitanje zaista traži jedinstvene vrednosti. Dodavanje `DISTINCT` naslepo na kraju ne popravlja pogrešno definisanu kombinaciju i može sakriti razlike koje su važne.

### Sačuvaj i kombinacije koje nemaju porudžbine

Mreža prodavnica i kanala može biti polazna tabela za izveštaj koji želi red za svaku kombinaciju — čak i kada ta kombinacija nema nijednu porudžbinu:

```sql
WITH channels AS (
    SELECT DISTINCT o.channel
    FROM public.orders AS o
),
store_channel_grid AS (
    SELECT
        s.store_id,
        s.store_name,
        c.channel
    FROM public.stores AS s
    CROSS JOIN channels AS c
)
SELECT
    g.store_name,
    g.channel,
    COUNT(o.order_id) AS order_count,
    COUNT(*) AS joined_rows
FROM store_channel_grid AS g
LEFT JOIN public.orders AS o
    ON o.store_id = g.store_id
   AND o.channel = g.channel
GROUP BY g.store_id, g.store_name, g.channel
ORDER BY g.store_name, g.channel;
```

Prvi CTE (`channels`) izdvoji tri kanala, a drugi (`store_channel_grid`) napravi 18 kombinacija. Završni `LEFT JOIN` pokušava da nađe stvarne porudžbine koje odgovaraju i prodavnici i kanalu, a čuva i kombinacije bez poklapanja. Uslov `ON` sadrži oba dela veze jer porudžbina pripada konkretnoj prodavnici i konkretnom kanalu.

Ovde je `COUNT(o.order_id)` važan: kada kombinacija nema porudžbinu, red mreže ostaje, ali `o.order_id` je `NULL`, pa `COUNT(o.order_id)` daje nulu. `COUNT(*)` broji i taj sačuvani red mreže i daje jedan za kombinaciju bez porudžbine. Razlika između broja svih rezultujućih redova i broja stvarno poklopljenih porudžbina zavisi od toga koju kolonu brojiš.

U ovoj kopiji svih 1360 `Online` i 170 `Phone` porudžbina imaju `store_id IS NULL`; zato se ne pripisuju nijednoj konkretnoj prodavnici i svih 12 takvih kombinacija mreže imaju `order_count = 0`. Ukupno 1883 porudžbine kanala `Store` imaju prodavnicu i raspoređuju se u preostalih šest kombinacija. Nule ne znače da nema online ili telefonskih porudžbina — znače da upit ne može da ih poveže sa određenom prodavnicom preko `store_id`.

`GROUP BY` i agregatne funkcije ovde su kratka primena za prikaz mreže; detaljno se obrađuju u narednim lekcijama oblasti 09. Uvek proveri šta jedan ulazni red predstavlja pre nego što izabereš `COUNT(*)` ili `COUNT(neki_ključ)`.

## 3. Proceni veličinu CROSS JOIN rezultata

Broj redova CROSS JOIN-a može brzo da poraste:

| Leva grupa   | Desna grupa        | Procenjeni broj parova |
| ------------ | ------------------ | ---------------------: |
| 6 prodavnica | 3 različita kanala |                     18 |
| 100 kupaca   | 3000 porudžbina    |                300 000 |
| 5000 redova  | 3000 redova        |             15 000 000 |

Pre izvršavanja proveri veličine obe grupe i zapitaj se da li zaista želiš sve njihove parove. Ako si očekivao samo povezane redove, proveri da li nedostaje uslov i koristi `INNER JOIN ... ON` ili odgovarajući spoljni spoj umesto `CROSS JOIN`-a.

PostgreSQL zahteva eksplicitan uslov `ON` ili `USING` za običan `JOIN`; nameran Dekartov proizvod zato napiši kao `CROSS JOIN`. Eksplicitni oblik jasnije pokazuje da je izostanak uslova nameran, a ne slučajna greška u povezivanju.

## 4. Česte greške i rubni slučajevi

- **Zaboravljen alias u self join-u:** dodeli različito ime svakoj ulozi, na primer `e` za zaposlenog i `m` za rukovodioca.
- **Pogrešan smer samoreferentne veze:** `m.employee_id = e.manager_id` traži rukovodioca za zaposlenog; promena uloga odgovarala bi drugom pitanju.
- **`INNER JOIN` kada moraš sačuvati red bez roditelja:** CEO ili vršna kategorija nema roditelja, pa je `LEFT JOIN` potreban ako mora ostati u rezultatu.
- **Pretpostavka da self join prikazuje celu hijerarhiju:** jedan self join prikazuje samo neposredno povezani red; za neograničen broj nivoa koristi rekurzivni CTE.
- **Ponovljeni rukovodilac proglašen duplikatom:** više zaposlenih može imati istog rukovodioca; po jedan red za svakog zaposlenog je očekivan rezultat.
- **CROSS JOIN bez procene veličine:** rezultat ima broj redova jednak proizvodu veličina obe grupe i može biti mnogo veći od izvornih tabela.
- **Mreža ukrštena sa svim porudžbinama:** ako su potrebni samo kanali, prvo izdvoji `DISTINCT channel`; u suprotnom kanal se ponavlja za svaki red porudžbine.
- **Mogući par protumačen kao stvarna veza:** kombinacija prodavnica/kanal nastala CROSS JOIN-om nije dokaz o prodaji u tom paru.
- **Pogrešna kolona prosleđena u `COUNT`:** posle `LEFT JOIN`-a `COUNT(*)` broji i sačuvani red mreže bez poklapanja, dok `COUNT(o.order_id)` broji samo poklopljene porudžbine.
- **Očekivanje garantovanog redosleda:** dodaj `ORDER BY` nad kolonama koje definišu željeni raspored.

## Sažetak

- `SELF JOIN` je obrazac: navedi istu tabelu više puta i aliasima označi različite uloge.
- Samospoj može povezati zaposlenog sa neposrednim rukovodiocem ili kategoriju sa neposrednim roditeljem.
- `LEFT JOIN` čuva zaposlene ili kategorije bez roditelja; `INNER JOIN` ih izostavlja.
- Jedan self join prikazuje samo neposrednu vezu, ne celu hijerarhiju.
- `CROSS JOIN` pravi `m × n` kombinacija; ne potvrđuje da su parovi povezani u poslovnim podacima.
- Za matricu prodavnica i kanala prvo koristi `DISTINCT` da bi ulaz sadržao po jedan red za svaki kanal.
- Za prikaz kombinacija bez porudžbine koristi mrežu i `LEFT JOIN`; broji nenullabilni ključ porudžbine, ne `COUNT(*)`.

## Vežbe

1. Prikaži svih 41 zaposlenog zajedno sa ID-em i imenom neposrednog rukovodioca. Zašto Grace Okafor ima `NULL` u kolonama rukovodioca?
2. Zameni `LEFT JOIN` u samospoju zaposlenih sa `INNER JOIN`. Koliko redova ostaje i zašto?
3. Prikaži svaku kategoriju i naziv neposredne roditeljske kategorije. Koliko ima vršnih kategorija?
4. Napravi svih 18 kombinacija prodavnica i različitih prodajnih kanala. Proveri broj redova množenjem veličina obe ulazne grupe.
5. Izbroj kombinacije prodavnica i svih redova `orders` bez `DISTINCT`. Zašto rezultat ima 20 478 redova?
6. Dodaj porudžbine na mrežu prodavnica i kanala. Uporedi `COUNT(*)` sa `COUNT(o.order_id)` za kombinaciju bez porudžbine.
7. Objasni zašto nula uz kanal `Online` ili `Phone` za konkretnu prodavnicu ne znači da u bazi nema porudžbina tih kanala.
8. Objasni zašto jedan self join ne može da prikaže sve nivoe lanca rukovodilaca.

Kompletni read-only SQL odgovori nalaze se u [SQL vežbi](../sql/09_joining_and_relationships_UPDATED/04_postgresql_self_joins_and_cross_joins.sql).

## Veza sa SQLAlchemy 2.0

Izvršivi [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py) koristi postojeće modele i `SessionLocal` iz [Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md). Za self join napravi alias modela pomoću `aliased()`, pa ga spoji eksplicitnim uslovom. SQLAlchemy-jev `Select.join()` može da spoji podupit sa `true()` uslovom; pošto je uslov uvek tačan, dobijaju se sve kombinacije kao kod `CROSS JOIN`-a.

Vežba gradi podupit sa jedinstvenim kanalima, zatim mrežu prodavnica i kanala, pa `LEFT JOIN` za brojanje porudžbina. Python `date` tipovi nisu potrebni za ovu temu; SQLAlchemy ovde izražava iste ključeve i veze koje si prethodno napisao u SQL-u. Primer je read-only i ne poziva `Base.metadata.create_all()`.

### SELF JOIN zaposlenih

```python
from sqlalchemy import select
from sqlalchemy.orm import aliased

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Employee

manager = aliased(Employee, name="manager")

statement = (
    select(
        Employee.employee_id,
        Employee.first_name.label("employee_first_name"),
        Employee.last_name.label("employee_last_name"),
        manager.employee_id.label("manager_employee_id"),
        manager.first_name.label("manager_first_name"),
        manager.last_name.label("manager_last_name"),
    )
    .select_from(Employee)
    .outerjoin(manager, Employee.manager_id == manager.employee_id)
    .order_by(Employee.employee_id)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`Employee` i `manager` označavaju različite uloge iste mapirane tabele. Alias omogućava da SQLAlchemy generiše dva odvojena izvora u SQL-u i da uslov poredi `manager_id` zaposlenog sa `employee_id` rukovodioca.

### CROSS JOIN prodavnica i kanala

```python
from sqlalchemy import select, true

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order, Store

channels = (
    select(Order.channel.label("channel"))
    .distinct()
    .subquery("channels")
)

statement = (
    select(Store.store_name, channels.c.channel)
    .select_from(Store)
    .join(channels, true())
    .order_by(Store.store_name, channels.c.channel)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

`channels.c.channel` pristupa koloni `channel` izvedenoj iz podupita; `true()` pravi uslov koji ne odbacuje nijedan par. Dobija se 18 redova, isto kao i sa SQL `CROSS JOIN`-om. Kompletni izvršivi primeri, uključujući brojanje i čuvanje kombinacija bez porudžbina, nalaze se u Python fajlu lekcije.
