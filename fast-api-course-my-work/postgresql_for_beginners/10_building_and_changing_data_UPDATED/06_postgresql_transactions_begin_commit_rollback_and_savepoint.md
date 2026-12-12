# 06 — Transakcije: `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT` u PostgreSQL-u

## Cilj lekcije

Prenos novca između dva računa menja najmanje dva reda: jedan saldo se umanjuje, drugi uvećava, a često treba upisati i evidenciju prenosa. Transakcija povezuje te korake tako da se svi potvrde zajedno ili se svi ponište.

SQLite polazna tačka je [lekcija 06](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md), njen [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT_transcript.txt), [SQL vežba](../../sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.sql) i [SQLAlchemy primer](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.py). PostgreSQL koristi iste osnovne SQL naredbe, ali se ponašanje grešaka, konkurentnost, izolacija i upravljanje transakcijama razlikuju od SQLite-a.

## 1. Šta je transakcija?

**Transakcija** je logička celina jedne ili više naredbi nad bazom. Transakcija koja se potvrdi čini svoje promene vidljivim i trajnim prema pravilima servera; transakcija koja se poništi odbacuje svoje nepotvrđene promene. Ključna garancija je **atomarnost**: povezane promene ne ostaju delimično primenjene kao da su završena poslovna operacija.

Prenos `20.00` između dva probna računa može se prikazati ovako:

```text
BEGIN
    umanji saldo izvora
    uvećaj saldo odredišta
    upiši evidenciju prenosa
COMMIT
```

Ako se druga ili treća naredba ne uspešno završi, aplikacija mora odlučiti da poništi transakciju ili da se oporavi do prethodnog `SAVEPOINT`-a. Sam `BEGIN` ne potvrđuje promene, a samo uspešan `UPDATE` ne dokazuje da je ceo prenos uspeo.

Transakcije su vezane za jednu konekciju. Sve naredbe koje treba da budu deo iste transakcije moraju se izvršiti na istoj PostgreSQL sesiji; otvaranje druge konekcije ne nastavlja prvu transakciju.

```mermaid
flowchart TD
    A["BEGIN"] --> B["Umanji saldo izvora"]
    B --> C["Uvećaj saldo odredišta"]
    C --> D["Upiši evidenciju"]
    D --> E{"Da li je ceo posao uspešan?"}
    E -->|"da"| F["COMMIT: potvrdi sve korake"]
    E -->|"ne"| G["ROLLBACK: poništi celu transakciju"]
    C --> H["SAVEPOINT pre opcionalnog koraka"]
    H --> I["Izvrši opcionalni korak"]
    I --> J["ROLLBACK TO: poništi samo taj deo"]
    J --> F
```

## 2. `BEGIN`, `COMMIT` i `ROLLBACK`

`BEGIN` započinje eksplicitni transakcijski blok na konekciji:

```sql
BEGIN;

UPDATE lesson06_accounts
SET balance = balance - 20.00
WHERE account_code = 'BW-AC-001';

UPDATE lesson06_accounts
SET balance = balance + 20.00
WHERE account_code = 'BW-AC-002';

COMMIT;
```

`COMMIT` potvrđuje sve preostale promene u transakciji. Ako posao treba u potpunosti poništiti, umesto `COMMIT` izvrši `ROLLBACK`:

```sql
BEGIN;

UPDATE lesson06_accounts
SET balance = balance - 10.00
WHERE account_code = 'BW-AC-001';

ROLLBACK;
```

Nakon `ROLLBACK`-a račun ostaje na prethodnom saldu, a svaka druga izmena urađena u istoj transakciji takođe se poništava. `ROLLBACK` ne može da poništi promene koje su već potvrđene ranijim `COMMIT`-om.

U PostgreSQL-u i `BEGIN` i `START TRANSACTION` započinju transakcijski blok. U običnom režimu rada server svaku naredbu izvršava u transakciji: ako klijent ne započne eksplicitni blok, naredba se ponaša kao sopstvena implicitna transakcija koja se nakon uspeha potvrđuje. To nije isto što i bezuslovno automatsko potvrđivanje SQLAlchemy poziva: SQLAlchemy 2.0 normalno započinje transakciju po potrebi, ali je ne potvrđuje samo zato što je `execute()` uspeo.

### 2.1 `psql` autocommit nije SQLAlchemy autocommit

`psql` po podrazumevanom podešavanju radi u režimu autocommit-a na nivou klijenta: naredba koja nije unutar eksplicitnog `BEGIN` bloka završi se u svojoj implicitnoj transakciji. `psql` opcija utiče na to kako klijent grupiše naredbe; ona ne znači da PostgreSQL može da potvrdi samo polovinu eksplicitne transakcije.

SQLAlchemy koristi **autobegin**: prva naredba na `Connection`-u ili `Session`-u započinje transakciju kada je potrebna. Posle `commit()` ili `rollback()` objekat se može koristiti za novu transakciju, ali naredbe u standardnom DBAPI režimu nisu trajno potvrđene dok se transakcija ne potvrdi. Uvek proveri da li tvoj Python blok eksplicitno upravlja granicom transakcije.

## 3. Više tabela, jedan poslovni posao

Pored salda, prenos obično treba da upiše evidenciju. Sve tri promene treba da dele istu transakciju:

```sql
BEGIN;

UPDATE lesson06_accounts
SET balance = balance - 20.00
WHERE account_code = 'BW-AC-001';

UPDATE lesson06_accounts
SET balance = balance + 20.00
WHERE account_code = 'BW-AC-002';

INSERT INTO lesson06_transfers (
    source_account_id,
    destination_account_id,
    amount
)
SELECT source.account_id, destination.account_id, 20.00
FROM lesson06_accounts AS source
JOIN lesson06_accounts AS destination
    ON destination.account_code = 'BW-AC-002'
WHERE source.account_code = 'BW-AC-001';

COMMIT;
```

U izolovanoj vežbi računi i njihove početne vrednosti postoje unapred. U stvarnoj aplikaciji moraš proveriti i poslovne uslove: da su pronađeni očekivani računi, da izvor ima dovoljno sredstava, da su ažurirana tačno očekivana dva računa i da je evidencija upisana. `CHECK`, strani ključevi i druge constraint provere štite integritet podataka, ali ne zamenjuju proveru da je poslovni posao kompletan.

## 4. Greška i stanje transakcije

PostgreSQL ima važnu osobinu: kada naredba izazove grešku unutar aktivnog transakcijskog bloka, transakcija prelazi u **aborted** stanje. Dok se blok ne poništi ili ne vrati do savepoint-a, naredni upiti ne mogu normalno da nastave rad:

```text
BEGIN
UPDATE ...                 -- uspešno
INSERT ...                 -- greška ograničenja
SELECT ...                 -- odbijeno: transakcija je u aborted stanju
ROLLBACK                   -- vrati sesiju u upotrebljivo stanje
```

Poruka `current transaction is aborted, commands ignored until end of transaction block` znači da prethodna naredba nije uspela i da transakcija i dalje čeka `ROLLBACK` ili `ROLLBACK TO SAVEPOINT`. Nemoj ignorisati prvobitnu grešku, niti pokušavati da nastaviš kao da je upis uspeo.

Ako se greška desila posle savepoint-a, `ROLLBACK TO SAVEPOINT` poništava deo transakcije od te oznake i vraća transakciju u upotrebljivo stanje. Bez savepoint-a moraš da poništiš celu transakciju. Namerno neuspešan SQL u interaktivnoj demonstraciji može zaustaviti `psql` skriptu kada je uključen `ON_ERROR_STOP`; izvršna SQL vežba zato koristi uspešne rollback primere, a Python primer bezbedno obrađuje očekivano `CHECK` kršenje unutar savepoint-a.

## 5. `SAVEPOINT` — poništi samo deo transakcije

**Savepoint** je oznaka unutar već otvorene transakcije. Ako je opciona promena pogrešna, možeš se vratiti do oznake i zadržati ranije promene:

```sql
BEGIN;

UPDATE lesson06_accounts
SET balance = balance - 20.00
WHERE account_code = 'BW-AC-001';

UPDATE lesson06_accounts
SET balance = balance + 20.00
WHERE account_code = 'BW-AC-002';

SAVEPOINT before_optional_bonus;

UPDATE lesson06_accounts
SET balance = balance + 5.00
WHERE account_code = 'BW-AC-002';

ROLLBACK TO SAVEPOINT before_optional_bonus;
RELEASE SAVEPOINT before_optional_bonus;

COMMIT;
```

Glavni prenos ostaje u transakciji, ali opcionih `5.00` se poništava. `ROLLBACK TO SAVEPOINT` ne potvrđuje ništa i ne završava spoljnu transakciju; kasniji `COMMIT` i dalje potvrđuje ostale promene.

PostgreSQL ostavlja savepoint definisanim posle `ROLLBACK TO SAVEPOINT`, pa se do njega možeš vratiti ponovo. `RELEASE SAVEPOINT` uklanja oznaku, ali ne potvrđuje spoljnu transakciju. Savepoint-i koji su napravljeni posle ciljnog savepoint-a prestaju da budu dostupni kada se vratiš na raniju oznaku.

Savepoint mora biti unutar transakcije. Sledeći upit je pogrešno postavljen jer nema otvorenog `BEGIN` bloka:

```sql
SAVEPOINT before_change;
```

## 6. ACID svojstva

ACID je skup svojstava koji pomaže da opišemo pouzdanost transakcija. To nije zamena za pravila aplikacije niti garancija da je svaka poslovna odluka ispravna.

| Svojstvo                         | Značenje                                                                         | Primer u ovoj lekciji                                     |
| -------------------------------- | -------------------------------------------------------------------------------- | --------------------------------------------------------- |
| **Atomicity** — atomarnost       | Povezane promene potvrđuju se zajedno ili se poništavaju zajedno.                | Ne sme ostati umanjen izvor bez uvećanog odredišta.       |
| **Consistency** — konzistentnost | Potvrđena transakcija ostavlja bazu u stanju koje poštuje ograničenja i pravila. | `CHECK (balance >= 0)` odbija negativan saldo.            |
| **Isolation** — izolacija        | Paralelne transakcije ne tretiraju nepotvrđene međukorake kao potvrđeno stanje.  | Druga konekcija ne vidi necommit-ovan prenos kao završen. |
| **Durability** — trajnost        | Uspešno potvrđena transakcija ostaje evidentirana prema podešavanjima servera.   | Nakon `COMMIT`-a rezultat se čita kao potvrđeno stanje.   |

Constraint može da zaštiti pojedinačni red ili vezu između tabela, ali baza ne zna automatski sva poslovna pravila. Transakcija obezbeđuje granicu za povezane naredbe; aplikacija i dalje mora utvrditi da su prave naredbe izvršene i da je njihov rezultat prihvatljiv.

## 7. SQLAlchemy 2.0 `Connection`

Najjednostavniji SQLAlchemy Core obrazac je `Engine.begin()`. Kontekst potvrđuje transakciju pri normalnom izlasku, a poništava je ako iz bloka izađe izuzetak:

```python
from sqlalchemy import text

with engine.begin() as connection:
    connection.execute(
        text("""
            UPDATE lesson06_accounts
            SET balance = balance - :amount
            WHERE account_code = :account_code
            """),
        {"amount": Decimal("20.00"), "account_code": "BW-AC-001"},
    )
```

U punom transferu oba `UPDATE`-a i `INSERT` evidencije treba izvršiti unutar istog `engine.begin()` bloka. Ako prvi upit uspe, a drugi izazove izuzetak, ne hvataj i ne potiskuj izuzetak unutar bloka: dozvoli kontekst menadžeru da ga vidi i da poništi transakciju.

Kada ti treba ručno upravljanje granicom, `Connection.begin()` vraća objekat transakcije sa metodama `.commit()` i `.rollback()`. Savepoint na `Connection`-u pravi se pomoću `Connection.begin_nested()`:

```python
with engine.connect() as connection:
    transaction = connection.begin()
    connection.execute(...)
    savepoint = connection.begin_nested()
    connection.execute(...)
    savepoint.rollback()
    transaction.commit()
```

Ovaj skraćeni obrazac prikazuje ručni API: pozovi `.commit()` tek kada su svi koraci uspeli, a pri grešci pozovi `transaction.rollback()` pre ponovne upotrebe konekcije. Produkcioni kod je često jasniji sa kontekstom `engine.begin()`, koji commit-uje pri normalnom izlasku, a rollback-uje kada izuzetak izađe iz bloka.

## 8. SQLAlchemy 2.0 `Session` i savepoint

ORM transakcija se može ograničiti pomoću `Session.begin()`:

```python
with Session(engine) as session:
    with session.begin():
        source = session.scalars(
            select(Account).where(Account.account_code == "BW-AC-001")
        ).one()
        destination = session.scalars(
            select(Account).where(Account.account_code == "BW-AC-002")
        ).one()
        source.balance -= Decimal("20.00")
        destination.balance += Decimal("20.00")
        session.add(
            Transfer(
                source_account_id=source.account_id,
                destination_account_id=destination.account_id,
                amount=Decimal("20.00"),
            )
        )
```

Normalan izlazak iz `session.begin()` bloka flush-uje izmene i potvrđuje transakciju. Izuzetak koji izađe iz bloka izaziva rollback. `Session` posle završetka bloka može da započne novu transakciju kada ponovo bude korišćen.

`Session.begin_nested()` pravi PostgreSQL savepoint i najčešće se koristi tako da se očekivani lokalni problem uhvati izvan nested konteksta:

```python
try:
    with session.begin_nested():
        session.execute(
            update(Account)
            .where(Account.account_code == "BW-AC-002")
            .values(balance=Decimal("-1.00"))
        )
except IntegrityError as error:
    if getattr(error.orig, "sqlstate", None) != "23514":
        raise
```

U ovom primeru se obrađuje samo PostgreSQL `CHECK` greška (`SQLSTATE 23514`); druga `IntegrityError` greška se ne prikriva. Nested kontekst poništava savepoint, pa spoljna sesijska transakcija može da nastavi. U SQLAlchemy 2.0 `Session.begin_nested()` pre kreiranja savepoint-a bezuslovno flush-uje sve trenutno pending ORM izmene, čak i kada je `autoflush=False`; zato ne ostavljaj nepovezane pending objekte koje ne želiš da flush-uješ pre savepoint-a.

Posle greške tokom flush-a izvan nested savepoint-a, ORM `Session` zahteva `session.rollback()` pre ponovne upotrebe. To resetuje celu neuspelu transakciju te sesije, pa može poništiti više od jedne problematične naredbe. Savepoint koristi samo kada zaista želiš da lokalno poništiš jednu stavku i nastaviš spoljnu transakciju.

## 9. PostgreSQL i SQLite: transakcije i konkurentnost

`BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT` postoje u oba sistema, ali se režimi zaključavanja i konkurentnog pristupa razlikuju:

| Tema                           | SQLite                                                          | PostgreSQL                                                                                  |
| ------------------------------ | --------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| Transakcija                    | `BEGIN`, uz SQLite režime `DEFERRED`, `IMMEDIATE` i `EXCLUSIVE` | `BEGIN` / `START TRANSACTION`; konfigurabilni nivoi izolacije                               |
| Naredba van eksplicitnog bloka | klijent i režim transakcije određuju auto-commit ponašanje      | standardno svaka naredba ima sopstvenu implicitnu transakciju ako klijent nije otvorio blok |
| Savepoint                      | `SAVEPOINT`, `ROLLBACK TO`, `RELEASE`                           | iste osnovne komande; mogu da oporave transakciju od greške posle savepoint-a               |
| Konkurentni pristup            | zaključavanje lokalnog fajla i ograničena konkurentnost pisaca  | serverski MVCC i zaključavanja redova/tabela                                                |
| Podrazumevana izolacija        | ponašanje je povezano sa SQLite transakcijskim režimom          | `READ COMMITTED`; svaka naredba dobija svoj snapshot                                        |

**MVCC** (_Multi-Version Concurrency Control_) je PostgreSQL pristup koji omogućava da čitaoci vide odgovarajuću verziju podataka bez čitanja nepotvrđenih promena drugog transakcijskog bloka. To ne znači da nema zaključavanja: izmene i dalje mogu da čekaju druge pisce, a transakcija koja dugo ostane otvorena može da zadrži resurse i oteža održavanje baze. Upoznaj podrazumevani nivo `READ COMMITTED`, ali detaljne anomalije i alternativne nivoe izolacije ostavi za lekciju o izolaciji transakcija.

Neka transakcije budu kratke: ne čekaj korisnički unos, mrežni poziv ili duži posao dok držiš otvoren transakcijski blok ako to nije neophodno. Prvo pripremi i validiraj ulaz, zatim izvrši povezane SQL naredbe i odmah potvrdi ili poništi blok.

## 10. Bezbedna vežba

[SQL skripta](../sql/10_building_and_changing_data_UPDATED/06_postgresql_transactions_begin_commit_rollback_and_savepoint.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_begin_commit_rollback_and_savepoint.py) koriste `lesson06_accounts` i `lesson06_transfers` kao privremene tabele u `sql_learning` na portu `5433`. SQL skripta prikazuje potvrđen transfer, rollback cele transakcije, rollback do savepoint-a i rollback brisanja; Python primer dodatno proverava oporavak od `CHECK` greške unutar SQLAlchemy savepoint-a.

U Python primeru `NullPool` zatvara konekciju po završetku, a session je vezan za istu konekciju koja je napravila privremene tabele. To je potrebno zato što su PostgreSQL `TEMP` tabele sesijske: nova konekcija ih ne vidi. Vežba ne čita niti menja Brightwater, Chinook ili bazu aplikacije.

## 11. Samoprovera

1. Zašto se umanjenje i uvećanje salda moraju izvršiti u istoj transakciji?
2. Koja je razlika između `COMMIT`-a i `ROLLBACK`-a?
3. Kako se razlikuju PostgreSQL implicitna transakcija, `psql` autocommit i SQLAlchemy autobegin?
4. Šta se dešava sa PostgreSQL transakcijom nakon greške koja se dogodi unutar bloka?
5. Šta poništava `ROLLBACK TO SAVEPOINT`, a šta običan `ROLLBACK`?
6. Zašto `RELEASE SAVEPOINT` ne potvrđuje spoljašnju transakciju?
7. Kada `engine.begin()` radi commit, a kada rollback?
8. Zašto SQLAlchemy `Session.begin_nested()` flush-uje pending ORM izmene pre savepoint-a?
9. Zašto su kratke transakcije važne i zašto MVCC ne znači da PostgreSQL nema lockove?
10. Zašto `CHECK` ograničenje i aplikaciona provera ne zamenjuju atomarnu transakciju prenosa?

## Izvori

- [PostgreSQL 19 — transakcije](https://www.postgresql.org/docs/19/tutorial-transactions.html)
- [PostgreSQL 19 — `BEGIN`](https://www.postgresql.org/docs/19/sql-begin.html)
- [PostgreSQL 19 — `COMMIT`](https://www.postgresql.org/docs/19/sql-commit.html)
- [PostgreSQL 19 — `ROLLBACK`](https://www.postgresql.org/docs/19/sql-rollback.html)
- [PostgreSQL 19 — `SAVEPOINT`](https://www.postgresql.org/docs/19/sql-savepoint.html)
- [PostgreSQL 19 — `ROLLBACK TO SAVEPOINT`](https://www.postgresql.org/docs/19/sql-rollback-to.html)
- [SQLAlchemy 2.0 — transakcije na `Connection`-u](https://docs.sqlalchemy.org/en/20/core/connections.html#using-transactions)
- [SQLAlchemy 2.0 — transakcije i savepoint-i na `Session`-u](https://docs.sqlalchemy.org/en/20/orm/session_transaction.html)
