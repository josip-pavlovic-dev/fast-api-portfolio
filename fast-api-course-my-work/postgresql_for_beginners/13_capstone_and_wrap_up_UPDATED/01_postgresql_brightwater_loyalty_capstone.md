# 13/01 — Brightwater Loyalty Programme: analiza i predlog novih tierova

## Cilj lekcije

Mei Tanaka, Head of Online, želi da proveri da li postojeći `Bronze`, `Silver` i `Gold` tierovi prate ponašanje kupaca i kako bi ih promenili kada bi se gledala potrošnja u poslednjih dvanaest meseci. Ova lekcija pretvara poslovno pravilo iz SQLite capstone-a u PostgreSQL upite, proverava rezultat na Brightwater podacima i čuva ponovljivu definiciju predloga kao view.

U lekciji povezuješ spajanje `orders` i `order_items`, agregiranje po kupcu, `COUNT(DISTINCT)`, CTE, `CASE`, prozorsku funkciju `NTILE(4)`, datumske granice, view i SQLAlchemy 2.0 Core. **CTE** (*common table expression*) je imenovani rezultat upita uveden klauzulom `WITH`; postoji samo tokom izvršavanja tog upita. **View** je sačuvana definicija `SELECT` upita, a ne kopija njegovih redova.

Ova lekcija prati [SQLite capstone 13/01](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md), njegov [transkript](../../sqlite_for_beginners/transcripts/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme_transcript.txt), [Capstone brief](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_brief.txt) i [kursni SQL primer](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/45_capstone_part1.sql). Prethodna PostgreSQL lekcija je [12/10 — Čišćenje i normalizacija podataka](../12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.md); pregled oblasti i plan preostalih lekcija nalazi se u [README-u oblasti 13](./README.md).

## 1. Poslovno pravilo i podaci

Capstone brief definiše „realnu prodaju“ tako: isključiti otkazane porudžbine i porudžbine bez poznatog kupca, računati `Returned` porudžbine prema postojećem kursnom pravilu i obračunati stavku kao `quantity * unit_price * (1 - discount)`. Zato se koristi `o.customer_id IS NOT NULL` i `o.status <> 'Cancelled'`; `channel = 'Store'` sam po sebi ne označava walk-in kupovinu.

`customer_id` i `channel` opisuju različite stvari: `customer_id` govori da li je kupac identifikovan, dok `channel` govori gde je porudžbina nastala. U ovoj bazi `customer_id IS NULL` je oznaka za neidentifikovanu walk-in prodaju. Ako poslovna politika kasnije bude oduzimala povraćene iznose, moraće se izmeniti definicija prodaje i ponovo proveriti rezultati; ovaj capstone namerno ne menja pravilo za `Returned`.

PostgreSQL kopija Brightwater-a koristi tabele `public.customers`, `public.orders` i `public.order_items`. Novčani iznosi su `numeric(10,2)`, popust je `numeric(5,2)`, a `order_date` je tipa `date`. Za razliku od SQLite tekstualnih datuma, PostgreSQL može da proveri i obračuna datumske granice kao datume, a `numeric` podržava tačnu decimalnu aritmetiku.

Provereni snapshot u `brightwater_postgresql_practice` ima:

| Tabela | Broj redova |
| --- | ---: |
| `customers` | 500 |
| `orders` | 3413 |
| `order_items` | 6826 |

Datumi porudžbina su od `2025-01-01` do `2026-10-31`. Statusi su `Cancelled` 201, `Delivered` 3097, `Processing` 13, `Returned` 96 i `Shipped` 6. Izvorna baza ostaje read-only; svaka trajna izmena u ovoj lekciji ide isključivo u posebnu restore kopiju.

## 2. Izolovana radna baza

**Restore kopija** je nova PostgreSQL baza u koju se vraća proverena rezervna kopija izvora. Za ovu lekciju koristi se `brightwater_restore_capstone_13_01`; SQL i Python primeri prekidaju rad ako nisu povezani na tu bazu, port `5433`, PostgreSQL 19 i read-write režim. Ne menjaju `brightwater_postgresql_practice`.

Postojeći backup i restore alati oblasti 12 već obavljaju potrebno kopiranje, pa nova `.sh` skripta nije potrebna. Ako nemaš odgovarajući custom dump, prvo iz korena repozitorijuma napravi backup:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/13_postgresql_create_brightwater_backup.sh
```

Zatim prosledi putanju do `brightwater.custom` koju je skripta ispisala i upotrebi novu, ranije nepostojeću ciljnu bazu:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/14_postgresql_restore_brightwater_backup.sh \
  custom \
  fast-api-course-my-work/postgresql_for_beginners/playground/backups/12_03/<run-id>/brightwater.custom \
  brightwater_restore_capstone_13_01
```

Ako već imaš odgovarajući, provereni dump iz oblasti 12, možeš njega da proslediš umesto da praviš novi. Restore alat namerno ne briše postojeću bazu; ako cilj već postoji, nemoj pokušavati da ga pregaziš. Proveri da li je to tvoja ranije napravljena capstone kopija pre nego što nastaviš.

```mermaid
flowchart LR
    S["brightwater_postgresql_practice<br/>read-only izvor"] -->|pg_dump| B["custom backup"]
    B -->|pg_restore| C["brightwater_restore_capstone_13_01"]
    C --> Q["CTE, agregati i CASE"]
    Q --> V["v_loyalty_proposal"]
    V --> M["matrica prelaska tierova"]
```

## 3. Rangiranje kupaca po potrošnji

Spajanje jedne porudžbine sa više stavki pravi više redova za isti `order_id`. Zato `COUNT(*)` posle spajanja broji stavke, a ne porudžbine. `COUNT(DISTINCT o.order_id)` broji svaku porudžbinu samo jednom, dok `SUM(...)` sabira iznose njenih stavki.

```sql
WITH lifetime_spend AS (
    SELECT
        o.customer_id,
        count(DISTINCT o.order_id) AS order_count,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend,
        max(o.order_date) AS last_order_date
    FROM public.orders AS o
    JOIN public.order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    s.order_count,
    round(s.spend, 2) AS spend,
    s.last_order_date,
    ntile(4) OVER (
        ORDER BY s.spend DESC, c.customer_id
    ) AS spend_quartile
FROM lifetime_spend AS s
JOIN public.customers AS c
  ON c.customer_id = s.customer_id
ORDER BY s.spend DESC, c.customer_id
LIMIT 15;
```

`NTILE(4)` je prozorska funkcija koja deli sortirane redove u četiri što ravnomernije grupe, bez smanjivanja broja redova kao što bi to uradio `GROUP BY`. U ovom snapshotu CTE sadrži 493 kupca, pa grupe imaju redom 124, 123, 123 i 123 reda. `1` je najviši kvartil. `customer_id` je dodat kao deterministički razrešivač izjednačene potrošnje; ako se ne doda, kupci sa istim iznosom blizu granice mogu da završe u različitim kvartilima bez stabilnog pravila.

Prvih pet redova verifikovanih u PostgreSQL-u:

| Kupac | Porudžbine | Potrošnja | Poslednja porudžbina | Kvartil |
| --- | ---: | ---: | --- | ---: |
| Hannah Walker | 6 | 8484.77 | 2026-09-14 | 1 |
| Omar Garcia | 8 | 8211.65 | 2026-09-01 | 1 |
| Grace Nelson | 8 | 7714.37 | 2026-06-09 | 1 |
| Omar Green | 7 | 7383.62 | 2026-09-03 | 1 |
| Aisha Lee | 11 | 6285.03 | 2026-09-03 | 1 |

Svi rezultati rangiranja i naredni primeri nalaze se u [izvršivom SQL fajlu](../sql/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.sql).

## 4. Provera postojećih tierova

Sledeći upit sabira sve kvalifikovane porudžbine iz raspoloživog perioda, bez 12-mesečnog filtera. Rezultati opisuju samo 493 kupca sa kvalifikovanom prodajom; sedam od 500 kupaca nema takvu prodaju i zato se ne pojavljuje u ovom `INNER JOIN` rezultatu.

| Trenutni tier | Kupaca | Prosečna potrošnja kroz ceo period |
| --- | ---: | ---: |
| Gold | 32 | 2052.39 |
| Bronze | 105 | 1866.07 |
| Bez tiera | 280 | 1864.83 |
| Silver | 76 | 1676.03 |

Proseci ne pokazuju uredan poredak Bronze–Silver–Gold: Bronze grupa u ovom uzorku ima viši prosek od Silver, a kupci bez tier-a su skoro izjednačeni sa Bronze grupom. To je razlog za dalju analizu, ali nije dovoljan dokaz da neki tier treba odmah promeniti. Prosek može da sakrije raspon i ekstremne kupovine; poslovna odluka treba da uzme u obzir i broj porudžbina, raspodelu, benefite tierova, profitabilnost i pravila za povrate.

## 5. Predlog na osnovu poslednjih dvanaest meseci

Poslednji datum u ovom snapshotu je `2026-10-31`; koristimo ga kao fiksni `as_of_date` kako bi rezultati kursne vežbe bili ponovljivi. Početak prethodnih dvanaest meseci je `2025-10-31`. Pošto je `order_date` tipa `date`, upit koristi poluotvoreni opseg `[2025-10-31, 2026-11-01)`: početak je uključen, a dan posle kraja isključen.

```sql
WITH parameters AS (
    SELECT date '2026-10-31' AS as_of_date
),
recent_spend AS (
    SELECT
        o.customer_id,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
    FROM public.orders AS o
    JOIN public.order_items AS oi
      ON oi.order_id = o.order_id
    CROSS JOIN parameters AS p
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= (p.as_of_date - interval '12 months')::date
      AND o.order_date < p.as_of_date + 1
    GROUP BY o.customer_id
)
SELECT
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS proposed_tier,
    count(*) AS customers,
    round(avg(spend), 2) AS avg_spend,
    round(min(spend), 2) AS minimum_spend,
    round(max(spend), 2) AS maximum_spend
FROM recent_spend
GROUP BY proposed_tier
ORDER BY avg_spend DESC;
```

`CASE` proverava najstroži prag prvi: kupovina od najmanje 4000 ulazi u Gold, zatim iznos od najmanje 1500 u Silver, a preostali iznosi u Bronze. Pragovi su poslovne pretpostavke iz kursnog zadatka, a ne PostgreSQL standard ili preporuka za stvarni loyalty program.

| Predloženi tier | Kupaca | Prosek | Minimum | Maksimum |
| --- | ---: | ---: | ---: | ---: |
| Gold | 11 | 5251.25 | 4057.87 | 7304.81 |
| Silver | 103 | 2124.64 | 1506.80 | 3824.80 |
| Bronze | 359 | 658.40 | 12.50 | 1494.60 |

Ukupni sažetak preko tih 473 kupca je `512969.36`, prosek `1084.50`, minimum `12.50` i maksimum `7304.81`. Ukupan zbir se računa nad nezaokruženim iznosima svakog kupca; prateći SQL fajl ima odvojen `recent_spend_overall_summary` blok da se taj rezultat ne dobija sabiranjem već zaokruženih kategorija.

Preostalih 27 nema kvalifikovanu kupovinu u prozoru, pa ih izvorni kursni `INNER JOIN`/grupisani upit izostavlja; view ih ne dodeljuje automatski u Bronze. Pre primene predloga poslovni vlasnik mora da odluči da li se takvim kupcima zadržava stari tier, dodeljuje Bronze ili se prikazuju odvojeno. Sedam kupaca nema kvalifikovanu prodaju ni u celom raspoloživom periodu, a još 20 ima stariju prodaju van ovog 12-mesečnog prozora.

`Returned` se i dalje uključuje u iznos, jer je to pravilo iz brief-a. `NULL customer_id` se isključuje i ne može se pridružiti redu kupca. Ako podaci kasnije uključe datum posle `as_of_date`, uslov `< as_of_date + 1` sprečava da takav red neprimetno uđe u ovaj fiksni snapshot.

## 6. Ponovljivi view i matrica prelazaka

`v_loyalty_proposal` sadrži isti predlog kao sačuvanu definiciju upita. PostgreSQL ne skladišti rezultat view-a: svaki `SELECT` nad njim ponovo čita osnovne tabele. View se kreira samo u `brightwater_restore_capstone_13_01`; izvorna Brightwater baza se ne menja. SQL fajl prvo proverava cilj, port, verziju servera, šemu i read-write režim, a zatim koristi `CREATE OR REPLACE VIEW` umesto da briše postojeći view.

```sql
CREATE OR REPLACE VIEW v_loyalty_proposal AS
WITH parameters AS (
    SELECT date '2026-10-31' AS as_of_date
),
recent_spend AS (
    SELECT
        o.customer_id,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    CROSS JOIN parameters AS p
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= (p.as_of_date - interval '12 months')::date
      AND o.order_date < p.as_of_date + 1
    GROUP BY o.customer_id
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier AS current_tier,
    CASE
        WHEN s.spend >= 4000 THEN 'Gold'
        WHEN s.spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    round(s.spend, 2) AS spend
FROM recent_spend AS s
JOIN customers AS c
  ON c.customer_id = s.customer_id;
```

View omogućava da se predlog grupiše kao tabela:

```sql
SELECT
    coalesce(current_tier, '(no tier)') AS current_tier,
    new_tier,
    count(*) AS customers
FROM v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;
```

Verifikovana matrica prelazaka:

| Trenutni tier | Novi tier | Kupaca |
| --- | --- | ---: |
| Bez tiera | Bronze | 204 |
| Bez tiera | Silver | 59 |
| Bez tiera | Gold | 7 |
| Bronze | Bronze | 73 |
| Bronze | Silver | 25 |
| Bronze | Gold | 1 |
| Silver | Bronze | 57 |
| Silver | Silver | 14 |
| Silver | Gold | 1 |
| Gold | Bronze | 25 |
| Gold | Silver | 5 |
| Gold | Gold | 2 |

View nema istoriju prethodnih rezultata. Ako se promene porudžbine, trenutni tier ili definicija upita, sledeći `SELECT` može da vrati drugačiju matricu. Fiksni cutoff i pragovi su deo ove ponovljive kursne definicije; za pravi promenljivi period morao bi se napraviti drugi interfejs, na primer funkcija sa parametrima ili eksplicitni snapshot sa verzijom pravila i datumom obračuna.

## 7. Prag Gold od 3500

Promena samo Gold praga sa 4000 na 3500 daje 15 Gold, 99 Silver i 359 Bronze kupaca; proseci su redom 4842.75, 2060.21 i 658.40. Četiri kupca iz raspona 3500–3999.99 prelaze iz predložene Silver kategorije u Gold, pa Bronze ostaje nepromenjen. Niži prag nije automatski bolji: treba uporediti broj promena, trošak benefita, marketinšku nameru, očekivanja kupaca i uticaj na profit.

Prateći SQL fajl sadrži odvojeni `sensitivity_gold_3500` blok. On ne menja trajnu definiciju view-a, tako da osnovni predlog ostaje Gold ≥ 4000, Silver ≥ 1500.

## 8. PostgreSQL razlike i zaokruživanje

PostgreSQL Brightwater koristi `numeric` za cenu i popust, pa su operacije decimalne i tačne u okviru izabrane preciznosti. Kursni SQLite Brightwater prikazuje neke sume sa razlikom od jednog centa, zato se uvek oslanjaj na rezultat konkretne baze i njen tip podataka, a ne pretpostavljaj da dve implementacije sa različitim numeričkim tipovima moraju ispisati identičan poslednji cent. Na primer, Grace Nelson ima PostgreSQL rezultat `7714.37`, dok je u SQLite materijalu prikazano `7714.36`.

Agregat po kupcu ostaje nezaokružen dok se ne izračunaju pragovi i proseci. View zatim čuva `round(spend, 2)` po kupcu; zato je zbir `spend` kolone view-a `512969.31`, dok zbir nezaokruženih iznosa u CTE-u iznosi `512969.36`. Razlika od pet centi je posledica zaokruživanja svakog kupca pre sabiranja, a ne razlika u broju kupaca.

SQL funkcije za datume takođe se razlikuju: SQLite primer koristi `date(..., '-12 months')`, dok PostgreSQL izraz koristi `date` tip, `interval '12 months'` i operator `+ 1` za naredni dan. Eksplicitni poluotvoreni datumski opseg izbegava nejasnoće kada se kasnije pređe sa `date` na timestamp kolonu.

## 9. SQLAlchemy 2.0 Core

SQLAlchemy skripta koristi `Connection` i `text()` da izvrši imenovane SQL blokove iz istog fajla koji se koristi u psql-u. Pre ovog isečka skripta parsira `-- @block` oznake i učitava mapu `sql_blocks`; pre DDL-a proverava `current_database()`, PostgreSQL verziju, port, dostupnost šeme `public` i `transaction_read_only`. Očekivani cilj je samo `brightwater_restore_capstone_13_01`. `engine.begin()` daje jednu transakciju: uspešan tok se potvrđuje, a izuzetak poništava DDL i prateće upite.

```python
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.pool import NullPool

database_url = URL.create(
    "postgresql+psycopg",
    database="brightwater_restore_capstone_13_01",
    query={"host": "/var/run/postgresql", "port": "5433"},
)
engine = create_engine(database_url, poolclass=NullPool, pool_pre_ping=True)

with engine.begin() as connection:
    identity = connection.execute(text("""
        SELECT current_database() AS database_name,
               current_setting('port') AS server_port,
               current_setting('transaction_read_only') AS read_only
    """)).mappings().one()
    if identity["database_name"] != "brightwater_restore_capstone_13_01":
        raise RuntimeError(f"Neočekivana ciljna baza: {identity}")
    connection.execute(text(sql_blocks["target_guard"]))
    connection.execute(text(sql_blocks["create_loyalty_proposal_view"]))
```

Cutoff i pragovi u view-u su namerno fiksni da bi definicija bila ponovljiva; bind parametri ne mogu da se sačuvaju kao promenljivi parametri unutar običnog PostgreSQL view-a. Za ad hoc `SELECT` koji prima vrednosti, SQLAlchemy koristi bind parametre, na primer `text("... WHERE order_date >= :window_start")` uz `connection.execute(statement, {"window_start": ...})`, a ne Python konkatenaciju SQL stringa.

Skripta ne poziva `Base.metadata.create_all()` niti koristi postojeći read-only `SessionLocal`, zato što se menja samo view u izolovanoj restore kopiji. SQLAlchemy kod se nalazi u [playground fajlu](../sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.py), a kompletan redosled u [psql fajlu](../playground/cli/22_postgresql_brightwater_loyalty_capstone.txt).

## 10. Uobičajene greške i granice zaključka

- Brojanje `COUNT(*)` posle spajanja sa `order_items` broji stavke; za broj porudžbina koristi `COUNT(DISTINCT o.order_id)`.
- Ako izostaviš `o.status <> 'Cancelled'`, otkazane porudžbine mogu uvećati potrošnju.
- `channel = 'Store'` nije zamena za `customer_id IS NOT NULL`.
- Pragovi se porede na zbiru kupca; zaokruživanje treba primeniti tek na mestu koje odgovara poslovnom pravilu.
- Cutoff mora biti u CTE-u koji agregira stavke, pre nego što izračunaš tier.
- `CASE` proverava najstroži prag prvi, inače bi kupac sa velikom potrošnjom mogao ranije da upadne u Silver.
- View izostavlja kupce bez kupovine u periodu; pre stvarnog upisa tierova odluči šta se dešava sa tih 27 kupaca.
- Ovaj view predlaže tier i ne ažurira `customers.loyalty_tier`; migracija ili upis nove vrednosti zahteva odobreno pravilo, testove i zasebnu migracionu etapu.
- Ne pokreći DDL nad `brightwater_postgresql_practice`; SQL fajl i Python kod namerno proveravaju izolovanu bazu i režim transakcije.

## Kratak izveštaj za Mei

U ovom snapshotu 493 kupca imaju kvalifikovanu prodaju kroz ceo dostupni period. Postojeći tierovi ne prate uredno prosečnu istorijsku potrošnju: Gold ima prosek 2052.39, Bronze 1866.07, kupci bez tier-a 1864.83, a Silver 1676.03. Za poslednjih dvanaest meseci upit predlaže 11 Gold kupaca sa prosekom 5251.25, 103 Silver kupca sa 2124.64 i 359 Bronze kupaca sa 658.40; 27 kupaca bez kupovine u tom periodu ostaje van predloga. Smanjenje Gold praga na 3500 podiže Gold broj sa 11 na 15 i smanjuje Silver sa 103 na 99, ali nije samo po sebi potvrda da je prag bolji.

## Pokretanje i provera

Nakon što se napravi ili izabere proverena Brightwater custom arhiva, pokreni ceo psql primer iz korena repozitorijuma:

```bash
psql -X -h /var/run/postgresql -p 5433 -d postgres \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/22_postgresql_brightwater_loyalty_capstone.txt
```

SQLAlchemy primer pokreni nakon što restore kopija postoji:

```bash
.venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_brightwater_loyalty_capstone.py
```

Za SQLTools izaberi konekciju ka `brightwater_restore_capstone_13_01` na portu `5433`, prvo pokreni `target_guard`, pa ostale blokove preko **Run Selected Query**. Za psql je kompletan ulazni fajl iznad praktičniji jer proverava cilj, pokreće sve blokove u jednoj transakciji i potvrđuje view tek ako se sve provere završe.

```sql
SELECT to_regclass('public.v_loyalty_proposal') AS proposal_view;

SELECT
    count(*) AS proposal_rows,
    round(sum(spend), 2) AS proposal_spend
FROM public.v_loyalty_proposal;

SELECT
    coalesce(current_tier, '(no tier)') AS current_tier,
    new_tier,
    count(*) AS customers
FROM public.v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;
```

Očekivani rezultat validacije za pripremljeni snapshot je 473 reda u view-u i zbir prikazane, po kupcu zaokružene potrošnje `512969.31`. Ako dobiješ drugi broj, prvo proveri dump koji je vraćen, bazu, port, verziju servera i datum podataka.

## Zvanična dokumentacija

- [PostgreSQL 19 — `CREATE VIEW`](https://www.postgresql.org/docs/19/sql-createview.html)
- [PostgreSQL 19 — prozorske funkcije](https://www.postgresql.org/docs/19/functions-window.html)
- [PostgreSQL 19 — agregatne funkcije](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19 — datumi, vremena i intervali](https://www.postgresql.org/docs/19/functions-datetime.html)
- [SQLAlchemy 2.0 — Core Connections i transakcije](https://docs.sqlalchemy.org/en/20/core/connections.html)
