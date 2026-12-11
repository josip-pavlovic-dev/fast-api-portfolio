# 07. PostgreSQL funkcija `STRING_AGG()`

`STRING_AGG()` je agregatna funkcija koja spaja tekstualne vrednosti iz više redova u jedan tekstualni rezultat. Može da napravi jedan spisak za ceo ulazni skup ili zaseban spisak za svaku grupu definisanu pomoću `GROUP BY`. Ova lekcija se uparuje sa [SQLite `GROUP_CONCAT()` lekcijom](../../sqlite_for_beginners/06_sqlite_aggregate_functions/07_sqlite_GROUP_CONCAT_function.md) i pokazuje kako se razlikuju obavezni separator, unutrašnji redosled, `DISTINCT`, `NULL` pravila i SQLAlchemy izraz.

Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. SQL blokovi su read-only; oni čitaju postojeće redove ili koriste CTE-jeve sa privremenim vrednostima i ne menjaju šemu ni podatke.

## Ciljevi lekcije

- Spojiti vrednosti iz više redova u jedan tekst i izabrati jasan separator.
- Odrediti redosled elemenata unutar rezultata pomoću `ORDER BY` unutar `STRING_AGG()`.
- Razumeti kako funkcija postupa sa `NULL`, praznim tekstom, praznim ulazom i `NULL` separatorom.
- Koristiti `DISTINCT`, `FILTER`, `GROUP BY` i podupite za kontrolisanu konkatenaciju.
- Razlikovati PostgreSQL `STRING_AGG()` od SQLite `GROUP_CONCAT()` i agregatnu funkciju od spoljnog `ORDER BY`.
- Sastaviti PostgreSQL izraz sa `func.string_agg()` i SQLAlchemy `aggregate_order_by`.

## 1. Osnovna sintaksa

Za tekstualne vrednosti osnovni oblik u PostgreSQL-u je `STRING_AGG(izraz, separator)`. Argument izraza daje vrednost koja se dodaje u rezultat; obavezni argument separator navodi tekst koji se umeće između susednih vrednosti. Za razliku od SQLite `GROUP_CONCAT(izraz)`, PostgreSQL oblik nema podrazumevani separator: poziv mora da navede i drugi argument, na primer `', '` ili `' | '`.

```text
STRING_AGG(izraz, separator [ORDER BY izraz_za_sortiranje [, ...]])
STRING_AGG(DISTINCT izraz, separator [ORDER BY izraz_za_sortiranje [, ...]])
    [FILTER (WHERE uslov)]
```

`ORDER BY` unutar agregata nalazi se posle oba argumenta, bez zareza pre ključne reči. Njime određuješ redosled vrednosti unutar konačnog stringa. `FILTER` dolazi posle poziva agregata i ograničava samo redove koji učestvuju u tom konkretnom agregatu.

```mermaid
flowchart LR
    A[Redovi iz FROM i JOIN] --> B[WHERE bira ulazne redove]
    B --> C[Formiraj jednu grupu ili GROUP BY grupe]
    C --> D[FILTER po potrebi zadržava deo redova]
    D --> E[Preskoči NULL vrednosti izraza]
    E --> F[Uredi vrednosti sa ORDER BY]
    F --> G[Spoji vrednosti separatorom]
    G --> H[Vrati tekst za svaku grupu]
```

Separator se umeće između vrednosti koje su stvarno dodate u rezultat, ne pre prve niti posle poslednje vrednosti. Ako su vrednosti `a`, `b` i `c`, a separator `|`, rezultat je `a | b | c`. Separator ne pretvara rezultat u strukturisanu listu i ne označava gde se jedna originalna vrednost završava ako se isti tekst separatora pojavljuje i unutar podataka.

## 2. Lista numera za jedan album

Transkript SQLite lekcije pravi listu numera za album `10`. PostgreSQL primer koristi `public.tracks` i daje eksplicitni separator:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count,
    STRING_AGG(name, ', ' ORDER BY track_id) AS track_names
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;
```

U trenutnoj kopiji album `10` ima 14 numera. Lista počinje sa `Cochise, Show Me How to Live, Gasoline, What You Are` i završava se sa `Getaway Car, The Last Remaining Light`; `ORDER BY track_id` zadržava redosled identifikatora numera. `COUNT(*)` ovde samo proverava broj ulaznih redova i nije deo konkatenacije.

Ako izostaviš unutrašnji `ORDER BY`, PostgreSQL i dalje spaja vrednosti, ali njihov redosled nije garantovan. Može zavisiti od plana izvršavanja, indeksa, paralelizacije ili promena podataka. Nemoj koristiti neuređeni rezultat kao stabilan prikaz niti kao tekst koji ćeš kasnije porediti bajt po bajt.

```sql
SELECT STRING_AGG(name, ', ') AS track_names
FROM public.tracks
WHERE album_id = 10;
```

Spoljašnji `ORDER BY` sortira rezultatne redove, a ne elemente unutar agregata. Kada želiš da liste budu determinističke, stavi `ORDER BY` u poziv `STRING_AGG()` i dodaj jedinstveni tie-breaker, na primer `ORDER BY name, track_id`. Ako sortiraš samo po `name`, numere sa istim nazivom nemaju međusobno određen redosled.

## 3. Jedna lista za svaku grupu

`GROUP BY` daje po jedan konkatenirani rezultat za svaku grupu. Sledeći primer pravi listu naziva numera za svaki album, uređenu po nazivu, a zatim po `track_id`:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count,
    STRING_AGG(name, ' | ' ORDER BY name, track_id) AS track_names
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 5;
```

Prvi red u trenutnoj kopiji sadrži 10 numera albuma `1`, od `Breaking The Rules` do `Spellbound`; drugi red sadrži jednu numeru albuma `2`, `Balls to the Wall`. Spoljašnji `ORDER BY album_id` uređuje redove albuma, dok `ORDER BY name, track_id` unutar agregata uređuje nazive u svakoj listi. To su dva nezavisna redosleda.

Ovde `WHERE album_id IS NOT NULL` isključuje numere bez dodeljenog albuma pre grupisanja. Ako želiš da izveštaj uključi i grupu za nedodeljene numere, ukloni taj filter; tada će `GROUP BY album_id` napraviti jednu grupu čiji je ključ `NULL`, a rezultat konkatenacije će i dalje sadržati poznate nazive numera iz te grupe.

## 4. Redosled elemenata unutar agregata

Redosled je deo značenja izlaznog stringa kada se rezultat prikazuje kao lista, koristi u izveštaju ili poredi u testu. U PostgreSQL-u se piše kao deo agregatnog poziva, posle separatora:

```sql
SELECT
    album_id,
    STRING_AGG(name, ', ' ORDER BY track_id ASC) AS oldest_track_order,
    STRING_AGG(name, ', ' ORDER BY name DESC, track_id ASC) AS reverse_name_order
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;
```

Prva lista prati `track_id`; druga je sortirana po nazivu silazno, a pri jednakim nazivima po `track_id` uzlazno. `ASC` je podrazumevani smer, ali ga je korisno napisati kada želiš da primer jasno pokaže nameru. Collation pravila za tekst utiču na sortiranje po `name`, zato je sortiranje po ključeva poput `track_id` pogodnije kada ti je potreban stabilan izvorni redosled.

Ovaj oblik nije isto što i:

```sql
SELECT
    album_id,
    STRING_AGG(name, ', ') AS track_names
FROM public.tracks
GROUP BY album_id
ORDER BY album_id;
```

Poslednji `ORDER BY album_id` uređuje samo rezultatne grupe. On ne određuje kojim redom se `name` vrednosti umeću u svaku listu. Za razliku od agregata koji ne zavise od redosleda, kao što su `COUNT()` i `MAX()`, konkatenacija daje drugačiji tekst ako se promeni redosled ulaza, pa ga moraš odrediti unutar funkcije kada je važan.

## 5. `NULL`, prazan tekst i separator

`STRING_AGG()` preskače redove u kojima je izraz `NULL`. Prazan string (`''`) nije `NULL`, pa učestvuje kao prazna stavka; zato možeš videti susedne separatore:

```sql
WITH sample(position, value) AS (
    VALUES
        (1, 'a'::text),
        (2, NULL::text),
        (3, ''::text),
        (4, 'b'::text)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    STRING_AGG(value, '|' ORDER BY position) AS concatenated
FROM sample;
```

Rezultat je `4 | 3 | a||b`: postoje četiri ulazna reda, tri nenulte vrednosti i među njima jedna prazna vrednost. Red sa `NULL` se izostavlja, dok se prazan tekst zadržava; separator se umeće oko te prazne stavke.

Prazan string u separatoru je drugačiji slučaj: `STRING_AGG(name, '' ORDER BY track_id)` konkatenira tekstove bez ikakvog razdvajača. Ako je separator `NULL`, PostgreSQL ne umeće tekst između vrednosti; na primer, vrednosti `a` i `b` daju `ab`. Eksplicitno navedeni `NULL` separator ne vraća se na neki podrazumevani zarez.

Ako nema nijedne nenulte vrednosti izraza, `STRING_AGG()` vraća `NULL`, a ne prazan string. To se dešava i kada je ulaz prazan i kada redovi postoje, ali su sve vrednosti `NULL`:

```sql
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    STRING_AGG(value, '|') AS concatenated
FROM (
    SELECT NULL::text AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    STRING_AGG(value, '|')
FROM (
    VALUES (NULL::text), (NULL::text)
) AS all_null(value);
```

Oba reda imaju `concatenated = NULL`, ali `COUNT(*)` razlikuje prazan ulaz od dva reda sa `NULL`. Uz `GROUP BY`, prazan ulaz ne daje nijednu grupu; grupa koja postoji, ali u kojoj je svaki izraz `NULL`, ostaje u rezultatu i ima `NULL` konkatenaciju.

Ako aplikacija treba da prikaže praznu listu umesto `NULL`, možeš eksplicitno koristiti `COALESCE(STRING_AGG(...), '')`. Uradi to samo kada „nema vrednosti“ zaista treba predstavljati praznim tekstom; u suprotnom gubiš razliku između prazne liste i nepoznatog ili odsutnog rezultata.

## 6. Duplikati, `DISTINCT` i uređena deduplikacija

Podrazumevani `STRING_AGG()` zadržava ponovljene vrednosti. Ako izraz `rock` postoji dvaput, dvaput će se pojaviti i u konkateniranom rezultatu. PostgreSQL dozvoljava `DISTINCT` i prilagođeni separator u istom pozivu:

```sql
WITH sample(value) AS (
    VALUES ('rock'::text), ('jazz'), ('rock'), (NULL::text)
)
SELECT
    STRING_AGG(value, ' | ' ORDER BY value) AS all_values,
    STRING_AGG(DISTINCT value, ' | ' ORDER BY value) AS unique_values
FROM sample;
```

`all_values` sadrži `jazz | rock | rock`, a `unique_values` `jazz | rock`. `DISTINCT` uklanja ponovljene vrednosti izraza pre konkatenacije; ne menja redove u tabeli i ne dokazuje da su ponovljeni zapisi greška.

Kod agregata sa `DISTINCT`, izrazi iz unutrašnjeg `ORDER BY` moraju biti među argumentima agregata. Zbog toga je `STRING_AGG(DISTINCT value, ' | ' ORDER BY value)` validan, dok sortiranje tih jedinstvenih vrednosti po nekom drugom izrazu obično zahteva da taj ključ izračunaš pre agregacije. Na primer, ako želiš da jedinstveni nazivi ostanu uređeni po prvom pojavljivanju, grupiši ih u CTE-u i sačuvaj najmanji `position`:

```sql
WITH sample(value, position) AS (
    VALUES
        ('rock'::text, 3),
        ('jazz', 2),
        ('rock', 1)
),
unique_values AS (
    SELECT
        value,
        MIN(position) AS first_position
    FROM sample
    GROUP BY value
)
SELECT STRING_AGG(value, ' | ' ORDER BY first_position) AS values_in_first_seen_order
FROM unique_values;
```

Rezultat je `rock | jazz`, jer se prvo pojavljivanje `rock` nalazi na poziciji `1`, a `jazz` na poziciji `2`. Ovaj obrazac je koristan kada je poslovni redosled odvojen od teksta koji želiš da prikažeš.

SQLite `GROUP_CONCAT(DISTINCT value, separator)` ne prihvata prilagođeni separator direktno uz `DISTINCT`; tada se jedinstvene vrednosti izdvajaju u podupit pa se konkateniraju spolja. PostgreSQL dopušta uobičajenu kombinaciju `DISTINCT`, separatora i `ORDER BY`, uz navedeno ograničenje sortiranja.

## 7. Uslovna konkatenacija: `FILTER`, `WHERE` i `HAVING`

`FILTER (WHERE ...)` bira ulazne redove samo za agregat uz koji stoji. Sledeći upit pravi listu svih numera na albumu `10` i odvojenu listu numera čiji naziv počinje slovom `S`:

```sql
SELECT
    album_id,
    STRING_AGG(name, ', ' ORDER BY track_id) AS all_tracks,
    STRING_AGG(name, ', ' ORDER BY track_id)
        FILTER (WHERE name LIKE 'S%') AS s_tracks,
    STRING_AGG(
        CASE WHEN name LIKE 'S%' THEN name END,
        ', ' ORDER BY track_id
    ) AS s_tracks_with_case
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;
```

U trenutnoj kopiji lista `s_tracks` je `Show Me How to Live, Set It Off, Shadow on the Sun`. `FILTER` i `CASE` daju isti rezultat zato što `STRING_AGG()` preskače `NULL` izraze. Ako nema numera koje zadovoljavaju uslov, uslovna konkatenacija je `NULL`.

`WHERE` uklanja redove pre grupisanja i utiče na sve agregate u upitu; `FILTER` menja samo jedan agregat; `HAVING` odbacuje već formirane grupe prema agregatnom uslovu. Na primer, `HAVING COUNT(*) >= 10` zadržava samo grupe koje imaju najmanje deset ulaznih redova. Detaljna lekcija o `HAVING` sledi kasnije u ovoj oblasti.

## 8. Tipovi ulaza i izlaza

Tekstualni oblik `STRING_AGG(value, delimiter)` vraća `text`. I `value` i `delimiter` moraju odgovarati PostgreSQL varijanti funkcije; najčešće oba jesu tekstualni izrazi. Ako želiš spojiti brojeve, prvo ih eksplicitno pretvori u tekst:

```sql
SELECT
    album_id,
    STRING_AGG(track_id::text, ', ' ORDER BY track_id) AS track_ids
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;
```

Rezultat sadrži `85, 86, 87, ... , 98`, a funkcija vraća `text`. PostgreSQL ne pretvara proizvoljan `integer` izraz u string samo zato što je funkcija namenjena tekstualnoj konkatenaciji. Cast objašnjava nameru i određuje format koji će se pojaviti u listi.

SQLite `GROUP_CONCAT()` je fleksibilniji po pitanju storage klasa i pretvara numeričke vrednosti u tekst; PostgreSQL koristi deklarisane tipove i zahteva odgovarajuću tekstualnu vrednost. PostgreSQL takođe ima `bytea` varijantu `string_agg()` za binarne podatke, ali ona vraća `bytea`, ne čitljiv `text`; primeri u ovoj lekciji koriste tekstualnu varijantu.

Konkatenirani tekst nije strukturisana kolekcija: vrednost može sadržati separator, navodnike ili novi red. Ako rezultat treba bez greške ponovo parsirati kao pojedinačne vrednosti, razmotri `array_agg()` ili JSON agregat umesto stringa, ili uvedi format sa pravilnim escaping pravilima. `STRING_AGG()` je posebno zgodan za prikaz i izveštaje, ne kao podrazumevana zamena za normalizovane redove.

## 9. Spajanja i umnožavanje ulaznih redova

`STRING_AGG()` spaja redove koje proizvodi ceo upit, uključujući redove nastale nakon `JOIN`-a. Ako spoj ponovi naziv numere, ponovljeni naziv će se pojaviti i u stringu. Pre agregacije utvrdi šta predstavlja jedan ulazni red i proveri kardinalnost spojeva, posebno kada istovremeno povezuješ albume, numere, stavke računa ili druge tabele sa odnosom jedan-prema-više.

Nemoj automatski dodati `DISTINCT` da bi sakrio neočekivano umnožavanje. Dve stvarne stavke mogu imati isti naziv, a spajanje može ponoviti red zbog pogrešnog uslova; to su različiti problemi. Ako lista treba da sadrži jedinstvene stavke, odredi koje kolone definišu jedinstvenost, ukloni duplikate na tom nivou u CTE-u ili podupitu, a tek zatim primeni `STRING_AGG()`.

## 10. PostgreSQL `STRING_AGG()` naspram SQLite `GROUP_CONCAT()`

| Tema                               | PostgreSQL                                              | SQLite                                                                                                  |
| ---------------------------------- | ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Naziv funkcije                     | `STRING_AGG(value, delimiter)`                          | `GROUP_CONCAT(value [, separator])`                                                                     |
| Separator                          | Obavezan; nema podrazumevani zarez.                     | Ako se izostavi, koristi se zarez.                                                                      |
| Redosled elemenata                 | `ORDER BY` piše se unutar agregata posle separatora.    | SQLite 3.44.0+ podržava unutrašnji agregatni `ORDER BY`; proveri verziju ako radiš na starijem sistemu. |
| `NULL` ulazne vrednosti            | Preskaču se; bez nenultih vrednosti rezultat je `NULL`. | Preskaču se; bez nenultih vrednosti rezultat je `NULL`.                                                 |
| Prazan tekst                       | `''` se zadržava kao stavka.                            | `''` se zadržava kao stavka.                                                                            |
| `DISTINCT` i prilagođeni separator | Mogu zajedno, npr. `STRING_AGG(DISTINCT value, '        | ' ORDER BY value)`.                                                                                     | `GROUP_CONCAT(DISTINCT value, separator)` nije podržan; koristi podupit. |
| Numerički ulaz                     | Eksplicitno ga kastuj u `text`.                         | Vrednosti različitih storage klasa mogu se pretvoriti u tekst.                                          |

Prenosivi koncepti su spajanje vrednosti, tretman `NULL` vrednosti, grupisanje i potreba za eksplicitnim redosledom kada je lista stabilna. Sintaksu separatora, `DISTINCT`, tipove i pravila redosleda proveri za konkretan DBMS; SQLAlchemy ne uklanja te dijalekatske razlike.

## Česte greške

- **Očekuješ podrazumevani separator u PostgreSQL-u:** `STRING_AGG()` zahteva drugi argument; navedi separator, npr. `', '`.
- **Sortiraš samo izlazne grupe:** spoljašnji `ORDER BY` ne uređuje tekstualne stavke unutar agregata.
- **Izostaviš unutrašnji `ORDER BY`:** redosled vrednosti nije garantovan; dodaj jedinstveni tie-breaker kada je važna ponovljivost.
- **Misliš da se prazan tekst preskače kao `NULL`:** `''` je vrednost i može proizvesti susedne separatore.
- **Očekuješ prazan string za prazan ulaz:** agregat vraća `NULL`; koristi `COALESCE()` samo ako prazna lista ima odgovarajuće značenje.
- **Pretpostaviš da `NULL` separator vraća podrazumevani delimiter:** eksplicitni `NULL` separator znači da se tekst separatora ne umeće.
- **Proslediš integer bez cast-a:** tekstualna `STRING_AGG()` varijanta zahteva tekst; koristi `track_id::text`.
- **Koristiš `DISTINCT` da sakriješ problematičan `JOIN`:** prvo proveri šta predstavlja jedan red i zašto se ponavlja.
- **Sortiraš `DISTINCT` vrednosti po proizvoljnoj drugoj koloni:** PostgreSQL ograničava izraze u unutrašnjem `ORDER BY`; pripremi jedinstvene vrednosti i sortirne ključeve u podupitu.
- **Pretpostaviš da string može bezbedno da se rastavi separatorom:** vrednosti mogu sadržati isti separator; za strukturisan rezultat koristi kolekciju ili escaping format.
- **Mešaš `WHERE`, `FILTER` i `HAVING`:** prva klauzula filtrira ulazne redove, druga ulaz jednog agregata, a treća formirane grupe.

## Vežbe

1. Napravi uređenu listu naziva numera za `album_id = 10` sa separatorom `', '`.
2. Ponovi upit bez unutrašnjeg `ORDER BY`; objasni zašto ne možeš obećati isti redosled elemenata.
3. Grupisano napravi liste numera za albume i sortiraj i izlazne albume i elemente unutar svake liste.
4. Uporedi separator `', '`, separator `' | '` i prazan separator `''`.
5. Napravi CTE sa vrednostima `('a'), (NULL), (''), ('b')`; proveri broj redova, broj nenultih vrednosti i konkatenirani string.
6. Ponovi prethodni primer sa `NULL` separatorom i objasni zašto rezultat nema razdvajač.
7. Uporedi prazan ulaz sa dva reda čije su vrednosti obe `NULL`; dodaj `COALESCE()` i objasni koju informaciju time gubiš.
8. Uporedi `STRING_AGG(value, ' | ' ORDER BY value)` sa `STRING_AGG(DISTINCT value, ' | ' ORDER BY value)`.
9. Izdvoji jedinstvene nazive u CTE pa ih konkateniraj po najmanjem `track_id` u kojem se svaki naziv pojavio.
10. Pomoću `FILTER` napravi listu numera na albumu `10` čiji nazivi počinju slovom `S`; ponovi je izrazom `CASE`.
11. Spoji numeričke `track_id` vrednosti u string i uporedi sa cast-om `track_id::text`.
12. Napravi uslovnu konkatenaciju za svaku grupu i proveri grupu koja nema nijednu vrednost koja zadovoljava uslov.
13. Razmotri kako `JOIN` koji ponavlja redove menja konkateniranu listu i zašto `DISTINCT` nije uvek ispravka.
14. Poredi PostgreSQL `STRING_AGG()` i SQLite `GROUP_CONCAT()` za podrazumevani separator, `ORDER BY`, `NULL` i `DISTINCT`.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions — `string_agg`](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions — `ORDER BY`, `DISTINCT` i `FILTER`](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Aggregate Functions — `group_concat(X,Y)`](https://www.sqlite.org/lang_aggfunc.html#group_concat)
- [SQLAlchemy 2.0: PostgreSQL `aggregate_order_by`](https://docs.sqlalchemy.org/en/20/dialects/postgresql.html#sqlalchemy.dialects.postgresql.aggregate_order_by)
- [SQL vežbe za `STRING_AGG()`](../sql/06_postgresql_aggregate_functions/07_postgresql_STRING_AGG_function.sql)

## Povezivanje sa SQLAlchemy 2.0

SQLAlchemy `func.string_agg()` emituje PostgreSQL agregat `STRING_AGG()`, ali sam `func` poziv ne pretvara SQLite `GROUP_CONCAT()` u PostgreSQL funkciju. Za unutrašnji PostgreSQL agregatni `ORDER BY` koristi `aggregate_order_by` iz `sqlalchemy.dialects.postgresql`; ova SQLAlchemy 2.0 konstrukcija stavlja sortiranje posle separatora i unutar poziva agregata:

```python
from sqlalchemy import func, literal, select
from sqlalchemy.dialects.postgresql import aggregate_order_by

from sqlalchemy_postgresql_chinook.models import Track

album_ten_tracks = (
    select(
        func.count().label("track_count"),
        func.string_agg(
            Track.name,
            aggregate_order_by(literal(", "), Track.track_id),
        ).label("track_names"),
    )
    .where(Track.album_id == 10)
)

tracks_by_album = (
    select(
        Track.album_id,
        func.string_agg(
            Track.name,
            aggregate_order_by(literal(" | "), Track.name, Track.track_id),
        ).label("track_names"),
    )
    .where(Track.album_id.is_not(None))
    .group_by(Track.album_id)
    .order_by(Track.album_id)
    .limit(5)
)

tracks_starting_with_s = (
    select(
        func.string_agg(
            Track.name,
            aggregate_order_by(literal(", "), Track.track_id),
        )
        .filter(Track.name.like("S%"))
        .label("s_tracks")
    )
    .where(Track.album_id == 10)
)

unique_album_ten_names = select(
    func.string_agg(
        Track.name.distinct(),
        aggregate_order_by(literal(" | "), Track.name),
    )
).where(Track.album_id == 10)
```

`aggregate_order_by(literal(", "), Track.track_id)` prosleđuje delimiter kao drugi argument agregata, a `ORDER BY track_id` postavlja unutar istog poziva. `filter()` emituje `FILTER (WHERE ...)`; `Track.name.distinct()` emituje `DISTINCT` nad izrazom konkatenacije. Rezultat je običan Python string kada agregat nađe vrednosti, ali rezultat SQL-a i dalje može biti `NULL` ako nema nenultih vrednosti koje ulaze u agregat.

Pokretljivi primeri za uređene liste albuma, `DISTINCT`, `FILTER`, `NULL`, prazan string i prazan ulaz nalaze se u [SQLAlchemy `STRING_AGG()` vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/07_string_agg_function.py). Skripta koristi postojeći read-only `SessionLocal`; nemoj pozivati `Base.metadata.create_all()` niti menjati Chinook bazu.
