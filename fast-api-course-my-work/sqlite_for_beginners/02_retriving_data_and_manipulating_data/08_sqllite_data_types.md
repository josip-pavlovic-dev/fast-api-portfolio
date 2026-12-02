# 08 — Tipovi podataka i klase skladištenja u SQLite-u

## Cilj lekcije

U ovoj lekciji upoznaćeš pet klasa skladištenja koje SQLite koristi za pojedinačne vrednosti. Naučićeš i zašto deklarisani tip kolone nije isto što i tip vrednosti koja je zaista sačuvana, kako radi afinitet kolone i šta menjaju `STRICT` tabele.

Prethodna lekcija: [Prepoznavanje `NULL` vrednosti](07_identifying_null_values.md).

---

## Pet klasa skladištenja

SQLite koristi pet klasa skladištenja za vrednosti:

| Klasa skladištenja | Značenje                                              | Primer vrednosti |
| ------------------ | ----------------------------------------------------- | ---------------- |
| `NULL`             | Nedostajuća ili nepoznata vrednost                    | `NULL`           |
| `INTEGER`          | Ceo broj u rasponu 64-bitnih celobrojnih vrednosti    | `100`, `-7`      |
| `REAL`             | Broj sa pokretnim zarezom, IEEE 754 64-bitna vrednost | `10.5`, `0.99`   |
| `TEXT`             | Tekstualni niz                                        | `'SQLite'`       |
| `BLOB`             | Binarni podaci, sačuvani kao bajtovi                  | `X'53514C'`      |

Ove klase opisuju kako je **vrednost** predstavljena u SQLite-u. `INTEGER` i `REAL` su numeričke vrednosti, dok je `TEXT` niz znakova. `BLOB` se koristi kada podatak treba čuvati kao bajtove bez pretvaranja u tekst.

---

## Provera klase pomoću `typeof()`

SQLite funkcija `typeof()` vraća klasu skladištenja izraza koji joj proslediš:

```sql
SELECT
    typeof(100) AS ceo_broj,
    typeof(10.5) AS real_broj,
    typeof('SQLite') AS tekst,
    typeof(X'53514C') AS blob,
    typeof(NULL) AS null_vrednost;
```

Očekivani rezultat:

| ceo_broj  | real_broj | tekst  | blob   | null_vrednost |
| --------- | --------- | ------ | ------ | ------------- |
| `integer` | `real`    | `text` | `blob` | `null`        |

`X'53514C'` je BLOB literal zapisan heksadecimalno. Bajtovi `53 51 4C` odgovaraju ASCII tekstu `SQL`, ali SQLite ih u ovom izrazu tretira kao binarne podatke.

`typeof()` proverava klasu konkretne vrednosti ili izraza. Ne vraća deklarisani tip kolone u `CREATE TABLE` naredbi.

U Chinook tabeli `tracks` možeš uporediti deklarisane tipove sa stvarnim klasama vrednosti:

```sql
PRAGMA table_info(tracks);

SELECT
    typeof(TrackId),
    typeof(Name),
    typeof(Milliseconds),
    typeof(UnitPrice)
FROM tracks
LIMIT 1;
```

| Kolona         | Deklarisani tip | Klasa vrednosti |
| -------------- | --------------- | --------------- |
| `TrackId`      | `INTEGER`       | `integer`       |
| `Name`         | `NVARCHAR(200)` | `text`          |
| `Milliseconds` | `INTEGER`       | `integer`       |
| `UnitPrice`    | `NUMERIC(10,2)` | `real`          |

U ovom primeru vidiš da deklarisani tipovi kolona (`INTEGER`, `NVARCHAR(200)`, `NUMERIC(10,2)`) određuju afinitet kolona, dok `typeof()` vraća stvarnu klasu vrednosti u konkretnom redu. SQLite koristi afinitet da pokuša konverziju unetih vrednosti, ali ne garantuje da će sve vrednosti biti iste klase.

---

## Deklarisani tip i afinitet kolone

U običnoj SQLite tabeli, deklarisani tip kolone prvenstveno određuje njen **afinitet** — preporučenu klasu vrednosti i pokušaje konverzije. Afinitet nije isto što i obavezno pravilo da svaka vrednost u toj koloni mora imati jednu jedinu klasu skladištenja.

### Kako različiti DBMS-ovi tumače deklaraciju?

Tip kolone navodi se pri definisanju tabele, na primer `code CHAR(2)` u naredbi `CREATE TABLE`. **Deklaracija je deo šeme; konkretni DBMS određuje koja pravila važe za taj tip.**

```sql
CREATE TABLE demo (
    code CHAR(2)
);
```

- U običnoj **SQLite** tabeli `CHAR(2)` daje koloni `TEXT` afinitet. Afinitet utiče na pokušaje konverzije, ali ne znači da sve vrednosti kolone moraju biti klase `TEXT`: vrednost može biti i `NULL` ili `BLOB`, ako druga ograničenja to dozvoljavaju. Samo `(2)` ne ograničava dužinu teksta.

- U **PostgreSQL-u**, `CHAR(2)` predstavlja fiksnu dužinu karaktera sa svojim pravilima za dužinu i dopunjavanje razmacima. Ona nisu ista kao SQLite-ov `TEXT` afinitet.

Ne koriste svi DBMS-ovi pojam **afiniteta** na isti način: ovde ga koristimo da objasnimo SQLite. Isti ili sličan naziv deklarisanog tipa zato ne garantuje isto ponašanje u svim bazama; pri prelasku na drugi DBMS proveri njegovu podršku i pravila.

Ukratko: **deklaracija u šemi → pravila konkretnog DBMS-a → provera, konverzija i čuvanje vrednosti**. U SQLite-u razlikuj deklarisani tip i afinitet kolone od klase svake pojedinačne vrednosti.

| Deklaracija kolone sadrži          | Afinitet  | Primer deklaracije                            |
| ---------------------------------- | --------- | --------------------------------------------- |
| `INT`                              | `INTEGER` | `INTEGER`, `BIGINT`                           |
| `CHAR`, `CLOB` ili `TEXT`          | `TEXT`    | `TEXT`, `VARCHAR(50)`                         |
| `BLOB`, ili nema deklarisanog tipa | `BLOB`    | `BLOB`                                        |
| `REAL`, `FLOA` ili `DOUB`          | `REAL`    | `REAL`, `FLOAT`, `DOUBLE`                     |
| Nijedno od navedenog               | `NUMERIC` | `NUMERIC`, `DECIMAL(10,2)`, `DATE`, `BOOLEAN` |

**`FLOA` nije štamparska greška:** u prvoj koloni tabele navedeni su delovi naziva koje SQLite traži, ne nužno puni nazivi tipova koje treba koristiti. Na primer, deklaracija `FLOAT` sadrži `FLOA`, pa u običnoj tabeli dobija `REAL` afinitet. Isto tako, `VARCHAR(50)` sadrži `CHAR`, pa dobija `TEXT` afinitet.

Pravila se proveravaju redom odozgo nadole i važi prvo koje odgovara. Zato neuobičajena deklaracija `FLOATING POINT` dobija **`INTEGER` afinitet**: `POINT` sadrži `INT`, a pravilo za `INT` ima prednost nad pravilom za `FLOA`. Ovaj primer pokazuje zašto su delovi reči i njihov redosled važni; za uobičajenu deklaraciju koristi `FLOAT` ili `REAL`.

---

### Kako `CHAR` može postojati uz pet klasa skladištenja?

`CHAR(2)` je **deklarisani tip kolone**, a ne dodatna SQLite klasa skladištenja. U običnoj tabeli SQLite u nazivu prepoznaje `CHAR` i dodeljuje koloni `TEXT` afinitet. Zatim za svaku upisanu vrednost, zavisno od vrednosti i afiniteta, određuje njenu klasu skladištenja.

Primer pokreni u novoj memorijskoj bazi (`sqlite3 :memory:`); ne menja Chinook niti bilo koju drugu postojeću bazu:

```sql
CREATE TABLE demo (
    id INTEGER PRIMARY KEY,
    code CHAR(2),
    amount FLOAT
);

INSERT INTO demo VALUES
    (1, 'abc', '42'),
    (2, 42, NULL),
    (3, NULL, 'n/a'),
    (4, X'41', 2.5);

PRAGMA table_info(demo);

SELECT
    id,
    quote(code) AS code,
    typeof(code) AS code_type,
    quote(amount) AS amount,
    typeof(amount) AS amount_type
FROM demo
ORDER BY id;
```

`PRAGMA table_info(demo)` u koloni `type` pokazuje deklaracije `CHAR(2)` i `FLOAT`. Drugi upit pokazuje vrednosti i njihove stvarne klase:

|  id | code    | code_type | amount  | amount_type |
| --: | ------- | --------- | ------- | ----------- |
|   1 | `'abc'` | `text`    | `42.0`  | `real`      |
|   2 | `'42'`  | `text`    | `NULL`  | `null`      |
|   3 | `NULL`  | `null`    | `'n/a'` | `text`      |
|   4 | `X'41'` | `blob`    | `2.5`   | `real`      |

- `code CHAR(2)` ima `TEXT` afinitet: broj `42` upisan u drugom redu pretvoren je u tekst `'42'`.

- `SQLite` u običnoj tabeli ne nameće dužinu `(2)`, pa prihvata i `'abc'`. To ne znači da drugi `DBMS`-ovi isto tumače `CHAR(2)`.

- Ista `code` kolona može sadržati `NULL` ili `BLOB`: **afinitet ne znači da sve vrednosti moraju biti `TEXT`**. Posebna ograničenja u **deklaraciji kolone**, poput `NOT NULL`, mogu dodatno ograničiti vrednosti.

- `amount FLOAT` ima `REAL` afinitet: Tekstualni broj `'42'` pretvara se u `42.0`. Ne-numerički tekst `'n/a'` ostaje `TEXT` u običnoj tabeli.

- U SQL tekstualnom literalu koriste se jednostruki navodnici: `'tekst'`. Apostrof unutar teksta piše se dvaput, na primer `'it''s a value'`. Dvostruki navodnici su namenjeni identifikatorima. Zbog istorijske kompatibilnosti, ako je uključen DQS režim, dvostruko naveden token koji se ne razreši kao identifikator može biti protumačen kao tekstualni literal; ne oslanjaj se na to ponašanje.

- `quote(X)` vraća **TEXT vrednost** koja predstavlja argument kao SQL literal: `quote(NULL)` vraća tekst `NULL`, a `quote(X'41')` vraća tekst `X'41'`. Za tekstualne vrednosti funkcija dodaje jednostruke navodnike i udvostručuje unutrašnje apostrofe; BLOB prikazuje u obliku heksadecimalnog literala. `quote()` pravi prikaz vrednosti, ne vraća originalnu klasu skladištenja. Tekst koji sadrži ugrađeni NUL (`U+0000`) ne može se predstaviti kao SQL tekstualni literal, pa `quote()` vraća zapis skraćen pre prvog takvog znaka.

  Ovaj upit poredi sirovi BLOB sa tekstom koji vraća `quote()`:

  ```sql
  .headers off
  .mode quote
  SELECT
      X'41' AS raw_blob,
      quote(X'41') AS blob_as_sql,
      typeof(quote(X'41')) AS result_type,
      hex(quote(X'41')) AS result_bytes;
  ```

  **IZLAZ U CLI-JU:**

  ```text
  x'41','X''41''','text','5827343127'
  ```

  U `.mode quote` CLI prikazuje sirovi BLOB kao `x'41'`, a tekst `X'41'` koji je vratila funkcija kao `'X''41'''`. Spoljašnji navodnici i udvostručeni unutrašnji apostrof pripadaju CLI-jevom prikazu tekstualnog rezultata; oni nisu deo vrednosti `X'41'`. `typeof()` potvrđuje da je rezultat `quote()` tekst.

  Ako zatim postaviš `.mode list` i ponoviš isti upit, sa podrazumevanim separatorom `|` prikaz je:

  ```text
  A|X'41'|text|5827343127
  ```

  Ovde CLI prikazuje bajt `0x41` sirovog BLOB-a kao ASCII znak `A`. Tekst `X'41'` u drugoj koloni i dalje je samo rezultat funkcije `quote()`, a ne BLOB. `hex()` vraća tekst `5827343127`, odnosno heksadecimalne cifre bajtova teksta `X'41'`; prefiks `X'...'` nije deo rezultata `hex()`.

- Izlazni režim CLI-ja menja **prikaz**, ne vrednosti vraćene upitom. `typeof()` pokazuje klasu skladištenja vrednosti ili izraza, ne deklarisani tip kolone; `PRAGMA table_info(...)` prikazuje deklarisani tip. `hex()` može pomoći da pregledaš bajtove teksta ili BLOB-a. Za sirovi BLOB čiji bajtovi nisu čitljivi tekst, nemoj zaključivati o sadržaju samo iz njegovog prikaza u `.mode list`.

- U `STRICT` tabeli dozvoljene deklaracije su ograničene i `CHAR(2)` i `FLOAT` nisu među dozvoljenim tipovima — više o tome nalazi se u odeljku o `STRICT` tabelama.

- **Afinitet može da konvertuje vrednost ako je to moguće.**

  Na primer, tekstualni zapis `'42'` u koloni sa `INTEGER` afinitetom može biti sačuvan kao broj `42`; vrednost koja ne može da se protumači kao broj može ostati `TEXT`.

  Sledeći primer koristi privremenu tabelu, koja postoji samo u trenutnoj SQLite konekciji. `DROP TABLE IF EXISTS` omogućava da primer bezbedno ponovo pokreneš u istoj konekciji:

  ```sql
  DROP TABLE IF EXISTS temp.affinity_demo;

  CREATE TEMP TABLE affinity_demo (
      integer_value INTEGER,
      text_value TEXT,
      blob_value BLOB
  );

  INSERT INTO affinity_demo
  VALUES ('42', 42, X'53514C');

  SELECT
      typeof(integer_value) AS integer_class,
      typeof(text_value) AS text_class,
      typeof(blob_value) AS blob_class
  FROM affinity_demo;
  ```

  Uobičajeni rezultat je `integer`, `text` i `blob`. Afinitet `INTEGER` je pretvorio `'42'` u ceo broj, a afinitet `TEXT` je broj `42` sačuvao kao tekst.

---

#### Primer afiniteta kolone INTEGER u SQLite

U ovom primeru prikazujemo kako SQLite koristi afinitet kolone `INTEGER` da konvertuje tekstualni zapis `'42'` u ceo broj `42`.

```mermaid
flowchart LR
    declaration["Deklaracija kolone<br/>INTEGER"] --> affinity["Afinitet kolone<br/>INTEGER"]
    input["Ulazna vrednost<br/>'42' kao TEXT"] --> affinity
    affinity --> stored["Sačuvana vrednost<br/>42 kao INTEGER"]
    stored --> typeof["typeof() vraća<br/>integer"]
```

Obična tabela sa `INTEGER` afinitetom ipak može da sačuva tekst koji nije moguće pretvoriti u broj:

```sql
DROP TABLE IF EXISTS temp.flexible_integer;

CREATE TEMP TABLE flexible_integer (value INTEGER);
INSERT INTO flexible_integer VALUES ('not a number');

SELECT value, typeof(value)
FROM flexible_integer;
```

U običnoj tabeli ovaj primer vraća tekstualnu vrednost `not a number`, čiji je `typeof()` rezultat `text`. Zato deklaracija `INTEGER` sama po sebi ne garantuje da su svi sačuvani podaci celi brojevi.

---

## Strože proveravanje pomoću `STRICT` tabela

SQLite podržava `STRICT` tabele od verzije 3.37.0. One proveravaju tipove prilikom upisa i odbijaju vrednosti koje ne mogu bezbedno da se konvertuju u deklarisani tip.

```sql
DROP TABLE IF EXISTS temp.strict_demo;

CREATE TEMP TABLE strict_demo (
    value INTEGER
) STRICT;

INSERT INTO strict_demo VALUES (42.0);

SELECT value, typeof(value)
FROM strict_demo;
```

**IZLAZ:**

```text
╭───────┬───────────────╮
│ value │ typeof(value) │
╞═══════╪═══════════════╡
│ 42    │ integer       │
╰───────┴───────────────╯
```

Vrednost `42.0` može bez gubitka podataka da se pretvori u ceo broj `42`, pa je upis dozvoljen i `typeof(value)` vraća `integer`. Nekompatibilan tekst kao `'not a number'` bio bi odbijen za ovu kolonu.

`STRICT` reguliše dozvoljene tipove, ali običnoj koloni poput `value INTEGER` ne dodaje automatski `NOT NULL`, `UNIQUE` ni `CHECK` ograničenja. Takva kolona i dalje može da primi `NULL`; obaveznost se navodi posebno kao `value INTEGER NOT NULL`.

```sql
DROP TABLE IF EXISTS temp.strict_demo;

CREATE TEMP TABLE strict_demo (
    value INTEGER
) STRICT;

INSERT INTO strict_demo VALUES (NULL);

SELECT value, typeof(value)
FROM strict_demo;
```

**IZLAZ:**

```text
╭───────┬───────────────╮
│ value │ typeof(value) │
╞═══════╪═══════════════╡
│ NULL  │ null          │
╰───────┴───────────────╯
```

Konverzija u `INTEGER` mora biti bez gubitka: `42.0` može postati `42`, dok `42.5` ne može i biće odbijeno.

Važan izuzetak: kolone koje čine `PRIMARY KEY` u `STRICT` tabeli implicitno su `NOT NULL`. Ipak, ako se u posebnu kolonu `INTEGER PRIMARY KEY` unese `NULL`, SQLite automatski dodeljuje jedinstvenu celobrojnu vrednost umesto da sačuva `NULL`. Primer:

```sql
DROP TABLE IF EXISTS temp.strict_demo;

CREATE TEMP TABLE strict_demo (
    id INTEGER PRIMARY KEY
) STRICT;

INSERT INTO strict_demo VALUES (NULL);

SELECT * FROM strict_demo;
```

**IZLAZ:**

```text
╭────┬────╮
│ id │    │
╞════╪════╡
│ 1  │    │
╰────┴────╯
```

U `STRICT` tabelama mogu se deklarisati tipovi `INT`, `INTEGER`, `REAL`, `TEXT`, `BLOB` i `ANY`. Tipovi poput `VARCHAR(50)`, `BOOLEAN` i `DATE` nisu dozvoljeni kao deklaracije kolona u `STRICT` tabeli. `ANY` dozvoljava bilo koju klasu skladištenja bez uobičajenih konverzija afiniteta. Primer:

```sql
DROP TABLE IF EXISTS temp.strict_demo;

CREATE TEMP TABLE strict_demo (
    value ANY
) STRICT;

INSERT INTO strict_demo VALUES ('neki tekst'), (42), (3.14);

SELECT * FROM strict_demo;
```

**IZLAZ:**

```text
╭───────────────╮
│ value         │
╞═══════════════╡
│ neki tekst    │
│ 42            │
│ 3.14          │
╰───────────────╯
```

```sql
SELECT typeof(value)
FROM temp.strict_demo;
```

**IZLAZ:**

```text
╭───────────────╮
│ typeof(value) │
╞═══════════════╡
│ text          │
│ integer       │
│ real          │
╰───────────────╯
```

`temp.strict_demo` izričito bira šemu `temp`. Ovde bi i `FROM strict_demo` vratio isti rezultat, jer SQLite kod nekvalifikovanog imena prvo traži objekat u `temp`, a zatim u `main` i priključenim bazama.

Ako tabela istog imena postoji i u `temp` i u `main`, nekvalifikovano ime označava privremenu tabelu; napiši `main.strict_demo` da izričito izabereš tabelu iz glavne baze.

Ako privremena tabela ne postoji, `FROM temp.strict_demo` neće pasti nazad na `main`, dok nekvalifikovani `FROM strict_demo` može pronaći tabelu tamo. Privremene tabele postoje samo u trenutnoj konekciji.

U ovom primeru se vidi da kolona deklarisana kao `ANY` može sadržati **vrednosti različitih klasa skladištenja**, a `SQLite` ih čuva u **originalnom obliku** bez automatske konverzije.

**NAPOMENA:** Proveri verziju SQLite-a pre nego što koristiš ovu funkciju u projektu:

```sql
SELECT sqlite_version();
```

Verzija može da se razlikuje između `SQLite CLI`-ja, `Python`-a i drugih alata, pa je proveri u alatu u kojem izvršavaš upite.

---

## Boolean vrednosti

SQLite nema posebnu `BOOLEAN` klasu skladištenja. Logičke vrednosti se obično predstavljaju celim brojevima `0` i `1`. SQLite prihvata i reči `TRUE` i `FALSE` kao zamene za `1` i `0`:

```sql
SELECT TRUE, typeof(TRUE), FALSE, typeof(FALSE);
```

`typeof(TRUE)` vraća `integer`. Kolona deklarisana kao `BOOLEAN` ima `NUMERIC` afinitet u običnoj SQLite tabeli; sama deklaracija ne stvara strogo ograničen boolean tip.

SQLite prepoznaje `TRUE` i `FALSE` kao takve zamene počevši od verzije 3.23.0. U starijim verzijama te reči mogu biti protumačene kao nazivi kolona ili drugih identifikatora.

---

## Datum i vreme

SQLite nema posebnu klasu skladištenja za datum ili vreme. Datume i vremena možeš sačuvati kao:

| Predstava       | Primer                         |
| --------------- | ------------------------------ |
| ISO 8601 tekst  | `'2025-03-08 14:30:00'`        |
| Julian day broj | Realna numerička vrednost      |
| Unix vreme      | Ceo broj sekundi od Unix epohe |

SQLite ima funkcije za čitanje i obradu uobičajenih formata datuma i vremena. U aplikaciji izaberi jasan i dosledan format, uključi vremensku zonu kada je bitna i dokumentuj da li je Unix vrednost izražena u sekundama ili milisekundama.

Slično tome, deklaracija `DATE` nema poseban efekat kao namenski datum tip u strogo tipiziranoj bazi: u običnoj tabeli dobija `NUMERIC` afinitet, a stvarna vrednost i dalje ima jednu od pet klasa skladištenja.

---

## Brojevi sa decimalama i novčani iznosi

`REAL` koristi binarnu reprezentaciju brojeva sa pokretnim zarezom, pa neke decimalne vrednosti ne mogu biti predstavljene potpuno tačno. Deklaracija `DECIMAL(10,2)` u običnoj SQLite tabeli daje `NUMERIC` afinitet, ali ne stvara rigidnu, fiksno-decimalnu klasu.

Chinook tabela `tracks` deklariše `UnitPrice` kao `NUMERIC(10,2)`, ali `typeof(UnitPrice)` u postojećim redovima vraća `real`. Za novčane proračune koji zahtevaju tačnost nemoj pretpostaviti da sama deklaracija `NUMERIC(10,2)` rešava sve probleme preciznosti. Razmotri čuvanje najmanjih novčanih jedinica kao celih brojeva, na primer centi, ili pažljivo izaberi decimalni pristup.

---

## Veza sa SQLAlchemy 2.0

Važno je razlikovati tri stvari:

1. **Python anotaciju** — koji tip vrednosti aplikacija očekuje za atribut.
2. **SQLAlchemy tip i mapiranje** — kako se atribut povezuje sa kolonom i koji SQL tip SQLAlchemy koristi za određeni DBMS.

3. **Deklaraciju kolone u bazi** — tip i ograničenja zapisana u `CREATE TABLE`, koja zatim tumači konkretan DBMS.

Primer:

```python
from decimal import Decimal

from sqlalchemy import Integer, Numeric
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


class Example(Base):
    __tablename__ = "example"

    id: Mapped[int] = mapped_column(primary_key=True)
    duration_ms: Mapped[int] = mapped_column(Integer)
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
```

- `Mapped[int]` i `Mapped[Decimal]` označavaju ORM mapirane atribute i navode tip Python vrednosti koja se očekuje pri radu sa objektom. `Mapped` je SQLAlchemy anotacija; `int` i `Decimal` su Python tipovi.

- `mapped_column(Integer)` i `mapped_column(Numeric(10, 2))` navode SQLAlchemy tipove kolona. SQLAlchemy koristi njih i deklarativno mapiranje da sastavi metapodatke i, kada se šema pravi ili menja, da generiše DDL za izabrani DBMS.

- Ako SQLAlchemy tip izostaviš, SQLAlchemy 2 može često da ga izvede iz `Mapped` anotacije. Eksplicitno navođenje tipa je dozvoljeno i može učiniti nameru jasnijom.

- `NOT NULL`, primarni ključ i druge osobine kolone predstavljaju dodatna pravila šeme. U primeru je `price` po podrazumevanom ponašanju obavezan zato što je anotacija `Mapped[Decimal]` ne-opciona; `Mapped[Decimal | None]` obično signalizira opcionalnu vrednost, osim ako je `nullable` izričito podešen drugačije.

U [FastAPI modelu aplikacije](../../../app/models.py) ista ideja se vidi u `Item`: `Mapped[int]` i `Mapped[str]` su tipovi mapiranih atributa, dok `Integer`, `String(120)`, `String(500)` i `nullable` određuju SQLAlchemy mapiranje i osobine kolona. Leva strana zato nije „Python tip koji ORM automatski pretvara u tip baze“ u potpunosti: SQLAlchemy koristi anotaciju kao tipsku informaciju i ponekad kao osnovu za zaključivanje, a SQLAlchemy SQL tip i DBMS dijalekt određuju DDL i prenos vrednosti.

Kada se model prevede u SQL, **SQLAlchemy dijalekt** prilagođava tipove ciljnoj bazi. Na primer, `String(120)` se u ovom modelu kompajlira kao `VARCHAR(120)` i za SQLite i za PostgreSQL, dok se `Integer` sa primarnim ključem u primeru `Item` prikazuje kao `INTEGER` u SQLite DDL-u, a kao `SERIAL` u PostgreSQL DDL-u. Zatim SQLite ili PostgreSQL primenjuje svoja pravila na tu deklaraciju. Isti SQLAlchemy tip zato ne znači da svi DBMS-ovi imaju identično ponašanje, ograničenja ili fizičko čuvanje vrednosti.

U SQLite običnoj tabeli `VARCHAR(120)` i dalje daje `TEXT` afinitet; sama dužina `(120)` ne ograničava tekst na 120 znakova. Slično, SQLite `INTEGER` afinitet nije strogo pravilo da svaka vrednost u običnoj tabeli mora biti integer. PostgreSQL, nasuprot tome, proverava vrednosti prema deklarisanom tipu kolone strože. To je razlog da razlikujemo SQLAlchemy tip, SQL deklaraciju kolone, afinitet SQLite-a i stvarnu SQLite klasu vrednosti.

ORM mapiranje takođe nije automatska migracija postojeće baze. SQLAlchemy može koristiti mapu objekat–tabela za upite i upise. DDL nastaje kada se eksplicitno kreira šema (na primer `Base.metadata.create_all()` za tabele koje ne postoje) ili kada se primeni migracija. Promena modela sama po sebi ne menja postojeću tabelu; za promenu postojeće šeme koristi se migracija. Python anotacija je prvenstveno tipska informacija i sama po sebi nije runtime validacija svake dodeljene vrednosti. Validacija API ulaza i ograničenja baze rešavaju druge delove tog problema.

Za ovu lekciju je najvažnije razumeti SQLite-ovih pet klasa skladištenja, afinitet i konverzije, `typeof()`, kao i šta `STRICT` menja. Nije potrebno napamet učiti svako ime deklarisanog tipa niti interne detalje SQLite-a. Kasnije, pri radu sa PostgreSQL-om ili MySQL-om, naučićemo tipove, pravila provere i razlike koje važe za taj konkretan DBMS.

---

## Česte greške

- **Mešaš deklaraciju kolone sa stvarnom klasom vrednosti:** upotrebi `typeof()` da proveriš sačuvanu vrednost.

- **Pretpostaviš da `INTEGER` u običnoj tabeli odbacuje sav tekst:** SQLite može sačuvati tekst koji se ne može pretvoriti u broj.

- **Tražiš poseban `BOOLEAN`, `DATE` ili `DATETIME` storage class:** SQLite ima pet klasa skladištenja; ove deklaracije utiču na afinitet.

- **Smatraš da je `NUMERIC(10,2)` garancija tačne decimalne aritmetike:** u SQLite-u se vrednost može sačuvati kao `REAL`.

- **Mešaš `TEXT` i `BLOB`:** tekst su znakovi, a BLOB su bajtovi.
- **Misliš da `typeof()` pokazuje deklaraciju kolone:** pokazuje klasu vrednosti u tom izrazu ili redu.

---

## Provera razumevanja

**1. Koje su pet klasa skladištenja u SQLite-u?**

- `NULL` — nedostajuća ili nepoznata vrednost;
- `INTEGER` — ceo broj;
- `REAL` — približan broj sa pokretnim zarezom;
- `TEXT` — tekstualni niz;
- `BLOB` — binarni podaci.

Klasa opisuje **pojedinačnu vrednost**, a ne samu deklaraciju kolone. Deklarisani tip ipak nije nebitan: afinitet može da konvertuje vrednost pri upisu, a ograničenja i `STRICT` mogu uticati na to šta je dozvoljeno.

**2. Šta vraća `typeof()`?**

- `typeof()` vraća tekst `null`, `integer`, `real`, `text` ili `blob`: klasu rezultata izraza, odnosno vrednosti kolone u konkretnom redu. Na primer, `typeof('42')` je `text`, a `typeof(42)` je `integer`.

- Ne vraća deklaraciju kolone. Nju možeš pogledati pomoću `PRAGMA table_info(naziv_tabele)`.

**3. Koja je razlika između deklarisanog tipa i afiniteta kolone?**

- **Deklarisani tip** je naziv koji je autor šeme naveo u `CREATE TABLE`, na primer `VARCHAR(50)`.
- **Afinitet** je SQLite-ovo pravilo izvedeno iz deklaracije; za `VARCHAR(50)` to je `TEXT`. On utiče na pokušaje konverzije pri upisu, a može uticati i na poređenja.

- **Klasa vrednosti** je ono što `typeof()` pokazuje za konkretnu vrednost: na primer, broj `42` upisan u takvu kolonu obično postaje tekst `'42'`, ali `NULL` i `BLOB` mogu ostati svoje klase ako ograničenja to dozvoljavaju.

**4. Može li obična kolona deklarisana kao `INTEGER` da sadrži vrednost klase `TEXT`?**

- Da, u običnoj koloni bez ograničenja koja to zabranjuju: `'42'` se obično pretvara u `INTEGER`, a `'not a number'` ostaje `TEXT`. Ako se broj može predstaviti samo sa razlomljenim delom, kao `42.5`, može ostati `REAL`.

- **Izuzetak:** posebna kolona `INTEGER PRIMARY KEY`, koja je alias za `rowid`, mora sadržati celobrojni ključ; nije isto što i obična kolona `INTEGER`.

**5. Šta `STRICT` tabela proverava?**

- Kod kolone koja nije `ANY`, SQLite pokušava konverziju u deklarisani tip. Ako nenulta vrednost ne može da se konvertuje bez gubitka, upis se odbija greškom; `NULL` je dozvoljen ako ga ograničenja ne zabranjuju.

- U `STRICT` tabeli svaka kolona mora imati jedan od dozvoljenih tipova: `INT`, `INTEGER`, `REAL`, `TEXT`, `BLOB` ili `ANY`. Kolona `ANY` čuva bilo koju klasu bez ove konverzije, uz primenu ostalih ograničenja.

**6. Kako se u SQLite-u obično predstavljaju boolean vrednosti?**

- Obično kao celobrojni `0` za `FALSE` i `1` za `TRUE`, jer SQLite nema posebnu **klasu skladištenja** za boolean. `TRUE` i `FALSE` obično su alternativni zapisi za `1` i `0`.

- U običnoj tabeli deklaracija `BOOLEAN` daje `NUMERIC` afinitet, ali sama ne ograničava vrednosti na `0` i `1`. Za to možeš dodati `CHECK (kolona IN (0, 1))`; ako ni `NULL` nije dozvoljen, dodaj i `NOT NULL`.

**7. Koje su tri uobičajene predstave datuma i vremena u SQLite-u?**

- U SQLite-u se datumi i vremena obično predstavljaju na tri načina:
  1. `TEXT`: na primer `'2025-03-08 14:30:00'`.
  2. `INTEGER`: Unix vreme kao broj sekundi od `1970-01-01 00:00:00 UTC`.
  3. `REAL`: Julian day broj — broj dana od referentnog početka Julian day sistema; razlomljeni deo predstavlja deo dana.

To su uobičajene konvencije, ne posebne SQLite klase za datum i vreme. Aplikacija može koristiti i drugu preciznost ili jedinicu, ali je treba jasno dokumentovati i uzeti u obzir pri korišćenju SQLite funkcija za datum.

**8. Zašto `NUMERIC(10,2)` ne treba automatski smatrati garancijom tačnih novčanih proračuna?**

- U običnoj SQLite tabeli `NUMERIC(10,2)` daje `NUMERIC` afinitet, ali ne nameće ukupno deset cifara niti dve decimale. Vrednost može biti sačuvana kao `INTEGER`, `REAL` ili, u zavisnosti od ulaza i ograničenja, druga klasa — nije svaka vrednost automatski `REAL`.

- `REAL` koristi binarni pokretni zarez, koji ne može tačno predstaviti sve decimalne iznose; zato može doći do odstupanja u računanju. Jedna mogućnost je čuvanje iznosa u najmanjim jedinicama, na primer `199` centi za 1,99, uz pažnju na valutu, zaokruživanje i opseg celih brojeva. Druga je pažljivo osmišljen decimalni pristup; sama deklaracija `NUMERIC(10,2)` ga ne garantuje.

**9. Da li `STRICT` automatski znači `NOT NULL` i zašto `42.0` može u `INTEGER`, a `42.5` ne može?**

- Obična kolona `value INTEGER` u `STRICT` tabeli može da primi `NULL` ako nema `NOT NULL` ili drugo ograničenje koje to sprečava. Izuzetak za kolone primarnog ključa objašnjen je u odeljku o `STRICT` tabelama.

- `42.0` može bez gubitka postati ceo broj `42` i biće prihvaćen. `42.5` ne može postati ceo broj bez gubitka razlomljenog dela, pa će upis biti odbijen.

Za dodatnu proveru pogledaj zvaničnu dokumentaciju: [SQLite tipovi i afinitet](https://www.sqlite.org/datatype3.html) i [STRICT tabele](https://www.sqlite.org/stricttables.html).

---

## Vežbe

### Vežba 1 — Proveri klase vrednosti

Pokreni upit:

```sql
SELECT
    typeof(100),
    typeof(10.5),
    typeof('SQLite'),
    typeof(X'53514C'),
    typeof(NULL);
```

Zapiši koju klasu vraća svaki izraz i poveži je sa pet klasa iz tabele na početku lekcije.

---

### Vežba 2 — Istraži afinitet

1. Pokreni primer `affinity_demo` iz lekcije.
2. Zabeleži šta se dogodilo sa tekstom `'42'` u koloni `INTEGER`.
3. Zabeleži šta se dogodilo sa brojem `42` u koloni `TEXT`.
4. Proveri klase vrednosti pomoću `typeof()`.

---

### Vežba 3 — Uporedi običnu i strogu tabelu

1. Pokreni primer `flexible_integer` u privremenoj tabeli i proveri `typeof(value)`.
2. Pokreni primer `strict_demo`.
3. Objasni zašto se kompatibilna vrednost `42.0` prihvata u `STRICT` koloni `INTEGER`.
4. Predvidi šta bi se dogodilo kada bi pokušao da upišeš `'not a number'` u tu strogu kolonu.

---

### Vežba 4 — Istraži Chinook tipove

1. Izvrši `PRAGMA table_info(tracks);`.
2. Zapiši deklarisane tipove kolona `TrackId`, `Name`, `Milliseconds` i `UnitPrice`.
3. Izvrši `SELECT typeof(TrackId), typeof(Name), typeof(Milliseconds), typeof(UnitPrice) FROM tracks LIMIT 1;`.
4. Uporedi deklarisane tipove sa stvarnim klasama vrednosti.

---

### Vežba 5 — Razlikuj BLOB, `quote()` rezultat i CLI prikaz

1. Uporedi sirovi BLOB `X'41'` sa rezultatom `quote(X'41')`.
2. Pokreni rešenje u SQLite CLI-ju sa `.headers off` i `.mode quote`, pa ponovi upit sa `.mode list`.
3. Objasni zašto se tekst `X'41'` u prvom režimu prikazuje kao `'X''41'''`, dok se sirovi BLOB u drugom režimu prikazuje kao `A`.
4. Uporedi `typeof()` i `hex()` rezultate. Koja je klasa rezultata `quote()`, i koji bajtovi čine tekst koji je vratila ta funkcija?

Ovi upiti su samo izrazi i ne menjaju nijednu tabelu.

---

### Vežba 6 — Escapuj apostrof i proveri ugrađeni NUL

1. Napiši SQL tekstualni literal za tekst `it's a value` i uporedi ga sa rezultatom `quote()`.
2. Napravi tekst `left`, zatim NUL znak, pa `right` pomoću `char(0)`.
3. Uporedi bajtove izvornog teksta i rezultata `quote()`. Objasni zašto se deo posle NUL znaka ne pojavljuje u zapisu koji vraća `quote()`.

Rešenja proveri u odgovarajućim blokovima fajla [08_sqllite_data_types.sql](../playground/sql/02_retriving_data_and_manipulating_data/08_sqllite_data_types.sql).

---

## Vežba u SQLAlchemy 2.0

1. Pokreni [ORM primer za lekciju 08](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/08_data_types.py). Uporedi SQLAlchemy mapiranje `NUMERIC(10, 2)` sa rezultatom SQLite `typeof(UnitPrice)`.
2. Objasni zašto Python vrednost može biti `Decimal`, dok SQLite prijavi `real` za skladišnu klasu iste vrednosti.
3. Uporedi sa [SQL Playground skriptom](../playground/sql/02_retriving_data_and_manipulating_data/08_sqllite_data_types.sql). Provere afiniteta i `STRICT` rade se SQL `TEMP` tabelama; Chinook ORM primer samo čita postojeće vrednosti i ne pokušava da menja šemu.
