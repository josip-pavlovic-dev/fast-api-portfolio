# 06. PostgreSQL funkcija `MIN()`

`MIN()` pronalazi najmanju vrednost izraza među redovima koji ulaze u agregaciju. Bez `GROUP BY` vraća jedan minimum za ceo ulazni skup; uz `GROUP BY` računa minimum zasebno za svaku grupu. Ova lekcija se nadovezuje na [`MAX()`](./05_postgresql_MAX_function.md): obe funkcije biraju ekstremnu vrednost, ali jedna traži najmanju, a druga najveću.

Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Cilj je da razlikuješ minimum vrednosti od reda koji je sadrži, obratiš pažnju na tipove, `NULL`, izjednačene minimume, tekstualne kolacije i razliku između agregatnog minimuma i skalarnog `LEAST()`.

## Ciljevi lekcije

- Izračunati najmanju vrednost nad celom tabelom ili zasebno po grupi.
- Razumeti da `MIN()` vraća vrednost, a ne automatski ceo red u kojem se ona pojavljuje.
- Pronaći sve redove koji dele globalni ili grupni minimum, uključujući izjednačene vrednosti.
- Proveriti kako PostgreSQL tretira `NULL`, prazan skup, `DISTINCT` i tip rezultata.
- Razlikovati agregatni `MIN()` od skalarnog `LEAST()` i uporediti njihovo ponašanje sa SQLite-om.

## 1. Sintaksa i tok agregacije

Osnovna sintaksa agregata je `MIN([ALL | DISTINCT] izraz)`. `ALL` je podrazumevano ponašanje i razmatra svaku vrednost; `DISTINCT` prvo uklanja ponovljene nenulte vrednosti izraza. U oba slučaja `MIN()` traži najmanju vrednost prema tipu i pravilima poređenja tog izraza.

```mermaid
flowchart LR
    A[Redovi iz FROM i JOIN] --> B[WHERE zadržava ulazne redove]
    B --> C[Formiraj jednu grupu ili GROUP BY grupe]
    C --> D[Izračunaj izraz po redu]
    D --> E[Preskoči NULL vrednosti]
    E --> F[Izaberi najmanju preostalu vrednost]
    F --> G[Vrati vrednost za svaku grupu]
```

Bez `GROUP BY`, svi redovi koji su preživeli `FROM`, spajanja i `WHERE` čine jedan agregatni skup. Uz `GROUP BY`, isti agregat se računa zasebno za svaku grupu. `MIN()` ne sabira vrednosti i ne računa prosek; samo bira ekstremnu vrednost izraza.

## 2. Globalni minimum i rezultatni tip

U `public.tracks.milliseconds` čuva se trajanje numere u milisekundama. Sledeći upit nalazi najkraće trajanje i prikazuje ga kao ceo i decimalni broj minuta:

```sql
SELECT
    MIN(milliseconds) AS shortest_milliseconds,
    pg_typeof(MIN(milliseconds)) AS minimum_type,
    MIN(milliseconds) / 60000 AS whole_minutes,
    MIN(milliseconds) / 60000.0 AS precise_minutes,
    ROUND(MIN(milliseconds) / 60000.0, 4) AS rounded_minutes
FROM public.tracks;
```

U trenutnoj kopiji `MIN(milliseconds)` je `1071`, a tip rezultata je `integer`. Celobrojno deljenje sa `60000` vraća `0`, dok deljenje sa decimalnim literalom `60000.0` daje `0.01785` minuta; `ROUND(..., 4)` prikazuje `0.0179`. Iako je `0` tačan rezultat celobrojnog deljenja, on nije koristan prikaz kratkog trajanja u minutima.

Tip rezultata funkcije `MIN()` odgovara tipu ulaznog izraza za prikazane tipove:

| Tip izraza                    | Tip rezultata `MIN(izraz)`    |
| ----------------------------- | ----------------------------- |
| `smallint`                    | `smallint`                    |
| `integer`                     | `integer`                     |
| `bigint`                      | `bigint`                      |
| `numeric`                     | `numeric`                     |
| `real`                        | `real`                        |
| `double precision`            | `double precision`            |
| `text`                        | `text`                        |
| `timestamp without time zone` | `timestamp without time zone` |

Kao i `MAX()`, `MIN()` zadržava tip izraza; ne proširuje celobrojni rezultat kao `SUM(integer)`, koji vraća `bigint`. Proveri tipove u konkretnoj bazi pomoću `pg_typeof()`:

```sql
SELECT
    pg_typeof((SELECT MIN(milliseconds) FROM public.tracks)) AS integer_min_type,
    pg_typeof((SELECT MIN(total) FROM public.invoices)) AS numeric_min_type,
    pg_typeof((SELECT MIN(invoice_date) FROM public.invoices)) AS timestamp_min_type,
    pg_typeof((SELECT MIN(name) FROM public.tracks)) AS text_min_type;
```

U ovoj šemi `MIN(total)` vraća `numeric`, a SQLAlchemy/`psycopg` ga prenosi u Python `Decimal`. `MIN(milliseconds)` vraća `integer`, koji se prenosi kao Python `int`; minimum datuma računa vraća `timestamp without time zone`. Vremenske vrednosti porede se prema svom tipu, a ne kao proizvoljan tekst.

## 3. Minimum po grupi

Uz `GROUP BY`, `MIN()` vraća po jednu minimalnu vrednost za svaku grupu. Ovaj upit pronalazi najkraće trajanje numere na svakom albumu i zaokružuje minute na tri decimale:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count,
    MIN(milliseconds) AS shortest_milliseconds,
    ROUND(MIN(milliseconds) / 60000.0, 3) AS shortest_minutes
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 5;
```

Prvih pet rezultata u trenutnoj kopiji:

| album_id | track_count | shortest_milliseconds | shortest_minutes |
| -------: | ----------: | --------------------: | ---------------: |
|        1 |          10 |                199836 |            3.331 |
|        2 |           1 |                342562 |            5.709 |
|        3 |           3 |                230619 |            3.844 |
|        4 |           8 |                215196 |            3.587 |
|        5 |          15 |                215875 |            3.598 |

`WHERE album_id IS NOT NULL` ovde isključuje numere kojima nije dodeljen album, jer vežba traži minimum po poznatom albumu. `GROUP BY` formira grupu za svaki preostali `album_id`, a `ORDER BY` daje predvidljiv redosled grupa. `LIMIT 5` ograničava prikaz i ne menja minimum izračunat za svaku od tih grupa.

`MIN()` može da radi i sa drugim vrednostima koje PostgreSQL ume da poredi. Na primer, `MIN(total)` nalazi najmanji iznos računa, `MIN(invoice_date)` najraniji datum računa, a `MIN(name)` najmanju tekstualnu vrednost prema njenoj kolaciji. „Najmanji tekst“ nije isto što i najkraći string; za dužinu se računa `length(name)`, a zatim se minimizuje taj izraz.

## 4. Minimalna vrednost nije automatski ceo red

`MIN(milliseconds)` vraća broj `1071`, ne ID i naziv numere koja ima to trajanje. Da bi dobio sve redove sa globalnim minimumom, izračunaj minimum u podupitu i filtriraj redove koji mu odgovaraju:

```sql
SELECT
    track_id,
    name,
    album_id,
    milliseconds
FROM public.tracks
WHERE milliseconds = (
    SELECT MIN(milliseconds)
    FROM public.tracks
)
ORDER BY track_id;
```

U ovoj kopiji rezultat je numera `2461`, `É Uma Partida De Futebol`, sa trajanjem `1071` milisekundi. U drugoj kopiji može postojati više numera sa istim minimumom; uslov `milliseconds = (SELECT MIN(...))` namerno vraća sve izjednačene redove.

Ako je potrebno vratiti samo jedan red, možeš sortirati po minimumu pa dodati stabilan tie-breaker:

```sql
SELECT track_id, name, album_id, milliseconds
FROM public.tracks
ORDER BY milliseconds ASC, track_id ASC
LIMIT 1;
```

`track_id ASC` određuje koji će se red prikazati kada više numera ima isto trajanje. Bez sekundarnog kriterijuma izbor jednog reda među izjednačenim minimumima nije pouzdan.

Isto pravilo važi i za minimum po albumu. Najpre izračunaj minimum za svaki album, a zatim spoji rezultat nazad sa `tracks`, ograničavajući obe strane na poznate albume:

```sql
WITH album_minima AS (
    SELECT
        album_id,
        MIN(milliseconds) AS shortest_milliseconds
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
JOIN album_minima AS m
    ON m.album_id = t.album_id
   AND m.shortest_milliseconds = t.milliseconds
WHERE t.album_id IS NOT NULL
ORDER BY t.album_id, t.track_id;
```

Ako više numera na istom albumu deli najkraće trajanje, upit vraća svaku od njih. `MIN()` sam ne bira niti čuva ostatak reda; eksplicitno pronalaženje minimuma pa spajanje čuva sve redove koji mu odgovaraju.

Ako podupit za minimum vrati `NULL`, spoljašnji uslov `milliseconds = (SELECT MIN(...))` ne postaje tačan ni za jedan red: poređenje sa `NULL` daje nepoznatu vrednost. Zato obrazac za pronalaženje redova ne vraća rezultat kada nema nijedne poznate vrednosti, što se razlikuje od prikaza samog agregatnog rezultata `NULL`.

## 5. `NULL`, prazan skup i `COALESCE()`

`MIN()` ignoriše vrednosti `NULL`. Među vrednostima `10`, `20` i `NULL`, minimum je `10`; `NULL` se ne poredi kao nula i ne može postati minimum dok god postoji neka nenulta vrednost.

Ako nema ulaznih redova ili su sve vrednosti `NULL`, agregatni upit bez `GROUP BY` vraća jedan rezultatni red sa minimumom `NULL`:

```sql
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    MIN(value) AS minimum
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    MIN(value)
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null(value);
```

Prvi red prikazuje prazan skup i broj redova `0`; drugi ima dva ulazna reda, ali oba su `NULL`. U oba slučaja `MIN(value)` je `NULL`. Sa `GROUP BY` prazan ulaz ne stvara nijednu grupu i vraća nula redova; postojeća grupa čije su vrednosti sve `NULL` ostaje u rezultatu i za svoj minimum prikazuje `NULL`.

Kada poslovno pravilo nalaže da odsustvo vrednosti treba prikazati kao nulu, možeš eksplicitno napisati `COALESCE(MIN(value), 0::numeric)`. `COALESCE()` menja rezultat agregata, ali ne stvara ulazne redove niti menja podatke. Nemoj automatski zameniti `NULL` nulom: „nema poznate vrednosti“ nije nužno isto što i „najmanja vrednost je nula“.

## 6. `DISTINCT` i uslovni minimum

Ponovljene vrednosti ne mogu promeniti minimum, pa je `MIN(DISTINCT value)` obično suvišan. Funkcija ga dozvoljava, ali rezultat je isti kao kod `MIN(value)`:

```sql
WITH sample(value) AS (
    VALUES (5::integer), (1), (1), (NULL::integer)
)
SELECT
    MIN(value) AS minimum_all,
    MIN(DISTINCT value) AS minimum_distinct
FROM sample;
```

Oba izraza vraćaju `1`. Duplikati mogu promeniti `SUM()` ili `AVG()`, ali ne i najmanju vrednost; `DISTINCT` ipak ne uklanja redove iz ostatka upita.

`FILTER (WHERE ...)` ograničava ulaz samo za agregat uz koji stoji. Isti uslov može se izraziti pomoću `CASE`:

```sql
SELECT
    MIN(total) AS smallest_invoice,
    MIN(total) FILTER (
        WHERE billing_country = 'USA'
    ) AS smallest_us_invoice,
    MIN(CASE
        WHEN billing_country = 'USA' THEN total
    END) AS us_invoice_with_case
FROM public.invoices;
```

U trenutnoj kopiji najmanji račun je `0.99`, a najmanji račun iz SAD takođe je `0.99`; `FILTER` i `CASE` daju isti uslovni minimum. Ako ne postoji nijedan red koji zadovoljava uslov, oba izraza vraćaju `NULL`. Za razliku od `WHERE`, `FILTER` ne uklanja redove iz drugih agregata u istom `SELECT`-u.

## 7. Tekst i kolacija

`MIN(text)` bira najmanji tekstualni izraz prema kolaciji koja važi za taj izraz. **Kolacija** je skup pravila za poređenje i sortiranje teksta; ona može zavisiti od lokaliteta ili biti navedena eksplicitno. U PostgreSQL bazi korišćenoj za ovu lekciju podrazumevana kolacija je `en_US.UTF-8`; za vrednosti `'a'` i `'B'` njen minimum je `'a'`, dok `COLLATE "C"` bira `'B'`:

```sql
WITH sample(value) AS (
    VALUES ('a'::text), ('B'), (NULL::text)
)
SELECT
    MIN(value) AS database_collation_min,
    MIN(value COLLATE "C") AS c_collation_min
FROM sample;
```

Rezultat zavisi od aktivne kolacije; eksplicitni `COLLATE "C"` je koristan kada želiš poznato poređenje nezavisno od lokalnog podrazumevanog sortiranja. `MIN(text)` i dalje vraća tekstualnu vrednost, a ne najkraći string.

PostgreSQL kolone imaju deklarisan tip, pa `MIN()` ne poredi mešavinu tekstualne i numeričke storage klase na SQLite način. Ako su brojevi sačuvani kao tekst, prvo odluči da li ih porediš tekstualno ili numerički i eksplicitno konvertuj izraz:

```sql
WITH sample(value) AS (
    VALUES ('100'::text), ('9'::text), ('10'::text)
)
SELECT
    MIN(value COLLATE "C") AS lexical_min,
    MIN(value::integer) AS numeric_min
FROM sample;
```

Tekstualni minimum je `'10'`, dok je numerički minimum `9`. Cast će prijaviti grešku ako neka vrednost ne može da se protumači kao `integer`; nemoj koristiti minimum kao zamenu za proveru kvaliteta podataka.

SQLite je fleksibilnije tipiziran: `MIN()` može porediti različite storage klase, a numeričke vrednosti se u SQLite redosledu tipova nalaze pre tekstualnih. SQLite takođe ima ugrađenu kolaciju `NOCASE`, dok PostgreSQL kolacije dolaze iz servera i instaliranih providera. Prenosivi koncept je „minimalna vrednost prema poređenju tipa“; konkretan redosled stringova proveri u ciljnom DBMS-u i kolaciji.

## 8. Agregatni `MIN()` i skalarni `LEAST()`

PostgreSQL `MIN(expression)` je agregat: obrađuje vrednosti izraza kroz redove. Ne možeš mu proslediti više izraza kao u SQLite `min(a, b, c)` skalarnom obliku. PostgreSQL ekvivalent za poređenje više izraza jednog reda je `LEAST()`:

```sql
SELECT
    LEAST(10, 20, 5) AS scalar_minimum,
    LEAST(10, NULL::integer, 5) AS scalar_minimum_with_null,
    LEAST(NULL::integer, NULL::integer) AS all_null_least,
    (
        SELECT MIN(value)
        FROM (VALUES (10), (NULL::integer), (5)) AS sample(value)
    ) AS aggregate_minimum;
```

PostgreSQL `LEAST()` ignoriše `NULL` argumente kada postoji bar jedan nenulti argument, pa drugi rezultat iznosi `5`; ako su svi argumenti `NULL`, rezultat je `NULL`. Agregatni `MIN()` takođe ignoriše `NULL` redove. SQLite skalarni `min(10, NULL, 5)` vraća `NULL`, pa ova dva DBMS-a imaju važnu razliku: ne prenosi SQLite skalarni `min()` u PostgreSQL `LEAST()` uz pretpostavku istih pravila za `NULL`.

`LEAST()` poredi više vrednosti jednog reda; `MIN()` traži minimum vrednosti iste kolone ili izraza preko redova. Kada koristiš SQLAlchemy, `func.least()` i `func.min()` emituju različite SQL funkcije i ne mogu se zameniti bez razumevanja njihove uloge.

## 9. `WHERE`, `GROUP BY` i `HAVING`

`WHERE` filtrira ulazne redove pre izračunavanja minimuma; `GROUP BY` određuje grupu za svaki rezultat. Ako želiš da odbaciš grupe na osnovu izračunatog minimuma, uslov pripada u `HAVING`, na primer `HAVING MIN(milliseconds) < 180000`, a ne u `WHERE`. Detaljna obrada `HAVING` pripada kasnijoj lekciji ove oblasti.

## Česte greške

- **Očekuješ da `MIN()` vrati ceo red:** agregat vraća ekstremnu vrednost; za povezane kolone koristi podupit ili CTE pa spoji tabelu.
- **Pretpostaviš da postoji samo jedan minimum:** koristi jednakost sa podupitom da vratiš sve redove koji dele minimum.
- **Izabereš jedan red bez tie-breaker-a:** dodaj stabilnu sekundarnu kolonu u `ORDER BY`.
- **Tretiraš `NULL` kao nulu:** `MIN()` ignoriše `NULL`; prazan ulaz i skup bez nenultih vrednosti daju `NULL`.
- **Pomešaš `MIN(integer)` i `SUM(integer)` rezultatne tipove:** `MIN(integer)` vraća `integer`, dok `SUM(integer)` vraća `bigint`.
- **Koristiš celobrojno deljenje za kratka trajanja:** `MIN(milliseconds) / 60000` može dati `0`; koristi decimalni delilac kada želiš minute sa decimalama.
- **Osloniš se na isti tekstualni redosled u svim bazama:** rezultat zavisi od kolacije; navedi `COLLATE` kada je to potrebno.
- **Koristiš `MIN(text)` kao numeričku konverziju:** tekst se poredi kao tekst; validne numeričke stringove kastuj u numerički tip.
- **Pomešaš agregat sa funkcijom za argumente jednog reda:** PostgreSQL koristi `MIN()` preko redova, a `LEAST()` za više izraza jednog reda.
- **Preneseš SQLite skalarni `min()` bez provere `NULL` ponašanja:** SQLite vraća `NULL` ako je bilo koji skalarni argument `NULL`; PostgreSQL `LEAST()` preskače pojedinačni `NULL`.
- **Staviš uslov nad minimumom u `WHERE`:** koristi `HAVING` kada filtriraš formirane grupe prema agregatu.

## Vežbe

1. Pronađi najkraće trajanje numere i prikaži ga u milisekundama, celim minutima i decimalnim minutima.
2. Proveri `pg_typeof(MIN(milliseconds))` i uporedi sa `pg_typeof(SUM(milliseconds))`.
3. Pronađi najkraću numeru i uporedi `ORDER BY ... ASC LIMIT 1` sa filtriranjem na `MIN(milliseconds)`.
4. Prikaži sve numere koje dele globalni minimum; objasni kako upit postupa sa izjednačenjem.
5. Izračunaj najkraće trajanje po albumu pomoću `GROUP BY`.
6. Vrati sve numere koje dele minimum svog albuma tako što ćeš grupisane minimume spojiti nazad sa `tracks`.
7. Uporedi `MIN(value)` i `MIN(DISTINCT value)` nad `(5), (1), (1), (NULL)`.
8. Pronađi najmanji iznos računa iz SAD pomoću `FILTER` i `CASE`.
9. Uporedi `MIN(value)` pod podrazumevanom kolacijom i `MIN(value COLLATE "C")`.
10. Poredi tekstualne vrednosti `'100'`, `'9'`, `'10'` kao tekst i nakon cast-a u `integer`.
11. Uporedi PostgreSQL agregatni `MIN()` sa `LEAST()` nad `NULL` argumentima i SQLite skalarnim `min()`.
12. Nađi najraniji datum računa pomoću `MIN(invoice_date)`, pa vrati sve račune sa tim datumom.
13. Dodaj `HAVING MIN(milliseconds) < 180000` na grupisani upit i objasni razliku u odnosu na `WHERE`.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: `GREATEST` and `LEAST`](https://www.postgresql.org/docs/19/functions-conditional.html#FUNCTIONS-GREATEST-LEAST)
- [PostgreSQL 19: Collation Support](https://www.postgresql.org/docs/19/collation.html)
- [SQLite: Aggregate Functions — `min(X)`](https://www.sqlite.org/lang_aggfunc.html#minunc)
- [SQLite: Core Functions — scalar `min(X,Y,...)`](https://www.sqlite.org/lang_corefunc.html#min_scalar)
- [SQL vežbe za `MIN()`](../sql/06_postgresql_aggregate_functions/06_postgresql_MIN_function.sql)

## Povezivanje sa SQLAlchemy 2.0

SQLAlchemy `func.min()` generiše PostgreSQL agregat `MIN()`. Funkcija zadržava tip ulaznog izraza: minimum trajanja `Track.milliseconds` prenosi se kao Python `int`, a minimum `Invoice.total` kao `Decimal`. Za precizno deljenje trajanja kastuj delilac u `Numeric`, umesto da proslediš Python `float`:

```python
from sqlalchemy import Numeric, cast, func, select

from sqlalchemy_postgresql_chinook.models import Invoice, Track

minimum_duration = select(func.min(Track.milliseconds)).scalar_subquery()
tracks_with_global_minimum = (
    select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
    .where(Track.milliseconds == minimum_duration)
    .order_by(Track.track_id)
)

album_minima = (
    select(
        Track.album_id.label("album_id"),
        func.min(Track.milliseconds).label("shortest_milliseconds"),
    )
    .where(Track.album_id.is_not(None))
    .group_by(Track.album_id)
    .subquery("album_minima")
)
tracks_with_album_minimum = (
    select(Track.album_id, Track.track_id, Track.name, Track.milliseconds)
    .join(
        album_minima,
        (album_minima.c.album_id == Track.album_id)
        & (album_minima.c.shortest_milliseconds == Track.milliseconds),
    )
    .where(Track.album_id.is_not(None))
    .order_by(Track.album_id, Track.track_id)
)

shortest_minutes = select(
    func.min(Track.milliseconds) / cast(60_000, Numeric)
)
smallest_invoices = select(
    func.min(Invoice.total).label("smallest_invoice"),
    func.min(Invoice.total)
    .filter(Invoice.billing_country == "USA")
    .label("smallest_us_invoice"),
)
```

`scalar_subquery()` pretvara SELECT koji vraća jednu vrednost u izraz koji može da se poredi sa svakom numerom. Grupisani podupit čuva jedan minimum po albumu; spajanje po albumu i trajanju zatim vraća sve redove koji odgovaraju minimumu, uključujući izjednačene numere.

Pokretljivi primer koji proverava globalni minimum, najkraće numere po albumu, uslovni minimum računa i razliku između agregatnog minimuma i skalarnog `LEAST()` nalazi se u [SQLAlchemy `MIN()` vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/06_min_function.py). Primer koristi postojeći read-only `SessionLocal`; nemoj pozivati `Base.metadata.create_all()` niti menjati Chinook bazu.
