# 05 - `ALTER TABLE`, `DROP TABLE` i generisane kolone

## Cilj lekcije

Brightwater tabela `gift_cards` već može sadržati podatke. Finansijski tim želi nove kolone i jasnije ime, a ne novu praznu tabelu.

U ovoj lekciji učiš:

- kako se dodaje nova kolona postojećoj tabeli;
- kako se renamiraju kolona i tabela;
- kako se uklanja kolona;
- koje promene `ALTER TABLE` ne može bezbedno da izvrši;
- kada je potreban kontrolisani rebuild tabele;
- kako `DROP TABLE` uklanja šemu i podatke;
- kako funkcionišu `STORED` i `VIRTUAL` generisane kolone;
- kako isto povezati sa SQLAlchemy 2.0 i PostgreSQL migration procesom.

Prethodna lekcija: [04 - UPSERT: INSERT ili UPDATE u jednom koraku](./04_UPSERT_insert_or_update_in_one_step.md).

Sledeća lekcija: [06 - Transakcije, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](./06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md).

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/28_alter_table.sql).

---

## 1. Šema i podaci su odvojeni pojmovi

Pre ove lekcije koristili smo `CREATE TABLE` da napravimo novu šemu i `INSERT` da dodamo podatke.

Sada tabela već može imati redove:

```text
tabela gift_cards
    -> postoji u šemi
    -> ima postojeće redove
    -> mora dobiti novu strukturu bez gubljenja podataka
```

`ALTER TABLE` menja šemu postojeće tabele.

`DROP TABLE` uklanja celu tabelu i njene podatke.

`UPDATE` menja vrednosti, ali ne dodaje novu kolonu.

`INSERT` dodaje nove redove, ali ne menja njihov broj kolona u postojećoj šemi.

---

### 1.1 Posledično čitanje šeme

Pre promene pogledaš:

```sql
PRAGMA table_info(gift_cards);
```

Posle promene ponovi isti upit.

SQLite može promeniti šemu u postojećem fajlu, ali aplikacija i SQLAlchemy modeli moraju imati isti prikaz tabele.

Primer:

```text
baza ima kolonu code
Python model još mapira code
    -> kompatibilno

baza promeni code u card_code
Python model i dalje čita code
    -> nekompatibilan kod
```

Promena šeme zato nije samo SQL operacija. Mora se uskladiti i aplikacioni model.

---

## 2. `ALTER TABLE ... ADD COLUMN`

Najjednostavnija promena je dodavanje nove kolone.

```sql
ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL DEFAULT 'Active';
```

Na postojećim redovima:

- ne dolaze novi podaci iz surove šeme;
- SQLite daje `status='Active'` kroz podrazumevanu vrednost;
- novi upis može izostaviti status;
- postojeći redovi mogu dobiti aktivnu vrednost pri čitanju.

Primer:

```sql
SELECT card_id, code, status
FROM gift_cards;
```

svaki postojeći red bi pokazao `Active`, ako je to početna vrednost tabele.

---

### 2.1 Zašto je `DEFAULT` obavezan uz `NOT NULL`

U transkriptu se kaže da se dodavanje obavezne kolone mora spojiti sa podrazumevanom vrednošću.

Razlog je:

```text
postoji 1000 redova
    -> svaki mora dobiti novu kolonu
    -> NOT NULL ne dozvoljava NULL
    -> DEFAULT 'Active' daje pošaljivo što da se upiše
```

Ako upotrebimo:

```sql
ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL;
```

SQLite može odbiti ovu promenu ako tabela ima postojeće redove jer ne može logično da ih popuni bez vrednosti.

Ako tabela nema redove:

```sql
ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL;
```

može biti prihvaćeno, ali pravilo u nepostojećoj tabeli nije isto kao pravilo nad postojećim podacima.

Nije dovoljno da baza ima `NOT NULL`. Moraš izabrati:

- podrazumevanu vrednost za sve postojeće redove;
- novu migracionu logiku koja popunjava redove prema poslovnom pravilu;
- opciju `NULL` ako status nije poznat;
- novu zaštićenu migracijsku tabelu u složenijem slučaju.

---

### 2.2 `TEXT NOT NULL DEFAULT 'Active'`

Komponente znače:

```text
TEXT
    -> tip tekstualne vrednosti

NOT NULL
    -> NULL nije dozvoljen

DEFAULT 'Active'
    -> izostavljena vrednost dobija Active
```

`CHECK` može dodatno ograničiti:

```sql
ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL DEFAULT 'Active'
CHECK (status IN ('Active', 'Frozen', 'Cancelled'));
```

SQLite verzije mogu imati ograničenja pri dodavanju kolone sa složenim `CHECK`, zato migracionu sintaksu i proveri u memoriji ili kopiji.

Za novu šemu, tabela može biti:

```sql
CREATE TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'Active'
        CHECK (status IN ('Active', 'Frozen', 'Cancelled'))
);
```

---

## 3. Preimenovanje kolone

Ako se poslovni naziv promeni:

```sql
ALTER TABLE gift_cards
RENAME COLUMN code TO card_code;
```

Postojeći podaci ostaju isti. Samo ime kolone se menja u šemi i u upitima.

Nakon te izmene:

```sql
SELECT card_id, card_code, status
FROM gift_cards;
```

rad.

`SELECT card_id, code, status` posle promena ne pronađe `code` i prijavi grešku.

---

### 3.1 Šta SQLite može promeniti u povezanim objektima

SQLite može pratiti referencije u indeksima, pogledima i okidačima kada se kolona preimenuje, u zavisnosti od pravilne SQLite podrške i priključene šeme.

Nijedna aplikacija ne sme pretpostaviti da će sve veze biti preimenovane:

- SQLAlchemy model mora promeniti ime atributa ili mapirati novu SQL kolonu;
- Pydantic response polje može ostati staro ili se mora promeniti;
- SQL upiti moraju promeniti naziv kolone;
- indeks, view i trigger moraju biti provereni;
- migracioni rezultat mora biti testiran u kopiji.

Preimenovanje kolone nije isto što i promena tipa ili dodavanje ograničenja.

---

### 3.2 Preimenovanje tabele

Cela tabela se može promeniti:

```sql
ALTER TABLE gift_cards
RENAME TO cards;
```

Nakon ove promene:

- stari naziv `gift_cards` više ne postoji;
- novi naziv je `cards`;
- kolone ostaju iste;
- strani ključevi i objekti se moraju proveriti.

Ako ovaj primer ne pratiš u memorijskoj bazi, ne pokreći ga nad radnom kopijom.

---

## 4. Ostale mogućnosti `ALTER TABLE`

SQLite podržava različite oblike `ALTER TABLE`.

Najpoznatiji su:

```sql
ALTER TABLE gift_cards ADD COLUMN status TEXT;
ALTER TABLE gift_cards RENAME COLUMN code TO card_code;
ALTER TABLE gift_cards RENAME TO cards;
ALTER TABLE gift_cards DROP COLUMN status;
```

Ne sve SQLite verzije i ne svi zavisni objekti dopuštaju svaku operaciju.

Trenutna transkriptna lekcija navodi da se kolona ne može direktno preimenovati u svaki tip ili da se ograničenje ne dodaje direktno na postojeću kolonu.

Preciznije:

- promena tipa kolone nije direktna bez rebuild-a;
- dodavanje `NOT NULL` ili `CHECK` na postojeću kolonu nije uvek direktno podržano;
- brisanje kolone zavisi od SQLite verzije i zavisnih indeksa, view-a i trigger-a;
- promena primarnog ili stranog ključa zahteva posebnu šemsku migraciju.

---

### 4.1 Što se zna za `DROP COLUMN`

Kolonu možeš ukloniti iz odredjene tabele ako SQLite podržava funkciju i ako nema zavisnosti:

```sql
ALTER TABLE gift_cards
DROP COLUMN status;
```

Ova komanda ne briše novu bazu i ne menja ostale kolone.

Ne izostavlja podatke iz drugih kolona.

Ne uspeva ako:

- SQLite verzija ne podržava `DROP COLUMN`;
- kolona učestvuje u indexu;
- kolona učestvuje u view-u;
- kolona učestvuje u trigger-u;
- kolona je uključena u constraint ili šemu koju SQLite ne može eliminisati.

Za ovu lekciju koristi `DROP TABLE`, ne `DROP COLUMN`, kad želiš u potpunosti izbrisati probnu tabelu.

---

## 5. Zašto se `ALTER TABLE` ne može koristiti za sve promene

SQLite je serverless baza sa specifičnim načinom promjene šeme.

Za neke izmene SQLite može napraviti malu direktnu šemu:

- dodati kolonu;
- preimenovati kolonu;
- preimenovati tabelu;
- ukloniti kolonu u podržanim slučajevima.

Za druge izmene uobičajeno je primijeniti **safe table rebuild**:

```text
1. napravi novu tabelu sa željenom šemom
2. kopiraj postojeće podatke u novu tabelu
3. prilagodi i transformiši podatke
4. ukloni staru tabelu
5. preimenuj novu tabelu
6. rekreiraj indeks, view i trigger ako je potrebno
7. proveri integritet i strane ključeve
8. commit ili rollback
```

Primjer slike je promena tipa `REAL` u `INTEGER`, dodavanje složenog `CHECK`-a koji nije podržan direktno ili promena `PRIMARY KEY`.

Safe rebuild se mora raditi na kopiji i u transakciji. Bez provere moguće je izgubiti podatke ili ostaviti referencijalnu grešku.

---

### 5.1 Primer pogrešne migracije

Ako treba da se:

```text
code TEXT -> card_code TEXT
```

promeni samo ime, `RENAME COLUMN` je dovoljno.

Ako treba da se:

```text
balance REAL -> balance_cents INTEGER
```

nova šema treba transformaciju:

```text
25.50 u SQLite REAL -> 2550 centi
```

Samo promijeniti tip ne garantuje da će svaki red biti tačno konvertiran. Moraš izabrati pravilo zaokruživanja, pretvoriti vrednosti i proveriti da li je konverzija tačna.

---

## 6. Generisane kolone

Generisana kolona se izračunava iz drugih kolona u tabeli.

SQLite sintaksa je:

```sql
margin REAL
GENERATED ALWAYS AS (unit_price - unit_cost) STORED;
```

Krajne komponente:

- `margin` je ime kolone;
- `REAL` je tip generisane vrednosti;
- `GENERATED ALWAYS AS (...)` definiše izračun;
- `STORED` čuva izračunatu vrednost u redu;
- `VIRTUAL` izračunava vrednost prilikom čitanja.

Najjednostavniji primer:

```sql
CREATE TEMP TABLE price_check (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    unit_cost REAL,
    margin REAL
        GENERATED ALWAYS AS (unit_price - unit_cost) STORED
);
```

Zatim:

```sql
INSERT INTO price_check (product_id, unit_price, unit_cost)
VALUES (1, 39.99, 16.88);

SELECT *
FROM price_check;
```

Provereni rezultat je približno:

```text
1 | 39.99 | 16.88 | 23.110000000000003
```

REAL rezultat može imati binarnu aproksimaciju. `margin` je izračunat iz `39.99 - 16.88`, ali prikaz može biti duži nego očekivani decimalni iznos.

Za novčane vrednosti razmisli o:

- celim centima kao `INTEGER`;
- `ROUND` funkciji samo za prikaz;
- PostgreSQL `NUMERIC(p,s)`;
- jasno definisanom decimalnom poslovnom pravilu.

---

### 6.1 `STORED` vs `VIRTUAL`

`STORED`:

- izračunava vrednost pri upisu ili izmjeni inputa;
- čuva izračunatu vrednost u tabeli;
- može zauzimati više prostora;
- čita se kao vrednost iz reda;
- mora se automatski uskladiti kada se izvorna kolona promeni.

`VIRTUAL`:

- ne čuva vrednost kao fizički memorisani stupac;
- izračunava se kada se čita ili koristi u upitu;
- može imati manje prostora za čuvanje;
- generisana formula mora ostati validna.

Primer:

```sql
margin REAL
    GENERATED ALWAYS AS (unit_price - unit_cost) VIRTUAL
```

može se koristiti umesto STORED.

Ako se izostavi reč `STORED`/`VIRTUAL`, podrazumevana vrednost u SQLite-u može biti `VIRTUAL`. Eksplicitno piši željenu opciju radi jasnog dizajna.

---

### 6.2 Generisana kolona se ne unosi ručno

Pokušaj:

```sql
UPDATE price_check
SET margin = 10
WHERE product_id = 1;
```

u proveri vraća grešku:

```text
cannot update generated column "margin"
```

Upis u generisanu kolonu:

```sql
INSERT INTO price_check (product_id, unit_price, unit_cost, margin)
VALUES (1, 39.99, 16.88, 23.11);
```

je takođe neprikladan. Moraš promeniti izvor:

```sql
UPDATE price_check
SET unit_price = 40
WHERE product_id = 1;
```

pa se `margin` ponovo izračuna iz novih vrednosti.

Ako koristiš `VIRTUAL`, izračun posmatra novu vrednost pri svakom čitanju. Ako koristiš `STORED`, baza mora ažurirati sačuvanu vrednost kada se izvor promeni.

---

### 6.3 Koje izraze generisana kolona može koristiti

Generisana kolona ne može samo da koristi bilo koju vrednost koja izračunava neki slučajan ili globalni podatak.

Na primer, formula treba da bude deterministična i ne smije zavisiti od stanja van reda.

Tipičan validan izraz može koristiti:

- druge kolone iste tabele;
- aritmetiku;
- dozvoljene determinističke funkcije;
- `ROUND`;
- konverziju formata.

Nisu svi SQL upiti u generisanoj koloni dozvoljeni:

- podupiti;
- upiti u drugoj tabeli;
- side-effect funkcije;
- ne-deterministički rezultati.

Konkretnu podršku proveri u verziji SQLite. PostgreSQL generisane kolone imaju drugačiji model i sintaksu.

---

## 7. Primer sa cenom i porezom

Prvi zadatak iz vežbe:

```sql
CREATE TEMP TABLE price_test2 (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    price_with_tax REAL
        GENERATED ALWAYS AS (
            ROUND(unit_price * 1.08, 2)
        ) STORED
);

INSERT INTO price_test2 (product_id, unit_price)
SELECT product_id, unit_price
FROM products
LIMIT 5;

SELECT *
FROM price_test2;
```

`price_with_tax` ne postoji u `INSERT` listi, zato baza izračunava vrednost.

Ako upis promeni `unit_price`:

```sql
UPDATE price_test2
SET unit_price = 100
WHERE product_id = 1;
```

`price_with_tax` mora da se reizračuna za red koji je promenjen.

Za novčani iznos, `ROUND` ne pretvara `REAL` u tačan decimalni tip. Na kursu se to koristi kao čitljiva lekcija, ali za ozbiljan iznos koristi cente ili PostgreSQL `NUMERIC`.

---

## 8. `DROP TABLE`

Osnovna naredba je:

```sql
DROP TABLE price_check;
```

Ova naredba:

- uklanja tabelu iz šeme;
- uklanja njene redove;
- uklanja indekse i okidače vezane za nju;
- ne vraća tabelu i podatke bez rollback-a ili nove migracije;
- ne treba se koristiti kao normalno brisanje pojedinačnih redova.

Ako tabela ne postoji:

```sql
DROP TABLE IF EXISTS price_check;
```

ne prijavljuje grešku samo zbog nepostojanja.

`IF EXISTS` ne zaštituje pogrešan naziv postojeće tabele. Zato proveri bazu i šemu pre `DROP`.

---

### 8.1 `DELETE` nije isto što i `DROP TABLE`

| Operacija                  | Šta ostaje                                |
| -------------------------- | ----------------------------------------- |
| `DELETE FROM price_check;` | tabela i šema ostaju, svi redovi se brišu |
| `DROP TABLE price_check;`  | tabela, redovi i definicija se uklanjaju  |

Za brisanje jednog reda koristi `DELETE` i precizan `WHERE`.

Za brisanje cele probne šeme koristi `DROP TABLE` u memoriji ili transakciji.

---

### 8.2 `DROP TABLE` u transakciji

SQLite može izvršiti `DROP TABLE` u transakciji:

```sql
BEGIN;

DROP TABLE price_check;

SELECT name
FROM sqlite_master
WHERE type = 'table'
  AND name = 'price_check';

-- Ako je to ispravna probna promena:
COMMIT;

-- Ili ako želiš da poništiš:
-- ROLLBACK;
```

Ne izvršavaj oba `COMMIT` i `ROLLBACK`.

Ako tabela ima zavisne strane ključeve i nije u skladu sa pravilima, transakcija se može zaključati ili odbiti. Posle `ROLLBACK`, tabela i redovi moraju ostati na prethodnom stanju.

`ROLLBACK` za `DROP TABLE` važi u istoj otvorenoj transakciji. Ne može biti oslonac za naknadno vraćanje posle uspešno potvrđenog `COMMIT`.

---

## 9. `ALTER TABLE` i SQLAlchemy 2.0

SQLAlchemy model ne prati svaku `ALTER TABLE` automatski.

Čak ni `create_all()` ne menja postojeće kolone. Moraš ručno da izvršiš i proveri migraciju:

```python
from sqlalchemy import text

with engine.begin() as connection:
    connection.exec_driver_sql(
        "ALTER TABLE gift_cards "
        "ADD COLUMN status TEXT NOT NULL DEFAULT 'Active'"
    )
```

Nakon toga promeni model:

```python
status: Mapped[str] = mapped_column(
    Text,
    nullable=False,
    server_default=text("'Active'"),
)
```

Ako se kolona preimenuje:

```python
ALTER TABLE gift_cards RENAME COLUMN code TO card_code
```

onda je SQLAlchemy atribut:

```python
card_code: Mapped[str] = mapped_column(
    "card_code",
    Text,
    unique=True,
)
```

model mora odgovarati.

SQLAlchemy nije migracioni alat sam po sebi za postojeću šemu. Za kontrolisane promene u realnom projektu koristi Alembic, testnu kopiju i review migracije.

---

### 9.1 SQLAlchemy generisana kolona

SQLAlchemy može izraziti generisan kolonski:

```python
from sqlalchemy import Computed, REAL

margin: Mapped[float] = mapped_column(
    REAL,
    Computed("unit_price - unit_cost", persisted=True),
)
```

Potrebno je razlikovati `Computed(..., persisted=True)` i `VIRTUAL`.

Neke verzije SQLAlchemy i SQLite mogu različito prikazati generisan tip u DDL-u. Zato lekciju i test provedi nad stvarnom verzijom projekta.

Primer:

```python
margin: Mapped[float] = mapped_column(
    REAL,
    Computed("unit_price - unit_cost", persisted=True),
)
```

postavlja SQLAlchemy da generiše STORED generisanu kolonu u dijalekatima koji podržavaju `Computed`.

Ne treba izastaviti `margin` u `INSERT`-u kao običnu kolonu. Atribut može ostati mapiran, ali baza ili SQLAlchemy formula mora da ga izračuna.

---

### 9.2 SQLAlchemy i `DROP TABLE`

Za memorijsku ili probnu bazu možeš koristiti SQLAlchemy:

```python
with engine.begin() as connection:
    connection.exec_driver_sql("DROP TABLE IF EXISTS price_check")
```

Ali ne koristi `PracticeBase.metadata.drop_all()` nad Brightwater radnom ili produkcionom bazom.

`drop_all()` je šira DDL operacija koja može ukloniti sve modelovane tabele, a ne samo jednu tabelu. Za učenje koristi eksplicitni `DROP TABLE` u izolovanom engine-u.

---

## 10. PostgreSQL razlike

`ALTER TABLE`, `DROP TABLE` i generisane kolone postoje i u PostgreSQL-u, ali sintaksa i migration model su drugačiji.

| Operacija            | SQLite                                     | PostgreSQL                                       |
| -------------------- | ------------------------------------------ | ------------------------------------------------ |
| Dodaj kolonu         | `ALTER TABLE ... ADD COLUMN`               | `ALTER TABLE ... ADD COLUMN`                     |
| Promeni tip          | obično rebuild metode                      | `ALTER TABLE ... ALTER COLUMN TYPE ... USING`    |
| Preimenuj kolonu     | `RENAME COLUMN`                            | `RENAME COLUMN`                                  |
| Drop kolone          | verzijski zavisna podrška                  | `DROP COLUMN` sa zavisnostima i cascade opcijama |
| Generisana kolona    | `GENERATED ALWAYS AS (...) STORED/VIRTUAL` | `GENERATED ALWAYS AS (...) STORED`               |
| Prazni i drop tabele | `DROP TABLE` i transakcija                 | `DROP TABLE` i server transakcije                |
| Migracioni alat      | SQL/tabele/kopije/rebuild                  | Alembic i PostgreSQL DDL                         |

PostgreSQL `ALTER COLUMN TYPE` zahteva:

- tačan transformacioni izraz;
- proveru postojećih vrednosti;
- proveru indeksa i ograničenja;
- potencijalno blokiranje i duže trajanje nad velikom bazom.

PostgreSQL generisane kolone ne mogu biti uvek jednako podržane kao SQLite STORED/VIRTUAL opcije, ali mentalni model ostaje isti:

```text
izračunaj vrednost iz drugih kolona
ne dozvoli ručno upisivanje
promeni izvor
generisana vrednost se ažurira
```

---

## 11. Vežbe

---

Sve vežbe pokreni u memorijskim i testnim bazama.

### 11.1 Dodatna kolona

U memorijskoj bazi napravi gift_cards:

```sql
CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
);

INSERT INTO gift_cards (code, balance)
VALUES ('BW-GC-0001', 30);

ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL DEFAULT 'Active';

SELECT card_id, code, status
FROM gift_cards;
```

Proveri da postojeći red dobije `Active`.

---

### 11.2 Preimenovanje kolone i tabele

```sql
ALTER TABLE gift_cards
RENAME COLUMN code TO card_code;

ALTER TABLE gift_cards
RENAME TO cards;

SELECT card_id, card_code, status
FROM cards;
```

Zatim razmisli šta se mora promeniti u SQLAlchemy modelu i API šemi.

---

### 11.3 Generisana kolona sa marginom

```sql
CREATE TEMP TABLE price_check (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    unit_cost REAL,
    margin REAL
        GENERATED ALWAYS AS (unit_price - unit_cost) STORED
);

INSERT INTO price_check (product_id, unit_price, unit_cost)
VALUES (1, 39.99, 16.88);

SELECT *
FROM price_check;
```

Pokušaj:

```sql
UPDATE price_check
SET margin = 10
WHERE product_id = 1;
```

Očekivana greška je ažuriranje generisane kolone.

Zatim promeni izvor:

```sql
UPDATE price_check
SET unit_cost = 15
WHERE product_id = 1;

SELECT *
FROM price_check;
```

---

### 11.4 Cena sa porezom

Napravi generisanu kolonu:

```sql
CREATE TEMP TABLE price_test (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    price_with_tax REAL
        GENERATED ALWAYS AS (
            ROUND(unit_price * 1.08, 2)
        ) STORED
);
```

Zapiši pet vrednosti i proveri da se porez izračunava iz `unit_price`.

Ne pokušavaj da promeniš `price_with_tax` direktno.

---

### 11.5 DROP TABLE u transakciji

```sql
BEGIN;

DROP TABLE price_check;

SELECT name
FROM sqlite_master
WHERE type = 'table'
  AND name = 'price_check';

ROLLBACK;

SELECT name
FROM sqlite_master
WHERE type = 'table'
  AND name = 'price_check';
```

Poslednji upit mora dokazati da je tabela vraćena posle rollback-a.

Ako želiš trajno brisanje, umesto toga koristi `COMMIT`.

---

### 11.6 SQLAlchemy vežba

U memorijskoj SQLAlchemy bazi:

1. kreiraj tabelu za gift kartice;
2. dodaj `status` kroz `ALTER TABLE`;
3. preimenuj `code` u `card_code`;
4. napravi drugu tabelu sa `margin` generisanom kolonom;
5. pokušaj da ručno upišeš margin i proveri grešku;
6. promeni izvor i proveri rezultat;
7. ukloni probnu tabelu u transakciji i demonstriraj rollback.

Rešenja:

- [SQL vežba za lekciju 05](../playground/sql/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.sql)
- [SQLAlchemy vežba za lekciju 05](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.py)

---

## 12. Samoprovjera

Odgovori bez gledanja rešenja:

1. Kada se dodaje `NOT NULL` kolona u postojeću tabelu, zašto je potreban `DEFAULT` ili drugа migraciona logika?
2. Šta radi `ALTER TABLE RENAME COLUMN`?
3. Zašto `ALTER TABLE` nije zamenа za svaku promenu tipa i constraint-a?
4. Kako se `STORED` razlikuje od `VIRTUAL` generisane kolone?
5. Zašto se generisana kolona ne može ručno promeniti?
6. Kako se promena izvorne kolone prenosi na margin?
7. Čemu služi `DROP TABLE` i zašto ga ne zamenjuјemo sa `DELETE`?
8. Može li `DROP TABLE` biti poništen u transakciji?
9. Zašto je `create_all()` ili SQLAlchemy model ne dovode postojeću šemu u isto stanje?
10. Kako se SQLAlchemy generisana kolona povezuje sa `STORED` ili `VIRTUAL` postavkom?

---
