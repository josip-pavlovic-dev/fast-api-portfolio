# 03 - `INSERT`, `UPDATE`, `DELETE` i `RETURNING`

## Cilj lekcije

Poklon-kartice su već kreirane u Brightwater vežbi. Tim želi da:

- proda novu karticu i odmah sazna automatski generisani ID;
- oduzme 20 od salda postojeće kartice;
- spreči opasnu izmenu koja bi promenila sve kartice;
- otkaže jednu karticu i zadrži podatke o obrisanom redu;
- poveže svaku SQL operaciju sa SQLAlchemy 2.0.

Tri glavne DML naredbe u ovoj lekciji su:

- `INSERT` dodaje nove redove;
- `UPDATE` menja postojeće redove;
- `DELETE` uklanja postojeće redove.

`RETURNING` vraća vrednosti redova koje je DML naredba obradila.

Prethodna lekcija: [02 - `CREATE TABLE`, ključevi, ograničenja i strani ključevi](./02_CREATE_TABLE_keys_constraints_and_FK.md).

Sledeća lekcija: [04 - UPSERT, `ON CONFLICT` i insert-or-update](./04_UPSERT_insert_or_update_in_one_step.md).

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/26_insert_update_delete.sql).

---

## 1. Mentalni model DML-a

Razlikuj tri vrste radnje nad podacima:

| Naredba  | Pitanje                             | Šta se menja                            |
| -------- | ----------------------------------- | --------------------------------------- |
| `INSERT` | Kako da dodamo novi red?            | dodaje se novi red                      |
| `UPDATE` | Kako da promenimo postojeće redove? | postojeći redovi dobijaju novu vrednost |
| `DELETE` | Kako da uklonimo postojeće redove?  | postojeći redovi se uklanjaju           |

`SELECT` je čitanje i ne menja redove. Ipak, pre i posle DML operacije koristi ga da proveriš ciljne redove i rezultat.

Bezbedan redosled je:

```text
proveri ciljne redove SELECT-om
    -> izvrši INSERT, UPDATE ili DELETE
    -> pročitaj RETURNING ili SELECT rezultat
    -> potvrdi COMMIT ili poništi ROLLBACK
```

`INSERT`, `UPDATE` i `DELETE` mogu biti ograničeni stranim ključem, `NOT NULL`, `UNIQUE`, `CHECK` i drugim pravilima šeme.

---

### 1.1 Šta znači DML

DML je skraćenica za **Data Manipulation Language**. To su SQL naredbe koje dodaju, menjaju ili uklanjaju podatke.

Najvažniji primeri za ovu lekciju:

- `INSERT`;
- `UPDATE`;
- `DELETE`.

`DDL` iz prethodne lekcije, kao `CREATE TABLE` i `ALTER TABLE`, menja strukturu šeme. DML menja podatke unutar već postojeće šeme.

Ne treba pomešati:

| Operacija      | DML/DDL | Šta ostaje                         |
| -------------- | ------- | ---------------------------------- |
| `INSERT`       | DML     | tabela ostaje, dodaje se red       |
| `UPDATE`       | DML     | tabela ostaje, menja se red        |
| `DELETE`       | DML     | tabela ostaje, redovi se uklanjaju |
| `CREATE TABLE` | DDL     | tabela i njena šema nastaju        |
| `DROP TABLE`   | DDL     | tabela i njeni redovi se uklanjaju |

---

### 1.2 Zašto je `WHERE` presudan

`INSERT` ne koristi `WHERE`.

`UPDATE` i `DELETE` mogu da izostave `WHERE`.

Bez `WHERE` u `UPDATE`:

```sql
UPDATE gift_cards
SET balance = 0;
```

svaka kartica dobija saldo nula.

Bez `WHERE` u `DELETE`:

```sql
DELETE FROM gift_cards;
```

svaki red se uklanja iz tabele.

Tabelu ne uklanja `DELETE`, kao što je ne uklanja ni `UPDATE`. Ako želiš da ukloniš samu šemu, koristi `DROP TABLE`.

Bezbedna rutina je:

```text
1. napiši WHERE;
2. pokreni isti SELECT;
3. proveri koje redove taj SELECT vraća;
4. pokreni UPDATE ili DELETE;
5. proveri RETURNING ili konačno stanje;
6. u rizičnoj izmeni koristi transakciju.
```

---

## 2. Priprema memorijske baze

Sve vežbe u ovoj lekciji pokreni u novoj memorijskoj bazi:

```bash
sqlite3 :memory:
```

Tada tabele postoje samo u toj SQLite konekciji.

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
    (48, 'Zoe', 'Taylor'),
    (101, 'Alex', 'Morgan');

INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 75),
    (48, 'BW-GC-0003', 25);
```

Proveri stanje strane veze:

```sql
PRAGMA foreign_keys;
```

Očekivani rezultat je `1`.

Zatim možeš proveriti početni saldo:

```sql
SELECT card_id, code, balance
FROM gift_cards
ORDER BY card_id;
```

Ovaj upit treba da pokaže kartice 0002 i 0003 sa saldom 75 i 25.

---

### 2.1 Razlika između lekcijske šeme i kasnijeg setup-a

Transkript lekcija 02 i 03 koristi kolonu `code`.

Kasniji kursni setup u folderu sa lekcijama često koristi:

```sql
card_code TEXT NOT NULL UNIQUE
```

To je promena naziva kolone i zahteva migraciju ako tabela već postoji.

U ovoj lekciji koristimo `code` dosledno sa njenim transkriptom i SQL primerom. Kasnije, kada se pređe na setup sa `card_code`, mora se uskladiti:

- naziv u šemi;
- SQL upiti;
- SQLAlchemy model;
- Pydantic/response šeme;
- postojeći podaci;
- testovi.

Samo promena stringa u Python kodu ne preimenuje postojeću SQLite kolonu.

---

## 3. `INSERT`

Osnovni oblik je:

```sql
INSERT INTO tabela (kolona_a, kolona_b)
VALUES (vrednost_a, vrednost_b);
```

Preporuka je uvek navesti spisak kolona. Na taj način redosled vrednosti ne zavisi od redosleda cele šeme.

---

### 3.1 Prodaj novu karticu

Kupac 101 kupuje novu karticu:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 100);
```

Ovaj upis:

- koristi postojeći kupac sa ID 101;
- dodaje jedinstvenu šifru;
- postavlja saldo 100;
- izostavlja `issued_on`;
- primenjuje podrazumevani datum `date('now')`.

Ako je tabela prazna pre ove vežbe i `card_id` je `INTEGER PRIMARY KEY`, SQLite može dodeliti ID 3 kada je prethodno popunjeno 2 kartice.

Nemoj tvrditi da je ID uvek 3 u svakoj postojećoj bazi. Baza može već imati podatke ili obrisane redove.

---

### 3.2 Jedna naredba i više redova

Jedna `INSERT` naredba može dodati više redova:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0005', 20),
    (48, 'BW-GC-0006', 40);
```

Svaki par zagrada u `VALUES` predstavlja jedan red.

Ako jedan red prekrši ograničenje, analiza mora uključiti konačno pravilo dijalekta i režim greške. Bez eksplicitnog `ON CONFLICT` obrađivanja:

- `NOT NULL` može odbiti upis;
- `UNIQUE` može odbiti duplikat;
- `CHECK` može odbiti negativan saldo;
- strani ključ može odbiti nepostojećeg kupca;
- podrazumevani način greške može poništiti nepotvrđenu DML naredbu.

Ne pretpostavljaj da je prvi red upisan samo zato što je drugi prekršio ograničenje.

---

### 3.3 Ograničenja se proveravaju i pri insertu

Primer nepostojećeg kupca:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (9999, 'BW-GC-0001', 50);
```

sa uključenim `PRAGMA foreign_keys=ON` treba da bude odbijen.

Negativan saldo:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0008', -10);
```

treba da bude odbijen `CHECK`-om.

Duplirana šifra:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (48, 'BW-GC-0002', 10);
```

treba da bude odbijena jedinstvenim ograničenjem.

Sve tri vrste greške mogu se maskirati u API-ju, ali u bazi ostaju važni signal i transakcijsko stanje.

---

## 4. `RETURNING`

SQLite podržava `RETURNING` od verzije 3.35.0.

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 100)
RETURNING card_id, code, issued_on;
```

Mogući rezultat u novoj memorijskoj tabeli:

```text
3 | BW-GC-0004 | 2026-12-03
```

Datum zavisi od trenutnog sistema i može biti drugačiji u drugom danu.

`RETURNING` je deo iste DML naredbe. Ne znači drugi upit i ne potvrđuje transakciju.

---

### 4.1 Šta `RETURNING` vraća

Za `INSERT` vraća vrednosti novog reda ili redova.

Za `UPDATE` vraća nove vrednosti obuhvaćenih redova.

Za `DELETE` vraća vrednosti obrisanih redova.

Ne vraća:

- staru vrednost koja je bila pre `UPDATE`;
- potvrđeno stanje cele transakcije;
- garanciju konačnosti posle kasnijeg `ROLLBACK`;
- garantisan redosled redova.

Ako se transakcija kasnije poništi:

```sql
BEGIN;
INSERT ... RETURNING ...;
ROLLBACK;
```

podaci prikazani u `RETURNING` nisu trajni.

---

### 4.2 Višeredni `INSERT` i `RETURNING`

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0005', 20),
    (48, 'BW-GC-0006', 40)
RETURNING card_id, code;
```

Mogući rezultat:

```text
4 | BW-GC-0005
5 | BW-GC-0006
```

Ovi konkretni ID-jevi zavise od prethodne sadržine tabele. Koristan je obrazac: pročitaj vraćene kolone, a redosled ne pretpostavljaj ako nije definisan i ne koristi DML kao konačni redni izveštaj.

---

### 4.3 Kada je `RETURNING` koristan

Najčešće upotrebe su:

- saznati generisani ID;
- provjeriti server default;
- vratiti novu vrednost posle `UPDATE`;
- snimiti obrisani red u aplikaciji;
- izbeći posebno `SELECT` odmah posle jedne DML naredbe;
- izgraditi API odgovor za novi resurs.

Za složeno poređenje podataka ili rangiranje koristi odvojeni `SELECT` sa `ORDER BY`.

---

## 5. `UPDATE`

Osnovni oblik je:

```sql
UPDATE tabela
SET kolona = nova_vrednost
WHERE uslov;
```

Primer za karticu 0002:

```sql
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002';
```

Izraz `balance - 20` čita trenutno stanje balansa u svakom pogođenom redu i oduzima 20.

Ako je prethodni saldo 75, novi saldo je 55.

---

### 5.1 Najpre `SELECT`, zatim isti `WHERE`

Pre izmene:

```sql
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0002';
```

Zatim proveri isti uslov u `UPDATE`:

```sql
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002';
```

Ako je `code` jedinstven, uslov obuhvata najviše jedan red.

Za red kojim upravlja primarni ključ možeš koristiti:

```sql
WHERE card_id = 2
```

ali oba prethodna upita moraju biti u istoj bazi i istoj konekciji.

---

### 5.2 Izmena više kolona

Jedan `UPDATE` može menjati više kolona:

```sql
UPDATE gift_cards
SET
    balance = 60,
    issued_on = date('2026-12-03')
WHERE code = 'BW-GC-0002';
```

Ovaj upit ne računa saldo iz prethodne vrednosti. Postavlja ga na konstantu 60.

Ako jedan izraz zavisi od druge kolone, razjasni kojim rednim pravilom baza računa rezultat i ostani u istoj konekciji.

---

### 5.3 `UPDATE` i `RETURNING`

```sql
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002'
RETURNING code, balance;
```

Rezultat je nova šifra i novi saldo:

```text
BW-GC-0002 | 55
```

Ako treba stara vrednost 75, `RETURNING` je neće vratiti sam po sebi. Potrebna je prethodna provera ili transakcioni obrazac koji čuva novu i staru vrednost.

PostgreSQL `RETURNING` takođe vraća nove vrednosti posle izmenjenih redova, ali tip i sintaksa mogu imati PostgreSQL specifike.

---

### 5.4 Ograničenja važe i pri `UPDATE`

Isti `CHECK`, `UNIQUE`, `NOT NULL` i strani ključ se primenjuju pri promeni postojeće vrednosti.

Primer odbijenog salda:

```sql
UPDATE gift_cards
SET balance = -10
WHERE code = 'BW-GC-0002';
```

`CHECK (balance >= 0)` ne dozvoljava -10.

Promena šifre u već postojeću šifru može biti odbijena `UNIQUE`.

Promena `customer_id` u nepostojeći kupac može biti odbijena stranom ključem kada je provera uključena.

---

### 5.5 Broj izmenjenih redova

SQLite CLI funkcija `changes()` vraća broj obuhvaćenih redova poslednje DML naredbe:

```sql
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002';

SELECT changes();
```

Ako je pronađen jedan red, rezultat može biti `1`.

`changes()` ne zna da li se vrednost stvarno razlikovala od stare:

```sql
UPDATE gift_cards
SET balance = 55
WHERE code = 'BW-GC-0002';

SELECT changes();
```

može vratiti `1` iako je saldo već bio `55`.

Za konačan rezultat koristi vrednosti iz `SELECT` ili `RETURNING`.

---

## 6. Najopasniji slučaj — `UPDATE` bez `WHERE`

U najopasnijem primeru:

```sql
UPDATE gift_cards
SET balance = 0
RETURNING code, balance;
```

svaka kartica dobija nula.

U memorijskoj bazi ćeš koristiti transakciju i rollback da pokažeš rizik bez trajne posledice.

---

### 6.1 Bezbedna demonstracija opasnog `UPDATE`

```sql
BEGIN;

UPDATE gift_cards
SET balance = 0
RETURNING code, balance;

SELECT card_id, code, balance
FROM gift_cards;

ROLLBACK;

SELECT card_id, code, balance
FROM gift_cards;
```

Prvo provere u okviru transakcije mogu prikazati sve salde kao nula.

Posle `ROLLBACK`:

- prethodni saldi moraju biti vraćeni;
- tabela ostaje na istom stanju kao pre demonstracije;
- nije potreban novi početni insert.

Ne izvršavaj istovremeno i `COMMIT` i `ROLLBACK` za isti `BEGIN`.

---

### 6.2 Zaštita od opasnog upita

Za svaku rizičnu izmenu:

1. napiši `WHERE`;
2. pokreni isti `SELECT`;
3. proveri broj redova;
4. pokreni `UPDATE` u transakciji;
5. proveri `RETURNING`;
6. samo kada je rezultat tačan izvrši `COMMIT`;
7. inače uradi `ROLLBACK`.

U programskom kodu ne zaboravi da se greška constraint-a mora povezati sa transakcijom i da se zatim pozove `rollback()`.

---

## 7. `DELETE`

Osnovni oblik:

```sql
DELETE FROM tabela
WHERE uslov;
```

Primer otkazivanja kartice:

```sql
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003';
```

Ova naredba uklanja red, ne tabelu.

Pre brisanja:

```sql
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0003';
```

Zatim se isti uslov koristi u `DELETE`.

---

### 7.1 `DELETE` bez `WHERE`

```sql
DELETE FROM gift_cards;
```

uklanja sve redove iz tabele.

Tabela i dalje postoji i novi redovi se mogu dodati posle toga.

Da bi se uklonila cela tabela:

```sql
DROP TABLE gift_cards;
```

`DROP TABLE` je DDL i uklanja i definiciju i podatke.

---

### 7.2 `DELETE` i `RETURNING`

```sql
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING *;
```

`*` vraća sve kolone obrisanog reda.

Mogući rezultat:

```text
2 | 48 | BW-GC-0003 | 25 | 2026-12-03
```

Ako želiš samo neke kolone:

```sql
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING card_id, code, balance;
```

`RETURNING` ne može da zameni `SELECT` koji radi složeniji izveštaj pre brisanja.

---

### 7.3 Strani ključevi i brisanje

Strani ključ može imati `ON DELETE` akciju:

| Akcija        | Posledica                                                |
| ------------- | -------------------------------------------------------- |
| `NO ACTION`   | roditelj ne može da se obriše dok zavisni redovi postoje |
| `RESTRICT`    | brisanje se odbija u situaciji zavisnih redova           |
| `CASCADE`     | zavisni redovi se takođe brišu                           |
| `SET NULL`    | zavisna FK kolona postaje `NULL`                         |
| `SET DEFAULT` | zavisna FK kolona dobija podrazumevanu vrednost          |

U ovoj lekciji brišemo zavisnu karticu iz strane tabele, pa druge redove ne treba brisati.

Ako brišeš kupca, moraš razmisliti da li će se kartice obrisati, postaviti na `NULL`, ograničiti ili arhivirati.

---

## 8. `RETURNING` i transakcije

| Koncept     | Uloga                            |
| ----------- | -------------------------------- |
| `RETURNING` | vraća obradene DML redove        |
| `COMMIT`    | potvrđuje transakciju            |
| `ROLLBACK`  | poništava nepotvrđene promene    |
| `SELECT`    | čita podatke pre ili posle DML-a |

Primer demonstracije brisanja u memoriji:

```sql
BEGIN;

DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING *;

SELECT card_id, code
FROM gift_cards
WHERE code = 'BW-GC-0003';

ROLLBACK;
```

Posle `ROLLBACK`, kartica mora ponovo postojati ako nije bila trajno obrisana pre transakcije.

Tačan SQL iza naziva je:

```sql
ROLLBACK;
```

`ROLLBACK` je tačan naziv SQLite naredbe. Ne koristi se `ROLLACK`.

---

## 9. PostgreSQL razlike

Oba sistema imaju DML i `RETURNING`, ali šema i generisanje tipova nisu ista.

| Tema                   | SQLite                                      | PostgreSQL                                          |
| ---------------------- | ------------------------------------------- | --------------------------------------------------- |
| `INSERT ... RETURNING` | podržano od 3.35.0                          | podržano u modernim verzijama                       |
| `UPDATE ... RETURNING` | vraća nove vrednosti obuhvaćenih redova     | vraća nove redne vrednosti                          |
| `DELETE ... RETURNING` | vraća obrisane redove                       | vraća obrisane redove                               |
| Automatski ID          | `INTEGER PRIMARY KEY` rowid obrazac         | `IDENTITY`, sekvenca ili drugi tip                  |
| Novac                  | `REAL` je približan                         | `NUMERIC(p,s)` je tačan decimalni tip               |
| Strani ključ           | uključen `PRAGMA foreign_keys` po konekciji | server obrađuje FK definiciju                       |
| Brojanje               | SQLite CLI `changes()`                      | PostgreSQL command tag i SQLAlchemy cursor metadata |
| Transakcije            | fajlna baza i model konekcije               | serverske transakcije i MVCC                        |

Tipični PostgreSQL ekvivalent za poklon-karticu je:

```sql
CREATE TABLE gift_cards (
    card_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT NOT NULL
        REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance NUMERIC(12, 2) NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on DATE NOT NULL DEFAULT CURRENT_DATE
);
```

Ovde se novac čuva kao `NUMERIC`, a datum kao `DATE`. To nije doslovno isto kao SQLite `REAL` i `TEXT`.

---

### 9.1 SQLAlchemy koristi isti koncept

SQLAlchemy Core DML izrazi imaju isti osnovni oblik:

```python
insert(GiftCard)
update(GiftCard)
delete(GiftCard)
```

SQLAlchemy dodaje:

```python
.returning(GiftCard.card_id, GiftCard.code)
```

i generiše SQL u skladu sa aktivnim dijalektom.

To ne znači da isti model ima ista ograničenja u svim bazama. Tip, ID, constraint i server default moraju se posebno proveriti u PostgreSQL šemi.

---

## 10. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 Core pristup je pogodan za eksplicitno `INSERT ... RETURNING`, `UPDATE ... RETURNING` i `DELETE ... RETURNING`.

---

### 10.1 `INSERT` sa SQLAlchemy Core

```python
from sqlalchemy import insert

statement = (
    insert(GiftCard)
    .values(
        customer_id=101,
        code="BW-GC-0004",
        balance=100,
    )
    .returning(
        GiftCard.card_id,
        GiftCard.code,
        GiftCard.issued_on,
    )
)

with Session(engine) as session:
    result = session.execute(statement).one()
    print(result)
    session.commit()
```

Za više redova:

```python
statement = (
    insert(GiftCard)
    .values(
        [
            {"customer_id": 12, "code": "BW-GC-0005", "balance": 20},
            {"customer_id": 48, "code": "BW-GC-0006", "balance": 40},
        ]
    )
    .returning(GiftCard.card_id, GiftCard.code)
)
```

---

### 10.2 `INSERT` kroz ORM objekat

```python
gift_card = GiftCard(
    customer_id=101,
    code="BW-GC-0004",
    balance=100,
)

with Session(engine) as session:
    session.add(gift_card)
    session.commit()
    print(gift_card.card_id)
```

`session.add()` registruje objekat za praćenje.

`session.commit()` prvo obavlja flush, pa potvrđuje transakciju.

Ako moraš eksplicitno čitati vraćene kolone u Core zapisu, koristi `insert(...).returning(...)`.

---

### 10.3 `UPDATE` sa SQLAlchemy Core

Najpre pronađi red:

```python
from sqlalchemy import select

select_statement = select(GiftCard).where(
    GiftCard.code == "BW-GC-0002"
)
```

Zatim izvrši promenu:

```python
from sqlalchemy import update

statement = (
    update(GiftCard)
    .where(GiftCard.code == "BW-GC-0002")
    .values(balance=GiftCard.balance - 20)
    .returning(GiftCard.code, GiftCard.balance)
)

with Session(engine) as session:
    print(session.execute(statement).all())
    session.commit()
```

`WHERE` mora ostati isti kao u prethodnoj proveri.

---

### 10.4 `UPDATE` kroz ORM

```python
with Session(engine) as session:
    gift_card = session.scalars(
        select(GiftCard).where(GiftCard.code == "BW-GC-0002")
    ).one_or_none()

    if gift_card is None:
        raise LookupError("Kartica nije pronađena")

    gift_card.balance -= 20
    session.commit()
```

SQLAlchemy Unit of Work prati promenu atributa i pri flush-u šalje `UPDATE`.

`session.commit()` je obavezan da bi se transakcija potvrdila. `flush()` šalje promene u aktivnoj transakciji, ali ih ne mora potvrditi.

---

### 10.5 Opasni `UPDATE` i rollback u SQLAlchemy-ju

```python
from sqlalchemy import update

with Session(engine) as session:
    statement = (
        update(GiftCard)
        .values(balance=0)
        .returning(GiftCard.code, GiftCard.balance)
    )

    print(session.execute(statement).all())
    session.rollback()
```

Bez `commit()`, rezultat se može prikazati u otvorenoj transakciji, a `rollback()` vraća podatke na prethodno stanje.

---

### 10.6 `DELETE` sa SQLAlchemy Core

```python
from sqlalchemy import delete

statement = (
    delete(GiftCard)
    .where(GiftCard.code == "BW-GC-0003")
    .returning(
        GiftCard.card_id,
        GiftCard.code,
        GiftCard.balance,
    )
)

with Session(engine) as session:
    print(session.execute(statement).all())
    session.commit()
```

Bez `WHERE`:

```python
delete(GiftCard)
```

obrađuje sve redove u tabeli. Zato ga ne koristiš kao slučajnu operaciju u produkcionoj ruti.

---

### 10.7 `DELETE` ORM objekta

```python
with Session(engine) as session:
    gift_card = session.scalars(
        select(GiftCard).where(GiftCard.code == "BW-GC-0003")
    ).one_or_none()

    if gift_card is not None:
        session.delete(gift_card)
        session.commit()
```

`session.delete()` označava objekat za brisanje.

`commit()` obavlja flush i potvrđuje transakciju.

Za `DELETE ... RETURNING` Core izraz daje eksplicitan rezultat obrisanog reda.

---

## 11. Vežbe

Sve vežbe pokreni u memorijskoj bazi.

---

### 11.1 Višeredni `INSERT`

Napiši i pokreni:

```sql
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0005', 20),
    (48, 'BW-GC-0006', 40)
RETURNING card_id, code;
```

Zatim proveri:

```sql
SELECT card_id, code, balance
FROM gift_cards
WHERE code IN ('BW-GC-0005', 'BW-GC-0006')
ORDER BY code;
```

---

### 11.2 `UPDATE` sa izračunom

Prvo pronađi karticu:

```sql
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0002';
```

Zatim oduzmi 20:

```sql
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002'
RETURNING code, balance;
```

Ako je saldo pre upita 75, rezultat je 55.

---

### 11.3 Opasni `UPDATE` u transakciji

Pokreni ceo blok:

```sql
BEGIN;

UPDATE gift_cards
SET balance = 0
RETURNING code, balance;

SELECT card_id, code, balance
FROM gift_cards;

ROLLBACK;

SELECT card_id, code, balance
FROM gift_cards;
```

Poslednji upit mora potvrditi da su prethodni saldi vraćeni.

---

### 11.4 `DELETE` sa `RETURNING`

Otkaži karticu:

```sql
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING card_id, code, balance;
```

Zatim proveri da red više ne postoji:

```sql
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0003';
```

---

### 11.5 SQLAlchemy vežba

Izvršivi zadatak treba da:

1. kreira kupce u memoriji;
2. napravi početne kartice;
3. doda novu karticu sa `insert(...).returning(...)`;
4. oduzme 20 sa `update(...).returning(...)`;
5. demonstrira opasan update bez `WHERE` i pozove `rollback()`;
6. obriše karticu sa `delete(...).returning(...)`;
7. ispiše konačne podatke.

Rešenja:

- [SQL vežba za lekciju 03](../playground/sql/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.sql)
- [SQLAlchemy vežba za lekciju 03](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.py)

---

## 12. Samoprovjera

Odgovori bez gledanja rešenja:

1. Kada koristiš `INSERT`, `UPDATE` i `DELETE`?
2. Zašto `UPDATE` i `DELETE` moraju imati precizan `WHERE`?
3. Šta `RETURNING` vraća posle `INSERT`, `UPDATE` i `DELETE`?
4. Koju staru vrednost `RETURNING` ne vraća posle `UPDATE`?
5. Kako transakcija štiti opasan `UPDATE`?
6. Kada se koristi `COMMIT`, a kada `ROLLBACK`?
7. Zašto `DROP TABLE` nije isto kao `DELETE FROM tabela`?
8. Kako SQLAlchemy 2.0 zapisuje isti DML?
9. Koja je razlika između SQLite `INTEGER PRIMARY KEY` i PostgreSQL identity ključa?
10. Kako se `REAL` novac razlikuje od PostgreSQL `NUMERIC`?

---
