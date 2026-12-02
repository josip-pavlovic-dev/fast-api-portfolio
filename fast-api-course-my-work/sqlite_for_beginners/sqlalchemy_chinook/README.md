# SQLAlchemy 2.0 vežbe sa Chinook bazom

Ovaj paket povezuje `SQL` lekcije iz `SQLite` kursa sa `SQLAlchemy ORM`-om. Po uzoru na `TodoApp`, modeli su u `models.py`, a deklarativna baza, konekcija i sesije nalaze se u `db/`. Ovde nema FastAPI ruta, Pydantic šema, autentifikacije ni konfiguracije za njih.

---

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
├── playground/
│   ├── 02_retriving_data_and_manipulating_data/
│   │   ├── 01_select.py
│   │   ├── ...
│   │   └── 09_aliases.py
│   ├── 04_some_sqlite_operators/
│   │   ├── 01_between.py
│   │   ├── ...
│   │   └── 05_limit.py
│   ├── 05_table_joins/
│   │   ├── 01_left_join.py
│   │   ├── ...
│   │   └── 04_self_join.py
│   └── 06_sqlite_aggregate_functions/
│       ├── 01_introduction_to_sqlite_aggregate_functions.py
│       ├── ...
│       └── 09_sqlite_having_clause.py
├── tests/
│   └── test_models.py
└── README.md
```

- `db/base.py` definiše `Base`, zajedničku deklarativnu bazu ORM modela.
- `models.py` mapira 11 postojećih Chinook tabela, njihove kolone, ključeve, indekse i ORM relacije.
- `db/database.py` definiše `engine` i fabriku sesija `SessionLocal`. Podrazumevano otvara `playground/databases/chinook_practice.db` u **read-only** režimu.

- `db/session.py` sadrži generator `get_db()` koji otvara i zatvara sesiju, bez zavisnosti od FastAPI-ja. Za samostalne Python vežbe najjednostavniji je `with SessionLocal() as session:`.

- `playground/02_retriving_data_and_manipulating_data/` sadrži po jedan izvršiv, read-only SQLAlchemy primer za svaku od devet lekcija oblasti 02. Svaki je uparen sa SQL rešenjem u `playground/sql/02_retriving_data_and_manipulating_data/` i povezan iz teorijskog fajla.

- `playground/04_some_sqlite_operators/` sadrži pet izvršivih, read-only primera za operatore iz oblasti 04; svaka lekcija povezuje svoj SQL i Python primer.

- `playground/05_table_joins/` sadrži četiri izvršiva, read-only primera za join lekcije oblasti 05: `LEFT`, `INNER`, `CROSS` i `SELF JOIN`.

- `playground/06_sqlite_aggregate_functions/` sadrži devet izvršivih, read-only primera za agregatne funkcije, `GROUP BY` i `HAVING`; svaka lekcija povezuje odgovarajući SQL primer.

- `tests/test_models.py` proverava modele u odnosu na izvornu šemu i izvršava izolovane ORM i read-only provere.

---

## Važno: modeli nisu stvaranje baza

Modeli opisuju **postojeće** tabele; sam import modela ne kreira tabele, ne puni bazu i ne menja podatke. Ne pokreći `Base.metadata.create_all()` nad referentnim Chinook fajlom ili postojećom radnom kopijom da bi ih „uskladio“: to nije migracija i ne dopunjava početne podatke. Glavna baza u `chinook/chinook.db` ostaje referentna.

`engine` u ovom paketu otvara samo radnu kopiju i koristi SQLite URI opciju `mode=ro`: upis u tu bazu biće odbijen, a pogrešna ili nepostojeća putanja neće napraviti novu praznu bazu. Putanja se računa na osnovu lokacije paketa, ne trenutnog direktorijuma. Ako radna kopija ne postoji, napravi je prema [uputstvu za playground](../playground/README.md), bez prepisivanja postojeće kopije.

Za vežbe koje namerno menjaju podatke ili šemu koristi posebnu probnu bazu ili `:memory:` konekciju, uz proveru putanje i sadržaja pre upisa. `mode=ro` štiti glavnu bazu te konekcije; ne sprečava Python kod ili druge konekcije da menjaju druge fajlove, niti automatski štiti zasebno priključene baze.

---

### Kako su podeljeni SQL i SQLAlchemy playground

| Šta koristiš                                 | Baza i svrha                                                                     | Da li menja trajnu bazu?                                        |
| -------------------------------------------- | -------------------------------------------------------------------------------- | --------------------------------------------------------------- |
| `playground/sql/` oblasti 02                 | SQL upiti nad postojećom `chinook_practice.db`, otvorenom sa `sqlite3 -readonly` | Ne; lekcija 08 koristi zasebne SQLite `TEMP` tabele u konekciji |
| `sqlalchemy_chinook/playground/` oblasti 02  | Python upiti nad istom kopijom putem `SessionLocal`, čiji je `engine` read-only  | Ne; primeri samo čitaju                                         |
| Oblast 03: kreiranje tabela, unos i brisanje | Nova `:memory:` baza za svaku izolovanu vežbu                                    | Ne; probni podaci su u memoriji                                 |
| SQL i SQLAlchemy vežbe oblasti 04            | Chinook radna kopija, read-only                                                  | Ne; upiti i izrazi samo čitaju                                  |
| SQL i SQLAlchemy vežbe oblasti 05            | Chinook radna kopija, read-only                                                  | Ne; upiti samo čitaju                                           |
| SQL i SQLAlchemy vežbe oblasti 06            | Chinook radna kopija, read-only                                                  | Ne; upiti i CTE izrazi samo čitaju                              |

`Base`, ORM modeli, `engine` i `SessionLocal` ne predstavljaju isto:

- `Base` i `models.py` opisuju tabele i njihove Python atribute; sam import **ne kreira** bazu ni tabele.
- `engine` iz `sqlalchemy_chinook.db.database` povezuje se sa **postojećom radnom kopijom**, read-only.
- `SessionLocal()` otvara sesiju koja koristi taj `engine`; `select()` i `session.execute()` čitaju postojeće redove.
- `Base.metadata.create_all(engine)` je eksplicitna DDL operacija koja pokušava da kreira nedostajuće tabele, ali ne popunjava početne podatke i ne migrira već postojeće tabele. Zato je **ne pozivaj nad Chinook referentnom ili radnom bazom**.

- `Read-only konekcija` odbija upis. Zbog toga, ako tabele već postoje, `create_all()` može samo preskočiti njihovo kreiranje, što nije potvrda da su šeme usklađene.

Kada se u **oblasti 03** vežba kreiranje šeme, napravi zaseban `engine` i zasebne modele za privremeni primer, kao u [lekciji o ograničenjima](../03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md). Na primer:

```python
from sqlalchemy import create_engine, select
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column


class PracticeBase(DeclarativeBase):
    pass


class PracticeUser(PracticeBase):
    __tablename__ = "practice_users"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str]


memory_engine = create_engine("sqlite:///:memory:")
PracticeBase.metadata.create_all(memory_engine)

with Session(memory_engine) as session:
    session.add(PracticeUser(name="Ana"))
    session.commit()
    print(session.scalars(select(PracticeUser.name)).all())

memory_engine.dispose()
```

Ovaj primer pravi **samo probnu tabelu u memoriji**, ne Chinook tabele. Podaci nisu trajni i nestaju kada se zatvore sve konekcije ka toj memorijskoj bazi; ne koristi `memory_engine` iz primera kao zamenu za Chinook `SessionLocal`. Pravila o ograničenjima i uključivanju stranih ključeva u SQLite-u obrađena su posebno u lekciji 03/01.

---

## Kako su modeli povezani sa Chinook šemom

Nazivi Python atributa su u `snake_case`, a stvarni nazivi kolona zadržani su onako kako postoje u Chinook bazi. Na primer:

```python
album_id: Mapped[int] = mapped_column("AlbumId", Integer, primary_key=True)
```

U Python upitu pišeš `Album.album_id`, a SQLAlchemy ga prevodi u kolonu `albums.AlbumId`. Tip unutar `Mapped[...]` opisuje Python atribut; `mapped_column(...)` opisuje SQL kolonu. `str | None` ili `int | None` znači da vrednost u odgovarajućoj opcionoj koloni može biti `NULL`.

| Modeli                               | Primer ORM veze                                                |
| ------------------------------------ | -------------------------------------------------------------- |
| `Artist`, `Album`                    | `album.artist`, `artist.albums`                                |
| `Album`, `Track`                     | `track.album`, `album.tracks`                                  |
| `Genre`, `MediaType`, `Track`        | `track.genre`, `track.media_type`                              |
| `Employee`, `Customer`               | `employee.manager`, `employee.reports`, `customer.support_rep` |
| `Customer`, `Invoice`, `InvoiceItem` | `customer.invoices`, `invoice.items`, `item.track`             |
| `Playlist`, `PlaylistTrack`, `Track` | `playlist.track_entries`, `entry.track`                        |

`playlist_track` je poveznički model `PlaylistTrack` sa složenim primarnim ključem `(PlaylistId, TrackId)`; isti par ne sme da se ponovi.

Atributi `relationship()` olakšavaju kretanje između objekata, ali nisu zamena za strane ključeve u bazi. SQLAlchemy po potrebi može izvršiti dodatni upit kada pristupiš relaciji, zato joj pristupaj dok je sesija otvorena.

Iznosi su mapirani na `Decimal` preko `Numeric(10, 2)`, a datumi na `datetime` preko `DateTime`. To ne pretvara SQLite `NUMERIC` u namenski fiksno-decimalni storage tip niti dodaje vremensku zonu postojećim datumima; **preciznost i format podataka i dalje zavise od SQLite-a i stvarnih vrednosti.**

---

## Pokretanje prve vežbe

Iz **korena repozitorijuma**, u Bash-u, pokreni Python iz projektnog `.venv` okruženja. `PYTHONPATH` za ovu komandu dodaje folder kursa, tako da paket `sqlalchemy_chinook` može da se uveze. Pokretanje `.py` fajla direktno bez `PYTHONPATH` neće pronaći paket, jer je on ugnježden u folderu kursa. VS Code podešavanje `python.analysis.extraPaths` rešava samo Pylance analizu; ono ne menja `sys.path` pri izvršavanju.

```bash
source .venv/bin/activate
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners python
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

---

## Oblast 02 — uparene SQL i ORM vežbe

Svaki teorijski fajl oblasti 02 sadrži SQLAlchemy zadatak i linkove ka SQL Playground skripti i izvršivom Python primeru. U tabeli su direktni ulazi u svih devet ORM rešenja:

| Lekcija | ORM primer                                                                                            | Tema                                                      |
| ------- | ----------------------------------------------------------------------------------------------------- | --------------------------------------------------------- |
| 01      | [01_select.py](./playground/02_retriving_data_and_manipulating_data/01_select.py)                     | `select()`, izrazi bez tabele, ORM objekti                |
| 02      | [02_all_columns.py](./playground/02_retriving_data_and_manipulating_data/02_all_columns.py)           | ceo ORM objekat naspram izabranih kolona                  |
| 03      | [03_selected_columns.py](./playground/02_retriving_data_and_manipulating_data/03_selected_columns.py) | izbor i redosled atributa                                 |
| 04      | [04_order_by.py](./playground/02_retriving_data_and_manipulating_data/04_order_by.py)                 | stabilno sortiranje i položaj `NULL`                      |
| 05      | [05_distinct.py](./playground/02_retriving_data_and_manipulating_data/05_distinct.py)                 | jedinstvene vrednosti, parovi i `NOCASE`                  |
| 06      | [06_where.py](./playground/02_retriving_data_and_manipulating_data/06_where.py)                       | filteri, grupisanje `OR`/`AND` i `LIKE`                   |
| 07      | [07_null_values.py](./playground/02_retriving_data_and_manipulating_data/07_null_values.py)           | `None`, `IS NULL`, `COUNT`                                |
| 08      | [08_data_types.py](./playground/02_retriving_data_and_manipulating_data/08_data_types.py)             | SQLAlchemy `Numeric`, Python `Decimal`, SQLite `typeof()` |
| 09      | [09_aliases.py](./playground/02_retriving_data_and_manipulating_data/09_aliases.py)                   | `aliased()` i `.label()`                                  |

Iz korena repozitorijuma pokreni pojedinačni primer ovako:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py
```

Skripte koriste `SessionLocal`, čija SQLite adresa ima `mode=ro`; ne kreiraju tabele i ne menjaju bazu. Primer za lekciju 08 poredi Python/SQLAlchemy prikaz sa SQLite klasom skladištenja. Ne može zameniti SQL vežbe sa `TEMP` tabelama i `STRICT`, koje ostaju u odgovarajućem `.sql` fajlu.

U primeru 05, `Customer.city.collate("NOCASE")` je metod na izrazu i ne zahteva `from sqlalchemy.sql import collate`. Alternativni funkcijski oblik `collate(Customer.city, "NOCASE")` uz odgovarajući import daje isti SQL.

---

## Oblast 04 — operatori

| Lekcija   | SQLAlchemy primer                                                    | Šta proverava                             |
| --------- | -------------------------------------------------------------------- | ----------------------------------------- |
| `BETWEEN` | [01_between.py](./playground/04_some_sqlite_operators/01_between.py) | uključive granice i `NULL` granicu        |
| `IN`      | [02_in.py](./playground/04_some_sqlite_operators/02_in.py)           | listu, podupit, `NOT IN` i praznu listu   |
| `LIKE`    | [03_like.py](./playground/04_some_sqlite_operators/03_like.py)       | obrasce, doslovne džokere i ASCII/Unicode |
| `GLOB`    | [04_glob.py](./playground/04_some_sqlite_operators/04_glob.py)       | SQLite `GLOB` i džokere                   |
| `LIMIT`   | [05_limit.py](./playground/04_some_sqlite_operators/05_limit.py)     | stabilno straničenje i `COUNT`            |

Iz korena repozitorijuma, na primer:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/04_some_sqlite_operators/01_between.py
```

Zameni ime fajla za sledeću lekciju. Primeri koriste postojeći read-only `SessionLocal`, ne kreiraju tabele i ne pozivaju `create_all()`. Python ispisuje `None` za SQL `NULL`; logički rezultati mogu biti prikazani kao `True`/`False` ili SQLite vrednosti `1`/`0`, u zavisnosti od tipa izraza.

---

## Oblast 05 — spajanje tabela

| Lekcija      | SQLAlchemy primer                                                | Šta proverava                                          |
| ------------ | ---------------------------------------------------------------- | ------------------------------------------------------ |
| `LEFT JOIN`  | [01_left_join.py](./playground/05_table_joins/01_left_join.py)   | nepoklopljeni redovi, `COUNT` i filteri u `ON`/`WHERE` |
| `INNER JOIN` | [02_inner_join.py](./playground/05_table_joins/02_inner_join.py) | poklapanja, kardinalnost i broj redova                 |
| `CROSS JOIN` | [03_cross_join.py](./playground/05_table_joins/03_cross_join.py) | Dekartov proizvod i prazan skup                        |
| `SELF JOIN`  | [04_self_join.py](./playground/05_table_joins/04_self_join.py)   | dve ORM uloge pomoću `aliased()`                       |

Iz korena repozitorijuma, na primer:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/05_table_joins/01_left_join.py
```

Zameni ime fajla za drugu lekciju. Primeri koriste Chinook `SessionLocal` read-only; ne menjaj `engine` da bi ih pokrenuo i ne pozivaj `create_all()`. Izlaz prati odgovarajući SQL primer, uz `None` za SQL `NULL`.

---

## Oblast 06 — agregatne funkcije

| Lekcija          | SQLAlchemy primer                                                                                                                               | Šta proverava                                           |
| ---------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| Uvod             | [01_introduction_to_sqlite_aggregate_functions.py](./playground/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.py) | agregati, `NULL`, prazan skup i brojanje nakon `JOIN`-a |
| `AVG()`          | [02_sqlite_avg_function.py](./playground/06_sqlite_aggregate_functions/02_sqlite_avg_function.py)                                               | prosek po albumu, deljenje i `NULL`/tekst               |
| `COUNT()`        | [03_sqlite_count_function.py](./playground/06_sqlite_aggregate_functions/03_sqlite_count_function.py)                                           | broj redova, nenultih i različitih vrednosti            |
| `SUM()`          | [04_sqlite_sum_function.py](./playground/06_sqlite_aggregate_functions/04_sqlite_sum_function.py)                                               | zbir, `TOTAL()` i floating-point preciznost             |
| `MAX()`          | [05_sqlite_max_function.py](./playground/06_sqlite_aggregate_functions/05_sqlite_max_function.py)                                               | maksimum i svi redovi koji ga dele                      |
| `MIN()`          | [06_sqlite_min_function.py](./playground/06_sqlite_aggregate_functions/06_sqlite_min_function.py)                                               | minimum i svi redovi koji ga dele                       |
| `GROUP_CONCAT()` | [07_sqlite_group_concat_function.py](./playground/06_sqlite_aggregate_functions/07_sqlite_group_concat_function.py)                             | separator, `NULL`, prazan tekst i duplikati             |
| `GROUP BY`       | [08_sqlite_group_by_clause.py](./playground/06_sqlite_aggregate_functions/08_sqlite_group_by_clause.py)                                         | više agregata, `NULL` ključ i prazan ulaz               |
| `HAVING`         | [09_sqlite_having_clause.py](./playground/06_sqlite_aggregate_functions/09_sqlite_having_clause.py)                                             | filtriranje grupa i implicitna grupa                    |

Iz korena repozitorijuma pokreni pojedinačni primer ovako:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.py
```

Zameni ime fajla za drugu lekciju. Primeri koriste postojeći read-only `SessionLocal`, uključujući CTE-ove nad privremenim vrednostima; ne kreiraju tabele, ne menjaju bazu i ne pozivaju `create_all()`. `GROUP_CONCAT()` ne garantuje redosled stavki bez `ORDER BY` unutar agregata; ovi ORM primeri namerno ne obećavaju stabilan redosled u konkateniranom tekstu.

---

## Provera

Iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -m pytest -q \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/tests/test_models.py
```

Testovi čitaju šemu referentne baze read-only. Primere upisa izvode samo u zasebnoj memorijskoj ili privremenoj test bazi, ne u Chinook bazama.

---
