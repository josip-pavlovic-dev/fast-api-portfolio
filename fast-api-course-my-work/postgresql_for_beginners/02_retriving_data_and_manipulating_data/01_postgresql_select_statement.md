# 01 — `SELECT`: čitanje podataka u PostgreSQL-u

## Cilj lekcije

`SELECT` čita redove iz tabele ili izračunava izraze. Ova lekcija postavlja
osnovni oblik upita koji ćeš kasnije proširivati filtriranjem, sortiranjem i
ograničavanjem rezultata. Za SQLite polaznu tačku pogledaj
[odgovarajuću lekciju](../../sqlite_for_beginners/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md).

## Osnovni oblik

```text
SELECT izraz_ili_kolone
FROM izvor_redova
WHERE uslov
ORDER BY kriterijum
LIMIT broj_redova;
```

`FROM`, `WHERE`, `ORDER BY` i `LIMIT` su opcioni kada ih upit ne zahteva. Redosled
pisanja je propisan: prvo izabereš šta vraća `SELECT`, zatim navedeš izvor,
uslove, sortiranje i ograničenje. Zagrade u šematskom prikazu nisu deo SQL-a.

Upit može da izračuna izraz i bez tabele:

```sql
SELECT
    7 + 7 AS zbir,
    5 / 2 AS celobrojno_deljenje,
    5.0 / 2 AS decimalno_deljenje,
    5 > 2 AS uslov;
```

PostgreSQL rezultat Boolean izraza čuva kao `boolean`; `psql` ga prikazuje kao
`t` ili `f`. SQLite često prikazuje odgovarajuće vrednosti kao `1` ili `0`.
Rezultat `5 / 2` je `2`, jer su oba operanda celobrojna; `5.0 / 2` je `2.5`.

Upit nad Chinook podacima:

```sql
SELECT title
FROM albums
ORDER BY album_id
LIMIT 3;
```

Ovaj upit čita naslove prva tri albuma prema `album_id`. Bez `ORDER BY` baza ne
obećava redosled redova. `LIMIT` ograničava broj vraćenih redova, ali sam po
sebi ne određuje koji će redovi biti izabrani.

## `SELECT` ne menja tabelu

`SELECT` pravi rezultat za prikaz ili dalju obradu; ne dodaje, menja niti briše
redove. Za promene se koriste druge naredbe, kao što su `INSERT`, `UPDATE` i
`DELETE`, koje nisu deo ove oblasti.

Tačka-zarez `;` završava SQL naredbu u skripti i uobičajeno je koristi i `psql`.
Komande poput `\dt` i `\q` pripadaju `psql` alatu, nisu SQL naredbe.

## Šta treba zapamtiti

- U svakom upitu odredi koje kolone ili izraze želiš u rezultatu.
- Kada čitaš tabelu, navedi je u `FROM`.
- Koristi `ORDER BY` kada je redosled rezultata važan.
- Koristi `LIMIT` uz sortiranje ako želiš predvidljiv izbor prvih redova.
- PostgreSQL i SQLite dele osnovnu sintaksu `SELECT`, ali se mogu razlikovati
  tipovi izraza i prikaz rezultata.

## Veza sa SQLAlchemy 2.0

SQLAlchemy izražava čitanje kroz `select()`. Python izrazi poput `5 / 2` mogu
se izračunati pre nego što SQLAlchemy pošalje upit, zato za vežbanje SQL
aritmetike koristi SQLAlchemy izraze ili `literal_column()` pažljivo.

```python
from sqlalchemy import select

statement = select(Album.title).order_by(Album.album_id).limit(3)
titles = session.scalars(statement).all()
```

`select()` je Python API; PostgreSQL SQL dijalekt ga prevede u SQL koji server
razume. Pokreni upareni primer
[`01_select.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py).
