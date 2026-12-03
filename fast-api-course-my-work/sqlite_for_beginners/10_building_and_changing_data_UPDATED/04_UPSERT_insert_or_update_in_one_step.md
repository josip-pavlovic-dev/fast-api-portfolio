# 04 - UPSERT: `INSERT` ili `UPDATE` u jednom koraku

## Cilj lekcije

Blagajne Brightwater-a šalju dopunu poklon-kartice u bazu.

Poruka može sadržati novu karticu ili postojeću karticu koja se dopunjuje.

Ako aplikacija prvo pokuša `INSERT`, postojeća šifra može izazvati `UNIQUE` grešku. Ako prvo uradi `SELECT`, pa tek onda `INSERT` ili `UPDATE`, stanje može da se promeni između ta dva upita.

SQLite `UPSERT` rešava potrebu za jednim DML postupkom:

- `INSERT` pokušava da doda novi red;
- baza otkrije konflikt po primarnom ili jedinstvenom ključu;
- `DO UPDATE` menja postojeći red;
- `DO NOTHING` preskače konfliktni red;
- `RETURNING` može vratiti konačnu vrednost.

Prethodna lekcija: [03 - `INSERT`, `UPDATE`, `DELETE` i `RETURNING`](./03_INSERT_UPDATE_and_DELETE_with_RETURNING.md).

Sledeća lekcija: `05 - ALTER TABLE, DROP TABLE i generated columns`.

Materijal je napravljen prema [transkriptima](../transcripts/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/27_upsert.sql).

---

## 1. Šta znači UPSERT

**UPSERT** znači `UPDATE` ili `INSERT`, ali ne mora da predstavlja novu SQL naredbu.

Reč je o `INSERT` izjavi kojoj se dodaje `ON CONFLICT` klauzula:

```sql
INSERT INTO tabela (...)
VALUES (...)
ON CONFLICT (konfliktna_kolona)
DO UPDATE SET ...
```

Ako ne postoji konflikt:

```text
INSERT radi kao običan INSERT
```

Ako postoji konflikt na ciljanom jedinstvenom ključu ili primarnom ključu:

```text
SQLite ne završava greškom
    -> pokreće DO UPDATE ili DO NOTHING
```

UPSERT ne otklanja svaki problem integriteta:

- `NOT NULL` i dalje mora da bude zadovoljen;
- `CHECK` i dalje proverava cenu ili saldo;
- strani ključ i dalje mora da upućuje na postojeći roditelj;
- konflikt mora da bude prema jedinstvenom ključu u `ON CONFLICT` ciljanoj koloni.

---

### 1.1 Mentalni model

Uobičajeni problem je:

```text
poruka dolazi iz kase
    -> da li šifra kartice postoji?
        -> da: dodaj iznos saldu
        -> ne: napravi novu karticu
```

Ako se problem rešava u aplikaciji, obično se rade dva upita: najpre `SELECT`, a zatim `INSERT` ili `UPDATE`.

Sa `UPSERT`-om:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET balance = balance + excluded.balance;
```

baza sama pokuša insert i na određenom konfliktu bira update.

---

## 2. Uslov za UPSERT

`ON CONFLICT` mora da zna na osnovu čega se dolazi do konflikta.

Za primarni ključ:

```sql
ON CONFLICT (card_id)
DO UPDATE SET ...
```

Za jedinstvenu kolonu:

```sql
ON CONFLICT (code)
DO UPDATE SET ...
```

Za složeni jedinstveni ključ:

```sql
ON CONFLICT (customer_id, code)
DO UPDATE SET ...
```

Bez odgovarajuće jedinstvene kolone, `ON CONFLICT (code)` ne može da zna da je isti red konflikt.

Ako tabela ima:

```sql
code TEXT NOT NULL UNIQUE
```

onda konflikt po `code` radi.

Ako `code` nema `UNIQUE` ili primarni ključ, svaki red se može ponoviti i `ON CONFLICT (code)` ne može koristiti `code` kao konfliktni cilj.

---

### 2.1 `UNIQUE` i `NULL`

Jedinstvena kolona obično ne dozvoljava duplikat vrednosti osim posebnog `NULL` ponašanja.

U SQLite-u, više `NULL` vrednosti u jednoj `UNIQUE` koloni može ostati različito. Ako `code` može biti `NULL`, postoji mogućnost da se isti nespecifikovani kod ponovo pojavi.

Zato je obična šema:

```sql
code TEXT NOT NULL UNIQUE
```

jasniji osnov za UPSERT.

---

## 3. Pripremna memorijska šema

Sve u lekciji pokreni u novoj memorijskoj bazi:

```bash
sqlite3 :memory:
```

```sql
PRAGMA foreign_keys = ON;

CREATE TEMP TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL
);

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

INSERT INTO customers (customer_id, first_name, last_name)
VALUES
    (12, 'Abigail', 'Hall'),
    (101, 'Alex', 'Morgan');

INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 40),
    (101, 'BW-GC-0004', 0);
```

Posle ovih upisa imamo:

| card_id | customer_id | code       | balance |
| ------: | ----------: | ---------- | ------: |
|       1 |          12 | BW-GC-0002 |      40 |
|       2 |         101 | BW-GC-0004 |       0 |

ID-jevi su primer za praznu memorijsku tabelu i ne smeju se pretpostaviti u drugoj bazi.

---

## 4. Primena bez UPSERT-a

Pokušaj da se ponovno umetne kartica koja već postoji:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30);
```

Očekivana greška je:

```text
UNIQUE constraint failed: gift_cards.code
```

Stanje ne ostaje izmenjeno. Novo poslatih 30 se ne dodaje jer je konfliktni insert odbijen.

Jednostavan rešenje u aplikaciji može biti:

```text
1. SELECT da pronađeš kod
2. ako postoji, UPDATE
3. ako ne postoji, INSERT
```

To može biti ispravno u jednoj transakciji i sa odgovarajućim zaključavanjem.

Ipak, trošenje dva upita može imati race-condition:

- drugi program može da izmeni karticu između `SELECT` i `UPDATE`;
- drugi program može da doda isti `code` pre `INSERT`-a;
- dva pokušaja mogu delovati isto bez zajedničkog rezervisanog reda.

UPSERT prenosi tu odluku na server i šemu u jednoj DML izjavi.

---

## 5. `DO UPDATE`

Osnovni oblik je:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET
    balance = balance + excluded.balance
RETURNING code, balance;
```

Ako red postoji:

- postojeći saldo je 0;
- novi red kaže saldo 30;
- `excluded.balance` je 30;
- rezultat je 30.

Ako red ne postoji:

- običan `INSERT` doda novi red sa saldom 30.
- `RETURNING` može vratiti novi `card_id`, `code` i `balance`.

---

### 5.1 Šta je `excluded`

`excluded` je SQLite pseudo-tabela za red koji je pokušan u `INSERT`.

Ne znači red koji već postoji.

Ne znači celokupan konfliktni skup.

To je vrednost iz `VALUES` koja je poslana u upitu.

Primeri:

```sql
excluded.balance
excluded.customer_id
excluded.code
```

Pored:

```sql
balance = balance + excluded.balance
```

prvi `balance` bez prefiksa je postojeći saldo u konfliktnoj tabeli.

`excluded.balance` je 30 iz pokušaja insert-a.

Rezultat je suma.

Ako treba da novi saldo bude tačno 40:

```sql
balance = excluded.balance
```

onda se zamenjuje postojeći saldo novim saldo iz pokušaja.

---

### 5.2 Dodavanje salda

Top-up primer:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET
    balance = gift_cards.balance + excluded.balance
RETURNING code, balance;
```

Prefiks `gift_cards.balance` može činiti da je izvor postojeće kolone jasniji.

Ne koristi `balance = 30` ako želiš da dodaješ saldo. To bi zamenilo postojeći saldo.

Ne koristi `balance = balance + 30` ako postoji više redova ili nepoznata propusnost. U ovoj upotrebi `excluded.balance` čuva vrednost koju je poslao till.

---

### 5.3 Zamena tačne vrednosti

Kada korisnik vežbe treba da postavi karticu 0002 na tačno 40:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 40)
ON CONFLICT (code)
DO UPDATE SET
    balance = excluded.balance
RETURNING code, balance;
```

Ako red ne postoji:

- inserteuje se red sa balance 40.

Ako red postoji:

- postojeći row dobija 40, ne saberi prethodni saldo.

Taj zadatak u odvojenoj vežbi je osnova za razumevanje razlike između dopune i zamene.

---

## 6. `DO NOTHING`

Ako ne želiš da promeniš postojeći red:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO NOTHING;
```

Ako šifra ne postoji:

- red se upisuje sa saldom 30.

Ako šifra postoji:

- novi red se ignoriše;
- saldo ostaje kao ranije;
- nema greške.

Zatim možeš da pročitaš:

```sql
SELECT code, balance
FROM gift_cards
WHERE code = 'BW-GC-0004';
```

Rezultat ostaje:

```text
BW-GC-0004 | 30
```

ako je prethodni red već imao saldo 30.

`DO NOTHING` ne znači da je baza obavezno održala isti `customer_id`. Ako je dodat novi red sa drugim kupcem i nema konflikta po kodu, nije došlo do konflikta. Čim red postoji sa istim `code`, novi `customer_id` se ignoriše.

---

### 6.1 `RETURNING` posle `DO NOTHING`

Posle conflict-a `DO NOTHING` ne vraća konfliktni red u nekim korisničkim primerima:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO NOTHING
RETURNING code, balance;
```

Ako postoji postojeći red, očekivani rezultat je nema redova u `RETURNING`.

Ne interpretuj prazan rezultat kao grešku. To znači da nije obradjen novi red.

Ako želiš znati konačno stanje posle `DO NOTHING`, izvrši odvojeni `SELECT`.

---

## 7. Konflikti i jedinstvenost

UPSERT može biti aktiviran za više razloga:

- primarni ključ;
- jedinstveni indeks;
- složeni `UNIQUE`;
- `UNIQUE` ograničenje na koloni.

Kod:

```sql
code TEXT NOT NULL UNIQUE
```

daje konflikt po šifri.

Kod složenog ključa:

```sql
UNIQUE (customer_id, code)
```

UPSERT mora navesti iste kolone:

```sql
ON CONFLICT (customer_id, code)
DO UPDATE SET balance = excluded.balance;
```

Ako upit koristi samo `code` da se konflikt, a tabela ima jedinstveni par `(customer_id, code)`, server možda ne prepoznaje isti konfliktnu klauzulu.

---

### 7.1 Šta se dešava kad konflikt ne postoji

UPSERT se ponaša kao običan `INSERT`.

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-NEW', 40)
ON CONFLICT (code)
DO UPDATE SET balance = excluded.balance;
```

Ako `BW-GC-NEW` ne postoji:

- novi red nastaje;
- `DO UPDATE` se ne pokreće;
- `RETURNING` vraća novi red.

---

### 7.2 Drugi constraint greške

`ON CONFLICT (code)` ne osigurava sve ostale SQL integritete.

Primeri:

- `balance=-10` se i dalje odbija `CHECK`;
- nepostojeći `customer_id` se odbija `FOREIGN KEY`;
- `code=NULL` se odbija `NOT NULL`;
- konflikt po drugom ograničenju može biti drugačiji od konfliktnog cilja.

Ne pretpostavljaj da je svaki `IntegrityError` isti.

---

## 8. `INSERT OR REPLACE`

SQLite ima stariju i kraću sintaksu:

```sql
INSERT OR REPLACE INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30);
```

Ona nije ista operacija kao ispravan `UPSERT`.

Kod jedinstvenog konflikta može:

- obrisati postojeći red;
- umetnuti novi red;
- izgubiti vrednosti iz kolona koje novi upit nije naveo;
- primeniti `DEFAULT` ili `NULL` umesto vrednosti koja je bila ranije;
- pokrenuti delete/insert trigger ponašanja ako ih tabela ima.

Primer šire šeme sa statusom i datumom:

```sql
INSERT OR REPLACE INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30);
```

mogao bi obrisati i ponovo kreirati red sa podrazumevanim statusom i datumom umesto da promeni samo `balance`.

Zato se za dopunu koristi:

```sql
ON CONFLICT (code)
DO UPDATE
SET balance = balance + excluded.balance
```

koji menja postojeći red i čuva ostale kolone.

---

### 8.1 Kada `INSERT OR REPLACE` može biti prikladan

Malo je slučajeva u kojima je brisanje i ponovno umetanje stvarno ekvivalentno poslovnom stanju.

Pre njegove upotrebe:

- proveri sve kolone koje se mogu izgubiti;
- proveri trigger-e;
- proveri strane ključeve i kaskadne akcije;
- proveri da li je jedinstveni konflikt jasno definisan;
- proveri da li postoji transakcija i rollback;
- razmotre `ON CONFLICT DO UPDATE` kao čistiju zamenu.

Ne koristi `INSERT OR REPLACE` samo zato što je komanda kraća.

---

## 9. `RETURNING` posle UPSERT-a

Kod `DO UPDATE`:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET balance = balance + excluded.balance
RETURNING code, balance;
```

kao rezultat može da vrati:

```text
BW-GC-0004 | 30
```

Kod `DO NOTHING` isti upit obično ne vraća red ako je postojao konflikt:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO NOTHING
RETURNING code, balance;
```

Ako je postojao red sa istom šifrom, `RETURNING` vraća nula redova.

Da li se upis dogodio novi ili je stari red ostao treba razjasniti drugim `SELECT`-om ili ORM objektnim stanjem.

---

## 10. SQLAlchemy 2.0

Za SQLite, SQLAlchemy koristi dijalektni klase:

```python
from sqlalchemy.dialects.sqlite import insert
```

Ne koristi se samo `sqlalchemy.insert()` za dijalektni `on_conflict_do_update` i `on_conflict_do_nothing` u ovom primeru.

Generički `insert()` iz SQLAlchemy je standardni Core konstruktor. SQLite dijalektni `insert()` dodaje metode za `ON CONFLICT`.

---

### 10.1 Predpripravljeno stanje

Deklarativni model:

```python
from sqlalchemy import REAL, Text, UniqueConstraint
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class PracticeBase(DeclarativeBase):
    pass


class GiftCard(PracticeBase):
    __tablename__ = "gift_cards"

    card_id: Mapped[int] = mapped_column(primary_key=True)
    customer_id: Mapped[int] = mapped_column(nullable=False)
    code: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    balance: Mapped[float] = mapped_column(REAL, nullable=False)
```

Model mora imati `UniqueConstraint` ili `unique=True` kako bi postoji konfliktni cilj.

---

### 10.2 SQLAlchemy do-update

Za dopunu salda:

```python
from sqlalchemy.dialects.sqlite import insert

statement = (
    sqlite_insert(GiftCard)
    .values(
        customer_id=101,
        code="BW-GC-0004",
        balance=30,
    )
    .on_conflict_do_update(
        index_elements=[GiftCard.code],
        set_=dict(
            balance=GiftCard.balance
            + insert(GiftCard).excluded.balance,
        ),
    )
    .returning(GiftCard.code, GiftCard.balance)
)

with Session(engine) as session:
    print(session.execute(statement).all())
    session.commit()
```

Ne treba pokretati generički:

```python
insert(GiftCard).on_conflict_do_update(...)
```

ako se namerno koristi SQLite dijalektni API. SQLAlchemy bi mogao da prijavi da generički `Insert` nema tu metodu.

Za `excluded`, SQLAlchemy zna i sintaksu:

```python
from sqlalchemy.dialects.sqlite import insert as sqlite_insert

excluded = sqlite_insert(GiftCard).excluded
```

Ali u modelu se može direktno izraziti:

```python
set_=dict(balance=GiftCard.balance + excluded.balance)
```

preko lokalnog `excluded` objekta koji je jasno definisan u istom skript bloku.

---

### 10.3 SQLAlchemy tačna zamena

Ako set želite na tačno 40:

```python
excluded = sqlite_insert(GiftCard).excluded

statement = (
    sqlite_insert(GiftCard)
    .values(
        customer_id=12,
        code="BW-GC-0002",
        balance=40,
    )
    .on_conflict_do_update(
        index_elements=[GiftCard.code],
        set_=dict(
            balance=excluded.balance,
        ),
    )
    .returning(GiftCard.code, GiftCard.balance)
)
```

Ako ne postoji red:

- INSERT upisuje 40.

Ako red postoji:

- UPDATE menja saldo na 40.

---

### 10.4 SQLAlchemy do-nothing

```python
statement = (
    sqlite_insert(GiftCard)
    .values(
        customer_id=101,
        code="BW-GC-0004",
        balance=30,
    )
    .on_conflict_do_nothing(
        index_elements=[GiftCard.code],
    )
    .returning(GiftCard.code, GiftCard.balance)
)

with Session(engine) as session:
    print(session.execute(statement).all())
    session.commit()
```

Ako šifra već postoji i konflikt bude uhvaćen, `.all()` vraća prazan rezultat za taj `RETURNING`.

Nakon toga, izdvoj konačno stanje odvojenim:

```python
session.scalars(
    select(GiftCard).where(GiftCard.code == "BW-GC-0004")
).one()
```

---

### 10.5 PostgreSQL SQLAlchemy

Za PostgreSQL koristi se PostgreSQL dijalektni insert:

```python
from sqlalchemy.dialects.postgresql import insert as pg_insert

statement = (
    pg_insert(GiftCard)
    .values(
        customer_id=101,
        code="BW-GC-0004",
        balance=30,
    )
    .on_conflict_do_update(
        index_elements=[GiftCard.code],
        set_=dict(
            balance=GiftCard.balance + pg_insert(GiftCard).excluded.balance,
        ),
    )
)
```

Konkretan SQLAlchemy izraz mora biti testiran sa instaliranim PostgreSQL drajverom i šemom.

PostgreSQL razlikuje:

- syntaksu i table alias;
- tipove;
- UNIQUE constraint;
- locked row ponašanje;
- transaction and isolation.

Sama ideja UPSERT-a ostaje ista, ali migracija tipa i ponašanje `ON CONFLICT` moraju se proveriti u ciljnoj bazi.

---

## 11. PostgreSQL razlike

| Tema                           | SQLite                                    | PostgreSQL                                            |
| ------------------------------ | ----------------------------------------- | ----------------------------------------------------- |
| Sintaksa UPSERT-a              | `ON CONFLICT (...) DO UPDATE/NOTHING`     | `ON CONFLICT (...) DO UPDATE/NOTHING`                 |
| Cilj konflikta                 | jedinstvena kolona ili skup indeksa       | PostgreSQL `UNIQUE` ograničenje ili indeks            |
| Referencijalne vrednosti       | `excluded.<kolona>`                       | `EXCLUDED.<kolona>`                                   |
| Rad sa bazom                   | fajl i SQLite konekcija                   | PostgreSQL server i MVCC transakcije                  |
| Najbolji decimalni tip         | kurs koristi REAL, ali novac treba pažnju | `NUMERIC(p,s)`                                        |
| Redosled i konkurentnost DML-a | primarni fokus transakciji i lock-u       | server `ON CONFLICT` i transakcije imaju više pravila |

PostgreSQL i SQLite imaju sličnu sintaksu za konfliktnu klauzulu, ali nisu isti sistem.

SQLite `ON CONFLICT` se može kombinovati sa specijalnim DML ponašanjem šeme i tipa.

PostgreSQL koristi server-side constraints i MVCC. Zato se isti upit mora testirati sa stvarnom šemom, pravim tipovima i konfigurisanim transakcijama.

---

## 12. Vežbe

Sve vežbe pokreni u novoj memorijskoj bazi.

---

### 12.1 Namerno pogrešan duplikat

Najpre napravi karticu:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 0);
```

Zatim probaj bez UPSERT-a:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30);
```

Očekivana greška je jedinstvena šifra.

---

### 12.2 Dopuni saldo sa UPSERT-om

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET balance = balance + excluded.balance
RETURNING code, balance;
```

Ako je početni saldo 0, rezultat je 30.

---

### 12.3 Ignoriši duplikat

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO NOTHING
RETURNING code, balance;
```

Ova naredba ne menja saldo 30.

Proveri odvojenim:

```sql
SELECT code, balance
FROM gift_cards
WHERE code = 'BW-GC-0004';
```

---

### 12.4 Postavi karticu 0002 na tačno 40

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 40)
ON CONFLICT (code)
DO UPDATE SET balance = excluded.balance
RETURNING code, balance;
```

Ako kartica ne postoji, upisuje se novi red sa balansom 40.

Ako kartica postoji, balance postaje tačno 40 umesto da se saberu prethodni i novi iznos.

---

### 12.5 Izbegni `INSERT OR REPLACE`

Zapiši zašto je `INSERT OR REPLACE` opasan u šemi koja ima više kolona.

Predloži odgovarajući `ON CONFLICT DO UPDATE` koji menja samo `balance`.

---

### 12.6 SQLAlchemy vežba

Izvršivi zadatak:

1. napravi memorijsku `GiftCard` tabelu;
2. ubaci početne dve kartice;
3. dopuni karticu 0004 za 30;
4. probaj `DO NOTHING` za isti kod;
5. postavi karticu 0002 na tačno 40;
6. odvojeno proveri konačno stanje;
7. ispiši redove i `RETURNING`.

Rešenja:

- [SQL vežba za lekciju 04](../playground/sql/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.sql)
- [SQLAlchemy vežba za lekciju 04](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.py)

---

## 13. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta znači UPSERT?
2. Kada se pokreće `DO UPDATE`?
3. Šta znači `excluded`?
4. Kada se pokreće `DO NOTHING`?
5. Zašto `ON CONFLICT (code)` zahteva jedinstvenost ili primarni ključ?
6. Kako razlikovati dopunu salda od zamene salda?
7. Zašto je `INSERT OR REPLACE` rizičan?
8. Kako funkcioniše `RETURNING` posle `DO UPDATE` i posle `DO NOTHING`?
9. Kako se isti koncept piše u SQLAlchemy sa SQLite dijalektom?
10. Kako se razlikuju tipovi i transakcije između SQLite-a i PostgreSQL-a?

---
