# SQLAlchemy 2.0 vežbe sa Brightwater bazom

Ovaj paket po uzoru na [sqlalchemy_chinook](../sqlalchemy_chinook/README.md) mapira postojeću Brightwater bazu za SQLAlchemy vežbe. Ne sadrži FastAPI rute, Pydantic šeme ni autentifikaciju.

```text
sqlalchemy_brightwater/
├── __init__.py
├── models.py
├── db/
│   ├── __init__.py
│   ├── base.py
│   ├── database.py
│   └── session.py
├── tests/
│   ├── __init__.py
│   └── test_models.py
└── README.md
```

`Base` je deklarativna baza; `models.py` sadrži svih osam tabela i njihove ORM veze. `database.py` definiše `engine` i `SessionLocal`, a `session.py` generator `get_db()` za upravljanje sesijom, bez zavisnosti od FastAPI-ja. `tests/` proverava šemu, relacije i bezbednost povezivanja.

## Bezbednost i početna šema

Podrazumevani `engine` koristi **isključivo** `playground/databases/brightwater_practice.db` u read-only režimu (`mode=ro`). Putanja se određuje prema lokaciji paketa, ne trenutnom direktorijumu. Ako baza ne postoji, povezivanje prijavljuje grešku umesto da kreira praznu bazu; pogledaj [uputstvo za radne baze](../playground/databases/README.md). `mode=ro` štiti glavnu bazu te konekcije, a ne druge konekcije, programe ili naknadno priključene baze.

Import modela ne kreira tabele i ne menja bazu. Nemoj koristiti `Base.metadata.create_all()` da uskladiš postojeću bazu sa modelima: to nije migracija. Za vežbe upisa koristi zasebnu namensku probnu bazu ili memorijsku bazu uz odgovarajući dogovor; original u `07_course_updates_intro/SQLite_course_lesson_files/brightwater.db` ostaje referentni fajl.

Modeli opisuju **početnu** šemu dostavljene baze: kasnije migracije kursa mogu je promeniti i tada će biti potrebno posebno uskladiti modele i šemu.

## Kako su mapirane tabele

| Model | Tabela i primeri veza |
| --- | --- |
| `Store` | `stores`; `employees`, `orders` |
| `Employee` | `employees`; opcioni `store`, `manager` i lista `reports` |
| `Category` | `categories`; opcioni `parent`, `children` i `products` |
| `Supplier` | `suppliers`; `products` |
| `Product` | `products`; obavezna `category`, opcioni `supplier`, `order_items` |
| `Customer` | `customers`; `orders` |
| `Order` | `orders`; opcioni `customer` i `store`, lista `items` |
| `OrderItem` | `order_items`; `order`, `product`; složeni ključ `(order_id, line_no)` |

`relationship()` olakšava pristup povezanim objektima, ali nije zamena za strane ključeve i njihovu proveru u bazi. Naknadni pristup vezi može pokrenuti dodatni upit, zato ga radi dok je sesija otvorena.

Datumi kao `opened_on` i `order_date` su u izvornoj šemi `TEXT` i modelirani su kao `str`, ne kao Python `date`. `attributes` je JSON tekst, mapiran kao `str | None`, ne automatski kao Python rečnik. Cene i `discount` u šemi su `REAL` i mapirani su kao `float`: binarni pokretni zarez ne garantuje tačne decimalne novčane proračune.

Izvorne jednostavne `INTEGER PRIMARY KEY` kolone u SQLite metapodacima nemaju posebno iskazan `NOT NULL`, pa modeli imaju eksplicitno `nullable=True` radi odgovaranja šemi. To **ne znači** da će ključ pohranjenog reda ostati `NULL`: u ovim rowid tabelama `INTEGER PRIMARY KEY` je alias za `rowid`, a SQLite može dodeliti ID ako se ne navede. Komponente složenog ključa stavki imaju eksplicitni `NOT NULL`.

## Prva ORM vežba

Iz korena repozitorijuma, u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U otvorenom Python promptu:

```python
from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Store

with SessionLocal() as session:
    statement = select(Store.store_name, Store.city, Store.state).order_by(Store.store_name)
    for store_name, city, state in session.execute(statement):
        print(store_name, city, state)
```

Rezultat je šest prodavnica početne baze, kao u [četvrtoj lekciji](../07_course_updates_intro/04_open_the_brightwater_database.md). Sesija je otvorena samo za vreme `with` bloka. Za izlazak iz Python prompta unesi `exit()`.

## Provera

Iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -m pytest -q \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/tests/test_models.py
```

Testovi čitaju šemu referentne baze read-only; upise i provere ograničenja pristupa rade u memorijskoj ili pytest privremenoj bazi, ne nad Brightwater ili Chinook bazama.
