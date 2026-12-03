# 05 - Indeksi i EXPLAIN QUERY PLAN

## Cilj lekcije

Customer service u Brightwater-u često traži porudžbine određenog kupca.

Ako se tabele male, čitavo skeniranje još može biti dovoljno brzo.

Kako tabela raste, isti upit može postati sporiji jer SQLite mora da pregleda sve redove da bi pronašao odgovarajuće.

U ovoj lekciji učiš:

- šta je indeks i kako ga SQLite koristi;
- šta znači `EXPLAIN QUERY PLAN`;
- razliku između `SCAN` i `SEARCH`;
- kako osnovni upit postaje brži nakon kreiranja indeksa;
- kako funkcije i izrazi mogu onemogućiti upotrebu indeksa;
- kako se koristi indeksni izraz za `LOWER(email)`;
- kada indeks na datum može ubrzati opseg datuma;
- šta su složeni indeksi i leftmost prefix;
- koliki su troškovi indeksa pri INSERT, UPDATE i DELETE;
- kako ista ideja izgleda u SQLAlchemy 2.0 i PostgreSQL-u.

Prethodna lekcija: [04 - Full-text search sa FTS5](./04_full_text_search_with_FTS5.md).

Sledeća oblast: [12 - Administracija baze i održavanje](../12_DB_administration_looking_after_a_DB_UPDATED/).

Materijal je napravljen prema [transkriptu](../transcripts/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/4%20Modern%20SQLite/35_indexes.sql).

---

## 1. Šta je problem sa velikom tabelom

Recimo da customer service traži sve porudžbine kupca 250:

```sql
SELECT *
FROM orders
WHERE customer_id = 250;
```

Bez odgovarajućeg indeksa, SQLite može da uradi sledeće:

```text
red 1 -> proveri customer_id
red 2 -> proveri customer_id
red 3 -> proveri customer_id
...
red 3413 -> proveri customer_id
```

Time se čita ceo ili veliki deo tabela.

U Brightwater radnoj kopiji tabela `orders` ima 3413 redova, tabela `customers` ima 500 redova, a kupac 250 ima 8 porudžbina.

Ovi brojevi su mali za ovakvu demonstraciju.

Razlika postaje važna na tabelama sa milionima redova ili kada se isti upit pokreće stotine puta dnevno.

---

## 2. Šta je indeks

Indeks je dodatna struktura podataka koja se automatski održava uz tabelu.

Najjednostavnija analogija je indeks na kraju knjige:

```text
pojam
  -> stranice na kojima se pojam pojavljuje
```

SQLite indeks sličnu informaciju skladišti za kolonu ili izraz:

```text
indeksirana vrednost
  -> pointer na red u tabeli
```

Za običan indeks:

```sql
CREATE INDEX idx_orders_customer
ON orders(customer_id);
```

SQLite pravi sortiranu strukturu po `customer_id`.

Sada upit za kupca 250 može da preskoči nepovezane redove i odmah pronađe redove sa tom vrednošću.

Indeks ne menja redove u originalnoj tabeli i ne menja rezultat upita.

Menja samo način pronalaženja redova.

---

## 3. Kako se čita šema i postojeći indeks

Pre dodavanja indeksa možeš da proveriš kolone:

```sql
PRAGMA table_info(orders);
PRAGMA table_info(customers);
```

Za pregled postojećih SQLite indeksa koristi:

```sql
PRAGMA index_list(orders);
PRAGMA index_list(customers);
```

Praksa u Brightwater radnoj kopiji ima početne tabele bez eksplicitno kreiranih indeksnih objekata.

Važne nuance:

- primarni ključ u tabeli obično ima specijalan način pristupa;
- `INTEGER PRIMARY KEY` u SQLite-u je alias za internalni `rowid`;
- obični stranog ključa ne dobija automatski indeks samo zato što je deklarisan kao `FOREIGN KEY`;
- `UNIQUE` i neki primarni ključevi mogu automatski stvarati autoindeks;
- ime autoindeksa obično počinje sa `sqlite_autoindex...`.

Zato indeksiranje stranih ključeva treba razmotriti prema stvarnim upitima i JOIN-ovima.

---

## 4. Šta je EXPLAIN QUERY PLAN

SQLite upit može da se izvede normalno:

```sql
SELECT *
FROM orders
WHERE customer_id = 250;
```

Ili se može pitati kako ga planer planira:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE customer_id = 250;
```

`EXPLAIN QUERY PLAN` ne vraća podataka o porudžbinama.

On vraća nekoliko redova koji opisuju plan izvršavanja.

Pre kreiranja indeksa tipičan plan glasi:

```text
SCAN orders
```

`SCAN` znači da SQLite namerava da skenira tabelu red po red.

Ne mora nužno značiti da se čitaju svi redovi, ali u ovom jednostavnom primeru to je najbliži opis.

---

## 5. Kreiranje indeksa i promena plana

U privremenoj memorijskoj kopiji ili probnoj kopiji tabele izvrši:

```sql
CREATE INDEX idx_orders_customer
ON orders(customer_id);
```

Ime indeksa mora biti jedinstveno u bazi.

Dobro ime opisuje tabelu i kolone, na primer:

```text
idx_orders_customer
       tabela  kolona
```

Sada ponovi isti plan:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE customer_id = 250;
```

Očekivani plan je:

```text
SEARCH orders USING INDEX idx_orders_customer (customer_id=?)
```

`SEARCH` znači da SQLite koristi indeks da pronađe redove koji odgovaraju kriterijumu.

Plan se promenio jer je indeks sada dostupan planeru.

U Brightwater bazi kupac 250 ima 8 porudžbina, pa je indeksna pretraga u ovom konkretnom primeru potpuno očigledna.

---

## 6. Index search nije isto što i instant rezultat

Na planu piše da se koristi indeks, ali to ne znači da se time vraća samo rezultat bez pristupa tabeli.

Za upit:

```sql
SELECT *
FROM orders
WHERE customer_id = 250;
```

Indeks pronalazi odgovarajuće `rowid` vrednosti, pa zatim SQLite mora da učita cele redove iz `orders` za nedostajuće kolone.

Ako upit traži samo indekirane kolone:

```sql
SELECT customer_id
FROM orders
WHERE customer_id = 250;
```

Indeks može biti pokriven:

```text
COVERING INDEX
```

Pokrivajući indeks znači da upit ne mora da ide u glavnu tabelu za tražene kolone.

Na primer složeni indeks:

```sql
CREATE INDEX idx_orders_customer_status
ON orders(customer_id, status);
```

može pokriti upit:

```sql
SELECT status
FROM orders
WHERE customer_id = 250;
```

Ako upit traži `*`, složeni indeks možda i dalje koristi traženje, ali neće pokriti sve kolone.

---

## 7. Koje kolone treba indeksirati

Indeksi najčešće pomažu kada se kolona koristi za:

1. filter u `WHERE`;
2. spajanje tabela u `JOIN`;
3. sortiranje u `ORDER BY`;
4. grupisanje u `GROUP BY`;
5. postepeno sužavanje velikog opsega.

Dobre kandidat kolone u Brightwater-u su:

```text
orders.customer_id
orders.order_date
orders.store_id
order_items.order_id
order_items.product_id
customers.email
```

`customer_id` je dobar kandidat za često traženje porudžbina kupca.

`order_date` je dobar kandidat za opseg datuma.

`order_id` i `product_id` u `order_items` su važni za JOIN operacije.

Ne smeš indeksirati sve kolone bez upita koji ih koristi.

Svaki indeks zauzima dodatni prostor.

Svaki `INSERT`, `UPDATE` i `DELETE` mora da ažurira relevantne indeksne strukture.

Na maloj tabeli skeniranje može biti jeftinije od prolaska kroz indeks, pa planer može svesno izabrati `SCAN`.

Na velikoj tabeli isti upit može biti planiran drugačije nakon `ANALYZE`, ako su dostupne statistike.

---

## 8. Šta nije isto kao više indeksa

Jedan indeks može imati više kolona:

```sql
CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);
```

Takav indeks je svrhovit za upite kao:

```sql
SELECT *
FROM orders
WHERE customer_id = 250
ORDER BY order_date;
```

Redosled kolona je važan.

Pravila suvereno:

- `(customer_id, order_date)` može pomoći upitima po `customer_id`;
- `(customer_id, order_date)` može pomoći upitima po `customer_id` i opsegu `order_date`;
- `(customer_id, order_date)` ne treba istaći kao dobar indeks samo za filter po `order_date`;
- leftmost prefix se mora poštovati: koristi se početak liste, ne proizvoljna sredina.

Za upit:

```sql
WHERE customer_id = 250
  AND order_date >= '2025-01-01'
```

indeks `(customer_id, order_date)` može brzo naći kupca 250, pa u tom redu skenirati opseg datuma.

Za upit samo po `order_date`, drugi indeks može biti važan:

```sql
CREATE INDEX idx_orders_order_date
ON orders(order_date);
```

Ako si kreirao `(customer_id, order_date)`, ne nužno ti treba poseban `(customer_id)` indeks za upit samo po kupcu jer početni deo složenog indeksa može služiti i tom upitu.

To nije isto što i obrnuti redosled:

```sql
CREATE INDEX idx_orders_date_customer
ON orders(order_date, customer_id);
```

Taj indeks dobro prati opseg po datumu, ali ne mora biti dobar za upit koji filterira samo kupca.

---

## 9. Namerni grešan upit sa LOWER(email)

Najpre kreiraj običan indeks:

```sql
CREATE INDEX idx_customers_email
ON customers(email);
```

Direktan upit može koristiti taj indeks:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM customers
WHERE email = 'leo.adams3@example.com';
```

Plan glasi:

```text
SEARCH customers USING INDEX idx_customers_email (email=?)
```

Kupac sa tim emailom postoji u Brightwater radnoj kopiji.

Sada pokušaj sa funkcijom:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM customers
WHERE LOWER(email) = 'leo.adams3@example.com';
```

Običan indeks po `email` ne može da se koristi za ovaj upit.

Plan je ponovo:

```text
SCAN customers
```

Razlog je jednostavan:

```text
indeks čuva: email
upit traži: LOWER(email)
```

To su dva različita indekirana izraza.

SQLite ne može da pretvori sve vrednosti indeksa u `LOWER(email)` u vreme upita i da garantuje isti zaključak.

Ako indeks postoji, ali upit primenjuje funkciju na kolonu, plan može biti scan.

---

## 10. Ispravan fix i indeksni izraz

Prvi fix je da upit ne koristi funkciju ako podaci i kriterijum imaju isti format:

```sql
SELECT *
FROM customers
WHERE email = 'leo.adams3@example.com';
```

Ako su sve email adrese čuvane normalizovane, ovo je najbolji jednostavan pristup.

Ako `LOWER(email)` mora biti semantički deo pretrage:

```sql
CREATE INDEX idx_customers_email_lower
ON customers(LOWER(email));
```

SQLite sada čuva `LOWER(email)` kao indeksni izraz.

Ponovi upit:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM customers
WHERE LOWER(email) = 'leo.adams3@example.com';
```

Plan treba da koristi:

```text
SEARCH customers USING INDEX idx_customers_email_lower (<expr>=?)
```

Indeksni izraz je korisna ideja kada funkcija mora da ostane u WHERE uslovu.

Drugačiji izraz ne koristi isti indeks:

```sql
LOWER(email)     -> može koristiti LOWER indeks
SUBSTR(email, 1) -> ne mora koristiti isti indeks
email            -> može koristiti običan email indeks
```

Za case-insensitive poređenje tipa emaila možeš u šemi dodati i eksplicitnu CHECK ili aplikativnu normalizaciju.

Sam indeks ne pretvara sve postojeće podatke u normalizovani zapis.

---

## 11. Opseg datuma i funkcija na koloni

Brightwater čuva `order_date` kao `TEXT`.

Format je ISO-8601, na primer `2026-01-14`.

Tekstualni nizovi iste dužine i istog formata mogu se leksikografski porediti:

```sql
'2026-01-14' < '2026-02-01'
'2026-01-14' < '2026-12-31'
```

Pre indeksa upit za januarski opseg može biti:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE order_date BETWEEN '2026-01-01' AND '2026-01-31';
```

Bez indeksa:

```text
SCAN orders
```

Sa indeksom:

```sql
CREATE INDEX idx_orders_order_date
ON orders(order_date);
```

plan je:

```text
SEARCH orders USING INDEX idx_orders_order_date (order_date>? AND order_date<?)
```

Za isključeni krajnji mesec često je sigurnije napisati poluotvoren opseg:

```sql
SELECT *
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';
```

Takav opseg jasno kaže:

- uključi sve januarske datume;
- isključi prvi februar.

Najbolje radi kada je `order_date` ujednačenom formatu `YYYY-MM-DD` ili ima `YYYY-MM-DDTHH:mm:ss`.

Za poslednji slučaj granice moraju tačno odgovarati formatu i vremenskoj zoni.

Ako upit umotava kolonu u funkciju:

```sql
SELECT *
FROM orders
WHERE strftime('%Y-%m', order_date) = '2026-01';
```

običan indeks po `order_date` ne mora da se koristi.

Praktično pravilo je isto:

```text
indeksira se forma kolone, ne rezultat funkcije nad kolonom
```

Ako se isti transformirani izraz koristi često:

```sql
CREATE INDEX idx_orders_month
ON orders(strftime('%Y-%m', order_date));
```

onda upit mora imati isti izraz:

```sql
WHERE strftime('%Y-%m', order_date) = '2026-01';
```

`BETWEEN` i opseg datuma direktno po koloni je obično lakši i pouzdaniji od pretvaranja svake vrednosti funkcijom.

---

## 12. Kriterijum sortiranja i JOIN

Indeks može pomoći i kada upit treba sortiranje:

```sql
SELECT *
FROM orders
WHERE customer_id = 250
ORDER BY order_date;
```

Bez složenog indeksa SQLite može:

- pronaći redove po indeksu ili skeniranjem;
- zatim napraviti privremeno sortiranje po datumu.

Sa:

```sql
CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);
```

prvi deo može filtrirati kupca, a drugi deo može pratiti redosled datuma.

Primarna SQL upotreba indeksa za JOIN je stranog ključa na strani pronađenih redova.

Primer:

```sql
SELECT c.customer_id, c.last_name, o.order_id
FROM customers AS c
JOIN orders AS o
  ON o.customer_id = c.customer_id;
```

Bez indeksa na `orders.customer_id`, izvršavanje može često mora da traži redove u `orders` za svakog kupca.

Sa indeksom na `orders.customer_id`, SQLite može za svakog kupca pronaći odgovarajuće porudžbine.

Indeksne potrebe zavise od izabranog plana i veličine tabela.

Često je korisno indeksirati stranu koja se traži kroz `JOIN` uslov.

---

## 13. Šta plan ne govori

`EXPLAIN QUERY PLAN` je korisna informacija, ali nije isti izlaz kao benchmarking.

Plan govori šta planer namerava da uradi.

Ne govori automatski:

- koliko milisekundi upit traje;
- koliko memorije koristi;
- koliko redova zaista pročita;
- da li je drugi upit brži u stvarnom opterećenju;
- da li će isti plan ostati isti nakon dopune podataka.

Za osnovnu upotrebu:

```sql
EXPLAIN QUERY PLAN ...
```

je dovoljno da se utvrdi da li postoji očigledan problem kao:

```text
SCAN orders
```

kod upita koji filtrira `customer_id`.

Zatim se dodaje indeks i plan se ponovo proverava.

Nažalost, indeksni plan nije garantiovan poboljšan plan.

Ako upit vraća skoro sve redove, planer može izabrati skeniranje umesto indeksnog prelaska, jer je taj put jeftiniji.

Na primer upit može tražiti:

```sql
SELECT *
FROM orders
WHERE status != 'Cancelled';
```

Ako većina porudžbina nije otkazana, indeks po `status` može biti manje korisno od skeniranja.

---

## 14. Troškovi i pravila održavanja indeksa

Indeksi nisu besplatni.

Svaki novi indeks:

- zauzima diskovni prostor;
- mora da se ažurira pri INSERT-u;
- mora da se ažurira pri UPDATE-u indekirane kolone;
- mora da se ažurira pri DELETE-u;
- povećava vreme uspostave i backup-a;
- može činiti šemu složenijom.

Zato se ne dodaje svaki mogući indeks odjednom.

Praktičan proces je:

```text
1. identifikuj spor ili često izvođen upit;
2. proveri plan pre promene;
3. dodaj mali broj relevantnih indeksnih kandidata;
4. ponovo proveri plan;
5. testiraj vreme i učitanu bazu;
6. zadrži indeks ako koristi stvarne upite;
7. ukloni indeks ako ne koristi.
```

Možeš ukloniti indeks:

```sql
DROP INDEX IF EXISTS idx_orders_customer;
```

To ne briše tabelu ni redove.

Briše samo indeksnu strukturu.

Za uvodnu i testnu vezbu možeš zameniti ime indeksa ako je već kreirano:

```sql
CREATE INDEX IF NOT EXISTS idx_orders_customer
ON orders(customer_id);
```

`IF NOT EXISTS` sprečava grešku pri ponovnom pokretanju.

Ne koristi ga da sakriješ pogrešan naziv ili drugačiju šemu indeksa.

Ako postoji indeks istog imena ali nad drugim stupcem, plan i dalje neće biti očekivan.

---

## 15. Sigurno testiranje nad Brightwater bazom

Ne kreiraj indeks nad glavnom radnom kopijom kada vežba nije izričito migraciona promena.

Za lekciju 11/05 koristi jednu od ovih opcija:

1. `sqlite3 :memory:` i učitaj Brightwater kopiju u memoriju;
2. napravi posebnu fizičku radnu kopiju baze;
3. pokreni CREATE INDEX samo nad probnom kopijom.

SQLite SQL skripta ove lekcije priključuje `brightwater_practice.db` u read-only režimu, kopira `customers` i `orders` u memoriju i kreira indekse nad memorijskim tabelama.

Tako se ne menja originalna Brightwater radna baza.

Pokretanje iz korena repozitorijuma:

```bash
sqlite3 :memory:
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.sql
```

Ako praviš fizičku kopiju:

```bash
cp \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_indexes_practice.db
```

Zatim otvori drugu kopiju, ne original.

---

## 16. SQLAlchemy 2.0 pristup

SQLAlchemy može poslati isti SQLite plan pomoću `text()`:

```python
from sqlalchemy import text

plan = session.execute(
    text(
        """
        EXPLAIN QUERY PLAN
        SELECT *
        FROM orders
        WHERE customer_id = :customer_id
        """
    ),
    {"customer_id": 250},
)
```

Vezani parametar sprečava umetanje vrednosti u SQL string.

Tako se upit čuva bez SQL injection rizika.

Za `CREATE INDEX` u memorijskoj bazi SQLAlchemy može koristiti:

```python
connection.exec_driver_sql(
    """
    CREATE INDEX idx_orders_customer
    ON orders(customer_id)
    """
)
```

Identifikatori kao ime tabele i kolone obično ne koriste SQLAlchemy parametar.

Parametar može biti vrednost u WHERE uslovu.

Za read-only Brightwater engine:

```python
with SessionLocal() as session:
    ...
```

Session mora samo da čita baza:

- plan mora raditi nad postojećim šemama;
- `CREATE INDEX` ne sme da se koristi nad read-only engine-om;
- probna memorijska baza služi za CREATE INDEX i ponovni plan.

SQLAlchemy Core i ORM nisu stvaranje indeksa u svim slučajevima.

`mapped_column(index=True)` može generisati indeks u novoj šemi.

Ali nad već postojećom bazom to nije migracija i ne garantuje da se indeks stvarno kreira u postojeće tabeli.

Za stabilnu migraciju koristi Alembic ili eksplicitan migracioni SQL.

---

## 17. Razlike prema PostgreSQL-u

Osnovni model je isti:

- postoji tabela;
- postoji B-tree ili drugi indeksni tip;
- postoji planer;
- upit treba da ima kriterijum koji odgovara indeksu.

Važne razlike su:

| Pojam                | SQLite                                                         | PostgreSQL                                                       |
| -------------------- | -------------------------------------------------------------- | ---------------------------------------------------------------- |
| Osnovni plan         | `EXPLAIN QUERY PLAN`                                           | `EXPLAIN` i `EXPLAIN (ANALYZE, BUFFERS)`                         |
| Stvarno vreme        | SQLite nema isti format stvarnog merenja kao `EXPLAIN ANALYZE` | `EXPLAIN ANALYZE` meri stvarno izvršavanje                       |
| Indeks po izrazu     | `ON customers(LOWER(email))`                                   | isti opšti koncept, sa sintaksnim razlikama i statistikama       |
| Partial index        | podržan u SQLite                                               | podržan i popularan u PostgreSQL-u                               |
| Indeks tipovi        | ograničeniji set                                               | B-tree, Hash, GiST, GIN, BRIN i drugi                            |
| Potpuno-opsegni opis | ručni plan i test                                              | PostgreSQL plan, `ANALYZE`, `pg_stat_statements`, `auto_explain` |
| Case-insensitive     | expression index ili COLLATE                                   | expression index, `COLLATE`, `citext` ekstenzija                 |

PostgreSQL `EXPLAIN (ANALYZE, BUFFERS)` vraća stvarne statistike unutar dela izvršavanja.

SQLite `EXPLAIN QUERY PLAN` se fokusira na plan logičkog izvršavanja i nije isti kao profilovanje vremena.

PostgreSQL ima `CREATE INDEX CONCURRENTLY`, što omogućava dodavanje nekih indeksa bez punog write lock ponašanja.

SQLite nema isti operativni model za duge dodatne radnje.

Indeksi se i dalje moraju ažurirati pri writes i moraju odgovarati stvarnim upitima.

---

## 18. Vežbe

Sve vežbe pokreni u memorijskoj kopiji ili posebnoj probnoj kopiji.

Ne kreiraj indeks nad radnom Brightwater kopijom ako nemaš migracioni zadatak.

---

### Vežba 1: Plan kupca 250

Prekreiraj plan:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE customer_id = 250;
```

Očekivan rezultat je `SCAN orders`.

Napiši koliko porudžbina kupac 250 ima u bazi.

Nakon toga kreiraj:

```sql
CREATE INDEX idx_orders_customer
ON orders(customer_id);
```

Ponovo pokreni plan i očekuj `SEARCH`.

---

### Vežba 2: Namerni function bug

Kreiraj:

```sql
CREATE INDEX idx_customers_email
ON customers(email);
```

Poredi planove:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM customers
WHERE email = 'leo.adams3@example.com';
```

i:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM customers
WHERE LOWER(email) = 'leo.adams3@example.com';
```

Prvi može biti `SEARCH`, drugi može biti `SCAN`.

Zašto se drugi ne koristi s `idx_customers_email`?

---

### Vežba 3: Expression index

Kreiraj:

```sql
CREATE INDEX idx_customers_email_lower
ON customers(LOWER(email));
```

Ponovi lower upit i proveri da li je plan promenjen u `SEARCH`.

Da li je takav indeks potreban ako su email vrednosti već normalizovane i upiti koriste direktno poređenje?

---

### Vežba 4: Opseg datuma

Prvo proveri plan:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';
```

Zatim kreiraj:

```sql
CREATE INDEX idx_orders_order_date
ON orders(order_date);
```

Ponovo proveri plan.

Izračunaj broj porudžbina u januaru:

```sql
SELECT COUNT(*)
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';
```

Očekivano je 148 porudžbina.

---

### Vežba 5: Funkcija u upitu sa datumom

Upit:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE strftime('%Y-%m', order_date) = '2026-01';
```

Običan indeks po `order_date` ne mora koristiti ovaj upit.

Pored toga uporedi isti upit sa direktnim opsegom datuma.

Koji upit omogućava korišćenje `idx_orders_order_date`?

---

### Vežba 6: Složeni indeks

Kreiraj:

```sql
CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);
```

Poredi upite:

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE customer_id = 250
ORDER BY order_date;
```

```sql
EXPLAIN QUERY PLAN
SELECT *
FROM orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';
```

Da li drugi upit koristi složeni indeks najbolje?

Objasni leftmost prefix.

---

### Vežba 7: SQLAlchemy planovi

U [SQLAlchemy skripti](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.py):

1. pokreni read-only plan za kupca 250;
2. pokreni plan za lower email;
3. pokreni plan za januar;
4. pokreni memorijsku kopiju;
5. kreiraj indekse u memoriji;
6. ponovo pokreni planove i uporedi detail.

Ne koristi `Base.metadata.create_all()` kao način dodavanja ovih indeksa postojećoj bazi.

---

Rešenja:

- [SQL vežba za lekciju 11/05](../playground/sql/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.sql)
- [SQLAlchemy vežba za lekciju 11/05](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.py)

---

## 19. Samoprovjera

Odgovori bez gledanja rešenja:

1. Zašto se `SCAN orders` pojavljuje bez indeksa?
2. Šta `SEARCH orders USING INDEX ...` znači?
3. Da li indeks menja rezultat upita?
4. Zašto je `LOWER(email)` upit mogao da ignoriše indeks po `email`?
5. Zašto treba expression index za `LOWER(email)`?
6. Kada je opseg datuma pogodan za indeks?
7. Zašto je `strftime('%Y-%m', order_date) = '2026-01'` problem za običan index po `order_date`?
8. Zašto je leftmost prefix važan u složenom indeksu?
9. Zašto nije dobro indeksirati svaku kolonu?
10. Zašto je `EXPLAIN QUERY PLAN` samo plan i ne meri stvarno vreme?
11. Koja je razlika prema PostgreSQL `EXPLAIN ANALYZE`?
12. Zašto SQLAlchemy memorijska baza treba za DDL a Brightwater engine ostaje read-only?

Kada možeš tačno da objasniš poslednja tri pitanja, prelaz na oblast 12 je spreman.
