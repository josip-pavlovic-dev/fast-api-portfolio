# 02 - Automatizacija izveštaja i pokretanje čuvanih SQL skripti

## Cilj lekcije

---

Brightwater sam prodaje svakog dana.

Svaki ponedeljak isti weekly sales report ručno se pokreće, kopira i šlje timovima.

Ta rutina može da ima isti rezultat svake nedelje, ali je lako da se zaboravi komanda, da se pogrešan datum upiše ili da se fajl generiše iz pogrešne baze.

U ovoj lekciji učiš:

- šta je čuvana SQL skripta;
- kako se skripta razlikuje od interaktivnog SQL upita;
- kako `.read` učitava skriptu;
- kako se skripta pokreće sa jednim terminalskom komandom;
- šta znači `.bail on`;
- kako `.headers`, `.mode`, `.output` i `.output stdout` rade u automatskom reportu;
- kako izbeći fiksne datume u skripti;
- kako u Brightwater uzorku koristiti najnoviji datum porudžbine umesto sistema;
- kako napraviti weekly report i stock check report;
- kako se isti report pokreće iz SQLAlchemy 2.0;
- kako se skripta može zakazati u Windows Task Scheduleru ili cron-u;
- koje rubne slučajeve čine report pouzdanim;
- kako se isti koncept razlikuje u PostgreSQL-u.

Prethodna lekcija: [01 - Uvoz i izvoz CSV i JSON fajlova](./01_import_and_export_CSV_and_JSON_files.md).

Sledeća lekcija: [03 - Backup i restore baze](./03_back_up_and_restore.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts_transcript.txt), kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/37_automate_scripts_terminal.sql) i primerima [weekly.sql](../07_course_updates_intro/SQLite_course_lesson_files/weekly.sql) i [stock_check.sql](../07_course_updates_intro/SQLite_course_lesson_files/4%20Exercise%20answers/stock_check.sql).

---

## 1. Šta je SQL skripta

---

SQL skripta je tekstualni fajl sa naredbama koje SQLite CLI može da pročita red po red.

Skripta može da sadrži:

```sql
-- komentari
.headers on
.mode csv
.output report.csv
SELECT * FROM orders;
.output stdout
```

Format može biti:

- `.sql`;
- `.txt`;
- drugi tekstualni nastavak.

Nastavak sam po sebi ne menja način izvršavanja.

Važnije je da fajl sadrži važeće:

- SQLite dot-komande;
- SQL naredbe;
- komentare;
- prave redove i tačku-zarez.

SQL skripta automatizuje redosled operacija.

Nije isto što i:

- backup baze;
- SQL migracija;
- transakcija;
- SQLite `.dump`;
- Python funkcija;
- zakazana sistemska komanda.

Skripta može da bude samo mali report.

Može biti i složen proces sa više upita i izlaznih fajlova.

---

## 2. Zašto se ručni report automatizuje

---

Bez skripte Sam mora da zapamti:

```text
1. otvori ispravnu bazu;
2. pokreni prvi upit;
3. promeni format;
4. pokreni drugi upit;
5. pokreni treći upit;
6. kopiraj rezultate;
7. pošalji fajl.
```

Svaki korak može da se promeni.

Sa skriptom:

```text
pokreni jednu komandu
  -> otvori bazu
  -> pokreni upite
  -> napiši CSV
  -> zatvori bazu
```

Ako se skripta čuva u Git-u ili kursnom folderu, isti rezultat može da se ponovi na drugom računaru.

Automatski report treba da ima:

- jasnu bazu;
- jasnu putanju;
- .bail on;
- stabilne izlazne putanje;
- promenu datuma bez ručne korekcije;
- proveru rezultata;
- log ili uspešan izlaz.

---

## 3. Interaktivni `.read` i terminalska jedna komanda

---

U interaktivnoj SQLite sesiji, skripta se pokreće ovako:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim u promptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt
```

`.read` čita ceo fajl u istoj SQLite sesiji i izvršava ga od vrha do dna.

Ako skripta radi promenu podataka ili šeme, otvorena baza mora biti namenjena za tu promenu.

Za ovaj report skripta je read-only, tako da se `-readonly` može koristiti.

Isti report može da se pokrene bez ulaska u interaktivni prompt:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt"
```

Prvi argument je putanja baze.

Drugi argument je SQLite CLI komanda.

Dupli navodnici omogućavaju Bash-u da pošalje celokupnu `.read` komandu kao jedan argument.

Bez navodnika može se desiti razlaganje komande na više argumenata.

### 3.1 `<` redirekcija

---

Skripta može da se prosledi standardnim stdin redirektovanjem:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  < fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt
```

Ovo je pogodno za skriptu koja nema posebne OS shell argumente.

Razlika je u načinu slanja:

```text
".read skripta.txt" -> SQLite CLI dobija dot-read argument
< skripta.txt       -> SQLite CLI čita skriptu sa standardnog ulaza
```

Oba metoda rade u istoj radnoj bazi i mogu da zapišu output fajl.

Kada je skripta čuvana u drugom direktorijumu, relativna putanja mora odgovarati Bash trenutnom direktorijumu.

Ako je Bash u root-u repozitorijuma, navedene putanje rade.

Ako je u drugom folderu, komanda mora koristiti apsolutnu putanju ili `cd` pre pokretanja.

---

## 4. Format izveštaja u SQL skripti

---

Minimalni report za Brightwater može imati tri upita:

1. prihod poslednjih 7 dana;
2. broj porudžbina po kanalu;
3. prvih 5 proizvoda po jedinicama.

U kursnom skript-fajlu početak izgleda ovako:

```sql
.bail on
.headers on
.mode csv
.output fast-api-course-my-work/sqlite_for_beginners/playground/weekly_report.csv
```

Zatim slede upiti.

Završe:

```sql
.output stdout
```

`.output stdout` vraća normalni ispis u terminal.

`.output` bez naziva takođe vraća ispis u terminal.

`.bail on` je stavljeno prvi da se u slučaju SQL greške skripta zaustavi umesto da nastavi sledeće upite.

Skripta [09_weekly_report.txt](../playground/cli/09_weekly_report.txt) koristi isti obrazac.

---

## 5. Placeholder za poslednje 7 dana

---

Za pokretanje reporta u live bazi:

```sql
WHERE order_date >= date('now', '-6 days')
  AND order_date <= date('now')
```

`date('now')` vraća današnji datum u SQLite formatu `YYYY-MM-DD`.

Početak `-6 days` i kraj `date('now')` obuhvataju 7 dana ako datum nema vremenski deo:

```text
danas - 6
danas - 5
danas - 4
danas - 3
danas - 2
danas - 1
danas
```

Alternativni kursni oblik je:

```sql
WHERE order_date > date('now', '-7 days')
```

Ako `order_date` nema vremenski deo i format je `YYYY-MM-DD`, taj uslov obuhvata poslednjih 7 dana.

On isključuje tačno datum pre sedam dana.

Poredak granica treba biti jasna u upitu i dogovoru izveštaja.

### 5.1 Zašto Brightwater koristi najnoviji datum

---

Radna Brightwater baza može imati zadnji red 2026-10-31.

Ako se sada koristi `date('now')`, to je decembar 2026 i nema novih porudžbina u poslednjih 7 dana.

Zato primer treba da koristi najnoviji datum porudžbine kao referentnu tačku:

```sql
date((SELECT MAX(order_date) FROM orders), '-7 days')
```

U okviru kursa, `MAX(order_date)` je 2026-10-31.

Izvorna skripta u lekciji koristi:

```sql
o.order_date >
date((SELECT MAX(order_date) FROM orders), '-7 days')
```

Poslednji interval je:

```text
> 2026-10-24
```

što obuhvatа:

```text
2026-10-25
...
2026-10-31
```

Verifikovana vrednost za ovaj interval je:

```text
31 porudžbina
9792.26 prihoda bez otkazanih porudžbina
```

Na live bazi:

```sql
WHERE order_date >= date('now', '-6 days')
  AND order_date <= date('now')
```

je jasniji upit.

Na kursnom uzorku zameni bazni datum:

```sql
(SELECT MAX(order_date) FROM orders)
```

### 5.2 Poluotvoren interval i vremena

---

Ako kolona ima vremensku komponentu:

```text
2026-10-31 23:59:00
```

`<= '2026-10-31'` može isključiti taj trenutak.

Za stabilan opseg koristi poluotvoreni interval:

```sql
WHERE order_date >= '2026-10-25'
  AND order_date < '2026-11-01'
```

Za live sedmodnevni `date` opseg može biti:

```sql
WHERE order_date >= date('now', '-6 days')
  AND order_date < date('now', '+1 day')
```

Ovo čini krajni dan isključivim i izbegava vrednosti tipa `2026-10-31 23:59`.

Ako se radi sa ISO tekstom sa `T` separatorom i vremenom, granice moraju imati isti format.

---

## 6. Prvi upit: prihod

---

Prva stavka reporta može biti ukupni prihod:

```sql
SELECT
    'Revenue, last 7 days' AS measure,
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS value
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days');
```

Kružna logika je:

```text
orders + order_items
  -> izračunaj line item iznose
  -> preskoči otkazane porudžbine
  -> zadrži poslednjih 7 dana
  -> sumiraj i zaokrugli
```

Zabranjena su otkazane porudžbine.

Upit ne koristi agregaciju po kanalu.

Očekivani rezultat u Brightwater uzorku je:

```text
measure                 | value
Revenue, last 7 days    | 9792.26
```

`SUM` vraća `NULL` ako nema odgovarajućih redova.

Za report je sigurnije:

```sql
COALESCE(ROUND(SUM(...), 2), 0.0)
```

Ako nema reda, report dobija nulu umesto prazne vrednosti.

Novčane vrednosti se u produkciji mogu čuvati kao `NUMERIC/DECIMAL`.

SQLite šema koristi `REAL`, pa se ne sme pretpostaviti tačno decimalno poređenje ili zaokruživanje bez dodatne politike.

---

## 7. Drugi upit: porudžbine po kanalu

---

Drugi deo reporta treba da broji porudžbine po `channel`:

```sql
SELECT
    channel,
    COUNT(*) AS orders
FROM orders
WHERE order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY channel
ORDER BY orders DESC, channel;
```

Za Brightwater uzorak:

```text
Online 17
Store 12
Phone 2
```

COUNT(\*) broji redove u izabranom opsegu.

Ne proverava status.

Ako report treba da isključi `Cancelled`, drugi upit mora isto da ima:

```sql
WHERE status <> 'Cancelled'
```

Inače isti report može imati ukupno porudžbina koje se razlikuju od prihoda.

---

## 8. Treći upit: top 5 proizvoda

---

Treći upit spaja porudžbine, stavke i proizvode:

```sql
SELECT
    p.product_name,
    SUM(oi.quantity) AS units
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
JOIN products AS p
  ON p.product_id = oi.product_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY p.product_name
ORDER BY units DESC, p.product_name
LIMIT 5;
```

Verifikovani rezultat u lekciji:

```text
Cast Iron Skillet 10in 12
Stoneware Dinner Plate 11
Bath Mat Cotton         8
Ceramic Serving Bowl    8
Bookends Marble         7
```

`SUM(quantity)` predstavlja prodatu količinu, ne prihod.

Poređenje po `units` i sekundarni alfabetni ključ čini tie-breaker stabilnim.

Bez sekundarnog ORDER BY, dva proizvoda sa istom količinom mogu imati nepredvidiv redosled.

---

## 9. Jedan CSV fajl ili više CSV fajlova

---

Izvorna kursna skripta piše sva tri upita u isti fajl:

```sql
.output weekly_report.csv
```

Prvi upit ima dva stupca.

Drugi upit ima dva stupca.

Treći upit ima dva stupca.

Iako svi imaju dva stupca, imena su različita:

```text
measure,value
channel,orders
product_name,units
```

Jedan fajl ima više sekcija u istoj CSV strukturi.

Nije isto kao jedna tablica sa istim kolonama.

Ako ga čita spreadsheet, korisnik može ručno rastaviti sekcije.

Pouzdaniji reporting obrazac je da se generišu:

```text
weekly_revenue.csv
weekly_orders_by_channel.csv
weekly_top_products.csv
```

svaki sa jednim rezultujućim upitom i stabilnim zaglavljem.

Naša SQLAlchemy skripta koristi taj pouzdaniji obrazac i dodatni `discontinued_products.csv`.

Kursni `weekly_report.csv` ostaje demonstracija kombinovanog `.output` izvoda iz udemy primera.

---

## 10. `.bail on`

---

`.bail on` se stavlja na početak skripte:

```sql
.bail on
```

Ako SQL naredba završi greškom u batch režimu, SQLite CLI prekida dalje izvršavanje.

To sprečava:

- poluobnovljen report;
- stari CSV koji izgleda kao novi;
- nastavak skripte posle pogrešne tabelе;
- prenos reporta koji nije kompletan.

Pre pokretanja:

```bash
sqlite3 -readonly baza.db ".read report.sql"
```

možeš postaviti:

```bash
echo $?
```

da proveriš povratni status komande u Bash-u.

Povratni status 0 obično znači uspeh.

Nenula znači grešku ili uslov koji je shell sam definisao.

Windows može koristiti `%ERRORLEVEL%` u batch fajlu.

`.bail on` ne zameni proveru:

- da li je fajl kreiran;
- da li izlaz ima očekivan broj redova;
- da li je baza otvorena ispravno;
- da li report pokriva period koji je definisan.

---

## 11. Fiksni datumi su namerni bug

---

Fiksni period radi samo za isti primer:

```sql
WHERE order_date >= '2026-10-26'
  AND order_date <= '2026-11-01'
```

Naredne nedelje isti upit može vratiti isti stari interval.

Za live bazu koristite:

```sql
WHERE order_date >= date('now', '-6 days')
  AND order_date < date('now', '+1 day')
```

Za izvorni Brightwater uzorak koristite:

```sql
WHERE order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days')
```

Ako se report pokreće u ponedeljak u 7:00, `date('now')` se mora računati u istoj vremenskoj zoni i sistemskom kontekstu kao scheduled job.

Brightwater baza čuva datume kao tekst.

Ako se prebaci u PostgreSQL, `NOW()` i vremenske zone imaju drugi način rada.

Za planiranje treba jasno odrediti:

- vremensku zonu;
- granicu dana;
- krajnji trenutak;
- kako se tumači nedelja;
- kako se planira isporuka.

---

## 12. Izvoz sa `.output`

---

`.output` preusmerava sledeće upite u fajl.

`.once` preusmerava samo sledeći upit.

Primer:

```sql
.once revenue.csv
SELECT SUM(quantity) FROM order_items;
```

Nakon tog upita ekran se vraća u terminal.

Za više upita u isti fajl:

```sql
.output report.csv
SELECT ...;
SELECT ...;
.output stdout
```

Za svaki upit se dodaje novo zaglavlje ako je `.headers on`.

Zbog toga jedan report treba da bude jedan tabularni rezultat po fajlu.

Ili se fajl mora tretirati kao multi-section report.

---

## 13. Stock check zadatak

---

Učitana stock skripta izvozi sve prekinute proizvode:

```sql
.headers on
.mode csv
.output discontinued_products.csv

SELECT
    product_id,
    sku,
    product_name,
    category_id,
    unit_price
FROM products
WHERE discontinued = 1
ORDER BY product_name;

.output stdout
```

Brightwater radna kopija ima 3 takva proizvoda.

CLI skripta je:

- [10_stock_check.txt](../playground/cli/10_stock_check.txt)

Pokretanje iz korena repozitorijuma:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt"
```

Ili u otvorenom promptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt
```

Očekivan CSV broj redova:

```text
header + 3 proizvoda
```

Ne pokreći stock check da prekine read-only bazu.

Izlaz se piše u zaseban `discontinued_products.csv`.

---

## 14. Pokretanje reporta u jednom terminalskom redu

---

Windows primer iz kursa:

```bat
sqlite3 brightwater.db ".read weekly.sql"
```

Linux/macOS primer iz repozitorijuma:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt"
```

Single quote i double quote imaju različitu ulogu u shell-u.

Dupli navodnici grupišu argument za SQLite.

SQL unutar skripte ostaje u čuvanom fajlu.

Ne sastavljaš SQL u terminalskom argumentu sa promenljivim korisničkim unosom.

Stabilna skripta je manje izložena grešci i injection problemu.

---

## 15. Windows Task Scheduler

---

Windows Task Scheduler može da pokrene batch fajl svakog ponedeljka u 7:00.

Batch fajl treba da postavlja radni direktorijum:

```bat
@echo off
cd /d "C:\Users\YOURNAME\Documents\SQLite Course"
sqlite3 brightwater.db ".read weekly.sql"
if errorlevel 1 exit /b 1
```

Zatim u Task Scheduleru:

1. kreiraj task;
2. izaberi Weekly;
3. izaberi Monday, 7:00 AM;
4. Action Start a program;
5. kao Program izaberi batch fajl;
6. kao Start in folder izaberi kursni folder.

Uslovi:

- računar mora biti uključen ili budan;
- SQLite mora biti u PATH-u ili se koristi pun put;
- bazna putanja mora biti tačna;
- output folder mora imati dozvolu za pisanje;
- report ne sme upisati originalnu bazu ako je namenjen read-only radu.

Svaki task treba da se najpre pokrene ručno.

Proverava se:

- Last Run Result;
- vreme kreiranja output fajla;
- broj redova;
- da li je `.bail on` zaustavio grešku.

---

## 16. Linux i macOS cron

---

Istoj osnovnoj ideji odgovara cron:

```bash
0 7 * * 1 cd /home/user/sqlite-course && sqlite3 brightwater.db ".read weekly.sql"
```

Cron koristi minimalni PATH i radni direktorijum koji možda nisu isti kao u interaktivnom terminalu.

Zato se preporučuju:

- puna putanja do `sqlite3`;
- puna putanja do baze;
- puna putanja do skripte;
- odvojeni log fajl;
- shell uslov za izlaznu grešku.

Primer shell skripte:

```bash
#!/usr/bin/env bash
set -e

cd /putanja/do/sqlite-course
/usr/bin/sqlite3 -readonly brightwater.db \
  ".read weekly.sql"
test -s weekly_report.csv
```

Cron red može da pozove taj shell fajl.

Sa `set -e` red koji završi greškom prekida dalju rutinu.

`test -s` proverava da output fajl nije prazan.

Treba definirati i rotaciju starih reportova ako je storage trajno.

---

## 17. SQLAlchemy 2.0 automatski report

---

SQLAlchemy može da pokrene isti upit nad read-only engine-om i da CSV fajlove napise Pythonom:

```python
from sqlalchemy import text

latest_order = session.execute(
    text("SELECT MAX(order_date) FROM orders")
).scalar_one_or_none()
```

Then the revenue query binds `latest_order`:

```python
revenue = session.execute(
    text("""
        SELECT ROUND(
                   COALESCE(
                       SUM(
                           oi.quantity
                           * oi.unit_price
                           * (1 - oi.discount)
                       ),
                       0
                   ),
                   2
               ) AS value
        FROM orders AS o
        JOIN order_items AS oi
          ON oi.order_id = o.order_id
        WHERE o.status <> 'Cancelled'
          AND o.order_date >
              date(:latest_order, '-7 days')
        """),
    {"latest_order": latest_order},
).mappings().one()
```

Python CSV izlaz može da koristi:

```python
import csv

with output_csv.open(
    "w",
    encoding="utf-8",
    newline=""
) as output_file:
    writer = csv.DictWriter(
        output_file,
        fieldnames=["channel", "orders"],
    )
    writer.writeheader()
    writer.writerows(...)
```

SQLAlchemy primer u lekciji pravi odvojene fajlove:

```text
weekly_revenue.csv
weekly_orders_by_channel.csv
weekly_top_products.csv
discontinued_products.csv
```

Odvojeni fajlove su lakše čitati u spreadsheetu i lakše se validiraju automatski.

Kompletna skripta je:

- [SQLAlchemy 12/02](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py)

Pokretanje iz korena:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py
```

SQLAlchemy ne koristi SQLite CLI `.bail on`.

Python mora da proverava:

- exception;
- return;
- fajl;
- redove;
- missing connection;
- pogrešan latest date.

Za produkcioni job korisna je funkcija koja vraća rezultat ili izuzetak umesto da uvek ispisuje poruku i završava sa statusom 0.

---

## 18. Rubni slučajevi

---

### 18.1 Nema porudžbina

---

Ako nema redova u opsegu:

- revenue treba da bude nula ako se koristi COALESCE;
- channel ima nula redova;
- top 5 ima nula redova.

Ako se report i dalje označava kao uspešan, mora se razdvojiti:

```text
nema redova u validnom opsegu
```

od:

```text
upit je pao ili izlaz fajla nedostaje
```

### 18.2 Nevažeći period

---

Ako najnoviji datum nema format:

- `date()` ga može tretirati drugačije;
- interval može biti pogrešan;
- report može biti prazan.

Kontrolu validnosti treba raditi na staging i live podacima.

### 18.3 Otkažene porudžbine

---

Ne preskači otkazane porudžbine u revenue upitu.

Drugi upit mora jasno reći da li broji sve porudžbine ili samo delivered porudžbine.

Ne mešaj:

```text
ukupan broj porudžbina
```

sa:

```text
broj prihoda-generišućih porudžbina
```

### 18.4 Prepisivanje fajla

---

`.output` može da prepiše postojeći fajl.

Za scheduled report možda treba:

- timestamps u imenu;
- archive starog fajla;
- atomicki renaming;
- hash ili red count.

Jednostavan report može prepisati isti fajl, ali treba svest o starom izveštaju.

### 18.5 Greška usred upita

---

Sa `.bail on` skripta se zaustavlja pre sledećih upita.

Output fajl se možda već kreirao i može ostati nepotpun.

Ako report mora da bude atomický, ne objavljuj fajl sve dok su svi upiti prošli.

### 18.6 Pogrešna baza

---

Izlazni fajl može biti validan, ali iz pogrešne baze.

Pre schedule-a čuvaj:

```sql
SELECT MAX(order_date) FROM orders;
```

ili Python upit koji vraća bazni datum.

U scriptu dodaj ime baze u log ili header ako je potrebno.

### 18.7 CSV sa više tabela

---

Jedan CSV nije namenjen da automatski spoji upite sa različitim kolonama.

Ako se koristi jedan `weekly_report.csv`:

- označaj sekciju;
- ili dodaj type i label kolonu;
- ili razdvoji fajlove.

SQLAlchemy skripta koristi razdvojene fajlove radi pouzdanosti.

---

## 19. Razlike prema PostgreSQL-u

---

Osnovni cilj je isti:

- sačuvati upite;
- pokrenuti ih iz terminala;
- generisati report;
- schedule posao;
- zaustaviti greške;
- čuvati izlaz.

Glavne razlike:

| Pojam                | SQLite                            | PostgreSQL                               |
| -------------------- | --------------------------------- | ---------------------------------------- |
| Pokretanje skripte   | `sqlite3 baza ".read report.sql"` | `psql -d baza -f report.sql`             |
| Stdin                | `< report.sql`                    | `psql -f report.sql` ili redirekcija     |
| Header               | `.headers on`                     | `\pset headers on`                       |
| CSV format           | `.mode csv`                       | `\copy ... TO ... CSV HEADER` ili `COPY` |
| Izlaz fajla          | `.once` ili `.output`             | `\copy` ili server `COPY`                |
| Zaustavljanje greške | `.bail on`                        | `ON_ERROR_STOP=1` u psql-u               |
| Današnji datum       | `date('now')`                     | `CURRENT_DATE`                           |
| Nedeljni interval    | `date('now', '-6 days')`          | `CURRENT_DATE - 6`                       |
| Zakazivanje          | Task Scheduler/cron               | cron, pgAgent, systemd, Cloud Scheduler  |

PostgreSQL skripta može početi:

```sql
\set ON_ERROR_STOP on
\pset format csv
\pset headers on
\copy (
    SELECT *
    FROM orders
    WHERE order_date >= CURRENT_DATE - 6
) TO 'weekly_report.csv' CSV HEADER;
```

PostgreSQL `COPY` i `\copy` imaju različite dozvole i lokacije.

Server-side `COPY` piše sa servera.

`psql \copy` piše sa klijentske mašine.

SQLite `.once` i `.output` pišu sa strane SQLite CLI procesa.

U oba sistema report treba da bude schedule-ovan iz jasne putanje i sa jasnim statusom izlaza.

---

## 20. Vežbe

---

### Vežba 1: Weekly report iz skripte

---

Pokreni skriptu iz korena:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/09_weekly_report.txt"
```

Zatim proveri:

- da fajl `weekly_report.csv` postoji;
- da prvi upit ima 9792.26;
- da channel upit ima Online, Store i Phone;
- da top 5 upit ima 5 proizvoda.

Ne menjaj Brightwater bazu.

### Vežba 2: Najnoviji datum

---

Pokreni:

```sql
SELECT MAX(order_date) AS latest_order_date
FROM orders;
```

Zatim proveri da li je rezultat 2026-10-31.

Objasni zašto skripta ne koristi `date('now')` u ovoj probnoj bazi.

### Vežba 3: Stock check

---

Pokreni:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db \
  ".read fast-api-course-my-work/sqlite_for_beginners/playground/cli/10_stock_check.txt"
```

Proveri:

- da `discontinued_products.csv` postoji;
- da ima header;
- da ima 3 proizvoda.

### Vežba 4: Skripta sa SQL read

---

Pokreni SQL skriptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.sql
```

Nad read-only Brightwater bazom.

Da li CSV output fajl treba da se koristi za ovaj fajl?

Objasni razliku između čitljivog terminalnog rezultata i izvezenog CSV.

### Vežba 5: Fixed date bug

---

Namerno fiksiraj period na:

```sql
WHERE order_date >= '2026-10-26'
  AND order_date <= '2026-11-01';
```

Pokreni upit u trenutnom uzorku.

Zatim zameni ga dinamičnim najnovijim datumom.

Koji upit ostaje tačan sledeće nedelje u live bazi?

### Vežba 6: `.bail on`

---

Dodaj namerni SQL typo u privremenoj kopiji skripte i pokreni sa `.bail on`.

Šta se desi sa sledećim upitima?

Ne menjaj izvorni Brightwater fajl.

### Vežba 7: SQLAlchemy report

---

Pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py
```

Proveri četiri CSV fajla.

Da li prvi row ima:

- measure i value;
- channel i orders;
- product_name i units;
- ili discontinued ID kolone.

Rešenja:

- [SQL skripta za lekciju 12/02](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.sql)
- [CLI weekly report](../playground/cli/09_weekly_report.txt)
- [CLI stock check](../playground/cli/10_stock_check.txt)
- [SQLAlchemy skripta za lekciju 12/02](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py)

---

## 21. Samoprovjera

---

Odgovori bez gledanja rešenja:

1. Šta je SQL skripta?
2. Kada se koristi `.read`?
3. Kako se može pokrenuti skripta bez interaktivnog SQLite prompta?
4. Zašto je `.bail on` postavljen na početak?
5. Šta radi `.output`?
6. Kako se `.once` razlikuje od `.output`?
7. Zašto se live report ne oslanja na fiksne datume?
8. Zašto Brightwater skripta koristi MAX(order_date)?
9. Šta radi revenue upit i šta isključuje?
10. Da li channel upit isključuje otkazane porudžbine u kursnom primeru?
11. Zašto top 5 upit ima sekundarni ORDER BY po nazivu?
12. Zašto je jedan CSV sa više upita manje stabilan od četiri odvojena CSV fajla?
13. Kako se report može zakazati u Windows Task Scheduleru?
14. Koja je razlika između Task Scheduler-a i cron-a?
15. Kako SQLAlchemy 2.0 pokreće isti report bez dot-komandi?
16. Kako se isti zadatak razlikuje u PostgreSQL-u?

Kada možeš da objasniš poslednja tri pitanja i pokreneš weekly report plus stock check, prelazak na lekciju 12/03 je spreman.
