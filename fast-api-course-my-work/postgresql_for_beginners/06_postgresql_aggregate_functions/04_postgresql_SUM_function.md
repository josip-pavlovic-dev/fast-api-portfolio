# 04. PostgreSQL funkcija `SUM()`

`SUM()` sabira vrednosti iz jednog ili više redova. Ova lekcija se nadovezuje na [uvod u agregatne funkcije](./01_introduction_to_postgresql_aggregate_functions.md), [`AVG()`](./02_postgresql_AVG_function.md) i [`COUNT()`](./03_postgresql_COUNT_function.md), a fokusira se na tip rezultata, celobrojno deljenje, preciznost, `NULL`, `DISTINCT` i sabiranje nakon `JOIN`-a. Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`.

## Ciljevi lekcije

- Razumeti da `SUM()` sabira sve nenulte ulazne vrednosti izraza i uključuje ponovljene vrednosti podrazumevano.
- Proveriti kako PostgreSQL bira tip rezultata za `smallint`, `integer`, `bigint`, `numeric` i tipove sa pokretnim zarezom.
- Bez gubitka decimalnog dela konvertovati zbir milisekundi u minute.
- Razlikovati prazan skup, vrednosti `NULL`, nulu i `COALESCE()` nad rezultatom.
- Razumeti razliku između `SUM(ALL ...)` i `SUM(DISTINCT ...)`, kao i posledice filtriranja i `JOIN`-a.
- Povezati `SUM()` sa SQLAlchemy 2.0 i tipovima Python `int` i `Decimal`.

## 1. Sintaksa i osnovni zbir

Osnovna sintaksa je `SUM([ALL | DISTINCT] izraz)`. `ALL` uključuje svaku ulaznu vrednost i podrazumevano je ponašanje, pa se obično izostavlja; `DISTINCT` uklanja ponovljene nenulte vrednosti izraza pre sabiranja. `SUM()` zahteva izraz koji se sabira i nema oblik `SUM(*)`.

Agregat se primenjuje nakon što upit odredi ulazne redove. Uz `GROUP BY`, isti postupak se ponavlja odvojeno za svaku grupu:

```mermaid
flowchart LR
    A[Redovi iz FROM i JOIN] --> B[WHERE zadržava odgovarajuće redove]
    B --> C[Formiraj jednu grupu ili GROUP BY grupe]
    C --> D[Izračunaj SUM izraz po redu]
    D --> E[Preskoči NULL vrednosti]
    E --> F[Saberi preostale vrednosti]
    F --> G[Vrati zbir za svaku grupu]
```

Bez `GROUP BY`, PostgreSQL sabira vrednosti svih redova koji su preživeli `FROM`, spajanja i `WHERE`, a zatim vraća jedan zbirni rezultat:

```sql
SELECT
    COUNT(*) AS invoice_rows,
    COUNT(total) AS non_null_totals,
    SUM(total) AS invoice_total,
    pg_typeof(SUM(total)) AS sum_type
FROM public.invoices;
```

U trenutnoj kopiji upit vraća 412 redova, 412 nenultih iznosa, zbir `2328.60` i tip rezultata `numeric`. Dva računa sa istim iznosom i dalje su dva računa i oba iznosa učestvuju u zbiru.

`COUNT()` u ovom upitu je pomoćna provera broja ulaznih redova i vrednosti; formula zbira je samo `SUM(total)`. Ako vrednost `total` može biti `NULL`, `SUM(total)` sabira samo poznate iznose, dok `COUNT(total)` pokazuje koliko je vrednosti zaista učestvovalo.

## 2. Zbir po albumu i konverzija milisekundi u minute

Trajanje numera čuva se u `public.tracks.milliseconds`. Sledeći upit sabira trajanje po albumu i prikazuje i skraćene cele minute i precizniji zbir zaokružen na dve decimale:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count,
    SUM(milliseconds) AS total_milliseconds,
    SUM(milliseconds) / 60000 AS whole_minutes,
    ROUND(SUM(milliseconds) / 60000.0, 2) AS precise_minutes
FROM public.tracks
GROUP BY album_id
ORDER BY album_id
LIMIT 5;
```

Za album `1` zbir je `2400415` milisekundi; deljenje celim brojem `60000` daje `40`, dok deljenje decimalnim literalom `60000.0` i zaokruživanje daje `40.01` minuta. Album `2` ima `342562` milisekundi, pa se prikazuje `5` celih minuta ili `5.71` minuta sa decimalnim deljenjem. `ORDER BY` određuje redosled grupa, a `LIMIT 5` ograničava prikaz na prvih pet albuma.

U PostgreSQL-u `SUM(integer)` vraća `bigint`. Izraz `SUM(milliseconds) / 60000` zato deli dva celobrojna tipa i odbacuje decimalni deo. Decimalni literal `60000.0` je tipa `numeric`, pa izraz deli zbir bez celobrojnog skraćivanja; `ROUND(..., 2)` zatim zaokružuje ukupan rezultat. Prvo saberi milisekunde, pa konvertuj zbir: nemoj zaokružiti ili skratiti svako trajanje pre sabiranja ako to nije namerno pravilo.

`ROUND(numeric, 2)` vraća numeričku vrednost tipa `numeric`; ne pretvara rezultat u tekst za prikaz. Ako je potreban fiksan broj završnih nula, formatiranje je poseban korak u SQL klijentu ili aplikaciji.

## 3. PostgreSQL tipovi rezultata i celobrojni opseg

PostgreSQL bira tip rezultata `SUM()` prema tipu ulaznog izraza. U ovom kursu najvažniji slučajevi su:

| Tip ulaza          | Tip rezultata `SUM()` | Praktična posledica                                                       |
| ------------------ | --------------------- | ------------------------------------------------------------------------- |
| `smallint`         | `bigint`              | Rezultat ima veći celobrojni opseg od `smallint`.                         |
| `integer`          | `bigint`              | Zbir može preći opseg `integer` vrednosti, a da rezultat ostane ispravan. |
| `bigint`           | `numeric`             | Zbir se računa u `numeric`, pa može preći opseg `bigint`.                 |
| `numeric`          | `numeric`             | Zadržava se decimalna aritmetika, pogodna za novčane iznose.              |
| `real`             | `real`                | Zbir koristi približnu floating-point aritmetiku.                         |
| `double precision` | `double precision`    | Zbir koristi približnu aritmetiku sa većom preciznošću od `real`.         |

Tipove možeš proveriti direktno na PostgreSQL serveru:

```sql
SELECT
    pg_typeof(SUM(1::smallint)) AS smallint_sum,
    pg_typeof(SUM(1::integer)) AS integer_sum,
    pg_typeof(SUM(1::bigint)) AS bigint_sum,
    pg_typeof(SUM(1::numeric)) AS numeric_sum,
    pg_typeof(SUM(1::real)) AS real_sum,
    pg_typeof(SUM(1::double precision)) AS double_sum;
```

Širenje tipa sprečava neka prelivanja, ali ne znači da je svaka celobrojna suma neograničena. `SUM(integer)` vraća `bigint` i može da sabere dve vrednosti `2147483647` u `4294967294`; `SUM(bigint)` vraća `numeric` i u PostgreSQL-u može, na primer, sabrati najveći `bigint` i `1` u `9223372036854775808`. Za `numeric` takođe postoje granice dozvoljene preciznosti, ali one su daleko veće od opsega običnih celih brojeva.

Za kolonu `public.invoices.total`, koja je tipa `numeric(10, 2)`, `SUM(total)` vraća `numeric`; preko `psycopg` i SQLAlchemy rezultat je Python `Decimal`. Zbir trajanja `public.tracks.milliseconds` vraća PostgreSQL `bigint`, pa ga Python dobija kao `int`. Ne pretvaraj novčani `Decimal` u Python `float` bez potrebe, jer bi time promenio preciznosnu semantiku.

`real` i `double precision` su tipovi sa pokretnim zarezom, pa neke decimalne vrednosti ne mogu biti predstavljene tačno u binarnom obliku. Zbog toga zbir `0.1::double precision` i `0.2::double precision` može biti prikazan kao `0.30000000000000004`. Za novčane vrednosti koristi odgovarajući `numeric` model; nemoj očekivati da zaokruživanje floating-point vrednosti vrati izgubljenu preciznost.

## 4. `NULL`, prazan skup i `COALESCE()`

`SUM()` ignoriše vrednosti `NULL`; ako među ulaznim redovima postoje vrednosti `10`, `20` i `NULL`, zbir je `30`:

```sql
WITH sample(value) AS (
    VALUES (10::numeric), (20::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    SUM(value) AS total
FROM sample;
```

Nula je poznata numerička vrednost i učestvuje u zbiru. `NULL` je nedostajuća ili nepoznata vrednost i zanemaruje se; nemoj koristiti `COALESCE(value, 0)` automatski ako nula ne predstavlja stvarnu zamensku vrednost.

Za prazan ulazni skup ili skup u kome su sve vrednosti `NULL`, `SUM()` vraća `NULL`, ne nulu. Agregatni upit bez `GROUP BY` i dalje vraća jedan zbirni rezultatni red, dok grupisanje praznog ulaza ne stvara nijednu grupu:

```sql
SELECT
    SUM(total) AS empty_sum,
    COALESCE(SUM(total), 0::numeric) AS empty_sum_as_zero
FROM public.invoices
WHERE FALSE;
```

Prvi rezultat je `NULL`, a drugi je numerička nula. `COALESCE()` menja rezultat agregata kada je on `NULL`; ne stvara ulazne redove niti menja podatke. Koristi ga samo kada „nema vrednosti“ u poslovnom pravilu zaista treba prikazati kao zbir nula. Ako moraš razlikovati prazan skup od redova sa svim `NULL` vrednostima, proveri i `COUNT(*)` i `COUNT(izraz)`.

SQLite ima funkciju `TOTAL()`, koja vraća `0.0` kada nema nijedne nenulte vrednosti; PostgreSQL nema `TOTAL()`. `COALESCE(SUM(value), 0::numeric)` može izraziti željenu nulu u PostgreSQL-u, ali nije potpuno isto ponašanje: `TOTAL()` je SQLite specifičan i koristi floating-point tip, dok navedeni PostgreSQL izraz zadržava `numeric`.

## 5. `ALL`, `DISTINCT` i značenje duplikata

`SUM()` uključuje ponovljene vrednosti podrazumevano. `SUM(ALL value)` eksplicitno navodi isto ponašanje, a `SUM(DISTINCT value)` prvo uklanja ponovljene nenulte vrednosti argumenta:

```sql
WITH sample(value) AS (
    VALUES (1::integer), (1), (NULL::integer)
)
SELECT
    SUM(value) AS default_all,
    SUM(ALL value) AS explicit_all,
    SUM(DISTINCT value) AS distinct_values
FROM sample;
```

Rezultat je `2 | 2 | 1`. U stvarnoj tabeli `invoices`, `SUM(total)` iznosi `2328.60`, a `SUM(DISTINCT total)` samo `257.17`, jer se u drugom slučaju svaki različiti iznos sabira jednom, bez obzira na to koliko računa ima taj iznos.

`SUM(DISTINCT total)` nije način da se uklone duplirani redovi ili da se popravi pogrešan `JOIN`. Dva različita računa od po `10.00` predstavljaju ukupno `20.00`, iako `SUM(DISTINCT total)` vraća `10.00`. Prvo utvrdi šta predstavlja jedan ulazni red i koja se poslovna jedinica sabira.

## 6. Uslovni zbir

PostgreSQL podržava `FILTER (WHERE ...)` neposredno uz agregat. Tako jedan upit može vratiti ukupan zbir i zbir izabranog podskupa:

```sql
SELECT
    SUM(total) AS all_invoice_amounts,
    SUM(total) FILTER (WHERE billing_country = 'USA') AS us_invoice_amounts,
    SUM(CASE WHEN billing_country = 'USA' THEN total END) AS us_total_with_case
FROM public.invoices;
```

U trenutnoj kopiji ukupan zbir je `2328.60`, a zbir računa iz SAD je `523.06`; `FILTER` i `CASE` daju isti uslovni zbir. `FILTER` menja samo ulaz za agregat uz koji stoji, dok `WHERE` uklanja redove iz celog upita i time menja sve agregate.

Za `SUM()` je `ELSE 0` često brojčano jednak izostavljenom `ELSE`-u kada grupa sadrži bar jedan red koji zadovoljava uslov, jer zbir ignoriše `NULL`, a dodata nula ne menja zbir. Ipak, kada postoji grupa, ali nema odgovarajućih redova, `SUM(CASE WHEN uslov THEN value END)` vraća `NULL`, dok `SUM(CASE WHEN uslov THEN value ELSE 0 END)` vraća `0`. Ako uopšte nema ulaznih redova u negrupisanom upitu, oba oblika i dalje vraćaju `NULL`, jer nema nijedne vrednosti za sabiranje.

## 7. Tekstualni podaci i poređenje sa SQLite-om

PostgreSQL `SUM()` zahteva podržani numerički tip; ne postoji uobičajeni agregat `SUM(text)`. Tekst koji sadrži validan numerički zapis mora se eksplicitno konvertovati:

```sql
WITH numeric_text(value) AS (
    VALUES ('10'::text), ('20'::text)
)
SELECT SUM(value::numeric) AS total
FROM numeric_text;
```

Rezultat je `30`. Ako se tekstualna vrednost ne može konvertovati u `numeric`, konverzija prijavljuje grešku; PostgreSQL ne tretira nebrojčani tekst tiho kao nulu. SQLite je fleksibilnije tipiziran i `SUM()` može tretirati tekst koji ne može da protumači numerički kao `0.0`, što može sakriti problem kvaliteta podataka.

Prenosivi koncepti su sabiranje vrednosti, grupisanje, `NULL` pravila i odabir ulaznog skupa. Za PostgreSQL posebno zapamti širenje tipa rezultata, razliku `numeric` i floating-point aritmetike i odsustvo SQLite `TOTAL()`. Za šire objašnjenje baze i agregata pogledaj [SQLite `SUM()` lekciju](../../sqlite_for_beginners/06_sqlite_aggregate_functions/04_sqlite_SUM_function.md).

## 8. `SUM()` posle `JOIN`-a

`SUM()` sabira redove koje proizvodi ceo upit, uključujući duplirane vrednosti koje nastanu spajanjem. Chinook račun ima više stavki; kada se tabela računa spoji sa stavkama računa, iznos `invoices.total` ponavlja se jednom za svaku stavku:

```sql
SELECT
    SUM(i.total) AS sum_after_join,
    (
        SELECT SUM(total)
        FROM public.invoices
    ) AS sum_once_per_invoice,
    COUNT(*) AS invoice_item_pairs,
    COUNT(DISTINCT i.invoice_id) AS distinct_invoices
FROM public.invoices AS i
INNER JOIN public.invoice_items AS ii
    ON ii.invoice_id = i.invoice_id;
```

U trenutnoj bazi `sum_after_join` je `20848.62`, dok je zbir računa jednom po računu `2328.60`. Join proizvodi 2240 parova računa i stavki, ali samo 412 različitih računa. Dodavanje `DISTINCT` na `i.total` nije ispravno rešenje, jer bi uklonilo i jednake iznose sa različitih računa; saberi po pravom nivou detalja ili prvo grupiši na jedan red po `invoice_id`.

Suprotno tome, sabiranje `tracks.milliseconds` po albumu je očekivano: jedan red numere treba jednom da doprinese zbiru svog albuma. Pre svake agregacije odredi šta treba da predstavlja jedan ulazni red i proveri kardinalnost svakog spoja.

## Česte greške

- **Očekuješ nulu za prazan skup:** `SUM()` vraća `NULL`; koristi `COALESCE()` samo ako je nula odgovarajuće poslovno značenje.
- **Mešaš `NULL` i nulu:** `NULL` se ignoriše, a nula učestvuje u zbiru.
- **Koristiš `SUM(DISTINCT value)` za uklanjanje dupliranih redova:** uklanjaju se ponovljene vrednosti argumenta, ne identiteti redova.
- **Deljenje celim brojem obavljaš pre formatiranja minuta:** `SUM(integer) / 60000` odbacuje decimalni deo; koristi decimalni delilac kada je potreban precizniji prikaz.
- **Pretpostaviš da zbir celih brojeva ostaje istog tipa:** PostgreSQL proširuje rezultat; `SUM(integer)` vraća `bigint`, a `SUM(bigint)` `numeric`.
- **Koristiš floating-point tip za novčane iznose:** `real` i `double precision` su približni; `numeric` je prikladniji za tačnu decimalnu aritmetiku.
- **Očekuješ da PostgreSQL `SUM()` sabira tekst:** tekst mora biti eksplicitno konvertovan u podržani numerički tip.
- **Pokušavaš da zameniš `TOTAL()` SQLite-a bez razmatranja tipa:** PostgreSQL nema `TOTAL()`, a `COALESCE(SUM(...), 0::numeric)` vraća `numeric`.
- **Slepo dodaješ `DISTINCT` posle `JOIN`-a:** to može izbaciti stvarne jednake vrednosti; ispravi nivo agregiranja ili kardinalnost spoja.
- **Ne dodaješ `ORDER BY` posle `GROUP BY`:** SQL ne garantuje redosled grupa.

## Vežbe

1. Izračunaj ukupni iznos računa i proveri tip rezultata pomoću `pg_typeof()`.
2. Izračunaj ukupno trajanje numera po albumu u milisekundama i minutima; uporedi delioce `60000` i `60000.0`.
3. Uporedi `SUM(total)` sa `SUM(DISTINCT total)` u `public.invoices` i objasni zašto drugi rezultat nije zbir računa.
4. Uporedi `SUM()` nad praznim ulazom i nad dva `NULL` argumenta; dodaj `COALESCE()` i razmotri da li je nula ispravna zamena.
5. Proveri `pg_typeof(SUM(...))` za `integer`, `bigint`, `numeric`, `real` i `double precision`.
6. Saberi dve `integer` vrednosti `2147483647`, a zatim najveći `bigint` i `1`; objasni tip i opseg svakog rezultata.
7. Izračunaj zbir računa iz SAD pomoću `FILTER` i `CASE`.
8. Izračunaj `SUM(unit_price * quantity)` u `invoice_items` i uporedi ga sa `SUM(total)` u `invoices`.
9. Uporedi zbir `invoices.total` pre i posle `JOIN`-a sa stavkama; objasni zašto `SUM(DISTINCT total)` nije popravka.
10. Saberi `0.1::double precision` i `0.2::double precision`; uporedi prikaz sa decimalnim očekivanjem.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Built-in Aggregate Functions — `sum(X)` i `total(X)`](https://www.sqlite.org/lang_aggfunc.html#sumunc)
- [SQLAlchemy 2.0: SQL and Generic Functions](https://docs.sqlalchemy.org/en/20/core/functions.html)
- [Read-only SQL vežbe za `SUM()`](../sql/06_postgresql_aggregate_functions/04_postgresql_SUM_function.sql)

## 9. Povezivanje sa SQLAlchemy 2.0

SQLAlchemy izraz `func.sum()` sastavlja SQL poziv `SUM()` kroz dijalekt aktivnog engine-a. Model `Invoice.total` je `Numeric(10, 2)`, pa `func.sum(Invoice.total)` vraća Python `Decimal`; zbir `Track.milliseconds` je PostgreSQL `bigint` i vraća se kao Python `int`. Pri deljenju trajanja za prikaz decimalnih minuta kastuj delilac na `Numeric`, umesto da proslediš Python `float`:

```python
from sqlalchemy import Numeric, cast, func, select

from sqlalchemy_postgresql_chinook.models import Invoice, InvoiceItem, Track

invoice_summary = select(
    func.count().label("invoice_count"),
    func.sum(Invoice.total).label("invoice_total"),
    func.sum(Invoice.total)
    .filter(Invoice.billing_country == "USA")
    .label("us_invoice_total"),
)

track_totals = (
    select(
        Track.album_id,
        func.count().label("track_count"),
        func.sum(Track.milliseconds).label("total_milliseconds"),
        (
            func.sum(Track.milliseconds) / cast(60_000, Numeric)
        ).label("total_minutes"),
    )
    .group_by(Track.album_id)
    .order_by(Track.album_id)
    .limit(5)
)

invoice_item_total = select(
    func.sum(InvoiceItem.unit_price * InvoiceItem.quantity).label("item_total")
)
```

`cast(60_000, Numeric)` obezbeđuje decimalno deljenje na PostgreSQL strani; deljenje dva cela broja bi odbacilo decimalni deo. `label()` imenuje rezultatni izraz, a ne dodaje kolonu u tabelu.

Pokretljivi primer za zbir računa, trajanje numera po albumu, uslovne zbirove i razliku između zbira stavki i zbira računa nalazi se u [SQLAlchemy `SUM()` vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/04_sum_function.py). Primer koristi postojeći `SessionLocal`, podešen za read-only transakcije; ne pozivaj `Base.metadata.create_all()` niti menjaj Chinook bazu.
