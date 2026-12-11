# SQLite Cheatsheet — Senior

Ovaj vodič je napredni referentni pregled celog SQLite kursa: od povezivanja i semantike upita do modelovanja šeme, konkurentnosti, indeksa, migracija, pretrage, backup-a i povezivanja sa SQLAlchemy 2.0. Namenjen je proveri odluka, ograničenja i rubnih slučajeva, a ne učenju napamet izolovanih komandi; osnovni pregled nalazi se u [junior cheatsheet-u](./sqlite_cheatsheet_junior.md).

SQLite je ugrađena baza: aplikacija koristi SQLite biblioteku koja čita i menja fajl baze, dok je `sqlite3` CLI samo jedan od klijenata. To menja način razmišljanja o putanjama, konekcijama, konkurentnosti i backup-u u odnosu na serverski PostgreSQL. Za izmene šeme i podataka koristi namensku probnu bazu ili `:memory:`, a izvornu Chinook i Brightwater bazu čuvaj kao neizmenjive reference.

---

## 1. Proveri okruženje i mogućnosti biblioteke

SQLite CLI, Python `sqlite3` i SQLite ekstenzija u VS Code-u mogu koristiti različite SQLite biblioteke. Proveri verziju baš u procesu koji izvršava upit; `sqlite3 --version` potvrđuje samo CLI biblioteku, dok Python prikazuje verziju povezane SQLite biblioteke:

```bash
sqlite3 --version
.venv/bin/python -c "import sqlite3; print(sqlite3.sqlite_version)"
```

```sql
SELECT sqlite_version();
PRAGMA compile_options;
```

Verzija nije uvek dovoljna za zaključak da je opcionalna funkcija dostupna: podrška može zavisiti od načina na koji je biblioteka izgrađena. Proveri konkretnu funkciju ili ekstenziju u probnoj konekciji, na primer `json_valid()` za JSON ili privremenu FTS5 tabelu za FTS5.

| Mogućnost                                          | Uvedena u SQLite | Napomena                                                                        |
| -------------------------------------------------- | ---------------: | ------------------------------------------------------------------------------- |
| UPSERT (`ON CONFLICT ... DO UPDATE`)               |           3.24.0 | Potreban je odgovarajući jedinstveni indeks ili ograničenje.                    |
| Prozorske funkcije                                 |           3.25.0 | Planiraj i proveri tie-breaker, particiju i okvir.                              |
| `ALTER TABLE ... DROP COLUMN`                      |           3.35.0 | Ograničenja, indeksi i zavisni objekti mogu onemogućiti izmenu.                 |
| `RETURNING`                                        |           3.35.0 | Rezultat se vraća klijentu; nije zamena za `RETURNING` u CTE-u drugih DBMS-ova. |
| `STRICT` tabele                                    |           3.37.0 | Dozvoljeni nazivi tipova su `INT`, `INTEGER`, `REAL`, `TEXT`, `BLOB` i `ANY`.   |
| JSON funkcije ugrađene po podrazumevanom ponašanju |           3.38.0 | Mogu biti izostavljene posebnim build-om.                                       |
| SQLite JSONB funkcije                              |           3.45.0 | SQLite-ov interni format nije kompatibilan sa PostgreSQL `jsonb`.               |
| FTS5                                               |            3.9.0 | Može biti isključen pri izgradnji; proveri podršku pre upotrebe.                |

---

## 2. Razdvoji terminal, CLI, SQL i `PRAGMA`

Shell komande se pokreću u terminalu, dot-komande obrađuje `sqlite3` CLI, SQL izvršava SQLite biblioteka, a `PRAGMA` je SQLite-specifična SQL sintaksa. SQLTools upitnik prima SQL, ne CLI komande kao `.tables`, `.read` ili `.backup`.

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
sqlite3 :memory:
```

U interaktivnom CLI-ju proveri otvorenu bazu, podesi pregled i učitaj samo pregledanu skriptu:

```text
.databases
.tables
.schema albums
.headers on
.mode column
.nullvalue NULL
.timer on
.timeout 5000
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.sql
```

Za skripte bez interaktivnog prompta koristi batch režim i zaustavljanje na grešci:

```bash
sqlite3 -batch -bail -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db \
  "SELECT ArtistId, Name FROM artists ORDER BY ArtistId LIMIT 5;"
```

`-readonly` štiti otvorenu glavnu bazu, ali nije sandbox za fajl sistem: `.once`, `.output`, backup komande i druge putanje mogu pisati izvan baze. Proveri `.databases`, sadržaj svakog `.read` fajla i ciljnu putanju pre izvršavanja. `.read` pokreće ceo fajl u trenutnoj konekciji, uključujući ugnježdene `.read` komande.

---

## 3. Razumi skladištenje, tipove i identitete

U običnoj SQLite tabeli, deklarisani tip najčešće određuje afinitet kolone, a ne strogo ograničenje tipa svake vrednosti. `STRICT` tabela proverava sačuvane vrednosti prema deklarisanom tipu i zato je dobar izbor za nov model podataka kada odgovara zahtevima aplikacije; `DATE`, `BOOLEAN` i `VARCHAR(100)` nisu dozvoljeni nazivi tipa u `STRICT` tabeli. Datum se obično skladišti kao ISO 8601 tekst, ceo broj ili realan broj, a boolean kao `0`/`1`.

```sql
CREATE TABLE payments (
    payment_id INTEGER PRIMARY KEY,
    amount REAL NOT NULL CHECK (amount >= 0),
    is_refunded INTEGER NOT NULL DEFAULT 0 CHECK (is_refunded IN (0, 1)),
    created_at TEXT NOT NULL
) STRICT;
```

`INTEGER PRIMARY KEY` u rowid tabeli je alias za 64-bitni `rowid`; `INT PRIMARY KEY` nije isti specijalni slučaj. `AUTOINCREMENT` sprečava ponovnu upotrebu ranijih rowid vrednosti, ali dodaje praćenje i trošak, ne garantuje neprekinute brojeve i najčešće nije potreban. `WITHOUT ROWID` uklanja rowid skladištenje i može odgovarati tabelama čiji je prirodni primarni ključ složen ili nije ceo broj; proveri implikacije za upite i povezani kod pre izbora.

`CHECK` odbija red samo kada izraz evaluira u nulu; rezultat `NULL` prolazi. Kombinuj ga sa `NOT NULL` kada je vrednost obavezna. `UNIQUE` u SQLite-u prihvata više `NULL` vrednosti, pa jedinstvenost opcionih vrednosti nije isto što i obavezna jedinstvenost.

```sql
CREATE TABLE users (
    user_id INTEGER PRIMARY KEY,
    email TEXT UNIQUE,
    display_name TEXT NOT NULL CHECK (length(trim(display_name)) > 0),
    age INTEGER CHECK (age IS NULL OR age >= 0)
);
```

Prazan tekst `''` nije `NULL`, a `0` nije `FALSE` u svakoj aplikacionoj konvenciji. Eksplicitno proveri prazne vrednosti, opseg i format; `CHECK` nije mehanizam za validaciju međurednih pravila niti zamena za ograničenja stranog ključa.

---

## 4. Očuvaj relacije i proveri strane ključeve

SQLite strani ključevi mogu biti isključeni na konekciji. Uključi ih odmah pri otvaranju svake konekcije i pre početka transakcije; promena `PRAGMA foreign_keys` unutar aktivne transakcije nema željeni efekat. Ne pretpostavljaj da ih je uključio CLI, SQLAlchemy ili druga aplikacija.

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;
PRAGMA foreign_key_check;
```

Strani ključ treba da upućuje na primarni ključ ili odgovarajući jedinstveni ključ roditeljske tabele. Indeksiraj kolone stranog ključa u detetu kada upiti i brisanja/izmene roditelja to zahtevaju. Pravila `ON DELETE` i `ON UPDATE` su deo modela, ne kozmetika; `CASCADE` može obrisati više redova nego što se očekuje ako je veza pogrešno definisana.

```sql
CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES customers(CustomerId)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

CREATE INDEX orders_customer_id_idx ON orders(customer_id);
```

M:N veza se modeluje povezničkom tabelom čiji strani ključevi obično čine složeni primarni ključ. Odvoji integritet koji garantuju ograničenja od poslovnog pravila koje zahteva najmanje jedan povezani red; običan strani ključ ne može garantovati da svaki roditelj ima dete.

---

## 5. Piši upite sa determinističkom semantikom

Logički se upit filtrira kroz `FROM`/`JOIN`, `WHERE`, grupisanje i agregate, `HAVING`, projekciju, uklanjanje duplikata, sortiranje i ograničavanje rezultata. To je koristan model za razumevanje aliasa, agregata i filtera, ali nije obećanje o redosledu fizičkog izvršavanja; planner bira plan koji smatra jeftinim.

```sql
SELECT c.CustomerId,
       c.FirstName,
       SUM(i.Total) AS lifetime_total
FROM customers AS c
JOIN invoices AS i ON i.CustomerId = c.CustomerId
WHERE i.InvoiceDate >= '2025-01-01'
GROUP BY c.CustomerId, c.FirstName
HAVING SUM(i.Total) > 100
ORDER BY lifetime_total DESC, c.CustomerId
LIMIT 20;
```

U SQLite-u, kao i u SQL-u uopšte, redosled nije garantovan bez `ORDER BY`. Za stabilnu stranicu dodaj jedinstveni tie-breaker, najčešće primarni ključ; `LIMIT`/`OFFSET` bez takvog redosleda može vratiti različite redove. Kod velikih ili promenljivih tabela razmotri keyset paginaciju preko poslednje sortirane vrednosti i jedinstvenog ključa umesto sve većeg `OFFSET`-a.

SQLite prihvata agregatni upit sa kolonom koja nije ni grupisana ni agregirana, ali njena vrednost može doći iz neodređenog reda grupe. Ne koristi takav „bare column“ obrazac kao zamenu za determinističko rangiranje. PostgreSQL ga uobičajeno odbija, pa ovaj obrazac narušava prenosivost.

`COUNT(*)` broji redove, `COUNT(column)` preskače `NULL`, a `COUNT(DISTINCT column)` broji različite nenull vrednosti. `SUM()` nad praznim skupom vraća `NULL`; SQLite `total()` vraća `0.0`, ali je SQLite-specifičan. `AVG()` ignoriše `NULL`, a celobrojni zbir može preći opseg 64-bitnog integer-a.

Spajanje dve relacije jedan-prema-više umnožava redove pre agregacije. Ako računaš roditeljske iznose nakon spajanja sa više tabela deteta, proveri da svaka tabela ne umnožava već izračunate iznose; često je ispravno prvo agregirati svaku relaciju u CTE-u, a zatim spojiti rezultate.

```sql
WITH invoice_totals AS (
    SELECT CustomerId, SUM(Total) AS total_amount
    FROM invoices
    GROUP BY CustomerId
),
support_totals AS (
    SELECT CustomerId, COUNT(*) AS support_count
    FROM support_cases
    GROUP BY CustomerId
)
SELECT c.CustomerId,
       COALESCE(i.total_amount, 0) AS total_amount,
       COALESCE(s.support_count, 0) AS support_count
FROM customers AS c
LEFT JOIN invoice_totals AS i ON i.CustomerId = c.CustomerId
LEFT JOIN support_totals AS s ON s.CustomerId = c.CustomerId;
```

---

## 6. Obradi `NULL`, tekst, brojeve i datume eksplicitno

SQL logika uključuje `TRUE`, `FALSE` i `UNKNOWN`; `WHERE` zadržava samo `TRUE`. Za proveru koristi `IS NULL`/`IS NOT NULL`, a ne `= NULL`. Pazi na `NOT IN`: ako podupit vrati makar jedan `NULL`, poređenje može postati `UNKNOWN` i izbaciti neočekivano sve redove. Za anti-join je često robusniji `NOT EXISTS`.

```sql
SELECT c.CustomerId
FROM customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM invoices AS i
    WHERE i.CustomerId = c.CustomerId
);
```

Kolacija `NOCASE` i podrazumevano poređenje `LIKE` ne daju potpunu Unicode case-folding semantiku; njihovo ponašanje je naročito ograničeno za slova van ASCII opsega. Ne zaključuj da dve Unicode vrednosti poređene kao jednake zato što izgledaju isto. Ako su internacionalizovana pretraga ili sortiranje zahtev, izaberi i testiraj odgovarajuću kolaciju/normalizaciju, ili koristi DBMS funkcionalnost namenjenu tom slučaju.

SQLite nema poseban tip datuma/vremena. Za tekstualno poređenje koristi dosledan ISO format i timezone; ne mešaj lokalno vreme, UTC, različite preciznosti i zapise sa različitim offset-ima bez normalizacije. `date()`, `time()`, `datetime()`, `unixepoch()` i `strftime()` služe za parsiranje/formatiranje, ali izrazi nad kolonom mogu otežati korišćenje običnog indeksa.

```sql
SELECT date('now') AS today_utc,
       datetime('now') AS current_time_utc,
       strftime('%Y-%m', InvoiceDate) AS invoice_month
FROM invoices;
```

Za interval dana koristi poluotvoreni opseg `[početak, sledeći početak)` umesto poređenja sa poslednjom sekundom dana:

```sql
SELECT InvoiceId, InvoiceDate
FROM invoices
WHERE InvoiceDate >= '2025-03-01'
  AND InvoiceDate <  '2025-04-01';
```

`LIKE` koristi `%` za niz znakova i `_` za jedan znak; `GLOB` je SQLite-specifičan obrazac. U obrascima sa korisničkim unosom pažljivo tretiraj wildcard znakove i koristi `ESCAPE` kada tražiš doslovni `%` ili `_`. Parametrizovan upit sprečava SQL injection, ali sam po sebi ne pretvara wildcard u doslovni znak.

---

## 7. Povezuj podupite, CTE i skupovne operacije

`EXISTS` proverava da li podupit vraća bar jedan red i ne zahteva da izabereš vrednost koja bi se koristila; korelisani podupit može se ponoviti za svaki red spoljnog upita, pa proveri plan i indeksirane korelacione kolone. `IN` je pregledan za male liste, ali posebnu pažnju zahteva ako rezultat može sadržati `NULL`.

CTE (`WITH`) imenuje međurezultat i olakšava rastavljanje upita na proverljive korake; nije automatski trajna tabela niti u svakoj verziji obavezno fizički materijalizovan rezultat. `WITH RECURSIVE` izražava hijerarhiju ili graf, ali mora imati uslov zaustavljanja i strategiju za sprečavanje beskonačnih ciklusa.

`UNION` uklanja duplikate, dok `UNION ALL` čuva sve redove i obično izbegava taj dodatni rad. `INTERSECT` vraća zajedničke redove, a `EXCEPT` uklanja redove prisutne u desnom skupu. Svaka grana mora vratiti isti broj kompatibilnih kolona; `ORDER BY` na kraju sortira objedinjeni rezultat, ne samo poslednju granu.

U `LEFT JOIN`-u filter nad desnom tabelom u `WHERE` klauzuli uklanja redove bez poklapanja i često menja efektivno ponašanje u `INNER JOIN`. Ako uslov određuje koja desna strana sme da se spoji, stavi ga u `ON`; koristi `WHERE` kada želiš da odbaciš ceo red rezultata.

---

## 8. Menjaj šemu namerno

`CREATE TABLE IF NOT EXISTS` sprečava određenu grešku pri kreiranju, ali ne proverava niti usklađuje postojeće kolone, ograničenja ili indekse. Tretiraj promenu šeme kao migraciju sa očekivanom početnom verzijom, a ne kao ponovljivo „setup“ dugme.

SQLite podržava ograničen skup direktnih `ALTER TABLE` izmena; podrška zavisi od verzije, podataka, ograničenja i zavisnih objekata. Za promenu koja zahteva rebuild obično se kreira nova tabela, kopiraju i transformišu odobreni redovi, zamene tabele, pa ponovo kreiraju indeksi, triggeri i pogledi. Pre zamene utvrdi sve zavisnosti i potvrdi očuvanje podataka i stranih ključeva.

```sql
CREATE INDEX invoices_customer_date_idx
ON invoices(CustomerId, InvoiceDate);

CREATE UNIQUE INDEX users_normalized_email_uq
ON users(lower(email))
WHERE email IS NOT NULL;
```

`CHECK` je pogodan za pravila unutar jednog reda, ne za agregat nad drugim redovima. `DEFAULT` se koristi kada se vrednost izostavi, ne kao trigger koji prepisuje eksplicitni `NULL`. Indeks ili jedinstveno ograničenje treba da odgovara stvarnom poslovnom pravilu; ne dodaj indekse nasumično.

---

## 9. Primeni DML bez neželjenih posledica

Pre `UPDATE` ili `DELETE`, pokreni isti `WHERE` uslov u `SELECT`-u i potvrdi opseg redova. Unutar transakcije izvrši izmene, pregledaj rezultat i tek onda uradi `COMMIT`; koristi `ROLLBACK` kada rezultat nije očekivan.

```sql
BEGIN IMMEDIATE;

SELECT InvoiceId, Total
FROM invoices
WHERE InvoiceDate < '2020-01-01';

UPDATE invoices
SET Total = 0
WHERE InvoiceDate < '2020-01-01'
RETURNING InvoiceId, Total;

ROLLBACK;
```

`ON CONFLICT ... DO UPDATE` je preferirani UPSERT kada želiš eksplicitnu politiku za tačno određeni jedinstveni ključ. `excluded.column` predstavlja vrednost koja je pokušala da se unese. `INSERT OR REPLACE` nije običan `UPDATE`: konflikt može ukloniti postojeći red i ubaciti novi, sa posledicama po ključeve, trigere i povezane podatke. `INSERT OR IGNORE` može prikriti više vrsta problema nego što je nameravano; ciljaj konfliktno ograničenje.

`UPDATE FROM` je dostupan od SQLite 3.33.0; obezbedi da izvorni skup daje najviše jedan red za svaki ciljni red, inače izbor vrednosti za ažuriranje nije pouzdana poslovna logika. `RETURNING` je dostupan od 3.35.0, ali redosled vraćenih redova nije garantovan. U SQLite-u se `RETURNING` rezultati vraćaju klijentu i ne mogu se koristiti kao podupit/CTE kao u nekim drugim DBMS-ovima.

U aplikaciji uvek veži vrednosti parametarski. Parametri ne mogu da zamene identifikatore tabele ili kolone; dinamičke identifikatore biraj iz eksplicitne dozvoljene liste, nikad iz sirovog korisničkog teksta.

---

## 10. Upravljaј transakcijama i konkurentnim pristupom

Podrazumevani `BEGIN` je `BEGIN DEFERRED`: transakcija počinje stvarnim pristupom, a pokušaj prelaska iz čitanja u pisanje kasnije može naići na konkurentnog pisca. `BEGIN IMMEDIATE` pokušava da rezerviše pravo pisanja na početku i korisno je kada je poznato da transakcija menja podatke; ranije prijavljuje zauzetu bazu, ali ne stvara više istovremenih pisaca.

```sql
BEGIN IMMEDIATE;
UPDATE inventory
SET quantity = quantity - 1
WHERE item_id = 42
  AND quantity > 0
RETURNING quantity;
COMMIT;
```

SQLite serializuje pisanja: u datom trenutku samo jedan writer menja bazu, čak i u WAL režimu. WAL dozvoljava čitaocima i piscu da češće rade paralelno, ali ne uklanja ograničenje jednog pisca. Kratke transakcije, indeksirani predikati i obrada greške `SQLITE_BUSY`/`SQLITE_BUSY_SNAPSHOT` važniji su od pokušaja da se SQLite koristi kao višepisački server.

```sql
PRAGMA journal_mode = WAL;
PRAGMA busy_timeout = 5000;
PRAGMA wal_checkpoint(PASSIVE);
```

WAL uvodi prateće fajlove `-wal` i `-shm`; dugoživeći čitaoci mogu odložiti checkpoint i omogućiti rast WAL fajla. Ne kopiraj otvorenu WAL bazu ručnim kopiranjem samo `.db` fajla; koristi SQLite backup API, `.backup` ili drugi dokumentovan, konzistentan postupak. Promena `journal_mode` i `synchronous` utiče na operativno ponašanje i trajnost, zato ne menjaj te PRAGMA postavke bez zahteva i razumevanja kompromisa.

SQLite ne podržava ugnježdene `BEGIN` transakcije. Za ugnježdene jedinice rada koristi `SAVEPOINT`, `ROLLBACK TO` i `RELEASE`; uvek oslobodi ili poništi savepoint u skladu sa tokom greške.

```sql
BEGIN;
SAVEPOINT update_one;
UPDATE inventory SET quantity = quantity - 1 WHERE item_id = 42;
ROLLBACK TO update_one;
RELEASE update_one;
COMMIT;
```

Postavi `busy_timeout` na svakoj relevantnoj konekciji ili obradi zauzetost retry politikom sa ograničenim brojem pokušaja i pauzom. Ne ponavljaj slepo transakciju koja je možda delimično završila spoljašnju sporednu radnju; SQLite može vratiti stanje baze, ali ne može poništiti e-poštu, HTTP poziv ili promenu drugog sistema.

---

## 11. Dizajniraj indekse prema upitu

Indeks je struktura za brže pronalaženje i sortiranje, uz cenu prostora i dodatnog rada pri svakom `INSERT`, `UPDATE` ili `DELETE`. Složeni B-tree indeks najkorisniji je kada predikat i redosled upita odgovaraju njegovom levom prefiksu; `(CustomerId, InvoiceDate)` može koristiti upit koji filtrira po `CustomerId`, ali nije isto što i indeks samo nad `InvoiceDate`.

```sql
CREATE INDEX invoices_customer_date_idx
ON invoices(CustomerId, InvoiceDate DESC);

EXPLAIN QUERY PLAN
SELECT InvoiceId, InvoiceDate, Total
FROM invoices
WHERE CustomerId = 42
ORDER BY InvoiceDate DESC
LIMIT 20;
```

U `EXPLAIN QUERY PLAN` prepoznaj grubo `SEARCH` naspram `SCAN`, korišćeni indeks, pokrivanje indeksom i privremene B-tree strukture za `ORDER BY`, `GROUP BY` ili `DISTINCT`. Tekst plana je dijagnostički prikaz koji se može menjati između verzija; nemoj u aplikaciji parsirati njegov tekst niti zaključiti vreme izvršavanja samo iz jedne linije.

Pokrij samo kolone potrebne za čest upit kada prostor i trošak upisa to opravdavaju. Parcijalni indeks sadrži samo redove koji zadovoljavaju njegov `WHERE`; expression indeks može podržati predikat nad istim izrazom. Planner mora moći da dokaže da je predikat upita kompatibilan sa uslovom indeksa, zato proveri stvarni plan.

```sql
CREATE INDEX active_orders_customer_idx
ON orders(customer_id, created_at)
WHERE status = 'active';

CREATE INDEX users_lower_email_idx
ON users(lower(email));
```

Predikat poput `date(created_at) = ...` ili `lower(email) = ...` može sprečiti korišćenje običnog indeksa nad sirovom kolonom; razmotri poluotvoreni opseg, expression index ili normalizovanu kolonu. `ANALYZE` prikuplja statistike, a `PRAGMA optimize` je preporučen rutinski način da SQLite proceni ograničenu optimizaciju statistika. SQLite 3.46+ automatski primenjuje ograničenja analize radi efikasnog rada i na velikim bazama.

---

## 12. Koristi prozore, JSON i FTS5 svesno

Prozorska funkcija izračunava vrednost nad grupom povezanih redova, a ne sažima ih u jedan red kao agregat uz `GROUP BY`. `ROW_NUMBER()` daje jedinstven redni broj, `RANK()` ostavlja praznine posle izjednačenja, `DENSE_RANK()` ne ostavlja praznine, a `NTILE(n)` deli redove u približno jednake grupe. Ako rezultat mora biti ponovljiv, dodaj jedinstven tie-breaker u `ORDER BY` prozora.

```sql
SELECT CustomerId,
       InvoiceId,
       InvoiceDate,
       Total,
       SUM(Total) OVER (
           PARTITION BY CustomerId
           ORDER BY InvoiceDate, InvoiceId
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_total
FROM invoices;
```

Kod agregatnih prozora navedi okvir eksplicitno kada očekuješ fizički red po red. Podrazumevani `RANGE` okvir uključuje peers sa istim vrednostima sortiranja i može dati drugačiji rezultat od `ROWS`. `LAG`/`LEAD` daju susednu vrednost unutar particije, a ne vremenski interval; vremensko poređenje mora biti posebno izraženo.

SQLite JSON funkcije čitaju i menjaju JSON vrednosti, ali JSON nije poseban SQL tip. Validiraj tekst, koristi `json_extract()` za izdvajanje i razmotri generisanu kolonu ili expression index za često filtrirano polje. SQLite JSONB je interna binarna reprezentacija uvedena u SQLite 3.45; ne šalji je kao da je PostgreSQL `jsonb` i ne oslanjaj se na njen interni format u aplikaciji.

```sql
CREATE TABLE events (
    event_id INTEGER PRIMARY KEY,
    payload TEXT NOT NULL CHECK (json_valid(payload)),
    event_type TEXT GENERATED ALWAYS AS (
        json_extract(payload, '$.type')
    ) VIRTUAL
);

CREATE INDEX events_type_idx ON events(event_type);
```

FTS5 je virtualna tabela za pretragu teksta, odvojena od normalizovanih relacijskih tabela. Kod external-content FTS tabele aplikacija ili triggeri moraju održavati indeks u skladu sa izvornom tabelom; provera rezultata sama ne sinhronizuje indeks. FTS5 `MATCH` ima svoju sintaksu za izraze, a `bm25()` vraća rang u kojem niža vrednost znači bolji rezultat; veće skupove proveri sa `ORDER BY rank` ili odgovarajućim `bm25()` obrascem.

```sql
CREATE VIRTUAL TABLE documents_fts
USING fts5(title, body);

SELECT rowid, title, bm25(documents_fts) AS score
FROM documents_fts
WHERE documents_fts MATCH 'database AND indexing'
ORDER BY score
LIMIT 20;
```

Parametrizacija `MATCH` predikata sprečava SQL injection, ali ne uklanja FTS operatore iz sadržaja pretrage. Ako aplikacija traži doslovni unos umesto izraza, posebno definiši escaping i poslovnu semantiku upita.

---

## 13. Uvezi i izvezi podatke bez gubitka kontrole

CLI `.import` je alat za učitavanje, ne validacija poslovnih pravila. Uvezi CSV u staging tabelu sa eksplicitno pregledanim kolonama, proveri zaglavlje, broj redova, prazne vrednosti, duplikate i tipove, pa tek zatim kopiraj prihvaćene redove u ciljnu tabelu unutar kontrolisane transakcije.

```text
.mode csv
.import --csv --skip 1 input.csv staging_import
```

`.once` i `.output` preusmeravaju CLI izlaz u fajl, dok `.mode csv` određuje oblik izlaza. Izvoz rezultata upita nije backup baze i može prepisati fajl na odredišnoj putanji. CSV je format razmene, ne potpuna reprezentacija SQLite šeme, tipova i ograničenja.

| Postupak                | Šta dobijaš                                           | Glavno ograničenje                                       |
| ----------------------- | ----------------------------------------------------- | -------------------------------------------------------- |
| `.dump`                 | SQL tekst koji možeš pregledati i učitati u novu bazu | Nije isto što i binarna kopija i može biti veliki fajl.  |
| `.backup`               | Konzistentnu SQLite kopiju baze                       | Proveri ciljni fajl i testiraj restore odvojeno.         |
| `VACUUM INTO 'copy.db'` | Novu kompaktnu kopiju baze                            | Zahteva prostor i ciljni fajl ne sme već postojati.      |
| CSV/JSON izvoz          | Prenos podataka određenog upita                       | Ne čuva automatski šemu, ograničenja, indekse i trigere. |

Backup nije završen dok restore nije testiran u zasebnu novu bazu i dok provera integriteta nije prošla. Za otvorenu WAL bazu koristi SQLite-ov backup mehanizam; ne uklanjaj niti kopiraj `-wal`/`-shm` fajlove dok konekcije mogu da ih koriste.

---

## 14. Administriraj, proveri i održavaj bazu

```sql
PRAGMA quick_check;
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA page_count;
PRAGMA freelist_count;
PRAGMA journal_mode;
PRAGMA user_version;
```

`quick_check` je brža provera; `integrity_check` je temeljitija provera strukture; `foreign_key_check` prijavljuje relacione povrede. Nijedna provera ne zamenjuje test restore-a i poslovnu validaciju očekivanih podataka. `PRAGMA user_version` je jedan integer koji aplikacija može koristiti za trenutnu verziju šeme, ali ne čuva sam istoriju migracija.

`VACUUM` prepisuje bazu radi vraćanja slobodnog prostora i reorganizacije; traži dodatni disk prostor i ne može se pokrenuti unutar aktivne transakcije. Za tabele bez eksplicitnog aliasa `INTEGER PRIMARY KEY`, `VACUUM` može promeniti interne `rowid` vrednosti, zato ne koristi skrivene rowid vrednosti kao trajni poslovni identitet.

`PRAGMA optimize` pomaže planner-u da ažurira korisne statistike. `wal_checkpoint` upravlja prebacivanjem WAL sadržaja prema glavnoj bazi; ne pokreći `TRUNCATE` checkpoint rutinski bez razumevanja aktivnih čitalaca i upisa. `.recover` je pokušaj spasavanja iz oštećenog fajla, a njegov izlaz tretiraj kao novu bazu koju moraš proveriti, ne kao dokaz da su svi podaci oporavljeni.

---

## 15. Verzije šeme i migracije

Svaka migracija treba da proveri očekivanu početnu verziju, izvrši promenu u kontrolisanoj transakciji, potvrdi rezultat i tek zatim zabeleži novu verziju. Za jednostavan projekat `PRAGMA user_version` može biti marker, ali u višekorisničkoj aplikaciji migracije obično zahtevaju centralni redosled i evidenciju ko ih je primenio.

```sql
PRAGMA user_version;
BEGIN IMMEDIATE;

CREATE TABLE IF NOT EXISTS migration_example (
    migration_id INTEGER PRIMARY KEY,
    applied_at TEXT NOT NULL
);

PRAGMA user_version = 1;
COMMIT;
```

Nemoj slepo kopirati ovaj demonstracioni blok kao produkcionu migraciju: `IF NOT EXISTS` ne dokazuje da je postojeća tabela ispravna, a stvarna migracija mora proveriti početnu verziju i propisno obraditi neuspeh. U aplikaciji zabeleži verziju tek kada su svi DDL/DML koraci uspešni; na grešci uradi `ROLLBACK` i ostavi staru verziju.

Za rebuild tabele napravi inventar povezanih indeksa, trigera, pogleda, stranih ključeva i spoljašnjih zavisnosti. Napravi novu šemu, kopiraj validirane podatke, zameni tabelu, vrati zavisne objekte, pa pokreni `PRAGMA foreign_key_check` i uporedne provere broja redova pre `COMMIT`. Ako migracija zahteva privremeno drugačiji režim FK provere, istraži redosled pažljivo: `PRAGMA foreign_keys` se ne može pouzdano menjati usred transakcije.

---

## 16. Radi sa više baza preko `ATTACH`

`ATTACH DATABASE` priključuje drugu bazu konkretnoj konekciji pod aliasom; ne premešta podatke, ne menja `main` i ne važi za druge konekcije. Koristi kvalifikovana imena kao `archive.invoices`, proveri `PRAGMA database_list` i navedi `mode=ro` za bazu koju samo čitaš.

```sql
ATTACH DATABASE
  'file:fast-api-course-my-work/sqlite_for_beginners/chinook/chinook.db?mode=ro'
  AS chinook;

SELECT Name
FROM chinook.artists
ORDER BY Name
LIMIT 5;

DETACH DATABASE chinook;
```

Maksimalan broj priključenih baza zavisi od konfiguracije i ograničenja konekcije; ne pretpostavljaj da možeš da priključiš neograničen broj fajlova. Transakcija nad više priključenih baza ima posebne uslove za atomarnost: kada je `main` in-memory ili je journal mode WAL, commit je atomaran za svaku pojedinačnu bazu, ali ne nužno za sve fajlove zajedno pri padu sistema. Za strogu višefajlsku atomarnost proveri zvaničnu dokumentaciju i journal mode umesto da se oslanjaš na pretpostavku.

---

## 17. Bezbednosni zahtevi i prenosivost

Veži sve vrednosti parametarski; SQL parametri ne predstavljaju identifikatore i ne rešavaju escaping za FTS izraze ili `LIKE` wildcard-e. Dozvoli samo unapred poznate nazive tabela/kolona, validiraj veličine ulaza i ne učitavaj nepoverljive `.read` skripte u CLI-ju koji ima pristup važnim fajlovima.

Read-only konekcija smanjuje rizik slučajne izmene baze, ali ne ograničava čitanje drugih putanja ni pisanje izlaznih fajlova. Kontroliši dozvole fajla i direktorijuma; za referentne baze koristi `-readonly` ili URI `mode=ro` i potvrdi otvorenu putanju. Ne menjaj produkcioni fajl ili izvornu kursnu bazu radi probnog upita.

| Tema      | SQLite                                                                 | PostgreSQL                                                            |
| --------- | ---------------------------------------------------------------------- | --------------------------------------------------------------------- |
| Proces    | Ugrađena biblioteka pristupa lokalnom fajlu; nema posebnog DB servera. | Serverski proces upravlja klasterom, bazama, konekcijama i dozvolama. |
| Tipovi    | Dinamičko tipisanje/afinitet, uz opcione `STRICT` tabele.              | Tipovi kolona se strogo proveravaju na serveru.                       |
| Relacije  | FK provera mora biti uključena na svakoj SQLite konekciji.             | Server proverava FK ograničenja.                                      |
| Više baza | `ATTACH` priključuje fajl istoj konekciji.                             | `psql \connect` menja bazu trenutne sesije.                           |
| Pisanje   | Pisanje se serializuje; WAL dopušta čitaocima i piscu da rade uporedo. | MVCC i serversko zaključavanje podržavaju veći paralelizam.           |
| JSON      | JSON funkcije nad tekstom i opcioni SQLite JSONB format.               | Nativni `json`/`jsonb` tipovi sa sopstvenim operatorima i indeksima.  |
| Backup    | `.backup`, SQLite backup API ili `VACUUM INTO`.                        | `pg_dump`/`pg_restore` i odvojeni fizički backup postupci.            |

Prenosivi koncepti su relacije, `SELECT`, filteri, agregati, joins, ključevi, ograničenja i transakcije. Pri migraciji proveri tipove, identity kolone, datum/vreme, kolacije, case-sensitivity, `NULL`, upsert, `RETURNING`, lock ponašanje, indekse, JSON, FTS i način backup-a; sličan SQL tekst ne garantuje isto ponašanje.

---

## 18. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 koristi DB-API konekcije ispod ORM-a i Core-a; relativna SQLite URL putanja zavisi od radnog direktorijuma procesa, dok apsolutna putanja jasno određuje fajl. Za čitanje koristi `select()` i vezane vrednosti, a za `INSERT`/`UPDATE`/`DELETE` koristi ORM/Core konstrukcije ili parametarske tekstualne upite, ne konkatenaciju korisničkog unosa.

```python
from sqlalchemy import select

statement = (
    select(Album)
    .where(Album.artist_id == artist_id)
    .order_by(Album.title, Album.album_id)
)
albums = session.scalars(statement).all()
```

`PRAGMA foreign_keys` je podešavanje konekcije, zato ga aplikacija mora postaviti za svaku novootvorenu SQLite DB-API konekciju pre transakcije; koristi SQLAlchemy-jev dokumentovani connection-event obrazac za izabrani Python/driver režim. U memorijskoj bazi podaci su vezani za konekciju, pa proveri pool strategiju pre nego što očekuješ da više sesija vidi isti sadržaj. ORM ne ukida potrebu za indeksima, transakcijama, FK proverom, parametrizacijom i pregledom SQL-a.

Za primere iz ovog kursa koristi postojeće modele i sesije kao read-only reference, a vežbe piši u odgovarajućem `sqlalchemy_chinook` ili `sqlalchemy_brightwater` playground-u. Ne pozivaj `Base.metadata.create_all()` nad referentnom ili kursnom bazom.

---

## 19. Kontrolna lista za napredni rad

1. Da li sam proverio SQLite verziju u baš onom CLI-ju, Python-u ili editoru koji izvršava upit?
2. Da li razumem da li je baza fajl, `:memory:`, `main` ili alias iz `ATTACH`-a?
3. Da li su FK ograničenja uključena na konkretnoj konekciji pre transakcije?
4. Da li upit ima deterministički `ORDER BY` sa tie-breaker-om i ispravnu obradu `NULL` vrednosti?
5. Da li join umnožava redove pre agregacije ili `LEFT JOIN` uslov postaje filter u `WHERE`-u?
6. Pre DML/DDL: jesam li pregledao ciljne redove, koristim li probnu bazu i mogu li bezbedno `ROLLBACK`?
7. Da li indeks odgovara izrazu, redosledu i prefiksu stvarnog upita prema `EXPLAIN QUERY PLAN`?
8. Da li WAL/backup/restore postupak uključuje konzistentan snapshot i testirano odredište?
9. Da li migracija proverava očekivanu staru verziju, zavisne objekte, FK integritet i oporavak od greške?
10. Da li sam ponovo proverio SQLite-specifične razlike pre prenosa upita u PostgreSQL ili SQLAlchemy?

---

## Izvori i sledeće čitanje

- [SQLite kurs — redosled oblasti i radne baze](../README.md)
- [SQLite oblast 00 — uvod](./README.md)
- [SQLite CLI vežbe](../playground/cli/README.md)
- [Prioriteti učenja: prenosivi SQL i SQLite specifičnosti](../plan_ucenja/sta_je_vazno.md)
- [SQLAlchemy 2.0 vežbe za Chinook](../sqlalchemy_chinook/README.md)
- [SQLAlchemy 2.0 vežbe za Brightwater](../sqlalchemy_brightwater/README.md)
- [Zvanična SQLite dokumentacija](https://sqlite.org/docs.html)
- [SQLite command-line shell](https://sqlite.org/cli.html)
- [Datatypes i STRICT tabele](https://sqlite.org/datatype3.html) · [STRICT tables](https://sqlite.org/stricttables.html)
- [SQLite foreign keys](https://sqlite.org/foreignkeys.html)
- [CREATE TABLE i ograničenja](https://sqlite.org/lang_createtable.html) · [ON CONFLICT](https://sqlite.org/lang_conflict.html)
- [Transakcije](https://sqlite.org/lang_transaction.html) · [WAL](https://sqlite.org/wal.html)
- [Planer upita](https://sqlite.org/queryplanner.html) · [EXPLAIN QUERY PLAN](https://sqlite.org/eqp.html)
- [Prozorske funkcije](https://sqlite.org/windowfunctions.html) · [Datum i vreme](https://sqlite.org/lang_datefunc.html)
- [JSON funkcije](https://sqlite.org/json1.html) · [FTS5](https://sqlite.org/fts5.html)
- [ATTACH DATABASE](https://sqlite.org/lang_attach.html) · [VACUUM](https://sqlite.org/lang_vacuum.html)
- [Backup API](https://sqlite.org/backup.html) · [SQLite PRAGMA komande](https://sqlite.org/pragma.html)
- [SQLAlchemy 2.0 — SQLite dialect](https://docs.sqlalchemy.org/en/20/dialects/sqlite.html)
