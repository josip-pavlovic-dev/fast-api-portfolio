# 01 — PostgreSQL tipovi podataka, SQLite afinitet tipa i `STRICT` tabele

## Cilj lekcije

Sam želi da pokrene prodaju poklon-kartica u Brightwater-u. Pre nego što definiše tabelu, mora da razume koje tipove PostgreSQL nudi i po čemu se razlikuju od SQLite načina čuvanja vrednosti. SQLite polazna tačka je [lekcija o tipovima, afinitetu i `STRICT`](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md); izvorni [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables_transcript.txt) i [kursni SQL primer](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/24_data_types.sql) služe kao osnova za poređenje.

U ovoj lekciji razlikujemo tip pojedinačnog izraza od tipa kolone, učimo da čitamo PostgreSQL tipove preko `pg_typeof()` i `information_schema`, i razmatramo kako izbor tipa utiče na novac, datume, tekst, logičke vrednosti i binarne podatke. Te odluke primenjujemo u sledećoj [lekciji 02 o `CREATE TABLE`, ključevima i ograničenjima](./02_postgresql_create_table_keys_constraints_and_foreign_keys.md); ova lekcija ostaje read-only i ne menja postojeću šemu.

## 1. SQLite storage class nije PostgreSQL tip kolone

**Storage class** u SQLite-u opisuje klasu konkretne vrednosti koja je sačuvana, na primer `integer`, `real`, `text`, `blob` ili `null`. **Afinitet tipa** je preporučeni način na koji obična SQLite kolona obrađuje upisanu vrednost; afinitet može da pokuša konverziju, ali sam po sebi ne garantuje da će sve vrednosti u koloni imati istu storage class. SQLite `STRICT` je opcija tabele koja dodatno ograničava dozvoljene klase, uz bezgubitne konverzije koje SQLite podržava.

PostgreSQL ne koristi SQLite storage classes ni sistem afiniteta. Svaka kolona ima PostgreSQL tip — na primer `integer`, `numeric(10,2)`, `text`, `boolean` ili `date` — a izraz koji se upisuje mora biti prihvatljiv tom tipu. PostgreSQL može da primeni odgovarajuće konverzije ili castove, ali neusaglašena vrednost ne može jednostavno ostati u koloni kao vrednost drugog tipa. Ne postoji PostgreSQL `STRICT` opcija tabele koja odgovara istoimenoj SQLite opciji: strogi tipovi su deo PostgreSQL definicije kolona.

```mermaid
flowchart LR
    I["SQL literal ili aplikacioni parametar<br/>ima tip izraza"] --> C["PostgreSQL rešava tip i cast"]
    C --> T["ciljna kolona ima unapred<br/>definisan PostgreSQL tip"]
    T --> V{"vrednost može da se<br/>predstavi tim tipom?"}
    V -->|"da"| S["vrednost se čuva<br/>u tipu kolone"]
    V -->|"ne"| E["naredba završava<br/>greškom tipa ili formata"]
```

Važna nijansa: string literal u SQL-u, poput `'42'`, u nekim kontekstima počinje kao tip `unknown` i PostgreSQL može da ga protumači prema očekivanom tipu. To nije SQLite afinitet. Aplikacioni parametar koji je poslat kao tekst već ima tekstualni tip; ako ga treba tretirati kao broj, treba da koristi tipizovani parametar ili eksplicitnu konverziju. Zato se ne zaključuje samo iz izgleda `"42"` da li su vrednost, parametar i ciljna kolona istog tipa.

## 2. Tip izraza i eksplicitni cast

PostgreSQL funkcija `pg_typeof()` vraća tip izraza koji joj je prosleđen. Funkcija je korisna za proveru izraza i kolona, ali ne prikazuje sve detalje ograničenog tipa kolone kao što su `numeric` preciznost i skala.

```sql
SELECT
    pg_typeof(42) AS integer_literal,
    pg_typeof(4.2) AS decimal_literal,
    pg_typeof(4.2::real) AS approximate_real,
    pg_typeof('42') AS untyped_string_literal,
    pg_typeof('42'::text) AS text_value,
    pg_typeof('42'::integer) AS explicitly_converted_integer,
    pg_typeof(NULL) AS untyped_null,
    pg_typeof(NULL::integer) AS typed_null;
```

Na PostgreSQL 19 rezultat tipova je `integer`, `numeric`, `real`, `unknown`, `text`, `integer`, `unknown`, `integer`. Za razliku od SQLite-a, decimalni SQL literal `4.2` je u PostgreSQL-u tipa `numeric` ako mu se ne zada drugi tip; `4.2::real` je približni tip `real`. Neodređeni `NULL` i string literal mogu imati tip `unknown` dok kontekst ne odredi kako da ih protumači.

PostgreSQL podržava dve čitljive forme eksplicitnog cast-a: `CAST('42' AS integer)` i kraću PostgreSQL formu `'42'::integer`. Obe traže da tekstualna vrednost bude predstavljiva kao celobrojni broj. Sledeći primer je namerno neizvršen jer završava greškom tipa:

```sql
-- SELECT 'three'::integer;
```

Cast ne validira da li je ulaz smislen u poslovnom kontekstu: on samo zahteva pretvaranje u zadati tip. Provera da li je iznos nenegativan, datum unutar dozvoljenog perioda ili status jedan od podržanih vrednosti pripada pravilima aplikacije i/ili ograničenjima šeme, koja slede u narednim lekcijama.

## 3. Česti PostgreSQL tipovi

| Vrsta vrednosti                     | PostgreSQL tipovi                          | Kada ih razmotriti                                                                                                     |
| ----------------------------------- | ------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------- |
| Celobrojna vrednost                 | `smallint`, `integer`, `bigint`            | Brojači, ID-jevi i drugi celi brojevi; opseg se bira prema maksimalnoj vrednosti.                                      |
| Tačan decimalni broj                | `numeric`, `numeric(p,s)`, `decimal(p,s)`  | Novčani iznosi i decimalne vrednosti koje zahtevaju tačno decimalno predstavljanje. `decimal` je sinonim za `numeric`. |
| Približni broj sa pokretnim zarezom | `real`, `double precision`                 | Merenja i naučni proračuni gde je približna binarna vrednost prihvatljiva.                                             |
| Tekst                               | `text`, `varchar(n)`, `char(n)`            | Slobodan tekst, tekst sa maksimalnom dužinom ili fiksno popunjeno polje.                                               |
| Logička vrednost                    | `boolean`                                  | `TRUE`/`FALSE`/`NULL`; razlikuje se od SQLite obrasca sa celim brojevima `0` i `1`.                                    |
| Datum i vreme                       | `date`, `time`, `timestamp`, `timestamptz` | Datum bez vremena, vreme u toku dana, lokalna vremenska oznaka ili vremenska oznaka sa vremenskom zonom.               |
| Binarni sadržaj                     | `bytea`                                    | Bajtovi, na primer heš ili sirovi binarni podatak.                                                                     |
| Strukturirani podatak               | `json`, `jsonb`                            | JSON dokument; `jsonb` je PostgreSQL-ov binarni prikaz za obradu i indeksiranje.                                       |
| Univerzalni identifikator           | `uuid`                                     | UUID identifikatori kada je takav format deo modela podataka.                                                          |

`smallint`, `integer` и `bigint` су тачни цели бројеви, али имају различите опсеге; користи најмањи тип који покрива договорени домен вредности, а не произвољно највећи. `real` и `double precision` представљају приближне бројеве са покретним зарезом, па њихова употреба за новац може дати изненађујуће резултате при сабирању и поређењу.

Za kolone poklon-kartice, `balance numeric(12,2)` prirodnije opisuje iznos sa dva decimalna mesta od `real`. Alternativno, sistem može da čuva cente kao `bigint` ili `integer`, ali tada aplikacija mora dosledno da pretvara ulaz i izlaz u najmanju novčanu jedinicu. PostgreSQL `money` postoji, ali u ovom početnom materijalu biramo `numeric` jer preciznost i skala mogu eksplicitno da se navedu, dok prikaz tipa `money` zavisi od podešavanja lokaliteta.

## 4. `numeric(p,s)`, preciznost i zaokruživanje

U `numeric(p,s)`, **preciznost** `p` je ukupan broj cifara, a **skala** `s` broj cifara iza decimalnog zareza. Za `numeric(5,2)` ostaju najviše tri cifre pre decimalnog zareza i dve posle njega. PostgreSQL zaokružuje višak decimalnih mesta na zadatu skalu, ali vrednost čiji ceo deo prevazilazi dozvoljenu preciznost izaziva grešku.

```sql
SELECT
    123.456::numeric(5, 2) AS rounded_to_scale,
    pg_typeof(123.456::numeric(5, 2)) AS base_type;
```

Rezultat je `123.46`, a `pg_typeof()` prijavljuje osnovni tip `numeric`. Cast time demonstrira skalu, ali `pg_typeof()` ne prikazuje `(5,2)`; za tu informaciju pregledaj `numeric_precision` i `numeric_scale` u `information_schema.columns`.

Razlikuj konverziju i validaciju: `numeric(5,2)` može da zaokruži `123.456` na dve decimale, dok `1000.00` ne staje u tri celobrojne cifre i ne može se sačuvati u tom ograničenom tipu. Da li se iznos zaokružuje na dve decimale pre čuvanja ili tek pri prikazu mora biti poslovna odluka; izbor SQL tipa ne definiše samostalno celo pravilo za obračun novca.

## 5. Približna aritmetika naspram decimalne

```sql
SELECT
    0.1::numeric + 0.2::numeric AS exact_decimal_sum,
    0.1::double precision + 0.2::double precision AS approximate_sum,
    (0.1::double precision + 0.2::double precision)
        = 0.3::double precision AS approximate_equals;
```

U PostgreSQL-u tačan decimalni zbir je `0.3`, dok približni zbir može biti `0.30000000000000004`, a poređenje sa `0.3` može vratiti `false`. Ovo je očekivana osobina binarnog pokretnog zareza, a ne greška u sabiranju. Za finansijske iznose koristi `numeric` ili pažljivo osmišljeno čuvanje najmanjih novčanih jedinica; za merenja i računanje gde je aproksimacija prihvatljiva razmotri `real` ili `double precision`.

SQLite lekcija takođe poredi `REAL` i celobrojni iznos. Prenosiva pouka je da izbor tipa mora odgovarati domenu vrednosti; konkretan SQL tip i pravila skladištenja razlikuju se između SQLite-a i PostgreSQL-a.

## 6. Tekst, Boolean, datumi i JSON

`text` čuva promenljiv tekst bez deklarisane gornje granice u samoj koloni. `varchar(n)` ograničava broj znakova, dok se `char(n)` koristi za polja fiksne dužine i može popunjavati vrednost razmacima. Uobičajeno je izabrati `text` kada nema stvarnog poslovnog razloga da se nametne maksimalna dužina; podatke koji imaju ograničenje i dalje treba validirati i šemom i aplikacijom.

PostgreSQL `boolean` ima vrednosti `TRUE`, `FALSE` i `NULL`. SQLite nema zasebnu storage class za Boolean, pa tipičan SQLite prikaz koristi `INTEGER` `1`/`0`; to nije razlog da se PostgreSQL Boolean kolona preslika u `integer`.

PostgreSQL `date` predstavlja datum bez vremena, `timestamp without time zone` datum i vreme bez zone, a `timestamp with time zone` (`timestamptz`) trenutak u vremenu koji se prikazuje prema vremenskoj zoni sesije. Za rok poklon-kartice može odgovarati `date`; za događaj koji mora da predstavlja isti trenutak širom sveta razmotri `timestamptz`. Nemoj tretirati tekstualni format datuma kao zamenu za izbor odgovarajućeg temporalnog tipa.

`bytea` je PostgreSQL tip za binarne bajtove; SQLite ga nema, već koristi `BLOB` storage class. `json` i `jsonb` su PostgreSQL tipovi za JSON; `jsonb` se često bira kada se JSON struktura filtrira ili indeksira. Detalji za JSONB pripadaju kasnijoj oblasti, pa je ovde dovoljno prepoznati da je to PostgreSQL tip, a ne obični `text`.

## 7. Kako proveriti tip kolone u stvarnoj šemi

`pg_typeof()` prikazuje osnovni tip izraza ili kolone. `information_schema.columns` prikazuje deklarisani tip kolone i, za `numeric`, preciznost i skalu. PostgreSQL koristi Brightwater kolone kao konkretne primere:

```sql
SELECT
    table_name,
    column_name,
    data_type,
    udt_name,
    numeric_precision,
    numeric_scale,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      (table_name = 'products'
       AND column_name IN ('unit_price', 'unit_cost', 'discontinued', 'attributes'))
      OR
      (table_name = 'orders'
       AND column_name IN ('order_date', 'shipped_date'))
  )
ORDER BY table_name, ordinal_position;
```

U `brightwater_postgresql_practice` rezultat potvrđuje da su `products.unit_price` i `products.unit_cost` `numeric(10,2)`, `products.discontinued` `boolean`, `products.attributes` `jsonb`, a `orders.order_date` i `orders.shipped_date` `date`. `shipped_date` i `attributes` mogu biti `NULL`; to je svojstvo dozvoljenosti nedostajuće vrednosti, a ne drugi tip kolone.

`pg_typeof(products.unit_price)` vraća `numeric`, ali ne uključuje preciznost i skalu. Nemoj zaključiti da je kolona neograničen `numeric` samo zato što je funkcija prikazala osnovni tip — za detalje koristi metapodatke iz `information_schema` ili opis šeme.

## 8. `NULL` nije tip kolone

`NULL` označava nedostajuću ili nepoznatu vrednost i nije isto što i `0`, `FALSE` ili prazan tekst. U PostgreSQL-u neodređeni literal `NULL` ima tip `unknown` dok se ne zada kontekst; `NULL::integer` je `NULL` vrednost izraza tipa `integer`. Da li kolona sme da sadrži `NULL` odvojeno se određuje svojstvom nullable/`NOT NULL`; izbor tipa `integer` ili `numeric` sam po sebi je ne čini obaveznom.

Ova razlika je ista u svakodnevnom SQL radu kao i u SQLite-u: testiranje nedostajuće vrednosti koristi `IS NULL`, a ne `= NULL`. U PostgreSQL-u eksplicitni cast `NULL::date` može pomoći kada upit kombinuje `NULL` sa izrazima različitih tipova.

## 9. PostgreSQL tip, Python tip i SQLAlchemy tip

Tri sloja odgovaraju na različita pitanja: Python tip opisuje vrednost u programu, SQLAlchemy tip opisuje kako se vrednost i SQL izraz mapiraju, a PostgreSQL tip određuje koje vrednosti kolona i izrazi predstavljaju u bazi. API validacija, na primer Pydantic, zasebno proverava ulazni zahtev i ne menja tip postojeće kolone.

| Python vrednost | SQLAlchemy tip              | PostgreSQL tip             | Napomena                                                              |
| --------------- | --------------------------- | -------------------------- | --------------------------------------------------------------------- |
| `int`           | `Integer` / `BigInteger`    | `integer` / `bigint`       | Opseg mora biti dovoljan za domen.                                    |
| `Decimal`       | `Numeric(p, s)`             | `numeric(p,s)`             | Pogodan za tačne decimalne iznose; Python `float` izbegavaj za novac. |
| `str`           | `Text` / `String(n)`        | `text` / `varchar(n)`      | Parametar poslat kao string nije SQLite afinitetni broj.              |
| `bool`          | `Boolean`                   | `boolean`                  | Razlikuj od SQLite `INTEGER` `0`/`1`.                                 |
| `date`          | `Date`                      | `date`                     | Datum bez vremena i vremenske zone.                                   |
| `datetime`      | `DateTime(timezone=True)`   | `timestamp with time zone` | Koristi kada vrednost predstavlja vremenski trenutak.                 |
| `bytes`         | `LargeBinary`               | `bytea`                    | Sirovi binarni podaci.                                                |
| JSON objekat    | `JSON` / PostgreSQL `JSONB` | `json` / `jsonb`           | Proveri željeni tip i način poređenja/indeksiranja.                   |

SQLAlchemy `Mapped[Decimal]` ili `Numeric(10,2)` u modelu samo po sebi ne migrira tabelu koja već postoji. Model mora biti usklađen sa stvarnom šemom, a promene postojeće šeme moraju se izvršavati kao kontrolisane migracije. U narednim lekcijama ćemo koristiti tipove u DDL-u, ali nećemo pozivati `Base.metadata.create_all()` nad Brightwater ili Chinook bazom.

## 10. Šta treba savladati i česte greške

- **Temeljno savladaj** razliku između tipa izraza i tipa kolone, značenje `numeric(p,s)`, približnu naspram tačne aritmetike, `NULL` naspram `NOT NULL`, kao i to da se SQLAlchemy/Python tipovi ne menjaju automatski u bazi.
- **Razumi praktično** da SQLite storage classes, afinitet i `STRICT` nemaju isti mehanizam u PostgreSQL-u; nije potrebno pamtiti sve interne PostgreSQL kataloge ili sve tipove koji nisu potrebni projektu.
- Nemoj koristiti `real`/`double precision` za novac samo zato što iznos sadrži decimalnu tačku; približni brojevi mogu imati neintuitivna poređenja.
- Nemoj pretpostaviti da je `numeric(p,s)` isto što i SQLite `NUMERIC` afinitet. PostgreSQL ograničava vrednost i skalu; SQLite obična tabela koristi svoja pravila konverzije.
- Nemoj pretpostaviti da `varchar(n)` i `text` znače isto: samo `varchar(n)` nameće maksimalnu dužinu.
- Nemoj zaključiti da `pg_typeof()` prikazuje punu deklaraciju kolone: za `(p,s)` proveri `information_schema`.
- Nemoj misliti da je `STRICT` univerzalna PostgreSQL osobina ili SQL ključna reč za `CREATE TABLE`; to je SQLite opcija.
- Ne stavljaj tekstualni datum u `text` kolonu samo da bi imitirao SQLite primer ako PostgreSQL `date` ili timestamp tip bolje opisuje vrednost.

## 11. Provera i bezbedan način rada

SQL primeri su read-only i namenjeni bazi `brightwater_postgresql_practice` na PostgreSQL 19 portu `5433`; ne menjaju Brightwater podatke ni šemu. Pokreni pojedinačni blok iz [SQL skripte](../sql/10_building_and_changing_data_UPDATED/01_postgresql_data_types_type_affinity_and_strict_tables.sql) preko **Run Selected Query** ili ga učitaj u `psql`. Nema zasebnog `.txt` CLI fajla za ovu oblast: primeri su običan SQL, a `\d` i slične `psql` meta-komande nisu potrebne za njihovo razumevanje.

Kasnije lekcije oblasti koriste naredbe koje menjaju šemu ili podatke. Pokreći ih isključivo u izolovanoj bazi `sql_learning` na portu `5433` ili namenskoj probnoj bazi, nikada u `brightwater_postgresql_practice`, `chinook_postgresql_practice` ili bazi aplikacije.

## Veza sa SQLAlchemy 2.0

U [izvršivoj SQLAlchemy vežbi](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_strict_tables.py) upit `func.pg_typeof()` proverava tipove Python parametara kada stignu do PostgreSQL-a, a `cast()` pokazuje eksplicitnu konverziju. SQLAlchemy `Integer`, `Numeric`, `String`, `Boolean` i `Date` opisuju bind-parametre; nisu SQLite afinitet niti automatska migracija šeme.

Primer koristi postojeći `SessionLocal` iz PostgreSQL Brightwater paketa, koji je konfigurisan kao read-only. Upiti čitaju `information_schema` i postojeće Brightwater kolone, pa vežba ne pravi privremenu tabelu niti menja podatke. `Decimal` se koristi za decimalni parametar, a ne Python `float`; tako se ne uvodi binarna aproksimacija u izraz koji treba da predstavlja tačan `numeric`.
