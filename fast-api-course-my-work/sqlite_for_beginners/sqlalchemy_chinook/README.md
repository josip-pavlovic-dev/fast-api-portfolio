# SQLAlchemy 2.0 vežbe sa Chinook bazom

Ovaj paket povezuje SQL lekcije iz SQLite kursa sa SQLAlchemy ORM-om. Po uzoru na `TodoApp`, modeli su u `models.py`, a deklarativna baza, konekcija i sesije nalaze se u `db/`. Ovde nema FastAPI ruta, Pydantic šema, autentifikacije ni konfiguracije za njih.

## Struktura

```text
sqlalchemy_chinook/
├── __init__.py
├── models.py
├── db/
│   ├── __init__.py
│   ├── base.py
│   ├── database.py
│   └── session.py
├── tests/
│   └── test_models.py
└── README.md
```

- `db/base.py` definiše `Base`, zajedničku deklarativnu bazu ORM modela.
- `models.py` mapira 11 postojećih Chinook tabela, njihove kolone, ključeve, indekse i ORM relacije.
- `db/database.py` definiše `engine` i fabriku sesija `SessionLocal`. Podrazumevano otvara `playground/databases/chinook_practice.db` u **read-only** režimu.
- `db/session.py` sadrži generator `get_db()` koji otvara i zatvara sesiju, bez zavisnosti od FastAPI-ja. Za samostalne Python vežbe najjednostavniji je `with SessionLocal() as session:`.
- `tests/test_models.py` proverava modele u odnosu na izvornu šemu i izvršava izolovane ORM i read-only provere.

## Važno: modeli nisu stvaranje baza

Modeli opisuju **postojeće** tabele; sam import modela ne kreira tabele, ne puni bazu i ne menja podatke. Ne pokreći `Base.metadata.create_all()` nad referentnim Chinook fajlom ili postojećom radnom kopijom da bi ih „uskladio“: to nije migracija i ne dopunjava početne podatke. Glavna baza u `chinook/chinook.db` ostaje referentna.

`engine` u ovom paketu otvara samo radnu kopiju i koristi SQLite URI opciju `mode=ro`: upis u tu bazu biće odbijen, a pogrešna ili nepostojeća putanja neće napraviti novu praznu bazu. Putanja se računa na osnovu lokacije paketa, ne trenutnog direktorijuma. Ako radna kopija ne postoji, napravi je prema [uputstvu za playground](../playground/README.md), bez prepisivanja postojeće kopije.

Za vežbe koje namerno menjaju podatke ili šemu koristi posebnu probnu bazu ili `:memory:` konekciju, uz proveru putanje i sadržaja pre upisa. `mode=ro` štiti glavnu bazu te konekcije; ne sprečava Python kod ili druge konekcije da menjaju druge fajlove, niti automatski štiti zasebno priključene baze.

## Kako su modeli povezani sa Chinook šemom

Nazivi Python atributa su u `snake_case`, a stvarni nazivi kolona zadržani su onako kako postoje u Chinook bazi. Na primer:

```python
album_id: Mapped[int] = mapped_column("AlbumId", Integer, primary_key=True)
```

U Python upitu pišeš `Album.album_id`, a SQLAlchemy ga prevodi u kolonu `albums.AlbumId`. Tip unutar `Mapped[...]` opisuje Python atribut; `mapped_column(...)` opisuje SQL kolonu. `str | None` ili `int | None` znači da vrednost u odgovarajućoj opcionoj koloni može biti `NULL`.

| Modeli | Primer ORM veze |
| --- | --- |
| `Artist`, `Album` | `album.artist`, `artist.albums` |
| `Album`, `Track` | `track.album`, `album.tracks` |
| `Genre`, `MediaType`, `Track` | `track.genre`, `track.media_type` |
| `Employee`, `Customer` | `employee.manager`, `employee.reports`, `customer.support_rep` |
| `Customer`, `Invoice`, `InvoiceItem` | `customer.invoices`, `invoice.items`, `item.track` |
| `Playlist`, `PlaylistTrack`, `Track` | `playlist.track_entries`, `entry.track` |

`playlist_track` je poveznički model `PlaylistTrack` sa složenim primarnim ključem `(PlaylistId, TrackId)`; isti par ne sme da se ponovi. Atributi `relationship()` olakšavaju kretanje između objekata, ali nisu zamena za strane ključeve u bazi. SQLAlchemy po potrebi može izvršiti dodatni upit kada pristupiš relaciji, zato joj pristupaj dok je sesija otvorena.

Iznosi su mapirani na `Decimal` preko `Numeric(10, 2)`, a datumi na `datetime` preko `DateTime`. To ne pretvara SQLite `NUMERIC` u namenski fiksno-decimalni storage tip niti dodaje vremensku zonu postojećim datumima; preciznost i format podataka i dalje zavise od SQLite-a i stvarnih vrednosti.

## Pokretanje prve vežbe

Iz **korena repozitorijuma**, u Bash-u, pokreni Python iz projektnog `.venv` okruženja. `PYTHONPATH` za ovu komandu dodaje folder kursa, tako da paket `sqlalchemy_chinook` može da se uveze:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U otvorenom Python promptu:

```python
from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track

with SessionLocal() as session:
    statement = select(Track.name, Track.composer).order_by(Track.track_id).limit(5)
    for name, composer in session.execute(statement):
        print(name, composer)
```

Ovo čita postojeću radnu kopiju i slično je SQL upitu:

```sql
SELECT Name, Composer
FROM tracks
ORDER BY TrackId
LIMIT 5;
```

Za prikaz naziva albuma uz numeru — primer koji se nadovezuje na pitanje iz Dana 11 — u Python promptu možeš pokrenuti:

```python
from sqlalchemy_chinook.models import Album

with SessionLocal() as session:
    statement = (
        select(Track.name, Album.title)
        .outerjoin(Album, Track.album_id == Album.album_id)
        .order_by(Track.track_id)
        .limit(5)
    )
    for name, album_title in session.execute(statement):
        print(name, album_title)
```

`outerjoin` ovde pravi `LEFT OUTER JOIN`: ako numera nema album, ona ostaje u rezultatu, a naslov je `None`. To je primer za kasniju oblast o spajanju; ne moraš ga učiti pre nego što završiš oblast 02. Za izlazak iz Pythona unesi `exit()`.

## Provera

Iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -m pytest -q \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/tests/test_models.py
```

Testovi čitaju šemu referentne baze read-only. Primere upisa izvode samo u zasebnoj memorijskoj ili privremenoj test bazi, ne u Chinook bazama.
