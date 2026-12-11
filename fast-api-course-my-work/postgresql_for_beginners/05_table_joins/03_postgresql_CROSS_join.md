# 03 — PostgreSQL `CROSS JOIN`

## Cilj lekcije

U ovoj lekciji naučićeš kako `CROSS JOIN` pravi sve moguće kombinacije redova dve tabele, kako se broj kombinacija izračunava i zašto takav rezultat ne dokazuje da između zapisa postoji poslovna veza. Uporedićeš `CROSS JOIN` sa `INNER JOIN ... ON TRUE`, razmotriti posledice velikog proizvoda i videti kako se ista namera izražava u SQLAlchemy 2.0.

Primeri koriste PostgreSQL bazu `chinook_postgresql_practice` na portu `5433`, posebno tabele `public.albums` i `public.media_types`. Sve SQL i SQLAlchemy vežbe su samo za čitanje.

Prethodne lekcije: [`LEFT JOIN`](./01_postgresql_LEFT_join.md) i [`INNER JOIN`](./02_postgresql_INNER_join.md). Izvorni SQLite primer je [SQLite `CROSS JOIN`](../../sqlite_for_beginners/05_table_joins/03_sqlite_CROSS_join.md).

---

## Šta je `CROSS JOIN`

**Dekartov proizvod** dve tabele je skup svih mogućih parova njihovih redova: svaki red prve tabele kombinuje se sa svakim redom druge tabele. PostgreSQL izraz `CROSS JOIN` izričito traži taj proizvod i za njega ne navodi uslov `ON`.

```sql
SELECT kolone
FROM prva_tabela AS p
CROSS JOIN druga_tabela AS d;
```

Ako prva tabela ima `m` redova, a druga `n`, proizvod ima `m × n` redova. Ako je makar jedna tabela prazna, rezultat nema nijedan red. Ponovljene vrednosti u ulaznim redovima ne uklanjaju se: svaki ulazni red učestvuje u kombinacijama, a `DISTINCT` bi naknadno promenio izlaz upita.

```mermaid
flowchart LR
    A["albums: m redova"] --> X{"CROSS JOIN"}
    M["media_types: n redova"] --> X
    X --> R["m × n parova"]
```

`CROSS JOIN` ne proverava strani ključ, jednakost vrednosti niti drugu relaciju. Zbog toga ga koristi samo kada su ti namerno potrebne sve kombinacije, a ne kada si slučajno izostavio uslov iz `INNER JOIN`-a.

---

## Primer: albumi i tipovi medija

U trenutnoj PostgreSQL Chinook kopiji tabela `public.albums` ima **347 redova**, a `public.media_types` ima **5 redova**. Dekartov proizvod sadrži `347 × 5 = 1.735` parova:

```sql
SELECT
    a.album_id,
    a.title AS album_title,
    a.artist_id,
    m.media_type_id,
    m.name AS media_type_name
FROM public.albums AS a
CROSS JOIN public.media_types AS m
ORDER BY a.album_id, m.media_type_id
LIMIT 10;
```

Prvi album se u prikazu pojavljuje pet puta, jednom uz svaki red iz `media_types`:

| `album_id` | `album_title` | `artist_id` | `media_type_id` | `media_type_name` |
| ----------: | ------------- | ----------: | --------------: | ----------------- |
| 1 | For Those About To Rock We Salute You | 1 | 1 | MPEG audio file |
| 1 | For Those About To Rock We Salute You | 1 | 2 | Protected AAC audio file |
| 1 | For Those About To Rock We Salute You | 1 | 3 | Protected MPEG-4 video file |
| 1 | For Those About To Rock We Salute You | 1 | 4 | Purchased AAC audio file |
| 1 | For Those About To Rock We Salute You | 1 | 5 | AAC audio file |
| 2 | Balls to the Wall | 2 | 1 | MPEG audio file |
| 2 | Balls to the Wall | 2 | 2 | Protected AAC audio file |
| 2 | Balls to the Wall | 2 | 3 | Protected MPEG-4 video file |
| 2 | Balls to the Wall | 2 | 4 | Purchased AAC audio file |
| 2 | Balls to the Wall | 2 | 5 | AAC audio file |

`LIMIT 10` ograničava samo prikazani deo rezultata; ono ne menja ukupnih 1.735 kombinacija. Sortiranje po `album_id` i `media_type_id` daje stabilan redosled u ovom primeru, dok se bez `ORDER BY` na redosled ne treba oslanjati.

Ovaj rezultat **ne znači** da je svaki album dostupan u svih pet tipova medija. U šemi ne postoji uslov koji povezuje te dve tabele; `CROSS JOIN` samo konstruiše kombinacije za upit. Za stvarno evidentirane formate numera trebalo bi povezati odgovarajuće tabele preko njihovih ključeva, na primer `tracks.media_type_id` sa `media_types.media_type_id`.

---

## Proveri broj kombinacija

Možeš da prebrojiš rezultatni proizvod i da uz njega prikažeš broj redova svake ulazne tabele:

```sql
SELECT
    (SELECT COUNT(*) FROM public.albums) AS album_rows,
    (SELECT COUNT(*) FROM public.media_types) AS media_type_rows,
    COUNT(*) AS combinations
FROM public.albums AS a
CROSS JOIN public.media_types AS m;
```

Za trenutnu bazu rezultat je `347 | 5 | 1735`. Pošto ovaj primer koristi male lokalne tabele, provera je bezbedna. Kod velikih tabela nemoj prvo materijalizovati ceo proizvod samo da bi video koliko će redova biti; proceni veličinu i cenu upita pre izvršavanja, a za procenu kardinalnosti velikih produkcionih tabela koristi odgovarajuću statistiku i planiranje upita.

Za prikaz svih redova ne koristi `SELECT *` bez razloga. Navedi kolone koje su potrebne i dodeli im jasne alias-e; tako je očigledno koji podatak pripada albumu, a koji tipu medija, i ne šalje se nepotrebno širok rezultat.

---

## `CROSS JOIN` i `INNER JOIN ... ON TRUE`

U PostgreSQL-u je `CROSS JOIN` ekvivalentan unutrašnjem spoju sa uslovom koji je uvek tačan:

```sql
SELECT COUNT(*) AS combinations
FROM public.albums AS a
CROSS JOIN public.media_types AS m;
```

Isti proizvod možeš napisati eksplicitno ovako:

```sql
SELECT COUNT(*) AS combinations
FROM public.albums AS a
INNER JOIN public.media_types AS m
    ON TRUE;
```

`TRUE` ne ograničava parove, pa oba upita daju `1.735`. Za namerno kombinovanje svih redova, `CROSS JOIN` je kraći i čitljiviji. Ako postoji stvarni uslov poklapanja, napiši `INNER JOIN ... ON uslov`, kao u prethodnoj lekciji.

PostgreSQL sintaksa za `CROSS JOIN` nema `ON` deo. Ako treba da filtriraš koje kombinacije ulaze u konačan rezultat, dodaj `WHERE`:

```sql
SELECT
    a.album_id,
    a.title AS album_title,
    m.media_type_id,
    m.name AS media_type_name
FROM public.albums AS a
CROSS JOIN public.media_types AS m
WHERE m.media_type_id <= 2
ORDER BY a.album_id, m.media_type_id
LIMIT 10;
```

Ovaj filter daje po dve kombinacije po albumu, odnosno `347 × 2 = 694` redova u punom rezultatu. Ako je namera da se tabele spoje prema zajedničkim vrednostima, `WHERE` nad Dekartovim proizvodom nije dobra zamena za jasno napisan `INNER JOIN ... ON`.

---

## Razlika između PostgreSQL-a i SQLite-a

| Ponašanje | PostgreSQL | SQLite |
| --- | --- | --- |
| Osnovni `CROSS JOIN` | Vraća sve kombinacije; nema uslov `ON`. | Vraća sve kombinacije kada se ne navede ograničenje. |
| Ograničenje poklapanja | Za uslov koristi `INNER JOIN ... ON`. | SQLite dozvoljava i ograničenje `ON`/`USING` uz `CROSS JOIN`; tada se zadržavaju samo parovi koji zadovoljavaju uslov. |
| Uloga operatora u planiranju | Piši ga zbog namere da dobiješ Dekartov proizvod. | SQLite ima posebno, nestandardno ponašanje: `CROSS JOIN` sprečava optimizator da preuredi tabele u spoju. |

SQLite-specifično ponašanje optimizatora nije prenosiva SQL osobina i ne treba ga pretpostaviti za PostgreSQL. U PostgreSQL-u tretiraj `CROSS JOIN` kao operator koji izražava proizvod; nemoj se oslanjati na SQLite pravilo o redosledu tabela kada prenosiš upit. Slično tome, nemoj dodavati `ON` uz PostgreSQL `CROSS JOIN`: za uslovljeno spajanje koristi `INNER JOIN`.

PostgreSQL takođe dopušta zapis sa zarezom u `FROM`, na primer `FROM public.albums AS a, public.media_types AS m`, koji formira proizvod za te dve tabele. Ipak, eksplicitni `CROSS JOIN` jasnije prikazuje nameru i lakše se čita kada upit dobije još spojeva. U složenom `FROM` izrazu nemoj nepažljivo mešati spojeve sa zarezima i eksplicitne `JOIN` klauzule, jer imaju različit redosled vezivanja.

---

## Kada je `CROSS JOIN` koristan

Namerno stvaranje svih parova može biti korisno kada svaki red jedne pomoćne liste treba kombinovati sa svakim redom druge liste, na primer sve veličine sa svim bojama proizvoda ili svaki datum iz kalendara sa svakom kategorijom u izveštaju. U tim slučajevima kombinacije su željeni izlaz, čak i ako kasnije nema aktivnosti za neki par.

Pre izvršavanja proceni veličinu: 10.000 redova ukrštenih sa 2.000 redova daje **20 miliona** kombinacija. Proizvod može brzo postati ogroman, zauzeti mnogo vremena i memorije ili ukazivati na slučajno izostavljen join uslov. Ograničenje `LIMIT` samo po sebi nije garancija da je skupo spajanje izbegnuto; jasno definiši ulazne skupove i prvo proveri da li ti zaista trebaju sve kombinacije.

---

## Veza sa SQLAlchemy 2.0

U SQLAlchemy 2.0 možeš izraziti Dekartov proizvod eksplicitnim spojem sa `true()` uslovom:

```python
from sqlalchemy import select, true

statement = (
    select(Album.album_id, Album.title, MediaType.media_type_id, MediaType.name)
    .select_from(Album)
    .join(MediaType, true())
    .order_by(Album.album_id, MediaType.media_type_id)
    .limit(10)
)
```

Ovaj oblik generiše spoj sa uslovom koji je uvek tačan, semantički ekvivalentan `CROSS JOIN`-u. SQLAlchemy izraz ne dodaje relaciju između modela niti zapisuje kombinacije u bazu; on samo formira upit za čitanje. Izvršivi [SQLAlchemy primer](../sqlalchemy_postgresql_chinook/playground/05_table_joins/03_cross_join.py) ispisuje prvih deset parova i proverava broj kombinacija kroz postojeću read-only sesiju.

---

## Vežbe

1. Prikaži po deset redova iz `public.albums CROSS JOIN public.media_types`, sortirano po `album_id` i `media_type_id`.
2. Prebroj redove obe tabele i proveri da je `347 × 5 = 1735` jednako broju redova proizvoda u trenutnoj bazi.
3. Uporedi broj redova `CROSS JOIN`-a sa brojem redova `INNER JOIN ... ON TRUE`.
4. Ograniči rezultat na `media_type_id <= 2`. Objasni zašto se očekuje `347 × 2` kombinacija.
5. Napravi mali proizvod iz dve liste i proveri kako se broj redova menja kada je jedna ulazna strana prazna.
6. Objasni zašto album koji se pojavi pet puta u ovom rezultatu ne dokazuje da se sve njegove numere nalaze u svih pet formata.
7. Prepiši `CROSS JOIN` kao `INNER JOIN ... ON TRUE`, pa zatim navedi primer stvarne relacije koja bi zahtevala uslov `ON`.
8. Pokreni SQLAlchemy primer i objasni zašto `true()` daje proizvod, a ne poslovnu vezu između `Album` i `MediaType`.

Temeljno nauči formulu `m × n`, značenje svakog rezultatnog para i potrebu da se veličina proizvoda proceni pre izvršavanja. SQLite optimizacionu posebnost zapamti samo toliko da je ne preneseš kao PostgreSQL pravilo.

---

## Izvori za dalje čitanje

- [PostgreSQL 19: Joined Tables](https://www.postgresql.org/docs/19/queries-table-expressions.html#QUERIES-JOIN)
- [SQLite: Special handling of CROSS JOIN](https://www.sqlite.org/lang_select.html#special_handling_of_cross_join_)
- [SQLAlchemy 2.0: Explicit FROM clauses and joins](https://docs.sqlalchemy.org/en/20/tutorial/data_select.html#explicit-from-clauses-and-joins)

---
