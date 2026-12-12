# PostgreSQL Cheatsheet — Senior

Ovaj prošireni referentni priručnik povezuje napredne SQL obrasce sa dizajnom, performansama, bezbednošću i operativnim radom PostgreSQL servera. Namerno izlazi izvan lokalnog kursa kako bi služio kao dugoročna referenca; komande i konfiguracije ipak proveri prema verziji, privilegijama i konkretnom okruženju pre primene. Primeri su usmereni na PostgreSQL 19.0 i lokalni klaster za kurs.

> **Obim:** Svi lokalni PostgreSQL kursni materijali su završeni, a ovaj cheatsheet namerno obuhvata i teme izvan lekcija. Referentni sadržaj nije dokaz da je svaka tema već proučena ili spremna za produkcionu primenu; složene promene prvo proveri u izolovanom okruženju i prema zvaničnoj dokumentaciji. Za izbor baze, šeme i načina rada koristi [mapu kursa](../README.md), [mapu oblasti 07](../07_postgresql_course_updates_intro/README.md) i [README Brightwater baze](../brightwater/README.md).

## 1. Bezbedan kontekst i izbor klastera

U ovom okruženju PostgreSQL 19 koristi port `5433`, a odvojeni PostgreSQL 16 port `5432`. Baza `sql_learning` namenjena je samostalnim primerima; `chinook_postgresql_practice` je za čitanje i primere nad Chinook podacima. Sledeća etapa koristi zasebnu bazu `brightwater_postgresql_practice`; za primere koji menjaju bazu ili šemu koristi izdvojenu probnu bazu prema uputstvu oblasti. PostgreSQL klaster je serverska instanca, baza je logički prostor u klasteru, a šema organizuje objekte unutar jedne baze.

```mermaid
flowchart LR
  terminal["VS Code terminal"] --> psql["psql klijent"]
  psql -->|"socket/TCP + port"| cluster["PostgreSQL klaster"]
  cluster --> database["Jedna aktivna baza"]
  database --> schema["Šema"]
  schema --> objects["Tabele, pogledi, funkcije"]
  role["Rola + privilegije"] -. "proveravaju pristup" .-> database
```

Iz korena repozitorijuma:

```bash
psql --version
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

`psql --version` je verzija klijenta; unutar sesije proveri server i cilj:

```sql
SELECT version(), current_database(), current_user, current_schema();
SHOW search_path;
```

Nikad ne zaključuj da je cilj tačan samo po imenu baze. Proveri `\conninfo`, port, bazu i rolu pre DDL-a, DML-a, izvoza ili administrativne komande. Ne stavljaj lozinke u shell argumente, SQL fajlove, Git ili terminalsku istoriju.

## 2. Pouzdani `psql` obrasci

### Interaktivni rad

```text
\conninfo
\l
\c chinook_postgresql_practice
\dn
\dt public.*
\d+ public.artists
\du
\q
```

Česte meta-komande:

| Komanda                     | Namena i napomena                                                   |
| --------------------------- | ------------------------------------------------------------------- |
| `\?`                        | Pomoć za `psql` meta-komande.                                       |
| `\h INSERT`                 | Pomoć za SQL sintaksu.                                              |
| `\conninfo`                 | Aktivni endpoint, baza i rola.                                      |
| `\l+`                       | Baze i dodatne informacije vidljive roli.                           |
| `\c dbname`                 | Menja aktivnu bazu konekcije; nije SQLite `ATTACH`.                 |
| `\dn+`, `\dt+`, `\d+ table` | Pregled šema, tabela i objekata.                                    |
| `\du+`                      | Pregled rola i atributa.                                            |
| `\dp`                       | Pregled privilegija nad tabelama i pogledima.                       |
| `\df`                       | Pregled funkcija.                                                   |
| `\timing on`                | Prikaz vremena izvršavanja upita u klijentu.                        |
| `\x auto`                   | Prošireni prikaz rezultata kada je pogodan.                         |
| `\pset pager off`           | Isključuje pager za izlaz u toj sesiji.                             |
| `\i script.sql`             | Učita fajl relativno prema radnom direktorijumu klijenta.           |
| `\ir script.sql`            | Učita fajl relativno prema direktorijumu tekuće skripte.            |
| `\o output.txt` / `\o`      | Preusmerava izlaz u fajl / vraća ga na terminal. Proveri odredište. |

`psql` meta-komande počinju sa `\` i ne završavaju se tačka-zarezom; SQL se završava sa `;`. `\dt` bez rezultata ne mora značiti da nema objekata u drugim šemama: navedi šemu (`\dt public.*`) ili proveri `search_path`.

### Skripte i automatizacija

```bash
psql -X -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/example.sql
```

- `-X` čini rezultat nezavisnim od ličnog `~/.psqlrc`.
- `-f` izvršava fajl; relativna putanja se računa od shell radnog direktorijuma.
- `-v ON_ERROR_STOP=1` zaustavlja skriptu na prvoj SQL grešci i daje neuspešan izlazni status.
- `-c` izvršava jednu SQL naredbu ili jednu `psql` meta-komandu. Ne kombinuje SQL i meta-komande u istom `-c` argumentu; za mešani sadržaj koristi `.sql` fajl sa `-f`.
- `-l` prikazuje baze koristeći podrazumevanu konekciju; `-A -t` uklanja tabelarno formatiranje i nazive kolona za skriptovanje.
- `--single-transaction` (`-1`) obuhvata `-c`/`-f` naredbe jednom transakcijom. Ne koristi ga za skripte koje sadrže `BEGIN`/`COMMIT`, `CREATE DATABASE`, `VACUUM` ili druge naredbe koje ne mogu da rade u transakciji.

Promenljive okruženja `PGHOST`, `PGPORT`, `PGDATABASE` i `PGUSER` mogu popuniti podrazumevane vrednosti; eksplicitne opcije su lakše za pregled u kursnim primerima. Za prijavu bez interaktivnog prompta koristi samo bezbedno podešen fajl tajni sa ograničenim dozvolama, nikad `PGPASSWORD` u komandnoj liniji ili deljenom fajlu.

### `COPY` naspram `\copy`

```text
\copy target_table(col_a, col_b) FROM 'local.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT col_a, col_b FROM target_table) TO 'local.csv' WITH (FORMAT csv, HEADER true)
```

`\copy` čita/piše fajl na računaru gde radi `psql`, koristeći dozvole lokalnog korisnika. SQL `COPY` je serverska naredba: putanja pripada serveru, a potrebne su i serverske privilegije. Za uvoz prvo proveri zaglavlje, redosled kolona, kodiranje, separator i da li je cilj prava tabela. Izvoz može prepisati lokalni fajl; koristi novo odredište.

## 3. Sistemska inspekcija

### Trenutna sesija i objekti

```sql
SELECT current_database() AS database_name,
       current_user AS role_name,
       current_schema() AS current_schema,
       current_setting('port') AS configured_port,
       inet_server_addr() AS tcp_address,
       inet_server_port() AS tcp_port;

SHOW search_path;
```

Kod Unix socket konekcije `inet_server_addr()` i `inet_server_port()` mogu biti `NULL`; to ne znači da konekcija nije uspela. `current_setting('port')` i `\conninfo` pomažu da proveriš port. `search_path` određuje pretragu nešifrovanih imena; u trajnom kodu koristi šema-kvalifikovana imena gde je to smisleno.

```sql
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_type = 'BASE TABLE'
  AND table_schema NOT IN ('pg_catalog', 'information_schema')
ORDER BY table_schema, table_name;

SELECT rolname, rolcanlogin
FROM pg_roles
ORDER BY rolname;
```

`information_schema` pruža standardizovane poglede na objekte vidljive korisniku; `pg_catalog` sadrži PostgreSQL-specifične kataloge i poglede. Ovi upiti su samo za čitanje. Ne menjaj sistemske kataloge direktno.

### Aktuelne sesije

```sql
SELECT pid, usename, datname, state, wait_event_type, wait_event,
       query_start, left(query, 120) AS query_preview
FROM pg_stat_activity
WHERE datname = current_database()
ORDER BY query_start DESC NULLS LAST;
```

Vidljivost sesija drugih korisnika zavisi od privilegija. `pg_stat_activity` je uvid u stanje servera, ne potpuni audit log; SQL tekst može sadržati osetljive vrednosti, zato ga ne eksportuj ili deli bez provere.

## 4. Upitni obrazac i logičke zamke

```sql
SELECT expression AS alias
FROM schema.table AS t
JOIN other_table AS o ON o.id = t.other_id
WHERE row_condition
GROUP BY grouping_expression
HAVING aggregate_condition
ORDER BY sort_key NULLS LAST, unique_tie_breaker
LIMIT page_size OFFSET row_offset;
```

Logički mentalni model je `FROM`/`JOIN` → `WHERE` → `GROUP BY`/agregati → `HAVING` → izlazni izrazi → `DISTINCT` → `ORDER BY` → `LIMIT`. To nije obećanje o fizičkom planu; PostgreSQL planer može preurediti bezbedne operacije.

### `NULL`, predikati i obrasci

| Potreba                 | Obrazac                              | Napomena                                                               |
| ----------------------- | ------------------------------------ | ---------------------------------------------------------------------- |
| Nedostajuća vrednost    | `col IS NULL` / `IS NOT NULL`        | `= NULL` nije ispravna provera.                                        |
| NULL-bezbedno poređenje | `a IS DISTINCT FROM b`               | Vraća običan boolean i tretira `NULL` kao uporedivu vrednost.          |
| Zamena za `NULL`        | `COALESCE(a, b, fallback)`           | Vraća prvi argument koji nije `NULL`.                                  |
| Bezbedna deljenja       | `numerator / NULLIF(denominator, 0)` | Izbegava deljenje nulom tako što rezultat postaje `NULL`.              |
| Skup vrednosti          | `col IN (...)`                       | `NOT IN` sa `NULL` u skupu može dati `UNKNOWN`; razmotri `NOT EXISTS`. |
| Opseg                   | `col BETWEEN low AND high`           | Uključuje obe granice.                                                 |
| Nepoređen case          | `name ILIKE 'jo%'`                   | PostgreSQL specifično; nije prenosiv standardni obrazac.               |
| Regex                   | `text ~ pattern`, `text ~* pattern`  | PostgreSQL operatori; `~*` je case-insensitive.                        |

`WHERE` zadržava samo `TRUE`; i `FALSE` i `UNKNOWN` se odbacuju. Uslove sa `AND`/`OR` grupiši zagradama. `LIKE` koristi `%` za niz i `_` za jedan znak; `ILIKE` je PostgreSQL proširenje. SQLite `GLOB` nema direktan PostgreSQL ekvivalent; `LIKE`, `SIMILAR TO` i POSIX regex imaju različitu sintaksu i pravila.

### Sortiranje i straničenje

```sql
ORDER BY created_at DESC NULLS LAST, id DESC
LIMIT 50 OFFSET 100;
```

`ORDER BY` je neophodan za garantovan redosled, a jedinstveni dodatni ključ daje stabilan redosled kada se vrednosti ponavljaju. Veliki `OFFSET` može biti skup i pomerati rezultate dok se podaci menjaju. Za cursor/keyset straničenje koristi jedinstveni, monotoni ključ:

```sql
SELECT id, created_at, payload
FROM event_log
WHERE (created_at, id) < (TIMESTAMPTZ '2026-01-01 00:00:00+00', 9000)
ORDER BY created_at DESC, id DESC
LIMIT 50;
```

Vrednosti primera su cursor placeholder-i, ne fiksni kursni podaci. Pazi na nullable sort ključeve i izaberi jedinstven redosled za ponovljivo straničenje.

## 5. Relacije, agregati i kombinovanje rezultata

### Spajanja

```sql
SELECT a.artist_id, a.name, al.album_id, al.title
FROM public.artists AS a
LEFT JOIN public.albums AS al
       ON al.artist_id = a.artist_id;
```

`INNER JOIN` zadržava poklapanja; `LEFT JOIN` zadržava sve redove leve strane i NULL-popunjava desnu stranu bez poklapanja; `FULL JOIN` zadržava redove obe strane; `CROSS JOIN` pravi kartezijev proizvod. `SELF JOIN` koristi tabelu dva puta sa različitim aliasima.

Filter desne tabele u `ON` uslovu za `LEFT JOIN` ograničava poklapanja, ali zadržava leve redove. Isti filter u `WHERE` može ukloniti NULL-proširene redove. Za redove bez poklapanja testiraj primarni ključ desne tabele sa `IS NULL`, ne neku opcionu kolonu koja može legitimno biti NULL.

### Agregati

```sql
SELECT customer_id,
       COUNT(*) AS row_count,
       COUNT(total) AS known_totals,
       COUNT(DISTINCT total) AS distinct_totals,
       SUM(total) FILTER (WHERE total > 0) AS positive_total,
       AVG(total) AS average_total,
       STRING_AGG(status, ', ' ORDER BY status) AS statuses
FROM invoices
GROUP BY customer_id
HAVING COUNT(*) > 1;
```

`COUNT(*)` broji redove, `COUNT(expr)` ignoriše NULL, a `COUNT(DISTINCT expr)` broji jedinstvene nenulte vrednosti. Većina agregata ignoriše `NULL`; `SUM` ili `AVG` nad praznim ulazom mogu vratiti `NULL`. `COALESCE` koristi samo kada poslovno pravilo zaista tumači odsustvo kao nulu. Spojevi jedan-prema-više mogu umnožiti vrednosti pre agregiranja; definiši šta svaki izlazni red predstavlja.

`WHERE` filtrira redove pre grupisanja, `HAVING` filtrira grupe. PostgreSQL uglavnom zahteva da izabrane neagregirane kolone budu grupisane ili funkcionalno zavisne od grupnih ključeva; ne oslanjaj se na SQLite-ovo labavije ponašanje sa „bare columns“.

`GROUP BY a, b` grupiše kombinacije ključeva, a redovi sa istim `NULL` ključem pripadaju istoj grupi. PostgreSQL prepoznaje funkcionalnu zavisnost naročito kada grupisani ključ obuhvata primarni ključ tabele; nemoj pretpostaviti da će prepoznati svaku zavisnost koja važi samo u poslovnom modelu. Bez `GROUP BY`, agregat nad praznim ulazom ipak vraća jedan red: `COUNT(*)` je `0`, a `SUM`, `AVG`, `MIN`, `MAX` i `STRING_AGG` su `NULL`. Sa `GROUP BY`, prazan ulaz ne proizvodi grupe; grupa koja postoji, ali u kojoj su sve agregirane vrednosti `NULL`, ostaje prisutna. `HAVING` može filtrirati i jedinu implicitnu grupu kada nema `GROUP BY`.

`WHERE` menja ulaz svih agregata, `FILTER (WHERE ...)` samo ulaz funkcije uz koju stoji, a `HAVING` odlučuje koje već formirane grupe ostaju. `STRING_AGG` ignoriše ulazne vrednosti `NULL`, ali uključuje prazan tekst; unutrašnji `ORDER BY` određuje redosled elemenata u tekstu, dok spoljašnji `ORDER BY` sortira grupe ili rezultatne redove.

Prati i stvarni tip rezultata, ne samo prikazanu vrednost:

| Agregat i tip ulaza                    | Tip rezultata      |
| -------------------------------------- | ------------------ |
| `COUNT(*)` / `COUNT(expression)`       | `bigint`           |
| `AVG(smallint/integer/bigint/numeric)` | `numeric`          |
| `AVG(real/double precision)`           | `double precision` |
| `SUM(smallint/integer)`                | `bigint`           |
| `SUM(bigint)`                          | `numeric`          |
| `SUM(real/double precision)`           | isti floating tip  |

`numeric` čuva decimalnu semantiku; u SQLAlchemy rezultat nemoj pretvarati u Python `float` ako želiš da sačuvaš preciznost. Prosek proseka grupa nije automatski ukupni prosek: kada grupe imaju različit broj redova, koristi ponderisanje brojem posmatranja ili računaj `AVG` direktno nad izvornim redovima. Za detaljan lokalni sled funkcija i primera pogledaj [mapu oblasti 06](../06_postgresql_aggregate_functions/README.md).

### CTE i skupovne operacije

```sql
WITH RECURSIVE tree(node_id, parent_id, depth) AS (
    SELECT id, parent_id, 0
    FROM nodes
    WHERE parent_id IS NULL
  UNION ALL
    SELECT child.id, child.parent_id, tree.depth + 1
    FROM nodes AS child
    JOIN tree ON child.parent_id = tree.node_id
)
SELECT node_id, parent_id, depth
FROM tree
ORDER BY depth, node_id;
```

Rekurzivni CTE mora imati zaustavljanje kroz podatke ili eksplicitan uslov; ciklus u relacijama može inače stvarati veoma dug rad. `UNION` uklanja duplikate, `UNION ALL` ih čuva; `INTERSECT` i `EXCEPT` kombinuju skupove kompatibilnih kolona. PostgreSQL može inline-ovati ili materijalizovati CTE prema upitu i planu; CTE nije automatski privremena tabela ili optimizaciona barijera.

## 6. Prozorske funkcije

```sql
SELECT artist_id,
       album_id,
       title,
       ROW_NUMBER() OVER (
           PARTITION BY artist_id
           ORDER BY title, album_id
       ) AS row_num,
       LAG(title) OVER (
           PARTITION BY artist_id
           ORDER BY title, album_id
       ) AS previous_title,
       COUNT(*) OVER (PARTITION BY artist_id) AS albums_per_artist
FROM public.albums;
```

Prozorska funkcija čuva pojedinačne redove, za razliku od `GROUP BY`. `PARTITION BY` stvara logičke grupe, a `ORDER BY` i okvir prozora određuju koje redove funkcija vidi. Česte funkcije su `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE` i agregati sa `OVER`.

Podrazumevani okvir sa `ORDER BY` može proizvesti kumulativni rezultat; `LAST_VALUE` često ne daje ceo partition bez eksplicitnog okvira:

```sql
SUM(amount) OVER (
    PARTITION BY account_id
    ORDER BY posted_at, id
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS running_total
```

Dodaj jedinstveni tie-breaker da bi rangiranje bilo ponovljivo. Razlikuj `ROWS`, `RANGE` i `GROUPS`; njihova semantika pri duplikatima sort ključa nije ista.

## 7. Tipovi, identiteti, ograničenja i DDL

### Tipovi

| Namena                           | Tipovi i napomene                                                                               |
| -------------------------------- | ----------------------------------------------------------------------------------------------- |
| Celi brojevi                     | `smallint`, `integer`, `bigint`; izaberi opseg koji odgovara podacima.                          |
| Novac/tačna decimalna aritmetika | `numeric(p, s)`; izbegavaj `real`/`double precision` za tačne iznose.                           |
| Tekst                            | `text`, `varchar(n)`; ograničenje dužine koristi samo kada je poslovno pravilo.                 |
| Boolean                          | `boolean`; `TRUE`, `FALSE`, `NULL`.                                                             |
| Datum/vreme                      | `date`, `time`, `timestamp`, `timestamptz`; vremenska zona je deo tumačenja trenutka.           |
| JSON                             | `json` čuva tekstualni oblik; `jsonb` parsirani format podržava efikasnu obradu i indeksiranje. |
| UUID/binarno                     | `uuid`, `bytea`.                                                                                |
| Nizovi                           | `integer[]`, `text[]`; korisni, ali ne zamenjuju relacijski model za svaku višestruku vrednost. |

Nequoted identifikatori se prevode u mala slova. `"ArtistId"` je case-sensitive ime različito od `artist_id`; u kursnoj PostgreSQL Chinook šemi SQLite `ArtistId` je preveden u `artist_id`.

### Tabela, ključevi i ograničenja

```sql
CREATE TABLE customers (
    customer_id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    email text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT customers_email_unique UNIQUE (email),
    CONSTRAINT customers_email_not_blank CHECK (length(trim(email)) > 0)
);

CREATE TABLE orders (
    order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL
        REFERENCES customers(customer_id) ON DELETE RESTRICT,
    amount numeric(12, 2) NOT NULL CHECK (amount >= 0)
);

CREATE INDEX orders_customer_id_idx ON orders (customer_id);
```

`PRIMARY KEY` podrazumeva jedinstvenost i `NOT NULL`. `FOREIGN KEY` sprečava reference koje ne postoje; PostgreSQL ne pravi automatski indeks na koloni koja referencira roditelja, pa dodaj ga kada obrasci upita i održavanja opravdaju. `CHECK` koji evaluira u `UNKNOWN` zbog `NULL` ne odbija red; kombinuj ga sa `NOT NULL` kada je obavezno. `DEFAULT` važi kada kolona nije navedena, ne kada se eksplicitno prosledi `NULL`.

`GENERATED ... AS IDENTITY` je standardni izbor za generisane ID vrednosti. `GENERATED ALWAYS` odbija eksplicitni ID osim uz odgovarajuću override sintaksu; `BY DEFAULT` dozvoljava prosleđenu vrednost. `SERIAL` je stariji PostgreSQL pseudo-tip koji se oslanja na sekvencu.

`UNIQUE` podrazumevano tretira više `NULL` vrednosti kao različite. PostgreSQL podržava `UNIQUE NULLS NOT DISTINCT` kada pravilo zahteva da se NULL smatra istim, ali proveri verziju i sintaksu. Ako kombinacija kolona mora biti jedinstvena, koristi kompozitno ograničenje; izostanak `NOT NULL` može dozvoliti redove koji ga praktično zaobilaze preko NULL.

### Bezbedna promena šeme

```sql
ALTER TABLE orders
ADD COLUMN note text;

DROP TABLE IF EXISTS orders RESTRICT;
```

`ALTER TABLE` menja trajnu šemu. `DROP TABLE` uklanja objekat, a ne samo redove; `CASCADE` može ukloniti zavisne objekte i zato se ne koristi kao brzo rešenje za grešku. `CREATE DATABASE` i neke administrativne komande ne mogu da se pokreću u običnom transakcionom bloku. Promene produkcione šeme sprovodi kontrolisana migracija, ne ad-hoc `create_all()` ili ručni `DROP`.

PostgreSQL ne koristi SQLite `PRAGMA user_version` za migracije. Aplikacije obično prate verzije šeme pomoću migracionog alata kao što je Alembic. Svaka migracija treba da bude pregledljiva, ponovljiva u poznatom redosledu i proverena nad odgovarajućim okruženjem; proceni zaključavanja i vreme koje `ALTER TABLE` može zahtevati. DDL je često transakcioni u PostgreSQL-u, ali ne sve komande: `CREATE DATABASE`, `VACUUM` i `CREATE INDEX CONCURRENTLY` ne mogu se obaviti u uobičajenom transakcionom bloku.

## 8. `INSERT`, `UPDATE`, `DELETE`, UPSERT i `MERGE`

```sql
INSERT INTO orders (customer_id, amount)
VALUES (42, 19.95), (42, 12.50)
RETURNING order_id, customer_id, amount;

UPDATE orders
SET amount = amount * 1.05
WHERE customer_id = 42
RETURNING order_id, amount;

DELETE FROM orders
WHERE order_id = 9001
RETURNING order_id;
```

Pre `UPDATE` ili `DELETE` pokreni isti `WHERE` kao `SELECT`. Bez `WHERE` svi redovi mogu biti promenjeni ili obrisani. `RETURNING` daje rezultat pogođenih redova i omogućava proveru bez zasebnog upita. Proveri broj redova; nula redova nije SQL greška.

```sql
INSERT INTO customers (email)
VALUES ('person@example.test')
ON CONFLICT (email)
DO UPDATE SET email = EXCLUDED.email
RETURNING customer_id, email;
```

Upsert zahteva konfliktni PK/unique indeks ili ograničenje. `EXCLUDED` predstavlja predloženi red. Nemoj koristiti upsert da prikriješ neispravne ulaze ili nepoznate konflikte; razjasni koja ograničenja i kolone čine identitet zapisa.

PostgreSQL 15+ podržava `MERGE` za uslovno usklađivanje izvora i cilja:

```sql
MERGE INTO target AS t
USING source AS s
ON t.id = s.id
WHEN MATCHED THEN UPDATE SET value = s.value
WHEN NOT MATCHED THEN INSERT (id, value) VALUES (s.id, s.value);
```

Proveri verziju i složenost poslovnih pravila pre izbora između `MERGE` i `INSERT ... ON CONFLICT`.

`UPDATE ... FROM` i `DELETE ... USING` su korisni PostgreSQL oblici, ali svaki ciljni red treba da ima najviše jedno nameravano poklapanje izvora. Ako izvor vrati više redova za isti cilj, rezultat ažuriranja može biti neočekivan.

## 9. Transakcije, izolacija i zaključavanja

```sql
BEGIN;
SAVEPOINT before_change;
UPDATE accounts
SET balance = balance - 25.00
WHERE account_id = 10
RETURNING account_id, balance;
-- proveri stanje i odgovarajuću drugu stranu transakcije
ROLLBACK TO SAVEPOINT before_change;
COMMIT;
```

`COMMIT` čini izmene trajnim; `ROLLBACK` odbacuje samo nepotvrđen rad. U `psql`-u je autocommit podrazumevan van eksplicitne transakcije. PostgreSQL podrazumevano koristi `READ COMMITTED`; svaka naredba može videti noviji snapshot nego prethodna. Jači nivoi izolacije mogu zahtevati retry kada dođe do serialization failure.

MVCC (_Multi-Version Concurrency Control_) omogućava čitanjima da vide konzistentne verzije dok se drugi rad odvija; zaključavanja i konflikti upisa i dalje postoje. Za kritičnu izmenu razmotri `SELECT ... FOR UPDATE` unutar transakcije:

```sql
BEGIN;
SELECT balance
FROM accounts
WHERE account_id = 10
FOR UPDATE;
-- proveri uslove, zatim izvrši UPDATE
COMMIT;
```

`SKIP LOCKED` je specijalizovan za worker/queue obrasce, ne generičko „ubrzanje“. `SET LOCAL lock_timeout = '2s'` ili `statement_timeout` mogu ograničiti čekanje samo u transakciji. Ne drži transakcije nepotrebno otvorene; to može zadržati snapshot-e i otežati vacuum.

## 10. Indeksi, planner i `EXPLAIN`

| Indeks | Uobičajen slučaj                                        | Važno                                                           |
| ------ | ------------------------------------------------------- | --------------------------------------------------------------- |
| B-tree | `=`, opsezi i redosled po običnim skalarnim vrednostima | Podrazumevani izbor; nije koristan za svaki upit.               |
| GIN    | `jsonb`, full-text i neke kolekcije                     | Dobar za pretragu sadržaja; održavanje/upisi mogu biti skuplji. |
| GiST   | prostorni, opsežni i prilagođeni operatori              | Ponašanje zavisi od operator klase.                             |
| BRIN   | veoma velike fizički korelisane tabele                  | Mali indeks; nije zamena za B-tree na svakom filteru.           |

```sql
CREATE INDEX orders_customer_created_idx
ON orders (customer_id, created_at DESC);

CREATE INDEX orders_open_partial_idx
ON orders (created_at)
WHERE status = 'open';

CREATE INDEX events_payload_gin_idx
ON events USING GIN (payload jsonb_path_ops);
```

Razmotri redosled kolona u složenom indeksu, selectivity, upite koji ga koriste, prostor i cenu pisanja. Partial index pokriva samo redove koji zadovoljavaju uslov; expression index zahteva da se upiti izraze na kompatibilan način. `CREATE INDEX CONCURRENTLY` smanjuje blokiranje upisa, ali traje duže, može ostaviti invalidan indeks pri grešci i ne može se izvršiti unutar običnog transakcionog bloka.

### Pokrivajući indeksi i index-only scan

`INCLUDE` dodaje payload kolone u B-tree indeks bez toga da one postanu ključevi za pretragu ili sortiranje:

```sql
CREATE INDEX orders_customer_date_covering_idx
ON orders (customer_id, created_at DESC)
INCLUDE (status, amount);
```

Ovakav indeks može omogućiti index-only scan kada upit traži samo kolone koje indeks čuva, ali to nije garancija: PostgreSQL mora i da utvrdi vidljivost redova. Visibility map omogućava izbegavanje heap posete za all-visible stranice; na često menjanoj tabeli heap fetch može i dalje biti potreban. Pokrivajući indeks zauzima više prostora i povećava cenu izmena, zato ga dodaj samo za provereni, čest upit. GIN indeks ne podržava index-only scan; B-tree ga podržava, a GiST/SP-GiST samo za odgovarajuće operator klase.

```sql
EXPLAIN
SELECT order_id, amount
FROM orders
WHERE customer_id = 42
ORDER BY created_at DESC
LIMIT 20;
```

`EXPLAIN` prikazuje procenu planera, ne merenje stvarnog vremena. Proveri procenjeni broj redova, skeniranje, join strategiju, sortiranje i procenjene troškove; cost nije broj milisekundi. Sekvencijalno skeniranje može biti najbolji plan za malu tabelu ili širok rezultat.

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, amount
FROM orders
WHERE customer_id = 42;
```

`EXPLAIN ANALYZE` zaista izvršava upit i izveštava stvarne redove/vreme; čak i `SELECT` može pozvati funkciju sa sporednim efektima. Nad DML-om menja podatke. Koristi ga tek kada razumeš posledice i, po potrebi, zaštiti DML transakcijom koju možeš poništiti. `ANALYZE` ažurira statistike planera; ne mešaj ga sa `EXPLAIN ANALYZE`.

### Procene planera i višekolonska statistika

Kada `EXPLAIN` procenjeni broj redova značajno odstupa od stvarnog, prvo proveri svežinu statistika i da li su filterovane kolone korelisane. `ANALYZE` prikuplja pojedinačne statistike; extended statistics mogu da opišu zavisnosti, broj različitih kombinacija (`ndistinct`) ili najčešće kombinacije vrednosti (`mcv`) između više kolona:

```sql
CREATE STATISTICS orders_region_status_stats (dependencies, mcv)
ON region, status
FROM orders;

ANALYZE orders;
```

Dodaj samo tip statistike koji odgovara grešci procene; ovo ne stvara indeks i ne ubrzava samo po sebi skeniranje. Ponovo uporedi procenu i stvarni izlaz plana. `EXPLAIN (ANALYZE, BUFFERS)` pomaže da se razdvoje redovi, vreme i heap/index buffer čitanja; poredi iste upite i reprezentativne parametre.

## 11. JSONB, full-text i složene analize

### JSON

```sql
SELECT payload -> 'customer' AS customer_json,
       payload ->> 'status' AS status_text,
       payload @> '{"status":"paid"}'::jsonb AS is_paid
FROM events;
```

`json` čuva ulaz kao tekst; `jsonb` čuva parsiranu strukturu, efikasniju za obradu i indeksiranje, ali ne čuva redosled ključeva ili izvorno razmicanje. `->` vraća JSON, `->>` tekst; `@>` proverava sadržavanje. Indeksiraj samo stvarno korišćene upite. Za česte filtere ili relacije često je bolje izdvojiti podatak u tipizovanu kolonu.

### Full Text Search

```sql
SELECT document_id
FROM documents
WHERE to_tsvector('english', body)
      @@ plainto_tsquery('english', 'database indexing');
```

`tsvector` je normalizovana reprezentacija dokumenta, `tsquery` opisuje upit, a `@@` proverava poklapanje. Jezička konfiguracija utiče na stemming i stop-reči. Za veće skupove napravi odgovarajući GIN indeks i proveri plan.

### Window / top-N / running total

```sql
WITH ranked AS (
    SELECT category_id, item_id, score,
           ROW_NUMBER() OVER (
               PARTITION BY category_id
               ORDER BY score DESC, item_id
           ) AS position
    FROM item_scores
)
SELECT category_id, item_id, score
FROM ranked
WHERE position <= 3
ORDER BY category_id, position;
```

Za top-N po grupi `ROW_NUMBER` vraća tačno do N redova po grupi; `RANK` i `DENSE_RANK` čuvaju izjednačene rezultate različito. `SUM(...) OVER (...)` može da formira kumulativne vrednosti bez grupisanja izlaznih redova.

## 12. Pogledi, funkcije i trigeri

- **View** (`CREATE VIEW`) čuva upit i prilikom čitanja računa rezultate nad osnovnim objektima.
- **Materialized view** čuva rezultat fizički i mora se osvežavati (`REFRESH MATERIALIZED VIEW`); rezultat može zastareti između osvežavanja.
- **Trigger** se aktivira pri događajima kao `INSERT`, `UPDATE` ili `DELETE`; koristan je za pravila koja treba da važe na serveru, ali može sakriti sporedne efekte iza DML-a.
- **Function** vraća vrednost ili skup rezultata; **procedure** se poziva posebnom sintaksom i može imati različita pravila za transakcije.

```sql
CREATE VIEW active_orders AS
SELECT order_id, customer_id, created_at
FROM orders
WHERE status = 'open';
```

Pre izmene preko view-a proveri da li je view updatable ili mu je potreban `INSTEAD OF` trigger. Nemoj zaključiti da je naziv `VIEW` read-only. Triggeri i funkcije utiču na `EXPLAIN ANALYZE`, DML, dozvole i ponašanje aplikacije; pregledaj definicije pre izmena.

## 13. Uvoz, izvoz, backup i restore

### CSV

```text
\copy staging_table(col_a, col_b) FROM 'input.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT col_a, col_b FROM staging_table) TO 'output.csv' WITH (FORMAT csv, HEADER true)
```

CSV zaglavlje ne proverava automatski da li imena kolona odgovaraju cilju u svim slučajevima. Koristi staging tabelu, validiraj tipove i broj redova, pa tek onda prenesi odobrene podatke u cilj.

### Logički dump

```bash
pg_dump -Fc -h /var/run/postgresql -p 5433 -d sql_learning -f backup.dump
pg_restore --list backup.dump
```

- `pg_dump` radi nad jednom bazom i pravi logički dump; `-Fc` bira PostgreSQL custom archive format.
- `pg_restore --list` pregleda arhivu; `pg_restore -d prazna_baza backup.dump` vraća custom format u postojeću bazu.
- Plain SQL dump može se izvršiti preko `psql -X -v ON_ERROR_STOP=1 -d prazna_baza -f backup.sql`.
- Za role i druge globalne objekte na nivou klastera potreban je odgovarajući zaseban postupak; običan `pg_dump` jedne baze nije kompletna fizička kopija klastera.
- Testiraj restore u novoj, praznoj bazi. Opcije `--clean`, `--create` i `CASCADE` mogu obrisati ili menjati objekte; ne koristi ih dok ne pregledaš ciljni server i dokumentaciju.
- Backup fajl može sadržati sve poslovne podatke. Zaštiti ga, proveri lokaciju i ne dodaj ga u Git bez odobrenja.

Fizički backup, PITR, WAL arhiviranje i replikacija imaju drugačiji opseg od `pg_dump`; izaberi metod prema RPO/RTO i operativnim zahtevima, ne samo prema veličini baze.

Postoje tri osnovne strategije: logički SQL dump, fizički backup direktorijuma/klastera i kontinuirano arhiviranje WAL-a. PITR zahteva upotrebljiv osnovni backup i neprekinut potreban niz arhiviranih WAL segmenata; sam `pg_dump` ne može da reprodukuje WAL i zato nije PITR backup. Logički dump jedne baze nije potpuna kopija globalnih objekata klastera kao što su role i tablespaces; za njih se pravi zaseban, zaštićen globalni dump, na primer `pg_dumpall --globals-only`. Fizički backup nije ručno kopiranje aktivnog data direktorijuma: koristi podržani dosledan postupak kao `pg_basebackup` ili koordinisan snapshot prema zvaničnoj dokumentaciji. Streaming replika poboljšava dostupnost, ali nije rezervna kopija: greška ili neželjeno brisanje može se preneti i na repliku. Za svaku strategiju dokumentuj RPO (najveći prihvatljiv gubitak podataka), RTO (najduže prihvatljivo vreme oporavka) i redovno probaj restore u izolovanom okruženju.

## 14. Održavanje i operativne komande

```sql
ANALYZE public.orders;
VACUUM (ANALYZE) public.orders;
```

`ANALYZE` prikuplja statistike za planer. `VACUUM` obeležava prostor koji MVCC verzije više ne koriste i podržava održavanje tabele; autovacuum obično obavlja rutinski posao. `VACUUM FULL` prepisuje tabelu i zahteva snažno zaključavanje, pa nije rutinska komanda za „popravku performansi“. Običan `VACUUM` ne može da se pokrene unutar standardnog transakcionog bloka.

`pg_stat_activity` pomaže pri pregledu aktivnih sesija; `pg_stat_user_tables` i `pg_stat_user_indexes` izlažu statistike koje zavise od prikupljanja/privilegija. Broj skeniranja sam po sebi nije dokaz da indeks treba dodati ili ukloniti.

## 15. Dozvole i bezbednost

```sql
CREATE ROLE report_reader LOGIN;
GRANT CONNECT ON DATABASE reporting TO report_reader;
GRANT USAGE ON SCHEMA public TO report_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO report_reader;
```

Ovo je obrazac za prilagođavanje administratora, ne primer za naslepo izvršavanje. `GRANT` na postojeće tabele ne mora automatski važiti za buduće tabele; za njih se razmatraju default privileges. Rola treba da ima najmanji potreban pristup, a superuser se ne koristi za aplikacioni rad.

U aplikaciji parametri nisu tekstualna konkatenacija:

```python
from sqlalchemy import text

statement = text("SELECT id, name FROM artists WHERE artist_id = :artist_id")
rows = session.execute(statement, {"artist_id": requested_id})
```

Nazive tabela/kolona koji ne mogu biti bind parametrima validiraj allowlist-om ili SQLAlchemy expression API-jem. SQLAlchemy `Session` koristi transakcije i konekcije `Engine`-a; `psql` meta-komande nisu SQL/Python pozivi.

Funkcija `SECURITY DEFINER` izvršava se sa privilegijama vlasnika funkcije, zato pažljivo ograniči ko može da je poziva i ko može da menja objekte koje ona koristi. U definiciji šeme kvalifikuj imena ili postavi bezbedan, kontrolisan `search_path`; šema u kojoj nepouzdana rola može da kreira objekte ne sme da presretne imena funkcija ili tabela koje privilegovani kod koristi.

## 16. PostgreSQL naspram SQLite — šta proveriti pri migraciji

| Tema              | PostgreSQL                                                                | SQLite                                                                                                        |
| ----------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| Konekcija         | Server, klaster, port, baza, rola.                                        | Proces otvara putanju do fajla; konekcija ima `main` i eventualni `ATTACH`.                                   |
| Namespace         | `database.schema.table`; obična konekcija radi u jednoj bazi.             | `alias.table` za `main` ili priključenu bazu unutar iste konekcije.                                           |
| Tipovi            | Strogi tipovi, `boolean`, `date`, `timestamptz`, `numeric`, `jsonb`.      | Afinitet tipa; datumi/boolean vrednosti obično su predstavljeni tekstom ili brojem.                           |
| Identiteti        | `GENERATED ... AS IDENTITY`; sekvence.                                    | Tačan `INTEGER PRIMARY KEY` u rowid tabeli ima posebno ponašanje; `AUTOINCREMENT` nije podrazumevana potreba. |
| Nazivi            | Nequoted identifikatori postaju mala slova; koristi `snake_case`.         | Postojeće Chinook kolone mogu biti `ArtistId`, `AlbumId`.                                                     |
| Operator/pattern  | `ILIKE`, `SIMILAR TO`, regex; nema SQLite `GLOB`.                         | `LIKE`, `GLOB`, `COLLATE`/`NOCASE` po SQLite pravilima.                                                       |
| Foreign keys      | Sprovodi ih server uz privilegije i transakcije.                          | Proveri `PRAGMA foreign_keys` na svakoj konekciji.                                                            |
| Više baza         | `\connect` menja bazu; cross-database zahteva posebno podešen FDW/dblink. | `ATTACH DATABASE` može učiniti više baza dostupnim istoj konekciji.                                           |
| Podela rada       | MVCC i row/table locks, više istovremenih upisa.                          | Fajl baza; konkurentnost upisa ima druga ograničenja, WAL menja obrazac čitanja/upisa.                        |
| Pristup po redu   | Roles/privileges i opciona RLS politika mogu ograničiti vidljive redove.  | Nema ugrađenog SQL row-level user/role sistema; aplikacija i OS pristup štite fajl.                           |
| Particionisanje   | Native RANGE/LIST/HASH partitioning i partition pruning.                  | Nema ekvivalentnog ugrađenog partitioned-table mehanizma.                                                     |
| Visoka dostupnost | WAL, fizička/logička replikacija, standby i failover arhitektura.         | Nema ugrađenu server-side replika klastera; kopiranje i replikacija zavise od SQLite alata/aplikacije.        |
| Backup            | `pg_dump` logički export jedne baze; fizički backup je odvojena metoda.   | `.dump` SQL tekst; `.backup` SQLite kopija fajla/baze.                                                        |

Prenosivi SQL nije garancija identičnog ponašanja. Pri prelasku ponovo proveri tipove, kolacije, `NULL`, datume, generisanje ID-jeva, ograničenja, transakcije, funkcije, identifikatore i plan izvršavanja.

## 17. Kontrolna lista pre izvršavanja

1. Proveri `psql --version`, `SELECT version()` i `\conninfo`.
2. Potvrdi port, klaster, bazu, rolu i šemu.
3. Pregledaj celu skriptu pre `\i` ili `-f`; `\i` izvršava sadržaj fajla.
4. Pre DML-a pokreni predikatski `SELECT` i proveri broj redova.
5. Za rizične izmene koristi eksplicitnu transakciju, odgovarajući backup i jasno definisan rollback plan.
6. Pre `EXPLAIN ANALYZE`, triggera, funkcije ili DDL-a razumi sporedne efekte.
7. Ne koristi Chinook za izmene; samostalne izmene ciljaj na `sql_learning` ili zasebnu namensku bazu.
8. Za restore i eksport proveri i ulaz i izlaznu putanju, privilegije, prostor i osetljivost podataka.

## 18. Row-Level Security (RLS)

Row-Level Security dodaje kontrolu pristupa po redovima povrh običnih privilegija. Rola i dalje mora imati `SELECT`, `INSERT`, `UPDATE` ili `DELETE` privilegiju; RLS politika zatim odlučuje koji postojeći redovi su vidljivi ili promenljivi i koje nove vrednosti smeju da se upišu.

```sql
ALTER TABLE app.documents ENABLE ROW LEVEL SECURITY;

CREATE POLICY documents_tenant_policy
ON app.documents
FOR ALL
TO app_runtime
USING (tenant_id = current_setting('app.tenant_id', true)::uuid)
WITH CHECK (tenant_id = current_setting('app.tenant_id', true)::uuid);
```

`USING` ograničava postojeće redove koje naredba može da vidi ili menja; `WITH CHECK` validira novi sadržaj reda za `INSERT` i `UPDATE`. Kada nije aktivna nijedna odgovarajuća politika, RLS je default-deny. Politike su podrazumevano permissive i kombinuju se logičkim `OR`; restrictive politike dodaju uslov koji mora da važi zajedno sa permissive pravilima. `TRUNCATE` i `REFERENCES` ne podležu RLS proveri.

Postavi kontekst unutar iste transakcije, koristeći vrednost koju je aplikacija proverila nakon autentifikacije:

```sql
BEGIN;
SELECT set_config(
    'app.tenant_id',
    '11111111-1111-4111-8111-111111111111',
    true
);
SELECT document_id, title FROM app.documents;
COMMIT;
```

Treći argument `true` čini podešavanje lokalnim za transakciju, što smanjuje rizik da vrednost ostane na konekciji vraćenoj u pool. Ovo je samo obrazac za prenos pouzdanog tenant konteksta, ne mehanizam autentifikacije: korisnik koji može samostalno da šalje proizvoljan SQL kao ista aplikaciona rola može pokušati da promeni custom setting. Identitet mora doći iz pouzdanog aplikacionog toka, a SQL upiti moraju biti parametrizovani.

Superuser role i role sa `BYPASSRLS` uvek zaobilaze politike; vlasnik tabele ih obično zaobilazi, osim kada se uključi `FORCE ROW LEVEL SECURITY`. Testiraj politiku kao stvarna ne-vlasnička aplikaciona rola, i proveri `SELECT`, `INSERT`, `UPDATE`, `DELETE`, `NULL`/nedostajući tenant kontekst, view-e i security-definer funkcije. RLS je odbrambeni sloj, a ne zamena za testiranje dozvola i izolaciju tenant-a.

## 19. Deklarativno particionisanje

Particionisanje deli jednu logičku tabelu na fizičke particije. Koristi ga kada veličina, rok čuvanja ili poznat filter nad particionim ključem opravdavaju jednostavnije uklanjanje starih podataka i partition pruning; nije automatsko ubrzanje i ne zamenjuje odgovarajuće indekse.

```sql
CREATE TABLE measurements (
    recorded_on date NOT NULL,
    device_id bigint NOT NULL,
    value numeric NOT NULL,
    PRIMARY KEY (recorded_on, device_id)
) PARTITION BY RANGE (recorded_on);

CREATE TABLE measurements_2026_12
PARTITION OF measurements
FOR VALUES FROM ('2026-12-01') TO ('2027-01-01');
```

PostgreSQL podržava `RANGE`, `LIST` i `HASH` particionisanje. Kod `RANGE`, donja granica je uključena, a gornja isključena. Upit mora ograničiti particioni ključ da bi planer mogao da izostavi nepotrebne particije; proveri pruning pomoću `EXPLAIN`. Pruning se oslanja na granice particija, ne na indeks, pa indeks nad particionim ključem nije preduslov za pruning.

`PRIMARY KEY` ili `UNIQUE` ograničenje deklarisano na particionisanoj tabeli mora obuhvatiti sve kolone particionog ključa; bez toga PostgreSQL ne može da garantuje jedinstvenost između particija. Planiraj kreiranje budućih particija i šta se dešava ako nijedna ne pokriva nov red; `DEFAULT` particija može uhvatiti takve redove, ali može otežati kasnije dodavanje particije. `ATTACH PARTITION` može skenirati tabelu radi validacije i uzeti snažno zaključavanje; proveri dokumentaciju i pripremi odgovarajući constraint pre operacije na velikoj tabeli. Ne pravi veliki broj sitnih particija bez potrebe, jer povećavaju planiranje i administrativni teret.

## 20. Praćenje upita i statistika servera

`pg_stat_activity` pokazuje trenutne sesije, stanja, čekanja i deo SQL teksta; `pg_stat_user_tables`, `pg_stat_user_indexes` i `pg_stat_database` prikazuju akumulirane statistike. Pre poređenja proveri `pg_stat_database.stats_reset` i, po tabeli, vreme poslednjeg `ANALYZE`, `VACUUM` ili njihovih autovacuum/autoanalyze varijanti.

`pg_stat_statements` grupiše slične SQL naredbe i beleži pozive, ukupno/prosečno vreme izvršavanja, redove i druge statistike. To je ekstenzija koja mora biti učitana kroz `shared_preload_libraries` pri startu servera; dodavanje/uklanjanje zahteva restart, a izračunavanje query ID-a mora biti aktivno (`compute_query_id = auto` ili `on`, što je uobičajeno podrazumevano). Ekstenzija se zatim omogućava u svakoj bazi u kojoj se koristi.

```sql
-- Tek kada administrator omogući pg_stat_statements na serveru:
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

SELECT queryid, calls, total_exec_time, mean_exec_time, rows,
       left(query, 160) AS query_preview
FROM pg_stat_statements
WHERE dbid = (
    SELECT oid FROM pg_database WHERE datname = current_database()
)
ORDER BY total_exec_time DESC
LIMIT 20;
```

Sortiranje po ukupnom vremenu pomaže da pronađeš upite koji troše najviše ukupnih resursa; prosečno vreme samo po sebi ne pokazuje latenciju najsporijih poziva. Pregledaj i broj poziva, broj redova, plan, blokiranja i stvarni obrazac opterećenja pre promene indeksa ili SQL-a. Query tekst i telemetry tretiraj kao potencijalno osetljive podatke; ne deli ih bez pregleda. Nemoj resetovati statistiku na deljenom serveru bez dogovora.

## 21. Konekcije, session settings i vremenska ograničenja

`max_connections` ograničava istovremene server konekcije i nije cilj koji treba povećavati naslepo. Aplikacioni connection pool ograničava koliko konekcija aplikacija drži; planiraj ukupan broj preko svih worker procesa i aplikacionih instanci, a po potrebi koristi odvojeni pooler. U aplikaciji napravi `Engine`/pool jednom, koristi kratke transakcije i ne deli jednu SQLAlchemy `Session` istovremeno između zahteva ili taskova.

Označi konekcije radi dijagnostike i proveri relevantna podešavanja:

```sql
SET application_name = 'billing-worker';

SELECT name, setting, unit, context, pending_restart
FROM pg_settings
WHERE name IN (
    'max_connections',
    'statement_timeout',
    'lock_timeout',
    'idle_in_transaction_session_timeout'
)
ORDER BY name;
```

`statement_timeout` prekida predugo trajanje naredbe, `lock_timeout` ograničava samo čekanje na lock, a `idle_in_transaction_session_timeout` prekida sesije koje predugo stoje neaktivne unutar transakcije. Vrednosti su deo operativnog ugovora aplikacije, ne univerzalni tuning parametri. Za ograničenje pojedinačne migracije ili administrativne transakcije može se koristiti:

```sql
BEGIN;
SET LOCAL lock_timeout = '2s';
SET LOCAL statement_timeout = '30s';
-- izvrši i proveri ograničenu operaciju
COMMIT;
```

`SET LOCAL` važi do kraja tekuće transakcije. Ne povećavaj `work_mem`, `max_connections` ili druge globalne vrednosti bez merenja i razumevanja njihove potrošnje; neke memorijske postavke se troše po operaciji, paralelnom worker-u ili konekciji.

## 22. Blokiranja, deadlock i bezbedan retry

Deadlock nastaje kada transakcije kružno čekaju resurse koje druga transakcija drži. PostgreSQL ga detektuje i prekida jednu transakciju. Smanji rizik tako što sve delove aplikacije nateraš da zaključavaju iste resurse istim redosledom i da transakcije budu kratke.

```sql
SELECT pid,
       pg_blocking_pids(pid) AS blocking_pids,
       wait_event_type,
       wait_event,
       left(query, 120) AS query_preview
FROM pg_stat_activity
WHERE cardinality(pg_blocking_pids(pid)) > 0;
```

Serijalizacioni neuspeh ima SQLSTATE `40001`, a deadlock `40P01`; obe greške mogu opravdati retry. Ponovi celu transakciju — uključujući čitanja i logiku koja odlučuje koje naredbe i vrednosti koristiti — uz ograničen broj pokušaja i backoff. Ne ponavljaj naslepo samo poslednju naredbu i ne tretiraj svaki `IntegrityError` kao prolazni problem; retry za `23505` ili `23P01` zavisi od toga da li je konkretan konflikt zaista race condition.

Advisory lock je aplikacioni dogovor, a ne automatsko zaključavanje reda:

```sql
BEGIN;
SELECT pg_advisory_xact_lock(42, 9001);
-- kritičan posao za logički resurs 9001
COMMIT;
```

Transaction-scoped advisory lock se oslobađa pri `COMMIT`/`ROLLBACK`; svi učesnici moraju koristiti isti ključni dogovor. Koristi ga samo kada običan constraint ili row lock ne modeluje potreban resurs, i pazi na collision/ključnu konvenciju među aplikacijama.

## 23. Dostupnost, replikacija i oporavak

Fizička streaming replikacija prenosi WAL sa primary servera ka standby serveru i može podržati failover ili read-only upite; logička replikacija prenosi promene odabranih tabela. Replikacija ima sopstvene zahteve, lag i ograničenja, i nije zamena za backup ili point-in-time recovery. Izbrisani podaci ili oštećena poslovna promena mogu se preneti na repliku.

Za incidentni plan odvoji: (1) logički `pg_dump`/restore za selektivni prenos objekata, (2) fizički base backup za kopiju kompatibilnog klastera i (3) base backup plus WAL arhivu za PITR. Napiši tačno koji server/klaster i vremenski trenutak treba vratiti; sačuvaj WAL neophodan od početka base backup-a do ciljne tačke i testiraj postupak na izolovanoj instanci. Prati replikacioni lag i replication slot-ove; nezadržan slot može sprečiti uklanjanje WAL-a i povećati zauzeće diska.

## Zvanična dokumentacija PostgreSQL 19

- [Dokumentacija i indeks SQL naredbi](https://www.postgresql.org/docs/19/index.html)
- [`psql` — opcije, skripte i meta-komande](https://www.postgresql.org/docs/19/app-psql.html)
- [SQL sintaksa i naredbe](https://www.postgresql.org/docs/19/sql-commands.html)
- [Upiti, joins, grouping, CTE i set operations](https://www.postgresql.org/docs/19/queries.html)
- [Prozorske funkcije](https://www.postgresql.org/docs/19/functions-window.html)
- [Tipovi podataka](https://www.postgresql.org/docs/19/datatype.html)
- [Ograničenja i definisanje podataka](https://www.postgresql.org/docs/19/ddl.html)
- [Identity kolone i sekvence](https://www.postgresql.org/docs/19/ddl-identity-columns.html)
- [Privilegije nad objektima](https://www.postgresql.org/docs/19/ddl-priv.html)
- [Podrazumevane privilegije za buduće objekte](https://www.postgresql.org/docs/19/sql-alterdefaultprivileges.html)
- [Particionisanje tabela](https://www.postgresql.org/docs/19/ddl-partitioning.html)
- [Row-Level Security](https://www.postgresql.org/docs/19/ddl-rowsecurity.html)
- [Bezbednost funkcija i `SECURITY DEFINER`](https://www.postgresql.org/docs/19/perm-functions.html)
- [Transakcije i konkurentnost](https://www.postgresql.org/docs/19/mvcc.html)
- [Obrada serialization failure grešaka](https://www.postgresql.org/docs/19/mvcc-serialization-failure-handling.html)
- [Eksplicitna zaključavanja i advisory locks](https://www.postgresql.org/docs/19/explicit-locking.html)
- [Indeksi](https://www.postgresql.org/docs/19/indexes.html)
- [Index-only scan i pokrivajući indeksi](https://www.postgresql.org/docs/19/indexes-index-only-scans.html)
- [Planovi i `EXPLAIN`](https://www.postgresql.org/docs/19/performance-tips.html)
- [Statistike planera i extended statistics](https://www.postgresql.org/docs/19/planner-stats.html)
- [`pg_stat_statements`](https://www.postgresql.org/docs/19/pgstatstatements.html)
- [Podešavanja konekcija](https://www.postgresql.org/docs/19/runtime-config-connection.html)
- [Praćenje aktivnosti i statistike](https://www.postgresql.org/docs/19/monitoring-stats.html)
- [Postavke servera u `pg_settings`](https://www.postgresql.org/docs/19/view-pg-settings.html)
- [SQLSTATE kodovi grešaka](https://www.postgresql.org/docs/19/errcodes-appendix.html)
- [JSON i JSONB](https://www.postgresql.org/docs/19/datatype-json.html)
- [Full Text Search](https://www.postgresql.org/docs/19/textsearch.html)
- [`COPY`](https://www.postgresql.org/docs/19/sql-copy.html)
- [Backup i restore](https://www.postgresql.org/docs/19/backup.html)
- [Kontinuirano WAL arhiviranje i PITR](https://www.postgresql.org/docs/19/continuous-archiving.html)
- [Visoka dostupnost i replikacija](https://www.postgresql.org/docs/19/high-availability.html)
- [Logička replikacija](https://www.postgresql.org/docs/19/logical-replication.html)
- [Upravljanje rolama](https://www.postgresql.org/docs/19/user-manag.html)
- [Kursni PostgreSQL README](../README.md)
