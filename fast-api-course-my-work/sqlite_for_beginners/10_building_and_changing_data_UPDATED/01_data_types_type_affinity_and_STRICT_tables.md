# 01 - Tipovi podataka, afinitet tipa i STRICT tabele

## Cilj lekcije

Sam želi da pokrene prodaju poklon kartica u Brightwater-u i pre kreiranja nove tabele mora da shvati kako SQLite čuva vrednosti. Za razliku od mnogih drugih relacijskih baza, SQLite ne čuva svaku kolonu isključivo u klasi koju je programer napisao u `CREATE TABLE`.

U ovoj lekciji učiš:

- pet klasa skladištenja u SQLite-u;
- razliku između klase vrednosti i deklarisanog tipa kolone;
- šta je tip afinitet i kako utiče na konverziju;
- kada će obična tabela mirno prihvatiti vrednost pogrešnog tipa;
- kako `STRICT` tabele nameću stroža pravila;
- kako proveriti stvarnu klasu vrednosti pomoću `typeof()`;
- kako isti koncept primeniti u `SQLAlchemy 2.0` bez menjanja Brightwater baze.

Prethodna lekcija: [Projekt 2 - analiza prodaje](../09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md).

Sledeća lekcija: `02 - CREATE TABLE, ključevi, ograničenja i FK`. Prvo razumemo vrste skladištenja i ponašanje kolona, pa tek onda projektešemo gift-card tabelu sa ključevima i ograničenjima.

Materijal je napravljen prema [transkriptu](../transcripts/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables_transcript.txt), kursnom [primeru tipova](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/24_data_types.sql) i [odgovorima na vežbe](../07_course_updates_intro/SQLite_course_lesson_files/4%20Exercise%20answers/exercise_answers.sql).

---

## 1. Pet klasa skladištenja

Za svaku konkretnu vrednost `SQLite` **bira** jednu od **pet klasa skladištenja:**

| Klasa skladištenja | Značenje                                                              | Primer               |
| ------------------ | --------------------------------------------------------------------- | -------------------- |
| `NULL`             | nedostaje vrednost ili je vrednost nepoznata                          | `NULL`               |
| `INTEGER`          | ceo broj u rasponu od `-9223372036854775808` do `9223372036854775807` | `42`, `-7`           |
| `REAL`             | 64-bitni realni broj sa pokretnim zarezom                             | `4.2`, `9.99`        |
| `TEXT`             | tekst                                                                 | `'gift'`             |
| `BLOB`             | neobrađeni binarni bajtovi                                            | `X'00'`, `X'53414D'` |

Ovo su klase pojedinačnih vrednosti, ne liste dozvoljenih SQL tipova za ceo server. SQLite nema posebnu klasu skladištenja samo za datume, booleane ili novac. SQL funkcija ili tabela moraju izabrati način kako čuvaju takve vrednosti:

- `Datumi` se obično čuvaju kao `TEXT` u ISO formatu ili kao `INTEGER`/`REAL` brojevima;
- `Boolean` vrednost može da se čuva kao `INTEGER` 0 ili 1;
- `Novac` se može čuvati kao celobrojni iznos u najmanjoj jedinici;
- `Slika` ili drugi sirovi fajl može biti `BLOB`.
- `JSON` ili slični strukturirani podaci mogu biti čuvani kao `TEXT` ili `BLOB`, u zavisnosti od implementacije.
- `NULL` je posebna klasa skladištenja koja označava nedostajuću ili nepoznatu vrednost. Kod `WHERE` uslova i drugih SQL izraza, `NULL` se tretira posebno i zahteva eksplicitnu proveru sa `IS NULL` ili `IS NOT NULL`.

**NAPOMENA:** Poređenje sa `NULL` pomoću standardnih operatora (`=`, `!=`, `<`, `>`) uvek vraća `NULL`, što se tretira kao `FALSE` u uslovima. Zbog toga se za eksplicitno i pravilno poređenje koristi `IS NULL` ili `IS NOT NULL`.

Sam tekstualni sadržaj nema isti oblik kao jedan odvojen SQLite tip. Na primer, `'42'` u SQL-u je `TEXT`, dok je `42` necitirani literal celog broja.

---

## 1.1 Mentalni model: pet odvojenih slojeva

Ako samo zapamtiš pet klasa skladištenja, lako možeš pogrešno zaključiti da se deklarisani tip kolone ponaša kao u PostgreSQL-u. Zato razdvoj pet pitanja:

| Sloj                     | Pitanje koje odgovara                              | Primer                                                |
| ------------------------ | -------------------------------------------------- | ----------------------------------------------------- |
| 1. Vrednost              | Koja je stvarna SQLite klasa vrednosti?            | `42 -> integer`, `'42' -> text`                       |
| 2. Deklaracija           | Šta je napisano u `CREATE TABLE`?                  | `n INTEGER`, `price REAL`, `name TEXT`                |
| 3. Afinitet              | Kako obična SQLite tabela obrađuje deklaraciju?    | `INTEGER` afinitet pokušava konverziju                |
| 4. Ograničenje           | Da li je vrednost zabranjena posebnim pravilom?    | `NOT NULL`, `UNIQUE`, `CHECK`, `REFERENCES`           |
| 5. Dijalekt i aplikacija | Kako SQLAlchemy i Python tumače dobiveni rezultat? | `Integer`, `REAL`, `Mapped[float]`, `Mapped[Decimal]` |

Najvažniji put za učenje je:

Diagram toka obrade vrednosti kroz SQLite slojeve:

```mermaid
flowchart TD
    A[SQL vrednost] --> B[proverava se njena klasa]
    B --> C[kolona može imati afinitet]
    C --> D[afinitet može pokušati konverziju]
    D --> E[ograničenja mogu odbiti ili dopuniti vrednost]
    E --> F[DBAPI i SQLAlchemy pretvaraju rezultat u Python vrednost]
```

Ili vizualno u tekstualnom obliku kroz jednostavan tekstualni dijagram koji prikazuje tok obrade vrednosti kroz SQLite slojeve.

```text
SQL vrednost
    -> proverava se njena klasa
    -> kolona može imati afinitet
    -> afinitet može pokušati konverziju
    -> ograničenja mogu odbiti ili dopuniti vrednost
    -> DBAPI i SQLAlchemy pretvaraju rezultat u Python vrednost
```

Jednu upisanu Python vrednost možemo pogledati kroz tri različita „tipa“:

```python
value = "42"
# 1. Python tip pre INSERT-a
print(type(value).__name__)  # str
```

Ako je ista vrednost upisana u:

```sql
CREATE TABLE demo (n INTEGER);
INSERT INTO demo VALUES ('42');
```

Onda je rezultat u bazi `integer 42`, što znači da se Python `str "42"` može promeniti u SQLite `INTEGER` klasu zahvaljujući `afinitetu` i `konverziji`.

Ako je ista vrednost upisana u:

```sql
CREATE TABLE demo (n TEXT);
INSERT INTO demo VALUES (42);
```

Onda `SQLite` u toj koloni čuva tekst `"42"` i `typeof(n)` vraća `text`.

Ovaj primer pokazuje da tip kolone nije apsolutno pravilo i ne određuje konačni tip vrednosti. **Isti način upisa i isti Python tip mogu dati različite rezultate zavisno od kolone i pravila tabele**.

U `SQLite`-u **afinitet kolone (preporučeni tip kolone određen pravilima afiniteta) i pravila tabele imaju presudnu ulogu u određivanju stvarnog tipa sačuvane vrednosti**. Afinitet određuje kako će SQLite pokušati da konvertuje upisanu vrednost u skladu sa očekivanim tipom kolone, dok pravila tabele (kao što su `NOT NULL`, `UNIQUE`, `CHECK` i `REFERENCES`) mogu dodatno ograničiti ili modifikovati vrednost pre nego što bude sačuvana.

---

## 2. Kako `typeof()` čita stvarnu vrednost

Funkcija `typeof()` vraća klasu vrednosti koja je stvarno sačuvana ili izračunata:

```sql
SELECT
    typeof(42) AS celi_broj,
    typeof(4.2) AS real_broj,
    typeof('42') AS tekst,
    typeof(NULL) AS prazna_vrednost,
    typeof(X'00') AS blob;
```

Očekivan rezultat na proverenom SQLite 3.45.1 je:

| celi_broj | real_broj | tekst  | prazna_vrednost | blob   |
| --------- | --------- | ------ | --------------- | ------ |
| `integer` | `real`    | `text` | `null`          | `blob` |

`'42'` je tekst zato što ga jednostruki SQL navodnici čine tekstualnim literatom. `X'00'` je heksadecimalni zapis male BLOB vrednosti.

`typeof()` ne vraća deklaraciju `INTEGER`, `TEXT` ili `REAL` iz `CREATE TABLE`. Ono vraća stvarnu klasu rezultata u konkretnom redu.

U `SQLite`-u deklarisani tip kolone i afinitet određuju kako će vrednost biti konvertovana prilikom upisa, ali ne garantuju konačni tip sačuvane vrednosti.

Ako zadaš upit nad kolonom, razlika je jasna:

```sql
PRAGMA table_info(products);

SELECT
    typeof(unit_price),
    typeof(sku)
FROM products
LIMIT 1;
```

`PRAGMA table_info()` prikazuje deklarisani tip kolona, dok `typeof()` proverava vrednost koja je sačuvana u odgovarajućem redu. Iste dve informacije ne opisuju isti pojam.

---

## 3. Deklarisani tip i afinitet

U SQL-u tip kolone pišeš pri `CREATE TABLE`:

```sql
CREATE TABLE demo (
    id INTEGER,
    title TEXT,
    price REAL
);
```

U **običnoj SQLite tabeli** taj deklarisani tip ne znači nužno strogi tip kolone. Prvo se iz njega određuje **afinitet**:

```text
deklaracija tipa -> pravilo afiniteta -> pokušaj konverzije vrednosti
```

Afinitet je preporučena klasa skladištenja, ne obavezan tip za svaku vrednost. Stoga obična tabela može čuvati razne klase u istoj koloni, ako nema dodatnih ograničenja koja sprečavaju takav upis.

---

### Pravila afiniteta

SQLite pravi afinitet prema tekstualnom nazivu deklaracije, sledećim redosledom:

| Ako deklaracija sadrži            | Afinitet  | Primeri                                       |
| --------------------------------- | --------- | --------------------------------------------- |
| `INT`                             | `INTEGER` | `INTEGER`, `BIGINT`, `INT`                    |
| `CHAR`, `CLOB` ili `TEXT`         | `TEXT`    | `TEXT`, `VARCHAR(50)`, `CHAR(10)`             |
| `BLOB` ili nema deklarisanog tipa | `BLOB`    | `BLOB`                                        |
| `REAL`, `FLOA` ili `DOUB`         | `REAL`    | `REAL`, `FLOAT`, `DOUBLE PRECISION`           |
| ništa od navedenog                | `NUMERIC` | `NUMERIC`, `DECIMAL(10,2)`, `BOOLEAN`, `DATE` |

Pravila se proveravaju prvim delom redosleda koji odgovara. Zbog toga je preporučljivo u novim tabelama koristiti jasne kanonske tipove `INTEGER`, `REAL`, `TEXT`, `BLOB` i, po potrebi, `NUMERIC`.

Afinitet se ne ponaša isto u svim DBMS-ovima. Drugi sistem može `VARCHAR(50)` tretirati kao ograničenje dužine, dok u SQLite-u `VARCHAR(50)` dobija `TEXT` afinitet i sam po sebi ne ograničava dužinu. Nazivi tipova zato nisu prenosiva pravila — moramo proveriti način konkretnog DBMS-a.

---

## 4. Primer normalne tabele sa afinitetom

Pokreni novu memorijsku bazu:

```bash
sqlite3 :memory:
```

Zatim napravi privremenu tabelu:

```sql
CREATE TEMP TABLE tloose (
    n INTEGER
);

INSERT INTO tloose (n)
VALUES
    (1),
    ('2'),
    ('three');

SELECT
    n,
    typeof(n) AS storage_class
FROM tloose;
```

Rezultat:

|       n | storage_class |
| ------: | ------------- |
|       1 | `integer`     |
|       2 | `integer`     |
| `three` | `text`        |

Prvi red je već celobrojna vrednost. Drugi red je tekstualni literal `'2'`, ali `n INTEGER` ima `INTEGER` afinitet i vrednost se može bez gubitka pretvoriti u celobrojni broj `2`.

Treći red, `'three'`, ne može da se pretvori u broj. Zato obična tabela prihvata ga kao `TEXT`. Uobičajeni program koji čita kolonu može pogrešno pretpostaviti da je svaka vrednost celobrojna i da se tome ne treba uvek pridati.

Ovo je primer zbog kojeg se tvrdi da je afinitet fleksibilan:

- konvertibilni tekst pokušava da se pretvori;
- vrednost koja se ne može konvertovati ostaje tekst;
- druga ograničenja, poput `NOT NULL` ili `CHECK`, mogu da odbiju red;
- afinitet sam po sebi ne garantuje da su sve vrednosti iste klase.

U vežbama sa podacima iz fajlova ili drugog sistema ovaj problem može ostati neprimećen. Na primer, u početnoj obradi CSV-a unos može izgledati numerički u jednoj liniji, a u drugoj liniji može biti slovo ili rečenica.

---

### 4.1 Kako se vrši obična SQLite konverzija

Afinitet nije univerzalna funkcija koja čuva isti rezultat za sve ulaze. Dve su osnovne situacije:

1. vrednost pokušava da se pretvori u preferirani afinitet;
2. vrednost ostaje u svojoj originalnoj klasi ako konverzija nema smisla.

---

#### Celobrojni afinitet i tekst

```sql
CREATE TEMP TABLE demo_integer (n INTEGER);
INSERT INTO demo_integer VALUES ('123');
SELECT n, typeof(n) FROM demo_integer;
```

Rezultat je `123 | integer`.

Međutim:

```sql
INSERT INTO demo_integer VALUES ('123abc');
SELECT n, typeof(n) FROM demo_integer;
```

`123abc` ne predstavlja tačan celobrojni tekst, pa je u običnoj tabeli ostaje `text`.

Ne treba pretpostaviti da se svaki broj u tekstu uvek pretvara. Tekst mora da odgovara konverziji prema pravilima konkretne kolone i vrednosti.

---

#### REAL afinitet i tekst

```sql
CREATE TEMP TABLE demo_real (n REAL);
INSERT INTO demo_real VALUES ('10');
INSERT INTO demo_real VALUES ('10.5');
INSERT INTO demo_real VALUES ('ten');
SELECT n, typeof(n) FROM demo_real;
```

`'10'` i `'10.5'` mogu da se pretvore u `real`, dok `'ten'` ostaje `text` jer nije numerički tekst.

---

#### TEXT afinitet i broj

```sql
CREATE TEMP TABLE demo_text (n TEXT);
INSERT INTO demo_text VALUES (42);
INSERT INTO demo_text VALUES (4.2);
SELECT n, typeof(n) FROM demo_text;
```

Vrednosti 42 i 4.2 mogu postati tekst, zato se u koloni sa `TEXT` afinitetom često pojavljuju klase `text`.

---

#### NUMERIC afinitet

`NUMERIC` afinitet je najfleksibilniji od ta tri numerička ponašanja. Pokušava da pretvori tekst u celobrojni ili realni broj, ali ne mora tako da radi za svaki broj.

Na primer:

```sql
CREATE TEMP TABLE demo_numeric (n NUMERIC);
INSERT INTO demo_numeric VALUES ('42');
INSERT INTO demo_numeric VALUES ('42.0');
INSERT INTO demo_numeric VALUES ('4.2');
SELECT n, typeof(n) FROM demo_numeric;
```

Rezultat zavisi od oblika teksta i od toga kako SQLite odlučuje da sačuva rezultat. Ove primere ne koristi kao „matematičko pravilo za sve baze“: cilj je da pokaže da `NUMERIC` nije PostgreSQL `NUMERIC` tip sa tačnom decimalnom preciznošću i da ne treba pretpostaviti isti DDL ponašanje u svim sistemima.

---

### 4.2 `NULL` i prostorna vrsta konverzije

Afinitet ne pretvara `NULL` u broj ili tekst:

```sql
CREATE TEMP TABLE demo_null (
    n INTEGER,
    s TEXT
);

INSERT INTO demo_null (n, s) VALUES (NULL, NULL);
SELECT n, typeof(n), s, typeof(s) FROM demo_null;
```

Rezultat ima:

```text
n = NULL, typeof(n) = null
s = NULL, typeof(s) = null
```

Ako kolona nema `NOT NULL`, `NULL` ostaje dozvoljena vrednost. Afinitet i `STRICT` ne postaju zamena za eksplicitno `NOT NULL`.

---

## 5. Zašto se pojavila `STRICT` tabela?

Obična tabela sa `n INTEGER` može prihvatiti `'three'` bez greške. Kada za novu tabelu želimo stroža pravila skladištenja, koristi se `STRICT`.

```sql
CREATE TEMP TABLE tstrict (
    n INTEGER
) STRICT;
```

`STRICT` je opcija koju SQLite podržava od verzije 3.37.0 iz 2021. Pre upotrebe proveri:

```sql
SELECT sqlite_version();
```

Ako je rezultat 3.37.0 ili noviji, možeš kreirati striktni tabelarni objekat. Za primere u starijim instalacijama koristi običnu tabelu i eksplicitne SQL provere.

---

### Koje tipove `STRICT` tabela prihvata?

Za deklaraciju kolone koristi:

| Deklarisani tip | Šta se čuva                                                         |
| --------------- | ------------------------------------------------------------------- |
| `INTEGER`       | celobrojne vrednosti i bezgubitne konverzije u celobrojne vrednosti |
| `REAL`          | realne i celobrojne vrednosti koje se mogu čuvati kao realne        |
| `TEXT`          | tekstualne vrednosti                                                |
| `BLOB`          | samo BLOB vrednosti                                                 |
| `ANY`           | bilo koju od pet klasa bez obaveznog pretvaranja                    |

Nova STRICT tabela ne pretvara automatski svaku kolonu u `NOT NULL`. `NOT NULL` je odvojeno ograničenje:

```sql
CREATE TEMP TABLE strict_user (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
) STRICT;
```

Bez `NOT NULL` kolona može da ima `NULL` čak i u strogoj tabeli:

```sql
INSERT INTO strict_user (name)
VALUES (NULL);
```

Ako je `name TEXT NOT NULL`, isti upis bi bio odbijen. `STRICT` i `NOT NULL` zato nisu isti mehanizam.

---

### INTEGER u STRICT tabeli

Sa proverenom verzijom 3.45.1:

```sql
CREATE TEMP TABLE tstrict (
    n INTEGER
) STRICT;

INSERT INTO tstrict (n)
VALUES (3), ('2'), (42.0);

SELECT n, typeof(n)
FROM tstrict;
```

Mogući rezultat je:

|   n | typeof(n) |
| --: | --------- |
|   3 | `integer` |
|   2 | `integer` |
|  42 | `integer` |

- `3` je odmah celobrojna vrednost;
- `'2'` je tekst, ali numerički konvertibilan i pretvara se u celobrojni broj;
- `42.0` je REAL vrednost, ali nema gubitka pri pretvaranju u celobrojni broj `42`.

Sledeći upis nije valjan za ovu kolonu:

```sql
INSERT INTO tstrict (n)
VALUES ('three');
```

Očekivana greška je:

```text
cannot store TEXT value in INTEGER column tstrict.n
```

Isti princip važi za broj `42.5`: pretvaranje u ceo broj ne bi bilo bez gubitka, pa se strict INTEGER ne obavezuje da ga zaokruži.

---

### 5.1 Matrica `STRICT` konverzija

Provereno ponašanje SQLite 3.45.1 može se sažeti ovako:

| Deklaracija | Integer ulaz   | Real ulaz                                   | Numerički tekst               | Ne-numerički tekst | BLOB          | NULL                     |
| ----------- | -------------- | ------------------------------------------- | ----------------------------- | ------------------ | ------------- | ------------------------ |
| `INTEGER`   | integer        | celobrojni real bez gubitka postaje integer | konvertibilni postaje integer | odbija se          | odbija se     | dozvoljen bez `NOT NULL` |
| `REAL`      | postaje real   | real                                        | numerički tekst postaje real  | odbija se          | odbija se     | dozvoljen bez `NOT NULL` |
| `TEXT`      | postaje tekst  | postaje tekst                               | ostaje tekst                  | tekst              | odbija se     | dozvoljen bez `NOT NULL` |
| `BLOB`      | odbija se      | odbija se                                   | odbija se                     | odbija se          | blob          | dozvoljen bez `NOT NULL` |
| `ANY`       | zadržava klasu | zadržava klasu                              | zadržava tekst                | zadržava tekst     | zadržava BLOB | dozvoljen                |

Nedostaje opis cele konverzije za `REAL 42.5` u `INTEGER` koloni: Real vrednost može imati razlomljeni deo i ne prihvata se ako bi zaokruživanje ili odsecanje bilo gubitak. `42.0` je REAL vrednost sa celobrojnom numeričkom vrednošću i može se bez gubitka pretvoriti u `INTEGER 42`.

`STRICT` nameće klasu skladištenja, ali ne pretvara neodgovarajuće vrednosti u susedni tip samovoljno. Najkorisniji način razmišljanja je:

```text
da li upisana vrednost može da se pretvori bez gubitka?
    da -> pokuša se bezbedna konverzija
    ne -> STRICT vraća IntegrityError
```

Ovo nije isto što i sveobuhvatna tipizacija na nivou aplikacije. Python aplikacija može primiti pogrešan tip i prekonvertovati ga pre SQLAlchemy INSERT-a. Zato type checking, Pydantic validacija i DB ograničenja treba posmatrati kao tri odvojena sloja.

---

### 5.2 Zašto se koristi naziv „lossless“?

`lossless` znači da se konverzija može obaviti bez gubitka značajne informacije. Primeri:

```text
42.0 -> 42          bez gubitka numeričke vrednosti
'42'  -> 42         bez gubitka celobrojne numeričke vrednosti
42.5  -> 42         gubi .5, pa nije lossless
'ten' -> 0 ili -1   nema prirodnu numeričku konverziju
```

SQLite ne treba da pretpostavi da se `.5` može sigurno zaokružiti u celobrojnu vrednost. Zato striktni tip obično odbija takav upis umesto da izabere pravilo zaokruživanja.

Za razlomljene novčane vrednosti ne koristimo heuristiku „pretvori u broj pa zaokruži“. Razlikuj:

- ulazni tekst koji se mora validirati;
- decimale koje treba zaokružiti prema poslovnom pravilu;
- cenu koja se čuva u centima kao integer;
- iznos koji se čuva u `NUMERIC` ili `REAL` po potrebi sistema.

---

## 6. Primer sa REAL kolonom i cenom

Sam želi da poklon-kartici sačuva cene i iznose kao `REAL`. Prva vežba glasi:

```sql
CREATE TEMP TABLE price_test (
    price REAL
) STRICT;

INSERT INTO price_test (price) VALUES (9.99);
INSERT INTO price_test (price) VALUES (10);
INSERT INTO price_test (price) VALUES ('10');

SELECT price, typeof(price)
FROM price_test;
```

Na proverenom SQLite-u dobija se:

| price | typeof(price) |
| ----: | ------------- |
|  9.99 | `real`        |
|  10.0 | `real`        |
|  10.0 | `real`        |

`10` je celobrojna vrednost, ali `REAL` kolona dobija vrednost kao realni broj `10.0`. I numerički tekst `'10'` može da se pretvori u realni broj ako je konverzija bezbedna. To je najvažnija razlika u poređenju sa običnom koloną.

Sledeći upis ne može da se pretvori u broj:

```sql
INSERT INTO price_test (price)
VALUES ('ten');
```

Rezultat je:

```text
cannot store TEXT value in REAL column price_test.price
```

Greška ne znači da je SQLite uopšte zabranio tekst: obična tabela je mogla da ga sačuva. Greška znači da je izabrana `STRICT REAL` kolona izričito prihvatila samo kompatibilne vrednosti i odbila nebrojčani tekst.

Za novčane vrednosti i dalje postoji poseban dizajnerski problem: `REAL` je približno predstavljen broj sa pokretnim zarezom. Za tačan balans poklon-kartice možeš čuvati cente kao `INTEGER` ili koristiti drugi decimalni dizajn i pravila zaokruživanja. `STRICT REAL` ne pretvara tip u tačan decimalni novčani tip.

---

## 7. Dizajn poklon-kartice u Brightwater-u

Kada Sam planira poklon-kartice, treba da razdvoji tri vrste odluka:

1. šta će baza strogo čuvati;
2. kako aplikacija validira ulaz;
3. kako se nova šema razlikuje od ranije verzije baze.

Jedna predložena početna STRICT šema je:

```sql
CREATE TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active',
    expires_on TEXT NOT NULL
) STRICT;
```

Svaki red ima posebno značenje:

| Kolona        | Namena                                    | Zašto taj tip                                                         |
| ------------- | ----------------------------------------- | --------------------------------------------------------------------- |
| `card_id`     | identitet kartice                         | celobrojni primarni ključ                                             |
| `customer_id` | identitet vlasnika                        | strani ključ ka `customers.customer_id`                               |
| `card_code`   | javni ili interne identifikator kartice   | `TEXT` i jedinstvena vrednost                                         |
| `balance`     | vrednost preostalog kredita               | kursni primer koristi `REAL`, ali novčani dizajn zahteva dalju odluku |
| `issued_on`   | datum izdavanja                           | TEXT u formatu ISO, ako se ne koristi posebna datum tipologija        |
| `status`      | stanje kao `Active`, `Redeemed` ili drugo | CHECK ili kontrolisana tabela statusa                                 |
| `expires_on`  | datum isteka                              | TEXT u jasnom ISO formatu                                             |

---

### Zašto `balance REAL` nije isti kao tačan novac

Ako je `balance` upisano kao `REAL`, SQLite čuva približnu 64-bitnu vrednost sa pokretnim zarezom. Izraz:

```sql
SELECT 0.1 + 0.2;
```

može prikazati `0.30000000000000004` umesto glatko `0.30`. Za prikaz se može koristiti `ROUND`, ali `ROUND` ne rešava sve proračune i ne pretvara vrednost u tačan decimalni tip.

Za kupovni balans postoji nekoliko principijelnih dizajna:

```text
INTEGER cene u centima:
balance_cents INTEGER
10.25 -> 1025 centi

SQLite NUMERIC TEXT/REAL afinitet:
balance NUMERIC
može poboljšati određene konverzije, ali ne garantuje Decimal standard

PostgreSQL NUMERIC:
balance NUMERIC(12,2)
tačna decimalna vrednost u osnovi baze
```

Za današnju lekciju bi prioritet bio:

```text
Pydantic validira ulaz -> SQLAlchemy mapira polje -> STRICT proverava SQLite tip
```

Ako se izabere `INTEGER` cente, Pydantic ulaz i SQLAlchemy API moraju jasno reći da:

- ulaz može biti decimalni iznos;
- aplikacija ga pretvara u cente u jednoj logici;
- baza čuva samo cente;
- povratni odgovor vraća prikazani decimalni iznos.

Ne smeš samo promeniti Python tip u `Decimal` i pretpostaviti da je baza automatski migrirana u isti oblik. Potrebna je usklađena migracija i odluka o postojećim podacima.

---

### Kako se status ne sme rešiti samo tekstom

Tekstualna vrednost može ostati dosledna samo ako je uvek kontrolisana. Preporučena polja su:

```sql
status TEXT NOT NULL
CHECK (status IN ('Active', 'Redeemed', 'Expired'))
```

`STRICT TEXT` sprečava ne-TEXT ulaz, ali ne ograničava da se umesto `Active` upiše `active` ili neki drugi tekst. Zato je `CHECK` ili odvojena tabela statusa važna za programski ugovor.

---

### Kako se datum ne sme rešiti kao proizvoljan tekst

Ako se koriste ISO datumi `YYYY-MM-DD`, kriterijum za poređenje i generisanje:

```sql
issued_on TEXT NOT NULL
expires_on TEXT NOT NULL
```

Samo `TEXT` ne može dokazati da je svaki string validan datum. Za SQLite:

- koristi `date()` ili `julianday()` za validaciju i računanje;
- koristi format `YYYY-MM-DD` za poređenje i sortiranje;
- dokumentiraj vremensku zonu ako se koriste i sati i minute.

Za PostgreSQL je mnogo prirodnije razmotriti `DATE`, `TIMESTAMP` i `TIMESTAMPTZ` kao posebne tipove. Ne preslikavaj svakog datuma automatski u `TEXT` samo zato što je tako učinjeno u postojećoj SQLite bazi.

---

## 8. PostgreSQL razlike koje moraju biti istaknute

`STRICT` tabele i type affinity su SQLite-specifične. PostgreSQL je stroži u smislu tipa kolone i ne koristi isti afinitetni sistem.

| Tema                 | SQLite                                                                                  | PostgreSQL                                                                     |
| -------------------- | --------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Tip kolone           | deklaracija, afinitet i storage klasa                                                   | striktno definisan SQL tip                                                     |
| Pogrešan tip         | obična tabela može pokušati konverziju ili sačuvati drugu klasu                         | ulaz se proverava prema tipu i obično odbija                                   |
| Tipovi stroge tabele | `INTEGER`, `REAL`, `TEXT`, `BLOB`, `ANY`                                                | nema SQLite `STRICT` režima                                                    |
| Cenovni iznos        | `REAL` približno, `INTEGER` cente ili pažljiv dizajn                                    | `NUMERIC(p,s)` za tačnu decimalnu vrednost                                     |
| Integer generisanje  | `INTEGER PRIMARY KEY`/rowid obrazac                                                     | `SMALLSERIAL`, `SERIAL`, `BIGSERIAL` ili moderniji `GENERATED ... AS IDENTITY` |
| Boolean              | nema posebnu storage klasu                                                              | poseban `BOOLEAN` tip sa `true`/`false` i `NULL`                               |
| Tekst                | `TEXT` bez odvojenih PostgreSQL `VARCHAR` ograničenja po potrebi                        | `TEXT`, `VARCHAR(n)`, `CHAR(n)` sa posebnim pravilima                          |
| Sirov BLOB           | `BLOB`/`BLOB` storage klasa                                                             | `BYTEA`                                                                        |
| Datum i vreme        | često `TEXT`, `INTEGER` ili `REAL`; nema posebne storage klase za sve                   | `DATE`, `TIME`, `TIMESTAMP`, `TIMESTAMPTZ`                                     |
| JSON                 | `JSON`/JSON funkcije zavise od verzije i raspoloživosti ekstenzije; tip je često `TEXT` | `JSON` i `JSONB`                                                               |
| UUID                 | nema podrazumevan standardni tip u početnom kursu                                       | `UUID`, uz ekstenziju ili native podršku zavisno od verzije i konfiguracije    |
| Upsert               | `ON CONFLICT` i ograničenje konfliktne vrednosti                                        | `ON CONFLICT` sa PostgreSQL ograničenjima i sintaksom                          |
| Migracije            | promena šeme je često rebuild tabela                                                    | migracija može koristiti `ALTER TABLE`, i dalje pažljivo                       |

---

### 8.1 Primer iste kolone u SQLite-u i PostgreSQL-u

SQLite:

```sql
CREATE TEMP TABLE price_test (
    price REAL
) STRICT;
```

Ako uvedemo vrednost `'ten'`, SQLite strict REAL odbija je.

PostgreSQL:

```sql
CREATE TABLE price_test (
    price NUMERIC(10, 2) NOT NULL
);

INSERT INTO price_test (price)
VALUES (10.25);
```

`NUMERIC(10,2)` govori PostgreSQL-u da celi i decimalni deo moraju odgovarati preciznosti i skali. Pogrešan tekstualni upis obično pada na tipu/podaci pre nego što se sme pretvoriti u broj.

Ovo nije isti mehanizam kao SQLite `STRICT`:

- `STRICT` je opcija tabele u SQLite-u;
- PostgreSQL tipovi su fiziološka i sintaksička osnova kolona;
- oba mogu koristiti ograničenja i validaciju, ali ne isti sistem konverzije.

---

### 8.2 Primarni ključevi i identitet

U SQLite-u najpoznatiji obrazac je:

```sql
card_id INTEGER PRIMARY KEY
```

SQLite to tretira kao rowid/INTEGER PRIMARY KEY obrazac u odgovarajućim uslovima i može dodeliti vrednost pri unosu bez navedenog ID-ja.

U PostgreSQL-u moderniji obrazac je:

```sql
card_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
```

Ili:

```sql
card_id INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY
```

Razlika je važna jer PostgreSQL nema SQLite rowid sistem i obrada niza identiteta zavisi od ograničenja i prava.

---

### 8.3 Transakcije i integritet

SQLite i PostgreSQL potvrđuju da transakcije sprečavaju nepotpune promene. Ipak, razlike postoje:

- SQLite je lako ugrađen i koristi serverless fajlno-zaključavanje;
- PostgreSQL je serverski DBMS sa višekorisničkim transakcionim ponašanjem;
- PostgreSQL strani ključevi i tipovi obično imaju jasniju svakodnevnu primenu;
- izolacioni nivoi i konkurentnost zahtevaju detaljniju PostgreSQL lekciju.

Za sada zapamti osnovni princip:

```text
SQLite STRICT ili PostgreSQL ograničenje
    ne zamenjuju transakciju
    ne proveravaju logiku cele aplikacije
    ne prikrivaju pogrešan Pydantic ili API ulaz
```

---

## 10. Rubni slučajevi

### Prazan tekst i `NULL` nisu isti

```sql
SELECT
    typeof('') AS prazan_tekst,
    typeof(NULL) AS null_vrednost;
```

Prazan tekst je validan `TEXT` objekat dužine nula. `NULL` nema storage klasu sačuvane vrednosti i nije jednako nuli, praznom tekstu ili nuli.

### BOOLEAN

SQLite nema posebnu `BOOLEAN` storage klasu. Standardni `TRUE` i `FALSE` izrazi se obično čuvaju kao `INTEGER` 1 i 0:

```sql
SELECT typeof(TRUE), typeof(FALSE);
```

`BOOLEAN` u deklaraciji obične tabele dobija `NUMERIC` afinitet prema pravilima iznad, a u `STRICT` tabeli nije kanonski dopušten. Za strogu Boolean vrednost može se koristiti `INTEGER CHECK (n IN (0,1))` u običnoj ili strict tabeli.

### BLOB

`typeof(X'00')` vraća `blob`, čak i ako čitljiv prikaz izgleda kao mali ASCII broj ili znak. Tekstualni podaci moraju ostati `TEXT`, a binarni podaci `BLOB`; konverzija jednih u druge nije ista kao poređenje vrednosti.

### TEMP tabele

`CREATE TEMP TABLE` stvara tabelu privremeno za trenutnu konekciju:

- nestaje kada se konekcija zatvori;
- ne menja postojeću Brightwater ili Chinook bazu;
- može da se koristi u read-only glavnoj vezi kao privremeni tabelarni objekat, ali sigurnija vežba je nova `sqlite3 :memory:` konekcija.

Ne pokreći `STRICT` vežbu nad Brightwater radnom kopijom ili drugom postojećom bazom ako ta vežba treba da kreira privremenu tabelu; koristi memorijsku bazu.

### Afinitet i ograničenja

`STRICT` ne zamenjuje:

- `NOT NULL`;
- `UNIQUE`;
- `PRIMARY KEY`;
- `CHECK`;
- strane ključeve;
- migracione korake.

Jedan po jedan mehanizam kontroliše različit deo podataka. Ograničenja se takođe proveravaju u kome su definisana i u kojoj konekciji su strani ključevi uključeni.

---

## 11. Vežbe

Sve vežbe pokreni u novoj memorijskoj SQLite sesiji:

```bash
sqlite3 :memory:
```

1. Izračunaj klase za `42`, `4.2`, `'42'`, `NULL` i `X'00'`.
2. Napravi `tloose (n INTEGER)`, unesi `1`, `'2'` i `'three'`, pa uporedi `n` i `typeof(n)`.
3. Napravi `tstrict (n INTEGER) STRICT`, pa isprobaj:
   - celobrojnu vrednost `3`;
   - tekst `'2'`;
   - `42.0`;
   - tekst `'three'`;
   - realnu vrednost `42.5`.
4. Napravi `price_test (price REAL) STRICT`. Proveri `9.99`, `10`, `'10'` i `'ten'`.
5. Objasni zašto poslednji upis nije isti slučaj kao `INTEGER` sa `'three'`, iako oba završe u tekstu pre odbijanja.
6. Dodaj `NOT NULL` u jednu strict kolonu i proveri razliku između `NULL` i praznog teksta `''`.

Rešene SQL naredbe nalaze se u:

- [SQL vežbi oblasti 10](../playground/sql/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.sql)

Izvršivi SQLAlchemy pandan:

- [SQLAlchemy 2.0 primeru](../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.py)

---

## 12. Veza sa SQLAlchemy 2.0

SQLAlchemy veza sa ovom lekcijom je u tome da:

- `create_engine("sqlite+pysqlite:///:memory:")` napravi privremeni Engine;
- SQLAlchemy Core može da izvrši `typeof()` i `STRICT` naredbe pomoću `text()` ili `exec_driver_sql()`;
- vezani parametri sprečavaju interpolaciju vrednosti u SQL;
- `IntegrityError` predstavlja odbijanje opravdanog ograničenja;
- svaki model mora odgovarati stvarnoj šemi; ovaj izolovani `STRICT` primer ne treba se izvršiti nad read-only Brightwater bazom.

SQLAlchemy ne mora da pretpostavi da su sve vrednosti u Python-u iste klase skladištenja. Upit može eksplicitno prikazati SQLite klasu:

```python
from sqlalchemy import create_engine, text

engine = create_engine("sqlite+pysqlite:///:memory:")

with engine.connect() as connection:
    row = connection.execute(
        text(
            "SELECT typeof(:value) AS storage_class "
            "FROM (VALUES (0))"
        ),
        {"value": 42},
    ).one()
    print(row.storage_class)

engine.dispose()
```

Za isti `:value` sa stringom `"42"` SQLAlchemy prosleđuje tekstualni parametar, pa `typeof()` vraća `text`, ne `integer`. Sam Python tip se zato mora razlikovati od SQLite klase skladištenja.

### 12.1 SQLAlchemy tip i ORM Python tip nisu isti sloj

Primer:

```python
from decimal import Decimal

from sqlalchemy import Integer, Numeric, REAL, Text
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


class GiftCardBase(Base):
    __tablename__ = "gift_cards"

    card_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    card_code: Mapped[str] = mapped_column(Text, nullable=False)
    balance: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    balance_realtime: Mapped[float] = mapped_column(REAL, nullable=False)
```

Čitanje:

| Sloj            | Primer                                                           | Pitanje                                           |
| --------------- | ---------------------------------------------------------------- | ------------------------------------------------- |
| Python          | `Mapped[int]`, `Mapped[str]`, `Mapped[float]`, `Mapped[Decimal]` | Kakva vrednost postoji u ORM objektu?             |
| SQLAlchemy tip  | `Integer`, `Text`, `REAL`, `Numeric(12, 2)`                      | Kako SQLAlchemy formira kolonu i obradi vrednost? |
| SQLite DDL      | `INTEGER`, `TEXT`, `REAL`, `NUMERIC(12,2)`                       | Kakav se izraz šalje u šemu i kakav je afinitet?  |
| SQLite vrednost | `integer`, `text`, `real`, `null`, `blob`                        | Šta je zaista sačuvano u konkretnom redu?         |

`Mapped[Decimal]` i `Numeric(12,2)` nisu garancija tačnog novca u samoj SQLite bazi. One određuju Python i SQLAlchemy obradu decimalne vrednosti, ali `NUMERIC` i `REAL` na toj konkretnoj SQLite bazi mogu imati drugačiji storage i preciznost. Za ozbiljan novčani dizajn najpre definiši pravilo jedinice i zaokruživanja.

### 12.2 Uveri se koja je stvarna šema

ORM model opisuje očekivanu šemu, ali postojeća tabela nije automatski promenjena samo zato što je kod promenjen. Koristi proveru:

```python
from sqlalchemy import inspect

inspector = inspect(engine)

print(inspector.get_columns("gift_cards"))
print(inspector.get_pk_constraint("gift_cards"))
print(inspector.get_foreign_keys("gift_cards"))
print(inspector.get_check_constraints("gift_cards"))
print(inspector.get_unique_constraints("gift_cards"))
```

`create_all()` može da stvori tabelu koja nedostaje, ali ne usklađuje kolone postojeće tabele sa promenjenim modelom.

Primeri promena koje `create_all()` ne tretira kao migraciju:

- povećanje ili smanjenje dužine;
- promena tipa `REAL` u `INTEGER`;
- dodavanje ili uklanjanje `NOT NULL`;
- promena `CHECK` pravila;
- promena stranog ključa;
- prebacivanje sa lošeg statusa na kontrolisan enum.

Za takve izmene koristi testnu kopiju baze i posmatra se kontrolisana migracija, a ne ponovo kreirana proizvodna baza.

Za `STRICT` i druge memorijske naredbe, SQLAlchemy Core je prikladniji od deklarativnog ORM-a kada se vežba radi direktno nad SQLite sintaksom:

```python
with engine.connect() as connection:
    connection.exec_driver_sql(
        "CREATE TEMP TABLE price_test (price REAL) STRICT"
    )
    connection.execute(
        text("INSERT INTO price_test (price) VALUES (:price)"),
        {"price": 10},
    )
    connection.commit()

    print(
        connection.execute(
            text("SELECT price, typeof(price) FROM price_test")
        ).all()
    )
```

`10` se u `REAL` strict koloni čuva kao realni broj `10.0`. Ne-numerički tekst može baciti `IntegrityError`, koji je u Python programu potrebno ispitati i obrazložiti umesto skrivanja izuzetka.

### 12.3 Zašto u ovom primeru koristimo SQLAlchemy Core

U instaliranom SQLAlchemy 2.0.38 nema posebne uobičajene Python table opcije koja bi za ovaj SQLite primer automatski dodala `STRICT` u `CREATE TABLE` DDL. Zato se SQL `STRICT` u ovoj lekciji ispisuje preko `exec_driver_sql()` ili `text()`, a ne pretvara u nedefinisani ORM argument.

Za novi memorijski model možemo nastaviti da koristimo deklarativnu klasu, ali tada moramo eksplicitno izvršiti SQLite DDL:

```python
from sqlalchemy import create_engine

engine = create_engine("sqlite+pysqlite:///:memory:")

with engine.begin() as connection:
    connection.exec_driver_sql(
        """
        CREATE TABLE gift_cards (
            card_id INTEGER PRIMARY KEY,
            customer_id INTEGER NOT NULL,
            card_code TEXT NOT NULL UNIQUE,
            balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
            issued_on TEXT NOT NULL,
            expires_on TEXT NOT NULL
        ) STRICT
        """
    )
```

Ovaj primer ne garantuje tip svih vrednosti u svim DBAPI drajverima i SQLAlchemy verzijama bez provere. Zato se izvršava nad memorijskom bazom i verzija SQLite-a se proverava pre upotrebe.

### 12.4 Pydantic, SQLAlchemy i baza rade različite provere

Ne treba oduzimati odgovornost sa jedne komponente i davati je drugoj:

| Komponenta             | Šta treba da garantuje                                                         |
| ---------------------- | ------------------------------------------------------------------------------ |
| Pydantic               | oblik API ulaza, obavezna polja, opseg i jednostavne konverzije                |
| SQLAlchemy ORM         | mapiranje Python atributa na kolone i ispravnu SQL operaciju                   |
| SQLite ograničenje     | tip, `NOT NULL`, `UNIQUE`, `CHECK`, strani ključ i transakcijski integritet    |
| PostgreSQL ograničenje | tip kolone, constraint, check, referencijalni integritet i server-side pravila |

Primena:

```python
from pydantic import BaseModel, Field


class CreateGiftCard(BaseModel):
    customer_id: int = Field(gt=0)
    card_code: str = Field(min_length=8)
    balance_cents: int = Field(ge=0)
```

Ako se baza odlučuje da čuva cente, Pydantic može odbiti negativan cente unos, SQLAlchemy može poslati `balance_cents` kao `Integer`, a SQLite strict tabela može odbiti tekst ili razlomak u toj celobrojnoj koloni.

Ako se koristi PostgreSQL `NUMERIC(12,2)`, Pydantic može validirati decimalni ulaz kao `Decimal`, SQLAlchemy može mapirati `Numeric(12,2)`, a drajver i baza održavati decimalnu preciznost.

### 12.5 PostgreSQL mapiranje u SQLAlchemy-ju

Primer moguće PostgreSQL klase:

```python
from decimal import Decimal

from sqlalchemy import BigInteger, Numeric, Text
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


class GiftCard(Base):
    __tablename__ = "gift_cards"

    card_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    card_code: Mapped[str] = mapped_column(Text, unique=True)
    balance: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
```

Ovaj primer je konceptualan i nije spreman za pokretanje dok je PostgreSQL engine i šema ne postoje. Dijalekt se kasnije dodaje kroz URL sa PostgreSQL drajverom, npr. `postgresql+psycopg://...`.

> [!IMPORTANT]
> Ne vadi sav PostgreSQL dizajn iz SQLite-a doslovnim prepisivanjem.
> `TEXT`, `INTEGER`, `NUMERIC`, strani ključevi i tipovi mogu imati drugačije ponašanje,
> dok `STRICT`, SQLite rowid i storage klasa moraju se razmatrati kao migracioni problemi,
> ne kao Python ili SQLAlchemy opcije koje se automatski prenose.

**Nemoj pozivati `Base.metadata.create_all()` nad Brightwater radnom kopijom za ovu vežbu.** Provera se radi nad novom memorijskom engine konekcijom ili izolovanom probnom bazom. Postojeća radna kopija ostaje read-only.

Pored toga, deklarativni model ne mora automatski kreirati `STRICT` opciju. Proučavanje SQL jezika je važno upravo zato što se SQLAlchemy mapiranjem, `text()`-om i generisanjem SQL-a mora povezati sa stvarnom šemom.
