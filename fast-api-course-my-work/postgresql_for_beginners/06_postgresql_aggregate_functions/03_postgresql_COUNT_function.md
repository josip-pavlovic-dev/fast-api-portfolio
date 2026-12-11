# 03. PostgreSQL funkcija `COUNT()`

`COUNT()` broji ulazne redove ili nenulte vrednosti izraza. Ova lekcija se nadovezuje na [uvod u PostgreSQL agregatne funkcije](./01_introduction_to_postgresql_aggregate_functions.md) i obrađuje razliku između `COUNT(*)`, `COUNT(izraz)` i `COUNT(DISTINCT izraz)`, grupisanje, uslovno brojanje i čestu zamku sa `LEFT JOIN`-om. Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`.

## Ciljevi lekcije

- Odabrati oblik `COUNT()` koji odgovara pitanju: broj redova, broj popunjenih vrednosti ili broj različitih vrednosti.
- Razumeti da se broje samo vrednosti različite od `NULL` u `COUNT(izraz)` i `COUNT(DISTINCT izraz)`.
- Proveriti zašto `COUNT(*)` i `COUNT(izraz)` daju različite rezultate posle `LEFT JOIN`-a.
- Koristiti `GROUP BY`, `HAVING`, `FILTER` i `CASE` za brojanje grupa i uslovnih podskupova.
- Znati PostgreSQL tip rezultata i odgovarajuće SQLAlchemy 2.0 izraze.

## 1. Tri oblika `COUNT()`

PostgreSQL podržava tri oblika važna za početno brojanje:

| Oblik | Šta broji | Kako postupa sa `NULL` |
| --- | --- | --- |
| `COUNT(*)` | Svaki ulazni red jednom | Broji red čak i kada su mu neke ili sve kolone `NULL`. |
| `COUNT(izraz)` | Redove u kojima je rezultat izraza različit od `NULL` | Preskače redove u kojima izraz daje `NULL`. |
| `COUNT(DISTINCT izraz)` | Različite vrednosti izraza koje nisu `NULL` | Preskače `NULL`, a ponovljenu vrednost broji jednom. |

`COUNT(*)` ne broji kolone niti popunjene ćelije; zvezdica znači da se broji red. `COUNT(izraz)` proverava samo da li je rezultat izraza `NULL`, a ne da li je numerički različit od nule, tekstualno neprazan ili „smislen“ za aplikaciju.

`COUNT(1)` daje isti broj kao `COUNT(*)` zato što je literal `1` nenulta vrednost za svaki red. `COUNT(*)` je jasniji zapis namere da se broje redovi; nemoj birati `COUNT(1)` očekujući da bude brži.

U PostgreSQL-u sva tri oblika vraćaju `bigint` (`int8`), a ne `integer`. Sa `psycopg` drajverom SQLAlchemy rezultat `bigint` čita kao Python `int`.

## 2. Brojanje redova i vrednosti u Chinook podacima

Brojanje kupaca prikazuje razliku između celog reda, popunjene kolone i različitih vrednosti:

```sql
SELECT
    COUNT(*) AS customer_rows,
    COUNT(company) AS non_null_companies,
    COUNT(DISTINCT country) AS distinct_countries,
    pg_typeof(COUNT(*)) AS count_type
FROM public.customers;
```

U trenutnoj kopiji rezultat je `59 | 10 | 24 | bigint`: tabela ima 59 kupaca, 10 vrednosti kolone `company` nije `NULL`, a 24 različite vrednosti kolone `country` su nenulte. Vrednost `0`, prazan tekst `''` i `FALSE` takođe bi se računali u `COUNT(izraz)`, jer su to vrednosti različite od `NULL`.

Za račune, sva tri oblika otkrivaju da su iznosi popunjeni, ali da se neke vrednosti ponavljaju:

```sql
SELECT
    COUNT(*) AS invoice_rows,
    COUNT(total) AS totals_present,
    COUNT(DISTINCT total) AS distinct_totals
FROM public.invoices;
```

Rezultat je `412 | 412 | 23`: ima 412 redova računa, svih 412 imaju `total`, a taj iznos ima 23 različite vrednosti. Razlika `COUNT(*) - COUNT(total)` za istu grupu ulaznih redova može se koristiti za brojanje redova u kojima je dati izraz `NULL`.

## 3. `NULL`, nula, prazne vrednosti i duplikati

Za numerički izraz, sledeći skup ima pet redova, tri nenulte vrednosti i dve različite nenulte vrednosti:

```sql
WITH sample(value) AS (
    VALUES (NULL::integer), (NULL::integer), (0), (0), (1)
)
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    COUNT(DISTINCT value) AS distinct_non_null_count,
    COUNT(*) - COUNT(value) AS null_count
FROM sample;
```

Rezultat je `5 | 3 | 2 | 2`. `COUNT(*)` broji oba reda sa `NULL`; `COUNT(value)` ih preskače, ali broji obe nule i jedinicu; `COUNT(DISTINCT value)` broji samo različite nenulte vrednosti `0` i `1`.

Prazan tekst je takođe vrednost, a ne `NULL`. Pošto je PostgreSQL strogo tipiziran, primer za tekstualne vrednosti koristi tekstualne literale:

```sql
WITH sample(value) AS (
    VALUES (NULL::text), (''), ('x'), ('x')
)
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    COUNT(DISTINCT value) AS distinct_non_null_count
FROM sample;
```

Rezultat je `4 | 3 | 2`: prazan tekst i `x` se broje, a ponovljeni `x` se računa jednom u `COUNT(DISTINCT value)`. U poređenju sa SQLite-om, ovde svaka vrednost kolone ima definisan PostgreSQL tip; ne mešaj proizvoljno cele brojeve i tekst u jednom `VALUES` stupcu bez eksplicitnih konverzija.

`COUNT(DISTINCT value)` nije isto što i `SELECT DISTINCT value`. `SELECT DISTINCT` može vratiti jedan red sa `NULL`, dok `COUNT(DISTINCT value)` izostavlja `NULL` iz rezultata brojanja.

## 4. Brojanje grupa

`COUNT()` može da izračuna broj numera za svaki album. `GROUP BY` formira po jednu grupu za svaki `album_id`, a `ORDER BY` određuje redosled prikaza:

```sql
SELECT
    album_id,
    COUNT(*) AS track_rows,
    COUNT(track_id) AS track_ids
FROM public.tracks
GROUP BY album_id
ORDER BY track_rows DESC, album_id
LIMIT 5;
```

U trenutnoj kopiji prvih pet grupa sadrže `57`, `34`, `30`, `26` i `25` numera. `track_id` je primarni ključ i nije `NULL`, pa su `COUNT(*)` i `COUNT(track_id)` ovde jednaki. Ako bi se brojao izraz koji može biti `NULL`, te dve kolone bi se mogle razlikovati.

Uslov nad pojedinačnim redovima pripada `WHERE`, dok se uslov nad već izračunatim brojem grupe piše u `HAVING`. Na primer, `WHERE milliseconds >= 60000` uklanja kratke numere pre brojanja, dok `HAVING COUNT(*) >= 20` zadržava samo albume sa najmanje 20 numera. Detalji redosleda `WHERE`, `GROUP BY` i `HAVING` obrađeni su u [uvodnoj lekciji oblasti](./01_introduction_to_postgresql_aggregate_functions.md).

Za ukupan broj grupa koje ispunjavaju `HAVING` uslov, grupisani upit se može obaviti podupitom i spolja prebrojati njegovi redovi:

```sql
SELECT COUNT(*) AS albums_with_at_least_20_tracks
FROM (
    SELECT album_id
    FROM public.tracks
    GROUP BY album_id
    HAVING COUNT(*) >= 20
) AS qualifying_albums;
```

`HAVING` uklanja cele grupe, a spoljašnji `COUNT(*)` broji preostale grupe. Nemoj pisati `WHERE COUNT(*) >= 20`: `WHERE` filtrira ulazne redove pre izračunavanja agregata.

## 5. Prazan skup i grupa sa vrednostima `NULL`

Agregatni upit bez `GROUP BY` vraća jedan rezultatni red i kada ulazni skup nema nijedan red; `COUNT(*)` i `COUNT(izraz)` tada vraćaju `0`:

```sql
SELECT
    COUNT(*) AS row_count,
    COUNT(total) AS non_null_totals
FROM public.invoices
WHERE FALSE;
```

Rezultat je `0 | 0`. Ako se prazan ulaz grupiše, ne formira se nijedna grupa i upit vraća nula rezultatnih redova:

```sql
SELECT album_id, COUNT(*) AS track_count
FROM public.tracks
WHERE FALSE
GROUP BY album_id;
```

Postojeća grupa može imati redove čiji je brojivi izraz u svim redovima `NULL`. Tada `COUNT(*)` broji postojeće redove, a `COUNT(izraz)` je nula:

```sql
WITH sample(group_id, value) AS (
    VALUES (1, NULL::integer), (1, NULL::integer)
)
SELECT
    group_id,
    COUNT(*) AS rows_in_group,
    COUNT(value) AS non_null_values
FROM sample
GROUP BY group_id;
```

Rezultat je `1 | 2 | 0`. Razlikuj prazan ulaz, postojeću grupu sa svim `NULL` vrednostima i grupu koja uopšte ne postoji; `COUNT()` može pomoći da se ta stanja razlikuju.

## 6. Uslovno brojanje: `FILTER` i `CASE`

Uslovno brojanje računa samo redove koji zadovoljavaju predikat. PostgreSQL podržava `FILTER (WHERE ...)` neposredno uz agregat, tako da jedan `SELECT` može izračunati ukupan broj i više uslovnih brojeva nad istim ulaznim redovima:

```sql
SELECT
    COUNT(*) AS all_invoice_rows,
    COUNT(*) FILTER (WHERE total >= 10) AS invoices_at_least_10,
    COUNT(CASE WHEN total >= 10 THEN 1 END) AS case_count,
    COUNT(CASE WHEN total >= 10 THEN 1 ELSE 0 END) AS count_with_else_zero
FROM public.invoices;
```

U trenutnoj kopiji prvi broj je `412`, a uslov zadovoljavaju 64 računa, pa su `invoices_at_least_10` i `case_count` jednaki `64`. Poslednji izraz vraća `412`, jer `CASE` vraća `0` za redove koji ne zadovoljavaju uslov, a nula nije `NULL` i zato se računa.

`FILTER` uslov utiče samo na agregat uz koji stoji. Nasuprot tome, `WHERE total >= 10` uklanja redove iz celog upita i menja ulaz svakog izabranog izraza. Ako treba samo odgovor na pitanje da li postoji bar jedan red koji ispunjava uslov, `EXISTS` može jasnije iskazati nameru od brojanja svih takvih redova.

## 7. Više kolona i jedinstvene kombinacije

`COUNT(DISTINCT izraz)` broji različite vrednosti jednog izraza. Za broj različitih kombinacija više kolona koristi podupit sa `SELECT DISTINCT`, pa spoljašnji `COUNT(*)` broji njegove rezultatne redove:

```sql
SELECT COUNT(*) AS distinct_country_city_pairs
FROM (
    SELECT DISTINCT billing_country, billing_city
    FROM public.invoices
) AS country_city_pairs;
```

U trenutnoj kopiji postoji 53 različite kombinacije države i grada. Ovaj obrazac je prenosiv između PostgreSQL-a i SQLite-a i jasnije pokazuje da se jedinstvenost odnosi na ceo par, a ne na jednu kolonu. `SELECT DISTINCT` može zadržati kombinaciju koja sadrži `NULL`; spoljašnji `COUNT(*)` broji i taj red. Ako takve kombinacije ne treba računati, filtriraj nedostajuće komponente unutar podupita.

Nemoj koristiti `COUNT(DISTINCT *)`: to nije ispravan način za brojanje jedinstvenih redova. Izaberi eksplicitno kolone koje određuju jedinstvenost.

## 8. `COUNT()` posle `JOIN`-a

`COUNT()` broji redove koje je proizveo ceo upit, uključujući spojeve. Na relaciji jedan-prema-više jedan red roditelja može se ponoviti za više povezanih redova, pa broj parova spoja nije isto što i broj jedinstvenih roditelja.

Za brojanje izvođača i albuma koristi `LEFT JOIN` i uporedi ukupan broj redova spoja sa brojem stvarnih albuma i jedinstvenih izvođača:

```sql
SELECT
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS matched_albums,
    COUNT(DISTINCT ar.artist_id) AS distinct_artists,
    COUNT(*) FILTER (WHERE al.album_id IS NULL) AS artists_without_albums
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id;
```

U trenutnoj bazi rezultat je `418 | 347 | 275 | 71`: postoje 275 izvođača i 347 albuma, a 71 izvođač nema album. Zbog `LEFT JOIN`-a svaki izvođač bez albuma ipak proizvodi jedan NULL-prošireni red; taj red ulazi u `COUNT(*)`, ali `al.album_id` je `NULL` i ne ulazi u `COUNT(al.album_id)`.

Brojanje po izvođaču prikazuje isti obrazac za pojedinačnu grupu:

```sql
SELECT
    ar.artist_id,
    ar.name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.name
HAVING COUNT(al.album_id) = 0
ORDER BY ar.artist_id
LIMIT 5;
```

Za svakog vraćenog izvođača `joined_rows` je `1`, dok je `album_count` `0`. Ako je cilj broj jedinstvenih roditelja nakon spoja, broji primarni ključ sa `COUNT(DISTINCT ar.artist_id)`; ako je cilj broj povezanih redova, broji nenulti ključ deteta.

## 9. PostgreSQL tip rezultata i praktična napomena

`COUNT()` u PostgreSQL-u vraća `bigint`, čak i kada je stvarni rezultat mali, kao što je broj kupaca u ovoj kopiji. SQLAlchemy i `psycopg` vraćaju taj rezultat kao Python `int`. `COUNT(*)` računa redove vidljive upitu; za veoma velike tabele tačno brojanje može zahtevati čitanje velikog broja redova ili indeksnih stavki i nije bezuslovno konstantnovremenska operacija. Procena planera nije zamena za tačan broj iz upita.

Semantika `COUNT(*)`, `COUNT(izraz)`, `NULL` i grupisanja prenosi se i na druge sisteme. PostgreSQL koristi strože tipove od uobičajenih SQLite tabela, vraća `bigint` za `COUNT()` i podržava `FILTER` za uslovno računanje agregata; SQLite specifičnosti kao `NOCASE` kolacija ne treba prenositi kao opšta PostgreSQL pravila.

## 10. Povezivanje sa SQLAlchemy 2.0

`func.count()` sastavlja SQL `COUNT(*)`, `func.count(Model.column)` broji nenulte vrednosti te kolone, a `func.count(func.distinct(Model.column))` broji različite nenulte vrednosti. SQLAlchemy izrazi odgovaraju istim SQL pravilima; oni ne menjaju ponašanje `NULL` niti broj redova koji je nastao posle spajanja:

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.models import Album, Artist, Customer, Invoice

customer_counts = select(
    func.count().label("customer_rows"),
    func.count(Customer.company).label("non_null_companies"),
    func.count(func.distinct(Customer.country)).label("distinct_countries"),
).select_from(Customer)

artist_album_summary = (
    select(
        func.count().label("joined_rows"),
        func.count(Album.album_id).label("matched_albums"),
        func.count(func.distinct(Artist.artist_id)).label("distinct_artists"),
        func.count()
        .filter(Album.album_id.is_(None))
        .label("artists_without_albums"),
    )
    .select_from(Artist)
    .outerjoin(Album, Album.artist_id == Artist.artist_id)
)

invoice_counts = select(
    func.count().label("all_invoices"),
    func.count()
    .filter(Invoice.total >= 10)
    .label("invoices_at_least_10"),
).select_from(Invoice)
```

`.filter()` na agregatnom izrazu generiše PostgreSQL `FILTER (WHERE ...)`, a `.outerjoin()` čuva izvođače bez albuma. Pokretljivi primer za kupce, račune, grupisanje numera, jedinstvene kombinacije i brojanje nakon `LEFT JOIN`-a nalazi se u [SQLAlchemy `COUNT()` vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/03_count_function.py).

Vežba koristi postojeći `SessionLocal` sa read-only transakcijama; ne pozivaj `Base.metadata.create_all()` niti menjaj kursnu bazu.

## Česte greške

- **Koristiš `COUNT(kolona)` za broj svih redova:** `NULL` vrednosti se preskaču; za ukupan broj redova koristi `COUNT(*)`.
- **Tumačiš „nenulta“ kao „različita od nule“:** `0`, `FALSE` i `''` se broje ako nisu `NULL`.
- **Pretpostaviš da `COUNT(DISTINCT izraz)` broji redove:** uklanjaju se ponovljene vrednosti jednog izraza, ne identiteti redova.
- **Koristiš `COUNT(CASE WHEN uslov THEN 1 ELSE 0 END)`:** `ELSE 0` je nenulta vrednost i broji i redove koji ne zadovoljavaju uslov.
- **Brojiš dete pomoću `COUNT(*)` posle `LEFT JOIN`-a:** NULL-prošireni red roditelja se i dalje broji; za poklopljenu decu koristi `COUNT(desni_ključ)`.
- **Zaboraviš umnožavanje redova nakon spoja:** broj redova spoja može biti veći od broja jedinstvenih roditelja.
- **Staviš uslov agregata u `WHERE`:** upotrebi `HAVING`, `FILTER` ili spoljašnji upit, u zavisnosti od namere.
- **Očekuješ rezultatne redove po grupi iz praznog ulaza:** prazan ulaz sa `GROUP BY` nema grupe.
- **Koristiš `COUNT(DISTINCT *)`:** izaberi kolone eksplicitno i, za kombinacije, koristi podupit sa `SELECT DISTINCT`.

## Vežbe

1. Uporedi `COUNT(*)`, `COUNT(company)` i `COUNT(DISTINCT country)` u `public.customers`.
2. Uporedi broj računa, broj nenultih iznosa i broj različitih iznosa u `public.invoices`.
3. Izračunaj `COUNT(*)`, `COUNT(value)` i `COUNT(DISTINCT value)` za numeričke vrednosti `(NULL), (NULL), (0), (0), (1)`.
4. Prebroj numere po albumu i sortiraj grupe po broju numera opadajuće, uz `album_id` kao tie-breaker.
5. Izbroj račune čiji je iznos najmanje `10` pomoću `FILTER` i `CASE`; zatim proveri grešku `ELSE 0`.
6. Prebroj različite parove `billing_country` i `billing_city` pomoću podupita sa `SELECT DISTINCT`.
7. Uporedi `COUNT(*)` i `COUNT(al.album_id)` u `LEFT JOIN`-u izvođača i albuma; pronađi izvođače bez albuma.
8. Uporedi prazan agregatni ulaz, postojeću grupu sa samo `NULL` vrednostima i prazan grupisani ulaz.
9. Uporedi broj redova `JOIN`-a sa brojem različitih roditeljskih i dečjih ključeva.
10. Objasni zašto `COUNT(1)` daje isti rezultat kao `COUNT(*)`, ali zašto je `COUNT(*)` jasniji.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Built-in Aggregate Functions — `count(X)` i `count(*)`](https://www.sqlite.org/lang_aggfunc.html#count)
- [SQLAlchemy 2.0: SQL and Generic Functions](https://docs.sqlalchemy.org/en/20/core/functions.html)
- [Read-only SQL vežbe za `COUNT()`](../sql/06_postgresql_aggregate_functions/03_postgresql_COUNT_function.sql)
