# Projekat 1 — Oktobarski izveštaj prodavnice

Ovaj projekat zatvara oblast 08 tako što kombinuje filtriranje, `CASE`, rad sa datumima, sortiranje i agregatne funkcije u tri poslovna izveštaja. PostgreSQL rešenja koriste Brightwater bazu `brightwater_postgresql_practice` i čitaju samo postojeće podatke; projekat ne menja redove niti šemu.

SQLite polazni materijal je [Projekat 1 — The October Store Report](../../sqlite_for_beginners/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md). PostgreSQL varijanta zadržava njegove zadatke i dodatak za Denver, a posebno objašnjava razlike koje proizlaze iz toga što su datumi u PostgreSQL-u tipizovani kao `date`.

## Ciljevi projekta

Na kraju projekta treba da umeš da:

- sastaviš tačan mesečni opseg koristeći početak meseca i početak sledećeg meseca;
- dodeliš datumima dan u nedelji i označiš problematične statuse pomoću `CASE`;
- razlikuješ porudžbine koje pripadaju prodavnici od porudžbina bez poznatog `store_id`;
- izračunaš broj svih porudžbina, broj porudžbina sa datumom slanja i raspon datuma;
- objasniš zašto `COUNT(shipped_date)` ne znači isto što i broj porudžbina čiji je status „Shipped“;
- ponoviš isti obrazac za drugu prodavnicu i drugi mesec.

## Poslovni zahtev i izvor podataka

Izveštaji koriste `public.orders`, dok se identitet prodavnice proverava u `public.stores`. `orders.order_date` je PostgreSQL `date` i nije tekstualni datum, `orders.shipped_date` je nullable `date`, a `orders.store_id` je nullable strani ključ ka prodavnici. Zbog toga SQL može pouzdano da poredi datume kao datume, a `store_id IS NOT NULL` izdvaja porudžbine povezane sa konkretnom prodavnicom.

U početnoj Brightwater kopiji `store_id = 1` predstavlja Brightwater Austin, a `store_id = 2` Brightwater Denver. ID-jeve je ipak dobro proveriti u stvarnoj bazi umesto oslanjanja na pretpostavku:

```sql
SELECT store_id, store_name, city
FROM public.stores
WHERE store_id IN (1, 2)
ORDER BY store_id;
```

Glavni izveštaj obuhvata Austin tokom oktobra 2026. Drugi upit traži porudžbine sa statusom `Cancelled` ili `Returned` u oktobru u svim prodavnicama. Treći izveštaj sabira Austin-ove oktobarske porudžbine. Dodatak ponavlja izveštaje za Denver tokom septembra 2026.

```mermaid
flowchart TD
    A[Poslovni zahtev] --> B[Potvrdi store_id i značenje opsega]
    B --> C[Postavi poluotvoreni datumski opseg]
    C --> D[Detaljni Austin izveštaj]
    C --> E[Problematični statusi u svim prodavnicama]
    C --> F[Agregatni Austin izveštaj]
    D --> G[Proveri broj redova i oznake]
    E --> G
    F --> G
```

## Izbor celog meseca

Za oktobar koristi se uslov `order_date >= DATE '2026-10-01' AND order_date < DATE '2026-11-01'`. Ovakav poluotvoreni opseg uključuje svaki dan oktobra, a isključuje prvi dan novembra. Pošto je kolona `date`, granice su jasni datumski literali; ne treba pretvarati kolonu u tekst niti izračunavati poslednji dan meseca.

Isti obrazac se može bezbedno primeniti i na `timestamp` kolonu: početak tekućeg meseca je uključen, dok je početak sledećeg isključen. Tako nema potrebe da se pogađa poslednji mogući čas poslednjeg dana, što je posebno važno kada kolona sadrži vreme ili preciznost manju od sekunde.

## Izveštaj 1: sve oktobarske porudžbine u Austinu

Prvi zadatak vraća ID porudžbine, datum, naziv dana, status i oznaku za proveru. `EXTRACT(DOW FROM order_date)` daje `0` za nedelju, `1` za ponedeljak, pa sve do `6` za subotu. Ovo numerisanje odgovara SQLite `strftime('%w', ...)`; PostgreSQL `EXTRACT(ISODOW ...)` koristi drugačiji raspored, od ponedeljka `1` do nedelje `7`.

```sql
SELECT
    o.order_id,
    o.order_date,
    CASE EXTRACT(DOW FROM o.order_date)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        ELSE 'Unknown'
    END AS weekday,
    o.status,
    CASE
        WHEN o.status IN ('Cancelled', 'Returned') THEN 'CHECK'
        ELSE ''
    END AS check_flag
FROM public.orders AS o
WHERE o.store_id = 1
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
ORDER BY o.order_date, o.order_id;
```

Prvi `CASE` je jednostavan `CASE`: izraz `EXTRACT(...)` poredi se sa numeričkim vrednostima `0`–`6`, pa se dobija ime dana. Drugi je pretraživani `CASE`: svaki red proverava da li je status u skupu problematičnih vrednosti. `ELSE ''` daje praznu oznaku za ostale statuse; `ELSE` je važno jer bez njega bi rezultat za ostale porudžbine bio `NULL`.

Sortiranje po `order_date`, a zatim po jedinstvenom `order_id`, daje stabilan i ponovljiv redosled čak i kada više porudžbina ima isti datum. Samo sortiranje po datumu ne određuje međusobni redosled porudžbina istog dana.

U početnoj kopiji upit vraća **12 porudžbina**. Dve dobijaju oznaku `CHECK`:

| `order_id` | `order_date` | `status`  | `check_flag` |
| ---------: | ------------ | --------- | ------------ |
|      13288 | 2026-10-03   | Cancelled | CHECK        |
|      13303 | 2026-10-06   | Returned  | CHECK        |

Oznaka je izvedena u rezultatu i ne menja status niti podatke u tabeli.

## Izveštaj 2: problematične porudžbine svih prodavnica

Zadatak traži oktobarske porudžbine sa statusom `Cancelled` ili `Returned`, uz isključenje redova čiji je `store_id` `NULL`. Glavno rešenje uključuje **sve prodavnice**, uključujući Austin:

```sql
SELECT
    o.order_id,
    o.store_id,
    o.order_date,
    o.status
FROM public.orders AS o
WHERE o.store_id IS NOT NULL
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
  AND o.status IN ('Cancelled', 'Returned')
ORDER BY o.store_id, o.order_date, o.order_id;
```

`store_id IS NOT NULL` nije isto što i `store_id <> 1`: prvi uslov uključuje Austin i svaku drugu poznatu prodavnicu, dok drugi izbacuje Austin. Redovi bez prodavnice ne pripadaju nijednoj grupi prodavnica i zato se eksplicitno isključuju.

Postoji neslaganje koje je važno primetiti u izvornom projektnom opisu: uvodni tekst govori o „drugim prodavnicama“, ali numerisani zadatak i priložena SQL vežba traže porudžbine iz **svih** prodavnica. Rešenje iznad prati precizno formulisani zadatak. Ako se pod „drugim prodavnicama“ misli striktno na prodavnice različite od Austina, dodaje se `AND o.store_id <> 1`; u ovoj kopiji tada se vraća pet redova umesto sedam.

Glavni upit vraća **7 redova**:

| `order_id` | `store_id` | `order_date` | `status`  |
| ---------: | ---------: | ------------ | --------- |
|      13288 |          1 | 2026-10-03   | Cancelled |
|      13303 |          1 | 2026-10-06   | Returned  |
|      13371 |          2 | 2026-10-21   | Cancelled |
|      13330 |          3 | 2026-10-12   | Cancelled |
|      13360 |          4 | 2026-10-19   | Cancelled |
|      13304 |          5 | 2026-10-06   | Cancelled |
|      13386 |          5 | 2026-10-25   | Cancelled |

Uslov za status i dalje vraća samo redove koje poslovni zahtev smatra problematičnim; `store_id IS NOT NULL` rešava odvojeno pitanje da li red može da se pripiše prodavnici. Nemoj zaključiti da je svaki kanal ili status vezan za određeni `store_id` ako takvo pravilo nije zapisano kao ograničenje šeme.

## Izveštaj 3: zbirni rezultat za Austin

Zbirni izveštaj koristi agregatne funkcije nad istim Austin-ovim oktobarskim skupom:

```sql
SELECT
    COUNT(*) AS order_count,
    COUNT(o.shipped_date) AS orders_with_shipped_date,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date
FROM public.orders AS o
WHERE o.store_id = 1
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01';
```

`COUNT(*)` broji sve redove koji zadovoljavaju `WHERE`, dok `COUNT(shipped_date)` broji samo redove u kojima `shipped_date` nije `NULL`. `MIN` i `MAX` nad datumom vraćaju najraniji i najkasniji datum, a ne tekstualno formatirane vrednosti.

Očekivani rezultat je **12 ukupno**, **11 sa datumom slanja**, od **2026-10-01** do **2026-10-30**. Nemoj preimenovati `orders_with_shipped_date` u „porudžbine sa statusom Shipped“: naziv kolone i uslov znače da se broji prisustvo datuma slanja, ne sadržaj `status`. U ovoj kopiji među porudžbinama sa datumom slanja nalaze se i statusi `Processing` i `Returned`, dok otkazana porudžbina nema datum slanja.

## Dodatak: isti izveštaji za Denver u septembru

Za dodatni zadatak koristi `store_id = 2` i poluotvoreni opseg `DATE '2026-09-01'` do, ali ne uključujući, `DATE '2026-10-01'`. Detaljni izveštaj zadržava isti `CASE` za dan i oznaku; upit za probleme zadržava iste statuse, a zbirni izveštaj zadržava iste agregate.

U početnoj kopiji Denver-ov septembarski izveštaj sadrži **19 porudžbina**, nijedna nije `Cancelled` ili `Returned`, a svih **19** ima `shipped_date`. Najraniji datum porudžbine je **2026-09-03**, a najkasniji **2026-09-30**. Nulti rezultat upita za problematične statuse je validan rezultat, a ne greška: agregatni upit i dalje vraća jedan zbirni red čak i kada njegov `COUNT` iznosi nula.

Kompletni SQL upiti za Austin, alternativno tumačenje „druge prodavnice“ i Denver nalaze se u [read-only SQL skripti](../sql/08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.sql).

## PostgreSQL razlika: datum nije tekst

SQLite projekat može da prikaže datum kao ISO tekst, ali PostgreSQL kolona `order_date` ima stvarni tip `date`. Zato ovaj tekstualni obrazac nije odgovarajući PostgreSQL filter:

```sql
SELECT order_id
FROM public.orders
WHERE order_date LIKE '10%';
```

U PostgreSQL-u ovaj izraz prijavljuje grešku zato što ne postoji operator `LIKE` za kombinaciju `date` i tekstualnog obrasca. Čak ni pretvaranje datuma u tekst radi provere prefiksa ne izražava jasno godinu i granice meseca. Za ceo oktobar koristi tipizovani datumski opseg; to je čitljivije, ispravno po tipu i pogodno za indeksiranje kolone bez funkcije ili konverzije nad njom.

Za preneti SQL koji treba temeljno usvojiti, važni su tačna granica perioda, `CASE`, filtriranje sa `IS NOT NULL`, stabilno sortiranje i razlika između `COUNT(*)` i `COUNT(kolona)`. SQLite-specifične razlike poput čuvanja datuma kao teksta treba razumeti praktično: ovde je dovoljno znati da PostgreSQL `date` omogućava direktna tipizovana poređenja i da `%w` numerisanje dana odgovara PostgreSQL `DOW`, a ne `ISODOW`.

## Provera i pokretanje

Najpre pokreni pojedinačne blokove iz SQL skripte pomoću **Run Selected Query** i uporedi brojeve redova i granične datume sa očekivanim rezultatima iznad. Skripta je read-only i namenjena je bazi `brightwater_postgresql_practice` na portu `5433`; za projekat nisu potrebni posebni `psql` meta-komande niti administrativni CLI fajl.

## Veza sa SQLAlchemy 2.0

SQLAlchemy izražava iste datumske granice Python objektima `datetime.date`; ne prosleđuje se tekstualni mesec i ne konvertuje se ORM kolona. `extract("dow", Order.order_date)` gradi PostgreSQL izraz za dan u sedmici, a jednostavan `case(value=..., whens=...)` mapira broj dana na ime. Pretraživani `case()` pravi oznaku statusa, dok `func.count()`, `func.count(Order.shipped_date)`, `func.min()` i `func.max()` odgovaraju SQL agregatima.

Kompletan read-only primer sa glavnim izveštajima i Denver dodatkom nalazi se u [SQLAlchemy skripti](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/09_project_1_the_october_store_report.py). Pokreni je iz korena repozitorijuma pomoću `.venv/bin/python` i `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners`; koristi postojeći `SessionLocal` i nemoj pozivati `Base.metadata.create_all()` nad kursnom bazom.
