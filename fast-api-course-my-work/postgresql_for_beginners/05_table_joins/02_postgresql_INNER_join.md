# 02 — PostgreSQL `INNER JOIN`

## Cilj lekcije

U ovoj lekciji naučićeš kako `INNER JOIN` vraća samo kombinacije redova koje zadovoljavaju uslov povezivanja, kako kardinalnost veze utiče na broj redova i zašto ponovljen naziv albuma ne znači da su numere duplirane. Takođe ćeš uporediti `ON` i `WHERE`, proveriti razliku u odnosu na `LEFT JOIN` i izvesti isti spoj pomoću SQLAlchemy 2.0.

Primeri koriste PostgreSQL bazu `chinook_postgresql_practice` na portu `5433`, posebno tabele `public.tracks` i `public.albums`. PostgreSQL kolone su u `snake_case` obliku: SQLite `TrackId`, `AlbumId` i `Title` odgovaraju kolonama `track_id`, `album_id` i `title`. Svi primeri su samo za čitanje.

Prethodna lekcija: [`LEFT JOIN`](./01_postgresql_LEFT_join.md). Izvorni SQLite primer je [SQLite `INNER JOIN`](../../sqlite_for_beginners/05_table_joins/02_sqlite_INNER_join.md).

---

## Šta radi `INNER JOIN`

**Unutrašnji spoj** (`INNER JOIN`) kombinuje redove dve tabele samo kada uslov u `ON` delu upita za taj par redova daje `TRUE`. Parovi bez poklapanja se izostavljaju; za razliku od `LEFT JOIN`-a, unutrašnji spoj ne pravi NULL-prošireni red da bi sačuvao nepoklopljenu stranu.

```sql
SELECT kolone
FROM prva_tabela AS p
INNER JOIN druga_tabela AS d
    ON uslov_poklapanja;
```

Uslov posle `ON` naziva se **uslov spajanja** ili **predikat spajanja**. Najčešće povezuje strani ključ (`FK`) sa primarnim ili jedinstvenim ključem (`PK`), ali može sadržati i dodatne uslove. `JOIN` bez reči `INNER` ima isto značenje: `FROM tracks AS t JOIN albums AS a ON ...` je unutrašnji spoj i u PostgreSQL-u i u SQLite-u. Navođenje `INNER` često je korisno u nastavnom kodu zato što jasno imenuje vrstu spoja.

---

## Veza numere i albuma

U modelu Chinook-a `tracks.album_id` je strani ključ ka `albums.album_id`. Jedan album može imati nula ili više numera, dok jedna numera može imati nijedan ili jedan album zato što je `tracks.album_id` opciona kolona. Primarni ključ `albums.album_id` je jedinstven, pa se jedna numera u ovom spoju može poklopiti sa najviše jednim redom albuma.

```mermaid
erDiagram
    albums o|--o{ tracks : album_id
    albums {
        integer album_id PK
        varchar title
    }
    tracks {
        integer track_id PK
        varchar name
        integer album_id FK
    }
```

Kod spoja, jedan **rezultatni red** predstavlja jedan par numere i albuma koji zadovoljava `ON`. Ime numere dolazi iz `tracks`, a naslov albuma iz odgovarajućeg reda `albums`.

---

## Osnovni primer: numere i albumi

```sql
SELECT
    t.track_id,
    t.name AS track_name,
    a.album_id,
    a.title AS album_title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
ORDER BY t.track_id
LIMIT 5;
```

Alias-i `t` i `a` daju kratka imena tabelama, a kvalifikovanje kolona čini jasnim iz koje tabele dolaze. Kolone ne moraju imati isto ime da bi se spojile; važno je da uslov izražava stvarnu vezu. Ovde je `a.album_id` jedinstveni ključ albuma, a `t.album_id` strani ključ koji na njega pokazuje.

Prvih pet redova trenutne PostgreSQL kopije:

| `track_id` | `track_name`                            | `album_id` | `album_title`                         |
| ---------: | --------------------------------------- | ---------: | ------------------------------------- |
|          1 | For Those About To Rock (We Salute You) |          1 | For Those About To Rock We Salute You |
|          2 | Balls to the Wall                       |          2 | Balls to the Wall                     |
|          3 | Fast As a Shark                         |          3 | Restless and Wild                     |
|          4 | Restless and Wild                       |          3 | Restless and Wild                     |
|          5 | Princess of the Dawn                    |          3 | Restless and Wild                     |

Redovi 3, 4 i 5 imaju isti album, ali predstavljaju tri različite numere. Naslov `Restless and Wild` se ponavlja zato što se album spaja sa svakom svojom numerom; ponovljena vrednost jedne kolone sama po sebi nije duplikat celog rezultatnog reda.

---

## Kardinalnost i broj redova

**Kardinalnost** veze opisuje koliko redova jedne tabele može da odgovara jednom redu druge tabele. U ovoj vezi jedan album može imati više numera, ali svaka numera ima najviše jedan album zbog jedinstvenosti `albums.album_id`. Zato svaki poklopljeni red `tracks` daje tačno jedan rezultatni par, a naslov albuma može biti ponovljen za više numera.

Brojanje pokazuje oblik rezultata:

```sql
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT t.track_id) AS distinct_tracks,
    COUNT(DISTINCT a.album_id) AS albums_in_result
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id;
```

U proveravanoj kopiji rezultat je **3.503 redova**, **3.503 različite numere** i **347 različitih albuma**. Ti brojevi važe za trenutne podatke, a ne kao pravilo SQL-a. U opštem slučaju `COUNT(*)` broji parove u rezultatu; ne mora biti broj redova početne tabele. Ovde su broj redova spoja i broj numera isti zato što svaka numera ima najviše jedno poklapanje sa albumom i svih 3.503 numere trenutno imaju poklapanje.

`COUNT(DISTINCT t.track_id)` broji jedinstvene numere, a `COUNT(DISTINCT a.album_id)` broji jedinstvene albume koji imaju bar jednu numeru u rezultatu. Ako ti treba jedinstvena lista albuma, promeni cilj upita tako da album bude jedan red:

```sql
SELECT DISTINCT
    a.album_id,
    a.title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
ORDER BY a.album_id;
```

`DISTINCT` uklanja ponovljene kombinacije iz izabranih kolona; ne popravlja pogrešan uslov `ON` i ne treba ga dodavati samo zato što je naslov albuma ponovljen uz više različitih numera.

---

## Album sa više numera

Grupisanje po ključu albuma sabira numere po albumu i pokazuje koliko puta se jedan album pojavljuje u spoju:

```sql
SELECT
    a.album_id,
    a.title AS album_title,
    COUNT(t.track_id) AS track_count
FROM public.albums AS a
INNER JOIN public.tracks AS t
    ON t.album_id = a.album_id
GROUP BY a.album_id, a.title
ORDER BY track_count DESC, a.album_id
LIMIT 5;
```

U trenutnoj kopiji album `Greatest Hits` (`album_id = 141`) ima 57 numera i nalazi se na vrhu ovog sortiranja. Uključen je i `album_id` u `GROUP BY`, jer naslov nije nužno jedinstven: dva različita albuma mogu imati isti tekstualni naslov, a ipak su zasebni zapisi.

`ORDER BY track_count DESC` sortira od najvećeg broja numera ka najmanjem, dok `a.album_id` rešava izjednačenja. Bez `ORDER BY` SQL ne garantuje redosled, a bez jedinstvenog dodatnog kriterijuma redosled jednakih vrednosti može varirati.

---

## Koji redovi se izostavljaju

Kod `INNER JOIN`-a red leve ili desne tabele koji nema par prema `ON` uslovu ne ulazi u rezultat. Ako je `t.album_id` `NULL`, izraz `a.album_id = t.album_id` nije `TRUE`; takva numera se ne spaja ni sa jednim albumom. PostgreSQL-ov strani ključ dopušta `NULL` vrednost osim ako je kolona dodatno definisana kao `NOT NULL`, ali svaka nenulta FK vrednost mora pokazivati na postojeći album.

U trenutnoj Chinook kopiji `tracks.album_id` nije `NULL` ni za jednu numeru i sve numere imaju validan album. To možeš proveriti pomoću `LEFT JOIN`-a i uslova na ključ desne tabele:

```sql
SELECT
    t.track_id,
    t.name AS track_name
FROM public.tracks AS t
LEFT JOIN public.albums AS a
    ON a.album_id = t.album_id
WHERE a.album_id IS NULL
ORDER BY t.track_id;
```

Upit vraća **nula redova** u trenutnoj kopiji. Ovde je `LEFT JOIN` upotrebljen samo da bi se pronašle numere bez albuma; `a.album_id` je primarni ključ i zato `NULL` u rezultatu označava da stvarni red albuma nije pronađen. Nemoj proveravati opcionu kolonu albuma da bi dokazao odsustvo albuma, jer stvarni povezani album može imati `NULL` u nekoj opcionoj koloni.

| Namena                      | `tracks` bez albuma                                                              | Nepoklopljeni `albums`                                                   |
| --------------------------- | -------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Samo povezani parovi        | `INNER JOIN` ih izostavlja.                                                      | `INNER JOIN` ih izostavlja.                                              |
| Sačuvati svaki red `tracks` | Koristi `tracks LEFT JOIN albums`; nema albuma znači da su kolone albuma `NULL`. | Albumi bez numera i dalje nisu sačuvani jer `tracks` ostaje leva strana. |
| Sačuvati svaki album        | Nije namena `tracks INNER JOIN albums`.                                          | Postavi `albums` na levu stranu u `LEFT JOIN`-u sa `tracks`.             |

U ovoj kopiji `tracks INNER JOIN albums` i `tracks LEFT JOIN albums` imaju po 3.503 rezultatna reda samo zato što svaka numera ima album. Nemoj iz tog trenutnog podatka zaključiti da su dva tipa spoja zamenljiva ili da uvek vraćaju isti broj redova.

---

## Filteri u `ON` i `WHERE`

Za ovaj unutrašnji spoj, filter naslova može da se napiše kao dodatni deo uslova `ON`:

```sql
SELECT
    t.track_id,
    t.name AS track_name,
    a.title AS album_title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
   AND a.title LIKE 'A%'
ORDER BY t.track_id;
```

Ili se isti filter može izraziti u `WHERE`:

```sql
SELECT
    t.track_id,
    t.name AS track_name,
    a.title AS album_title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
WHERE a.title LIKE 'A%'
ORDER BY t.track_id;
```

U ovim upitima `ON` povezuje strani ključ sa primarnim ključem, a predikat `a.title LIKE 'A%'` dodatno ograničava rezultat. Za takav uslov kod unutrašnjeg spoja, zapisivanje predikata u `ON` ili u `WHERE` daje isti skup poklopljenih redova; oba oblika u trenutnoj kopiji daju **369 numera**. Ipak, `ON` je obično jasniji za kriterijum povezivanja, a `WHERE` za filter nad rezultatom. Ne prenosi ovo pravilo na `LEFT JOIN`: lokacija filtera tamo može promeniti koje se leve strane sačuvaju.

Ovaj primer sadrži i važnu razliku između SQLite-a i PostgreSQL-a. PostgreSQL `LIKE` je osetljiv na velika i mala slova, dok se SQLite podrazumevano ponaša drugačije za ASCII slova. `LIKE 'A%'` traži veliko `A` u PostgreSQL-u; ako je potrebna neosetljivost na veličinu slova, PostgreSQL podržava `ILIKE`, ali `ILIKE` nije prenosiva SQL sintaksa.

---

## Redosled klauzula i prenosivost

Piši klauzule u standardnom redosledu:

```sql
SELECT kolone
FROM leva_tabela
INNER JOIN desna_tabela
    ON uslov_poklapanja
WHERE filter
ORDER BY kolona
LIMIT broj_redova;
```

`ON` određuje validno poklapanje; `WHERE` ograničava rezultat; `ORDER BY` sortira prikazane redove; `LIMIT` ograničava koliko redova se vraća. `LIMIT` bez stabilnog `ORDER BY` ne garantuje koji će redovi biti izabrani.

| Tema                      | PostgreSQL i SQLite                                                                                                                     |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `INNER JOIN` i `JOIN`     | U oba sistema `JOIN` bez dodatne reči znači unutrašnji spoj.                                                                            |
| `NULL` u uslovu `=`       | U oba sistema poređenje sa `NULL` nije `TRUE`, pa ne pravi poklapanje.                                                                  |
| Imena kolona u ovom kursu | SQLite koristi izvorna imena poput `TrackId`; PostgreSQL kurs koristi `track_id`.                                                       |
| `LIKE`                    | PostgreSQL poredi ASCII velika i mala slova case-sensitively; SQLite podrazumevano često ne razlikuje ASCII veličinu slova.             |
| `ILIKE`                   | PostgreSQL dodatak za poređenje bez razlikovanja veličine slova; za prenosivost koristi odgovarajući obrazac koji podržava ciljni DBMS. |

`INNER JOIN`, `ON`, relacije ključeva, kardinalnost i tumačenje `NULL` vrednosti su prenosivo znanje. Konkretna kolona i tekstualno poređenje ipak zavise od šeme i DBMS-a; ne kopiraj SQLite nazive u PostgreSQL upite bez provere.

---

## Veza sa SQLAlchemy 2.0

U SQLAlchemy Core/ORM API-ju `.join()` pravi unutrašnji spoj. Sledeći izraz odgovara upitu sa eksplicitnim `ON` uslovom:

```python
from sqlalchemy import select

statement = (
    select(Track.track_id, Track.name, Album.album_id, Album.title)
    .select_from(Track)
    .join(Album, Album.album_id == Track.album_id)
    .order_by(Track.track_id)
)
```

Modeli već opisuju relaciju `Track.album`, pa se uslov može izvesti i iz te relacije:

```python
statement = (
    select(Track.track_id, Track.name, Album.album_id, Album.title)
    .select_from(Track)
    .join(Track.album)
    .order_by(Track.track_id)
)
```

Oba oblika su unutrašnji spoj; `.join(Track.album)` ne menja SQL semantiku i dalje izostavlja numere koje nemaju album. `.outerjoin()` je zaseban izbor kada treba sačuvati redove sa leve strane. Pokreni [SQLAlchemy primer](../sqlalchemy_postgresql_chinook/playground/05_table_joins/02_inner_join.py) i uporedi ga sa [SQL vežbama](../sql/05_table_joins/02_postgresql_INNER_join.sql). Primer koristi postojeću read-only sesiju; ne poziva `create_all()` i ne menja bazu.

---

## Vežbe

1. Spoji `public.tracks` i `public.albums` preko `album_id`; izaberi identifikator i naziv numere, identifikator albuma i naslov.
2. Sortiraj po `track_id` i ograniči prikaz na pet redova. Uporedi rezultat sa tabelom u lekciji.
3. Izbroj rezultatne redove, različite numere i različite albume. Proveri vrednosti `3503`, `3503` i `347` u trenutnoj bazi.
4. Grupisanjem pronađi pet albuma sa najviše numera. Objasni zašto se album `Greatest Hits` pojavljuje uz više numera.
5. Napravi jedinstvenu listu albuma sa `DISTINCT album_id, title`; objasni zašto se skup izlaza razlikuje od liste numera.
6. Prebaci filter `title LIKE 'A%'` između `ON` i `WHERE` kod `INNER JOIN`-a. Uporedi brojeve i zatim objasni zašto isti potez nije bezazlen kod `LEFT JOIN`-a.
7. Pomoću prethodne lekcije `LEFT JOIN` pronađi numere bez albuma. Objasni zašto `INNER JOIN` sam po sebi ne može prikazati redove koji ne zadovoljavaju uslov spajanja.
8. Izvrši SQLAlchemy primer i utvrdi koji rezultatni red predstavlja jedan red u Python izlazu.

Temeljno savladaj da `INNER JOIN` vraća samo poklapanja, da jedna prema više relacija ponavljaju podatke sa jedne strane i da broj redova treba tumačiti prema ključevima i kardinalnosti. PostgreSQL razliku u `LIKE` ponašanju razumi praktično i proveri pri prenosu upita iz SQLite-a.

---

## Izvori za dalje čitanje

- [PostgreSQL 19: Joined Tables](https://www.postgresql.org/docs/19/queries-table-expressions.html#QUERIES-JOIN)
- [SQLAlchemy 2.0: Explicit FROM clauses and joins](https://docs.sqlalchemy.org/en/20/tutorial/data_select.html#explicit-from-clauses-and-joins)
- [SQLite: SELECT — JOIN syntax and processing](https://www.sqlite.org/lang_select.html)

---
