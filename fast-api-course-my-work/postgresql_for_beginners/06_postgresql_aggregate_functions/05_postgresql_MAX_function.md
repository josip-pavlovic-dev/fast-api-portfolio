# 05. PostgreSQL funkcija `MAX()`

`MAX()` pronalazi najveću vrednost izraza među redovima koji ulaze u agregaciju. Bez `GROUP BY` vraća jedan maksimum za ceo ulazni skup; uz `GROUP BY` računa maksimum zasebno za svaku grupu. Ova lekcija se nadovezuje na prethodne lekcije o agregatima, a posebno na [`SUM()`](./04_postgresql_SUM_function.md), čiji se tip rezultata razlikuje od tipa rezultata funkcije `MAX()`.

Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Cilj je da razlikuješ ekstremnu vrednost od reda koji tu vrednost sadrži, obratiš pažnju na tipove, `NULL`, izjednačene maksimume, tekstualne kolacije i razliku između agregatnog maksimuma i skalarnog `GREATEST()`.

## Ciljevi lekcije

- Izračunati najveću vrednost nad celom tabelom ili zasebno po grupi.
- Razumeti da `MAX()` vraća vrednost, a ne automatski ceo red u kojem se ona pojavljuje.
- Pronaći sve redove koji dele globalni ili grupni maksimum, uključujući izjednačene vrednosti.
- Proveriti kako PostgreSQL tretira `NULL`, prazan skup, `DISTINCT` i tip rezultata.
- Razlikovati agregatni `MAX()` od skalarnog `GREATEST()` i uporediti njihovo ponašanje sa SQLite-om.

## 1. Sintaksa i tok agregacije

Osnovna sintaksa agregata je `MAX([ALL | DISTINCT] izraz)`. `ALL` je podrazumevano ponašanje i razmatra svaku vrednost; `DISTINCT` prvo uklanja ponovljene nenulte vrednosti izraza. U oba slučaja `MAX()` traži najveću vrednost prema tipu i pravilima poređenja tog izraza.

```mermaid
flowchart LR
    A[Redovi iz FROM i JOIN] --> B[WHERE zadržava ulazne redove]
    B --> C[Formiraj jednu grupu ili GROUP BY grupe]
    C --> D[Izračunaj izraz po redu]
    D --> E[Preskoči NULL vrednosti]
    E --> F[Izaberi najveću preostalu vrednost]
    F --> G[Vrati vrednost za svaku grupu]
```

Bez `GROUP BY`, svi redovi koji su preživeli `FROM`, spajanja i `WHERE` čine jedan agregatni skup. Uz `GROUP BY`, isti agregat se računa zasebno za svaku grupu. `MAX()` ne sabira vrednosti i ne računa prosek; samo bira ekstremnu vrednost izraza.

## 2. Globalni maksimum i rezultatni tip

U `public.tracks.milliseconds` čuva se trajanje numere u milisekundama. Sledeći upit nalazi najduže trajanje i prikazuje ga kao ceo i decimalni broj minuta:

```sql
SELECT
    MAX(milliseconds) AS longest_milliseconds,
    pg_typeof(MAX(milliseconds)) AS maximum_type,
    MAX(milliseconds) / 60000 AS whole_minutes,
    MAX(milliseconds) / 60000.0 AS precise_minutes,
    ROUND(MAX(milliseconds) / 60000.0, 2) AS rounded_minutes
FROM public.tracks;
```

U trenutnoj kopiji `MAX(milliseconds)` je `5286953`, a tip rezultata je `integer`. Celobrojno deljenje sa `60000` vraća `88`, dok deljenje sa decimalnim literalom `60000.0` daje približno `88.1158833333`; `ROUND(..., 2)` prikazuje `88.12`. `MAX(integer)` zadržava tip `integer`, za razliku od `SUM(integer)`, koji u PostgreSQL-u vraća `bigint`.

Tip rezultata funkcije `MAX()` odgovara tipu ulaznog izraza za prikazane tipove:

| Tip izraza                    | Tip rezultata `MAX(izraz)`    |
| ----------------------------- | ----------------------------- |
| `smallint`                    | `smallint`                    |
| `integer`                     | `integer`                     |
| `bigint`                      | `bigint`                      |
| `numeric`                     | `numeric`                     |
| `real`                        | `real`                        |
| `double precision`            | `double precision`            |
| `text`                        | `text`                        |
| `timestamp without time zone` | `timestamp without time zone` |

Tip zavisi od ulaznog izraza i nije univerzalno isti za sve moguće tipove. PostgreSQL mora imati definisano pravilo poređenja za tip nad kojim se maksimum računa. Možeš proveriti tipove u konkretnoj bazi pomoću `pg_typeof()`:

```sql
SELECT
    pg_typeof((SELECT MAX(milliseconds) FROM public.tracks)) AS integer_max_type,
    pg_typeof((SELECT MAX(total) FROM public.invoices)) AS numeric_max_type,
    pg_typeof((SELECT MAX(invoice_date) FROM public.invoices)) AS timestamp_max_type,
    pg_typeof((SELECT MAX(name) FROM public.tracks)) AS text_max_type;
```

U ovoj šemi `MAX(total)` vraća `numeric`, a SQLAlchemy/`psycopg` ga prenosi u Python `Decimal`. `MAX(milliseconds)` vraća `integer`, koji se prenosi kao Python `int`; maksimum datuma računa vraća `timestamp without time zone`. Vrednosti datuma i vremena porede se hronološki prema svom tipu, a ne kao proizvoljni tekst.

## 3. Maksimum po grupi

Uz `GROUP BY`, `MAX()` vraća po jednu ekstremnu vrednost za svaku grupu. Ovaj upit pronalazi najdužu numeru svakog albuma i zaokružuje trajanje u minutima:

```sql
SELECT
    album_id,
    MAX(milliseconds) AS longest_milliseconds,
    ROUND(MAX(milliseconds) / 60000.0, 2) AS longest_minutes
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 5;
```

Prvih pet rezultata u trenutnoj kopiji:

| album_id | longest_milliseconds | longest_minutes |
| -------: | -------------------: | --------------: |
|        1 |               343719 |            5.73 |
|        2 |               342562 |            5.71 |
|        3 |               375418 |            6.26 |
|        4 |               369319 |            6.16 |
|        5 |               381231 |            6.35 |

`WHERE album_id IS NOT NULL` ovde isključuje numere kojima nije dodeljen album, jer vežba traži maksimum po poznatom albumu. `GROUP BY` formira grupu za svaki preostali `album_id`, a `ORDER BY` daje predvidljiv redosled grupa. `LIMIT 5` ograničava prikaz i ne menja maksimum izračunat za svaku od tih grupa.

`MAX()` može da radi i sa drugim vrednostima koje PostgreSQL ume da poredi. Na primer, `MAX(total)` nalazi najveći iznos računa, `MAX(invoice_date)` poslednji datum računa, a `MAX(name)` najveću tekstualnu vrednost prema njenoj kolaciji. „Najveći tekst“ nije isto što i najduži string; za dužinu se računa `length(name)`, a zatim se maksimizuje taj izraz.

## 4. Maksimalna vrednost nije automatski ceo red

`MAX(milliseconds)` vraća broj `5286953`, ne ID i naziv numere koja ima to trajanje. Da bi dobio sve redove sa globalnim maksimumom, izračunaj maksimum u podupitu i filtriraj redove koji mu odgovaraju:

```sql
SELECT
    track_id,
    name,
    album_id,
    milliseconds
FROM public.tracks
WHERE milliseconds = (
    SELECT MAX(milliseconds)
    FROM public.tracks
)
ORDER BY track_id;
```

U ovoj kopiji rezultat je numera `2820`, `Occupation / Precipice`, sa trajanjem `5286953` milisekundi. U drugoj kopiji može postojati više numera sa istim maksimumom; uslov `milliseconds = (SELECT MAX(...))` namerno vraća sve izjednačene redove.

Ako je potrebno vratiti samo jedan red, možeš sortirati po maksimumu pa dodati stabilan tie-breaker:

```sql
SELECT track_id, name, album_id, milliseconds
FROM public.tracks
ORDER BY milliseconds DESC, track_id ASC
LIMIT 1;
```

`track_id ASC` određuje koji će se red prikazati kada više numera ima isto trajanje. Bez sekundarnog kriterijuma izbor jednog reda među izjednačenim maksimumima nije pouzdan.

Isto pravilo važi i za maksimum po albumu. Najpre izračunaj maksimum za svaki album, a zatim spoji rezultat nazad sa `tracks`, ograničavajući obe strane na poznate albume:

```sql
WITH album_maxima AS (
    SELECT
        album_id,
        MAX(milliseconds) AS longest_milliseconds
    FROM public.tracks
    WHERE album_id IS NOT NULL
    GROUP BY album_id
)
SELECT
    t.album_id,
    t.track_id,
    t.name,
    t.milliseconds
FROM public.tracks AS t
JOIN album_maxima AS m
    ON m.album_id = t.album_id
   AND m.longest_milliseconds = t.milliseconds
WHERE t.album_id IS NOT NULL
ORDER BY t.album_id, t.track_id;
```

Ako više numera na istom albumu deli najduže trajanje, upit vraća svaku od njih. `MAX()` sam ne bira niti čuva ostatak reda; eksplicitno pronalaženje maksimuma pa spajanje čuva sve redove koji mu odgovaraju.

## 5. `NULL`, prazan skup i `COALESCE()`

`MAX()` ignoriše vrednosti `NULL`. Među vrednostima `10`, `20` i `NULL` najveća je `20`; `NULL` se ne poredi kao nula i ne može postati maksimum dok god postoji neka nenulta vrednost.

Ako nema ulaznih redova ili su sve vrednosti `NULL`, agregatni upit bez `GROUP BY` vraća jedan rezultatni red sa maksimumom `NULL`:

```sql
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    MAX(value) AS maximum
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    MAX(value)
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null(value);
```

Prvi red prikazuje prazan skup i broj redova `0`; drugi ima dva ulazna reda, ali oba su `NULL`. U oba slučaja `MAX(value)` je `NULL`. Sa `GROUP BY` prazan ulaz ne stvara nijednu grupu i vraća nula redova; postojeća grupa čije su vrednosti sve `NULL` ostaje u rezultatu i za svoj maksimum prikazuje `NULL`.

Kada poslovno pravilo nalaže da odsustvo vrednosti treba prikazati kao nulu, možeš eksplicitno napisati `COALESCE(MAX(value), 0::numeric)`. `COALESCE()` menja rezultat agregata, ali ne stvara ulazne redove niti menja podatke. Nemoj automatski zameniti `NULL` nulom: „nema poznate vrednosti“ nije nužno isto što i „najveća vrednost je nula“.

## 6. `DISTINCT` i uslovni maksimum

Ponovljene vrednosti ne mogu promeniti maksimum, pa je `MAX(DISTINCT value)` obično suvišan. Funkcija ga dozvoljava, ali rezultat je isti kao kod `MAX(value)`:

```sql
WITH sample(value) AS (
    VALUES (1::integer), (1), (5), (NULL::integer)
)
SELECT
    MAX(value) AS maximum_all,
    MAX(DISTINCT value) AS maximum_distinct
FROM sample;
```

Oba izraza vraćaju `5`. Duplikati mogu promeniti `SUM()` ili `AVG()`, ali ne i najveću vrednost; `DISTINCT` ipak ne uklanja redove iz ostatka upita.

`FILTER (WHERE ...)` ograničava ulaz samo za agregat uz koji stoji. Isti uslov može se izraziti pomoću `CASE`:

```sql
SELECT
    MAX(total) AS largest_invoice,
    MAX(total) FILTER (
        WHERE billing_country = 'USA'
    ) AS largest_us_invoice,
    MAX(CASE
        WHEN billing_country = 'USA' THEN total
    END) AS us_invoice_with_case
FROM public.invoices;
```

U trenutnoj kopiji najveći račun je `25.86`, a najveći račun iz SAD `23.86`; `FILTER` i `CASE` daju isti uslovni maksimum. Ako ne postoji nijedan red koji zadovoljava uslov, oba izraza vraćaju `NULL`. Za razliku od `WHERE`, `FILTER` ne uklanja redove iz drugih agregata u istom `SELECT`-u.

## 7. Tekst i kolacija

`MAX(text)` bira najveći tekstualni izraz prema kolaciji koja važi za taj izraz. **Kolacija** je skup pravila za poređenje i sortiranje teksta; ona može zavisiti od lokaliteta ili biti navedena eksplicitno. U PostgreSQL bazi korišćenoj za ovu lekciju podrazumevana kolacija je `en_US.UTF-8`; za vrednosti `'a'` i `'B'` njen maksimum je `'B'`, dok `COLLATE "C"` bira `'a'`:

```sql
WITH sample(value) AS (
    VALUES ('a'::text), ('B'), (NULL::text)
)
SELECT
    MAX(value) AS database_collation_max,
    MAX(value COLLATE "C") AS c_collation_max
FROM sample;
```

Rezultat zavisi od aktivne kolacije; eksplicitni `COLLATE "C"` je koristan kada želiš poznato poređenje nezavisno od lokalnog podrazumevanog sortiranja. `MAX(text)` i dalje vraća tekstualnu vrednost, a ne najduži string.

PostgreSQL kolone imaju deklarisan tip, pa `MAX()` ne poredi mešavinu tekstualne i numeričke storage klase na SQLite način. Ako su brojevi sačuvani kao tekst, prvo odluči da li ih porediš tekstualno ili numerički i eksplicitno konvertuj izraz:

```sql
WITH sample(value) AS (
    VALUES ('100'::text), ('9'::text), ('10'::text)
)
SELECT
    MAX(value COLLATE "C") AS lexical_max,
    MAX(value::integer) AS numeric_max
FROM sample;
```

Tekstualni maksimum je `'9'`, dok je numerički maksimum `100`. Cast će prijaviti grešku ako neka vrednost ne može da se protumači kao `integer`; nemoj koristiti maksimum kao zamenu za proveru kvaliteta podataka.

SQLite je fleksibilnije tipiziran: `MAX()` može porediti različite storage klase, a tekst se u SQLite redosledu tipova poredi posle numeričkih vrednosti. SQLite takođe ima ugrađenu kolaciju `NOCASE`, dok PostgreSQL kolacije dolaze iz servera i instaliranih provider-a. Prenosivi koncept je „maksimalna vrednost prema poređenju tipa“; konkretan redosled stringova proveri u ciljnom DBMS-u i kolaciji.

## 8. Agregatni `MAX()` i skalarni `GREATEST()`

PostgreSQL `MAX(expression)` je agregat: obrađuje vrednosti izraza kroz redove. Ne možeš mu proslediti više izraza kao u SQLite `max(a, b, c)` skalarnom obliku. PostgreSQL ekvivalent za poređenje više izraza jednog reda je `GREATEST()`:

```sql
SELECT
    GREATEST(10, 20, 5) AS scalar_maximum,
    GREATEST(10, NULL::integer, 5) AS scalar_maximum_with_null,
    GREATEST(NULL::integer, NULL::integer) AS all_null_greatest,
    (
        SELECT MAX(value)
        FROM (VALUES (10), (NULL::integer), (5)) AS sample(value)
    ) AS aggregate_maximum;
```

PostgreSQL `GREATEST()` ignoriše `NULL` argumente kada postoji bar jedan nenulti argument, pa drugi rezultat iznosi `10`; ako su svi argumenti `NULL`, rezultat je `NULL`. Agregatni `MAX()` takođe ignoriše `NULL` redove. SQLite skalarni `max(10, NULL, 5)` vraća `NULL`, pa ova dva DBMS-a imaju važnu razliku: ne prenosi SQLite skalarni `max()` u PostgreSQL `GREATEST()` uz pretpostavku istih pravila za `NULL`.

`GREATEST()` poredi više vrednosti jednog reda; `MAX()` sabira vrednosti iste kolone ili izraza preko redova. Kada koristiš SQLAlchemy, `func.greatest()` i `func.max()` emituju različite SQL funkcije i ne mogu se zameniti bez razumevanja njihove uloge.

## 9. `WHERE`, `GROUP BY` i `HAVING`

`WHERE` filtrira ulazne redove pre izračunavanja maksimuma; `GROUP BY` određuje grupu za svaki rezultat. Ako želiš da odbaciš grupe na osnovu njihovog izračunatog maksimuma, uslov pripada u `HAVING`, na primer `HAVING MAX(milliseconds) > 300000`, a ne u `WHERE`. Detaljna obrada `HAVING` pripada kasnijoj lekciji ove oblasti.

## Česte greške

- **Očekuješ da `MAX()` vrati ceo red:** agregat vraća ekstremnu vrednost; za povezane kolone koristi podupit ili CTE pa spoji tabelu.
- **Pretpostaviš da postoji samo jedan maksimum:** koristi jednakost sa podupitom da vratiš sve redove koji dele maksimum.
- **Izabereš jedan red bez tie-breaker-a:** dodaj stabilnu sekundarnu kolonu u `ORDER BY`.
- **Tretiraš `NULL` kao nulu:** `MAX()` ignoriše `NULL`; prazan ulaz i skup bez nenultih vrednosti daju `NULL`.
- **Pomešaš `MAX(integer)` i `SUM(integer)` rezultatne tipove:** `MAX(integer)` vraća `integer`, dok `SUM(integer)` vraća `bigint`.
- **Osloniš se na isti tekstualni redosled u svim bazama:** rezultat zavisi od kolacije; navedi `COLLATE` kada je to potrebno.
- **Koristiš `MAX(text)` kao numeričku konverziju:** tekst se poredi kao tekst; validne numeričke stringove kastuj u numerički tip.
- **Pomešaš agregat sa funkcijom za argumente jednog reda:** PostgreSQL koristi `MAX()` preko redova, a `GREATEST()` za više izraza jednog reda.
- **Preneseš SQLite skalarni `max()` bez provere `NULL` ponašanja:** SQLite vraća `NULL` ako je bilo koji skalarni argument `NULL`; PostgreSQL `GREATEST()` preskače pojedinačne `NULL` argumente.
- **Staviš uslov nad maksimumom u `WHERE`:** koristi `HAVING` kada filtriraš formirane grupe prema agregatu.

## Vežbe

1. Pronađi najveće trajanje numere i prikaži ga u milisekundama, celim minutima i decimalnim minutima.
2. Proveri `pg_typeof(MAX(milliseconds))` i uporedi sa `pg_typeof(SUM(milliseconds))`.
3. Pronađi najdužu numeru i uporedi `ORDER BY ... DESC LIMIT 1` sa filtriranjem na `MAX(milliseconds)`.
4. Prikaži sve numere koje dele globalni maksimum; objasni kako upit postupa sa izjednačenjem.
5. Izračunaj najduže trajanje po albumu pomoću `GROUP BY`.
6. Vrati sve numere koje dele maksimum svog albuma tako što ćeš grupisane maksimume spojiti nazad sa `tracks`.
7. Uporedi `MAX(value)` i `MAX(DISTINCT value)` nad `(1), (1), (5), (NULL)`.
8. Pronađi najveći iznos računa iz SAD pomoću `FILTER` i `CASE`.
9. Uporedi `MAX(value)` pod podrazumevanom kolacijom i `MAX(value COLLATE "C")`.
10. Poredi tekstualne vrednosti `'100'`, `'9'`, `'10'` kao tekst i nakon cast-a u `integer`.
11. Uporedi PostgreSQL agregatni `MAX()` sa `GREATEST()` nad `NULL` argumentima i SQLite skalarnim `max()`.
12. Nađi najnoviji datum računa pomoću `MAX(invoice_date)` i zatim vrati sve račune sa tim datumom.
13. Dodaj `HAVING MAX(milliseconds) > 300000` na grupisani upit i objasni razliku u odnosu na `WHERE`.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: `GREATEST` and `LEAST`](https://www.postgresql.org/docs/19/functions-conditional.html#FUNCTIONS-GREATEST-LEAST)
- [PostgreSQL 19: Collation Support](https://www.postgresql.org/docs/19/collation.html)
- [SQLite: Aggregate Functions — `max(X)`](https://www.sqlite.org/lang_aggfunc.html#maxunc)
- [SQLite: Core Functions — scalar `max(X,Y,...)`](https://www.sqlite.org/lang_corefunc.html#max_scalar)
- [SQL vežbe za `MAX()`](../sql/06_postgresql_aggregate_functions/05_postgresql_MAX_function.sql)

## Povezivanje sa SQLAlchemy 2.0

SQLAlchemy `func.max()` generiše PostgreSQL agregat `MAX()`. Funkcija zadržava tip ulaznog izraza: maksimum trajanja `Track.milliseconds` prenosi se kao Python `int`, a maksimum `Invoice.total` kao `Decimal`. Da bi dobio kolone reda koje odgovaraju maksimumu, koristi scalar subquery ili agregirani podupit pa ga spoji sa ORM modelom:

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.models import Invoice, Track

global_maximum_query = select(func.max(Track.milliseconds))
global_maximum = global_maximum_query.scalar_subquery()
tracks_with_global_maximum = (
    select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
    .where(Track.milliseconds == global_maximum)
    .order_by(Track.track_id)
)

album_maxima = (
    select(
        Track.album_id.label("album_id"),
        func.max(Track.milliseconds).label("longest_milliseconds"),
    )
    .where(Track.album_id.is_not(None))
    .group_by(Track.album_id)
    .subquery("album_maxima")
)
tracks_with_album_maximum = (
    select(Track.album_id, Track.track_id, Track.name, Track.milliseconds)
    .join(
        album_maxima,
        (album_maxima.c.album_id == Track.album_id)
        & (album_maxima.c.longest_milliseconds == Track.milliseconds),
    )
    .where(Track.album_id.is_not(None))
    .order_by(Track.album_id, Track.track_id)
)

largest_invoices = select(
    func.max(Invoice.total).label("largest_invoice"),
    func.max(Invoice.total)
    .filter(Invoice.billing_country == "USA")
    .label("largest_us_invoice"),
)
```

`scalar_subquery()` pretvara SELECT koji vraća jednu vrednost u izraz koji može da se poredi sa svakom numerom. Grupisani podupit čuva jedan maksimum po albumu; spajanje po albumu i trajanju zatim vraća sve redove koji odgovaraju maksimumu, uključujući izjednačene numere.

Pokretljivi primer koji proverava globalni maksimum, najduže numere po albumu, uslovni maksimum računa i razliku između agregatnog maksimuma i skalarne funkcije nalazi se u [SQLAlchemy `MAX()` vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/05_max_function.py). Primer koristi postojeći read-only `SessionLocal`; nemoj pozivati `Base.metadata.create_all()` niti menjati Chinook bazu.
