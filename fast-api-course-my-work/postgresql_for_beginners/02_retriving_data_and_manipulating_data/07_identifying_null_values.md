# 07 — Prepoznavanje `NULL` vrednosti

## `NULL` nije obična vrednost

`NULL` označava da vrednost nedostaje, nije poznata ili nije primenljiva.
Nije isto što i broj `0`, prazan tekst `''` ili Boolean `FALSE`.

SQL poređenje sa `NULL` ne daje obično `TRUE` ili `FALSE`; rezultat je
`UNKNOWN`. Zato se nedostajuće vrednosti proveravaju pomoću `IS NULL`:

```sql
SELECT track_id, name
FROM tracks
WHERE album_id IS NULL
ORDER BY track_id
LIMIT 10;
```

Za redove koji imaju vrednost koristi `IS NOT NULL`:

```sql
SELECT track_id, name, album_id
FROM tracks
WHERE album_id IS NOT NULL
ORDER BY track_id
LIMIT 10;
```

Nemoj pisati `album_id = NULL` ili `album_id <> NULL`; ta poređenja daju
`UNKNOWN`, pa `WHERE` ne zadržava nijedan takav red.

## Tri-vrednosna logika

SQL uslovi mogu biti `TRUE`, `FALSE` ili `UNKNOWN`. Na primer:

```sql
SELECT NULL = NULL AS obicno_poredjenje,
       NULL IS NULL AS test_nedostajuce_vrednosti;
```

Prvi rezultat je `NULL`/`UNKNOWN`, a drugi je `TRUE`. U `WHERE` se zadržavaju
samo redovi čiji uslov je `TRUE`.

## Agregati i `NULL`

`COUNT(*)` broji redove. `COUNT(kolona)` broji samo redove gde `kolona` nije
`NULL`:

```sql
SELECT
    count(*) AS svi_redovi,
    count(album_id) AS redovi_sa_albumom
FROM tracks;
```

Većina agregatnih funkcija ignoriše `NULL` ulaze; `COUNT(*)` je naročiti slučaj
jer broji redove, a ne vrednosti kolone.

PostgreSQL podržava i null-safe poređenje `IS DISTINCT FROM` /
`IS NOT DISTINCT FROM`, koje tretira `NULL` kao uporedivo stanje. Koristi ga
samo kada je takvo poređenje namerno; za običnu proveru koristi `IS NULL`.

## SQLite i PostgreSQL

Osnovna semantika `NULL`, `IS NULL` i `COUNT` prenosi se između ova dva sistema.
Razlike se mogu pojaviti u tipizaciji, funkcijama i podrazumevanom sortiranju
`NULL` vrednosti; PostgreSQL `ORDER BY` položaji obrađeni su u
[lekciji o sortiranju](./04_sorting_data_using_order_by_clause.md).

## Veza sa SQLAlchemy 2.0

Za `NULL` koristi `.is_(None)` i `.is_not(None)`:

```python
statement = select(Track).where(Track.album_id.is_(None))
tracks_without_album = session.scalars(statement).all()
```

SQLAlchemy prepoznaje poređenje sa `None` i emituje `IS NULL`; nemoj koristiti
`Track.album_id == None` u novom kodu kada je dostupan eksplicitan `.is_(None)`.
Pokreni upareni primer
[`07_null_values.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/07_null_values.py).
