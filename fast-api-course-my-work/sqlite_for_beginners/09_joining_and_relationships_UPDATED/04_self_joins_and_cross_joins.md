# 04 — SELF JOIN i CROSS JOIN

## Cilj lekcije

Ova lekcija obrađuje dva različita obrasca:

- **self join**: istu tabelu koristiš više puta pod različitim aliasima kada redovi u njoj upućuju jedni na druge, kao zaposleni i njihov rukovodilac;

- **cross join**: praviš sve moguće kombinacije redova dve grupe, kao mrežu svih prodavnica i svih prodajnih kanala.

Naučićeš kako aliasi razlikuju uloge iste tabele, zašto je za organizacionu strukturu često potreban `LEFT JOIN`, kako `CROSS JOIN` utiče na broj redova i kako se kombinacije bez prodaje mogu zadržati u izveštaju.

Prethodna lekcija: [LEFT, RIGHT i FULL OUTER JOIN](./03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md).

Sledeća lekcija: [Agregatne funkcije](./05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/17_self_cross_joins.sql>). Rešeni primeri nalaze se u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql); podaci su provereni read-only nad Brightwater radnom kopijom.

---

## 1. SELF JOIN: ista tabela, različite uloge

U Brightwater tabeli `employees`, `manager_id` sadrži identifikator rukovodioca, a taj identifikator je takođe `employee_id` iz tabele `employees`. Dakle, red zaposlenog upućuje na drugi red **iste tabele**.

`SELF JOIN` nije poseban SQL operator. To je obrazac u kome se ista tabela navodi više puta u jednom upitu. Svakoj referenci dajemo drugačiji alias da bismo znali koju ulogu predstavlja:

```sql
SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee,
    e.job_title,
    m.first_name || ' ' || m.last_name AS manager
FROM employees AS e
LEFT JOIN employees AS m
    ON m.employee_id = e.manager_id
ORDER BY e.employee_id
LIMIT 15;
```

- `e` predstavlja red zaposlenog.
- `m` predstavlja red rukovodioca.
- `ON m.employee_id = e.manager_id` prati vezu od zaposlenog ka rukovodiocu.

U proveravanoj kopiji prvih redova izgledaju ovako:

| employee_id | employee     | job_title               | manager      |
| ----------: | ------------ | ----------------------- | ------------ |
|           1 | Grace Okafor | Chief Executive Officer | `NULL`       |
|           2 | Daniel Reyes | Head of Retail          | Grace Okafor |
|           3 | Mei Tanaka   | Head of Online          | Grace Okafor |
|           4 | Sam Becker   | Data Analyst            | Mei Tanaka   |
|           5 | Daniel Davis | Store Manager           | Daniel Reyes |

`employees` ima 41 red, a Grace je jedina bez rukovodioca u ovoj kopiji. `LEFT JOIN` zato zadržava svih 41 zaposlenog, a za Grace popunjava `manager` sa `NULL`.

---

### Zašto je ovde važan LEFT JOIN?

Ako promenimo `LEFT JOIN` u `INNER JOIN`, u rezultat ulaze samo zaposleni koji imaju poklapanje sa drugim redom `employees`. Grace nema `manager_id`, pa ne postoji red rukovodioca koji bi zadovoljio uslov; običan `INNER JOIN` je izostavlja. U početnoj kopiji ostaju 40 redova.

Izbor tipa spajanja zavisi od pitanja:

- „Prikaži svakog zaposlenog i rukovodioca ako postoji“ — `LEFT JOIN`, sa zaposlenim na levoj strani.
- „Prikaži samo parove zaposlenog i postojećeg rukovodioca“ — `INNER JOIN`.

Za svaku osobu postoji najviše jedan rukovodilac, jer se `manager_id` poredi sa jedinstvenim `employee_id`. Jedan rukovodilac, međutim, može voditi više zaposlenih; zato se ime rukovodioca može ponoviti u više rezultujućih redova. To nije slučajno dupliranje, već po jedan red za svakog zaposlenog.

---

### Ista tehnika za kategorije i njihove roditelje

`categories.parent_id` upućuje na `categories.category_id` u istoj tabeli. SELF JOIN prikazuje kategoriju i neposrednu roditeljsku kategoriju:

```sql
SELECT
    c.category_id,
    c.category_name,
    p.category_name AS parent_category
FROM categories AS c
LEFT JOIN categories AS p
    ON p.category_id = c.parent_id
ORDER BY c.category_id;
```

U početnoj kopiji ima 14 kategorija: pet vršnih kategorija imaju `parent_id IS NULL`, a ostale prikazuju ime roditelja. `LEFT JOIN` čuva i vršne kategorije.

Ovaj upit prikazuje samo **jedan nivo veze** — neposrednog roditelja. Ako želiš da prođeš kroz celu hijerarhiju zaposlenih ili kategorija na proizvoljnom broju nivoa, jedan SELF JOIN nije dovoljan; za to služe rekurzivni CTE-ovi. SELF JOIN takođe sam po sebi ne sprečava ciklične veze u podacima.

---

### Alias kolone i alias tabele

`employees AS e` i `employees AS m` su aliasi tabela, odnosno imena dve reference na isti izvor. `AS manager` u `SELECT` delu daje naziv rezultujućoj koloni. Ovi aliasi važe samo tokom upita i ne menjaju šemu.

Koristi ključeve za spajanje, ne imena ljudi. Imena i prezimena mogu da se ponavljaju ili promene; `employee_id` je identifikator koji povezuje redove. Takođe daj jasne alias-e izlaznim kolonama, inače će rezultat sadržati više kolona sa naslovom `first_name` ili `category_name`.

---

## 2. CROSS JOIN: svaka kombinacija sa svakom

`CROSS JOIN` pravi Dekartov proizvod: svaki red leve grupe kombinuje se sa svakim redom desne grupe. Ne proverava poklapanje ključeva i u uobičajenom obliku nema `ON` uslova.

```sql
SELECT kolone
FROM prva_tabela
CROSS JOIN druga_tabela;
```

Ako leva strana sadrži `m` redova, a desna `n` redova, rezultat ima `m × n` kombinacija. Ako je bilo koja strana prazna, rezultat ima nula redova.

---

### Mreža prodavnica i prodajnih kanala

Za planiranje može biti korisno videti sve prodavnice uz svaki kanal koji postoji u podacima:

```sql
SELECT
    s.store_name,
    c.channel
FROM stores AS s
CROSS JOIN (
    SELECT DISTINCT channel
    FROM orders
) AS c
ORDER BY s.store_name, c.channel;
```

U Brightwater kopiji postoje 6 prodavnica i 3 različita kanala (`Online`, `Phone`, `Store`), pa mreža ima **6 × 3 = 18 redova**.

Podupit `SELECT DISTINCT channel FROM orders` je bitan. `orders` sadrži 3413 redova, ne tri. Kad bismo umesto jedinstvene liste kanala ukrstili `stores` sa svim redovima iz `orders`, dobili bismo `6 × 3413 = 20 478` redova, sa ponavljanjem istog kanala za svaku porudžbinu. `DISTINCT` pravi skup mogućih vrednosti kanala pre ukrštanja.

Ovih 18 redova su **moguće kombinacije za planiranje**, ne dokaz da je svaka prodavnica ostvarila prodaju kroz svaki kanal. `CROSS JOIN` stvara kombinacije prema pravilima upita; ne proverava da li ih poslovni podaci potvrđuju.

---

### Mreža sa brojem porudžbina, uključujući nule

Kombinacije mogu poslužiti kao osnova izveštaja koji prikazuje i kombinacije bez porudžbina:

```sql
WITH channels AS (
    SELECT DISTINCT channel
    FROM orders
),
store_channel_grid AS (
    SELECT
        s.store_id,
        s.store_name,
        c.channel
    FROM stores AS s
    CROSS JOIN channels AS c
)
SELECT
    g.store_name,
    g.channel,
    COUNT(o.order_id) AS order_count
FROM store_channel_grid AS g
LEFT JOIN orders AS o
    ON o.store_id = g.store_id
   AND o.channel = g.channel
GROUP BY g.store_id, g.store_name, g.channel
ORDER BY g.store_name, g.channel;
```

`store_channel_grid` prvo pravi svih 18 mogućih kombinacija, a zatim `LEFT JOIN` traži stvarne porudžbine. `COUNT(o.order_id)` je važan: kada nema porudžbine, `LEFT JOIN` i dalje ostavi jedan red mreže sa `o.order_id = NULL`, pa bi `COUNT(*)` pogrešno prijavio 1. `COUNT(o.order_id)` ignoriše `NULL` i za tu kombinaciju daje 0.

U proveravanoj Brightwater kopiji ovaj izveštaj pokazuje 1883 `Store` porudžbine raspoređene po prodavnicama, a nulu za `Online` i `Phone` uz svaku prodavnicu. To **ne znači** da nema online ili telefonskih porudžbina: u ovoj kopiji svih 1360 `Online` i 170 `Phone` porudžbina imaju `store_id IS NULL`, pa ne pripadaju nijednoj konkretnoj prodavnici. Značenje nule zavisi od modela i uslova spajanja; ne zaključuj poslovnu činjenicu samo iz prikazane nule.

---

## 3. Proceni rezultat pre CROSS JOIN-a

CROSS JOIN može brzo da napravi vrlo velik rezultat:

| Broj redova levo |  Broj redova desno | Broj kombinacija |
| ---------------: | -----------------: | ---------------: |
|     6 prodavnica | 3 različita kanala |               18 |
|       100 kupaca |    3000 porudžbina |          300 000 |
|      5000 redova |        3000 redova |       15 000 000 |

Pre izvršavanja proveri veličine obe strane i odluči da li zaista želiš **sve** parove. Ako si očekivao samo povezane redove, proveri da li ti nedostaje uslov i koristi `INNER JOIN ... ON` ili odgovarajući tip spajanja umesto CROSS JOIN-a.

CROSS JOIN takođe ne uklanja duplikate. Ako ista vrednost postoji u više redova desne strane, svaki njen red učestvuje u kombinacijama. Koristi `DISTINCT` samo kada zaista želiš jedinstvene vrednosti kao ulaz u mrežu; `DISTINCT` u upitu koji pravi izlaz nije zamena za pravilan skup redova.

---

## 4. Česte greške i rubni slučajevi

- **Zaboravljen alias u SELF JOIN-u:** jasno označi svaku ulogu, na primer `e` za zaposlenog i `m` za rukovodioca.

- **Pogrešan smer veze:** uslov `m.employee_id = e.manager_id` traži rukovodioca za zaposlenog. Obrnut uslov bi odgovarao drugom pitanju o odnosu.

- **`INNER JOIN` kada treba sačuvati zaposlene bez rukovodioca:** koristi `LEFT JOIN` ako takvi zaposleni moraju ostati u rezultatu.

- **Pretpostavka da SELF JOIN vraća celu hijerarhiju:** jedan spoj daje samo neposredno povezani red; za neograničen broj nivoa koristi rekurzivni CTE.

- **Greška da svaki ponovljeni rukovodilac znači duplikate:** više zaposlenih može imati istog rukovodioca; jedan rezultatni red po zaposlenom je očekivan.

- **CROSS JOIN bez procene veličine:** rezultat je proizvod broja redova obe strane i može biti mnogo veći od ulaznih tabela.

- **Ukrštanje sa svim redovima umesto sa jedinstvenom listom:** u mreži kanala prvo izdvoji `DISTINCT channel`, inače se kanali ponavljaju prema broju porudžbina.

- **Tumačenje moguće kombinacije kao stvarne prodaje:** CROSS JOIN pravi kandidatne parove, ne potvrđuje poslovnu vezu.
- **`COUNT(*)` posle LEFT JOIN-a:** nepoklopljena mrežna stavka i dalje daje red; broji nenullabilni ključ sa desne strane, npr. `COUNT(o.order_id)`, ako želiš broj poklapanja.

- **Oslanjanje na slučajni redosled:** dodaj `ORDER BY` nad kolonama koje definišu željeni redosled.

---

## Sažetak

- SELF JOIN je obrazac: navedi istu tabelu više puta i dodeli različite aliase.
- SELF JOIN može povezati zaposlenog sa rukovodiocem ili kategoriju sa roditeljskom kategorijom.
- `LEFT JOIN` čuva zaposlene ili kategorije bez roditeljskog reda; `INNER JOIN` ih izostavlja.
- Jedan SELF JOIN prikazuje samo neposrednu vezu, ne čitavu hijerarhiju.
- CROSS JOIN pravi `m × n` kombinacija i ne potvrđuje da su parovi povezani u poslovnom modelu.
- Kada praviš mrežu kanala, koristi `DISTINCT` pre CROSS JOIN-a da ne ponavljaš kanale za svaku porudžbinu.
- Za izveštaj koji čuva kombinacije bez prodaje koristi mrežu i `LEFT JOIN`; broji nenullabilni ključ sa strane prodaje, ne `COUNT(*)`.

---

## Vežbe

Vežbaj nad `brightwater_practice.db` u read-only režimu:

1. Prikaži svih 41 zaposlenog zajedno sa imenom i titulom rukovodioca. Zašto Grace ima `NULL` za rukovodioca?
2. Zameni `LEFT JOIN` sa `INNER JOIN`. Koliko redova ostaje i koji zaposleni se izostavlja?
3. Prikaži svaku kategoriju uz ime roditelja. Izdvoji samo vršne kategorije.
4. Napravi svih 18 kombinacija prodavnica i različitih prodajnih kanala. Proveri broj redova množenjem veličina obe strane.
5. Ukloni `DISTINCT` iz podupita za kanale i izbroj rezultat kada ukrštaš prodavnice sa svim redovima porudžbina. Zašto se broj promenio?

6. Dodaj `LEFT JOIN` na `orders` i izračunaj broj porudžbina po prodavnici i kanalu. Uporedi `COUNT(*)` sa `COUNT(o.order_id)` i protumači nule uz `Online` i `Phone`.

7. Objasni zašto jedan SELF JOIN ne može da prikaže sve nivoe lanca rukovodilaca.

Odgovori i provereni SQL primeri nalaze se u [playground skripti](../playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql). Zaseban SQLite CLI `.txt` nije potreban jer ova lekcija nema CLI-specifične komande.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [04_self_joins_and_cross_joins.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pomoću `aliased()` prikaži zaposlene i njihove menadžere, a zatim napravi ograničen CROSS JOIN. Zašto su aliasi potrebni pri samospoju?

SQLAlchemy koristi `aliased()` kada je isti ORM model potreban pod različitim ulogama. Mrežu za CROSS JOIN možeš napraviti tako što podupit sa jedinstvenim kanalima spojiš sa `Store` pomoću uslova `true()`; taj uslov ne filtrira parove. Provereni primeri nad read-only Brightwater kopijom nalaze se i u [SQLAlchemy Brightwater README-u](../sqlalchemy_brightwater/README.md).

### SELF JOIN zaposlenih

```python
from sqlalchemy import select
from sqlalchemy.orm import aliased

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee

manager = aliased(Employee, name="manager")

statement = (
    select(
        Employee.employee_id,
        Employee.first_name,
        Employee.last_name,
        Employee.job_title,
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

`Employee` je referenca zaposlenog, a `manager` alias istog ORM modela u ulozi rukovodioca. `outerjoin()` čuva zaposlenog bez rukovodioca. Uslov spajanja ostaje isti kao u SQL primeru.

---

### CROSS JOIN prodavnica i kanala

```python
from sqlalchemy import select, true

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, Store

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

Podupit daje tri različita kanala, a `.join(channels, true())` ih kombinuje sa svih šest prodavnica, ukupno 18 redova. Ovo čita podatke; ne kreira trajnu tabelu niti menja bazu.

---
