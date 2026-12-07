# 03 — Čitanje određenih kolona iz tabele

## Navedi kolone koje su ti potrebne

Imena kolona razdvoji zarezima u `SELECT` listi:

```sql
SELECT album_id, title
FROM albums
ORDER BY album_id
LIMIT 5;
```

Rezultat sadrži samo identifikator albuma i naslov. Izvor je i dalje tabela
`albums`; izbor kolona ne menja njene podatke.

Kolone iz iste tabele mogu se koristiti u izrazima:

```sql
SELECT
    invoice_id,
    unit_price,
    quantity,
    unit_price * quantity AS line_total
FROM invoice_items
ORDER BY invoice_id, track_id
LIMIT 5;
```

`line_total` je vrednost izračunata za svaki rezultatni red. Nije nova kolona
sačuvana u tabeli. Njena vrednost koristi `numeric` aritmetiku, jer
`unit_price` ima tip `numeric(10,2)`.

## Zašto je eksplicitan izbor koristan?

- Rezultat je uži i lakše čitljiv.
- Upit dokumentuje koje podatke koristi.
- Manje je verovatno da će promena šeme promeniti izlaz aplikacije.
- Lakše je porediti rezultat sa očekivanim redovima.

U PostgreSQL Chinook šemi kolone su malim slovima i koriste donju crtu:
`invoice_id`, `unit_price`, `artist_id`. Ovo su stvarna imena u ovoj bazi,
ne aliasi.

Izbegavaj zarez na kraju poslednje kolone:

```sql
-- Ispravno
SELECT album_id, title
FROM albums;
```

Izraz sa aliasom je takođe jedna stavka u `SELECT` listi. Detalji o imenovanju
rezultatnih kolona obrađeni su u
[lekciji o aliasima](./09_postgresql_aliases.md).

## Vežba

1. Prikaži `track_id`, `name` i `unit_price` iz `tracks`.
2. Dodaj sortiranje po `unit_price`, pa po `track_id`.
3. U `invoice_items` izračunaj cenu stavke množenjem cene i količine.
4. Objasni zašto izračunati `line_total` sam po sebi ne menja tabelu.

## Veza sa SQLAlchemy 2.0

Izbor pojedinačnih ORM atributa pravi rezultate sa tim kolonama, a ne pune
objekte:

```python
statement = select(Album.album_id, Album.title)
rows = session.execute(statement).all()
```

Za jedan skalarni atribut možeš koristiti `session.scalars()`. Oblik Python
rezultata zavisi od toga da li biraš ORM model, jednu kolonu ili više kolona;
SQLAlchemy ga zatim prevede prema PostgreSQL dijalektu. Pokreni upareni primer
[`03_selected_columns.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/03_selected_columns.py).
