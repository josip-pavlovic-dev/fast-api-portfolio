# 06 - Transakcije: `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`

## Cilj lekcije

Brightwater želi da izvede više povezanih promena nad poklon-karticama kao jednu celinu.

U ovoj lekciji učiš:

- šta je transakcija i zašto nije isto što i jedna SQL naredba;
- kako `BEGIN`, `COMMIT` i `ROLLBACK` određuju granicu nepotvrđenog i trajnog rada;
- kako auto-commit radi u SQLite-u;
- šta su ACID svojstva;
- kako `SAVEPOINT` omogućava poništavanje samo dela transakcije;
- kako se transakcija koristi u SQLAlchemy 2.0 `Connection` i `Session` API-ju;
- koje razlike postoje u konkurentnosti i izolaciji u PostgreSQL-u.

Prethodna lekcija: [05 - `ALTER TABLE`, `DROP TABLE` i generisane kolone](./05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md).

Sledeća lekcija: `07 - Views i triggers`.

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/29_transactions_terminal.sql).

---

## 1. Šta je transakcija

**Transakcija** je logička celina jedne ili više DML izmena.

Tipični tok je:

```text
BEGIN
    -> DML izmena 1
    -> DML izmena 2
COMMIT
    -> obe promene postaju trajne

ili

ROLLBACK
    -> obe promene se poništavaju
```

Transakcija ne znači da se program automatski zaustavlja kada jedna SQL naredba padne.

Znači da aplikacija mora jasno da odluči:

- da li se sve ranije i kasnije promene potvrđuju;
- da li se sve promene poništavaju;
- da li se poništava samo deo posle savepointa.

---

### 1.1 Transakcija nije samo `BEGIN`

Ako otvorimo transakciju i izađemo iz programa bez `COMMIT` ili `ROLLBACK`, ponašanje zavisi od klijenta i zatvaranja konekcije.

SQLite i SQLAlchemy uglavnom tretiraju nepotvrđene promene tako da se ne čuvaju kao trajni rezultat nakon zatvaranja transakcije ili sesije bez potvrde.

Ipak, pravilo za aplikacijski kod je jasnije:

```text
svaka otvorena transakcija mora imati plan:
    -> COMMIT pri uspehu
    -> ROLLBACK pri grešci
```

Ne ostavljaj otvorenu transakciju jer nećeš ostaviti sesiju.

---

### 1.2 Primjer dvokoračne transakcije

Zamisli da Brightwater menja dve kartice:

```sql
BEGIN;

UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';

UPDATE gift_cards
SET balance = balance + 500
WHERE code = 'BW-GC-0004';

COMMIT;
```

Ako drugi update padne:

```sql
ROLLBACK;
```

onda se i prvi update vraća.

To je atomarnost: dva povezana DML koraka nisu potvrđeni jedan bez drugog.

---

## 2. ACID

ACID opisuje ponašanje transakcije:

| Svojstvo    | Srpski naziv   | Šta znači u praksi                                               |
| ----------- | -------------- | ---------------------------------------------------------------- |
| Atomicity   | atomarnost     | promena je celina: sve potvrđeno ili sve poništeno               |
| Consistency | konzistentnost | ograničenja i pravila šeme moraju ostati zadovoljna              |
| Isolation   | izolacija      | paralelne transakcije ne vide nepotvrđene međukorake bez pravila |
| Durability  | trajnost       | uspešno potvrđena promena ostaje trajna u skladu sa sistemom     |

ACID nije zamena za validaciju poslovnog pravila.

Primer:

```text
saldo ne može biti negativan
```

može se izraziti sa `CHECK (balance >= 0)`.

Primer:

```text
jedna stavka se ne sme obrisati dve puta
```

može se izraziti u aplikacionoj logici i/ili transakcijskim lockovima.

SQLite i aplikacija moraju zajedno zaštiti pravilo koje nije opisano u šemi.

---

## 3. `BEGIN`

`BEGIN` započinje eksplicitnu transakciju na toj konekciji:

```sql
BEGIN;
```

Primer:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen';

SELECT code, status
FROM gift_cards;
```

Ista konekcija može videti nepotvrđene izmene.

Druga konekcija ne mora videti isto stanje do commit-a i zavisno od režima lockovanja.

---

### 3.1 Režimi `BEGIN`

SQLite poznaje:

```sql
BEGIN DEFERRED;
BEGIN IMMEDIATE;
BEGIN EXCLUSIVE;
```

Objašnjenje:

| Režim       | Mentalni model                                                                   |
| ----------- | -------------------------------------------------------------------------------- |
| `DEFERRED`  | čitanje i pisanje lock se postavlja kada se transakcija u stvari treba promeniti |
| `IMMEDIATE` | transakcija ranije zahteva pravo pisanja                                         |
| `EXCLUSIVE` | jača lock/zaključana kontrola nad bazom                                          |

Za osnovnu kursnu transakciju obično koristiš:

```sql
BEGIN;
```

i kasnije razdvojene update transakcije. Detaljan lock režim učićemo kasnije u lekciji o administaciji i konkurentnosti.

---

### 3.2 Jedna ili više DML izjava

Transakcija može sadržati:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen'
WHERE code = 'BW-GC-0002';

INSERT INTO audit_log (table_name, action)
VALUES ('gift_cards', 'freeze');

COMMIT;
```

Ako `audit_log` ne postoji ili insert padne:

- status promena je u istoj transakciji;
- `ROLLBACK` poništava i status i audit upis;
- `COMMIT` ne sme da se pozove ako nema validnog drugog koraka.

---

## 4. `COMMIT`

`COMMIT` potvrđuje transakciju:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen'
WHERE code = 'BW-GC-0002';

COMMIT;
```

Posle commit-a:

- nepoticane izmene postaju potvrđene;
- `ROLLBACK` više ne može da poništi isti commit;
- druge konekcije mogu posle lock-a videti potvrđene podatke.

`COMMIT` nije isto što i samo izvršavanje `UPDATE` u auto-commit transakciji.

---

### 4.1 DB Browser i GUI alati

DB Browser može prikazati `commit pending` kako korisnički status, pa se:

- Write Changes ponaša kao potvrda;
- Revert Changes ponaša kao poništavanje;
- zatvaranje uređivača može da pokaže nepotvrđenu izmenu.

Nije sigurnosno pravilo da je svaki grafik vidljiv u GUI-u potvrđen u bazi.

---

## 5. `ROLLBACK`

`ROLLBACK` poništava sve promene tekuće transakcije:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen';

ROLLBACK;
```

Posle rollback-a:

- svi update, insert i delete u toj transakciji nestaju;
- prethodno stanje je vraćeno;
- transakcija je završena.

---

### 5.1 Opasni update bez WHERE

Najpre bez commit-a:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen';

SELECT code, status
FROM gift_cards;
```

Sve kartice mogu biti zamrznute u ovoj transakciji.

Zatim:

```sql
ROLLBACK;
```

vrati sve kartice na prethodno stanje.

Bez `BEGIN`, isti update može postati implicitna potvrđena transakcija.

---

### 5.2 Greška i rollback

SQLite može odbiti naredbu bez zatvaranja cele transakcije.

Primer:

```sql
BEGIN;

UPDATE gift_cards
SET balance = -10
WHERE code = 'BW-GC-0002';

ROLLBACK;
```

Ako `UPDATE` padne na `CHECK`:

- prvi promenjeni red u transakciji može ostati bez potvrde;
- `ROLLBACK` poništava celu transakciju;
- nije dovoljno samo ponovo pokrenuti sledeći upit.

U SQLAlchemy 2.0:

```python
try:
    ...
except IntegrityError:
    session.rollback()
```

`session.rollback()` završi i očisti aktivnu transakciju.

---

## 6. Autocommit i implicitna transakcija

Kada ne otvoriš eksplicitni `BEGIN`, pojedinačna uspešna DML naredba obično radi u implicitnoj transakciji:

```sql
UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';
```

Nakon uspeha promena se obično potvrđuje odmah.

To se zove:

- implicitna transakcija;
- pojedinačna auto-commit naredba;
- autocommit ponašanje;
- implicitna potvrda u baznom jeziku.

SQLAlchemy 2.0 ne podrazumeva da je svaka `Connection.execute()` automatski `COMMIT`.

SQLAlchemy ima transakcijski kontekst:

```python
with engine.begin() as connection:
    connection.execute(...)
```

pri uspehu automatski commit.

Ako izađe izuzetak iz bloka:

```python
rollback
```

se očekuje umesto commit-a.

---

### 6.1 Kada je jedna izjava dovoljna

Auto-commit je primeren za jednu izolovanu DML operaciju:

```sql
UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';
```

samo ako se ne moraju istovremeno potvrđivati povezane izmene.

Za dve povezane promenе:

```text
promena salda
promena audit loga
```

koristi transakciju.

---

## 7. Atomicity i više tabela

Primer proste kontrole:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen'
WHERE code = 'BW-GC-0002';

INSERT INTO audit_log (table_name, action)
VALUES ('gift_cards', 'freeze');

COMMIT;
```

Ako audit insert padne:

```sql
ROLLBACK;
```

status se vraća na prethodnu vrednost.

Transakcija ne može sama da otkrije poslovnu grešku koja nije izrečena u baznoj šemi.

Primer:

```text
freeze status mora biti eksplicitno validiran
```

zahteva `CHECK`, Pydantic validaciju ili aplikacionu logiku.

---

## 8. `SAVEPOINT`

**SAVEPOINT** je čvor u okviru otvorene transakcije.

Primer:

```sql
BEGIN;

UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';

SAVEPOINT before_topup;

UPDATE gift_cards
SET balance = balance + 500
WHERE code = 'BW-GC-0004';

ROLLBACK TO before_topup;

COMMIT;
```

Ponašanje:

- prvi update ostaje u transakciji;
- drugi update posle savepointa se poništava;
- `COMMIT` potvrđuje prvi update;
- druga kartica ostaje na prethodnom saldu.

---

### 8.1 Razlika između savepoint rollback i celog rollback-a

| Operacija                  | Šta se poništava                       |
| -------------------------- | -------------------------------------- |
| `ROLLBACK TO before_topup` | sve promene posle tog savepointa       |
| `ROLLBACK`                 | sve promene cele transakcije           |
| `COMMIT`                   | sve preostale promene cele transakcije |

Savepoint ne potvrđuje niti commit-uje ceo posao.

Nakon `ROLLBACK TO` možeš nastaviti sa novim izmenama u istoj transakciji.

Savepoint može biti uklonjen:

```sql
RELEASE before_topup;
```

`RELEASE` ne vrši `COMMIT` cele transakcije. Samo više ne postoji taj savepoint.

---

### 8.2 Primer dva koraka

```sql
BEGIN;

UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';

SAVEPOINT before_second_card;

UPDATE gift_cards
SET balance = balance + 500
WHERE code = 'BW-GC-0004';

ROLLBACK TO before_second_card;

COMMIT;
```

Rezultat:

- kartica 0002 dobija 25;
- kartica 0004 ostaje na prethodnom stanju;
- drugi update nije postao trajno deo transakcije.

Da bi se poništila i kartica 0002, koristiš `ROLLBACK` cele transakcije umesto `ROLLBACK TO`.

---

## 9. SQLAlchemy `engine.begin()`

SQLAlchemy 2.0 transakcijski obrazac je:

```python
from sqlalchemy import text

with engine.begin() as connection:
    connection.execute(
        text(
            """
            UPDATE gift_cards
            SET balance = balance + 25
            WHERE code = :code
            """
        ),
        {"code": "BW-GC-0002"},
    )
```

Ako iz blok izađe normalno:

```text
COMMIT
```

Ako izađe izuzetak:

```text
ROLLBACK
```

Ovo ne zamenjuje eksplicitni SQL za transakciju u logici:

- `text()` parametar je vezana vrednost;
- transakcijski blok je Python granica;
- izuzetak mora izaći iz bloka da se pokrene rollback.

---

## 10. SQLAlchemy savepoint

SQLAlchemy Connection može napraviti nested transakciju:

```python
with engine.begin() as connection:
    connection.execute(
        text(
            """
            UPDATE gift_cards
            SET balance = balance + 25
            WHERE code = :code
            """
        ),
        {"code": "BW-GC-0002"},
    )

    nested = connection.begin_nested()

    connection.execute(
        text(
            """
            UPDATE gift_cards
            SET balance = balance + 500
            WHERE code = :code
            """
        ),
        {"code": "BW-GC-0004"},
    )

    nested.rollback()
```

Kada se nested transakcija završi sa rollback:

- drugi update je poništen;
- prvi update ostaje u spoljnjoj transakciji;
- spoljnji `engine.begin()` može commit-ovati prvi update.

Savepoint nije cela transakcija.

---

### 10.1 SQLAlchemy `Session.begin_nested()`

SQLAlchemy ORM može napraviti savepoint:

```python
with Session(engine) as session:
    with session.begin():
        card_0002 = session.scalars(
            select(GiftCard).where(GiftCard.code == "BW-GC-0002")
        ).one()
        card_0002.balance += 25

        with session.begin_nested():
            card_0004 = session.scalars(
                select(GiftCard).where(GiftCard.code == "BW-GC-0004")
            ).one()
            card_0004.balance += 500

            # U realnom kodu ovde se desi situacija koja zahteva
            # rollback samo ovog nested dela.
```

Nakon ovog bloka, ORM i session flush od luke do savepointa moraju biti eksplicitni u realnom programu.

Najjednostavniji prateći obrazac je da nested savepoint ima opravdan izuzetak ili da se eksplicitno pozove `nested.rollback()`.

---

## 11. Transakcije i lockovi

Lock i transakcija nisu isto:

| Pojam       | Pitanje                                         |
| ----------- | ----------------------------------------------- |
| Transakcija | Šta postaje jedan potvrđeni posao?              |
| Lock        | Ko može da čita ili piše resurs u trenutku?     |
| Commit      | Kada se promene smatraju trajnim?               |
| Rollback    | Kada se promene poništavaju?                    |
| Savepoint   | Koji deo unutar transakcije može da se poništi? |

SQLite je serverless i koristi fajlno zaključavanje.

Tipičan problem:

```text
database is locked
```

može značiti da druga konekcija ima aktivno pisanje ili lock.

Ne znači da je SQL sintaksa pogrešna.

---

### 11.1 Zašto su kratke transakcije bolje

Čuva transakciju kratkom:

- ne pozivaj korisnički interfejs tokom otvorenog locka;
- ne čekaj dalji API poziv dok je write transakcija otvorena;
- ne pokreći duže čitanje dok su izmene nepotvrđene;
- prvo proveri podatke koji treba da se promene;
- odmah uradi commit ili rollback posle ograničenog bloka.

Kratka transakcija smanjuje vreme locka i konflikt.

---

## 12. PostgreSQL razlike

Koncepti `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT` postoje u oba sistema.

| Pojam         | SQLite                                | PostgreSQL                      |
| ------------- | ------------------------------------- | ------------------------------- |
| Početak       | `BEGIN`                               | `BEGIN` ili `START TRANSACTION` |
| Commit        | `COMMIT`                              | `COMMIT`                        |
| Rollback      | `ROLLBACK`                            | `ROLLBACK`                      |
| Savepoint     | `SAVEPOINT`, `ROLLBACK TO`, `RELEASE` | ista generalna sintaksa         |
| Konkurentnost | fajlno zaključavanje i jedan pisac    | MVCC i server lockovi           |
| Izolacija     | praktična ograničenija                | više izolacionih nivoa          |
| Konekcije     | otvorene lokalno/procesno             | mrežni server i connection pool |

SQLAlchemy API ostaje sličan:

```python
with engine.begin() as connection:
    ...

with Session(engine) as session:
    with session.begin():
        ...
```

Ali konkretnu vidljivost paralelnih transakcija moraš proveriti u PostgreSQL isolation level-u i MVCC pravilima.

---

## 13. Vežbe

Sve vežbe pokreni u memorijskoj ili probnoj bazi.

---

### 13.1 Mistake i rollback

Napravi probnu tabelu:

```sql
CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'Active'
);

INSERT INTO gift_cards (code, balance)
VALUES
    ('BW-GC-0002', 40),
    ('BW-GC-0004', 100);
```

Izvrši opasnu izmenu u transakciji:

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen';

SELECT code, status
FROM gift_cards;

ROLLBACK;

SELECT code, status
FROM gift_cards;
```

Drugi upit mora pokazati `Active` za obe kartice.

---

### 13.2 Ispravna izmena i commit

```sql
BEGIN;

UPDATE gift_cards
SET status = 'Frozen'
WHERE code = 'BW-GC-0002';

SELECT code, status
FROM gift_cards;

COMMIT;

SELECT code, status
FROM gift_cards;
```

Posle commit-a, kartica 0002 mora ostati zamrznuta.

---

### 13.3 Savepoint

```sql
BEGIN;

UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';

SAVEPOINT before_topup;

UPDATE gift_cards
SET balance = balance + 500
WHERE code = 'BW-GC-0004';

ROLLBACK TO before_topup;

COMMIT;

SELECT code, balance
FROM gift_cards;
```

Kartica 0002 mora dobiti 25.

Kartica 0004 mora ostati na prethodnom saldu.

---

### 13.4 Delete i rollback

```sql
BEGIN;

DELETE FROM gift_cards;

SELECT COUNT(*) AS remaining
FROM gift_cards;

ROLLBACK;

SELECT COUNT(*) AS remaining
FROM gift_cards;
```

Prvi broj mora biti 0 u otvorenoj transakciji.

Posle rollback-a broj mora biti 2 u novoj memorijskoj bazi.

---

### 13.5 SQLAlchemy vežba

Izvršivi zadatak treba da:

1. napravi dva gift card redova u memorijskoj tabeli;
2. pokrene `engine.begin()` i doda +25 prvoj kartici;
3. otvori `begin_nested()` pre drugog upita;
4. doda +500 drugoj kartici;
5. rollback-uje nested savepoint;
6. commit-uje prvi update;
7. demonstrira delete sa rollback-om;
8. ispiše konačno stanje.

Rešenja:

- [SQL vežba za lekciju 06](../playground/sql/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.sql)
- [SQLAlchemy vežba za lekciju 06](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.py)

---

## 14. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta je transakcija i zašto se koristi?
2. Šta razlikuje `COMMIT` od `ROLLBACK`?
3. Šta je implicitna/autocommit transakcija?
4. Kada se koristi `SAVEPOINT`?
5. Šta poništava `ROLLBACK TO`, a šta cela `ROLLBACK`?
6. Kako SQLAlchemy `engine.begin()` koristi commit i rollback?
7. Kako se `begin_nested()` razlikuje od spoljne transakcije?
8. Zašto su kratke transakcije bolje od dugih?
9. Kako se lock razlikuje od transakcije?
10. Kako se isti transakcioni koncept prenosi na PostgreSQL?

---
