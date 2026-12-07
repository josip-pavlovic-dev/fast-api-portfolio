# 04 — Sortiranje rezultata pomoću `ORDER BY`

## Redosled nije podrazumevan

Relacione tabele predstavljaju skupove redova; bez `ORDER BY` ne postoji
obećan redosled rezultata. Ako redosled treba da bude predvidljiv, navedi
sortirne kolone:

```sql
SELECT album_id, title
FROM albums
ORDER BY title;
```

Podrazumevani smer je `ASC` (rastuće). `DESC` traži opadajući redosled:

```sql
SELECT album_id, title
FROM albums
ORDER BY title DESC, album_id ASC;
```

Možeš sortirati po više kriterijuma. U ovom primeru naslovi idu opadajuće, a
jednaki naslovi razrešavaju se po rastućem `album_id`.

## Stabilan rezultat uz `LIMIT`

Ako više redova deli istu vrednost u sortirnoj koloni, dodaj jedinstvenu
tie-breaker kolonu, obično primarni ključ:

```sql
SELECT album_id, title
FROM albums
ORDER BY title, album_id
LIMIT 10;
```

Tako je izbor deset redova ponovljiv za isti skup podataka. Sam `LIMIT 10`
ne znači „uzmi deset najranijih“.

## `NULL` vrednosti i PostgreSQL

U PostgreSQL-u su podrazumevane pozicije `NULL` vrednosti:

- `ASC`: `NULL` vrednosti dolaze posle poznatih vrednosti (`NULLS LAST`);
- `DESC`: `NULL` vrednosti dolaze pre poznatih vrednosti (`NULLS FIRST`).

Možeš traženi položaj da navedeš eksplicitno:

```sql
SELECT track_id, composer
FROM tracks
ORDER BY composer ASC NULLS FIRST, track_id
LIMIT 10;
```

SQLite podrazumevano stavlja `NULL` pre običnih vrednosti pri `ASC` i posle njih
pri `DESC`, što je suprotno PostgreSQL-u. Ako prenosiš upit, proveri da li ti je
važan položaj nedostajućih vrednosti.

## Sortiranje teksta

Poređenje i sortiranje teksta zavise od kolacije baze ili izraza. Ne pretpostavi
da različita okruženja imaju identičan alfabetni redosled ili tretman velikih i
malih slova. Za stabilan redosled pri strančenju koristi dodatni jedinstveni
ključ.

## Veza sa SQLAlchemy 2.0

Koristi `.order_by()` i dodaj sve kriterijume koji su potrebni za predvidljiv
redosled:

```python
statement = select(Album).order_by(Album.title.asc(), Album.album_id.asc()).limit(10)
```

SQLAlchemy podržava i `Album.title.asc().nulls_first()` /
`Album.title.asc().nulls_last()`. SQLAlchemy prikazuje isti API, a PostgreSQL
dijalekt emituje PostgreSQL sintaksu.
Pokreni upareni primer
[`04_order_by.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/04_order_by.py).
