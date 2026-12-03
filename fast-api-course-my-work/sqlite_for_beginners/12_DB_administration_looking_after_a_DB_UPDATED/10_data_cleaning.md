<!-- markdownlint-disable MD038 -->

# 10 - Data cleaning

## Cilj lekcije

Marketing je poslao CSV sa novim korisnicima. CSV izgleda jednostavno, ali sadrži duplikate, više oblika telefonskih brojeva, neujednačena velika i mala slova, razmake i barem jednu sintaksno neispravnu email adresu.

Ova lekcija učiš:

- zašto se novi nečisti podaci prvo uvoze u staging tabelu;
- kako se profilisana baza razlikuje od validirane i učitane baze;
- kako `TRIM`, `LOWER`, `UPPER` i `SUBSTR` čiste tekst;
- kako se telefonski broj svodi na cifre i US formu od deset cifara;
- kako se email adresa normalizuje i proverava osnovnim SQLite pravilima;
- kako se `ISO 8601` datum validira;
- kako se duplikati pronalaze i uklanjaju tako da ostane tačno jedan red;
- kako se `ROW_NUMBER()` koristi za čuvanje prvog reda;
- kako se podaci koji već postoje u Brightwater-u ne upisuju ponovo;
- kako se transakcija koristi za pregled, rollback i commit;
- kako se isti cleaning pipeline implementira u CLI, čistom SQL-u i SQLAlchemy 2.0;
- kada data cleaning treba da bude ručna revizija umesto automatski upit.

Prethodna lekcija: [09 - Rad sa više baza podataka](./09_work_across_multiple_databases.md).

Sledeća oblast: [13 - Capstone i wrap-up](../13_capstone_and_wrap_up_UPDATED/).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning_transcript.txt) i [uvoznom CSV fajlu](../07_course_updates_intro/SQLite_course_lesson_files/new_signups.csv).

---

## 1. Zašto cleaning ne sme da ide direktno u live tabelu

Direktan `UPDATE` ili `INSERT` nad live korisničkim podacima ima velike rizike:

- pogrešan filter može obrisati validne redove;
- duplikat može ostati u tabeli;
- neispravan email može proći pored automatizovane integracije;
- loša vrednost za datum može kvariti kasnije poređenja;
- rollback nije moguć ako se redovi već prijavili u drugoj tabeli;
- nemoguće je dokazati koji je ulazni red, koji je rezultat i zašto je red odbijen.

Staging je kontrolisana zona između izvornog fajla i live tabele.

```text
CSV
 -> staging tabela
 -> profilisanje i provere
 -> normalizacija
 -> deduplikacija
 -> cross-check
 -> pregled
 -> transakcioni INSERT
 -> live tabela
```

Staging može da bude privremena tabela u memoriji:

- ne čuva promene posle zatvaranja konekcije;
- omogućava proveru bez menjanja live baze;
- izoluje cleanup od produkcionih podataka;
- idealna je za kursnu vežbu i jedan-batch import.

Za dugoročan posao staging se obično čuva u posebnoj tabeli ili zatvorenom work schema prostoru. Čuva se timestamp importa, source fajl, originalne vrednosti i status svake kontrole.

---

## 2. Kursni ulazni fajl

CSV fajl [new_signups.csv](../07_course_updates_intro/SQLite_course_lesson_files/new_signups.csv) ima 14 podataka i sledeće kolone:

```text
first_name
last_name
email
phone
state
signed_up_on
```

Vrsta problema u fajlu je:

| Podatak | Primer                      | Problem                         |
| ------- | --------------------------- | ------------------------------- |
| ime     | `  Priya` / `john`          | razmaci i mešana veličina slova |
| prezime | `Patel ` / `LEE`            | razmaci i mešana veličina slova |
| email   | `AMELIA.BROWN@EXAMPLE.COM`  | velika slova                    |
| email   | `John.Smith@example.com `   | razmak na kraju                 |
| email   | `hannah.walker.example.com` | nema `@`                        |
| telefon | `(512) 555-0141`            | zagrade i razmaci               |
| telefon | `+1-555.123.4567`           | plus, crtica i tačka            |
| telefon | `5559876543x`               | neispravna cifra                |
| state   | `tx`, `TX ` i `Co`          | razmaci i mešana veličina       |
| datum   | `2026-11-01`                | sve je u istočnom CSV formatu   |

Po normalizaciji se očekuje sledeće:

- 14 učitanih CSV redova;
- 3 email duplikata u okviru fajla;
- 11 jedinstvenih email redova posle deduplikacije;
- 1 neispravan email;
- 1 email koji već postoji u Brightwater bazi;
- 2 broja telefona koja zahtevaju ručni pregled;
- 7 redova u strogoj verziji koja ima validan email, telefon i datum i nije postojeći korisnik.

Tačne brojke zavise od politike. Stroga politika je jasno označena u skriptama i može se promeniti ako se odluči da se loš telefon ostavi za ručni pregled umesto da blokira ceo red.

---

## 3. Profilisanje staging reda

Prvo se proverava veličina i prazne vrednosti:

```sql
SELECT
    COUNT(*) AS staging_rows,
    SUM(CASE
        WHEN trim(COALESCE(first_name, '')) = '' THEN 1 ELSE 0
    END) AS first_name_blank,
    SUM(CASE
        WHEN trim(COALESCE(last_name, '')) = '' THEN 1 ELSE 0
    END) AS last_name_blank,
    SUM(CASE
        WHEN trim(COALESCE(email, '')) = '' THEN 1 ELSE 0
    END) AS email_blank,
    SUM(CASE
        WHEN trim(COALESCE(phone, '')) = '' THEN 1 ELSE 0
    END) AS phone_blank,
    SUM(CASE
        WHEN trim(COALESCE(state, '')) = '' THEN 1 ELSE 0
    END) AS state_blank,
    SUM(CASE
        WHEN trim(COALESCE(signed_up_on, '')) = '' THEN 1 ELSE 0
    END) AS signed_up_on_blank
FROM customer_staging;
```

`COUNT(*)` meri sve redove.

`COUNT(column)` ne vidi razliku između praznog stringa i `NULL`, zato se profil koristi sa:

```sql
trim(COALESCE(column, '')) = ''
```

Profil se ne slaže sa kasnijom promenom. On govori šta ulaz ima, pre nego što počne čišćenje.

Zatim se prikazuje mali uzorak:

```sql
SELECT rowid, first_name, last_name, email, phone, state, signed_up_on
FROM customer_staging
LIMIT 10;
```

`rowid` nije stabilan business ključ. Koristi se samo za čuvanje redosleda unutar ovog staging fajla i izvođenje deduplikacije. Live tabela mora imati svoj primary key.

---

## 4. Čišćenje imena i države

Osnovna normalizacija imena je:

```sql
UPDATE customer_staging
SET
    first_name = upper(substr(trim(first_name), 1, 1))
                 || lower(substr(trim(first_name), 2)),
    last_name = upper(substr(trim(last_name), 1, 1))
                || lower(substr(trim(last_name), 2));
```

Za prezime sa jednim apostrofom, paket koristi poseban `CASE` granu
koja posle apostrofa ponovo kapitalizuje sledeće slovo:

```sql
CASE
    WHEN instr(trim(last_name), '''') > 0 THEN
        upper(substr(trim(last_name), 1, 1))
        || lower(substr(trim(last_name), 2,
                    instr(trim(last_name), '''') - 2))
        || substr(trim(last_name), instr(trim(last_name), ''''), 1)
        || upper(substr(trim(last_name),
                       instr(trim(last_name), '''') + 1, 1))
        || lower(substr(trim(last_name),
                       instr(trim(last_name), '''') + 2))
    ELSE
        upper(substr(trim(last_name), 1, 1))
        || lower(substr(trim(last_name), 2))
END
```

Primeri:

```text
  Priya -> Priya
AMELIA  -> Amelia
  zoe   -> Zoe
o'neil  -> O'Neil
```

Kod ne predstavlja potpun Unicode ili onomastički title-case algoritam. Prava razmišljanja o imenima mogu sadržati apostrof, crticu, više reči i pisma bez Latin slova. Nema univerzalnog SQL pravila koje promenom veličine slova ispravno pretvara svako ime.

Najsigurnija moderna praksa je:

- čuvati originalne vrednosti;
- normalizovati samo jasna pravila;
- ne pretvarati ime u loš ulaz koji promeni istoriju;
- dozvoliti poslovnu reviziju za posebne slučajeve;
- koristiti testirane bibliotečke funkcije ako aplikacija može da obrađuje Unicode.

State se u ovom kursu normalizuje na tačno dva velika slova:

```sql
UPDATE customer_staging
SET state = upper(trim(state));
```

Ako state mora da bude u spisku validnih jurisdikcija, zatim se izvršava:

```sql
SELECT rowid, state
FROM customer_staging
WHERE length(state) <> 2;
```

Još je jača politika da se nepretpostavljena skraćenica proveri u referentnoj listi država.

---

## 5. Email validacija i zaštita

Email se obično tretira kao `case-insensitive` identifikator u aplikaciji, pa se normalizuje:

```sql
UPDATE customer_staging
SET email = lower(trim(email));
```

To se ne sme mešati sa stvarnom tehničkom ispravnošću svih email standarda. SQLite je nema ugrađenu RFC validator funkciju.

Kursna validacija za staging red može biti:

```sql
UPDATE customer_staging
SET email_status = CASE
    WHEN instr(email, '@') > 1
     AND instr(substr(email, instr(email, '@') + 1), '.') > 1
     AND substr(email, -1) <> '.'
    THEN 'VALID'
    ELSE 'REVIEW'
END;
```

Red `hannah.walker.example.com` ostaje `REVIEW`, jer nema `@`.

Ova provera nije potpuna:

- ne potvrđuje da domen postoji;
- ne potvrđuje da korisnik poseduje kutiju;
- ne proverava Unicode i quoted lokalne deo adrese;
- ne detektuje svaki syntaksni problem.

Najjača produžna forma koristi:

1. sintaksnu proveru;
2. dužinu;
3. SPF/DKIM/DMARC po potrebi;
4. double opt-in ili verification link;
5. listu bounces i complaint signala;
6. rate-limit i privacy zaštitu.

Za duplikate u staging-u dovoljno je posmatrati završnu normalized email vrednost.

---

## 6. Čišćenje telefona

Najpre se uklanja poznati skup formatiranja:

```sql
UPDATE customer_staging
SET phone_cleaned = replace(
    replace(
        replace(
            replace(
                replace(
                    replace(phone, '(', ''),
                    ')', ''
                ),
                '-', ''
            ),
            '.', ''
        ),
        ' ', ''
    ),
    '+', ''
);
```

Ako se dobije 11 cifara i prva cifra je `1`, uklanja se US country code:

```sql
UPDATE customer_staging
SET phone_cleaned = CASE
    WHEN length(phone_cleaned) = 11
     AND substr(phone_cleaned, 1, 1) = '1'
    THEN substr(phone_cleaned, 2)
    ELSE phone_cleaned
END;
```

Status se dodeljuje samo ako je preostalo tačno deset ASCII cifara:

```sql
UPDATE customer_staging
SET phone_status = CASE
    WHEN length(phone_cleaned) = 10
     AND phone_cleaned NOT GLOB '*[^0-9]*'
    THEN 'VALID'
    ELSE 'REVIEW'
END;
```

Primeri:

```text
(512) 555-0141       -> 5125550141  VALID
+1-555.123.4567      -> 5551234567  VALID
+15125550142         -> 5125550142  VALID
5559876543x          -> REVIEW
555-0100             -> REVIEW
```

`REVIEW` znači da podaci ne smeju pasivno da se smatraju validnim telefonom.

Produžna praksa koristi E.164 standard:

```text
+15125550141
```

E.164 zahteva country code i nije isto što i lokalni 10-cifreni format.

Ako aplikacija ima korisnički broj u više zemalja, ne čuvaj samo string. Čuvaj bar:

- E.164 oblik;
- country code;
- nacionalni national number;
- carrier ili type ako ga imaš;
- validity status i proveru.

---

## 7. Datum kao podatak, ne kao string

U staging tabeli datum ostaje text samo zato što je CSV text. Posle validacije se ne sme pod pretpostavkom pretpostaviti da je svaki string datum.

```sql
UPDATE customer_staging
SET date_status = CASE
    WHEN signed_up_on IS NOT NULL
     AND trim(signed_up_on) <> ''
     AND date(trim(signed_up_on)) = trim(signed_up_on)
    THEN 'VALID'
    ELSE 'REVIEW'
END;
```

Srećni format za poređenje i sortiranje je `YYYY-MM-DD`.

Ako CSV koristi `11/01/2026`, normalizacija mora biti jasna:

- čita se kao US ili European format;
- ne može se pogrešno interpretirati u toku importa;
- originalni string ostaje u audit staging redu;
- normalizovan `2026-11-01` ide u zaseban prostor.

Ne koristi `strftime('%Y-%m-%d', signed_up_on)` kao dokaz validnosti bez prethodne provere. `date()` može da vrati `NULL`, a nevalidan input može imati neočekivani izvorni rezultat u starijim ili drugačijim engine konfiguracijama.

---

## 8. Pronalaženje duplikata

Posle normalizacije email-a:

```sql
SELECT email, count(*) AS duplicate_count
FROM customer_staging
GROUP BY email
HAVING count(*) > 1
ORDER BY email;
```

Kursni fajl vraća tri email grupe:

```text
carlos.garcia@example.com
john.smith@example.com
priya.patel@example.com
```

Deliberatna pogrešna implementacija koju ne treba koristiti je:

```sql
DELETE FROM customer_staging
WHERE email IN (
    SELECT email
    FROM customer_staging
    GROUP BY email
    HAVING count(*) > 1
);
```

Ovaj upit briše i prvi i svaki drugi red iz iste email grupe.

Pravilo je obrnuto:

```text
BROJI -> OZNAČI -> IZABERI JEDNOG -> OBRIŠI OSTALO
```

SQLite može da koristi `ROW_NUMBER()`:

```sql
WITH ranked AS (
    SELECT
        rowid AS staging_row_id,
        email,
        row_number() OVER (
            PARTITION BY email
            ORDER BY rowid
        ) AS duplicate_rank
    FROM customer_staging
)
SELECT *
FROM ranked
WHERE duplicate_rank > 1;
```

Za brisanje:

```sql
WITH ranked AS (
    SELECT
        rowid AS staging_row_id,
        row_number() OVER (
            PARTITION BY email
            ORDER BY rowid
        ) AS duplicate_rank
    FROM customer_staging
)
DELETE FROM customer_staging
WHERE rowid IN (
    SELECT staging_row_id
    FROM ranked
    WHERE duplicate_rank > 1
);
```

`PARTITION BY email` znači novu particiju za svaku vrednost email-a.

`ORDER BY rowid` znači da prvi red ostaje, a ostali se brišu iz staging oblasti.

Ako je izvorni redosled bitan u produkciji, ne koristi se implicitni `rowid`. Koristi se izvorni ID ili source line number:

```text
source_file
source_row_number
import_id
```

---

## 9. Cross-check sa postojećim korisnicima

Posle deduplikacije:

```sql
SELECT s.rowid, s.email
FROM customer_staging AS s
WHERE EXISTS (
    SELECT 1
    FROM main.customers AS c
    WHERE lower(trim(c.email)) = s.email
);
```

Prema Brightwater bazi, `leo.adams3@example.com` već postoji.

Ako se želi da se unese ovaj red ponovo, možda je potrebno samo ažurirati postojeću šemu:

```sql
SELECT customer_id, first_name, last_name, email
FROM main.customers
WHERE lower(trim(email)) = 'leo.adams3@example.com';
```

Za insert mora da se koristi politika:

- `skip` ako je isti korisnik;
- `merge` ako staging ima nove vrednosti;
- `reject` ako je konfliktija;
- `update` samo ako je output polje izričito odobreno;
- `create audit` ako se menja postojeći customer.

Bez jasne merge politike isti podaci mogu da se prepisuju ili dupliraju.

---

## 10. Finalna status kolona i LOAD lista

Skripta može da dodeli staging status:

```sql
UPDATE customer_staging
SET load_status = CASE
    WHEN email_status <> 'VALID' THEN 'INVALID_EMAIL'
    WHEN EXISTS (
        SELECT 1
        FROM main.customers AS c
        WHERE lower(trim(c.email)) = customer_staging.email
    ) THEN 'EXISTING_CUSTOMER'
    WHEN phone_status <> 'VALID' THEN 'PHONE_REVIEW'
    WHEN date_status <> 'VALID' THEN 'DATE_REVIEW'
    ELSE 'READY'
END;
```

Tada je load lista jasna:

```sql
SELECT *
FROM customer_staging
WHERE load_status = 'READY';
```

Podaci za ručno pregledavanje ostaju izvan insert-a:

```sql
SELECT load_status, count(*) AS rows
FROM customer_staging
GROUP BY load_status
ORDER BY load_status;
```

Stroga politika u paketu je:

```text
VALID email
+ VALID phone
+ VALID date
+ NOT EXISTS u Brightwater customers
= READY
```

Ako se telefon ne smatra obaveznim business poljem, politika može da bude `EMAIL_VALID + NOT_EXISTS`, a loše telefone da se zabeleže kao `PHONE_REVIEW`. Takva odluka mora da postoji pre importa i mora da se dokumentuje.

---

## 11. Siguran load u transakciji

Live load se pravi tek posle pregleda:

```sql
BEGIN;

INSERT INTO customers (
    first_name,
    last_name,
    email,
    phone,
    state,
    joined_on,
    loyalty_tier
)
SELECT
    first_name,
    last_name,
    email,
    NULLIF(phone_cleaned, ''),
    state,
    signed_up_on,
    'Bronze'
FROM customer_staging
WHERE load_status = 'READY';

SELECT changes() AS inserted_rows;

PRAGMA foreign_key_check;

COMMIT;
```

Transakcija ne treba da ima još jedan automatizovan commit pre `foreign_key_check`.

Ako je commit prvi put:

- može se ponovo pokrenuti skripta;
- staging dedupe i `NOT EXISTS` smanjuju duplikate;
- load može i dalje biti neidemporentan ako se isti `source_row_number` nije sačuvan;
- jedinstven unique constraint ili source import key je praktički potreban za ponovni start.

Najrobustnije je imati:

```text
UNIQUE(email)
UNIQUE(source_import_id, source_row_number)
import_run_id
```

u šemi koja može da podrži tako pravilo.

Čak i sa UNIQUE constraintom treba eksplcitna merge politika. UNIQUE sprečava duplikat, ali ne odlučuje da li se postojeće ime zamenjuje novim telefonom ili se ignoriše.

---

## 12. Šta je potrebno za audit i ponovljivost

Produkcioni cleaning run čuva:

```text
import_run_id
source_file
source_hash
source_row_number
raw_values
clean_values
validation_status
review_reason
target_action
actor
created_at
```

`source_hash` omogućava dokaz da je isti fajl ponovo primljen.

Redosled run-a treba da bude:

1. prekopirati fajl u ingest zonu;
2. izračunati checksum;
3. učitati u staging;
4. profilisati;
5. izvršiti automatske clean operacije;
6. pokrenuti cross-check;
7. prikazati review redove;
8. izabrati load/merge/skip;
9. commit u transakciji;
10. zapisati rezultujuće countove;
11. arhivirati import i izlazni report.

Za pozadinski job, staging i load moraju da koriste isti `import_run_id`, bez implicitnog globalnog stanja.

---

## 13. SQLAlchemy 2.0 pristup

Python skripta u ovom paketu koristi:

- read-only Brightwater engine;
- SQLAlchemy `URL.create(..., mode='ro')`;
- read-only `customers` tabelu;
- memorijsku/temporary staging tabelu;
- `csv.DictReader`;
- SQLAlchemy `text()` i named-binding parametre;
- DML unutar `engine.begin()`;
- temp writes koji ne menjaju Brightwater fajl.

Namerno se ne koristi string konkatenacija sa vrednostima iz CSV:

```python
connection.execute(
    text("INSERT INTO customer_staging VALUES (:first_name, ...)"),
    staging_rows,
)
```

Svaki row dolazi kao dictionary i SQLite dobija vezanu vrednost.

Python se ne sme koristiti kao zamena za transakcioni SQL. Python upravlja fajlom i prikazuje rezultate, dok SQLite izvršava normalizaciju i deduplikaciju.

---

## 14. Najčešći edge-caseovi

### Unicode i velika/mala slova

SQLite `lower()` i `upper()` uglavnom rade na ASCII za ugrađenu funkciju bez eksterne ICU/Unicode ekstenzije.

Ime može biti:

- ćirilično;
- latinsko sa dijakritikom;
- kinesko;
- sa honorifikom;
- sa više reči;
- sa apostrofom ili crticom.

Nemoj da pretpostaviš da `upper(substr(...))` radi savršeno za svaki Unicode.

---

### Prazne vrednosti

`''`, razmaci i `NULL` nisu jedna ista vrednost.

`trim()` ne rešava sve whitespace:

- tab;
- newline;
- no-break space;
- Unicode whitespace.

Profil mora da uključi originalni brojčani/byte prikaz ako su problemi opasni.

---

### Deduplikacija

Email može biti isti sa različitim oblicima lokalnog dela. Ne koristi samo `lower()` za sve sisteme ako se business pravilo razlikuje.

Stabilan source key je kritičan:

```text
source_import_id + source_row_number
```

---

### Kvalitet telefona

Telefon koji ima 10 cifara nije automatski validan broj. Može imati izuzetak ili nepostojeći opseg.

Za produkcijsku proveru koristi proven carrier i libphonenumber tip biblioteke u aplikacionom sloju, ne samo dužinu.

---

### Datum

Ne koristi samo `date()` kao konverziju. Razlikuj validnost i timezone.

Ako je datum bez vremena, čuvaj ga kao ISO text `YYYY-MM-DD`.

Ako je timestamp sa zonom, čuvaj i timezone reprezentaciju i normalizovane UTC vrednosti po dokumentovanom pravilu.

---

### UNIQUE constraint

Jedinstven email constraint mora da odgovara normalizovanom obliku.

Ako postojeći red ima `AMELIA.BROWN@EXAMPLE.COM`, a staging red je `amelia.brown@example.com`, `UNIQUE(email)` ne pomaže ako postojećoj vrednosti nije urađena ista normalizacija.

## 15. Vežba

Izvrši paket u sledećem redosledu:

1. Otvori Brightwater read-only:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
```

2. Učitaj CLI skriptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/21_data_cleaning.txt
```

ili izvrši zasebnu SQL skriptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.sql
```

3. Pokreni SQLAlchemy skriptu preko `.venv`:

```bash
.venv/bin/python fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.py
```

Vežbaj sledeće:

- promeni strict policy tako da telefon ne blokira `READY`;
- pronađi sve staging redove gde je `state` duže od dva karaktera;
- pronađi sve staging redove gde su datum i email validni, a telefon nevalidan;
- ponovo pokreni deduplikaciju bez gubitka prvog reda;
- dodaj staging audit kolonu `source_row_number`;
- dodaj unikatan country code `+1` za svaki validan US broj;
- proveri da Brightwater fajl ostaje neizmenjen posle svake skripte.

---
