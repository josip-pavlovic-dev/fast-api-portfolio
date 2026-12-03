<!-- markdownlint-disable MD038 -->

# 13/01 - Brightwater Loyalty Programme: analiza i predlog novih tierova

## Cilj lekcije

Mei Tanaka, Head of Online, želi da zna da li postojeći `Bronze`, `Silver` i `Gold` tierovi zaista odražavaju ponašanje kupaca.

Data tim mora da odgovori na poslovno pitanje sa SQL-om:

- ko su kupci sa najvećom vrednošću?
- da li prosečan potrošački iznos odgovara trenutnom tieru?
- kako bi kupci trebalo da budu raspoređeni na osnovu poslednjih dvanaest meseci?
- koliki deo kupaca bi prešao iz jednog tiera u drugi?
- kako se rezultat može pretvoriti u ponovljiv SQL view i kasniji migration?

Ova lekcija povezuje:

- `JOIN`;
- agregate i `GROUP BY`;
- CTE;
- `CASE`;
- window funkciju `NTILE`;
- view;
- read/write radnu kopiju;
- transakcioni i ručno definisan migration plan;
- SQLAlchemy 2.0 Core.

Prethodna lekcija: [12/10 - Data cleaning](../12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md).

Sledeća lekcija: [13/02 - Rukovanje zdravom bazom](./02_capstone_part_2_hand_over_a_healthy_database.md).

Materijal je napravljen prema [transkriptu](../transcripts/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme_transcript.txt), [Capstone brief-om](../07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_brief.txt) i [kursnim SQL primerom](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/45_capstone_part1.sql).

## 1. Poslovni kontekst i definicija realne prodaje

Brightwater ima više tipova porudžbina:

| Polje                  | Značenje                                                       |
| ---------------------- | -------------------------------------------------------------- |
| `customer_id`          | kupac povezan sa porudžbinom                                   |
| `NULL customer_id`     | walk-in kupac koji nije registrovan                            |
| `status = 'Cancelled'` | otkazana porudžbina                                            |
| `status = 'Returned'`  | porudžbina je obuhvaćena u kursnoj definiciji                  |
| `channel = 'Store'`    | nije isto što i walk-in, jer Store porudžbina može imati kupca |

Capstone brief određuje:

- otkazane porudžbine se ne računaju;
- walk-in porudžbine sa `customer_id IS NULL` se ne računaju;
- iznos stavke se računa kao:

```text
quantity * unit_price * (1 - discount)
```

Za realnu prodaju se koristi:

```sql
WHERE o.customer_id IS NOT NULL
  AND o.status <> 'Cancelled'
```

`customer_id IS NOT NULL` je prečica za isključivanje walk-in porudžbina.

Ne znači da svaka porudžbina sa `Store` channelom nije walk-in.

`channel` i `customer_id` predstavljaju različite dimenzije:

- `channel` govori gde je porudžbina nastala;
- `customer_id` govori da li se kupac može identifikovati i pratiti;
- walk-in se u ovom modelu identifikuje `customer_id = NULL`, ne nazivom channela.

Brzina i tačnost takve poslovne definicije zavise od prodajne politike.

Ako Brightwater kasnije počne da obračunava povrate kao neto iznos, mora se produžiti pravilo statusa i možda dodati refund ili return tabela.

Trenutni kursni zadatak je eksplicitno:

```text
ne računati Cancelled
ne računati NULL customer_id
ne menjati Return status u ovim upitima
```

## 2. Sveža radna kopija

Capstone ne treba da se izvrši direktno nad lesson fajlom, jer se u Part 2 menja šema i podaci.

U radu postoje:

```text
izvorna baza:
fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db

capstone radna kopija:
fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
```

Verifikovani početni podaci:

```text
customers = 500
orders = 3413
order_items = 6826
integrity_check = ok
PRAGMA user_version = 0
```

Verifikovani datum:

```text
MIN(order_date) = 2025-01-01
MAX(order_date) = 2026-10-31
```

Verifikovani statusi:

```text
Cancelled = 201
Delivered = 3097
Processing = 13
Returned = 96
Shipped = 6
```

Verifikovani channeli:

```text
Online = 1360
Phone = 170
Store = 1883
```

Capstone skripte koriste radnu kopiju i stvaraju reusable view u njoj.

Izvorna `brightwater.db` baza ostaje bez new loyalty view, bez DDL promena i bez migration2 objekata.

## 3. Zadatak 1: rangiranje kupaca po potrošnji

Prvi problem je da se ne računa broj stavki kao broj porudžbina.

`orders` tabela ima jednu porudžbinu po redovima, dok `order_items` može imati više redova po porudžbini.

Neispravan upit je:

```sql
SELECT customer_id, COUNT(*) AS orders
FROM orders JOIN order_items
```

`COUNT(*)` bi brojao stavke.

Ispravan upit koristi:

```sql
COUNT(DISTINCT o.order_id)
```

za broj porudžbina i sumu stavki za iznos.

Potpuna CTE forma je:

```sql
WITH c AS (
    SELECT
        o.customer_id,
        COUNT(DISTINCT o.order_id) AS orders,
        ROUND(
            SUM(
                oi.quantity
                * oi.unit_price
                * (1 - oi.discount)
            ),
            2
        ) AS spend,
        MAX(o.order_date) AS last_order
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    *,
    NTILE(4) OVER (
        ORDER BY spend DESC
    ) AS spend_quartile
FROM c
ORDER BY spend DESC
LIMIT 15;
```

`NTILE(4)` deli kupce u četiri otprilike jednake grupe po rankiranom iznosu:

```text
1 = top kvartil
2 = drugi kvartil
3 = treći kvartil
4 = najniži kvartil
```

Ako se broj kupaca ne može precizno podeliti sa četiri, najveće grupe dobijaju po jedan dodatni red.

`NTILE` ne pravi iste iznose u svakoj grupi.

Na primer, dva kupca sa istom potrošnjom ne moraju nužno da završe u istom kvartilu kada postoji precizna `NTILE` granica.

`NTILE` je redosled-based window function.

Granica zavisi od celog redosleda unutar grupe i ne koristi prag vrednosti iz `CASE`.

Verifikovan top 15 u trenutnom Brightwater snapshotu:

| Kupac         | Porudžbine | Potrošnja | Poslednja porudžbina | Kvartil |
| ------------- | ---------: | --------: | -------------------- | ------: |
| Hannah Walker |          6 |   8484.77 | 2026-09-14           |       1 |
| Omar Garcia   |          8 |   8211.65 | 2026-09-01           |       1 |
| Grace Nelson  |          8 |   7714.36 | 2026-06-09           |       1 |
| Omar Green    |          7 |   7383.62 | 2026-09-03           |       1 |
| Aisha Lee     |         11 |   6285.03 | 2026-09-03           |       1 |
| Hiroshi Lopez |          6 |   6239.90 | 2026-07-14           |       1 |
| Lucas Scott   |          9 |   5616.74 | 2026-02-01           |       1 |
| Mia King      |          7 |   5357.07 | 2026-06-26           |       1 |
| Ryan Mitchell |          8 |   5287.09 | 2026-07-02           |       1 |
| Noah Anderson |          6 |   5286.50 | 2026-10-15           |       1 |
| James Wilson  |         14 |   5203.75 | 2026-08-01           |       1 |
| Wei Turner    |         11 |   5200.77 | 2026-10-24           |       1 |
| Mia Taylor    |          9 |   5168.87 | 2026-10-31           |       1 |
| Ava Thomas    |          6 |   5156.66 | 2026-09-08           |       1 |
| Sophia Hill   |          8 |   5101.04 | 2026-09-04           |       1 |

Kupac 9 iz ranijeg kursnog primeru nije obavezno isti kupac u trenutnom lesson snapshotu.

Verifikuj broj kupaca u CTE-u:

```sql
WITH c AS (
    SELECT o.customer_id
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT COUNT(*) AS customers
FROM c;
```

Rezultat je 493.

Ostaje 7 kupaca koji nemaju nijednu realnu porudžbinu koja prolazi oba filtra.

## 4. Zadatak 2: da li trenutni tierovi odgovaraju potrošnji

Isti CTE se koristi za ceo dostupni period podataka.

Ne dodaje se filter za poslednjih dvanaest meseci u zadatku 2.

Upit:

```sql
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    cu.loyalty_tier,
    COUNT(*) AS customers,
    ROUND(AVG(c.spend), 2) AS avg_spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id
GROUP BY cu.loyalty_tier
ORDER BY avg_spend DESC;
```

Verifikovani rezultat:

| Trenutni tier | Kupaca | Prosečna potrošnja |
| ------------- | -----: | -----------------: |
| Gold          |     32 |            2052.39 |
| Bronze        |    105 |            1866.07 |
| Bez tiera     |    280 |            1864.83 |
| Silver        |     76 |            1676.03 |

Ti rezultati jasno ne daju monotonost:

- Gold ima najveći prosečan spend;
- Bronze ima veći prosečan spend od Silver;
- kupci bez tiera imaju skoro isti prosečan spend kao Bronze;
- Silver ima najniži prosečan spend od svih vidljivih grupa.

Zakoniti zaključak je da trenutna imena ne predstavljaju uredan rang potrošnje.

Ne treba da se zaključak oslanja samo na proseke.

Treba pogledati:

- minimalni i maksimalni iznos po tieru;
- distribuciju medijanom;
- broj kupaca;
- frekvencu porudžbina;
- povrate i reklamacije;
- kako se tier ažurira sa vremenom.

Prosek može sakriti špic ili dugački rep.

Na primer, mali broj kupaca sa velikim iznosom može podići prosečnu vrednost.

U ovom zadatku je cilj samo da se rangiranje uporedi sa postojećim tier modelom i da se dobije jasna osnova za predlog.

## 5. Zadatak 3: predlog na osnovu poslednjih dvanaest meseci

Kurs koristi poslednji datum u podacima kao poslovni cutoff:

```text
2026-10-31
```

Za cutoff prethodnih dvanaest meseci:

```sql
date('2026-10-31', '-12 months')
```

Rezultat u SQLite-u je:

```text
2025-10-31
```

Prvi dan posmatranog perioda je `2025-10-31`, a `2026-10-31` ostaje uključen jer upit koristi `>=`.

Siguran oblik nije `BETWEEN` sa implicitnom i neeksplicitnom datumskom granicom.

Za 12-mesečni rolling period koristi se interval:

```text
[2025-10-31, 2026-10-31]
```

Ako se koristi otvoreni kraj:

```text
order_date >= '2025-10-31'
AND order_date < '2026-11-01'
```

Ovaj drugi oblik je sigurniji kada `order_date` može da uključi timestamp ili je podataka više van jednog dana.

U Brightwater podacima je `order_date` ISO text `YYYY-MM-DD`, pa je current kursni form:

```sql
AND o.order_date >= date('2026-10-31', '-12 months')
```

Ispravna implementacija CTE-a je:

```sql
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    COUNT(*) AS customers,
    ROUND(AVG(spend), 2) AS avg_spend
FROM c
GROUP BY new_tier
ORDER BY avg_spend DESC;
```

`CASE` mora da proverava najstroži uslov prvi:

```text
>= 4000
>= 1500
ostalo
```

Ako se proveri prvo `>= 1500`, kupac sa 6000 bi bio Silver jer se prvo ispunjenje odmah koristi i ne nastavlja se dalje.

Verifikovana statistika za 473 kupca u 12-mesečnom bazenu:

```text
ukupna potrošnja = 512969.36
prosek po kupcu = 1084.50
minimum = 12.50
maksimum = 7304.81
```

Ukupna vrednost je izračunata nad nezaokruženim iznosima po kupcu.

View čuva svaki iznos kao `ROUND(spend, 2)`.

Zato suma `spend` kolone u view-u može iznositi `512969.25`, dok CTE bez zaokruživanja svake kupcove granice daje `512969.36`.

Razlika je rezultat zaokruživanja na nivou kupca, ne greška u brojanju kupaca.

Verifikovani predlog:

| Novi tier | Kupaca | Prosečna potrošnja | Minimalni iznos | Maksimalni iznos |
| --------- | -----: | -----------------: | --------------: | ---------------: |
| Gold      |     11 |            5251.25 |         4057.87 |          7304.81 |
| Silver    |    103 |            2124.64 |         1506.80 |          3824.80 |
| Bronze    |    359 |             658.40 |           12.50 |          1494.60 |

Tierovi su sada uredno rangirani po srednjem iznosu.

Najvažniji rubni slučajevi:

- kupac sa tačno 4000 ide u Gold;
- kupac sa tačno 1500 ide u Silver;
- kupac sa 1499.99 ide u Bronze;
- kupac sa `NULL spend` nije u CTE-u;
- kupac sa samo Cancelled porudžbinama nije u CTE-u;
- walk-in kupac nije u CTE-u;
- kupci koji nemaju potrošnju u poslednjih 12 meseci nisu u view-u.

Ne koristi se `BETWEEN 3000 AND 3999` jer bi se eventualna decimalna granica mogla pogrešno definirati.

Novi tier je izvedena kategorija.

Ne treba ga čuvati u tabeli pre nego što poslovnik, migration i povratna kompatibilnost nisu odobreni.

## 6. Zadatak 4: reusable view

View eliminiše ponavljanje CTE-a i CASE pravila.

```sql
CREATE VIEW v_loyalty_proposal AS
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    cu.loyalty_tier AS current_tier,
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    ROUND(spend, 2) AS spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id;
```

Stvaranje view-a ne kopira redove.

View čuva upit i svaku sledeću SELECT provere izračunava iz aktuelnih tabela.

Ako se podaci promenjuju:

- iznos i tier rezultati se menjaju;
- stara matrica se ne ažurira u posebnom snapshotu;
- view nema history;
- indeks i plan moraju ostati provereni.

Za proizvodni snapshot možeš kasnije dodati snapshot tabelu sa datumom poslovnog cutoffa i migration run ID.

Sada se upit može koristiti kao jednostavna tabela:

```sql
SELECT
    current_tier,
    new_tier,
    COUNT(*) AS customers
FROM v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;
```

Verifikovana transition matrica:

| Trenutni tier | Novi tier | Kupaca |
| ------------- | --------- | -----: |
| Bez tiera     | Bronze    |    204 |
| Bez tiera     | Silver    |     59 |
| Bez tiera     | Gold      |      7 |
| Bronze        | Bronze    |     73 |
| Bronze        | Silver    |     25 |
| Bronze        | Gold      |      1 |
| Silver        | Bronze    |     57 |
| Silver        | Silver    |     14 |
| Silver        | Gold      |      1 |
| Gold          | Bronze    |     25 |
| Gold          | Silver    |      5 |
| Gold          | Gold      |      2 |

Najvažniji pomaci su:

- 204 kupca bez tiera prelazi u Bronze;
- 7 kupaca bez tiera prelazi direktno u Gold;
- 25 trenutno Gold kupaca prelazi u Bronze;
- 57 trenutno Silver kupaca prelazi u Bronze;

To nije isto što i „25 Gold kupaca dobija niži tier zato što su ranije pogrešno rangirani".

To znači da se novi tier računao po poslednjih dvanaest meseci, dok je current tier istorijski ili pravilo koje se razlikuje od trenutne potrošnje.

## 7. Vežba: Gold prag 3500

Samo za prag Gold promeni:

```sql
CASE
    WHEN spend >= 3500 THEN 'Gold'
    WHEN spend >= 1500 THEN 'Silver'
    ELSE 'Bronze'
END
```

Verifikovani rezultat:

| Novi tier | Kupaca | Prosečna potrošnja |
| --------- | -----: | -----------------: |
| Gold      |     15 |            4842.75 |
| Silver    |     99 |            2060.21 |
| Bronze    |    359 |             658.40 |

Prelazak sa 4000 na 3500:

```text
Gold 11 -> 15
Silver 103 -> 99
Bronze 359 -> 359
```

Bronze broj ostaje isti jer se prag Silver ne menja i kupci se pomeraju samo iz Gold/Silver granice.

Kod `$3500` niži Gold kriterijum može da prebaci:

- 4 kupca iz Silver/Gold granice u Gold;
- 3 kupca bez tiera u Gold;
- ostatak se pomera po specifičnoj transfer matrici.

Zadatak 3500 nije automatski „bolje“ rešenje.

Treba da se uporedi:

- broj kupaca koji menjaju tier;
- komunikacioni i email trošak;
- marketing očekivanja;
- benefiti po tieru;
- stopa zadržavanja;
- povratni uticaj na profit;
- očekivanje kupaca kada se tier smanji.

## 8. Primena u SQLAlchemy 2.0

SQLAlchemy skripta za 13/01 koristi:

- dedicated capstone kopiju u `playground/capstone/13_01/`;
- SQLAlchemy `create_engine()`;
- `text()` za named or direct SQL;
- Core `connection.execute()`;
- read-only reference checks;
- view DDL na radnoj kopiji;
- normalne Python `dict` rezultate za prikaz.

Primer provere CTE-a:

```python
statement = text("""
    WITH c AS (
        SELECT
            o.customer_id,
            SUM(
                oi.quantity
                * oi.unit_price
                * (1 - oi.discount)
            ) AS spend
        FROM orders AS o
        JOIN order_items AS oi
          ON oi.order_id = o.order_id
        WHERE o.customer_id IS NOT NULL
          AND o.status <> 'Cancelled'
          AND o.order_date >= date(:cutoff, '-12 months')
        GROUP BY o.customer_id
    )
    SELECT
        CASE
            WHEN spend >= :gold_threshold THEN 'Gold'
            WHEN spend >= :silver_threshold THEN 'Silver'
            ELSE 'Bronze'
        END AS new_tier,
        COUNT(*) AS customers,
        ROUND(AVG(spend), 2) AS avg_spend
    FROM c
    GROUP BY new_tier
    ORDER BY avg_spend DESC
""")

rows = connection.execute(
    statement,
    {
        "cutoff": "2026-10-31",
        "gold_threshold": 4000,
        "silver_threshold": 1500,
    },
).mappings().all()
```

SQLAlchemy tekstualni SQL mora da koristi:

```text
:cutoff
:gold_threshold
:silver_threshold
```

Umesto Python string interpolationa.

Time-of-cutoff parameter se ne interpolira ručno u SQL string.

Vrednosti se šalju kao bind parametri.

View se može ponovo kreirati samo na radnoj kopiji:

```python
connection.exec_driver_sql(
    "DROP VIEW IF EXISTS v_loyalty_proposal"
)
connection.exec_driver_sql("""
    CREATE VIEW v_loyalty_proposal AS
    WITH c AS (...)
    SELECT ...
""")
```

Izvorna Brightwater baza ostaje neizmenjena.

Ako je radna kopija već dostupna, skripta ne kopira ponovo izvor.

Ako radna kopija ne postoji, skripta može da napravi jednu kopiju iz izvornog lesson fajla.

## 9. Najčešći greške u capstoneu

### Greška 1: procena po stavkama umesto kupcu

Upit bez `GROUP BY o.customer_id` vraća sve stavke.

Upit mora da koristi jedan red po kupcu u CTE-u.

### Greška 2: ne isključiti otkazane porudžbine

Otkazana porudžbina ne predstavlja realnu prodaju u ovom poslovnom pravilu.

Ako se ne filtrira `status`, otkazani redovi mogu da podignu spend.

### Greška 3: ne isključiti walk-in kupce

Ako se ne primeni `o.customer_id IS NOT NULL`, `customer_id` je `NULL` i nije moguće da se view poveže sa korisnikom.

### Greška 4: pogrešno mesto cutoff filtera

Cutoff u ovom zadatku ide u isti CTE koji sumira kupca.

Ako se cutoff filter stavi posle grupe, rezultat može da prikazuje više ili manji period nego što je traženo.

Ispravan redosled je:

```text
filtriraj porudžbine
  -> spoji stavke
  -> grupiši po kupcu
  -> izračunaj tier
```

### Greška 5: pogrešan CASE redosled

`CASE` treba da koristi:

```text
najstroži uslov
pa sledeći uslov
pa ELSE
```

### Greška 6: view krije status biznisa

View radi samo za ovaj cutoff i sa ovom trajnom definicijom.

U produkciji možeš da dodaš:

- `cutoff_start`;
- `cutoff_end`;
- `calculation_timestamp`;
- `rule_version`;
- `source_system`;
- `customer_id`;
- `spend`;
- `new_tier`.

Bez snapshota, kasnija provera ne može tačno da rekonstruiše koji cutoff je korišćen.

### Greška 7: kod izabrane maksimalne granice ne podrazumeva povrate

Task brief ne uklanja `Returned`.

Ako poslovni owner naznači da povraćeni iznos mora da se oduzme, kursni upit se mora promeniti i proizvodni test mora da ima povratne redove.

## 10. Kratki rezultat za Mei

Preporučeni management summary:

> Analiza pokazuje da trenutni tierovi ne predstavljaju uredan rang potrošnje. Gold kupci prosečno troše 2052.39, Bronze 1866.07, kupci bez tiera 1864.83, a Silver 1676.03.
>
> Na poslednjih dvanaest meseci predloženi pragovi daju 11 Gold kupaca sa prosečnom potrošnjom 5251.25, 103 Silver kupca sa 2124.64 i 359 Bronze kupaca sa 658.40.
>
> 204 kupca bez tiera prelazi u Bronze, 7 prelazi u Gold, a 25 trenutnih Gold kupaca prelazi u Bronze. Gold prag od 3500 bi povećao Gold broj sa 11 na 15 i smanjio Silver sa 103 na 99 bez promene Bronze broja.

Ovaj sažetak ne tvrdi da je `3500` konačan prag.

Predstavlja ga kao alternativu koju treba da potvrdi Marketing i Finance.

## 11. Pokretanje

Iz korena repozitorijuma kreiraj radnu kopiju ako ne postoji:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01
cp fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
```

CLI:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
```

U CLI promptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/22_brightwater_loyalty_capstone.txt
```

ili iz Bash-a:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/22_brightwater_loyalty_capstone.txt"
```

Čisti SQL fajl:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/sql/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.sql"
```

SQLAlchemy:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
.venv/bin/python \
fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.py
```

Posle pokretanja proveri view i rezultate:

```sql
PRAGMA integrity_check;
PRAGMA user_version;
SELECT COUNT(*) AS proposal_rows
FROM v_loyalty_proposal;
SELECT current_tier, new_tier, COUNT(*) AS customers
FROM v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;
```

Provera mora da se pokrene nad radnom kopijom, ne nad originalnom lesson bazom.
