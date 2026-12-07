# 05 — Uklanjanje ponovljenih rezultatnih redova pomoću `DISTINCT`

## `DISTINCT` radi nad izabranom kombinacijom

`DISTINCT` uklanja duplirane kombinacije iz konačne `SELECT` liste:

```sql
SELECT DISTINCT country
FROM customers
ORDER BY country;
```

Ako izabereš dve kolone, jedinstvenost proverava njihov par:

```sql
SELECT DISTINCT country, city
FROM customers
ORDER BY country, city;
```

Isti grad može se pojaviti za više država, a ista država može sadržati više
gradova. Red se smatra duplikatom samo ako sve izabrane vrednosti iste.
`DISTINCT` menja rezultat upita, ne tabelu.

Ako rezultat sadrži `NULL`, `SELECT DISTINCT` vrati najviše jedan `NULL` za
istu poziciju u jednoj koloni. `COUNT(DISTINCT kolona)` prebroji jedinstvene
ne-`NULL` vrednosti te kolone.

## PostgreSQL dodatak: `DISTINCT ON`

PostgreSQL ima i `DISTINCT ON`, koji izabere po jedan red za svaku vrednost
grupe. To nije prenosiva SQL sintaksa. Izrazi u `DISTINCT ON` moraju da
odgovaraju prvim izrazima u `ORDER BY`:

```sql
SELECT DISTINCT ON (artist_id)
    artist_id,
    album_id,
    title
FROM albums
ORDER BY artist_id, title, album_id;
```

Ovaj upit vrati jedan album po izvođaču — onaj koji je prvi prema sortirnom
kriterijumu. Bez odgovarajućeg `ORDER BY` nije definisano koji red iz grupe će
biti izabran. Za uobičajenu prenosivu jedinstvenost koristi `DISTINCT`, a
`DISTINCT ON` nauči kao PostgreSQL pogodnost.

## `DISTINCT` nije zamena za razumevanje podataka

Ako se `DISTINCT` koristi da bi se sakrio neočekivani višak redova, prvo
proveri `JOIN` uslove i oblik podataka. Uklanjanje duplikata može prikriti
grešku u upitu, a sortiranje i deduplikacija mogu zahtevati dodatni rad baze.

## Veza sa SQLAlchemy 2.0

Za prenosivu upotrebu pozovi `.distinct()` nad `select()`:

```python
statement = select(Customer.country).distinct().order_by(Customer.country)
countries = session.scalars(statement).all()
```

SQLAlchemy može da izgradi `DISTINCT ON` kroz PostgreSQL-specifičan API; koristi
ga samo kada želiš namerno da vežeš upit za PostgreSQL. Običan `.distinct()` je
jasniji izbor za prenosivu jedinstvenost.
Pokreni upareni primer
[`05_distinct.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py).
