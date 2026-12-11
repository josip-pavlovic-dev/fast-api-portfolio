# SQLite Cheatsheet — Junior

Ovaj vodič je praktičan pregled najvažnijih tema iz celog SQLite kursa: povezivanje, bezbedan pregled baze, `SELECT`, filteri, spojevi, agregati, tabele, ograničenja, transakcije, indeksi i osnovno održavanje. Za svaki veliki koncept cilj je da razumeš rezultat i rizik, a ne samo da zapamtiš sintaksu. Detalje i rubne slučajeve uči uz odgovarajuće lekcije.

SQLite je ugrađena baza koja najčešće radi sa lokalnim fajlom; `sqlite3` je opcioni komandni alat, a Python `sqlite3` modul je zaseban način pristupa. Ovaj cheatsheet obuhvata i starije i ažurirane teme kursa. Za osobine koje zavise od verzije proveri baš SQLite biblioteku koju koristiš; lokalni CLI u ovom okruženju je SQLite 3.54.1.

---

## 1. Gde uneti komandu

Razlikuj shell komande, SQLite CLI dot-komande, SQL naredbe i `PRAGMA` podešavanja:

```text
Bash/terminal: sqlite3 -version
SQLite CLI:    .databases
SQLite CLI:    SELECT sqlite_version();
Python:        import sqlite3
```

Komanda `sqlite3` pokreće komandni alat u terminalu. Dot-komande počinju tačkom i obrađuje ih CLI; SQL se šalje SQLite biblioteci; `PRAGMA` je SQLite SQL sintaksa za podešavanja ili inspekciju. SQLTools upitnik prima SQL, ne SQLite CLI komande kao `.tables` ili `.read`.

---

## 2. Otvori pravu bazu bezbedno

```bash
sqlite3 -version
sqlite3 :memory:
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

| Oblik                                                   | Šta radi                                                                                           |
| ------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| `sqlite3 naziv.db`                                      | Otvara postojeći fajl ili može napraviti novu praznu bazu ako fajl ne postoji.                     |
| `sqlite3 -readonly naziv.db`                            | Otvara postojeću glavnu bazu samo za čitanje; nedostajući fajl ne treba tiho zameniti novom bazom. |
| `sqlite3 :memory:`                                      | Otvara praznu privremenu bazu koja nestaje kada se konekcija zatvori.                              |
| `sqlite3 -readonly -header -csv naziv.db "SELECT ...;"` | Jednokratno izvršava upit i ispisuje CSV sa zaglavljem.                                            |

Relativna putanja računa se od trenutnog direktorijuma terminala, ne od Markdown fajla. U Bash-u proveri `pwd`; u PowerShell-u `Get-Location`. Putanju sa razmacima stavi pod navodnike. SQLite može otvoriti pogrešan fajl ili napraviti prazan fajl na pogrešnoj putanji, pa uvek potvrdi šta je otvoreno.

Čuvaj izvornu [Chinook bazu](../chinook/chinook.db) kao neizmenjivu referencu. Za čitanje u oblastima koje koriste radnu kopiju otvori `playground/databases/chinook_practice.db` u read-only režimu. Od oblasti 07 nadalje primarna je radna kopija Brightwater-a; prati README konkretne oblasti pre izbora baze.

---

## 3. CLI komande za svakodnevni rad

| Komanda                 | Namena                                                                           |
| ----------------------- | -------------------------------------------------------------------------------- |
| `.help`                 | Pomoć i komande dostupne u konkretnoj verziji CLI-ja.                            |
| `.databases`            | Prikazuje `main`, `temp`, priključene baze, putanje i režim pristupa.            |
| `.tables`               | Brzo prikazuje tabele u konekciji.                                               |
| `.schema`               | Prikazuje SQL definicije objekata; `.schema albums` ograničava prikaz.           |
| `.open path/to/file.db` | Otvara drugu glavnu bazu; pogrešna/nepostojeća putanja može napraviti novu bazu. |
| `.read file.sql`        | Čita i izvršava ceo fajl u trenutno otvorenoj konekciji.                         |
| `.quit` / `.exit`       | Zatvara CLI i konekciju; ne briše trajni fajl baze.                              |
| `.headers on`           | Dodaje nazive kolona u rezultat.                                                 |
| `.mode column`          | Čitljiv tabelarni prikaz za terminal.                                            |
| `.mode csv`             | CSV izlaz; proveri zaglavlja i ciljnu putanju.                                   |
| `.nullvalue NULL`       | Prikazuje `NULL` kao reč umesto praznog polja.                                   |
| `.timer on`             | Prikazuje vreme izvršenja u CLI-ju.                                              |

Dot-komande se ne završavaju sa `;`. SQL naredbe, uključujući `SELECT` i `PRAGMA`, završavaju se tačka-zarezom.

---

### Proveri tabelu i vezu

```text
.databases
.tables
.schema albums
```

`PRAGMA database_list;` je SQL alternativa za pregled otvorenih baza. `.databases` odgovara na pitanje koja je putanja stvarno otvorena; `.tables` i `.schema` pomažu da proveriš sadržaj i strukturu. Prazan rezultat može značiti pogrešnu putanju, praznu probnu bazu ili nedostajuće tabele, ne nužno pokvarenu konekciju.

---

## 4. Otvaranje naspram `ATTACH`

Otvaranje `sqlite3 baza.db` čini tu bazu glavnom, dostupnom kao `main`. SQL naredba `ATTACH DATABASE` priključuje drugu bazu istoj konekciji pod aliasom:

```bash
sqlite3 :memory:
```

```sql
ATTACH DATABASE
  'file:fast-api-course-my-work/sqlite_for_beginners/chinook/chinook.db?mode=ro'
  AS chinook;

SELECT Name
FROM chinook.artists
ORDER BY Name
LIMIT 5;

PRAGMA database_list;
DETACH DATABASE chinook;
```

URI sa `mode=ro` traži priključivanje postojeće baze samo za čitanje. Proveri putanju i radni direktorijum; običan `ATTACH` sa pogrešnom putanjom može napraviti novi fajl. `ATTACH` ne kopira niti spaja podatke: `main` i `chinook` ostaju odvojeni, ali dostupni istoj konekciji. `DETACH` uklanja konekciju sa aliasom, ne briše fajl.

Glavna opcija `sqlite3 -readonly` štiti otvorenu glavnu bazu. Ako koristiš `ATTACH`, otvaraj svaku bazu koju samo pregledaš eksplicitno u read-only režimu kroz URI sa `mode=ro`.

---

## 5. Oblik upita i čitanje podataka

```sql
SELECT DISTINCT a.ArtistId,
                a.Name AS artist_name,
                al.AlbumId,
                al.Title AS album_title
FROM artists AS a
LEFT JOIN albums AS al
       ON al.ArtistId = a.ArtistId
WHERE a.Name IS NOT NULL
ORDER BY a.Name, a.ArtistId, al.Title
LIMIT 20 OFFSET 0;
```

| Klauzula           | Svrha                                                    |
| ------------------ | -------------------------------------------------------- |
| `SELECT`           | Bira kolone ili izraze; `AS` daje alias izlaznoj koloni. |
| `FROM`             | Određuje tabelu ili podupit kao izvor redova.            |
| `JOIN ... ON`      | Kombinuje redove prema uslovu relacije.                  |
| `WHERE`            | Filtrira pojedinačne redove pre grupisanja.              |
| `GROUP BY`         | Formira grupe za agregatne funkcije.                     |
| `HAVING`           | Filtrira grupe nakon agregacije.                         |
| `ORDER BY`         | Sortira rezultat; bez njega redosled nije garantovan.    |
| `LIMIT` / `OFFSET` | Ograničava broj vraćenih redova i pomeraj.               |

`DISTINCT` uklanja ponovljene kombinacije iz rezultata, ne menja tabelu. Bez `ORDER BY` ne pretpostavljaj redosled; kod ograničenog rezultata dodaj jedinstveni tie-breaker, na primer primarni ključ.

---

### Filteri i operatori

```sql
WHERE TrackId BETWEEN 10 AND 20
   OR GenreId IN (1, 2, 3)
```

- Poređenja: `=`, `<>`, `<`, `<=`, `>`, `>=`.
- Opseg: `BETWEEN low AND high` uključuje obe granice.
- Skup: `IN (...)`; uz `NULL`, `NOT IN` može dati `UNKNOWN`, zato često koristi `NOT EXISTS`.
- Tekst: `LIKE 'A%'`; `%` označava niz znakova, `_` jedan znak.
- SQLite `GLOB` koristi obrasce nalik shell glob-u, npr. `GLOB 'A*'`; to je SQLite specifično i nije isto što i `LIKE`.
- Logika: `AND`, `OR`, `NOT`; koristi zagrade da bi prioritet bio jasan.
- Uslovni izraz: `CASE WHEN ... THEN ... ELSE ... END`.
- Zamena/obrada NULL: `COALESCE(a, b)`, `NULLIF(a, b)`.

`NULL` nije nula, `FALSE` ni prazan tekst. Poređenje `column = NULL` ne pronalazi ništa; koristi `IS NULL` ili `IS NOT NULL`. Logika SQL-a može dati `TRUE`, `FALSE` ili `UNKNOWN`; `WHERE` zadržava samo `TRUE`. U SQLite-u `IS` takođe ima NULL-aware ponašanje, ali `IS NULL` je najjasniji oblik provere.

---

### Česte skalarne i datum/vreme funkcije

SQLite funkcije se izvršavaju nad vrednostima u upitu: `lower()`, `upper()`, `trim()`, `length()`, `substr()`, `round()`, `abs()`, `coalesce()` i `nullif()`. Za datume i vreme koristi `date()`, `time()`, `datetime()` i `strftime()`:

```sql
SELECT date('now') AS today_utc,
       datetime('now') AS current_time_utc,
       strftime('%Y-%m', InvoiceDate) AS invoice_month
FROM invoices;
```

SQLite nema poseban tip datuma; čuvaj i poredi vrednosti dosledno. Za ceo dan koristi poluotvoren opseg, na primer `created_at >= '2026-03-01' AND created_at < '2026-03-02'`, umesto da pretpostaviš preciznost poslednje sekunde.

---

### Tipovi i `NULL`

Obične SQLite tabele koriste fleksibilno tipizovanje. Deklarisani tip kolone daje **afinitet**, ali konkretna vrednost ima klasu skladištenja `NULL`, `INTEGER`, `REAL`, `TEXT` ili `BLOB`. Za dijagnostiku:

```sql
SELECT typeof(123), typeof(3.14), typeof('abc'), typeof(NULL);
PRAGMA table_info(albums);
```

Boolean vrednosti se najčešće čuvaju kao `0`/`1`. SQLite nema poseban tip datuma; biraj dosledan ISO-8601 tekstualni format ili jasno dokumentovan broj. `STRICT` tabela uvodi strožu proveru tipova od SQLite 3.37.0; podržani tipovi su ograničeni, a konverzije moraju biti bez gubitka.

---

## 6. Spajanja tabela

```sql
SELECT ar.ArtistId, ar.Name, al.AlbumId, al.Title
FROM artists AS ar
LEFT JOIN albums AS al
       ON al.ArtistId = ar.ArtistId;
```

- `INNER JOIN` vraća poklapanja.
- `LEFT JOIN` čuva sve redove leve tabele, a za nepoklopljene redove popunjava desnu stranu sa `NULL`.
- `CROSS JOIN` pravi sve kombinacije; izračunaj mogući broj redova pre nego što ga pokreneš.
- `SELF JOIN` koristi tabelu dva puta sa različitim aliasima.

Poveži stvarne ključeve. Kod `LEFT JOIN`, filter desne tabele u `ON` ograničava poklapanja, dok isti filter u `WHERE` može ukloniti redove bez poklapanja. Za pronalaženje redova bez desne strane proveri njen primarni ključ sa `IS NULL`, ne opcionu kolonu koja može biti NULL i kada red postoji.

---

## 7. Agregati, `GROUP BY` i `HAVING`

```sql
SELECT CustomerId,
       COUNT(*) AS invoice_rows,
       COUNT(Total) AS known_totals,
       SUM(Total) AS total_amount,
       AVG(Total) AS average_amount,
       MIN(Total) AS smallest_invoice,
       MAX(Total) AS largest_invoice,
       GROUP_CONCAT(InvoiceId, ', ') AS invoice_ids
FROM invoices
GROUP BY CustomerId
HAVING COUNT(*) >= 2
ORDER BY total_amount DESC, CustomerId;
```

- `COUNT(*)` broji redove; `COUNT(column)` broji samo vrednosti koje nisu `NULL`; `COUNT(DISTINCT column)` broji jedinstvene nenulte vrednosti.

- `SUM`, `AVG`, `MIN` i `MAX` uglavnom ignorišu `NULL`; nemoj ga menjati u nulu osim ako to odgovara pravilima podataka.
- `WHERE` filtrira redove pre grupisanja; `HAVING` filtrira gotove grupe.
- `GROUP BY` ne garantuje redosled izlaza; koristi `ORDER BY`.
- `GROUP_CONCAT` pravi običan tekst, ne strukturisanu listu; redosled nije garantovan bez podržane agregatne `ORDER BY` sintakse.

Pre agregiranja nakon `JOIN`-a proveri kardinalnost: jedan invoice sa mnogo stavki može umnožiti invoice red i time pogrešno uvećati `SUM` ili `COUNT`. SQLite dozvoljava negrupisane „bare columns“ u nekim agregatnim upitima; njihova vrednost može biti neodređena i obrazac nije prenosiv.

---

## 8. Podupiti, CTE i skupovne operacije

CTE (`Common Table Expression`) je imenovan rezultat vidljiv samo narednom upitu:

```sql
WITH customer_totals AS (
    SELECT CustomerId, SUM(Total) AS amount
    FROM invoices
    GROUP BY CustomerId
)
SELECT CustomerId, amount
FROM customer_totals
WHERE amount > 100
ORDER BY amount DESC;
```

`WITH RECURSIVE` izražava hijerarhijske odnose; obezbedi uslov zaustavljanja i obradu ciklusa. `UNION` uklanja duplikate, `UNION ALL` ih čuva, `INTERSECT` vraća zajedničke redove, a `EXCEPT` izbacuje redove koji postoje u desnom rezultatu. Upareni upiti moraju imati isti broj kompatibilnih kolona.

---

## 9. Kreiranje tabela, ključevi i CRUD

```sql
PRAGMA foreign_keys = ON;

CREATE TABLE parents (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE CHECK (length(trim(name)) > 0)
);

CREATE TABLE children (
    id INTEGER PRIMARY KEY,
    parent_id INTEGER NOT NULL
        REFERENCES parents(id) ON DELETE CASCADE,
    note TEXT,
    CHECK (note IS NULL OR length(trim(note)) > 0)
);
```

`PRIMARY KEY` jedinstveno identifikuje red; `FOREIGN KEY` čuva relaciju; `NOT NULL`, `UNIQUE`, `CHECK` i `DEFAULT` izražavaju pravila. `NOT NULL` ne odbija `''`; `CHECK` koji evaluira u `NULL` ne odbija red. `UNIQUE` sam po sebi može dozvoliti više `NULL` vrednosti. SQLite strani ključ mora biti uključen na svakoj konekciji sa `PRAGMA foreign_keys = ON` pre transakcije; `PRAGMA foreign_keys;` proverava tu konekciju.

U običnoj rowid tabeli, tačan `INTEGER PRIMARY KEY` je alias za `rowid`. To se ne odnosi automatski na `INT PRIMARY KEY`, tekstualni ili složeni PK, niti `WITHOUT ROWID` tabelu. `AUTOINCREMENT` nije obavezan za većinu ID kolona i ima dodatni trošak. `CREATE TABLE IF NOT EXISTS` ne usklađuje postojeću šemu; nije migracija.

```sql
INSERT INTO parents (name) VALUES ('Example');

UPDATE parents
SET name = 'Renamed'
WHERE id = 1
RETURNING id, name;

DELETE FROM parents
WHERE id = 1
RETURNING id;
```

Navedite kolone u `INSERT`-u. Bez `WHERE`, `UPDATE` ili `DELETE` obuhvata sve redove. Pre izmene proveri ciljne redove pomoću istog predikata. `RETURNING` je podržan od SQLite 3.35.0; proveri verziju biblioteke koju stvarno koristi alat.

Upsert:

```sql
INSERT INTO parents (name)
VALUES ('Example')
ON CONFLICT(name) DO UPDATE SET name = excluded.name
RETURNING id, name;
```

Upsert zahteva odgovarajuće jedinstveno ograničenje/indeks. SQLite podržava UPSERT od 3.24.0, a `RETURNING` od 3.35.0.

`DELETE FROM table` uklanja redove; `DROP TABLE table` uklanja tabelu i njenu šemu. `DROP TABLE` nema `WHERE`. Koristi `CREATE`, `DROP`, `ALTER`, `INSERT`, `UPDATE` i `DELETE` samo u probnoj ili namenskoj bazi.

---

## 10. Transakcije

```sql
BEGIN;
UPDATE parents SET name = 'Temporary' WHERE id = 1;
SELECT id, name FROM parents WHERE id = 1;
ROLLBACK;
```

`BEGIN` započinje transakciju, `COMMIT` potvrđuje promene, a `ROLLBACK` odbacuje nepotvrđene izmene. Ne mešaj ih: nakon `COMMIT`-a `ROLLBACK` ne može vratiti prethodno stanje. Greška jedne naredbe ne mora automatski poništiti celu eksplicitnu transakciju; proveri stanje i po potrebi uradi `ROLLBACK`.

Za DDL vežbe otvori novu `:memory:` bazu. Ne učitavaj ponovo više setup skripti sa istim imenima tabela u već popunjenu konekciju.

---

## 11. Indeksi i pregled plana

```sql
CREATE INDEX invoices_customer_id_idx
ON invoices (CustomerId);

EXPLAIN QUERY PLAN
SELECT InvoiceId, Total
FROM invoices
WHERE CustomerId = 1
ORDER BY InvoiceDate;
```

Indeks može ubrzati filter, join ili sortiranje, ali zauzima prostor i povećava cenu upisa. SQLite planner može izabrati sekvencijalni prolaz kada je to jeftinije. Čitaj `EXPLAIN QUERY PLAN` kao opis pristupa, ne kao garanciju milisekundi. `ANALYZE` prikuplja statistike; od SQLite 3.46.0 `PRAGMA optimize` je preporučen put za ograničeno održavanje planner statistika.

---

## 12. Prozorske funkcije, JSON i FTS5

### Prozori i top-N

```sql
SELECT ArtistId, AlbumId, Title,
       ROW_NUMBER() OVER (
           PARTITION BY ArtistId
           ORDER BY Title, AlbumId
       ) AS album_number
FROM albums;
```

Prozorske funkcije zadržavaju pojedinačne redove, za razliku od `GROUP BY`. Česte su `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `LAG` i `LEAD`. Proveri tie-breaker, `PARTITION BY` i okvir prozora; SQLite podržava window funkcije od 3.25.0.

---

### JSON

```sql
SELECT json_valid('{"status":"paid"}') AS valid_json,
       json_extract('{"status":"paid"}', '$.status') AS status;
```

JSON funkcije mogu biti izostavljene pri specijalnom build-u. U uobičajenim build-ovima uključene su po podrazumevanom ponašanju od SQLite 3.38.0; proveri `SELECT sqlite_version();` i samu funkciju.

---

### FTS5

```sql
CREATE VIRTUAL TABLE documents_fts USING fts5(title, body);

SELECT rowid, title
FROM documents_fts
WHERE documents_fts MATCH 'database indexing';
```

FTS5 je virtualna tabela za tekstualnu pretragu; proveri da ga build podržava pre pravljenja šeme. Za pretraživ tekst i normalne relacijske podatke često su potrebne odvojene tabele i održavanje indeksa.

---

## 13. Uvoz, izvoz i CLI izlaz

```text
.headers on
.mode csv
.once output.csv
SELECT ArtistId, Name FROM artists ORDER BY ArtistId LIMIT 20;
```

`.once` preusmerava izlaz jedne naredbe; `.output file` ostaje aktivan dok ga ne vratiš sa `.output stdout`. Obe komande pišu poseban fajl čak i kada je baza `-readonly`; mogu prepisati postojeći izlaz. CSV izvoz upita nije backup cele baze.

Za CSV uvoz:

```text
.mode csv
.import --csv --skip 1 input.csv staging_table
```

Sintaksa i ponašanje `.import` zavise od SQLite CLI verzije i toga da li tabela već postoji. Uvezi u staging/probnu tabelu, proveri kolone, zaglavlje, redove i tipove, pa tek onda prenesi odobrene podatke. Ne pokreći import nad izvornom ili produkcionom bazom.

---

## 14. Backup, integritet i održavanje

| Komanda                     | Namena                                                                                         |
| --------------------------- | ---------------------------------------------------------------------------------------------- |
| `.dump`                     | Čitljiva SQL tekstualna reprezentacija šeme i podataka; može biti velika.                      |
| `.backup new_copy.db`       | SQLite backup u zasebnom fajlu baze.                                                           |
| `.restore backup.db`        | Učitava SQLite backup u trenutno otvorenu bazu; proveri cilj pre upotrebe.                     |
| `.recover`                  | Pokušava oporavak iz oštećenog fajla; izlaz tretiraj kao novu oporavljenu kopiju i proveri ga. |
| `PRAGMA integrity_check;`   | Temeljna provera integriteta; očekivani uspeh je `ok`.                                         |
| `PRAGMA quick_check;`       | Brža, manje temeljna provera.                                                                  |
| `PRAGMA foreign_key_check;` | Vraća redove koji krše FK pravila; bez redova nema prijavljene povrede.                        |
| `PRAGMA optimize;`          | Ograničena preporučena optimizacija planner statistika.                                        |
| `VACUUM;`                   | Prepisuje/kompaktira fajl; zahteva prostor i ne pokreće se nad pogrešnim ciljem.               |

`.dump` nije isto što i `.backup`: prvi je SQL tekst koji se vraća u novu praznu bazu preko `.read`; drugi je kopija u SQLite formatu. `.restore` nije bezbedan način za vraćanje preko postojeće baze bez razumevanja cilja. Backup testiraj kroz restore u zasebnu novu bazu.

Za podešavanja:

```sql
PRAGMA foreign_keys;
PRAGMA database_list;
PRAGMA journal_mode;
PRAGMA user_version;
```

`PRAGMA foreign_keys` je podešavanje konekcije; `PRAGMA user_version` može da čuva broj migracije; `journal_mode` utiče na transakcioni/locking režim. `PRAGMA journal_mode = WAL;` menja trajni režim baze i ne pokreći ga nad referentnom ili nepoznatom bazom bez uputstva. U WAL režimu ne kopiraj otvorenu bazu ručnim kopiranjem samo glavnog fajla; koristi SQLite backup API ili `.backup`.

---

## 15. Brze razlike u odnosu na PostgreSQL

| Tema               | SQLite                                                            | PostgreSQL                                                            |
| ------------------ | ----------------------------------------------------------------- | --------------------------------------------------------------------- |
| Program            | Ugrađena biblioteka; `sqlite3` CLI je klijent/fasada nad njom.    | Zaseban server; `psql` je mrežni/socket klijent.                      |
| Baza               | Najčešće jedan fajl, otvoren kao `main`.                          | Baza u klasteru; jedna obična sesija radi nad jednom izabranom bazom. |
| Više baza          | `ATTACH DATABASE ... AS alias` u istoj konekciji.                 | `\connect db` menja aktivnu bazu; nije `ATTACH`.                      |
| SQL meta-komande   | Dot-komande `.tables`, `.schema`, `.read`.                        | `psql` komande `\dt`, `\d`, `\i`.                                     |
| Tipovi             | Fleksibilan tip afinitet; posebni SQLite slučajevi sa `rowid`.    | Strogo tipizovane kolone; `IDENTITY`, `BOOLEAN`, `timestamptz`.       |
| Tekstualni obrasci | `LIKE`, SQLite `GLOB`, kolacije.                                  | `LIKE`, `ILIKE`, `SIMILAR TO`, regex; nema SQLite `GLOB`.             |
| Foreign keys       | Proveri da je `PRAGMA foreign_keys` uključen na svakoj konekciji. | Server sprovodi FK ograničenja.                                       |
| Backup             | `.dump` SQL tekst ili `.backup` SQLite fajl.                      | `pg_dump` logički dump; fizički backup je odvojen postupak.           |

Prenosivi koncepti su `SELECT`, filteri, joins, grupisanje, ključevi, ograničenja i transakcije. Proveri sintaksu, tipove, `NULL`, sortiranje, kolacije, funkcije, concurrency i alate pri prelasku na drugi DBMS.

---

## 16. Veza sa SQLAlchemy 2.0

SQLAlchemy povezuje aplikaciju sa SQLite fajlom preko DB-API drajvera i URL putanje. CLI i aplikacija moraju razrešiti istu putanju da bi videli isti fajl; isti naziv u različitim direktorijumima znači različite baze. `ATTACH` i `PRAGMA foreign_keys` važe za pojedinačnu SQLite konekciju, zato aplikacija sa pool-om mora ih podesiti na svakoj relevantnoj konekciji. U Python-u vrednosti šalji parametrima, ne sastavljaj SQL konkatenacijom teksta.

---

## 17. Kontrolna lista

1. Da li sam u terminalu, SQLite CLI-ju, SQLTools-u ili Python kodu?
2. Da li sam proverio punu putanju sa `.databases`?
3. Da li koristim izvornu ili radnu kopiju, i da li je konekcija read-only?
4. Ako sam uradio `ATTACH`, da li je i priključena baza otvorena sa `mode=ro`?
5. Da li `NULL`, duplikati, redosled i broj redova menjaju tumačenje rezultata?
6. Pre `UPDATE`/`DELETE`/`DROP`: da li sam pregledao cilj i koristim li probnu bazu/transakciju?
7. Da li je feature dostupan u verziji SQLite biblioteke koju koristi ovaj klijent?
8. Da li izvoz/backup piše u novo odredište koje ne prepisuje važan fajl?

---

## Izvori za dalje čitanje

- [SQLite kurs — redosled svih oblasti](../README.md)
- [SQLite oblast 00 — uvod](./README.md)
- [SQLite oblast 01 — `sqlite3` komande](../01_some_basic_sql_commands/README.md)
- [SQLite CLI vežbe](../playground/cli/README.md)
- [SQLite i PostgreSQL: prenosivi SQL](../../sql_fundamentals_sqlite_to_postgresql/README.md)
- [Zvanična SQLite dokumentacija](https://sqlite.org/docs.html)
- [SQLite command-line shell](https://sqlite.org/cli.html)
- [SQLite SQL jezik](https://sqlite.org/lang.html)
- [SQLite tipovi podataka](https://sqlite.org/datatype3.html)
- [SQLite foreign keys](https://sqlite.org/foreignkeys.html)
- [SQLite window funkcije](https://sqlite.org/windowfunctions.html)
- [SQLite JSON funkcije](https://sqlite.org/json1.html)
- [SQLite FTS5](https://sqlite.org/fts5.html)
- [SQLite backup API](https://sqlite.org/backup.html)
- [SQLite WAL](https://sqlite.org/wal.html)

---
