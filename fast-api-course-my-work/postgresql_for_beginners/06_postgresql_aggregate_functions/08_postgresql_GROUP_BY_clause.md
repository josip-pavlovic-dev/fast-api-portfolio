# 08. PostgreSQL klauzula `GROUP BY`

`GROUP BY` deli redove upita u grupe na osnovu jedne ili više kolona ili izraza. Agregatne funkcije kao što su `COUNT()`, `SUM()`, `AVG()`, `MIN()`, `MAX()` i `STRING_AGG()` zatim računaju poseban rezultat za svaku grupu. Ova lekcija se uparuje sa [SQLite lekcijom o `GROUP BY`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/08_sqlite_GROUP_BY_clause.md) i naglašava pravila PostgreSQL-a za izabrane kolone, tipove datuma, `NULL`, prazne ulaze i grupisanje posle `JOIN`-a.

Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. SQL blokovi su read-only: čitaju Chinook podatke ili koriste privremene CTE-jeve koji postoje samo tokom jednog upita.

## Ciljevi lekcije

- Objasniti kako `GROUP BY` pretvara redove u grupe i vraća jedan rezultatni red po grupi.
- Grupisati po jednoj koloni, kombinaciji kolona i izrazu.
- Kombinovati više agregata u istom grupisanom upitu i pravilno tumačiti njihov opseg.
- Razlikovati filtriranje redova pomoću `WHERE` od filtriranja grupa pomoću `HAVING`, čija je sintaksa tema sledeće lekcije.
- Razumeti grupisanje `NULL` ključeva, agregate nad `NULL` vrednostima i razliku između praznog ulaza sa i bez `GROUP BY`.
- Uočiti da `GROUP BY` sam ne sortira rezultate i da `JOIN` može promeniti broj redova koji ulaze u agregate.
- Prepoznati stroža PostgreSQL pravila za kolone u `SELECT` listi i izbeći SQLite-ove neodređene „bare columns“.
- Sastaviti grupisani upit u SQLAlchemy 2.0 pomoću `.group_by()`.

## 1. Od ulaznih redova do grupnih rezultata

U običnom upitu rezultat može imati po jedan red za svaki red iz tabela. Kada se koristi `GROUP BY`, SQL deli ulazne redove prema vrednostima grupnih izraza; svi redovi sa istom kombinacijom grupnih vrednosti pripadaju istoj grupi. Agregati se zatim računaju unutar svake grupe, pa upit vraća po jedan rezultatni red za svaku grupu koja postoji.

```text
SELECT grupni_izraz [, drugi_grupni_izraz, ...],
       agregat(izraz) [, drugi_agregat, ...]
FROM tabela
[JOIN ...]
[WHERE uslov_za_ulazne_redove]
GROUP BY grupni_izraz [, drugi_grupni_izraz, ...]
[HAVING uslov_za_grupe]
[ORDER BY izlazni_izraz [, ...]];
```

`GROUP BY` je opcionalan u `SELECT` upitu. Bez njega agregatni upit računa zbirni rezultat nad celim ulaznim skupom; sa njim računa odvojen rezultat za svaku grupu. `HAVING` se često koristi uz grupisanje, ali će njegova namena i pravila biti detaljno obrađeni u sledećoj lekciji.

```mermaid
flowchart LR
    A["FROM i JOIN: ulazni redovi"] --> B["WHERE: ukloni pojedinačne redove"]
    B --> C["GROUP BY: napravi grupe"]
    C --> D["Agregati: izračunaj vrednosti po grupi"]
    D --> E["HAVING: opciono filtriraj cele grupe"]
    E --> F["SELECT: prikaži grupne izraze i agregate"]
    F --> G["ORDER BY: uredi izlazne redove"]
```

Ovaj dijagram prikazuje logički model koji pomaže u razumevanju rezultata, a ne obavezni fizički redosled kojim PostgreSQL mora da izvrši svaki korak. Optimizator može da izabere drugi fizički plan dok čuva definisanu semantiku upita.

## 2. Broj i statistike numera po albumu

Pitanje „koliko numera i kakva su njihova trajanja po albumu?“ traži jednu grupu za svaki `album_id`. Upit može da izračuna više agregata nad istim članovima grupe:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count,
    MIN(milliseconds) AS shortest_ms,
    MAX(milliseconds) AS longest_ms,
    ROUND(AVG(milliseconds), 2) AS average_ms,
    SUM(milliseconds) AS total_ms
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 5;
```

U trenutnoj kopiji prvih pet grupa su albumi `1`–`5`. Album `1` ima 10 numera, najkraće trajanje `199836` ms, najduže `343719` ms, prosek `240041.50` ms i zbir `2400415` ms; album `2` ima jednu numeru, pa su joj minimum, maksimum i prosek jednaki `342562` ms. Brojevi su rezultat provere trenutne baze i mogu se promeniti ako se radna kopija podataka izmeni.

`GROUP BY album_id` ne grupiše po poziciji reda niti pravi jednu grupu po svakom ulaznom redu; pravi jednu grupu po različitoj vrednosti `album_id`. `COUNT(*)` broji ulazne redove svake grupe, a ostali agregati zasebno obrađuju trajanja u toj grupi. `track_id` je primarni ključ i ne može biti `NULL`, pa bi `COUNT(track_id)` ovde dao isti broj kao `COUNT(*)`; uopšteno, `COUNT(izraz)` preskače redove gde je izraz `NULL`.

U ovoj kopiji svih 3503 numera imaju dodeljen album, pa uslov `WHERE album_id IS NOT NULL` trenutno ne uklanja redove. Uslov ipak jasno izražava da primer traži statistiku poznatih albuma; ako želiš posebnu grupu za numere bez albuma, ukloni uslov i grupiši i te redove.

## 3. Grupisanje po kombinaciji kolona

Kada navedeš više grupnih izraza, ključ grupe je njihova kombinacija, kao torka vrednosti. Sledeći upit pravi zasebnu grupu za svaki par države i grada računa:

```sql
SELECT
    billing_country,
    billing_city,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY billing_country, billing_city
ORDER BY billing_country, billing_city
LIMIT 5;
```

Prvi parovi u trenutnoj kopiji su `Argentina`–`Buenos Aires`, `Australia`–`Sidney`, `Austria`–`Vienne`, `Belgium`–`Brussels` i `Brazil`–`Brasília`; svaki od ovih parova trenutno ima 7 računa. Par `(billing_country, billing_city)` predstavlja ključ grupe, pa dva grada u istoj državi ostaju različite grupe.

Redosled izraza u `GROUP BY` ne zamenjuje značenje grupisanja po kombinaciji: za grupe `(country, city)` moraju biti obuhvaćene obe vrednosti. U `SELECT` listi možeš prikazati grupne izraze i agregate nad ostalim kolonama; ne možeš proizvoljno prikazati jednu vrednost iz grupe koja nema jasno grupno značenje.

## 4. Grupisanje po izrazu, na primer mesecu računa

Grupni izraz može da bude funkcija ili računanje, a ne samo ime kolone. PostgreSQL tabela `invoices` čuva `invoice_date` kao vremenski tip, pa `date_trunc('month', invoice_date)` svodi svaki datum na početak njegovog meseca:

```sql
SELECT
    date_trunc('month', invoice_date) AS invoice_month,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY date_trunc('month', invoice_date)
ORDER BY invoice_month
LIMIT 5;
```

Prvih pet rezultata počinju mesecom `2009-01-01 00:00:00`, sa 6 računa i zbirom `35.64`; zatim sledi februar 2009. sa 7 računa i zbirom `37.62`. `date_trunc()` vraća vrednost vremenskog tipa, a ne tekstualnu oznaku meseca, zato rezultat prikazuje prvi dan meseca u ponoć. U ovom modelu `invoice_date` je `timestamp without time zone`; kod `timestamptz` vremenska zona bi uticala na tumačenje granica meseca.

U SQLite Chinook bazi `InvoiceDate` je tekstualna vrednost, pa uparen primer iz SQLite materijala izdvaja `YYYY-MM` pomoću `substr(InvoiceDate, 1, 7)`. PostgreSQL primer koristi tip i funkciju prilagođenu PostgreSQL šemi. U oba slučaja grupiši po istom izrazu koji definiše mesec; radi čitljivosti ponovi izraz u `GROUP BY` umesto da se oslanjaš na numeričku poziciju poput `GROUP BY 1`.

## 5. `WHERE` filtrira ulazne redove

`WHERE` se primenjuje pre grupisanja, pa određuje koje pojedinačne redove agregati uopšte vide. Ovaj primer zadržava numere od najmanje jedne minute, a zatim broji i računa prosek samo za preostale numere svakog albuma:

```sql
SELECT
    album_id,
    COUNT(*) AS tracks_at_least_one_minute,
    ROUND(AVG(milliseconds), 2) AS average_ms
FROM public.tracks
WHERE album_id IS NOT NULL
  AND milliseconds >= 60000
GROUP BY album_id
ORDER BY tracks_at_least_one_minute DESC, album_id
LIMIT 5;
```

U aktuelnoj bazi prvih pet rezultata po broju dugih numera počinju albumima `141` sa 57 numera, `23` sa 34 i `73` sa 30. Prosek se odnosi samo na numere koje su zadovoljile `WHERE`, ne na sve numere albuma.

Ako želiš da odbaciš celu grupu na osnovu izračunatog broja ili zbira, to nije uslov nad jednim ulaznim redom i ne pripada u `WHERE`. Takav uslov se piše u `HAVING`; pogledaj plan u [README-u oblasti 06](./README.md) za sledeću lekciju o toj klauzuli.

## 6. `NULL` grupni ključ i `NULL` vrednosti agregata

`GROUP BY` ne uklanja redove čiji je grupni ključ `NULL`. Svi redovi sa `NULL` vrednošću u tom izrazu pripadaju istoj grupi. To je pravilo grupisanja, iako poređenje `NULL = NULL` u običnom SQL uslovu ne daje `TRUE`.

```sql
WITH sample(category, amount) AS (
    VALUES
        ('food'::text, 10::numeric),
        (NULL::text, 5::numeric),
        (NULL::text, 7::numeric),
        ('food'::text, 2::numeric),
        ('empty'::text, NULL::numeric),
        ('empty'::text, NULL::numeric)
)
SELECT
    category,
    COUNT(*) AS row_count,
    COUNT(amount) AS non_null_amounts,
    SUM(amount) AS total
FROM sample
GROUP BY category
ORDER BY category NULLS FIRST;
```

Rezultat ima tri grupe: `NULL` sa dva reda i zbirom `12`, `empty` sa dva reda ali bez poznatih iznosa, i `food` sa dva reda i zbirom `12`. Za grupu `empty`, `COUNT(*)` je `2`, `COUNT(amount)` je `0`, a `SUM(amount)` je `NULL`. Grupa nije nestala samo zato što je svaka vrednost koju sabiramo `NULL`.

Ako želiš da ukloniš nepoznate kategorije pre grupisanja, koristi `WHERE category IS NOT NULL` nad izvornim izrazom ili kolonama. To je različita odluka od grupisanja: `WHERE` uklanja ulazne redove, dok `GROUP BY` čuva jednu grupu za sve `NULL` ključeve koji ostanu.

## 7. Prazan ulaz: nula grupa naspram jedne implicitne grupe

Grupisani upit nad praznim ulazom nema članove od kojih bi formirao grupe, pa vraća nula redova:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
WHERE FALSE
GROUP BY album_id;
```

Nasuprot tome, agregatni upit bez `GROUP BY` računa nad jednom implicitnom grupom čak i kada `WHERE` ukloni sve redove:

```sql
SELECT
    COUNT(*) AS input_rows,
    SUM(milliseconds) AS total_ms
FROM public.tracks
WHERE FALSE;
```

Drugi upit vraća jedan red: `input_rows` je `0`, a `total_ms` je `NULL`. To je važno za aplikacije koje koriste `one()` ili očekuju rezultatni red: prisustvo `GROUP BY` menja oblik praznog rezultata. Isto tako, agregat nad postojećom grupom čiji su svi izrazi `NULL` vraća grupu sa rezultatom agregata `NULL`, dok prazan grupisani ulaz ne vraća nijednu grupu.

## 8. Izabrane kolone moraju imati jasno grupno značenje

Uobičajeno i prenosivo pravilo je: svaki izraz u `SELECT` listi koji nije agregat mora biti obuhvaćen grupisanjem. Sledeći oblik je jasan jer je `album_id` grupni ključ:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id;
```

Ovaj upit nije validan u PostgreSQL-u zato što jedan album može imati mnogo različitih naziva numera, a grupisanje po `album_id` ne definiše koji `name` treba prikazati:

```sql
SELECT album_id, name, COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id;
```

SQLite dopušta takvu negrupisanu kolonu, koja se naziva _bare column_, i može prikazati vrednost iz neodređenog reda grupe. Nemoj zavisiti od tog rezultata: nije prenosiv i ne predstavlja pravilo za izbor jednog reda. Ako želiš da svaki naziv bude poseban deo grupnog ključa, dodaj `name` u `GROUP BY`; tada će se, međutim, izračunavati grupe po paru `(album_id, name)`, a ne jedan zbir po albumu.

PostgreSQL ima ograničenu funkcionalnu zavisnost kao izuzetak: kada je primarni ključ tabele uključen u grupni ključ, druge kolone te tabele mogu biti određene tim ključem. Na primer, `albums.album_id` je primarni ključ pa PostgreSQL može prihvatiti prikaz `albums.title` uz grupisanje samo po `albums.album_id`. Za čitljivost i prenosivost ipak je često bolje eksplicitno navesti i `title` u `GROUP BY`, naročito u nastavnim primerima i upitima koji uključuju više tabela.

## 9. `GROUP BY`, `DISTINCT` i redosled rezultata

`GROUP BY` može da se koristi i bez agregata, ali kada je jedina namera da se uklone duplikati, `SELECT DISTINCT` jasnije izražava cilj:

```sql
SELECT DISTINCT billing_country
FROM public.invoices
ORDER BY billing_country;
```

Ovaj upit vraća jedinstvene države računa. Grupisanje po `billing_country` bez agregata može prikazati slične vrednosti, ali postaje korisnije kada za svaku državu dodaješ `COUNT(*)`, `SUM(total)` ili drugi grupni rezultat. `DISTINCT` nad celom `SELECT` listom uklanja duplikate kombinacija izabranih izraza; ne izračunava zbir ili broj članova grupe.

`GROUP BY` ne garantuje redosled izlaznih grupa. Ako redosled ima značaj, navedi `ORDER BY`; za stabilan redosled dodaj tie-breaker, na primer `ORDER BY track_count DESC, album_id`. PostgreSQL može prikazati grupe drugim redom nakon promene plana upita, indeksa ili podataka ako upit nema odgovarajući `ORDER BY`.

## 10. Grupisanje posle `JOIN`-a

`GROUP BY` obrađuje redove koje je proizveo ceo `FROM` izraz, uključujući spojeve. Ako jedan album ima mnogo numera, taj album će se ponoviti jednom za svaku spojenu numeru; zato brojanje albuma posle spajanja sa numerama treba da broji jedinstvene `album_id` vrednosti:

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    COUNT(DISTINCT al.album_id) AS album_count,
    COUNT(t.track_id) AS track_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
LEFT JOIN public.tracks AS t
    ON t.album_id = al.album_id
GROUP BY ar.artist_id, ar.name
ORDER BY track_count DESC, ar.artist_id
LIMIT 5;
```

U trenutnoj kopiji prvih pet izvođača po broju numera su `Iron Maiden` sa 21 albumom i 213 numera, `U2` sa 10 albuma i 135 numera, `Led Zeppelin` sa 14 albuma i 114 numera, `Metallica` sa 10 albuma i 112 numera i `Deep Purple` sa 11 albuma i 92 numere. `COUNT(t.track_id)` broji spojene numere; `COUNT(DISTINCT al.album_id)` sprečava da se isti album broji ponovo za svaku njegovu numeru.

`LEFT JOIN` čuva i izvođača bez albuma. Na redovima bez poklapanja, `COUNT(*)` bi video jedan NULL-prošireni red i vratio `1`, dok bi `COUNT(al.album_id)` preskočio `NULL` ključ i vratio `0`. Ovaj izolovani primer prikazuje razliku bez zavisnosti od toga koji izvođači trenutno postoje u bazi:

```sql
WITH artists(artist_id, artist_name) AS (
    VALUES
        (1::integer, 'Artist without album'::text),
        (2, 'Artist with album')
),
albums(album_id, artist_id) AS (
    VALUES (101::integer, 2::integer)
)
SELECT
    ar.artist_id,
    ar.artist_name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM artists AS ar
LEFT JOIN albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.artist_name
ORDER BY ar.artist_id;
```

Pre bilo kakve agregacije posle više spojeva proveri šta predstavlja jedan ulazni red. `COUNT(DISTINCT parent_id)` može biti ispravan za jedinstvene roditelje, ali `SUM(DISTINCT amount)` nije opšte rešenje za ponovljene roditeljske iznose: ono uklanja jednake iznose, ne duplikate istog poslovnog zapisa.

## 11. Šta je prenosivo, a šta se razlikuje u PostgreSQL-u?

Ideja grupisanja, kombinovanje grupnih ključeva sa agregatima, obrada `NULL` ključeva i potreba za eksplicitnim `ORDER BY` predstavljaju prenosive SQL koncepte. Ipak, upit koji prolazi u SQLite-u nije automatski validan ili identičan u PostgreSQL-u: SQLite prihvata bare columns koje PostgreSQL uglavnom odbija, SQLite Chinook datumi su tekstualni dok su PostgreSQL datumi tipizirani, a funkcija za izdvajanje meseca zato je drugačija.

Kada prenosiš upit, proveri tip kolona, izraz kojim praviš ključ grupe, pravila za neagregirane kolone i ponašanje `NULL`. Ne oslanjaj se na implicitni redosled rezultata niti na vrednost koju SQLite slučajno bira iz grupe. SQLAlchemy pomaže da izraziš upit u Python-u, ali ne ukida pravila i razlike konkretnog SQL dijalekta.

## Najčešće greške

- **Očekuješ jedan red po ulaznom redu:** `GROUP BY` sažima redove do jednog rezultata po grupi.
- **Zaboraviš jedan deo složenog ključa:** grupisanje po državi i gradu zahteva oba izraza kada su oba deo željenog ključa.
- **Misliš da `GROUP BY` sortira rezultate:** dodaj `ORDER BY` i tie-breaker ako je stabilan poredak bitan.
- **Koristiš agregat u `WHERE`:** `WHERE` filtrira pojedinačne redove pre grupisanja; agregatni uslovi pripadaju u `HAVING`.
- **Očekuješ da `NULL` grupni ključ odbaci red:** `NULL` ključevi obrazuju jednu grupu; filtriraj ih pre grupisanja ako ih ne želiš.
- **Izabereš negrupisanu kolonu uz agregat:** PostgreSQL je uglavnom odbija, a SQLite može vratiti neodređenu vrednost.
- **Pobrkaš `COUNT(*)` i `COUNT(kolona)` posle `LEFT JOIN`-a:** prvi broji NULL-prošireni red, drugi ga ne broji ako je desni ključ `NULL`.
- **Računaš roditeljske zapise posle spoja jedan-prema-više:** jedan roditelj može biti ponovljen; odaberi agregat i nivo jedinstvenosti koji odgovaraju pitanju.
- **Koristiš `GROUP BY` samo za jedinstvene vrednosti:** ako ne računaš agregat, razmotri `SELECT DISTINCT`.
- **Tretiraš prazan ulaz kao jednu praznu grupu:** sa `GROUP BY` nema izlaznih grupa; bez njega agregatni upit vraća jedan red.
- **Prenosiš izraz za datum bez provere tipa:** PostgreSQL `timestamp` i SQLite tekstualni datum zahtevaju različite, odgovarajuće izraze.

## Vežbe za proveru

1. Prebroj numere po albumu i dodaj minimum, maksimum, prosek i zbir trajanja.
2. Grupši račune po `billing_country` i uporedi broj računa sa zbirom njihovih iznosa.
3. Grupši račune po državi i gradu; objasni zašto par vrednosti definiše grupu.
4. Grupši račune po mesecu pomoću `date_trunc()` i uporedi izraz sa SQLite `substr()` primerom.
5. Dodaj `WHERE milliseconds >= 60000` i objasni zašto se prosek računa samo nad filtriranim numerama.
6. Napravi CTE sa `NULL` grupnim ključevima i grupom sa svim `NULL` iznosima; uporedi `COUNT(*)`, `COUNT(iznos)` i `SUM(iznos)`.
7. Uporedi grupisani i negrupisani agregat nad praznim ulazom; zabeleži broj redova i vrednosti.
8. Objasni zašto `SELECT DISTINCT country` odgovara boljoj nameri od `GROUP BY country` kada ne računaš agregat.
9. Uporedi `COUNT(*)` i `COUNT(al.album_id)` na `LEFT JOIN`-u sa roditeljem bez dece.
10. Spoji izvođače, albume i numere; objasni zašto broj albuma treba da koristi jedinstvene identifikatore albuma.
11. Pokušaj da izabereš naziv numere uz grupisanje samo po albumu u SQLite-u i PostgreSQL-u; objasni zašto PostgreSQL odbija bare column upit.
12. Ukloni `ORDER BY` iz grupisanog izveštaja i objasni zašto izlazni redosled više nije garantovan.

## Izvori

- [PostgreSQL 19: `SELECT` — `GROUP BY` i `HAVING`](https://www.postgresql.org/docs/19/queries-table-expressions.html#QUERIES-GROUP)
- [SQLite: `SELECT` — `GROUP BY`, `HAVING` i obrada upita](https://www.sqlite.org/lang_select.html)

## Veza sa SQLAlchemy 2.0

U SQLAlchemy 2.0 grupisanje se gradi metodom `.group_by()` na `Select` izrazu. Agregati se pozivaju preko `func`, a izabrane grupne kolone treba da odgovaraju izrazima prosleđenim u `.group_by()`. Sledeći primer grupiše numere po albumu i računa više agregata za svaki album:

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.models import Track

tracks_by_album = (
    select(
        Track.album_id,
        func.count().label("track_count"),
        func.min(Track.milliseconds).label("shortest_ms"),
        func.max(Track.milliseconds).label("longest_ms"),
        func.avg(Track.milliseconds).label("average_ms"),
    )
    .where(Track.album_id.is_not(None))
    .group_by(Track.album_id)
    .order_by(Track.album_id)
)
```

`.where()` i dalje ograničava ulazne redove pre grupisanja, a `.order_by()` određuje redosled izlaznih grupa. Uslov nad agregatom izražava se pomoću `.having(...)`, ali ga ova lekcija ostavlja za narednu temu. ORM model `Track.album_id` je opcionalan, zato primer eksplicitno izostavlja numere bez albuma; ukloni taj filter ako želiš grupu sa ključem `None`.

Izvršivi primeri nalaze se u [SQLAlchemy playground skripti](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/08_group_by_clause.py), a read-only blokovi u [SQL vežbama](../sql/06_postgresql_aggregate_functions/08_postgresql_GROUP_BY_clause.sql). Oba primera koriste `SessionLocal`; ne pozivaju `Base.metadata.create_all()` i ne menjaju kursnu bazu.
