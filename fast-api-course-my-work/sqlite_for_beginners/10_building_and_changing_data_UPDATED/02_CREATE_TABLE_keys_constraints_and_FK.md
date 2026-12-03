# 02 - `CREATE TABLE`, ključevi, ograničenja i strani ključevi

## Cilj lekcije

Sam želi da pokrene prodaju poklon-kartica u Brightwater-u. Tabela mora da spreči duplu šifru kartice, negativan saldo i referencu na nepostojećeg kupca.

U ovoj lekciji iz poslovnih pravila praviš fizičku šemu:

- `card_id` jedinstveno identifikuje svaku karticu;
- `customer_id` mora da upućuje na postojećeg kupca;
- `code` mora postojati i mora biti jedinstven;
- `balance` ne sme biti negativan;
- `issued_on` se može popuniti današnjim datumom;
- isti koncepti moraju biti mapirani u SQLAlchemy 2.0 modelu;
- SQLite-specifična podešavanja moraju biti jasna pre prelaska na PostgreSQL.

Prethodna lekcija: [Tipovi podataka, afinitet i `STRICT` tabele](./01_data_types_type_affinity_and_STRICT_tables.md).

Sledeća lekcija: [03 - INSERT, UPDATE, DELETE i RETURNING](./03_INSERT_UPDATE_and_DELETE_with_RETURNING.md).

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK_transcript.txt) i kursnom [SQL primeru za ovu lekciju](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/25_create_table.sql).

---

## 1. Pre `CREATE TABLE`

Nemoj odmah početi da pišeš kolone. Najpre odgovori na pet pitanja:

1. Koji entitet opisuje jedan red?
2. Koja vrednost jedinstveno identifikuje taj red?
3. Koje vrednosti mora da ima svaki red?
4. Koje vrednosti moraju biti jedinstvene ili u dozvoljenom opsegu?
5. Na koju drugu tabelu red upućuje?

Za poklon-karticu:

| Pitanje               | Odgovor                             |
| --------------------- | ----------------------------------- |
| Entitet               | jedna poklon-kartica                |
| Jedinstveni identitet | `card_id`                           |
| Obavezne vrednosti    | kupac, kod, saldo i datum izdavanja |
| Jedinstvena vrednost  | `code`                              |
| Uslov                 | saldo mora biti `>= 0`              |
| Veza                  | kartica pripada kupcu               |

Jednostavni mentalni model je:

```text
Business pravilo
    -> ograničenje u bazi
    -> SQLAlchemy model
    -> Pydantic/FastAPI validacija
    -> test
```

Pydantic može dati korisnu poruku API klijentu. SQLAlchemy može poslati ispravan SQL. Ipak, nijedna od tih komponenti ne zastupa poslednju baznu zaštitu ako drugi program direktno upiše podatak u bazu.

---

### 1.1 Dva glavna sloja definicije

SQL ograničenje se može pisati uz kolonu ili na nivou cele tabele:

```sql
CREATE TABLE example (
    code TEXT NOT NULL UNIQUE
);
```

ili:

```sql
CREATE TABLE example (
    code TEXT NOT NULL,
    CONSTRAINT uq_example_code UNIQUE (code)
);
```

Prvi oblik je kraći. Drugi oblik daje ograničenju ime i čini složena pravila jasnijim.

| Nivo   | Primer                               | Kada ga koristiš                    |
| ------ | ------------------------------------ | ----------------------------------- |
| Kolona | `TEXT NOT NULL UNIQUE`               | pravilo obuhvata jednu kolonu       |
| Tabela | `PRIMARY KEY (customer_id, card_id)` | pravilo obuhvata više kolona        |
| Tabela | `FOREIGN KEY (...) REFERENCES ...`   | eksplicitna referenca između kolona |
| Tabela | `CONSTRAINT uq_pair UNIQUE (a, b)`   | složena jedinstvenost               |

Imenuj složena ograničenja kada želiš da veza, migracija i dijagnostika budu čitljivije. SQLite možda neće uvek izbroji ime u poruci greške, ali ime ostaje u šemi.

---

### 1.2 Šta `CREATE TABLE` ne radi

`CREATE TABLE` kreira šemu, a ne redove. U tvojim terminima:

```sql
CREATE TABLE gift_cards (...);
```

definiše objekt i pravila. Tek naredna naredba:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 75);
```

stvara jedan red.

`CREATE TABLE` takođe ne ispravlja pogrešno postojeće podatke u drugoj tabeli i ne prima više od jedne samostalne postavke. Ako tabela već postoji i nema željeno ograničenje, ponovni `CREATE TABLE` sa istim imenom obično ne menja postojeću šemu.

---

## 2. Osnovni oblik `CREATE TABLE`

Pojednostavljeni oblik je:

```sql
CREATE TABLE [IF NOT EXISTS] ime_tabele (
    ime_kolone deklarisani_tip [ograničenje ...],
    ime_kolone deklarisani_tip [ograničenje ...],
    [ograničenje na nivou tabele ...]
);
```

Za poklon-kartice:

```sql
PRAGMA foreign_keys = ON;

CREATE TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now'))
);
```

Svaka linija iznad nosi pravilo:

- `card_id` identifikuje red;
- `customer_id` mora imati vrednost i mora pokazati na kupca;
- `code` mora imati vrednost i ne sme se ponoviti;
- `balance` mora imati vrednost i ne sme biti negativan;
- `issued_on` mora imati vrednost i dobija današnji datum ako se izostavi.

---

### 2.1 Značenje praznog i nedostajućeg podatka

`NOT NULL` i `DEFAULT` nisu isto:

| Naredba                  | Rezultat ako je kolona izostavljena                                            |
| ------------------------ | ------------------------------------------------------------------------------ |
| `NOT NULL` bez `DEFAULT` | upis bez vrednosti završi greškom                                              |
| `DEFAULT` bez `NOT NULL` | izostavljanje može dati podrazumevanu vrednost, ali `NULL` može biti dozvoljen |
| `NOT NULL DEFAULT ...`   | izostavljanje daje podrazumevanu vrednost; izričiti `NULL` se odbija           |

`DEFAULT 0` nije isto što i `CHECK (balance >= 0)`:

- `DEFAULT 0` bira početnu vrednost kada upis izostavi `balance`;
- `CHECK (balance >= 0)` proverava rezultat upisa.

Ako kodirali `balance REAL NOT NULL DEFAULT 0 CHECK (...)`, sve tri vrste pravila rade odvojeno.

---

### 2.2 `IF NOT EXISTS`

`IF NOT EXISTS` sprečava grešku kada tabela već postoji:

```sql
CREATE TABLE IF NOT EXISTS gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now'))
);
```

Ovo ne proverava da li postojeća tabela ima ista ograničenja. Ako je ranije bila napravljena bez `CHECK`-a, ponovni poziv neće dodati `CHECK`.

Uvežbaj novi učinak migracije:

```text
CREATE TABLE IF NOT EXISTS
    daje znak da tabela može već postojati
    ali ne usklađuje postavljenu šemu
```

Za promenu postojeće šeme koristi jasno planiran DDL i migracione korake, ne samo ponovni `CREATE TABLE`.

---

## 3. Primarni ključ

**Primarni ključ** (`PRIMARY KEY`, PK) jedinstveno identifikuje red u tabeli.

Jednokolonski primer:

```sql
card_id INTEGER PRIMARY KEY
```

Složeni primer:

```sql
PRIMARY KEY (playlist_id, track_id)
```

Složeni ključ identifikuje par. Ista vrednost `playlist_id` može se ponoviti sa drugim `track_id`; isto `track_id` može se ponoviti u drugoj plejlisti. Sam par mora biti jedinstven.

---

### 3.1 `INTEGER PRIMARY KEY` u SQLite-u

Za običnu SQLite rowid tabelu, tačna deklaracija:

```sql
card_id INTEGER PRIMARY KEY
```

ima poseban tretman: kolona postaje alias za skriveni celobrojni `rowid`.

Ako izostaviš `card_id`:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 75);
```

SQLite može dodeliti ID, obično počevši 1 u novoj praznoj tabeli.

Ovo nije isto što i:

```sql
card_id INT PRIMARY KEY
```

niti:

```sql
card_id INTEGER PRIMARY KEY AUTOINCREMENT
```

`AUTOINCREMENT` nije automatski potreban. Važi samo kada je potrebna posebna SQLite pravila ponovne upotrebe prethodno obrisanih ID-jeva.

Ako tabela ima složeni ključ ili `WITHOUT ROWID`, ne pretpostavljaj isto ponašanje.

---

### 3.2 Složeni primarni ključ

Za spojnu tabelu:

```sql
CREATE TABLE gift_card_offer (
    card_id INTEGER NOT NULL,
    offer_id INTEGER NOT NULL,
    PRIMARY KEY (card_id, offer_id)
);
```

Napomena: stvarna poslovna tabela treba i strane ključeve ka `gift_cards` i `offers`.

Složeni ključ ne znači da svaka kolona mora biti jedinstvena za sebe. `card_id=1` može imati više `offer_id` vrednosti, ali isti par ne sme da se ponovi.

U PostgreSQL-u primarni ključ obično ne zavisi od SQLite rowid ponašanja i generisanje ID-a se posebno bira kroz `IDENTITY`, sekvencu ili drugu strategiju.

---

## 4. `NOT NULL`

`NOT NULL` sprečava da kolona dobije SQL `NULL`.

```sql
customer_id INTEGER NOT NULL
code TEXT NOT NULL
balance REAL NOT NULL
```

To ne znači da se prazan tekst automatski zabranjuje:

```sql
code = ''
```

je različita vrednost od `NULL` i može biti prihvaćena ako nema posebnog `CHECK`-a.

Ako kôd ne sme biti prazan:

```sql
code TEXT NOT NULL
    CHECK (length(trim(code)) > 0)
```

Ako broj ne sme nedostajati:

```sql
balance REAL NOT NULL
```

`NOT NULL` i `CHECK` imaju različite ciljeve:

- `NOT NULL` proverava prisustvo vrednosti;
- `CHECK` proverava sadržaj ili relaciju vrednosti.

---

## 5. `UNIQUE`

Jednokolonsko jedinstveno ograničenje:

```sql
code TEXT NOT NULL UNIQUE
```

Složeno jedinstveno ograničenje:

```sql
CONSTRAINT uq_customer_code UNIQUE (customer_id, code)
```

Jednokolonsko pravilo ne dopušta ponavljanje iste vrednosti `code`. Složeno pravilo ne dopušta ponavljanje istog para.

Uobičajeno SQLite ponašanje omogućava više `NULL` vrednosti u jedinstvenoj koloni jer se `NULL` ne smatra jednakim drugom `NULL`-u za jedinstvenost. Zato je:

```sql
code TEXT NOT NULL UNIQUE
```

često jasniji obrazac od samog `UNIQUE`.

Jedinstvenost zavisi i od kolacije:

```sql
code TEXT NOT NULL COLLATE NOCASE UNIQUE
```

Ako je šifra osetljiva na velika i mala slova, koristi eksplicitno pravilo i testiraj ga. Ako su šifre obavezno jednake tačno po velikim/malim slovima, ne dodaj `NOCASE` nasumično.

---

## 6. `CHECK`

`CHECK` proverava uslov nad redom:

```sql
balance REAL NOT NULL DEFAULT 0
CHECK (balance >= 0)
```

Ako je uslov netačan, red se odbija.

SQLite tretira `CHECK` koji se proceni kao `NULL` kao da pravilo nije prekršeno. To je važno:

```sql
CHECK (balance >= 0)
```

ne odbija sam SQL `NULL`. Zato se obično kombinuje sa `NOT NULL` ako nedostajuća vrednost nije dozvoljena.

Za ne-prazan tekst:

```sql
CHECK (length(trim(code)) > 0)
```

Za opseg:

```sql
priority INTEGER NOT NULL CHECK (priority BETWEEN 1 AND 5)
```

Za relaciju između dve kolone istog reda:

```sql
CHECK (ends_on >= starts_on)
```

`CHECK` ne može bez redosleda uporediti vrednost u drugoj tabeli. Za referencu ka drugoj tabeli koristi `FOREIGN KEY`.

Sa običnom, ne-STRICT tabelom, `CHECK (balance >= 0)` i `REAL` afinitet ne garantuju da je svaka vrednost numerički tip. Ako je strogo potrebno da saldo bude broj, kombinuj:

- tip i `STRICT` tabelu;
- `CHECK (typeof(balance) IN ('integer', 'real'))`;
- Pydantic/SQLAlchemy validaciju.

Pošto je ovo samo starinska/klasična Brightwater vežba, kursni primer koristi `REAL NOT NULL CHECK (balance >= 0)`, bez `STRICT` kako bi bio u skladu sa transkriptom.

---

## 7. `DEFAULT`

`DEFAULT` daje vrednost kada `INSERT` izostavi kolonu:

```sql
balance REAL NOT NULL DEFAULT 0
issued_on TEXT NOT NULL DEFAULT (date('now'))
```

Ovaj upis izostavlja saldo i datum:

```sql
INSERT INTO gift_cards (customer_id, code)
VALUES (12, 'BW-GC-0002');
```

Očekivani rezultat je:

```text
balance = 0
issued_on = današnji datum u formatu YYYY-MM-DD
```

Ako upis eksplicitno pošalje `NULL`:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', NULL);
```

`DEFAULT` se ne koristi u mestu `NULL` ako je kolona `NOT NULL`; upis se odbija.

---

## 8. Strani ključ

**Strani ključ** (`FOREIGN KEY`, FK) je pravilo koje zahteva da vrednost u detetu odgovara roditeljskom ključu.

```sql
customer_id INTEGER NOT NULL
    REFERENCES customers(customer_id)
```

je skraćeni način da se referenca navede uz kolonu.

Eksplicitni oblik na nivou tabele je:

```sql
CREATE TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0,
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);
```

Roditeljska tabela mora imati primarni ključ ili jedinstvenu kolonu koju FK može da referencira.

Strani ključ ne znači da je:

- `customer_id` jedinstven u `gift_cards`;
- svaki kupac mora imati karticu;
- kartica mora imati kupca ako je FK kolona `NULL`.

U slučaju:

```sql
customer_id INTEGER NOT NULL REFERENCES customers(customer_id)
```

svaka kartica mora imati kupca i taj kupac mora postojati.

---

### 8.1 Zašto je `PRAGMA foreign_keys = ON` važan

SQLite čuva definiciju stranog ključa u šemi, ali proverava ga po konekciji.

U ovaj CLI:

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;
```

prvi upit uključuje proveru, a drugi vraća `1` ako je uključena.

Ako je prva vrednost `0`, naredni upis:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (9999, 'BW-GC-0001', 50);
```

može da bude prihvaćen iako kupac ne postoji. Bez drugačijeg ograničenja to ostaje nevažeći referencijalni red.

Proveru moraš uključiti na početku svake nove SQLite konekcije. Za SQLAlchemy se može uključiti kroz `connect` event:

```python
@event.listens_for(engine, "connect")
def set_sqlite_foreign_keys(dbapi_connection, _connection_record):
    cursor = dbapi_connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()
```

Ne čekaj da uključivanje stranog ključa izađe iz efekta u transakciji. Postavi ga pre `BEGIN` ili pre prve ORM promene.

SQLite CLI i DB Browser mogu imati različita podešavanja: isto `CREATE TABLE` može se ponašati drugačije u različitim klijentskim konekcijama.

---

### 8.2 Provera postojećih stranih ključeva

Pregled definicije:

```sql
PRAGMA foreign_key_list(gift_cards);
```

Pregled postojećih redova sa narušenom vezom:

```sql
PRAGMA foreign_key_check;
```

Ako ne pronađe prekršaje, ne vraća redove.

Važna razlika:

- `PRAGMA foreign_keys` govori da li je provera uključena u trenutnoj konekciji;
- `PRAGMA foreign_key_list(gift_cards)` prikazuje deklaraciju;
- `PRAGMA foreign_key_check` proverava postojeće podatke.

Ako je foreign key ranije isključen i nevažeći red je već upisan, uključivanje same postavke ne uklanja taj red. Moraš pronaći i popraviti podatke.

---

### 8.3 `ON DELETE` i `ON UPDATE`

Strani ključ može zadati ponašanje kada se promeni ili obriše roditelj:

```sql
customer_id INTEGER NOT NULL
    REFERENCES customers(customer_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
```

Najvažniji slučajevi:

| Akcija        | Značenje                                           |
| ------------- | -------------------------------------------------- |
| `NO ACTION`   | brišu se ili menjaju samo ako nema zavisnih redova |
| `RESTRICT`    | roditelj se ne sme brzo obrisati                   |
| `CASCADE`     | promena/brisanje roditelja prenosi se na decu      |
| `SET NULL`    | zavisna kolona postaje `NULL`                      |
| `SET DEFAULT` | zavisna kolona dobija `DEFAULT`                    |

Izaberi ponašanje prema poslovnom pravilu. `CASCADE` nije bezbedna podrazumevana vrednost za sve tabele jer može brisati više redova koji nisu eksplicitno navedeni u `DELETE` upitu.

U ovom projektu transkript koristi samo osnovni `REFERENCES`, bez dodatne akcije. To znači da se podrazumevana referencijalna provera aktivno razlikuje od akcije koju očekuješ; pregledaj stvarnu šemu i roditeljske veze.

---

## 9. Gift card tabela iz lekcije

Za novu memorijsku vežbu, prvo stvori probne roditeljske tablice:

```sql
CREATE TEMP TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL
);

CREATE TEMP TABLE stores (
    store_id INTEGER PRIMARY KEY,
    store_name TEXT NOT NULL
);

INSERT INTO customers (customer_id, first_name, last_name)
VALUES
    (12, 'Abigail', 'Hall'),
    (48, 'Zoe', 'Taylor');
```

Zatim uključi strane ključeve i stvori tabelu:

```sql
PRAGMA foreign_keys = ON;

CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL
        DEFAULT (date('now'))
);
```

Provera `PRAGMA foreign_keys` mora biti u istoj konekciji u kojoj se kasnije pravi upis.

---

### 9.1 Redosled pravila pri testiranju

Najpre testiraj nepostojećeg kupca:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (9999, 'BW-GC-0001', 50);
```

Ako je `PRAGMA foreign_keys` uključen, očekivana greška je:

```text
FOREIGN KEY constraint failed
```

Zatim testiraj negativan saldo:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', -10);
```

Ako je pravilo aktivno, greška je:

```text
CHECK constraint failed: balance >= 0
```

Dve validne kartice:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 75),
    (48, 'BW-GC-0003', 25);
```

Prikaži redove:

```sql
SELECT *
FROM gift_cards
ORDER BY card_id;
```

U memorijskoj bazi, ID-jevi počinju od 1 i 2 jer je tabela prazna i `INTEGER PRIMARY KEY` dodeljuje celobrojne vrednosti.

---

### 9.2 Razlika između `code` i `card_code`

Transkript ove lekcije koristi ime `code`. Kasniji kursni setup u lekciji za insert/update koristi `card_code`. Oba imena mogu opisati isti poslovni podatak, ali moraju ostati dosledna u jednoj šemi i migraciji.

Ako odabereš početni model:

```sql
code TEXT NOT NULL UNIQUE
```

onda SQLAlchemy model koristi:

```python
code: Mapped[str] = mapped_column(Text, unique=True)
```

A ako kasnija migracija preimenuje kolonu u `card_code`, mora se napraviti kontrolisani migracioni korak i uskladiti:

- SQLAlchemy model;
- Pydantic/Response šeme;
- postojeći upiti;
- postojeći podaci;
- testovi.

Samo promena naziva klase ili stringa u Python kodu ne menja postojeću šemu baze.

---

## 10. Vežba `store_events`

Tvoje drugo pravilo je kreirati tabelu `store_events`.

Zahtev:

- `event_id` jedinstveno identifikuje red;
- `store_id` mora biti strani ključ ka `stores.store_id`;
- `event_name` ne sme biti prazan ili samo razmak;
- `event_date` može imati podrazumevani današnji datum.

Predložena memorijska šema:

```sql
CREATE TEMP TABLE stores (
    store_id INTEGER PRIMARY KEY,
    store_name TEXT NOT NULL
);

CREATE TEMP TABLE store_events (
    event_id INTEGER PRIMARY KEY,
    store_id INTEGER NOT NULL
        REFERENCES stores(store_id),
    event_name TEXT NOT NULL
        CHECK (length(trim(event_name)) > 0),
    event_date TEXT NOT NULL
        DEFAULT (date('now'))
);
```

Dobro pravilo za brisanje ili izmenu je ista kao i za gift kartice:

```sql
PRAGMA foreign_keys = ON;
```

Najpre napravi dobar red:

```sql
INSERT INTO stores (store_id, store_name)
VALUES (1, 'Austin Flagship');

INSERT INTO store_events (store_id, event_name)
VALUES (1, 'Summer sale');
```

Zatim testiraj nepostojeću prodavnicu:

```sql
INSERT INTO store_events (store_id, event_name)
VALUES (99, 'Grand opening');
```

Očekivana greška je strani ključ.

Zatim testiraj prazan naziv:

```sql
INSERT INTO store_events (store_id, event_name)
VALUES (1, '   ');
```

Očekivana greška je `CHECK`.

Razmišljaj u dva koraka:

```text
da li roditelj postoji? -> FOREIGN KEY
da li vrednost ispunjava sadržajno pravilo? -> CHECK
da li nije izostavljena? -> NOT NULL
```

---

## 11. Test kardinalnosti i šeme

Posle kreiranja šeme proveri:

```sql
PRAGMA table_info(gift_cards);
PRAGMA foreign_key_list(gift_cards);
PRAGMA foreign_key_check;
```

`table_info` prikazuje:

- ime i tip kolone;
- da li je `NOT NULL`;
- podrazumevanu vrednost;
- poziciju primarnog ključa.

`foreign_key_list` prikazuje referencu.

`foreign_key_check` proverava podatke u postojećoj bazi i vraća problematične redove ili ništa ako nema problema.

Ponovi isti upit za `store_events`:

```sql
PRAGMA table_info(store_events);
PRAGMA foreign_key_list(store_events);
```

Ne zaključuj da tabela nema problem samo zato što je `PRAGMA foreign_key_check` prazan u novoj testnoj bazi. Ona je tek testna baza sa malim brojem redova.

---

## 12. Veza sa SQLAlchemy 2.0

SQLAlchemy može da mapira ista pravila u deklarativni model.

Potrebni importi:

```python
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    ForeignKey,
    Integer,
    REAL,
    Text,
    create_engine,
    event,
    text,
)
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    mapped_column,
)
```

Za deklarativni ORM model u memoriji:

```python
class PracticeBase(DeclarativeBase):
    pass


class Customer(PracticeBase):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(
        Integer, primary_key=True
    )
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)


class GiftCard(PracticeBase):
    __tablename__ = "gift_cards"

    card_id: Mapped[int] = mapped_column(
        Integer, primary_key=True
    )
    customer_id: Mapped[int] = mapped_column(
        ForeignKey("customers.customer_id"),
        nullable=False,
    )
    code: Mapped[str] = mapped_column(
        Text, unique=True, nullable=False
    )
    balance: Mapped[float] = mapped_column(
        REAL,
        server_default=text("0"),
        nullable=False,
    )
    issued_on: Mapped[str] = mapped_column(
        Text,
        server_default=text("(CURRENT_DATE)"),
        nullable=False,
    )

    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_gift_cards_balance_nonnegative",
        ),
    )
```

`Mapped[float]` opisuje Python vrednost koju dobijamo u ORM objektu. `REAL` opisuje SQLAlchemy tip kolone i DDL u SQLite-u.

Server default može dobiti vrednost od baze. U ovom primeru `CURRENT_DATE` vraća datum u ISO formatu `YYYY-MM-DD`.

---

### 12.1 Inicijalizacija memorijskog engine-a

```python
engine = create_engine("sqlite+pysqlite:///:memory:")


@event.listens_for(engine, "connect")
def enable_foreign_keys(dbapi_connection, _connection_record):
    cursor = dbapi_connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()


PracticeBase.metadata.create_all(engine)
```

`create_all()` pokušava da kreira nedostajuće tabele u engine-u. Ovde je engine memorijski, pa se ne menja Brightwater radna kopija.

Ne pozivati ovaj obrazac nad read-only Brightwater engine-om. Samo stvori ili uskladiš tabele u memoriji/probnoj bazi.

---

### 12.2 SQLAlchemy transakcija i greške

Neuspešni upis može baciti `IntegrityError`:

```python
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

with Session(engine) as session:
    try:
        session.add(
            GiftCard(
                customer_id=9999,
                code="BW-GC-0001",
                balance=50,
            )
        )
        session.commit()
    except IntegrityError as exc:
        session.rollback()
        print(exc.orig)
```

Svaki pokušaj koji završi greškom mora da pozove `rollback()` pre sledećeg upisa u istoj sesiji. Ako se završi bez greške, `commit()` potvrđuje transakciju.

Za negativan saldo:

```python
session.add(
    GiftCard(
        customer_id=12,
        code="BW-GC-0002",
        balance=-10,
    )
)
```

SQLAlchemy može prvo poslati ORM INSERT. Baza zatim primenjuje `CHECK` i vraća `IntegrityError`.

Za duplu šifru:

```python
session.add(
    GiftCard(
        customer_id=48,
        code="BW-GC-0002",
        balance=25,
    )
)
```

Ako šifra već postoji, baza odbija upis kroz `UNIQUE`.

---

### 12.3 SQLAlchemy i `PRAGMA`

Možeš proveriti stanje bez promena:

```python
from sqlalchemy import text

with engine.connect() as connection:
    print(connection.exec_driver_sql("PRAGMA foreign_keys").scalar_one())
    print(connection.exec_driver_sql("PRAGMA foreign_key_check").all())
```

Prvi ispis mora biti `1` ako je event listener aktiviran. Drugi vraća redove sa nevažećim stranim ključevima ili prazan rezultat.

`PRAGMA` je SQLite-specifična direktna SQL komanda. SQLAlchemy je ne pretvara u opšti API.

---

### 12.4 SQLAlchemy model ne snima migraciju

Ako promeniš model:

```python
code: Mapped[str] = mapped_column(Text, unique=True)
```

u:

```python
card_code: Mapped[str] = mapped_column(Text, unique=True)
```

i pozoveš samo `create_all()`, postojeća tabela nije preimenovala `code` u `card_code`.

Promena imena zahteva `migraciju` ili kontrolisan postupak nad kopijom:

1. napravi novu šemu;
2. prebaci podatke;
3. proveri strane ključeve i jedinstvene vrednosti;
4. uskladi model;
5. testiraj aplikacioni kod;
6. tek onda prebaci migraciju na realnu bazu.

---

## 13. Razlike prema PostgreSQL-u

SQLite i PostgreSQL dele relacionu logiku, ali ne iste tipove ni podrazumevane mehanizme.

| Tema            | SQLite                                                                                          | PostgreSQL                                                                                     |
| --------------- | ----------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Strani ključevi | deklaracija postoji u šemi, provera po svakoj konekciji je podešena preko `PRAGMA foreign_keys` | strani ključevi se obično primenjuju u serveru, bez per-connection toggle-a za osnovnu proveru |
| Generisani ID   | `INTEGER PRIMARY KEY` u rowid tabeli                                                            | `SMALLINT`/`INTEGER`/`BIGINT` sa `GENERATED ... AS IDENTITY`                                   |
| Decimalni novac | `NUMERIC` je afinitet, `REAL` je približan                                                      | `NUMERIC(p,s)` je tačan decimalni tip                                                          |
| `CHECK`         | može analizirati podatke i storage klase; nijedna šema ne garantuje Pydantic validaciju         | server prima SQL tipove i constraint izraze u PostgreSQL tipu                                  |
| `DEFAULT`       | može biti literal ili funkcija, zavisno od sintakse                                             | može koristiti literal, funkciju i PostgreSQL tip                                              |
| Jedinstvenost   | `NULL` i kolacije imaju SQLite pravila                                                          | `UNIQUE`, `NULLS DISTINCT` i kolacije zavise od PostgreSQL definicije i verzije                |
| `STRICT`        | SQLite opcija `STRICT`                                                                          | nema isti SQLite `STRICT` režim                                                                |
| Migracije       | često zahteva rebuild pristup za restriktivnije promene                                         | `ALTER TABLE` i Alembic mogu izražavati promene čitljivije                                     |
| Transakcije     | čitaoci i pisaoci dele fajlno zatvaranje i svoj model konkurecije                               | serverske transakcije sa više korisnika i izolacionim nivoima                                  |

Poslovna suština nije da od jednog `CREATE TABLE` napravimo isti tekst u oba sistema. Ona je da preneseš isto poslovno pravilo:

```text
primarni ključ
strani ključ
NOT NULL
UNIQUE
CHECK
DEFAULT
```

ali tip i sintaksu prevodiš u svaki dijalekt.

Primer PostgreSQL DDL-a:

```sql
CREATE TABLE gift_cards (
    card_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance NUMERIC(12, 2) NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on DATE NOT NULL DEFAULT CURRENT_DATE
);
```

SQLAlchemy model može biti:

```python
from decimal import Decimal

from sqlalchemy import BigInteger, Numeric, Text
from sqlalchemy.orm import Mapped, mapped_column


card_id: Mapped[int] = mapped_column(
    BigInteger,
    primary_key=True,
)
balance: Mapped[Decimal] = mapped_column(
    Numeric(12, 2),
    nullable=False,
)
issued_on: Mapped[date] = mapped_column(
    Date,
    server_default=func.current_date(),
)
```

Da bi ovaj primer bio potpuno tačan, treba importovati `date`, `func`, `Date`, i PostgreSQL engine. Cilj ovde je poređenje, ne pokretanje.

---

## 14. Vežbe

Sve vežbe pokreni u novoj memorijskoj ili privremenoj bazi. Ne pokreći ih nad Brightwater ili Chinook radnom kopijom.

### 14.1 Vežba 1 — gift cards

Napravi tabelu:

```sql
CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now'))
);
```

Zadaci:

1. Proveri `PRAGMA foreign_keys`.
2. Ubaci validnu karticu za kupca 12.
3. Pokušaj kupca 9999.
4. Pokušaj negativan saldo.
5. Pokušaj isti `code` dvaput.
6. Izostavi `balance` i `issued_on` u jednom upisu.
7. Proveri redove i `PRAGMA foreign_key_check`.

---

### 14.2 Vežba 2 — store events

Napravi `stores` i `store_events` u memoriji.

Zahtev:

- `event_id` je primarni ključ;
- `store_id` je obavezan strani ključ;
- `event_name` je obavezan i ne može biti prazan;
- `event_date` ima podrazumevani datum.

Pokušaj:

1. Dobar red sa postjećom prodavnicom;
2. Red sa nepostojećom prodavnicom;
3. Red sa praznim nazivom;
4. `PRAGMA foreign_key_check`;
5. SQLAlchemy ekvivalent sa `IntegrityError`.

---

### 14.3 Vežba 3 — razmisli kao SQLAlchemy

Za svaku SQLAlchemy klasu zabeleži:

| SQL dob:      | SQLAlchemy ekvivalent                      |
| ------------- | ------------------------------------------ |
| `PRIMARY KEY` | `primary_key=True`                         |
| `NOT NULL`    | `nullable=False` ili Python tip bez `None` |
| `UNIQUE`      | `unique=True`                              |
| `CHECK`       | `CheckConstraint(...)`                     |
| `FOREIGN KEY` | `ForeignKey(...)`                          |
| `DEFAULT`     | `server_default` ili Python-side `default` |

Ne mešaj:

- `default` i `server_default`;
- `Mapped[float]` i `REAL`;
- `CHECK` i `NOT NULL`;
- `create_all()` i migraciju;
- SQLite `INTEGER PRIMARY KEY` i PostgreSQL `IDENTITY`.

---

## 15. Samoprovera

Odgovori bez gledanja rešenja:

**1. Zašto `CREATE TABLE` nije isto što i `INSERT`?**

- `CREATE TABLE` definiše strukturu tabele i njena pravila, dok `INSERT` dodaje konkretne podatke u tabelu.

**2. Kada se `PRIMARY KEY` ponaša kao SQLite `rowid alias`?**

- `PRIMARY KEY` kolona koja je definisana kao `INTEGER PRIMARY KEY` automatski postaje alias za rowid u SQLite-u, što omogućava efikasno indeksiranje i jedinstvenu identifikaciju redova.

- Kada se `PRIMARY KEY` definiše kao bilo koji drugi tip osim `INTEGER PRIMARY KEY`, on više ne funkcioniše kao rowid alias i SQLite koristi zaseban rowid za identifikaciju redova.

**3. Čemu služe `NOT NULL`, `UNIQUE` i `CHECK`?**

- `NOT NULL` osigurava da kolona ne može imati `NULL` vrednost;
- `UNIQUE` osigurava da sve vrednosti u koloni budu jedinstvene;
- `CHECK` omogućava definisanje uslova koje vrednosti u koloni moraju zadovoljiti;

**4. Zašto `DEFAULT` nije validaciono pravilo?**

- `DEFAULT` nije validaciono pravilo jer ne proverava vrednost koju korisnik unosi, već samo postavlja podrazumevanu vrednost kada korisnik ne unese nijednu.

- `DEFAULT` se primenjuje samo kada vrednost nije eksplicitno navedena u `INSERT` naredbi, i ne sprečava korisnika da unese nevalidnu vrednost.

**5. Zašto se mora pozivati `PRAGMA foreign_keys = ON` u svakoj SQLite konekciji?**

- `PRAGMA foreign_keys = ON` mora se pozivati u svakoj SQLite konekciji jer SQLite po defaultu ne primenjuje ograničenja stranih ključeva, i bez ovog poziva strani ključevi neće biti validirani.

- Bez poziva `PRAGMA foreign_keys = ON`, SQLite neće proveravati integritet stranih ključeva, što može dovesti do nevalidnih referenci između tabela.

**6. Koja je razlika između `PRAGMA foreign_keys`, `PRAGMA foreign_key_list` i `PRAGMA foreign_key_check`?**

- `PRAGMA foreign_keys` proverava da li su ograničenja stranih ključeva uključena (`ON` ili `OFF`);

- `PRAGMA foreign_key_list(table_name)` prikazuje listu stranih ključeva za datu tabelu;

- `PRAGMA foreign_key_check` proverava integritet stranih ključeva i vraća redove koji krše ograničenja.

**7. Kako SQLAlchemy mapira strani ključ i kako rukuje `IntegrityError`?**

- SQLAlchemy mapira strani ključ pomoću `ForeignKey` u definiciji kolone, a relacije između modela se definišu korišćenjem `relationship()`. Kada se pokuša umetanje ili ažuriranje koje krši ograničenje stranog ključa, SQLAlchemy podiže `IntegrityError` izuzetak, koji se može uhvatiti i obraditi u Python kodu.

**8. Koje tipove i generisanje ID-a koristiš u PostgreSQL modelu umesto `INTEGER PRIMARY KEY` i `REAL`?**

- `SERIAL` ili `BIGSERIAL` tipovi se koriste za automatsko generisanje jedinstvenih ID-eva u PostgreSQL-u, što je pandan SQLite `INTEGER PRIMARY KEY` sa auto-increment;

- `UUID` tip se može koristiti za globalno jedinstvene identifikatore;

- `NUMERIC` ili `DECIMAL` tipovi se koriste umesto `REAL` kada je potrebna precizna reprezentacija decimalnih brojeva.

Rešene SQL naredbe i SQLAlchemy primeri za lekciju 02:

- [SQL vežba za lekciju 02](../playground/sql/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.sql)

Izvršivi SQLAlchemy pandan:

- [SQLAlchemy 2.0 primer lekcije 02](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.py)

---
