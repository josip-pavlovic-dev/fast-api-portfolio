# 06 — Filtriranje redova pomoću `WHERE`

## Uslov bira redove

`WHERE` zadržava redove za koje je uslov `TRUE`; `FALSE` i `UNKNOWN` se ne
vraćaju. Primer izbora albuma jednog izvođača:

```sql
SELECT album_id, title
FROM albums
WHERE artist_id = 1
ORDER BY album_id;
```

Tekstualne vrednosti piši u jednostrukim navodnicima, a brojeve bez navodnika:

```sql
SELECT customer_id, first_name, last_name
FROM customers
WHERE country = 'USA'
ORDER BY last_name, first_name, customer_id;
```

## Kombinovanje uslova

`AND` zahteva da oba uslova budu istinita; `OR` zahteva da bar jedan bude
istinit. Koristi zagrade kada kombinuješ oba operatora:

```sql
SELECT customer_id, first_name, last_name, country, city
FROM customers
WHERE country = 'USA'
  AND (city = 'Boston' OR city = 'New York')
ORDER BY city, last_name, first_name;
```

Zagrade dokumentuju nameru i sprečavaju greške zbog prioriteta operatora.
`AND` ima veći prioritet od `OR`, ali oslanjanje na to otežava čitanje.

## Poređenja i tekstualni obrazac

Pored `=`, mogu se koristiti `<>`, `<`, `<=`, `>` i `>=`, pod uslovom da
poređenje ima smisla za tipove vrednosti. `LIKE` podržava obrazac u kome `%`
znači nula ili više znakova, a `_` tačno jedan znak:

```sql
SELECT album_id, title
FROM albums
WHERE title LIKE 'b%'
ORDER BY title, album_id;
```

U PostgreSQL-u je `LIKE` uobičajeno osetljiv na velika i mala slova;
`ILIKE` je PostgreSQL proširenje koje ih ne razlikuje:

```sql
SELECT album_id, title
FROM albums
WHERE title ILIKE 'b%'
ORDER BY title, album_id;
```

Naslovi koji počinju slovom `B` u lokalnoj Chinook bazi zapisani su velikim
slovom, pa `LIKE 'b%'` ne vraća te redove, dok ih `ILIKE 'b%'` pronalazi.
Tačno ponašanje tekstualnog poređenja zavisi i od kolacije baze.
`ILIKE` nije prenosiva SQL sintaksa. Ako upit treba da radi u više sistema,
uporedi ponašanje njihove kolacije ili normalizuj tekst uz funkcije koje postoje
u ciljnim sistemima.

## `NULL` u uslovu

Poređenje običnom vrednošću, na primer `column = NULL`, ne pronalazi nedostajuće
vrednosti. Koristi `IS NULL` ili `IS NOT NULL`; detaljno je obrađeno u
[sledećoj lekciji](./07_identifying_null_values.md).

## Veza sa SQLAlchemy 2.0

`where()` prima izraze koji se kombinuju sa `and_()` / `or_()` ili operatorima
`&` / `|`. Pri korišćenju operatora u Python-u obavezno stavi zagrade oko
pojedinačnih poređenja:

```python
statement = select(Album).where(Album.artist_id == 1)
```

Za tekstualni obrazac SQLAlchemy ima `.like()` i `.ilike()`. `.ilike()` može
proizvesti drugačiji SQL u različitim dijalektima; proveri generisani SQL ako
prenosivost ima značaj. Pokreni upareni primer
[`06_where.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/06_where.py).
