# 05 — Prenosivost SQL-a i praktičan prelazak između SQLite-a i PostgreSQL-a

## Cilj etape

Ova etapa zaokružuje teorijski most između SQLite-a i PostgreSQL-a. Cilj nije da
svaki upit bude zapisan potpuno isto, već da prepoznaš istu nameru, razumeš
razlike koje utiču na rezultat i znaš kako da ih proveriš u oba sistema.

U ovoj lekciji ćeš povezati:

- nazive tabela i kolona sa stvarnom šemom baze;
- tipove i konverzije vrednosti;
- parametre u SQL-u i aplikacionom kodu;
- datume, vreme i vremenske zone;
- sortiranje i ograničavanje rezultata;
- razlike između SQL naredbi i komandi klijentskih alata.

Primeri nad Chinook bazama provereni su u SQLite-u 3.54.1 i PostgreSQL-u
19.0. SQLite i PostgreSQL kopije imaju iste podatke, ali se njihova šema i
tipovi razlikuju; videti [PostgreSQL Chinook README](../postgresql_for_beginners/chinook/README.md).

---

## 1. Prenosivost ima više slojeva

Kada prelaziš sa jedne baze na drugu, razdvoji tri stvari:

| Sloj              | Pitanje koje postavljaš                                          | Primer                                           |
| ----------------- | ---------------------------------------------------------------- | ------------------------------------------------ |
| Podaci i šema     | Kako se zovu tabela i kolona, i koji tip kolona ima?             | `InvoiceDate` naspram `invoice_date`             |
| SQL               | Da li oba sistema prihvataju istu sintaksu i daju isto značenje? | `LIMIT`, konverzije i rad sa datumima            |
| Klijent i drajver | Kako se povezuješ i prosleđuješ vrednosti?                       | SQLite CLI, `psql`, Python DB-API ili SQLAlchemy |

Zato „prenosiv upit“ ne znači uvek „kopiraj isti tekst u oba sistema“. Nekad
je upit potpuno isti; nekad treba promeniti naziv kolone ili literal datuma,
a sačuvati isto pitanje koje postavljaš bazi.

---

## 2. Nazivi kolona, velika slova i navodnici

SQLite Chinook šema koristi nazive poput `CustomerId`, `FirstName` i
`InvoiceDate`. PostgreSQL kopija koristi `customer_id`, `first_name` i
`invoice_date`. Imena tabela su sačuvana, ali imena kolona su mapirana u
`lower_snake_case`.

### PostgreSQL pretvara nequoted imena u mala slova

U PostgreSQL-u se nequoted identifikator pretvara u mala slova:

```sql
SELECT ArtistId
FROM artists;
```

PostgreSQL ovo tumači kao `artistid`, a ne kao `artist_id`. Promena velikih i
malih slova ne dodaje donju crtu. U ovoj Chinook šemi ispravno ime kolone je
`artist_id`:

```sql
SELECT artist_id
FROM artists;
```

Navodnici oko identifikatora čuvaju tačno napisan oblik:

```sql
SELECT "ArtistId"
FROM artists;
```

Ovo radi samo ako je kolona zaista napravljena sa tim tačnim, mešovito
napisanim imenom. U trenutnoj PostgreSQL Chinook šemi takva kolona ne postoji.
Zato su mala slova i `snake_case` praktični: možeš pisati nazive bez navodnika
i izbeći stalno pamćenje veličine slova.

SQLite poredi ASCII velika i mala slova u imenima identifikatora bez obzira na
njihov oblik, pa `CustomerId` i `customerid` označavaju istu kolonu. To ne
uklanja razliku između `CustomerId` i `customer_id` — donja crta je deo imena.

### Navodnici za identifikatore, apostrofi za tekst

- Jednostruki navodnici označavaju tekstualnu vrednost: `'USA'`.
- Dvostruki navodnici označavaju identifikator u PostgreSQL-u: `"ArtistId"`.
- Ne koristi navodnike oko svakog imena kolone ako možeš izabrati dosledna
  mala slova i `snake_case`.

U SQLAlchemy modelu možeš Python atributu dati jedno ime, a mapirati ga na
drugo ime kolone u bazi. To mapiranje moraš definisati; SQLAlchemy neće sam
zaključiti da `ArtistId` treba da postane `artist_id`.

To već koristiš u Chinook primerima: SQLite i PostgreSQL modeli izlažu
Python atribute `Invoice.invoice_id`, `Invoice.invoice_date` i `Invoice.total`,
iako SQLite fizičke kolone zove `InvoiceId`, `InvoiceDate` i `Total`. Pogledaj
[SQLite modele](../sqlite_for_beginners/sqlalchemy_chinook/models.py) i
[PostgreSQL modele](../postgresql_for_beginners/sqlalchemy_postgresql_chinook/models.py).

---

## 3. Tipovi i konverzije: ista sintaksa ne garantuje isto ponašanje

SQLite je fleksibilniji u skladištenju vrednosti: tip je vezan za vrednost, a
deklarisani tip kolone daje joj afinitet. PostgreSQL čuva vrednosti prema
deklarisanom tipu kolone i strože proverava da li su kompatibilne.

Lokalni Chinook primer pokazuje razliku:

| Baza       | Deklaracija u šemi            | Tip konkretne vrednosti `InvoiceDate`   |
| ---------- | ----------------------------- | --------------------------------------- |
| SQLite     | `DATETIME`                    | `text`, na primer `2009-01-01 00:00:00` |
| PostgreSQL | `timestamp without time zone` | `timestamp without time zone`           |

Provera tipa vrednosti je različita u svakom sistemu:

```sql
-- SQLite
SELECT typeof(InvoiceDate)
FROM invoices
LIMIT 1;
```

```sql
-- PostgreSQL
SELECT pg_typeof(invoice_date)
FROM invoices
LIMIT 1;
```

`typeof()` i `pg_typeof()` su dijagnostičke funkcije specifične za svoje baze,
ne prenosive SQL funkcije.

### Eksplicitno pretvaranje vrednosti

`CAST` je zajednički i koristan način da napišeš željeni tip:

```sql
SELECT CAST('42' AS INTEGER) AS number_value;
```

Ipak, ne pretpostavljaj da je i ponašanje prilikom konverzije jednako. Na
primer, u SQLite-u `CAST('not-a-number' AS INTEGER)` vraća `0`, dok PostgreSQL
prijavljuje grešku jer tekst nije ispravan ceo broj. `CAST` zato nije zamena za
validaciju ulaznih podataka niti dokaz da će pogrešni podaci biti odbijeni na
isti način.

Praktično pravilo:

1. Uskladi značenje i tipove kolona u obe šeme.
2. Koristi eksplicitni `CAST` kada konverzija jeste namera upita.
3. Testiraj neispravne i granične vrednosti na ciljnoj bazi, naročito pri
   uvozu podataka.

Slično važi i za logičke vrednosti: SQLite ih obično predstavlja kao `0` i `1`,
dok PostgreSQL ima poseban tip `boolean`. Nemoj tretirati broj `1` kao
univerzalnu zamenu za logičku vrednost; koristi odgovarajući tip i proveru
prema šemi koju baza zaista ima.

---

## 4. Parametri: vrednosti prosleđuj odvojeno od SQL teksta

Kada vrednost dolazi od korisnika ili aplikacije, prosledi je kao parametar
umesto da je ručno umećeš u SQL string. Time se vrednost obrađuje kao podatak,
a ne kao deo SQL sintakse.

Oznaka parametra zavisi od klijenta ili drajvera:

| Okruženje            | Primer oznake                          |
| -------------------- | -------------------------------------- |
| Python `sqlite3`     | `?` ili imenovani `:minimum_total`     |
| Python `psycopg`     | `%s` ili imenovani `%(minimum_total)s` |
| PostgreSQL `PREPARE` | `$1`, `$2` i tako dalje                |
| SQLAlchemy `text()`  | `:minimum_total`                       |

Ove oznake nisu međusobno zamenljive. SQLAlchemy ih prevodi prema aktivnom
dijalektu i drajveru.

Sledeći primer koristi SQLAlchemy 2.0 `text()` i radi i kada `engine` pokazuje
na SQLite i kada pokazuje na PostgreSQL:

```python
from sqlalchemy import text

statement = text("""
    WITH sample_invoices(invoice_id, total) AS (
        VALUES (1, 25), (2, 5), (3, 10)
    )
    SELECT invoice_id, total
    FROM sample_invoices
    WHERE total >= :minimum_total
    ORDER BY total DESC, invoice_id
    LIMIT :row_limit
""")

with engine.connect() as connection:
    rows = connection.execute(
        statement,
        {"minimum_total": 10, "row_limit": 2},
    ).all()
```

Rezultat je isti u oba sistema: `(1, 25)` i `(3, 10)`. Vrednosti `10` i `2`
prosleđuju se odvojeno od SQL teksta. `engine` u primeru treba da bude
prethodno podešen za bazu koju želiš da koristiš.

Parametri služe za **vrednosti**, a ne za nazive tabela, kolona ili ključnih
reči. Ako aplikacija mora da bira kolonu ili redosled sortiranja, izaberi ih
iz skupa unapred dozvoljenih opcija i sastavi SQLAlchemy izraz za tu opciju.
Nemoj pokušavati da ime kolone proslediš kao običan parametar.

---

## 5. Datumi, vreme i vremenske zone

SQLite nema posebnu skladišnu klasu za datum ili vreme. Vrednosti se mogu
čuvati kao tekst, Julian day broj ili Unix timestamp; ugrađene funkcije za
datum i vreme prihvataju odgovarajuće oblike. PostgreSQL ima posebne tipove kao
što su `date`, `time`, `timestamp without time zone` i
`timestamp with time zone`.

Za Chinook podatke:

- SQLite kolona je deklarisana kao `DATETIME`, ali je konkretna vrednost u
  lokalnoj kopiji tekst u ISO-obliku `YYYY-MM-DD HH:MM:SS`.
- PostgreSQL kopija koristi `timestamp without time zone`, jer izvorni podaci
  ne sadrže pomak niti naziv vremenske zone.

### Poluotvoren raspon za vremenski period

Kada tražiš podatke za celu godinu, koristi početak perioda uključivo, a
početak sledećeg perioda isključivo. To se zove **poluotvoren raspon**:

```sql
WHERE invoice_date >= pocetak_perioda
  AND invoice_date < pocetak_sledeceg_perioda
```

Tako obuhvatiš ceo period bez nagađanja o poslednjoj sekundi ili preciznosti
timestamp-a. `BETWEEN` uključuje obe granice, pa vrednost za ponoć na početku
naredne godine može nehotice ući u prethodni raspon.

U Chinook primeru namera je ista, ali se zapis vrednosti prilagođava tipu
kolone:

```sql
-- SQLite: InvoiceDate je u ovoj kopiji ISO-formatiran tekst.
SELECT InvoiceId, InvoiceDate, Total
FROM invoices
WHERE InvoiceDate >= '2010-01-01 00:00:00'
  AND InvoiceDate <  '2011-01-01 00:00:00'
ORDER BY InvoiceDate, InvoiceId;
```

```sql
-- PostgreSQL: invoice_date je timestamp without time zone.
SELECT invoice_id, invoice_date, total
FROM invoices
WHERE invoice_date >= TIMESTAMP '2010-01-01 00:00:00'
  AND invoice_date <  TIMESTAMP '2011-01-01 00:00:00'
ORDER BY invoice_date, invoice_id;
```

SQLite-ov tekstualni oblik u ovom primeru sortirljiv je hronološki zato što
lokalni podaci koriste dosledan ISO redosled i istu preciznost. Ne zaključuj da
je svaka tekstualna vrednost datuma bezbedna za poređenje kao tekst: mešani
formati, vremenske zone ili preciznosti mogu pokvariti leksikografski redosled.

SQLite funkcije `date()`, `datetime()` i `strftime()` nisu iste kao PostgreSQL
funkcije za rad sa datumima, kao što su `date_trunc()` i `EXTRACT`. Kada ti
treba takva obrada, napiši i testiraj odgovarajući izraz za svaki dijalekt.

### Šta znači vremenska zona?

`timestamp without time zone` predstavlja datum i lokalno vreme bez podatka
koji bi ga vezao za određeni trenutak u svetu. `timestamp with time zone`
(skraćeno `timestamptz`) u PostgreSQL-u predstavlja trenutak; PostgreSQL ga
normalizuje interno i prikazuje u vremenskoj zoni aktivne sesije. Ne čuva
originalni naziv vremenske zone koji je možda bio unet.

SQLite nema odgovarajući poseban tip `timestamptz`. Ako aplikacija mora da
predstavlja stvarne trenutke, dogovori se o jedinstvenoj konvenciji, najčešće
UTC, i dosledno je primenjuj pri čitanju, pisanju i prelasku između baza.
Vremenska zona je deo značenja podatka, ne samo njegovog prikaza.

---

## 6. Sortiranje, `LIMIT` i `OFFSET`

SQLite i PostgreSQL podržavaju `LIMIT` i `OFFSET`. Sortiranje odredi pre nego
što ograničiš rezultat:

```sql
SELECT invoice_id, total
FROM invoices
ORDER BY total DESC, invoice_id
LIMIT 5 OFFSET 10;
```

`ORDER BY total DESC` sortira po iznosu, a `invoice_id` razrešava izjednačenja.
Pošto je `invoice_id` jedinstven, redosled redova je determinističan. Bez
`ORDER BY`, baza ne garantuje koji će redovi biti među prvih pet niti kojim
redosledom će ih vratiti.

SQLite takođe podržava kraći oblik `LIMIT offset, count`, u kojem je redosled
argumenata lako pomešati. Za čitljivost i prenosivost koristi
`LIMIT count OFFSET offset`.

---

## 7. Ista namera nad obe Chinook baze

Sledeći upit traži prvih pet faktura iz 2010. godine čiji je iznos najmanje 10. Sortira ih po datumu, a zatim po ID-ju. Rezultati su isti nad lokalnim
SQLite i PostgreSQL Chinook kopijama.

### SQLite

```sql
SELECT
    c.CustomerId AS customer_id,
    c.FirstName || ' ' || c.LastName AS customer_name,
    i.InvoiceId AS invoice_id,
    i.InvoiceDate AS invoice_date,
    i.Total AS total
FROM customers AS c
JOIN invoices AS i
    ON i.CustomerId = c.CustomerId
WHERE i.Total >= 10
  AND i.InvoiceDate >= '2010-01-01 00:00:00'
  AND i.InvoiceDate <  '2011-01-01 00:00:00'
ORDER BY i.InvoiceDate, i.InvoiceId
LIMIT 5;
```

### PostgreSQL

```sql
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    i.invoice_id,
    i.invoice_date,
    i.total
FROM customers AS c
JOIN invoices AS i
    ON i.customer_id = c.customer_id
WHERE i.total >= 10
  AND i.invoice_date >= TIMESTAMP '2010-01-01 00:00:00'
  AND i.invoice_date <  TIMESTAMP '2011-01-01 00:00:00'
ORDER BY i.invoice_date, i.invoice_id
LIMIT 5;
```

| `customer_id` | `customer_name`   | `invoice_id` | `invoice_date`      | `total` |
| ------------: | ----------------- | -----------: | ------------------- | ------: |
|            57 | Luis Rojas        |           88 | 2010-01-13 00:00:00 |   17.91 |
|             7 | Astrid Gruber     |           89 | 2010-01-18 00:00:00 |   18.86 |
|            45 | Ladislav Kovács   |           96 | 2010-02-18 00:00:00 |   21.86 |
|            24 | Frank Ralston     |          103 | 2010-03-21 00:00:00 |   15.86 |
|             3 | François Tremblay |          110 | 2010-04-21 00:00:00 |   13.86 |

Zajednički su `JOIN`, filtriranje, tekstualno spajanje, `ORDER BY` i `LIMIT`.
Razlikuju se imena kolona i način na koji je vremenska vrednost zapisana za
odgovarajući tip. Kada prenosiš upit, uporedi nameru i rezultat, ne samo
tekstualne razlike.

---

## 8. SQL naredbe i komande klijentskog alata

SQL je jezik koji šalješ bazi. Komandni alati kao SQLite CLI i `psql` imaju i
svoje posebne komande:

| Alat       | Komanda alata      | Šta radi                     |
| ---------- | ------------------ | ---------------------------- |
| SQLite CLI | `.tables`          | Prikazuje tabele             |
| SQLite CLI | `.schema invoices` | Prikazuje definiciju tabele  |
| `psql`     | `\dt`              | Prikazuje tabele             |
| `psql`     | `\d invoices`      | Prikazuje opis tabele        |
| `psql`     | `\conninfo`        | Prikazuje informacije o vezi |

Ove komande nisu SQL i ne možeš ih zameniti jednom drugom između alata. U
skriptu koji pokrećeš kroz SQLAlchemy ili aplikacioni drajver stavi SQL
naredbe, ne `.tables` ili `\dt`.

Kada rezultat izgleda neočekivano, proveri:

1. Na koju bazu i port si se povezao?
2. Koju verziju SQLite biblioteke ili PostgreSQL servera koristiš?
3. Da li se imena i tipovi kolona zaista poklapaju sa upitom?
4. Da li je rezultat baze različit ili ga samo klijent prikazuje drugim
   formatom?

---

## 9. Kontrolna lista za prenosiv upit

Pre nego što smatraš upit spremnim za oba sistema, proveri:

- **Nameru:** Da li upit postavlja isto pitanje u obe baze?
- **Šemu:** Da li su imena kolona i njihove uloge proverene u stvarnoj šemi?
- **Tipove:** Da li su vrednosti, literali i parametri odgovarajućeg tipa?
- **Konverzije:** Da li upit zavisi od implicitne konverzije koja se razlikuje?
- **Datume:** Da li su format, vremenska zona i granice perioda jasno određeni?
- **Parametre:** Da li aplikacione vrednosti prosleđuješ kroz bind parametre?
- **Redosled:** Da li `ORDER BY` uključuje kriterijum koji razrešava izjednačenja?
- **Proveru:** Da li si upit pokrenuo na stvarnim SQLite i PostgreSQL verzijama,
  a ne samo proverio da li ga SQLAlchemy može sastaviti?

Ako se upiti razlikuju, zabeleži zašto: razlika u šemi, tipu, klijentu ili
semantici. To ti pomaže da sledeći put razlikuješ stvarnu SQL razliku od
greške u nazivu kolone ili vezi sa bazom.

---

## 10. Šta temeljno savladati, a šta je dovoljno praktično razumeti

**Temeljno savladaj:**

- kako da prepoznaš da li razlika dolazi iz SQL-a, šeme ili klijentskog alata;
- da isti naziv kolone ne mora postojati u obe šeme;
- da stroži tipovi PostgreSQL-a mogu otkriti podatke koje je SQLite prihvatio;
- da se datumska vrednost mora tumačiti prema tipu i vremenskoj zoni;
- da se aplikacione vrednosti prosleđuju kao parametri;
- da sortiranje mora biti eksplicitno ako rezultat treba da bude ponovljiv;
- da upit treba proveriti na ciljnoj bazi, a ne samo prevesti ili kompajlirati.

**Dovoljno je praktično razumeti:**

- SQLite afinitete i PostgreSQL tipove kao različite mehanizme; ne moraš sada
  pamtiti njihove interne implementacije;
- tačne placeholder oznake svakog drajvera; važno je znati da zavise od
  klijenta i da se ne smeju ručno spajati sa vrednostima;
- detalje o internom prikazu timestamp-a i planu izvršavanja; proučavaj ih
  kada se pojavi konkretna potreba, ne kao uslov za pisanje osnovnih upita.

Ovaj nivo prati [plan prioriteta za SQLite](../sqlite_for_beginners/plan_ucenja/sta_je_vazno.md):
temeljno nauči prenosive SQL i relacione koncepte, a specifičnosti sistema
razumi dovoljno da ih bezbedno koristiš i prepoznaš kada utiču na rezultat.

---

## 11. Veza sa SQLAlchemy 2.0

SQLAlchemy može da veže vrednosti za parametre, a `select()` izrazi omogućavaju
da sastaviš upit nezavisno od placeholder sintakse drajvera:

```python
from sqlalchemy import bindparam, select

statement = (
    select(Invoice.invoice_id, Invoice.invoice_date, Invoice.total)
    .where(Invoice.total >= bindparam("minimum_total"))
    .order_by(Invoice.invoice_date, Invoice.invoice_id)
    .limit(bindparam("row_limit"))
)

with engine.connect() as connection:
    rows = connection.execute(
        statement,
        {"minimum_total": 10, "row_limit": 5},
    ).all()
```

Primer pretpostavlja da je `Invoice` ORM model mapiran na aktivnu šemu. Ako
aplikacija treba da radi sa obe Chinook šeme, mapiranje mora pravilno povezati
Python atribute sa imenima kolona koja postoje u svakoj bazi. SQLAlchemy može
da generiše različitu placeholder sintaksu, ali ne može sam da ukloni razliku
između `InvoiceDate` i `invoice_date`, niti da promeni značenje tipova,
vremenskih zona ili podataka.

---

## Samostalna provera

1. Zašto PostgreSQL upit `SELECT ArtistId FROM artists` ne traži kolonu
   `artist_id`?
2. Šta ti govori rezultat SQLite `typeof(InvoiceDate)`, a šta PostgreSQL
   `pg_typeof(invoice_date)`?
3. Zašto rezultat konverzije `CAST('not-a-number' AS INTEGER)` upozorava da
   `CAST` nije univerzalna validacija?
4. Zašto SQLAlchemy `text()` koristi `:minimum_total`, dok si u drugom Python
   drajveru možda video `?` ili `%s`?
5. Zašto `ORDER BY total DESC` možda nije dovoljno za stabilno ograničavanje
   rezultata?
6. Koje od komandi `.tables` i `\dt` su SQL, a koje pripadaju klijentskom
   alatu?

## Povezani materijali i dokumentacija

- [Etapa 1 — struktura upita i prvi CTE](./01_query_structure_and_cte_basics.md)
- [Etapa 2 — CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md)
- [Etapa 3 — skupovne operacije](./03_set_operations.md)
- [Etapa 4 — spajanje tekstualnih vrednosti](./04_string_concatenation.md)
- [PostgreSQL Chinook šema i mapiranje kolona](../postgresql_for_beginners/chinook/README.md)
- [SQLite: tipovi podataka i afinitet](https://www.sqlite.org/datatype3.html)
- [SQLite: funkcije za datum i vreme](https://www.sqlite.org/lang_datefunc.html)
- [SQLite: parametri u izrazima](https://www.sqlite.org/lang_expr.html#parameters)
- [SQLite: `LIMIT` i `OFFSET`](https://www.sqlite.org/lang_select.html#the_limit_clause)
- [PostgreSQL 19: struktura i pravila identifikatora](https://www.postgresql.org/docs/19/sql-syntax-lexical.html)
- [PostgreSQL 19: tipovi datuma i vremena](https://www.postgresql.org/docs/19/datatype-datetime.html)
- [PostgreSQL 19: tip `boolean`](https://www.postgresql.org/docs/19/datatype-boolean.html)
- [PostgreSQL 19: `LIMIT` i `OFFSET`](https://www.postgresql.org/docs/19/queries-limit.html)
- [PostgreSQL 19: pripremljeni upiti i parametri](https://www.postgresql.org/docs/19/sql-prepare.html)
- [Python `sqlite3`: prosleđivanje parametara](https://docs.python.org/3/library/sqlite3.html#how-to-use-placeholders-to-bind-values-in-sql-queries)
- [Psycopg 3: prosleđivanje parametara](https://www.psycopg.org/psycopg3/docs/basic/params.html)
- [SQLAlchemy 2.0: `bindparam()`](https://docs.sqlalchemy.org/en/20/core/sqlelement.html#sqlalchemy.sql.expression.bindparam)
- [SQLAlchemy 2.0: `text()` konstruktor](https://docs.sqlalchemy.org/en/20/core/sqlelement.html#sqlalchemy.sql.expression.text)

---

Ovom etapom je završen teorijski most u folderu. Nastavi praktičan rad tako
što ćeš istu oblast obrađivati uz SQLite i PostgreSQL materijale, pa zatim
proveravati konkretne upite i ponašanje svake baze.
