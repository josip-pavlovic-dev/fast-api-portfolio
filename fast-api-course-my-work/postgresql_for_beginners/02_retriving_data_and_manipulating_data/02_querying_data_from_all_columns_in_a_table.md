# 02 — Čitanje svih kolona iz tabele

## `SELECT *`

Zvezdica `*` traži sve kolone iz navedenog izvora:

```sql
SELECT *
FROM albums;
```

`albums` sadrži `album_id`, `title` i `artist_id`, pa rezultat ima te tri
kolone. Rezultati se prikazuju kao redovi, ali bez `ORDER BY` njihov redosled
nije zagarantovan.

Možeš da kvalifikuješ zvezdicu imenom tabele:

```sql
SELECT albums.*
FROM albums;
```

To je korisno kad upit čita više tabela i želiš sve kolone samo iz jednog izvora.
Za pregled šeme u `psql` koristi `\d albums`; to je meta-komanda klijenta, a ne
SQL upit.

## Kada je `*` koristan, a kada nije

`SELECT *` je zgodan za početno istraživanje nepoznate tabele i kratke ručne
provere. U aplikacionom kodu često je bolje navesti potrebne kolone:

- upit jasno pokazuje koje podatke koristi;
- rezultat je manji ako ne trebaju sve kolone;
- dodavanje nove kolone u tabelu neočekivano ne menja oblik rezultata;
- čitaocu je lakše da prepozna zavisnosti koda.

Ograniči prikaz u ručnoj proveri:

```sql
SELECT *
FROM albums
ORDER BY album_id
LIMIT 5;
```

`LIMIT` ne garantuje da dobijaš „prve“ redove, osim ako `ORDER BY` definiše
redosled. Kod tabela sa mnogo kolona ili redova, `*` može napraviti nepotrebno
širok ili dug rezultat.

## PostgreSQL i SQLite

Ideja `SELECT *` je ista u oba sistema. U PostgreSQL-u se kolone vraćaju po
redosledu kojim su definisane u tabeli. Aplikacija ipak ne bi trebalo da zavisi
od tog implicitnog redosleda: navedi imena kolona i u SQLAlchemy pozivima.

Pošto PostgreSQL baza u ovom kursu koristi `snake_case`, upit piše
`SELECT * FROM albums`, a kolone se zovu `album_id`, `title` i `artist_id`.

## Vežba

1. Pokreni `SELECT * FROM albums LIMIT 5;`.
2. Ponovi ga sa `ORDER BY album_id LIMIT 5`.
3. Opisom `\d albums` proveri broj i tipove kolona.
4. Uporedi sa `SELECT albums.* FROM albums`.

## Veza sa SQLAlchemy 2.0

`select(Album)` bira mapirani ORM objekat sa njegovim kolonama; ne znači da
treba u svakom Python upitu ispisati sve kolone. Ako je potreban uži rezultat,
izaberi samo atribute koji su potrebni:

```python
statement = select(Album)
albums = session.scalars(statement).all()
```

SQLAlchemy vraća ORM objekte `Album`, dok tekstualni SQL `SELECT *` vraća
rezultatske redove. Pokreni upareni primer
[`02_all_columns.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/02_all_columns.py).
