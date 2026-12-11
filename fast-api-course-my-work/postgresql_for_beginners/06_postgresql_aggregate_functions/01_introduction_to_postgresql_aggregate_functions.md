# 01. Uvod u PostgreSQL agregatne funkcije

Ova lekcija uvodi agregatne funkcije u PostgreSQL-u, pokazuje kako se vrednosti računaju nad celom tabelom ili grupama redova i povezuje to ponašanje sa SQLite-om i SQLAlchemy-jem 2.0. Primeri koriste read-only bazu `chinook_postgresql_practice` na portu `5433`; za osnove agregata pogledaj i [SQLite uvodnu lekciju](../../sqlite_for_beginners/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.md).

## Ciljevi lekcije

- Razumeti da agregatna funkcija sažima više ulaznih vrednosti u jednu izlaznu vrednost.
- Razlikovati upit koji vraća jedan zbirni rezultat od upita koji računa zaseban rezultat za svaku grupu.
- Objasniti kako `COUNT(*)`, `COUNT(izraz)`, `NULL`, prazan skup i `DISTINCT` utiču na rezultat.
- Prepoznati tipove rezultata i numeričko ponašanje PostgreSQL agregata, umesto da se pretpostave pravila SQLite-a.
- Razumeti zašto spajanje tabela može promeniti broj redova nad kojima agregat radi.
- Prepoznati ulogu SQLAlchemy `func` izraza u sastavljanju agregatnih upita.

## 1. Šta je agregatna funkcija?

Agregatna funkcija prima vrednosti iz više redova i izračunava jedan rezultat iz njih. Taj rezultat može opisivati ceo skup redova iz upita ili jednu grupu redova koju je napravio `GROUP BY`; zato se agregati koriste za brojanje, sabiranje, proseke, krajnje vrednosti i sažimanje teksta.

U ovom kursu najčešće ćemo koristiti sledeće PostgreSQL agregate:

| Agregat                        | Šta računa                                         | Važna napomena                                                     |
| ------------------------------ | -------------------------------------------------- | ------------------------------------------------------------------ |
| `COUNT(*)`                     | Broj ulaznih redova                                | Broji redove bez obzira na to da li pojedine kolone sadrže `NULL`. |
| `COUNT(izraz)`                 | Broj redova u kojima je izraz različit od `NULL`   | Ne broji redove čiji je izraz `NULL`.                              |
| `COUNT(DISTINCT izraz)`        | Broj različitih, nepraznih vrednosti izraza        | Duplikati se uklanjaju samo za računanje tog argumenta.            |
| `AVG(izraz)`                   | Aritmetičku sredinu nepraznih numeričkih vrednosti | Tip rezultata zavisi od tipa ulaznog izraza.                       |
| `SUM(izraz)`                   | Zbir nepraznih numeričkih vrednosti                | Za prazan ulazni skup rezultat je `NULL`, ne nula.                 |
| `MIN(izraz)` / `MAX(izraz)`    | Najmanju / najveću nepraznu vrednost               | Poređenje zavisi od tipa i njegovih pravila sortiranja.            |
| `STRING_AGG(izraz, separator)` | Tekst nastao spajanjem nepraznih vrednosti         | Redosled elemenata treba zadati unutar agregata ako je važan.      |

Ovo su agregati, a ne obični izrazi koji se računaju nezavisno za svaki red. Na primer, `total * 1.1` može proizvesti jednu vrednost za svaki račun, dok `SUM(total)` sažima vrednosti svih računa u jedan zbir.

## 2. Agregiranje cele tabele

Ako agregatni upit nema `GROUP BY`, PostgreSQL računa agregate nad jednim skupom ulaznih redova i vraća jedan zbirni red. U sledećem primeru se `public.invoices` odnosi na tabelu računa u šemi `public`, a `total` je iznos pojedinačnog računa:

```sql
SELECT
    COUNT(*) AS invoice_count,
    COUNT(total) AS non_null_totals,
    COUNT(DISTINCT total) AS distinct_total_values,
    SUM(total) AS total_amount,
    AVG(total) AS average_amount,
    MIN(total) AS minimum_amount,
    MAX(total) AS maximum_amount
FROM public.invoices;
```

U trenutnoj kopiji Chinook baze ovaj upit vraća 412 računa, 412 nepraznih iznosa, 23 različite vrednosti iznosa, zbir `2328.60`, prosek `5.6519417475728155`, minimum `0.99` i maksimum `25.86`. Vrednosti su proverene nad PostgreSQL bazom; nemoj ih tretirati kao nepromenljive ako se podaci radne kopije kasnije izmene.

`COUNT(*)` broji redove koji su ostali posle `FROM`, spajanja i `WHERE`, a `COUNT(total)` broji samo redove čiji je `total` različit od `NULL`. U ovoj tabeli svi računi imaju iznos pa su rezultati jednaki, ali to nije pravilo koje važi za svaku tabelu ili izraz.

`COUNT(DISTINCT total)` broji različite iznose, ne različite račune. Ako 50 računa ima isti iznos, oni doprinose sa 50 redova u `COUNT(*)`, ali sa samo jednom vrednošću u `COUNT(DISTINCT total)`. `DISTINCT` unutar agregata menja skup vrednosti koje taj agregat obrađuje, a ne broj redova koji vraća upit.

Kada se doda `WHERE`, redovi se prvo filtriraju, a agregat se računa nad preostalim redovima. Na primer, `WHERE invoice_date >= DATE '2024-01-01'` bi ostavio samo račune od izabranog datuma nadalje; agregatni rezultat bi i dalje bio jedan zbirni red, čak i ako nijedan red ne zadovolji uslov.

## 3. Grupisanje rezultata

`GROUP BY` deli ulazne redove u grupe na osnovu jedne ili više kolona. Agregat se tada računa zasebno za svaku grupu, a rezultat obično sadrži jedan red po grupi.

```sql
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total,
    AVG(total) AS average_invoice
FROM public.invoices
GROUP BY billing_country
ORDER BY invoice_count DESC, billing_country
LIMIT 5;
```

Najvećih pet grupa u trenutnoj kopiji su `USA` sa 91 računom i zbirom `523.06`, `Canada` sa 56 računa i zbirom `303.96`, `Brazil` i `France` sa po 35 računa i `Germany` sa 28 računa. `ORDER BY` je potreban zato što grupisanje samo po sebi ne obećava redosled izlaznih redova; `LIMIT 5` bira prvih pet tek nakon što je redosled definisan.

U PostgreSQL-u kolona u `SELECT` listi koja nije argument agregata uglavnom mora biti navedena u `GROUP BY` izrazu, osim kada PostgreSQL može dokazati odgovarajuću funkcionalnu zavisnost. Na primer, `billing_country` u prethodnom upitu označava grupu kojoj svaki zbir pripada. SQLite u nekim agregatnim upitima dopušta negrupisane kolone i može vratiti vrednost koja ne predstavlja jasno definisanu vrednost cele grupe; zato takav upit nije bezbedan obrazac za prenos između sistema.

Upit se može čitati kao niz faza: `FROM` i `JOIN` stvaraju ulazne redove, `WHERE` ih filtrira, `GROUP BY` formira grupe, agregati računaju vrednosti, a `HAVING` uklanja cele grupe. `SELECT` određuje izlazne kolone, dok `ORDER BY` uređuje već izračunate rezultate.

```mermaid
flowchart LR
    Source["FROM i JOIN"] --> Filter["WHERE: filtriranje redova"]
    Filter --> Global["Bez GROUP BY: jedan ulazni skup"]
    Filter --> Group["GROUP BY: više grupa"]
    Global --> Aggregate["Agregati računaju vrednosti"]
    Group --> Aggregate
    Aggregate --> Having["HAVING: filtriranje grupa"]
    Having --> Output["Rezultat: jedan red po skupu ili grupi"]
```

`WHERE` i `HAVING` zato nisu zamenljivi. `WHERE total >= 10` uklanja pojedinačne račune pre računanja broja i zbira, dok `HAVING COUNT(*) >= 5` zadržava samo države čija formirana grupa ima najmanje pet računa:

```sql
SELECT billing_country, COUNT(*) AS invoice_count
FROM public.invoices
WHERE total >= 10
GROUP BY billing_country
HAVING COUNT(*) >= 5
ORDER BY invoice_count DESC;
```

Ovaj primer je samo pregled uloge `HAVING`; detaljna lekcija za `GROUP BY` i posebna lekcija za `HAVING` obrađuju sintaksu, ograničenja i složenije slučajeve.

## 4. `NULL` i prazan skup

`NULL` označava nedostajuću ili nepoznatu vrednost i nije isto što i nula, prazan tekst ili `FALSE`. Za agregate iz ove lekcije, `COUNT(*)` broji redove, dok `COUNT(izraz)` i numerički agregati kao što su `AVG`, `SUM`, `MIN` i `MAX` zanemaruju ulazne vrednosti koje su `NULL`; `STRING_AGG` takođe ne dodaje `NULL` tekstualne vrednosti u rezultat.

```sql
WITH sample(value) AS (
    VALUES (10::numeric), (20::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    SUM(value) AS value_sum,
    AVG(value) AS value_average,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM sample;
```

Rezultat ima tri ulazna reda, dve neprazne vrednosti, zbir `30`, prosek `15`, minimum `10` i maksimum `20`. `NULL` nije zamenjen nulom: jednostavno nije učestvovao u tim računanjima. Ovo je često poželjno, ali ako poslovno značenje zahteva da nedostajuća vrednost bude tretirana kao nula, zamena mora biti eksplicitna i pažljivo odabrana.

Za prazan ulazni skup, agregatni upit bez `GROUP BY` i dalje vraća jedan zbirni red. `COUNT(*)` i `COUNT(izraz)` u tom redu imaju vrednost `0`, dok `SUM`, `AVG`, `MIN`, `MAX` i `STRING_AGG` nemaju vrednost i vraćaju `NULL`:

```sql
SELECT
    COUNT(*) AS input_rows,
    COUNT(total) AS non_null_totals,
    SUM(total) AS total_sum,
    AVG(total) AS average_total,
    MIN(total) AS minimum_total,
    MAX(total) AS maximum_total
FROM public.invoices
WHERE FALSE;
```

Nasuprot tome, upit koji ima `GROUP BY` i nema ulazne redove nema nijednu grupu, pa vraća nula redova, a ne jedan red sa nulama ili `NULL` vrednostima. Ako je nula odgovarajuća poslovna vrednost za prazan zbir, PostgreSQL izraz `COALESCE(SUM(total), 0::numeric)` omogućava da se ta zamena jasno zapiše; ne treba je dodavati mehanički ako „nema podataka“ i „zbir je nula“ znače različite stvari.

## 5. PostgreSQL tipovi rezultata i razlike u odnosu na SQLite

U PostgreSQL-u tip izraza je važan deo rezultata. `COUNT(*)` vraća `bigint`; `SUM(integer)` vraća `bigint`; `SUM(numeric)` i `AVG(numeric)` vraćaju `numeric`; `AVG(integer)` takođe vraća `numeric`; `MIN` i `MAX` zadržavaju tip ulaznog izraza. Za tekstualne argumente `STRING_AGG(text, text)` vraća `text`. U ovoj bazi je `invoices.total` tipa `numeric(10, 2)`, pa su `SUM(total)` i `AVG(total)` tipa `numeric`, a SQLAlchemy ga mapira na Python `Decimal`.

Za konkretne upite PostgreSQL to može proveriti `pg_typeof()`:

```sql
SELECT
    pg_typeof(COUNT(*)) AS count_type,
    pg_typeof(SUM(1::integer)) AS integer_sum_type,
    pg_typeof(AVG(1::integer)) AS integer_average_type,
    pg_typeof(SUM(1::numeric)) AS numeric_sum_type,
    pg_typeof(AVG(1::numeric)) AS numeric_average_type;
```

`numeric` je tip za decimalne vrednosti sa tačnom decimalnom aritmetikom, što je korisno za novčane iznose; tačan decimalni tip ne znači da prosek uvek ima konačan broj decimalnih mesta, pa PostgreSQL može prikazati mnogo cifara. `real` i `double precision` su tipovi sa pokretnim zarezom i imaju drugačija pravila preciznosti i tipova rezultata. Zato poređenje rezultata treba da uzme u obzir i tip ulaza i tip koji vraća agregat, a ne samo broj prikazan u terminalu.

SQLite ima dinamičnije tipiziranje u uobičajenim tabelama i njegova `AVG()` pravila za ulaz koji se ne može protumačiti kao broj nisu ista kao PostgreSQL pravila. PostgreSQL kolona `numeric` ima definisan tip, a pogrešan tekstualni ulaz se ne tretira tiho kao nula. SQLite takođe ima agregat `TOTAL()`, dok PostgreSQL nema funkciju tog imena; `COALESCE(SUM(vrednost), 0::numeric)` može izraziti željeni podrazumevani rezultat, ali nije potpuno isto što i SQLite `TOTAL()` jer se razlikuju tip i numerička semantika.

SQLite `GROUP_CONCAT(vrednost, separator)` i PostgreSQL `STRING_AGG(vrednost, separator)` rešavaju sličan zadatak, ali funkcije nemaju isto ime. Ako je redosled spojenih vrednosti važan, PostgreSQL redosled zadaje unutar agregata, na primer `STRING_AGG(title, ', ' ORDER BY title)`; spoljašnji `ORDER BY` uređuje izlazne redove i sam po sebi ne uređuje tekstualne vrednosti unutar svakog rezultata.

## 6. Agregati posle `JOIN`-a

Agregat radi nad redovima koje proizvodi ostatak upita, uključujući redove nastale spajanjem tabela. U relaciji jedan-prema-više jedan red iz roditeljske tabele može se ponoviti za više povezanih redova, pa `COUNT(*)` posle spajanja broji redove spoja, a ne automatski jedinstvene roditeljske zapise.

```sql
SELECT
    COUNT(*) AS track_album_pairs,
    COUNT(DISTINCT t.track_id) AS distinct_tracks,
    COUNT(DISTINCT a.album_id) AS distinct_albums
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id;
```

U trenutnoj bazi ovaj spoj daje 3503 redova parova numera i albuma, 3503 različite numere i 347 različitih albuma. `COUNT(*)` odgovara broju redova rezultata spoja, a `COUNT(DISTINCT a.album_id)` broji svaki album samo jednom. Isto ponavljanje može naduvati i `SUM()` ako se sabira vrednost roditeljske tabele nakon povezivanja sa više dece; treba unapred odrediti koju jedinicu poslovnog značenja zbir treba da broji.

## 7. Povezivanje sa SQLAlchemy 2.0

SQLAlchemy `func` je prostor imena za izgradnju SQL funkcija, a `select()` sastavlja upit. Engine koristi PostgreSQL dijalekt, koji generiše PostgreSQL SQL; SQLAlchemy ne uklanja razlike između PostgreSQL `STRING_AGG()` i SQLite `GROUP_CONCAT()`, niti menja značenje agregata samo zato što je upit napisan u Python-u.

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.models import Invoice

invoice_summary = select(
    func.count().label("invoice_count"),
    func.count(Invoice.total).label("non_null_totals"),
    func.count(func.distinct(Invoice.total)).label("distinct_total_values"),
    func.sum(Invoice.total).label("total_amount"),
    func.avg(Invoice.total).label("average_amount"),
).select_from(Invoice)

country_summary = (
    select(
        Invoice.billing_country,
        func.count().label("invoice_count"),
        func.sum(Invoice.total).label("invoice_total"),
    )
    .group_by(Invoice.billing_country)
    .order_by(func.count().desc(), Invoice.billing_country)
    .limit(5)
)
```

`func.count()` predstavlja `COUNT(*)`, a `func.count(Invoice.total)` predstavlja broj nepraznih vrednosti te kolone. `.group_by()` i `.having()` sastavljaju odgovarajuće SQL klauzule; `.where()` filtrira ulazne redove, dok `.having()` filtrira grupe. Model `Invoice.total` koristi SQLAlchemy `Numeric(10, 2)` i Python `Decimal`, što čuva semantiku PostgreSQL `numeric` kolone.

Pokretljivi primer sa oba upita nalazi se u [SQLAlchemy playground skripti](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/01_aggregate_functions.py). Ona koristi `SessionLocal`, čije transakcije su podešene kao read-only; u ovoj vežbi ne pozivaj `Base.metadata.create_all()` niti menjaj bazu.

## Najvažnije za poneti

- Agregat sažima ulazne redove, a `GROUP BY` određuje da li se rezultat računa jednom ili zasebno po grupi.
- `COUNT(*)` broji redove; `COUNT(izraz)` i `COUNT(DISTINCT izraz)` broje neprazne vrednosti, uz uklanjanje duplikata u drugom slučaju.
- Većina agregata iz ove lekcije zanemaruje `NULL`; prazan ulaz daje `0` za `COUNT`, ali `NULL` za `SUM`, `AVG`, `MIN`, `MAX` i `STRING_AGG`.
- PostgreSQL tipovi rezultata su određeni preopterećenjem funkcije i tipom ulaznog izraza; proveri ih umesto da pretpostavljaš SQLite ponašanje.
- Posle `JOIN`-a prvo proveri šta predstavlja jedan ulazni red agregata, jer spajanje može umnožiti vrednosti.
- `WHERE` filtrira redove pre grupisanja, `HAVING` filtrira grupe, a `ORDER BY` je potreban kada je redosled rezultata bitan.

## Izvori i sledeći koraci

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Built-in Aggregate Functions](https://www.sqlite.org/lang_aggfunc.html)
- [SQLAlchemy 2.0: SQL and Generic Functions](https://docs.sqlalchemy.org/en/20/core/functions.html)
- [Read-only SQL vežbe za ovu lekciju](../sql/06_postgresql_aggregate_functions/01_introduction_to_postgresql_aggregate_functions.sql)

Sledeća lekcija iz oblasti obrađuje `AVG()` detaljnije, uključujući tip ulazne kolone, preciznost rezultata i obradu `NULL` vrednosti.
