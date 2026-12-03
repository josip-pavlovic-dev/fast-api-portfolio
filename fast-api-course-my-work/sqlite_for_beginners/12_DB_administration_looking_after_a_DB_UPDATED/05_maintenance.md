# 05 - Održavanje: brza i kompaktna SQLite baza

> Ova lekcija pokazuje kako održavati SQLite bazu tako da zauzima minimalan prostor i ostaje efikasna za upite, koristeći `VACUUM`, `ANALYZE` i druge alate.
>
> Održavanje baze je ključno za dugoročne performanse i efikasno korišćenje prostora, posebno kada se često brišu ili ažuriraju podaci.
>
> Bez pravilnog održavanja, SQLite fajl može postati fragmentisan i zauzimati više prostora nego što je potrebno, što negativno utiče na brzinu upita.

## Cilj lekcije

Brightwater ima istorijske porudžbine i Sam primeti da se baza ne smanjuje i da se neki upiti ponovo ponašaju sporije posle velikog brisanja podataka.

U ovoj lekciji učiš:

- šta se događa sa prostorom kada se `DELETE` izvrši;
- kako `page_count`, `page_size` i `freelist_count` meri prostor;
- kako `VACUUM` vraća slobodne stranice operativnom sistemu;
- kada je `VACUUM` pogodan, a kada nije;
- kako `ANALYZE` održava statistike za query planner;
- kako `PRAGMA optimize` automatski radi samo potrebnu proveru;
- kako `sqlite_stat1` čuva statistike;
- kako `sqlite3_analyzer` locira gde se prostor koristi;
- kako se probna kopija koristi za brisanje i kompaktiranje;
- kako se isti zadatak radi u SQLAlchemy 2.0;
- razliku prema PostgreSQL `VACUUM`, `ANALYZE` i bloat održavanju.

Prethodna lekcija: [04 - Health checks i popravka baze](./04_health_checks_and_repair.md).

Sledeća lekcija: [06 - Migracije](./06_migrations.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/40_maintenance_terminal.sql).

---

## 1. Šta se događa posle `DELETE`

`DELETE` ne zna samo da ukloni redove iz tabele.

SQLite mora da odluči kako da iskoristi i memorijske i disk-stranice posle brisanja.

Bez obzira na to da li je red:

- obrisan sa `DELETE`;
- promenjen sa `UPDATE`;
- vraćen posle `ROLLBACK`;
- uklonjen zbog starih podataka,

struktura baze ostaje delimično ista.

Najčešće se dešava sledeće:

```text
DELETE uklanja logičke redove
  -> SQLite označava brisan prostor kao slobodan
  -> freelist_count raste ili se prostor odmah ponovo koristi
  -> glavni .db fajl ne mora da se smanji
```

SQLite ne mora odmah da vrati disk prostor operativnom sistemu.

Umesto toga slobodne stranice ostaju u fajlu i mogu se ponovo koristiti za:

- nove redove;
- nove index-e;
- `INSERT`;
- `UPDATE`.

To je brže od fizičkog prepisivanja čitavog fajla posle svake manje izmene.

Ali ako se obriše veliki broj redova i sledećeg unosa nema, fajl može ostati velik.

Tada se koristi `VACUUM`.

---

## 2. Zašto radimo na probnoj kopiji

Ne pokreći ovu lekciju nad `brightwater_practice.db`, ako ne želiš eksplicitno da menjaš radnu kopiju.

Najsigurnija vežba pravi novu kopiju Brightwater baze:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  ".backup fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db"
```

Ili u otvorenoj read-only bazi:

```sql
.backup fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
```

Zatim otvori kopiju:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
```

`.backup` pravi konzistentnu kopiju kroz SQLite engine.

Ne kopiraš `-wal` i `-shm` fajlove ručno.

Probna kopija mora da bude drugačiji fajl od:

- originalne `brightwater.db`;
- read-only `brightwater_practice.db`;
- live aplikacione baze.

Ako postoji već postojeća test kopija, izaberite novo ime ili je resetirajte posebno u izdvojenom playground folderu.

---

## 3. `PRAGMA page_count`

---

SQLite čuva podatke u stranama.

`PRAGMA page_count` vraća ukupan broj stranica u glavnoj bazi:

```sql
PRAGMA page_count;
```

Tipičan Brightwater fajl u kursu ima:

```text
121 strana
```

Broj stranica nije isto što i broj redova.

Jedna strana može sadržati mnogo malih redova.

Samo nekoliko velikih redova može menjati layout i koristiti više stranica.

`page_count` se može koristiti posle:

- `DELETE`;
- `INSERT`;
- `VACUUM`;
- `ANALYZE`;
- migracije.

Ne treba ga pretpostaviti kao konstantni broj.

---

## 4. `PRAGMA page_size`

`PRAGMA page_size` vraća veličinu jedne strane u bajtovima:

```sql
PRAGMA page_size;
```

U kursnom primeru:

```text
4096 bajta po strani
```

Približna logička veličina glavne datoteke je:

```sql
SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();
```

Ako je:

```text
page_count = 121
page_size  = 4096
```

onda je logička veličina:

```text
121 * 4096 = 495616 bajta
```

To je približno:

```text
484 KiB
```

Stvarna veličina fajla na disku može se razlikovati u zavisnosti od:

- filesystem block size;
- sparse fajlova;
- spreme i mount enginea;
- dostupnog prostora;
- WAL/recovery dodatnih fajlova.

Za poređenje između pre i posle `VACUUM`, isti PRAGMA način je pouzdaniji od procene očima.

---

## 5. `PRAGMA freelist_count`

`PRAGMA freelist_count` vraća broj SQLite stranica koje trenutno nisu deo aktivnog BTREE sadržaja.

```sql
PRAGMA freelist_count;
```

Freelist je neki deo lokacije fajla:

```text
stranica se obriše ili oslobodi
  -> ide u freelist
  -> može se ponovo koristiti za novi INSERT
  -> `VACUUM` vraća freelist stranice na kraj kompaktne baze
```

Ako je:

```text
freelist_count = 0
```

onda SQLite trenutan fajl nema slobodne stranice koje su evidentirane kao freelist.

Ako je:

```text
freelist_count = 52
```

onda postoji 52 stranice koje slobodno mogu da se ponovo koriste.

`freelist_count` nije broj obrisanih redova.

To je broj oslobodene i trenutno iskoristive stranice u smislu SQLite strukture.

Jedan red može da oslobađa deo strane.

Jedna porudžbina može da oslobađa više prostora kroz više tabela i indeksa.

Vrednost može ostati nula posle brisanja ako:

- se strane odmah ponovo koriste;
- `DELETE` oslobodi celu stranu koja se skraćuje;
- auto-vacuum ili drugi mekanizmi oslobađaju stranice.

Zato se moraju pogledati oba:

```sql
PRAGMA page_count;
PRAGMA freelist_count;
```

---

## 6. Provera pre i posle brisanja

Proverite kopiju pre akcije:

```sql
PRAGMA page_count;
PRAGMA freelist_count;
PRAGMA page_size;

SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();
```

Brightwater kursna kopija ima:

```text
3413 porudžbina
6826 stavki porudžbina
121 strana
4096 bajta po strani
495616 bajta logičke veličine
freelist_count 0 pre početka
```

Za lekcijski primer se brisu porudžbine pre 2026:

```sql
BEGIN;

DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE order_date < '2026-01-01'
);

DELETE FROM orders
WHERE order_date < '2026-01-01';

COMMIT;
```

Redosled je važan:

```text
prvo obriši order_items
  -> oslobađa decu strane

onda obriši orders
  -> oslobađa roditeljsku tabelu
```

Ako se prvo obriše `orders` i foreign_keys nisu isključeni:

- cascade delete može biti definisan;
- bez cascade ili sa foreign_keys ON može doći do constraint greške;
- posle problema `COMMIT` se ne vrši.

U probnoj kopiji se možemo koristiti sa:

```sql
PRAGMA foreign_keys = ON;
BEGIN;
...
COMMIT;
```

za normalno očekivano referentno ponašanje.

---

### 6.1 Verifikovani Brightwater rezultat

Na referentnoj kursnoj kopiji postoji:

```text
1968 porudžbina pre 2026-01-01
3953 stavki tih porudžbina
```

Posle brisanja oba upita i commit-a:

```text
page_count 121
freelist_count 52
```

Fajl se još nije smanjio.

Veličina ostaje u logičkoj meri:

```text
121 * 4096 = 495616 bajta
```

Razlog je:

```text
freelist_count pokazuje lokacije koje mogu da se ponovo koriste
fajl i dalje ima 121 stranu
```

Fajl tek postaje manji posle `VACUUM`.

---

## 7. `VACUUM`

`VACUUM` pravi novu kompaktan bazni fajl, kopira aktivne podatke i izbacuje freelist stranice.

Pokreće se:

```sql
VACUUM;
```

Nakon verifikovanog brisanja:

```sql
PRAGMA freelist_count;
VACUUM;
PRAGMA freelist_count;
PRAGMA page_count;

SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();
```

Na probnoj Brightwater kopiji posle brisanja u čistom CLI testu bez prethodnog `ANALYZE`:

```text
pre VACUUM:  121 stranica, freelist 52
posle VACUUM: 67 stranica, freelist 0
```

Logička veličina posle je:

```text
67 * 4096 = 274432 bajta
```

To je primetna promjena sa:

```text
495616 -> 274432 bajta
```

`VACUUM` ne garantuje isti broj stranica uvek.

Rezultat zavisi od:

- stranica koje su bile slobodne;
- novih redova;
- indeksa;
- B-tree balansa;
- SQLite verzije;
- `auto_vacuum` podešavanja.

Ako se `VACUUM` pokrene pa odmah `ANALYZE`, broj stranica može biti jedan više.

Na primer SQLAlchemy test u ovoj lekciji vraća:

```text
posle DELETE: 121 stranica
posle VACUUM: 68 stranica
posle ANALYZE: statistike u sqlite_stat1
veličina: 278528 bajta
```

CLI test koji završava odmah posle `VACUUM` i pre `ANALYZE` vraća 67 stranica i 274432 bajta.

Razlika nije kontradikcija.

`ANALYZE` dodatno kreira/održava `sqlite_stat1` metadata koje može zauzeti jednu malu stranu.

---

### 7.1 Šta `VACUUM` ne radi

`VACUUM` nije:

- health check;
- foreign-key repair;
- restore;
- analiza performance-a;
- cleanup starih fajlova;
- promena business podataka.

Ne vraća obrisane redove.

Ne rešava suvišne redove u load-test.

Ne zamenjuje `ANALYZE`.

---

## 8. Kada koristiti `VACUUM`

Koristi `VACUUM` posle:

- velikog brisanja;
- punog transfera starih podataka u arhivu;
- velikog UPDATE-a koji oslobodi sadržaj;
- migracije koja se više ne koristi;
- periodične maintenance aktivnosti u planiranoj bazi.

Ne koristi `VACUUM` posle svakog brisanja jednog reda.

Ne pokreći ga za svaki API request.

Ne pokreći ga usred velike write sesije.

Pravila:

```text
1. napravi validan backup pre vacuum-a;
2. proveri disk free space;
3. pokreni u quiet vremenu;
4. proveri `.db` veličinu pre i posle;
5. ponovo pokreni integrity_check;
6. proveri aplikacioni smoke test.
```

---

### 8.1 Zaključavanje i disk prostor

`VACUUM` rekonstruiše bazu u privremenu kopiju i zatim zamjenjuje/smanjuje strukturu.

Potrebno je:

- dovoljno slobodnog diska za privremeni radni fajl;
- write lock;
- odgovarajući SQLite timeout;
- zatvorene write transakcije.

On može da blokira druge write operacije.

Na bazi koja radi 24/7, najbolje je:

- izabrati noćno ili scheduled maintenance vreme;
- prethodno proveriti slobodan disk;
- pratiti trajanje;
- testirati na probnoj kopiji.

Ako je disk pun, `VACUUM` neće napraviti novu kompaktnu kopiju bez dovoljno prostora.

---

## 9. `VACUUM INTO`

`VACUUM INTO` stvara novu kompaktnu bazu iz trenutno otvorene:

```sql
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_compact.db';
```

Ciljna baza ne sme da postoji.

Ako postoji:

```text
output file already exists
```

To je očekivana greška.

`VACUUM INTO` je useful za:

- kompaktni export;
- backup;
- reorganizaciju u novi fajl;
- pravljenje probne maintenance baze.

Nije isto što i:

```sql
VACUUM;
```

`VACUUM` kompaktuje trenutnu fajl.

`VACUUM INTO` pravi novu bazu i ostavlja originalnu netaknutu.

---

## 10. `ANALYZE`

Kada SQLite bira plan upita, koristi:

- dostupne indekse;
- WHERE kolone;
- JOIN poretke;
- statistike o kolonama i indeksima.

`ANALYZE` izračunava statistike i čuva ih u tabeli:

```text
sqlite_stat1
```

Pokreće se:

```sql
ANALYZE;
```

Da biste proverili statistikе:

```sql
.mode table
SELECT *
FROM sqlite_stat1
ORDER BY tbl, idx;
```

U probnoj Brightwater kopiji posle `ANALYZE` pronađeno je osam redova:

```text
categories  | sqlite_autoindex_categories_1 | 14 1
customers   |                               | 500
employees   |                               | 41
order_items | sqlite_autoindex_order_items_1 | 2873 2 1
orders      |                               | 1445
products    | sqlite_autoindex_products_1    | 60 1
stores      |                               | 6
suppliers   |                               | 6
```

Semantika vrednosti zavisi od SQLite verzije.

Prvi broj obično predstavlja broj redova u tabeli ili u indeksu.

Drugi i treći broj mogu opisati average rows po indeksnim komponentama.

Ne treba ručno smisliti exact interpretaciju bez tabele i verzije.

`ANALYZE` se koristi posle:

- velikog INSERT-a;
- velikog DELETE-a;
- punog restora;
- dodatnog indeksa;
- migracije podataka.

Ne menja fizičku veličinu fajla isto kao `VACUUM`.

Naš test je pokazao da `ANALYZE` nije zamjena za `VACUUM`.

---

## 11. `PRAGMA optimize`

`PRAGMA optimize` je lakši maintainance API.

```sql
PRAGMA optimize;
```

SQLite može da proveri:

- da li je analiza već stara;
- da li query plan treba da se osveži;
- da li postoje indeksne statistike koje treba održavati.

Ako je sve sveže, može da ne uradi ništa.

Ako statistike nedostaju ili su zastarele, može da pokrene ANALYZE za delove baze.

Praktična pravila iz kursa i SQLite dokumentacije:

- pokreni `PRAGMA optimize` povremeno;
- pokreni ga pre zatvaranja dugog servisa;
- pokreni ga posle velike data change partije;
- ne očekuj da će rešiti sve fizičke propuste.

`PRAGMA optimize` nije identičan sa:

```sql
ANALYZE;
```

`ANALYZE` često radi svaku ili specificnu tabelu.

`PRAGMA optimize` koristi pragove i internu evidenciju o potrebi.

---

## 12. `sqlite3_analyzer`

`sqlite3_analyzer` je posebni terminalski alat.

Korisna sintaksa:

```bash
sqlite3_analyzer \
  fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
```

Izveštaj može prikazati:

- veličinu svake tabele;
- veličinu svake B-tree strane;
- procenat slobodnog prostora;
- indeksnu veličinu;
- unused payload prostor;
- ukupan number of bytes.

Ako komanda nije dostupna u sistemskom PATH-u:

```text
sqlite3_analyzer: command not found
```

onda:

- koristi punu putanju do alata;
- proveri dostupni SQLite packaged binary;
- koristi druge lokalne SQL alate;
- u sredini lekcije koristi `page_count`, `freelist_count` i fajl veličinu.

Ne treba instalirati novi alat u samoj lekciji samo da bi se teorijski rezultat pretpostavio.

Ako je alat prisutan, pokreće se nad probnom kopijom.

Ne pokreći ga nad live bazom kao promenu.

On samo čita i pravi report.

---

## 13. Deleted canceled orders vežba

Vežba u kursu kaže da se obrišu sve otkazane porudžbine u probnoj kopiji.

Prvo obriši child rows:

```sql
DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE status = 'Cancelled'
);
```

Zatim obriši roditeljske porudžbine:

```sql
DELETE FROM orders
WHERE status = 'Cancelled';
```

Verifikovan Brightwater rezultat je:

```text
201 otkazanih porudžbina
405 stavki u tim porudžbinama
```

Posle brisanja u posebnoj probnoj kopiji:

```text
page_count pre DELETE  = 121
page_count posle DELETE = 121
freelist_count posle DELETE = 0 u testu
posle VACUUM page_count = 116
freelist_count posle VACUUM = 0
```

Zašto je freelist_count posle brisanja bio nula u testu:

- DELETE se zadesio u stranama koje su odmah skraćene ili ponovo korišćene;
- se ne može pretpostaviti isti rezultat u drugoj verziji enginea;
- page_count je promenjen tek posle VACUUM.

`freelist_count` se mora meriti u stvarnoj kopiji, ne opisivati kao uvek isti broj.

---

### 13.1 Zašto se mora obrisati `order_items`

Ako `foreign_keys=ON` i nema `ON DELETE CASCADE`, brisanje roditeljskog `orders` reda nije dovoljno za child redove.

SQLite može zaustaviti brisanje zbog `FOREIGN KEY constraint failed`.

Ako nema definisanog ON DELETE akcija, prava operacija je:

```text
1. obriši order_items
2. obriši orders
```

Ako je `ON DELETE CASCADE` definisan, prvo delete nije obavezno za FK engine.

Ali vežba i dalje jasno pokazuje redosled i referentnu zavisnost.

---

## 14. SQLAlchemy 2.0 maintenance pristup

SQLAlchemy može da pokrene PRAGMA i DELETE upite kroz `Session` i `text()`:

```python
with maintenance_engine.begin() as connection:
    connection.execute(
        text("""
            DELETE FROM order_items
            WHERE order_id IN (
                SELECT order_id
                FROM orders
                WHERE order_date < :cutoff
            )
            """),
        {"cutoff": "2026-01-01"},
    )
```

Zatim:

```python
with maintenance_engine.begin() as connection:
    connection.execute(
        text("""
            DELETE FROM orders
            WHERE order_date < :cutoff
            """),
        {"cutoff": "2026-01-01"},
    )
```

Probna kopija se može napraviti Python DB-API:

```python
import sqlite3

source = sqlite3.connect(
    "file:.../brightwater.db?mode=ro",
    uri=True,
)
copy = sqlite3.connect(".../brightwater_maintenance.db")

source.backup(copy)

copy.close()
source.close()
```

`VACUUM` mora da se pokrene van DML transakcije:

```python
with maintenance_engine.connect() as connection:
    connection.exec_driver_sql("VACUUM")
```

Nakon toga se mogu pokrenuti:

```python
with maintenance_engine.begin() as connection:
    connection.exec_driver_sql("ANALYZE")
    connection.exec_driver_sql("PRAGMA optimize")
    stat1 = connection.execute(
        text("SELECT * FROM sqlite_stat1")
    ).mappings().all()
```

SQLAlchemy ne automatski izvodi `VACUUM` u svakom connection-u.

`VACUUM` je posebna SQLite operacija i mora imati jasno pokretanje na probnoj kopiji.

Kompletna skripta je:

- [SQLAlchemy maintenance primer 12/05](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.py)

---

## 15. Razlika prema PostgreSQL-u

Osnovni cilj je isti:

- maknimanje bloat-a;
- ažuriranje statistika;
- praćenje veličine;
- planiranje maintenance u quiet period.

Glavne razlike:

| Pojam                         | SQLite                                                                               | PostgreSQL                                                                   |
| ----------------------------- | ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------- |
| Puna kompaktna rekonstrukcija | `VACUUM`                                                                             | `VACUUM` nije identična `VACUUM FULL`; `VACUUM FULL` reorganizuje fizički    |
| Povrat slobodnog prostora     | `VACUUM` ili `VACUUM INTO`                                                           | `VACUUM FULL`; regularni `VACUUM` označava reuse                             |
| Lock/Write uticaj             | blokiranje upita zavisi od journaling mode-a i veze; radi u maintenance write window | regularni `VACUUM` je manje restriktivan, `VACUUM FULL` ima veća ograničenja |
| Statistika                    | `ANALYZE`, `PRAGMA optimize`, `sqlite_stat1`                                         | `ANALYZE`, `pg_statistic`, `pg_stat_all_tables`                              |
| Analyzer alat                 | `sqlite3_analyzer`                                                                   | `pgstattuple`, `pg_freespace`, `pg_relation_size`                            |
| Online ponavljanje            | čuvati write window i disk prostor                                                   | autovacuum i worker procesi                                                  |

PostgreSQL ima:

- MVCC;
- autovacuum;
- više server procesa;
- separate heap and index bloat;
- point-to-table stats;
- different WAL and disk lifecycle.

SQLite ima jedan fajl i WAL/kontrolne fajlove.

PostgreSQL regularni `VACUUM` ne vraća uvek fizički disk prostor operativnom sistemu.

SQLite `VACUUM` standardno rekonstruiše sadržaj u novi kompaktan fajl.

`VACUUM FULL` u PostgreSQLu je ekvivalent striciji.

PostgreSQL `ANALYZE` i `VACUUM` su često odvojena i schedule-ovana operacija.

---

## 16. Prednosti i rizici maintenance skripte

Maintenance skripta mora da proveri:

1. da li je otvorena probna kopija;
2. da li je backup validan;
3. da li su foreign keys tačni;
4. da li je cutoff definisan;
5. da li su deletovi u transakciji;
6. da li je disk prostor dovoljan;
7. da li je VACUUM završen;
8. da li je analiza pokrenuta;
9. da li je `integrity_check` ok;
10. da li je output rezultat očekivan.

Pre `VACUUM` može se čuvati:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Ako health check ne vrati očekivani rezultat:

- ne pokreći VACUUM kao "fix";
- proveri backup;
- zaustavi promenu;
- pokreni incident proveru.

---

## 17. Vežbe

### Vežba 1: Probna kopija

Napravi kopiju:

```bash
mkdir -p \
  fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05

sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db \
  ".backup fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db"
```

Otvori:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
```

---

### Vežba 2: Pre and post mesurement (merenje pre i posle)

Pokreni:

```sql
PRAGMA page_count;
PRAGMA page_size;
PRAGMA freelist_count;
```

Izračunaj:

```sql
SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();
```

Očekivani kursni početak:

```text
121 stranica
4096 bajta po strani
495616 bajta
freelist_count 0
```

---

### Vežba 3: Obriši stare porudžbine

Pokreni u transakciji:

```sql
BEGIN;

DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE order_date < '2026-01-01'
);

DELETE FROM orders
WHERE order_date < '2026-01-01';

COMMIT;
```

Proveri:

```sql
PRAGMA page_count;
PRAGMA freelist_count;
```

Očekivano posle DELETE-a u kursnoj kopiji:

```text
page_count 121
freelist_count 52
```

Ako se broj razlikuje, proveri da li je data copy identična.

---

### Vežba 4: VACUUM

Posle DELETE-a pokreni:

```sql
VACUUM;
PRAGMA page_count;
PRAGMA freelist_count;
```

Očekivano:

```text
page_count 67
freelist_count 0
```

Zatim proveri:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

---

### Vežba 5: ANALYZE i optimize

Pokreni:

```sql
ANALYZE;
SELECT *
FROM sqlite_stat1
ORDER BY tbl, idx;

PRAGMA optimize;
```

Koliko redova ima `sqlite_stat1` u kursnom primeru?

---

### Vežba 6: Canceled porudžbine

Napravi drugu kopiju i obriši otkazane porudžbine:

```sql
BEGIN;

DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE status = 'Cancelled'
);

DELETE FROM orders
WHERE status = 'Cancelled';

COMMIT;

VACUUM;
```

Očekivani početak:

```text
201 otkazana porudžbina
405 stavke tih porudžbina
```

Posle VACUUM-a:

```text
page_count 116
freelist_count 0
```

---

### Vežba 7: sqlite3_analyzer

Ako je dostupno:

```bash
sqlite3_analyzer \
  fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
```

U reportu pronađi:

- najveću tabelu;
- najveći indeks;
- unused prostor;
- ukupnu veličinu.

Ako alat nije instaliran, uporedi PRAGMA vrednosti i oglašaj alat kao nije dostupan.

---

### Vežba 8: SQLAlchemy

Pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.py
```

Uporedi:

-- page_count pre i posle;

- freelist_count pre i posle;
- file_size;
- sqlite_stat1 redove;
- canceled copy rezultat.

Rešenja i skripte:

- [SQL maintenance skripta](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.sql)
- [CLI maintenance skripta](../playground/cli/16_maintenance.txt)
- [SQLAlchemy maintenance skripta](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.py)

---

## 18. Samoprovjera

Odgovori bez gledanja rešenja:

1. Zašto `DELETE` ne smanjuje `.db` fajl odmah?
2. Šta je freelist?
3. Šta `PRAGMA page_count` meri?
4. Šta `PRAGMA page_size` meri?
5. Kako se izračunava približna veličina fajla?
6. Kada se koristi `VACUUM`?
7. Zašto se `VACUUM` ne pokreće nakon svakog rednog brisanja?
8. Šta se dešava sa write operacijama tokom `VACUUM`?
9. Koja je razlika između `VACUUM` i `VACUUM INTO`?
10. Zašto se `ANALYZE` pokreće posle velikih DELETE/INSERT operacija?
11. Šta čuva `sqlite_stat1`?
12. Kako `PRAGMA optimize` razlikuje rad od ručnog `ANALYZE`?
13. Šta prikazuje `sqlite3_analyzer`?
14. Koji redosled se koristi za brisanje porudžbine i stavki?
15. Kako SQLAlchemy pokreće `VACUUM` van DML transakcije?
16. Koja je razlika prema PostgreSQL regularnog `VACUUM`, `VACUUM FULL` i `ANALYZE`?

Ako možeš tačno da objasniš poslednja tri pitanja i demonstriraš freelist i page-count promenu pre i posle, prelazak na lekciju 12/06 je spreman.

---
