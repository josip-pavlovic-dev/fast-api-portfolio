# 09 — Aliasi kolona i tabela u PostgreSQL-u

## Alias kolone

Alias daje rezultatnoj koloni kraće ili jasnije ime:

```sql
SELECT
    album_id AS id,
    title AS album_title
FROM albums
ORDER BY album_title, id;
```

Alias postoji samo u rezultatu ovog upita. Ne preimenuje kolonu u tabeli.
PostgreSQL dozvoljava da se alias kolone koristi u `ORDER BY`, ali ne i u
`WHERE` istog nivoa upita, jer se `WHERE` logički obrađuje pre nego što se
izabere izlazna lista. Uslov ponovi nad izvornim izrazom ili uvedi podupit/CTE.

`AS` može se izostaviti za alias kolone:

```sql
SELECT album_id id, title album_title
FROM albums;
```

Tokom učenja i u dužim upitima `AS` obično čini nameru čitljivijom.

## Alias tabele

Alias tabele skraćuje kvalifikaciju kolona:

```sql
SELECT a.album_id, a.title
FROM albums AS a
ORDER BY a.album_id
LIMIT 5;
```

Kada daš tabeli alias, u tom upitu koristi alias (`a.title`), ne originalno ime
tabele (`albums.title`). To je naročito korisno kada se tabela spaja sama sa
sobom ili kada upit koristi više izvora sa istoimenim kolonama.

## Citiranje identifikatora

PostgreSQL pretvara nequoted identifikatore u mala slova. Zato `AlbumId`,
`albumid` i `ALBUMID` bez navodnika označavaju isto ime `albumid` — ne
`album_id`. U ovoj bazi stvarno ime je `album_id`.

Dvostruki navodnici čuvaju velika slova i razmake:

```sql
SELECT title AS "Album title"
FROM albums
LIMIT 3;
```

Alias `"Album title"` mora se dalje citirati tačno tim oblikom. Jednostruki
navodnici su za tekstualne vrednosti; dvostruki su za identifikatore. Za
uobičajene nazive kolona i aliasa koristi mala slova, brojeve i donju crtu, pa
ti navodnici neće biti potrebni.

## Veza sa SQLite-om

SQLite je mnogo popustljiviji u odnosu na velika i mala slova u imenima
identifikatora. U ovoj kursnoj PostgreSQL bazi su zato kolone namerno
normalizovane u `snake_case`, umesto da svaki upit piše `"AlbumId"`.
Pogledaj i [objašnjenje baze](../chinook/README.md).

## Veza sa SQLAlchemy 2.0

Alias rezultata pravi se metodom `.label()`. SQLAlchemy izrazi koriste Python
atribute modela, a ne SQL alias kao promenljivu:

```python
statement = select(
    Album.album_id.label("id"),
    Album.title.label("album_title"),
).order_by("album_title", "id")
```

Za table alias postoji `aliased()`; to je korisno kod više uloga iste ORM
tabele. Dijalekt PostgreSQL-a upravlja citiranjem stvarnih imena kolona u
generisanom SQL-u. Pokreni upareni primer
[`09_aliases.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/09_aliases.py).
