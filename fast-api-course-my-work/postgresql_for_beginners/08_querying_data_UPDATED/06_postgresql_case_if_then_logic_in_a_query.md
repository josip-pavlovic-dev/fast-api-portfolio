# 06 — `CASE`: uslovna logika u PostgreSQL upitu

## Cilj lekcije

Tim za prodaju želi da svakom proizvodu dodeli cenovnu oznaku `Premium`, `Mid-range` ili `Budget`, da pojednostavi prikaz statusa porudžbine i da klasifikuje veličinu prodavnice. Ova lekcija pokazuje kako SQL `CASE` bira rezultat po uslovima, kako redosled grana utiče na rezultat, kako se obrađuje `NULL` i kako se pravi uslovno brojanje.

Lekcija je PostgreSQL par SQLite [lekcije 06](../../sqlite_for_beginners/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.md). Osnovna logika `CASE` prenosi se između dijalekata, dok se primeri prilagođavaju stvarnoj PostgreSQL Brightwater šemi: cene su `numeric`, datumi su `date`, a `COUNT(*) FILTER (WHERE ...)` pruža PostgreSQL način za uslovne agregate.

Prethodna PostgreSQL lekcija: [`ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`](./05_postgresql_order_by_limit_offset_and_distinct.md).

## 1. Bezbedno povezivanje

Primeri su samo za čitanje i ciljaju bazu `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Iz korena repozitorijuma poveži se ovako:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Pre izvršavanja potvrdi odredište:

```sql
SELECT current_database() AS database, current_setting('port') AS port;
```

SQL skripta je podeljena komentarima `-- @block`; u SQLTools-u koristi **Run Selected Query**, a iz `psql`-a možeš učitati datoteku pomoću `\i`. Poseban CLI fajl nije potreban jer lekcija ne uvodi nove `psql` meta-komande ni administrativne programe. Postavka read-only važi za SQLAlchemy `SessionLocal`; SQL skripta je sastavljena isključivo od `SELECT` upita.

## 2. `CASE` je izraz koji bira jednu vrednost

`CASE` je SQL izraz: za svaki red izračunava jednu vrednost na osnovu grana `WHEN`. To nije proceduralni `IF` blok i samo po sebi ne ažurira tabelu. Rezultat može biti kolona u `SELECT` listi ili deo drugog izraza.

Najčešći, pretraživani oblik je:

```sql
CASE
    WHEN uslov_1 THEN rezultat_1
    WHEN uslov_2 THEN rezultat_2
    ELSE podrazumevani_rezultat
END
```

PostgreSQL proverava grane redom i koristi rezultat prve grane čiji je uslov `TRUE`. Uslov koji je `FALSE` ili `UNKNOWN` ne bira granu, već se prelazi na sledeći `WHEN`. Ako nijedan uslov nije `TRUE`, vraća se `ELSE`; ako `ELSE` izostane, rezultat je `NULL`.

```mermaid
flowchart TD
    Start["Počni sa jednim redom"] --> Condition1{"Prvi WHEN je TRUE?"}
    Condition1 -->|Da| Result1["Vrati prvi THEN rezultat"]
    Condition1 -->|Ne| Condition2{"Sledeći WHEN je TRUE?"}
    Condition2 -->|Da| Result2["Vrati sledeći THEN rezultat"]
    Condition2 -->|Ne| Else{"Postoji ELSE?"}
    Else -->|Da| Default["Vrati ELSE rezultat"]
    Else -->|Ne| Null["Vrati NULL"]
```

Grane `THEN` i `ELSE` moraju imati tipove koje PostgreSQL može da usaglasi u jedan tip rezultata. U klasifikaciji proizvoda sve grane vraćaju tekst, pa je rezultat tekstualna oznaka. Ne možeš računati da će PostgreSQL vratiti jedan tip u jednom redu, a nepovezan tip u drugom; po potrebi koristi eksplicitni `CAST`.

## 3. Klasifikacija proizvoda po ceni

Poslovna pravila su: cena od `150.00` naviše je `Premium`, cena od `50.00` do ispod `150.00` je `Mid-range`, a niža poznata cena je `Budget`.

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 150.00 THEN 'Premium'
        WHEN unit_price >= 50.00 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_band
FROM public.products
ORDER BY unit_price DESC, product_id ASC;
```

U proveravanoj kopiji ima 60 proizvoda: 10 `Premium`, 18 `Mid-range` i 32 `Budget`. Najskuplji proizvod, `Teak Dining Table 6 Seat`, ima cenu `899.00` i dobija oznaku `Premium`. Cene su u PostgreSQL šemi tipa `numeric(10,2)`, pa se porede kao tačne decimalne vrednosti; SQLAlchemy primeri zato koriste Python `Decimal`, a ne `float`.

Druga grana ne mora posebno da navede `unit_price < 150.00`: do nje se stiže samo kada prva grana nije `TRUE`. Za poznatu cenu to znači da je ispod 150. Ipak, kada je precizno izražavanje poslovnog pravila važnije od sažetosti, možeš napisati oba kraja raspona.

U stvarnoj Brightwater šemi `unit_price` je obavezan (`NOT NULL`), pa `ELSE 'Budget'` ne klasifikuje nedostajuću cenu. Ako se izraz prenese na nullable kolonu u drugoj šemi, nedostajuća vrednost neće zadovoljiti numeričke uslove i dospela bi u `ELSE`; dodaj eksplicitni `WHEN cena IS NULL` ako takav podatak treba posebno označiti.

### Proveri granične vrednosti

U trenutnom skupu nema proizvoda tačno po ceni 50 ili 150. Granične slučajeve zato proveravamo nad privremenim skupom koji postoji samo tokom ovog upita:

```sql
WITH sample_prices(price) AS (
    VALUES
        (49.99::numeric),
        (50.00::numeric),
        (149.99::numeric),
        (150.00::numeric),
        (NULL::numeric)
)
SELECT
    price,
    CASE
        WHEN price IS NULL THEN 'Unknown'
        WHEN price >= 150.00 THEN 'Premium'
        WHEN price >= 50.00 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_band
FROM sample_prices
ORDER BY price ASC NULLS LAST;
```

Rezultati su `49.99 → Budget`, `50.00 → Mid-range`, `149.99 → Mid-range`, `150.00 → Premium` i `NULL → Unknown`. `VALUES` unutar CTE-ja pravi mali skup redova samo za upit; ne kreira niti menja trajnu tabelu. Tipizovani `NULL::numeric` eksplicitno kaže koji tip treba koristiti za nedostajuću testnu cenu.

## 4. Zašto je redosled `WHEN` grana važan

Ovaj upit namerno stavlja širi uslov pre užeg:

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 50.00 THEN 'Mid-range'
        WHEN unit_price >= 150.00 THEN 'Premium'
        ELSE 'Budget'
    END AS wrong_price_band
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

Cena `899.00` zadovoljava oba uslova, ali se bira prva grana `unit_price >= 50.00`, pa se proizvod pogrešno označi kao `Mid-range`. Druga grana je nedostižna za sve cene od 150 naviše, jer su te cene već prošle kroz prvu granu.

Kod preklapajućih uslova napiši grane redosledom koji predstavlja željeni poslovni prioritet. Za navedene pragove prvo proveri uži, viši opseg (`>= 150`), pa zatim niži (`>= 50`). Možeš i eksplicitno navesti oba kraja srednjeg raspona (`>= 50 AND < 150`); tada proveri da su granice uključive ili isključive upravo onako kako poslovno pravilo zahteva.

## 5. Jednostavan `CASE`: poredi jednu vrednost

Kada se jedna kolona poredi sa više konkretnih vrednosti, može se koristiti jednostavan oblik:

```sql
SELECT
    order_id,
    order_date,
    status,
    CASE status
        WHEN 'Delivered' THEN 'Done'
        WHEN 'Cancelled' THEN 'Problem'
        WHEN 'Returned' THEN 'Problem'
        ELSE 'In progress'
    END AS stage
FROM public.orders
WHERE order_date >= DATE '2026-10-25'
ORDER BY order_date, order_id;
```

`CASE status` poredi `status` redom sa svakom vrednošću posle `WHEN`. U proveravanoj kopiji upit vraća 31 porudžbinu od `2026-10-25` do `2026-10-31`. Kolona `order_date` je u PostgreSQL-u tipa `date`, pa `DATE '2026-10-25'` eksplicitno predstavlja datum, umesto da se oslanja na implicitnu konverziju teksta.

Ovde `Delivered` postaje `Done`, a `Cancelled` i `Returned` postaju `Problem`. Ovaj primer namerno koristi šire `ELSE 'In progress'`, što grupiše `Processing`, `Shipped` i svaki budući, nepoznati status. Ako nepoznatu vrednost treba otkriti, napiši sve poznate statuse izričito:

```sql
CASE
    WHEN status = 'Delivered' THEN 'Done'
    WHEN status IN ('Cancelled', 'Returned') THEN 'Problem'
    WHEN status IN ('Processing', 'Shipped') THEN 'In progress'
    ELSE 'Unknown status'
END
```

Prvi upit prikazuje jednostavan oblik `CASE`; drugi je pretraživani oblik jer svaka grana može imati drugačiji uslov. Jednostavan oblik pogodan je za poređenje jedne vrednosti, dok je pretraživani oblik fleksibilniji za opsege, više kolona i `IS NULL`.

## 6. `CASE` i `NULL`

Poređenje `NULL` sa običnom vrednošću ne daje `TRUE`, već `UNKNOWN`, pa se takva `WHEN` grana ne bira. Jednostavan `CASE` koristi poređenje vrednosti i zato `WHEN NULL` ne pronalazi `NULL`; za proveru nedostajuće vrednosti koristi pretraživani oblik sa `IS NULL`:

```sql
SELECT
    CASE NULL::text
        WHEN NULL::text THEN 'matched'
        ELSE 'no match'
    END AS simple_case_null,
    CASE
        WHEN NULL::text IS NULL THEN 'matched'
        ELSE 'no match'
    END AS searched_case_null;
```

Prva kolona daje `no match`, a druga `matched`. Ovaj primer prati tro-vrednosnu logiku obrađenu u prethodnoj [lekciji o `NULL`](./04_postgresql_null_the_missing_value.md).

Ako izostaviš `ELSE`, svi redovi koji ne zadovolje nijedan `WHEN` dobijaju `NULL`. Izostavljanje može biti namerno, na primer kada želiš vrednost samo za izabranu kategoriju:

```sql
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft >= 12000 THEN 'Large'
    END AS large_only
FROM public.stores
ORDER BY store_id;
```

Samo velike prodavnice dobijaju tekst `Large`; sve ostale, uključujući red bez poznate površine, dobijaju `NULL`. I sama izabrana grana `THEN` može vratiti `NULL`.

## 7. Vežba: klasifikacija veličine prodavnice

Pravila za površinu su: `NULL` znači `Unknown`, najmanje 12000 kvadratnih stopa znači `Large`, najmanje 10000 znači `Medium`, a manja poznata površina znači `Small`.

```sql
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft IS NULL THEN 'Unknown'
        WHEN sq_ft >= 12000 THEN 'Large'
        WHEN sq_ft >= 10000 THEN 'Medium'
        ELSE 'Small'
    END AS size_band
FROM public.stores
ORDER BY store_id;
```

Trenutni rezultat je: Austin `12000 → Large`, Denver `10500 → Medium`, Boston `9800 → Small`, Portland `11200 → Medium`, Atlanta `13500 → Large` i Chicago `NULL → Unknown`. Pragovi koriste `>=`, zato vrednost tačno 12000 pripada grupi `Large`, a vrednost tačno 10000 grupi `Medium`. Provera `sq_ft IS NULL` je poslovno pravilo koje je jasno izdvojeno pre numeričkih pragova.

## 8. `CASE` unutar agregata

`COUNT(izraz)` broji samo rezultate koji nisu `NULL`. Zato je prazan `ELSE` koristan u uslovnom brojanju:

```sql
SELECT
    COUNT(*) AS all_products,
    COUNT(CASE WHEN unit_price >= 150.00 THEN 1 END) AS premium_case_count,
    COUNT(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END) AS incorrect_count,
    COUNT(*) FILTER (WHERE unit_price >= 150.00) AS premium_filter_count
FROM public.products;
```

Rezultati su `60`, `10`, `60` i `10`. U pravilnom `COUNT(CASE ...)` izraz vraća `1` za premium proizvod, a implicitni `ELSE NULL` za ostale; `COUNT` preskače te `NULL` vrednosti. Pogrešna verzija vraća `1` ili `0`, a oba broja nisu `NULL`, pa broji svih 60 proizvoda.

`FILTER (WHERE ...)` je standardizovana SQL sintaksa koju PostgreSQL podržava i često je preglednija za uslovni agregat: ona filtrira ulaz samo za taj agregat, ne uklanja redove iz celog upita. `CASE` unutar agregata je široko prenosiv obrazac i koristan kada se rezultat grane računa, sabira ili koristi kao kategorija.

Prazan ulaz pravi važan rubni slučaj:

```sql
SELECT
    COUNT(*) AS rows_in_empty_input,
    COUNT(*) FILTER (WHERE unit_price >= 150.00) AS premium_count,
    SUM(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END) AS sum_case_count,
    COALESCE(SUM(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END), 0)
        AS sum_case_count_or_zero
FROM public.products
WHERE unit_price < 0;
```

Rezultat je `0`, `0`, `NULL`, `0`. `COUNT` nad praznim ulazom vraća nulu, a `SUM` nema nijednu vrednost koju bi sabrao i vraća `NULL`; `COALESCE` eksplicitno menja taj `NULL` u nulu. To je odluka o prikazu ili poslovnom značenju, ne promena podataka.

## 9. PostgreSQL tipovi i granice odgovornosti

U SQLite-u pojedine grane izraza mogu zadržati različite klase skladištenja. PostgreSQL određuje jedan zajednički tip rezultata izraza `CASE`, zato tipovi `THEN` i `ELSE` grana moraju biti međusobno usaglasivi ili eksplicitno konvertovani. Tekstualne oznake iz ove lekcije sve su tekst; cene ostaju `numeric`, a datumski filter poredi vrednosti tipa `date`.

`CASE` u `SELECT` upitu menja samo vrednost prikazanu u tom rezultatu. Ne ažurira cenu, status ili površinu u tabeli. Redosled `WHEN` grana određuje izabranu oznaku, dok `ORDER BY` određuje redosled redova; to su dve odvojene stvari.

## 10. Provera razumevanja

1. Da li `CASE` u ovim `SELECT` primerima menja podatke u tabeli? Ne, samo izračunava vrednost rezultata.
2. Šta se dešava ako više `WHEN` uslova važi? Bira se prvi uslov koji je `TRUE`.
3. Gde pripada cena tačno `150.00` i zašto? U `Premium`, jer prva grana koristi `>= 150.00`.
4. Zašto `unit_price >= 50` pre `unit_price >= 150` daje pogrešnu klasifikaciju? Prvi, širi uslov obuhvati i skuplje proizvode.
5. Šta jednostavan `CASE` radi sa `WHEN NULL` i kako se ispravno proverava nedostajuća vrednost? Koristi `WHEN kolona IS NULL` u pretraživanom obliku.
6. Zašto `COUNT(CASE WHEN uslov THEN 1 ELSE 0 END)` broji sve redove? I `1` i `0` su vrednosti koje `COUNT` broji.
7. Koja je razlika između `COUNT` i `SUM` nad praznim ulazom? `COUNT` vraća `0`, a `SUM` `NULL`.
8. Zašto je korisno izdvojiti `ELSE 'Unknown status'` umesto da svaki neprepoznat status zovemo `In progress`? Tako buduće ili neočekivane vrednosti ne prolaze neprimećeno.

Samostalno: dodaj oznaku `Known` za prodavnice sa unetom površinom i `Unknown` za `NULL`; zatim klasifikuj statuse tako da `Shipped` bude odvojen od `Processing`, a nepoznat status bude `Unknown status`.

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer [06_case_if_then_logic_in_a_query.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/06_case_if_then_logic_in_a_query.py) koristi postojeće PostgreSQL Brightwater modele i read-only `SessionLocal`. SQLAlchemy funkcija `case()` gradi SQL `CASE`; svaki par `(uslov, rezultat)` odgovara grani `WHEN ... THEN ...`, a `else_=` odgovara `ELSE`.

```python
price_band = case(
    (Product.unit_price >= Decimal("150.00"), "Premium"),
    (Product.unit_price >= Decimal("50.00"), "Mid-range"),
    else_="Budget",
).label("price_band")
```

Za jednostavan oblik prosledi mapu u `case()` i kolonu preko `value=Order.status`. Za `NULL` koristi SQLAlchemy uslov `Store.sq_ft.is_(None)`, ne Python izraz `Store.sq_ft is None`. Cena je PostgreSQL `numeric`, zato Python pragove prosleđuj kao `Decimal`; za `order_date` koristi Python `date` objekat.

Uslovni broj može se izraziti sa `func.count(case(...))`, dok `func.count().filter(uslov)` gradi PostgreSQL `FILTER (WHERE ...)`. Svi primeri u Python skripti samo čitaju postojeće redove; ne pokreći `Base.metadata.create_all()` niti bilo koju DDL/DML operaciju nad kursnom bazom.
