# 05 — Indeksi i EXPLAIN u PostgreSQL-u

## Cilj lekcije

Kada korisnička podrška traži porudžbine određenog kupca, PostgreSQL mora da pronađe odgovarajuće redove u `orders`. Ako proverava svaki red, plan sadrži sekvencijalno skeniranje; ako odgovarajući indeks i procena troška to opravdavaju, planer može da koristi indeks. Indeks može da ubrza neke upite, ali zauzima prostor, usporava izmene podataka i ne garantuje da će ga planer izabrati.

U ovoj poslednjoj lekciji oblasti 11 učiš osnove B-tree indeksa, kompozitne i izrazne indekse, razliku `Seq Scan`, `Index Scan` i `Bitmap Heap Scan`, čitanje procenjenih i stvarnih vrednosti u `EXPLAIN`, kao i oprez pri upotrebi `EXPLAIN ANALYZE`. PostgreSQL primere porediš sa SQLite `EXPLAIN QUERY PLAN` lekcijom, ali ih izvršavaš nad zasebnim PostgreSQL okruženjima iz bezbednosnih razloga.

SQLite par je [lekcija 05 o indeksima i `EXPLAIN QUERY PLAN`](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md). PostgreSQL koristi Brightwater bazu samo za čitanje postojećih indeksa i planova; demonstracija kreiranja indeksa koristi privremenu tabelu u `sql_learning` i završava se `ROLLBACK` naredbom.

## Bezbedna priprema

PostgreSQL Brightwater primeri koriste klaster na portu `5433` i postojeću bazu `brightwater_postgresql_practice`:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Izvršivi indeksni laboratorijski primer koristi bazu `sql_learning`, ne Brightwater:

```bash
psql -X -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/11_modern_postgresql_UPDATED/05_indexes_and_explain.sql
```

Pokreni ceo SQL fajl u jednoj `psql` sesiji. Njegovi blokovi zavise od iste privremene tabele i transakcije, zato ih nemoj izvršavati pojedinačno kroz **Run Selected Query**. Skripta pravi samo `TEMP TABLE` i njene indekse, a na kraju vraća celu transakciju pomoću `ROLLBACK`.

SQLAlchemy primer je [05_indexes_and_explain.py](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/05_indexes_and_explain.py). On samo čita postojeću Brightwater šemu i prikazuje planove; ne kreira niti menja indekse. Nije potreban poseban `.txt` CLI fajl: `EXPLAIN` i `CREATE INDEX` su SQL, dok je `psql` samo klijent za pokretanje.

## 1. Šta je indeks

**Indeks** je dodatna struktura podataka koja omogućava planeru da pronađe redove bez pregleda cele tabele. B-tree indeks, podrazumevani PostgreSQL indeksni tip, održava ključeve sortiranim i obično je koristan za uslove jednakosti i opsega, kao i za neke obrasce sortiranja.

```mermaid
flowchart LR
    A["WHERE / JOIN / ORDER BY"] --> B["PostgreSQL planer"]
    B --> C["Seq Scan: čitanje redova tabele"]
    B --> D["Index Scan: indeks pa traženi redovi"]
    B --> E["Bitmap Heap Scan: skup lokacija iz indeksa pa redovi"]
    F["cena čitanja + broj vraćenih redova + statistike"] --> B
```

Indeks nije kopija cele tabele niti garantovano brži put. Planer poredi procenjene troškove raspoloživih planova, uzima u obzir broj redova koji bi mogli da odgovaraju i odlučuje koji pristup deluje povoljnije. Ako upit vraća veliki deo tabele, sekvencijalno čitanje često je jeftinije od mnogo skokova između indeksa i redova.

Primarni ključ i `UNIQUE` ograničenja u PostgreSQL-u koriste jedinstvene indekse. Strani ključ sam po sebi ne pravi automatski indeks na koloni koja referencira roditeljski red; indekse za često korišćene filtere i JOIN uslove treba planirati prema stvarnim upitima. Brightwater šema, na primer, eksplicitno sadrži `ix_orders_customer_id`.

## 2. Indeksni tipovi i njihova namena

| Indeksni tip | Tipična namena                                                                   | Primeri oblasti 11                                                     |
| ------------ | -------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| B-tree       | Jednakost, opsezi i određeni obrasci sortiranja                                  | `orders.customer_id`, `orders.order_date`                              |
| GIN          | Više komponenti po dokumentu ili vrednosti                                       | `tsvector` iz full-text search lekcije i JSONB operatori iz lekcije 03 |
| BRIN         | Vrlo velike tabele čiji redovi su fizički povezani sa opsegom vrednosti          | Vremenski uređeni istorijski podaci                                    |
| GiST         | Indeksiranje tipova i operatora koje podržavaju odgovarajuće GiST operator klase | Prostorni i drugi specijalizovani tipovi                               |

Tipovi indeksa nisu zamenljivi. B-tree je dobar početni izbor za uobičajene filtere, GIN je čest izbor za full-text vektore i određene JSONB operatore, a BRIN može biti ekonomičan kada su fizički redovi približno uređeni po vrednosti. PostgreSQL 19 spisak operatora i podržanih operator klasa određuje da li dati indeks može da pomogne konkretnom predikatu.

## 3. Kako čitati `EXPLAIN`

`EXPLAIN` prikazuje plan koji planer procenjuje za upit; ne izvršava sam upit. Primer:

```sql
EXPLAIN
SELECT order_id, order_date
FROM orders
WHERE customer_id = 250;
```

Plan je hijerarhijsko stablo. Čvorovi na nižim nivoima obično predstavljaju izvor redova, dok nadređeni čvorovi mogu da ih filtriraju, spajaju, sortiraju ili agregiraju. Uobičajeni čvorovi za ovu lekciju su:

| Čvor                | Značenje                                                                                                         |
| ------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `Seq Scan`          | Pregled redova tabele i primena filtera                                                                          |
| `Index Scan`        | Pretraga indeksa, zatim čitanje odgovarajućih redova tabele                                                      |
| `Index Only Scan`   | Pokušaj da se tražene vrednosti dobiju iz indeksa bez čitanja svih redova tabele; zavisi i od vidljivosti redova |
| `Bitmap Index Scan` | Prikupljanje lokacija redova koje odgovaraju indeksnom uslovu                                                    |
| `Bitmap Heap Scan`  | Čitanje pronađenih redova tabele grupisanjem lokacija iz bitmap-e                                                |
| `Sort`              | Dodatno sortiranje redova kada izabrani pristup ne isporučuje potreban redosled                                  |

Indeks se često pojavljuje unutar složenog plana. `Bitmap Heap Scan` i `Bitmap Index Scan` i dalje koriste indeks; nisu dokaz da ga je planer odbacio. Nasuprot tome, `Seq Scan` nije automatski greška: može biti najbolji plan za malu tabelu ili uslov koji vraća mnogo redova.

## 4. Procenjeni plan naspram izvršavanja

`EXPLAIN` bez `ANALYZE` prikazuje procene planera, kao što su `cost`, očekivani broj redova i širina reda. `cost` je relativna procena u internim jedinicama planera, a nije vreme u milisekundama.

```sql
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT order_id, order_date
FROM orders
WHERE customer_id = 250;
```

`EXPLAIN ANALYZE` zaista izvršava unutrašnju SQL naredbu i dodaje stvaran broj redova, broj prolazaka kroz čvorove i vreme izvršavanja. `BUFFERS` pokazuje aktivnosti čitanja iz buffer-a; `TIMING OFF` isključuje pojedinačna merenja vremena po čvoru, ali plan i dalje prikazuje ukupno vreme izvršavanja.

Ne mešaj `EXPLAIN ANALYZE` sa samostalnom naredbom `ANALYZE`. `ANALYZE tabela` prikuplja statistike koje planer koristi pri proceni distribucije podataka; `EXPLAIN ANALYZE SELECT ...` izvršava dati `SELECT` i posmatra šta se desilo. Ova lekcija pokreće `ANALYZE` samo nad svojom privremenom tabelom, nikad nad referentnom Brightwater bazom.

`EXPLAIN ANALYZE` može izvršiti i DML naredbu, a `SELECT` može pozvati funkciju sa sporednim efektima. Zato ga koristi samo nad upitom čije posledice razumeš; vežbe nad Brightwater-om sadrže obične, read-only `SELECT` upite.

## 5. Šta pokazuje stvarna Brightwater šema

Proverena Brightwater kopija ima 60 proizvoda i postojeći indeks `products_pkey` na `products.product_id`. Ipak, plan za jedan proizvod je:

```text
Seq Scan on products
  Filter: (product_id = 41)
```

Planer može da izabere sekvencijalno skeniranje i kada postoji odgovarajući indeks, jer je tabela veoma mala. Isto se dešava za uslov `products.category_id = 6` i indeks `ix_products_category_id`: u bazi koja je proverena uslov vraća 5 od 60 proizvoda, pa planer bira `Seq Scan`.

Za kupca 250 situacija je drugačija. `orders` ima 3413 redova i indeks `ix_orders_customer_id`; upit nad tom kolonom trenutno dobija plan oblika:

```text
Bitmap Heap Scan on orders
  Recheck Cond: (customer_id = 250)
  -> Bitmap Index Scan on ix_orders_customer_id
       Index Cond: (customer_id = 250)
```

Stvarno izvršeni upit trenutno vraća 8 porudžbina; procena broja redova može biti drugačija. Ne izvodi zaključak o opštem ubrzanju iz jednog merenja: vreme zavisi od keša, opterećenja, broja redova i okruženja. Ovi primeri služe da povežu vidljive planove sa postojećom šemom, a ne da opravdaju dodavanje indeksa Brightwater-u.

U proverenoj Brightwater šemi nema indeksa na `orders.order_date`, pa poluotvoreni opseg datuma trenutno ima `Seq Scan`. Za aplikacioni upit koji često traži taj opseg prvo bi trebalo proveriti učestalost, obim podataka, plan i trošak održavanja pre nego što se predloži migracija.

## 6. Funkcionalni i izrazni indeksi

Običan B-tree indeks nad `email` i izraz `lower(email)` predstavljaju različite vrednosti:

```text
indeks: email
upit:   lower(email) = ...
```

PostgreSQL ne može uvek da koristi indeks nad sirovom kolonom za uslov koji računa funkciju nad tom kolonom. Ako je takva pretraga stvarna i česta, izrazni indeks može indeksirati isti izraz:

```sql
CREATE INDEX customers_lower_email_idx
ON customers (lower(email));
```

Izraz u `WHERE` uslovu treba da bude kompatibilan sa izrazom koji je indeksiran. Izrazni indeks ima cenu prostora i mora da se ažurira kada se promeni izvorna vrednost; nemoj ga dodavati samo zato što je funkcija prisutna u jednom upitu.

PostgreSQL podržava i partial index, koji indeksira samo redove koji zadovoljavaju uslov, na primer aktivne zapise. On ima smisla samo kada se upitni uslov poklapa sa uslovom indeksa i kada izostavljanje ostalih redova zaista smanjuje trošak.

## 7. Kompozitni indeksi i redosled kolona

Kompozitni indeks sadrži više ključeva, na primer:

```sql
CREATE INDEX orders_customer_date_idx
ON orders (customer_id, order_date);
```

Redosled ključeva je važan jer je B-tree fizički uređen prvo po `customer_id`, a unutar iste vrednosti po `order_date`. Takav indeks je prirodan kandidat za upit koji filtrira kupca i zatim traži datume tog kupca:

```sql
SELECT order_id, order_date
FROM orders
WHERE customer_id = 250
  AND order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01'
ORDER BY order_date;
```

Nemoj automatski pretpostaviti da `(customer_id, order_date)` nikad ne može pomoći upitu samo po `order_date`. PostgreSQL 19 podržava B-tree **skip scan**: planer može preskočiti mali broj različitih vrednosti vodeće kolone i obaviti više indeksnih pretraga po kasnijoj koloni. U privremenom laboratorijskom primeru upit po `created_on` koristi skip-scan pristup kroz indeks `(bucket, created_on)`, jer podaci i statistike čine tu strategiju povoljnom.

Skip scan nije garancija niti zamena za dizajniranje indeksa prema upitima. Ako vodeća kolona ima mnogo različitih vrednosti ili tabela/statistike favorizuju drugi pristup, planer može izabrati sekvencijalno skeniranje. Pravilo „vodeći deo indeksa je važan“ ostaje korisna smernica, ali PostgreSQL 19 može da iskoristi izuzetak kada procenjeni trošak to opravdava. Pogledaj zvaničnu PostgreSQL 19 dokumentaciju o [višekolonskim indeksima i skip scan-u](https://www.postgresql.org/docs/19/indexes-multicolumn.html).

SQLite i PostgreSQL oba razmatraju redosled kolona složenog indeksa, ali konkretni optimizatori i izabrani planovi nisu isti. Uvek proveri plan na ciljnoj verziji i stvarnom obliku upita; nemoj prenositi apsolutno pravilo iz jednog sistema na drugi.

## 8. Indeksiranje je kompromis

Indeks može smanjiti posao čitanja, ali svaki dodatni indeks:

- zauzima prostor;
- povećava posao pri `INSERT`, `UPDATE` i `DELETE`;
- može usporiti uvoz podataka i migracije;
- zahteva održavanje i statistike planera;
- može ostati neiskorišćen ako se upiti ili distribucija podataka promene.

Najpre pronađi često izvođen ili spor upit, proveri postojeću šemu i plan, zatim testiraj kandidat na izolovanom skupu podataka i uporedi planove. Ne indeksiraj svaku kolonu i ne isključuj sekvencijalno skeniranje da bi „dokazao“ da indeks radi; planer treba da bira plan prema trošku.

`CREATE INDEX CONCURRENTLY` može smanjiti blokiranje upisa tokom kreiranja indeksa na aktivnoj PostgreSQL tabeli, ali ima drugačiji operativni tok i ne može da se izvrši unutar obične transakcije. Nije deo laboratorijske skripte i ne pokreće se nad Brightwater-om.

## 9. PostgreSQL i SQLite poređenje

| Tema                | SQLite                                                  | PostgreSQL                                                                        |
| ------------------- | ------------------------------------------------------- | --------------------------------------------------------------------------------- |
| Plan                | `EXPLAIN QUERY PLAN`                                    | `EXPLAIN`                                                                         |
| Stvarne metrike     | Plan SQLite-a ne prikazuje isti tip izvršnih statistika | `EXPLAIN (ANALYZE, BUFFERS)` izvršava upit i prikazuje stvarne metrike            |
| Plan čitanja        | Tekstualni opis kao `SCAN` ili `SEARCH`                 | Čvorovi kao `Seq Scan`, `Index Scan`, `Bitmap Heap Scan` i `Sort`                 |
| B-tree i izrazi     | Indeks može biti običan, složen ili izrazni             | Isti osnovni koncepti, uz PostgreSQL tipove i planer                              |
| Višekolonski indeks | Vodeći prefiks je važan za izbor indeksa                | Vodeći prefiks je važan, a PostgreSQL 19 može izabrati skip scan za kasniji ključ |
| Full-text i JSON    | FTS5 i JSON upiti imaju sopstvene indeksne obrasce      | GIN je čest izbor za `tsvector` i odgovarajuće JSONB operatore                    |

Plan se bira na osnovu raspoloživih indeksa, statistika, selektivnosti predikata, procenjene cene čitanja i oblika rezultata. `EXPLAIN` dijagnostikuje odluku planera; nije sam po sebi dokaz da je upit brz ili spor.

## 10. Vežbe i samoprovjera

SQLAlchemy primer čita postojeće Brightwater indekse i planove. SQL fajl pravi 100 000 sintetičkih redova u privremenoj tabeli na `sql_learning`, pa prikazuje sekvencijalni plan, plan posle B-tree indeksa, izrazni indeks i kompozitni indeks. Poslednji primer proverava PostgreSQL 19 skip scan; konkretni plan može da se razlikuje ako se promeni server, podaci ili statistike.

Odgovori bez gledanja rešenja:

1. Šta planer prikazuje u `EXPLAIN`, a šta dodatno meri `EXPLAIN ANALYZE`?
2. Zašto `EXPLAIN ANALYZE` moraš pažljivo koristiti nad naredbama koje nisu obični read-only upiti?
3. Šta je razlika između `Seq Scan`, `Index Scan` i `Bitmap Heap Scan`?
4. Zašto PostgreSQL može izabrati `Seq Scan` iako postoji primarni ili kategorijski indeks?
5. Zašto običan indeks na tekstualnoj koloni ne mora pokriti `lower(kolona)`?
6. Kako redosled ključeva utiče na kompozitni indeks?
7. Kada PostgreSQL 19 može primeniti B-tree skip scan na kasniju kolonu?
8. Zašto laboratorijski SQL koristi `TEMP TABLE`, `sql_learning` i `ROLLBACK`?
9. Zašto `ANALYZE index_lab` nije isto što i `EXPLAIN ANALYZE SELECT ...`?
10. Koji su troškovi dodavanja indeksa?

## 11. SQLAlchemy 2.0

SQLAlchemy može izvršiti `EXPLAIN` pomoću `text()`; vrednosti upita i dalje se šalju kao bind parametri. Primer ispod je read-only i koristi `SessionLocal`, čiji je PostgreSQL engine konfigurisan sa `default_transaction_read_only=on`.

```python
plan = session.execute(
    text("""
        EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
        SELECT order_id, order_date
        FROM orders
        WHERE customer_id = :customer_id
        """),
    {"customer_id": 250},
).all()
```

SQLAlchemy model koji ima `index=True` opisuje indeks za kreiranje nove šeme; samo menjanje deklarativnog modela ne migrira postojeću PostgreSQL tabelu. Indeks izmene postojeće šeme treba da budu pregledljiva migracija, na primer Alembic migracija, a ne poziv `Base.metadata.create_all()` nad Brightwater bazom. Laboratorijska SQL skripta zato koristi samo privremene objekte u `sql_learning`, dok Python primer čita stvarne Brightwater planove.

Pokreni [05_indexes_and_explain.py](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/05_indexes_and_explain.py) iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
    .venv/bin/python \
    fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/05_indexes_and_explain.py
```

Time je završena oblast 11 — savremene PostgreSQL mogućnosti.
