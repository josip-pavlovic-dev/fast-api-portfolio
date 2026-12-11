# 01 — PostgreSQL `LEFT JOIN`

## Cilj lekcije

U ovoj lekciji naučićeš kako `LEFT JOIN` povezuje redove dve tabele, čuva svaki red leve tabele i prikazuje `NULL` vrednosti za kolone desne tabele kada odgovarajući red ne postoji. Vežbaćeš i pronalaženje nepoklopljenih redova, razliku između uslova u `ON` i `WHERE`, kao i tumačenje broja redova dobijenih spajanjem.

Primeri koriste PostgreSQL `chinook_postgresql_practice` bazu na portu `5433`, koja sadrži tabele `public.artists` i `public.albums`. SQL imena kolona su u `snake_case` obliku: PostgreSQL `artist_id` odgovara SQLite `ArtistId`. Sve SQL i SQLAlchemy vežbe su samo za čitanje.

Predznanje: [filtriranje pomoću `WHERE`](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md), [prepoznavanje `NULL`](../02_retriving_data_and_manipulating_data/07_identifying_null_values.md) i [SQLite `LEFT JOIN`](../../sqlite_for_beginners/05_table_joins/01_sqlite_LEFT_join.md).

---

## Model podataka: izvođač i album

**Join** je operacija koja kombinuje redove iz dve ili više tabela prema uslovu povezivanja. U Chinook bazi `artists.artist_id` je primarni ključ izvođača, a `albums.artist_id` je strani ključ koji pokazuje na izvođača albuma. Jedan izvođač može imati nula, jedan ili više albuma; svaki album pripada jednom izvođaču.

```mermaid
erDiagram
    artists ||--o{ albums : "artist_id"
    artists {
        integer artist_id PK
        varchar name
    }
    albums {
        integer album_id PK
        varchar title
        integer artist_id FK
    }
```

U `LEFT JOIN`-u tabela pre operatora je **leva tabela**, a ona posle operatora je **desna tabela**. **Kardinalnost** opisuje koliko redova jedne tabele može biti povezano sa redom druge tabele. Ovde je odnos jedan-prema-više: albumi jednog izvođača stvaraju više kombinacija u rezultatu, dok izvođač bez albuma i dalje dobija jedan rezultatni red.

```mermaid
flowchart TD
    artist["Red iz artists — leva strana"] --> match{"Postoje li albums redovi koji zadovoljavaju ON?"}
    match -->|"Da: jedan ili više"| pairs["Vrati jedan red za svaki spojeni album"]
    match -->|"Ne"| nullRow["Sačuvaj izvođača; kolone albums postavi na NULL"]
```

---

## Osnovna sintaksa

```sql
SELECT kolone
FROM leva_tabela AS l
LEFT JOIN desna_tabela AS d
    ON uslov_poklapanja;
```

`ON` definiše koji redovi leve i desne tabele čine poklapanje. `LEFT JOIN` čuva sve redove leve tabele; za svaki levi red sa poklapanjem vraća kombinaciju sa svakim odgovarajućim desnim redom. Ako nema poklapanja, SQL pravi **NULL-prošireni red**: kolone desne tabele u rezultatu dobijaju `NULL`, dok vrednosti leve strane ostaju sačuvane. `LEFT OUTER JOIN` je puniji naziv, ali je reč `OUTER` opcionalna.

---

## Primer: izvođači i njihovi albumi

Ovaj upit povezuje svaki album sa izvođačem preko stvarnog FK/PK para:

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    al.album_id,
    al.title AS album_title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
ORDER BY ar.artist_id, al.album_id
LIMIT 8;
```

Alias-i `ar` i `al` označavaju uloge tabela; prefiksiranjem kolona jasno je da `artist_id` dolazi iz izvođača ili albuma. Prvih osam redova u trenutnoj PostgreSQL Chinook kopiji izgleda ovako:

| `artist_id` | `artist_name` | `album_id` | `album_title` |
| ----------: | ------------- | ---------: | ------------- |
| 1 | AC/DC | 1 | For Those About To Rock We Salute You |
| 1 | AC/DC | 4 | Let There Be Rock |
| 2 | Accept | 2 | Balls to the Wall |
| 2 | Accept | 3 | Restless and Wild |
| 3 | Aerosmith | 5 | Big Ones |
| 4 | Alanis Morissette | 6 | Jagged Little Pill |
| 5 | Alice In Chains | 7 | Facelift |
| 6 | Antônio Carlos Jobim | 8 | Warner 25 Anos |

Izvođač koji ima dva albuma pojavljuje se u dva reda, jer svaki rezultat predstavlja jedan par izvođač–album. Ponavljanje imena zato nije automatski dupliranje podataka; ono odražava vezu jedan-prema-više.

### Razumevanje broja redova

U trenutnoj bazi ceo `artists LEFT JOIN albums` rezultat ima **418 redova**, **275 različitih izvođača**, **347 povezanih albuma** i **71 izvođača bez albuma**. Ovi brojevi su provereni nad trenutnom radnom kopijom; mogu se promeniti ako se sadržaj baze promeni, ali semantika `LEFT JOIN`-a ostaje ista.

```sql
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT ar.artist_id) AS distinct_artists,
    COUNT(al.album_id) AS matched_albums,
    SUM(CASE WHEN al.album_id IS NULL THEN 1 ELSE 0 END) AS artists_without_albums
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id;
```

| Izraz | Rezultat | Šta broji |
| --- | ---: | --- |
| `COUNT(*)` | 418 | Sve rezultatne redove, uključujući NULL-proširene. |
| `COUNT(DISTINCT ar.artist_id)` | 275 | Jedinstvene izvođače. |
| `COUNT(al.album_id)` | 347 | Poklopljene albume; primarni ključ albuma nije `NULL`. |
| `SUM(CASE ...)` | 71 | NULL-proširene redove, po jedan za svakog izvođača bez albuma. |

Za ovaj konkretan model važi `418 = 347 + 71`: svaki album se povezuje sa jednim izvođačem, a svaki izvođač bez albuma dodaje jedan NULL-prošireni red. Nemoj očekivati da ukupan broj redova spoja uvek bude jednak broju redova jedne od tabela.

---

## Pronađi izvođače bez albuma

Da bi pronašao leve redove bez desnog poklapanja, proveri ključ desne tabele koji ne može biti `NULL` u stvarnom redu. Ovde je to primarni ključ `al.album_id`:

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
WHERE al.album_id IS NULL
ORDER BY ar.artist_id;
```

U trenutnoj Chinook kopiji upit vraća 71 izvođača. To je poznat obrazac za pronalaženje nepoklopljenih redova, ponekad nazvan **anti-join**.

Nemoj proveravati opcionu kolonu desne tabele ako želiš da utvrdiš da li red postoji: postojeći red može imati `NULL` u takvoj koloni. Izaberi primarni ključ ili drugo polje koje je obavezno za svaki stvarni desni red. Za proveru `NULL` koristi `IS NULL`, ne `= NULL`: poređenje sa `NULL` daje `UNKNOWN`, a ne `TRUE`, pa `WHERE` ne zadržava takav uslov.

---

## Uslov u `ON` naspram filtera u `WHERE`

`ON` određuje koja poklapanja se prihvataju tokom spoja. `WHERE` filtrira već formirane rezultatne redove. Kod spoljnog spoja ova razlika menja to da li se nepoklopljeni redovi leve strane sačuvaju.

### Filter desne tabele u `ON`

Ovaj upit spaja samo albume čiji naslov počinje velikim slovom `A`, ali čuva sve izvođače:

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    al.album_id,
    al.title AS album_title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
   AND al.title LIKE 'A%'
ORDER BY ar.artist_id, al.album_id;
```

Ako izvođač nema nijedan album koji zadovoljava dodatni uslov, izvođač ostaje u rezultatu, a izabrane kolone albuma postaju `NULL`. Provereni sažetak ovog upita je **282 rezultatna reda**, **275 izvođača**, **32 poklopljena albuma** i **250 NULL-proširenih redova**.

### Isti filter u `WHERE`

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    al.album_id,
    al.title AS album_title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
WHERE al.title LIKE 'A%'
ORDER BY ar.artist_id, al.album_id;
```

Posle spajanja, red izvođača bez poklapanja ima `NULL` u `al.title`. Izraz `al.title LIKE 'A%'` za taj red je `UNKNOWN`, pa ga `WHERE` odbacuje. Isti filter u `WHERE` zato vraća samo **32 poklopljena albuma** kod **25 izvođača** i ne čuva izvođače bez odgovarajućeg albuma.

| Mesto filtera | Rezultat koji izražava | Provereni brojevi |
| --- | --- | --- |
| Dodatni uslov u `ON` | Sačuvaj sve izvođače; spoji samo albume čiji naslov počinje sa `A`. | 282 reda; 275 izvođača; 32 albuma; 250 NULL-proširenih redova. |
| Uslov u `WHERE` | Vrati samo redove sa albumom čiji naslov počinje sa `A`. | 32 reda; 25 izvođača. |

U ovom primeru filter u `WHERE` efektivno uklanja null-proširene redove i ponaša se kao filter nad unutrašnjim poklapanjima. Zato kod `LEFT JOIN`-a prvo precizno odredi nameru: uslov koji ograničava **šta se spaja sa desnom stranom**, a pritom čuva sve leve redove, pripada u `ON`; uslov koji treba da ukloni redove iz **konačnog rezultata** pripada u `WHERE`.

Filter `LIKE 'A%'` ovde služi da pokaže razliku između `ON` i `WHERE`; ne prenosi automatski SQLite poređenje teksta u PostgreSQL. PostgreSQL `LIKE` je podrazumevano osetljiv na velika i mala slova, dok se SQLite podrazumevano ponaša drugačije za ASCII slova. PostgreSQL alternative za tekstualne obrasce obrađuju se u [oblasti 04](../04_postgresql_operators/README.md).

---

## Redosled rezultata i `NULL`

Join ne garantuje redosled redova. Za stabilan rezultat sortiraj po ključevima koji određuju red: ovde `ar.artist_id`, a zatim `al.album_id`.

Postoji važna razlika u podrazumevanom sortiranju u odnosu na SQLite: PostgreSQL za `ORDER BY kolona ASC` podrazumevano stavlja `NULL` vrednosti na kraj, a SQLite ih u rastućem redosledu stavlja na početak. Ako želiš da rezultat bude jasan i prenosiv, navedi položaj izričito:

```sql
ORDER BY al.album_id ASC NULLS FIRST, ar.artist_id;
```

Zameni `NULLS FIRST` sa `NULLS LAST` kada želiš redove bez albuma na kraju. Sortiranje samo pomera rezultatne redove; ono ne filtrira izvođače. Za izdvajanje redova bez albuma i dalje je potreban `WHERE al.album_id IS NULL`.

---

## Šta je prenosivo, a šta je specifično za PostgreSQL?

`LEFT JOIN`, `ON`, dopuna kolona desne strane sa `NULL` kada nema poklapanja, `IS NULL` i razlika između filtera u `ON` i `WHERE` predstavljaju prenosive SQL koncepte. Isti princip važi u SQLite-u i PostgreSQL-u, iako se imena kolona u ovoj PostgreSQL bazi pišu u `snake_case` obliku.

U ovoj lekciji obrati posebnu pažnju na PostgreSQL-ovo podrazumevano pozicioniranje `NULL` vrednosti u `ORDER BY` i proveru teksta pomoću `LIKE`. Ne moraš pamtiti sve detalje internog izvršavanja spoja: važno je da umeš da odabereš levu tabelu, napišeš ispravan `ON` uslov i predvidiš koje redove će `WHERE` zadržati.

---

## Vežbe i bezbedan način rada

Pokreni [SQL skriptu za ovu lekciju](../sql/05_table_joins/01_postgresql_LEFT_join.sql) nad bazom `chinook_postgresql_practice` na portu `5433`. Ona sadrži samo `SELECT` upite i ne menja šemu niti podatke. U SQLTools-u izaberi pojedinačni upit i koristi **Run Selected Query**; ako CodeLens pokreće ceo označeni blok, prati napomenu iz [SQL README-a](../sql/README.md).

Iz korena repozitorijuma možeš pokrenuti celu novu read-only skriptu kroz `psql`:

```bash
psql -X -h /var/run/postgresql -p 5433 \
  -d chinook_postgresql_practice \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/05_table_joins/01_postgresql_LEFT_join.sql
```

Usklađeni SQLAlchemy primer je [01_left_join.py](../sqlalchemy_postgresql_chinook/playground/05_table_joins/01_left_join.py). Pokreće se iz korena repozitorijuma pomoću `.venv` Python-a i `PYTHONPATH` podešavanja opisanog u [SQLAlchemy README-u](../sqlalchemy_postgresql_chinook/README.md). Ne koristi `Base.metadata.create_all()`; Chinook baza je read-only.

---

## Vežbe

1. Pokreni osnovni `artists LEFT JOIN albums` i objasni zašto se izvođač sa više albuma pojavljuje više puta.
2. Uporedi `COUNT(*)`, `COUNT(al.album_id)`, `COUNT(DISTINCT ar.artist_id)` i broj NULL-proširenih redova. Proveri vrednosti `418`, `347`, `275` i `71`.
3. Pronađi izvođače bez albuma pomoću `WHERE al.album_id IS NULL`. Zašto je primarni ključ desne tabele pouzdan izbor?
4. Uporedi filter naslova albuma `LIKE 'A%'` u `ON` i u `WHERE`. Koje redove svaki upit čuva?
5. Dodaj `ORDER BY al.album_id ASC NULLS FIRST`. Da li su izvođači bez albuma filtrirani ili samo sortirani na početak?
6. Pokreni istu read-only SQL skriptu preko SQLTools-a i preko `psql -f`; uporedi izlaz.
7. Uporedi SQL rezultat sa SQLAlchemy primerom. U oba slučaja odredi šta predstavlja jedan rezultatni red.

## Provera razumevanja

1. Koja tabela je leva u `artists LEFT JOIN albums` i koji se njeni redovi čuvaju?
2. Šta se nalazi u kolonama `albums` kada izvođač nema odgovarajući album?
3. Zašto broj redova spajanja može biti veći od broja redova u `artists`?
4. Zašto je `COUNT(al.album_id)` koristan za brojanje poklopljenih albuma?
5. Zašto `WHERE al.album_id IS NULL` pronalazi izvođače bez albuma?
6. Kako se menja rezultat ako filter za desni naslov albuma premestiš iz `ON` u `WHERE`?
7. Zašto se `NULL` ne proverava pomoću `= NULL`?
8. Kako PostgreSQL i SQLite podrazumevano razlikuju položaj `NULL` vrednosti pri rastućem sortiranju?

## Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 izraz `Select.outerjoin()` pravi isti SQL spoljni spoj. Sledeći primer koristi eksplicitni uslov kako bi direktno odgovarao SQL delu lekcije:

```python
from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Artist

statement = (
    select(Artist.artist_id, Artist.name, Album.album_id, Album.title)
    .select_from(Artist)
    .outerjoin(Album, Album.artist_id == Artist.artist_id)
    .order_by(Artist.artist_id, Album.album_id)
)

with SessionLocal() as session:
    rows = session.execute(statement.limit(8)).all()
    for row in rows:
        print(row)
```

Postojeći modeli definišu i ORM vezu `Artist.albums`, pa možeš pisati `.outerjoin(Artist.albums)` kada želiš da se uslov izvede iz mapirane relacije. Eksplicitni oblik `outerjoin(Album, Album.artist_id == Artist.artist_id)` čini uslov jasnim i lakšim za poređenje sa SQL-om. U oba slučaja rezultat sadrži jedan red po poklapanju, a ne nužno jedan red po objektu `Artist`.

SQLAlchemy join izraz određuje kako se tabele povezuju u SQL upitu; on sam po sebi ne znači da je ORM kolekcija `Artist.albums` unapred učitana. Strategije učitavanja relacija, kao `selectinload()`, rešavaju drugo pitanje i obrađivaće se uz ORM teme. Pogledaj i [SQLAlchemy dokumentaciju o join-ovima](https://docs.sqlalchemy.org/en/20/tutorial/data_select.html#explicit-from-clauses-and-joins).

## Izvori za dalje čitanje

- [PostgreSQL 19 — Table Expressions i JOIN](https://www.postgresql.org/docs/19/queries-table-expressions.html)
- [PostgreSQL 19 — sortiranje redova i `NULLS FIRST`/`NULLS LAST`](https://www.postgresql.org/docs/19/queries-order.html)
- [SQLite izvorna lekcija: `LEFT JOIN`](../../sqlite_for_beginners/05_table_joins/01_sqlite_LEFT_join.md)
