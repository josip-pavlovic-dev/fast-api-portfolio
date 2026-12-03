# 01 - Uvoz i izvoz CSV i JSON fajlova

## Cilj lekcije

---

Brightwater finansije žele oktobarske porudžbine u spreadsheet programu.

Dobavljač je poslao novi spisak proizvoda u CSV fajlu i očekuje da se podaci provere pre unosa u realnu tabelu.

U ovoj lekciji učiš:

- šta su CSV i JSON kao tekstualni formati;
- kako `.headers`, `.mode`, `.once` i `.output` rade u SQLite CLI;
- kako izvesti upit u CSV;
- kako izvesti podatke u JSON;
- kako `.import --csv` učita fajl;
- zašto novi uvezeni podaci najpre idu u staging tabelu;
- razliku između stupca sa CSV nazivom i deklarisanog tipa;
- kako `--skip 1` sprečava uvoz zaglavlja kao reda podataka;
- kako se CSV i JSON uvoz/izvoz rade u SQLAlchemy 2.0;
- kako se isti zadatak razlikuje u PostgreSQL-u;
- koje rubne slučajeve obavezno proveriti pre prenosa podataka u produkcionu tabelu.

Prethodna oblast: [11/05 - Indeksi i `EXPLAIN QUERY PLAN`](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md).

Sledeća lekcija: [02 - Automatizacija izvesta i čuvanje SQL skripti](./02_automate_a_report_run_saved_sql_scripts.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/36_import_export_terminal.sql).

---

## 1. Šta su CSV i JSON

---

CSV znači Comma-Separated Values.

CSV je običan tekstualni fajl:

```text
header,header,header
vrednost,vrednost,vrednost
vrednost,vrednost,vrednost
```

Svaki red fajla obično predstavlja jedan red podataka.

Zarez razdvaja kolone u jednostavnom CSV zapisu.

Vrednosti sa zarezom moraju biti pravilno navodnikom omotane:

```csv
sku,product_name
BW-13-061,"Copper Kettle, 2qt"
```

CSV ne čuva jasan tip svake kolone.

Broj `64.99`, tekst `BW-13-061` i datum `2026-10-01` mogu sve biti samo tekstualni delovi CSV fajla pre procesa uvoza.

Zato je potrebno da se nakon uvoza odredi:

- da li je `64.99` REAL;
- da li je `13` INTEGER;
- da li je `2026-10-01` datum u dogovorenom formatu;
- da li je tekst ostao tekst.

JSON znači JavaScript Object Notation.

JSON je takođe tekstualni format, ali ima dodatnu strukturu:

```json
[
  {
    "store_id": 1,
    "store_name": "Brightwater Austin",
    "city": "Austin"
  }
]
```

Osnovni JSON oblici su:

- objekat u `{}` zagradama;
- niz u `[]` zagradama;
- string u dvostrukim navodnicima;
- broj bez navodnika;
- `true`, `false` i `null`.

U Brightwater bazi:

- `products.attributes` može da čuva JSON tekst;
- `stores` ima šest redova;
- `orders` ima 3413 redova;
- oktobar 2026 ima 135 porudžbina.

---

## 2. Export i import nisu isto što i SQL migracija

---

Izvoz znači da se rezultat upita ili tabela pretvaraju u datoteku.

Import znači da se sadržaj datoteke učita u tabelu.

To nije isto što i:

- backup baze;
- promjena DDL šeme;
- SQL migracija;
- transakcija;
- replika;
- premestanje cele SQLite datoteke.

Export može biti read-only u odnosu na bazu.

Na primer, read-only Brightwater konekcija može da izvozi CSV jer upis ide u zaseban fajl:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

SQLite CLI zatim može da napravi fajl kao rezultat upita.

Sam SQL upit ne menja radnu bazu.

Import podrazumeva pisanje u tabelu.

Zato u ovu lekciju import radimo u:

1. novoj `sqlite3 :memory:` bazi;
2. posebnoj probnoj radnoj kopiji;
3. namenjenoj staging šemi.

Ne uvozimo `new_products.csv` direktno u Brightwater `products` tabelu bez provere.

---

## 3. Razlika između CSV i JSON izlaza

---

CSV je pogodan za:

- spreadsheet;
- Excel i LibreOffice;
- jednostavne tablične izveštaje;
- uvoz u druge sisteme;
- pregled svakog reda u tabeli.

JSON je pogodan za:

- API-je;
- web aplikacije;
- programe koji rade sa objektima i nizovima;
- fleksibilne podatke;
- saradnju sa drugim JSON aplikacijama.

CSV nema strukturu objekta.

JSON čuva imena polja uz vrednost.

Primer:

```csv
store_id,store_name,city
1,Brightwater Austin,Austin
```

isto kao JSON objekat:

```json
{
  "store_id": 1,
  "store_name": "Brightwater Austin",
  "city": "Austin"
}
```

CSV red nije isti koncept kao JSON objekt.

CSV je dvodimenzionalni format sa redovima i kolonama.

JSON može imati gnezdene objekte i nizove.

---

## 4. Osnovne SQLite CLI dot-komande

---

Izvoz i uvoz u ovoj lekciji rade kroz SQLite CLI.

To su dot-komande, ne obične SQL naredbe:

```text
.headers on
.mode csv
.once fajl.csv
.output fajl.txt
.import --csv fajl.csv tabela
```

Dot-komande obično ne završavaju se tačka-zarezom.

SQL upiti se završavaju tačka-zarezom.

### 4.1 `.headers on`

---

`.headers on` uključuje imena kolona kao prvi red rezultata u prikladnim režimima.

Za CSV izvoz treba da ima:

```sql
.headers on
.mode csv
```

Poredak ovih dveju komandi nije isto što i komanda.

Najpre se podešava režim zaglavlja, zatim režim CSV.

### 4.2 `.mode csv`

---

`.mode csv` određuje da se rezultat upita formatira kao CSV.

Bez `.mode csv`, rezultat bi mogao biti prikazan kao tabela u terminalu.

### 4.3 `.once`

---

`.once filename.csv` šalje rezultat samo sledećeg upita u fajl.

Primer:

```sql
.once october_orders.csv
SELECT * FROM orders;
```

Po završetku sledećeg upita, rezultati se ponovo mogu prikazivati u terminalu.

To je pogodno za jedan izvoz.

### 4.4 `.output`

---

`.output filename.csv` čuva sve sledeće rezultate u fajl sve dok se izlaz ne vrati:

```sql
.output october_orders.csv
SELECT * FROM orders;
.output
```

Drugi `.output` bez naziva vraća ispis u terminal.

U ovu lekciju `.once` je sigurniji za jedan izvoz jer se izlaz automatski ne može zaboraviti otvoren.

### 4.5 `.import --csv`

---

`.import --csv fajl.csv tabela` čita CSV i umeće vrednosti u tabelu.

To je CLI operacija, ne SQL `INSERT`.

Ako tabela ne postoji, CLI može da je kreira i da imena kolona uzme iz prvog reda.

Ako tabela postoji, CLI ne zna automatski da prvi red preskoči.

Zato se koristi:

```sql
.import --csv --skip 1 fajl.csv tabela
```

`--skip 1` preskače samo prvi red, odnosno zaglavlje.

---

## 5. Izvoz oktobarskih porudžbina u CSV

---

Otvorena je Brightwater radna kopija u read-only režimu:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim se uključuju zaglavlja i CSV režim:

```sql
.headers on
.mode csv
```

Izvezite se porudžbine samo u oktobru 2026:

```sql
.once fast-api-course-my-work/sqlite_for_beginners/playground/october_orders.csv
SELECT *
FROM orders
WHERE order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
ORDER BY order_id;
```

Ovaj upit vraća 135 porudžbina.

CSV fajl ima 136 linija:

- jedna linija je zaglavlje;
- 135 linija su redovi podataka.

Primer prvog reda:

```csv
order_id,customer_id,store_id,channel,order_date,status,shipped_date
13279,32,1,Store,2026-10-01,Delivered,2026-10-01
```

Rezultat se ne vidi u terminalu jer ga `.once` šalje u fajl.

Otvorite generisan CSV fajl u spreadsheet programu.

Ako fajl već postoji, `.once` ga može prepisati.

Ne izvozi osjetljive podatke u zajedničku radnu površinu ako nisu potrebni.

### 5.1 Zašto je poluotvoreni opseg bolji

---

Upit koristi:

```sql
WHERE order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
```

To jasno označava:

- prvi oktobar je uključen;
- prvi novembar nije uključen.

Krajnji opseg `BETWEEN '2026-10-01' AND '2026-10-31'` može biti pogrešan ako `order_date` ima vremenski deo.

Na primer `2026-10-31 23:59` ne odgovara tekstu `2026-10-31` u direktnom `BETWEEN` poređenju.

Za format `YYYY-MM-DD` često je poluotvoreni opseg najjasniji.

---

## 6. Izvoz prodavnica u JSON

---

U istoj read-only Brightwater CLI sesiji:

```sql
.headers on
.mode json
.once fast-api-course-my-work/sqlite_for_beginners/playground/stores.json
SELECT *
FROM stores
ORDER BY store_id;
```

Radna baza ima šest prodavnica.

Izlaz u našem lokalnom SQLite CLI-ju je niz JSON objekata:

```json
[
  {
    "store_id": 1,
    "store_name": "Brightwater Austin",
    "city": "Austin",
    "state": "TX",
    "opened_on": "2019-03-14",
    "sq_ft": 12000
  }
]
```

Primer ne prikazuje čitav fajl.

Prodavnica sa ID 6 ima `sq_ft` NULL, pa JSON vrednost može biti:

```json
"sq_ft": null
```

To je razlika između:

- JSON `null`;
- nedostajuće vrednosti u CSV;
- praznog stringa `""`.

Ova razlika je važna pri uvozu u Python i drugu bazu.

Takođe se mora proveriti:

- da li je fajl niz objekata;
- da li je svaki objekat isti skup ključева;
- da li su JSON tipovi tekst, broj ili null;
- da li je encoding UTF-8.

---

## 7. `.once` i `.output` sa rubnim slučajevima

---

Najčešća greška je da se `.once` i `.output` pomešaju.

Tabela:

| Komanda                 | Ponašanje                    | Kada koristiti                    |
| ----------------------- | ---------------------------- | --------------------------------- |
| `.once datoteka.csv`    | sledeći upit ide u fajl      | jedan ili mali broj izvoza        |
| `.output datoteka.csv`  | svi sledeći upiti idu u fajl | višestruki upiti u jedan izveštaj |
| `.output` bez argumenta | vraća ispis u terminal       | zatvaranje `.output` režima       |
| `.headers on`           | uključuje zaglavlja          | CSV i tablični tekst              |

Ako ostaviš `.output` uključen, upiti mogu imati terminiski izlaz isključen.

Drugi `.output` bez naziva vraća ispis u ekran.

Prethodno otvoreni fajl ostaje završen na disku.

Sledeći upit može koristiti `.once` samo kada je prethodni režim pravilno završen.

---

## 8. CSV uvoz u novu tabelu

---

Lekcijski fajl:

```text
07_course_updates_intro/SQLite_course_lesson_files/new_products.csv
```

Sadrži jedan red zaglavlja i pet novih proizvoda.

Otvorite novu memorijsku bazu:

```bash
sqlite3 :memory:
```

Zatim uvezite CSV u novu tabelu:

```sql
.import --csv \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv \
  new_products_auto
```

Ako `new_products_auto` ne postoji, SQLite:

1. čita prvi red kao imena kolona;
2. kreira tabelu;
3. pretpostavlja da su sve kolone tekst;
4. uvozi pet redova proizvoda.

Zaglavlje ne postaje red podataka u novoj tabeli.

Proveri:

```sql
.mode table
.headers on

SELECT COUNT(*) FROM new_products_auto;
```

Očekivano je 5.

Tipovi prve kolone:

```sql
SELECT
    typeof(sku) AS sku_type,
    typeof(category_id) AS category_type,
    typeof(unit_price) AS price_type
FROM new_products_auto
LIMIT 1;
```

Očekivan rezultat je:

```text
text | text | text
```

Sve tri vrednosti su u staging tabeli tekst.

To znači da `category_id='13'` nije uvoz procitao kao INTEGER.

Numerečka poređenja mogu imati drugačije ponašanje pre deklarisane konverzije.

Staging nije krajni zapis.

Staging služi da se vidi i proveri izvor.

---

## 9. CSV uvoz u postojeću tabelu i greška sa headerom

---

Kreiraj staging tabelu sa tipovima:

```sql
CREATE TABLE new_products_typed (
    sku TEXT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INTEGER NOT NULL,
    supplier_id INTEGER,
    unit_price REAL NOT NULL,
    unit_cost REAL NOT NULL,
    attributes TEXT CHECK(json_valid(attributes))
);
```

Ako tabela već postoji i sada uradiš:

```sql
.import --csv \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv \
  new_products_typed
```

header red se tretira kao običan red podataka.

Rezultat može izgledati kao:

```text
sku         | category_id | unit_price
sku         | category_id | unit_price
BW-13-061   | 13          | 64.99
```

Broj redova je 6 umesto 5.

Prvi red ima SKU `sku`, cenu `unit_price` i ID kategorije `category_id`.

To je namerna greška iz kursa.

Pravilan fix je preskakanje zaglavlja:

```sql
.import --csv --skip 1 \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv \
  new_products_typed
```

Ako tabela već ima redove, pre ponovnog uvoza možeš ih obrisati:

```sql
DELETE FROM new_products_typed;
```

Ako ponovo kreiraš celu staging tabelu:

```sql
DROP TABLE IF EXISTS new_products_typed;
```

Ne koristi `DROP` nad radnom Brightwater tabelom.

Nakon uslovnog uvoza:

```sql
SELECT COUNT(*) FROM new_products_typed;
```

treba da vrati 5.

---

## 10. Zašto staging tabela nije krajni zapis

---

Čak i kada CSV ima pet redova, nisu sva polja automatski ispravna.

Pre prenosa u `products` tabela treba da proveriš:

1. da li postoje svi obavezni stupci;
2. da li SKU ima duplikate;
3. da li su numeričke vrednosti validne;
4. da li su cene veće od nule;
5. da li `category_id` postoji u `categories`;
6. da li `supplier_id` postoji u `suppliers`;
7. da li je `attributes` validan JSON;
8. da li se isti SKU već nalazi u realnoj tabeli;
9. da li se ne prepisuje postojeći proizvod;
10. da li se staging redovi mogu auditovati.

### 10.1 Tipovi staging kolona

---

Ako staging tabela koristi tipove:

```sql
CREATE TABLE new_products_typed (
    sku TEXT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INTEGER NOT NULL,
    supplier_id INTEGER,
    unit_price REAL NOT NULL,
    unit_cost REAL NOT NULL,
    attributes TEXT CHECK(json_valid(attributes))
);
```

uvoz može da pretvori brojčane vrednosti prema afinitetu stupca.

Ne znači da je svaka tekstualna vrednost valjana.

Na primer:

```text
'abc' -> INTEGER afinitet
```

SQLite može da ostavi `TEXT`, pa se mora validirati.

Brojčani `.import` nije isti kao obavezna parsing logika u Pythonu ili PostgreSQL `COPY`.

### 10.2 Check za JSON

---

CSV kolona `attributes` uvek je tekst.

Za tipiziranu staging tabelu koristimo:

```sql
attributes TEXT CHECK(json_valid(attributes))
```

To odbija nevažeći JSON u staging tabeli.

Ako je JSON5 ili nema dvostruke navodnike:

```text
{material: copper}
```

ne važi kao standardni JSON.

U staging tabeli ne pretvara se nevažeći JSON u objekt.

On ostaje tekst koji treba da se pregleda ili odbije.

---

### 10.3 Provera SKU duplikata

Izvorni fajl može imati isti SKU više puta:

```sql
SELECT sku, COUNT(*) AS occurrences
FROM new_products_typed
GROUP BY sku
HAVING COUNT(*) > 1;
```

Ako Brightwater tabela ima jedinstveni indeks:

```sql
CREATE UNIQUE INDEX ...
ON products(sku);
```

duplikat mora da se reši pre prenosa.

---

### 10.4 Provera stranih ključeva

Koristi staging i Brightwater izvor u read-only attachmentu:

```sql
ATTACH DATABASE 'file:.../brightwater_practice.db?mode=ro'
AS brightwater_source;

SELECT n.*
FROM new_products_typed AS n
WHERE NOT EXISTS (
    SELECT 1
    FROM brightwater_source.categories AS c
    WHERE c.category_id = n.category_id
);
```

Za `supplier_id` koristi isti obrasac sa `suppliers`.

Ako postoji red bez kategorije ili dobavljača, taj red ne sme preći u realnu tabelu.

---

### 10.5 Prenos u realnu tabelu

Prenos se može izvršiti tek nakon provera.

Sa ispravnim podacima primer `INSERT` može biti:

```sql
INSERT INTO products (
    sku,
    product_name,
    category_id,
    supplier_id,
    unit_price,
    unit_cost,
    discontinued,
    attributes
)
SELECT
    sku,
    product_name,
    category_id,
    supplier_id,
    unit_price,
    unit_cost,
    0,
    attributes
FROM new_products_typed
WHERE json_valid(attributes)
  AND category_id IS NOT NULL
  AND unit_price > 0;
```

Ovaj upit ostaje primer.

Ne pokreći ga nad radnom Brightwater bazom bez izričite dozvole i probne kopije.

---

## 11. SQLAlchemy 2.0 uvoz i izvoz

SQLAlchemy ne poziva SQLite CLI dot-komande.

Za izvoz se koriste:

```python
import csv
import json
```

Na čitanju podataka koristi se read-only `SessionLocal` i vezani parametri:

```python
october_rows = session.execute(
    text("""
        SELECT
            order_id,
            customer_id,
            store_id,
            channel,
            order_date,
            status,
            shipped_date
        FROM orders
        WHERE order_date >= :start
          AND order_date < :end
        ORDER BY order_id
        """),
    {
        "start": "2026-10-01",
        "end": "2026-11-01",
    },
).mappings().all()
```

Za CSV izlaz koristi se:

```python
fieldnames = [
    "order_id",
    "customer_id",
    "store_id",
    "channel",
    "order_date",
    "status",
    "shipped_date",
]

with october_csv.open(
    "w",
    encoding="utf-8",
    newline="",
) as output_file:
    writer = csv.DictWriter(
        output_file,
        fieldnames=fieldnames,
        extrasaction="ignore",
    )
    writer.writeheader()
    writer.writerows(dict(row) for row in october_rows)
```

Za JSON izlaz koristi se `json.dump` nad nizom rečnika:

```python
with stores_json.open("w", encoding="utf-8") as output_file:
    json.dump(
        [dict(row) for row in stores],
        output_file,
        ensure_ascii=False,
        indent=2,
    )
```

Za uvoz se koristi zasebna memorijska SQLAlchemy konekcija:

```python
memory_engine = create_engine("sqlite+pysqlite:///:memory:")

with memory_engine.begin() as connection:
    connection.exec_driver_sql("""
        CREATE TABLE new_products_text (
            sku TEXT,
            product_name TEXT,
            category_id TEXT,
            supplier_id TEXT,
            unit_price TEXT,
            unit_cost TEXT,
            attributes TEXT
        )
        """)
```

`csv.DictReader` preskače prvi red CSV-a kao zaglavlje:

```python
with source_csv.open(
    "r",
    encoding="utf-8",
    newline="",
) as input_file:
    reader = csv.DictReader(input_file)
    for row in reader:
        print(row["sku"], row["unit_price"])
```

Nakon toga se numeričke vrednosti explicitno prebacuju u tip:

```python
{
    "category_id": int(category_id),
    "supplier_id": int(supplier_id),
    "unit_price": float(unit_price),
    "unit_cost": float(unit_cost),
}
```

Python konverzija je drugačija od SQLAlchemy `create_all()`.

`create_all()` ne uspostavlja postojeću Brightwater šemu iz migracije.

Za novu staging tabelu u memoriji `exec_driver_sql()` i `text()` su prikladni.

Kompletna skripta je:

- [SQLAlchemy primer 12/01](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py)

Pokretanje iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py
```

---

## 12. DB Browser CSV i JSON rad

DB Browser prikazuje iste import/export funkcionalnosti kroz grafički interfejs.

Za CSV izvoz tabele:

```text
File -> Export -> Table(s) as CSV file
```

ili ekvivalent u vašoj verziji.

Proverite:

- ime izlazne datoteke;
- separator;
- da li se prvi red koristi kao header;
- koju tabelu izvozite;
- da li Excel zna encoding;
- da li se stari fajl prepisuje.

Za uvoz CSV-a u postojeću ili novu tabelu:

```text
File -> Import -> Table from CSV file
```

Koristite preview pre potvrde.

U DB Browser-u:

- header prvo treba označiti ako prvi red sadrži nazive;
- separator može biti zarez, tačka-zarez ili drugačiji;
- nova tabela može dobiti sve kolone kao TEXT;
- tipovi se mogu promeniti u eksplicitnoj CREATE TABLE tabeli ili nakon staging procesa.

Za JSON uvoz ili izvoz DB Browser može imati drugačije meni opcije zavisno od verzije.

SQLite CLI je stabilniji deo kursa jer je ponašanje jasno u komandi i skripti.

---

## 13. Rubni slučajevi uvoza i izvoza

> Rubni slučajevi uvoza i izvoza se odnose na situacije koje mogu izazvati neočekivano ponašanje ili greške prilikom rada sa CSV i JSON fajlovima.

---

### 13.1 Header

Ako novi import kreira tabelu, header postaje imena stupaca.

Ako tabela već postoji, header može postati red podataka.

Ako se preskače prvi red, preskače se tačno jedan prvi red.

---

### 13.2 Zarez u vrednosti

CSV mora koristiti navodnike:

```csv
"Copper Kettle, 2qt",64.99
```

Ne pokušavaj da deliš zarez ručno sa `split(',')`.

Standardni `csv` parser u Pythonu zna da obrađuje zarez u navodnicima.

---

### 13.3 CSV encoding

Koristi UTF-8 kad god je moguće.

Najbolje:

```python
open(path, "r", encoding="utf-8", newline="")
open(path, "w", encoding="utf-8", newline="")
```

Stari Windows fajlovi mogu koristiti drugačiji encoding i dodati nevidljive karaktere.

UTF-8 je očekivan za JSON i moderni fajlove.

---

### 13.4 CRLF i LF

Windows fajl može imati CRLF završetak reda.

Python CSV parser sa `newline=""` pravilno čita oba formatiranja.

Ne uklanjaj CRLF ručno ako standardni parser može da ga obradi.

---

### 13.5 Prazno, NULL i nula

CSV nema jedinstveni standard za NULL.

Prazna ćelija može biti:

- prazan string;
- `NULL`;
- nedostajuća vrednost;
- `0`;
- string `"NULL"`.

Bez definicije pravila postoji rizik pogrešnog prenosa.

U staging tabeli treba utvrditi koja polja smeju biti prazna.

Primer:

```sql
SELECT *
FROM new_products_typed
WHERE supplier_id IS NULL;
```

---

### 13.6 Nevažeći broj

Fajl može imati:

```text
64.99
abc
64,99
```

SQLite REAL afinitet ne garantuje da će aplikacija odmah dobiti grešku za nevažeći tekst.

Prvo parsiraj i validiraj.

U Pythonu možeš koristiti `Decimal` za novčane vrednosti.

Float se ne sme koristiti kao jedino rešenje za tačan novčani račun u produkcionom finansijskom sistemu.

---

### 13.7 Nevažeći JSON

Ako je CSV polje `attributes` nevažeći JSON, `json_valid()` vraća 0.

CHECK ograničenje može odbiti red kada je tabela:

```sql
attributes TEXT CHECK(json_valid(attributes))
```

Ne treba pretvarati nevažeći JSON u `{}` objekt samo da bi parsiranje prošlo.

Najpre se nevažeći red označava i ispravlja u izvoru.

---

### 13.8 Duplikati

CSV može imati isti SKU dva puta.

Staging može sadržati oba reda.

Realna tabela može imati UNIQUE ograničenje.

Odluči unapred:

- odbij ceo batch;
- preskoči duplikat;
- ažuriraj postojeći red;
- prijavi grešku korisniku.

Te različite politike nisu iste.

---

### 13.9 Putanje

Relativne putanje u CLI primerima rade iz root-a repozitorijuma.

Ako pokrećeš iz drugog foldera:

```text
sqlite3 :memory:
.read neka/relativna/putanja
```

putanja može biti pogrešna.

Najpre proveri trenutni folder.

Ne zavodi se na `.shell` ako ga SQLite build ne podržava.

---

### 13.10 Prepisivanje izlaza

`.once novi.csv` može prepisati postojeći fajl.

Ako fajl ima važne stare podatke:

1. proveri ime;
2. napravi naziv sa vremenskim otiskom;
3. proveri da li izlaz treba append;
4. ne zamenjuj referentnu bazu.

CSV/JSON fajl se može koristiti u verzionisanju samo ako ne sadrži privatne podatke.

---

## 14. Razlike prema PostgreSQL-u

U PostgreSQL-u je osnovni cilj isti:

- izvesti rezultat ili tabelu u tekst;
- uvesti tekst u staging tabelu;
- validirati tip i strane ključeve;
- tek onda preneti redove u realnu tabelu.

Glavne razlike:

| Pojam           | SQLite                                        | PostgreSQL                                          |
| --------------- | --------------------------------------------- | --------------------------------------------------- |
| Format reda     | CLI `.mode csv` i `.once`                     | `COPY`/`\copy` i SQL klijenti                       |
| Uvoz CSV-a      | `.import --csv` u SQLite CLI                  | `COPY` na serveru ili `\copy` u psql-u              |
| Tipovi          | staging može biti TEXT; afinitet se koristi   | staging može biti eksplicitni tip, server proverava |
| Zaglavlje       | `--skip 1` ili ručno preskakanje              | `CSV HEADER`                                        |
| JSON tekst      | JSON1 funkcije i često `TEXT` čuvanje         | native `JSON` i binarni `JSONB`                     |
| JSON validacija | `json_valid()` i CHECK                        | server proverava JSON tip                           |
| Izvoz JSON      | `.mode json` u SQLite CLI                     | `row_to_json`, `json_agg`, `COPY` ili API           |
| Nevažeći tipovi | mogu ostati tekst ili se konvertovati slabije | `COPY` i CAST mogu prijaviti grešku                 |

PostgreSQL CSV primer u psql-u:

```sql
\copy new_products
FROM 'new_products.csv'
WITH (FORMAT csv, HEADER true);
```

`COPY` u PostgreSQL-u može biti stroži prema tipu stupca.

JSONB ima binarnu reprezentaciju i GIN indeksiranje.

SQLite JSON je često TEXT i koristi JSON1 funkcije.

PostgreSQL JSON/JSONB razlika ne znači da je CSV sam po sebi kompatibilan bez checka.

CSV se mora i dalje validirati po vrednostima i ključevima.

---

## 15. Vežbe

Vežbe pokreni u read-only Brightwater konekciji za izvoz i u memorijskoj bazi za uvoz.

Ne menjaj Brightwater radnu kopiju.

---

### Vežba 1: Izvoz oktobarskih porudžbina

Otvorite:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Učitajte:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/07_export_CSV_and_JSON.txt
```

Zatim proverite:

```sql
SELECT COUNT(*)
FROM orders
WHERE order_date >= '2026-10-01'
  AND order_date < '2026-11-01';
```

Očekivano je 135.

Otvorite generisan `october_orders.csv`.

Da li CSV fajl ima header i 135 redova podataka?

---

### Vežba 2: Izvoz prodavnica u JSON

Isti read-only CLI fajl izvozi i JSON:

```text
stores.json
```

Proverite:

```sql
SELECT COUNT(*) FROM stores;
```

Očekivano je 6.

Otvorite JSON u editoru.

Možeš li pronaći prodavnicu sa `sq_ft = null`?

---

### Vežba 3: Automatski import u novu tabelu

Pokrenite novu memorijsku sesiju:

```bash
sqlite3 :memory:
```

Učitajte:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/08_import_CSV_staging_in_memory.txt
```

Odgovorite:

- koliko redova ima `new_products_auto`;
- koji storage class ima `category_id`;
- koji storage class ima `unit_price`.

---

### Vežba 4: Namerna greška sa headerom

Bez `--skip 1`, uvezite CSV u `new_products_without_skip`.

Proverite:

```sql
SELECT COUNT(*) FROM new_products_without_skip;
```

Očekivano je 6.

Koji red predstavlja zaglavlje?

Zašto je taj red problem?

---

### Vežba 5: Tipizirani staging sa skip 1

Nakon ispravnog uvoza:

```sql
.import --csv --skip 1 \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv \
  new_products_typed
```

proverite:

```sql
SELECT COUNT(*) AS rows FROM new_products_typed;
```

Očekivano je 5.

Za sve redove proverite:

```sql
SELECT
    typeof(category_id),
    typeof(unit_price),
    json_valid(attributes)
FROM new_products_typed;
```

---

### Vežba 6: Provera stranih ključeva

Pokrenite SQL skriptu:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.sql
```

Proverite:

- da li ima redova bez validne kategorije;
- da li ima redova bez validnog dobavljača;
- da li ima duplikata SKU;
- da li svi atributi imaju validan JSON.

Ne uvezite redove u Brightwater `products` tabelu.

---

### Vežba 7: SQLAlchemy izvoz i uvoz

Pokrenite:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py
```

U rezultatima proverite:

- 135 oktobarskih redova;
- 6 prodavnica u JSON fajlu;
- 5 tipiziranih uvoznih proizvoda;
- da staging ima TEXT stupce;
- da tipizirana tabela ima INTEGER i REAL.

Rešenja:

- [SQL vežba za lekciju 12/01](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.sql)

- [SQLite CLI izvoz](../playground/cli/07_export_CSV_and_JSON.txt)
- [SQLite CLI uvoz](../playground/cli/08_import_CSV_staging_in_memory.txt)
- [SQLAlchemy vežba za lekciju 12/01](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py)

---

## 16. Samoprovera

Odgovori bez gledanja rešenja:

**1. Koja je razlika između `CSV` i `JSON`?**

- `CSV` je tekstualni format gde su podaci odvojeni zarezima i svaka linija predstavlja jedan red, dok je `JSON` strukturirani format koji može da sadrži ugnježdene objekte i nizove. `CSV` je jednostavan za čitanje i obradu u tabelarnim alatima, dok `JSON` omogućava kompleksnije strukture podataka.

**2. Zašto je `.once` pogodan za jednokratni izvoz za razliku od `.output`? Navedite prednosti i mane.**

- `.once` je pogodan za jednokratni izvoz jer omogućava direktan i privremen izlaz u fajl bez potrebe za eksplicitnim zatvaranjem, dok `.output` zahteva ručno zatvaranje i može biti koristan za višekratne ili dugotrajne izvoze. Prednost `.once` je jednostavnost i brzina za jednokratne zadatke, dok je mana što nije fleksibilan za složenije scenarije. Prednost `.output` je kontrola nad višestrukim izvozima, dok je mana što zahteva dodatnu pažnju pri zatvaranju.

**3. Zašto `.output` mora da se zatvori sa `.output` bez argumenta?**

- `.output` usmerava sve naredne rezultate u određeni fajl dok se ne zatvori. Ako se ne zatvori sa `.output` bez argumenta, SQLite će i dalje pokušavati da piše u fajl, što može dovesti do gubitka podataka ili nepredviđenog ponašanja. Zatvaranje sa `.output` bez argumenta vraća izlaz na standardni izlaz (ekran).

**4. Zašto se izvoz može uraditi nad read-only bazom?**

- Izvoz ne menja podatke u bazi, već samo čita postojeće podatke i zapisuje ih u fajl. Zato je moguće izvesti podatke iz baze koja je otvorena u read-only režimu, jer se ne vrše nikakve izmene nad samom bazom.

**5. Kako se eksportuje samo oktobar 2026?**

- Da bi se eksportovao samo oktobar 2026, potrebno je koristiti `WHERE` uslov u SQL upitu koji filtrira podatke po datumu, na primer: `SELECT * FROM sales WHERE strftime('%Y-%m', date) = '2026-10';`. Ovaj upit će izdvojiti samo redove koji pripadaju oktobru 2026. i omogućiti njihov izvoz u CSV ili JSON fajl.

**6. Koliko CSV redova podataka ima oktobarski izvoz?**

- Broj CSV redova podataka u oktobarskom izvozu zavisi od broja redova u tabeli `sales` koji zadovoljavaju uslov `strftime('%Y-%m', date) = '2026-10'`. Može se proveriti brojanjem redova u rezultatu upita ili pregledom CSV fajla.

**7. Koliko JSON objekata ima izvezeni stores fajl?**

- Broj JSON objekata u izvezenom `stores` fajlu zavisi od broja redova u tabeli `stores`. Svaki red u tabeli se pretvara u jedan JSON objekat prilikom izvoza. Može se proveriti brojanjem objekata u JSON fajlu ili brojanjem redova u tabeli `stores`.

**8. Šta se desi kada `.import --csv` uvozi u novo kreiranu tabelu?**

- Kada `.import --csv` uvozi podatke u novo kreiranu tabelu, SQLite automatski kreira kolone u tabeli na osnovu CSV fajla, pri čemu sve kolone imaju tip `TEXT`. Podaci iz CSV fajla se zatim ubacuju u ovu tabelu. Ovo omogućava brz i jednostavan uvoz, ali može zahtevati dodatne korake za prilagođavanje tipova kolona ako je potrebno.

**9. Zašto su sve kolone auto-kreirane staging tabele TEXT?**

- Sve kolone u auto-kreiranoj staging tabeli su tipa `TEXT` zato što SQLite ne zna unapred tipove podataka iz CSV fajla. CSV fajl sadrži samo tekstualne vrednosti, pa SQLite koristi `TEXT` kao podrazumevani tip kolona. Nakon uvoza, moguće je izvršiti konverziju kolona u odgovarajuće tipove ako je potrebno.

**10. Šta se desi kada `.import --csv` uvozi zaglavlje u postojeću tabelu?**

- Kada `.import --csv` uvozi CSV fajl sa zaglavljem u postojeću tabelu, SQLite će tretirati prvi red kao običan podatak i pokušati da ga ubaci u tabelu. Ako zaglavlje ne odgovara tipu kolona ili ograničenjima tabele, može doći do greške ili neispravnog unosa podataka. Zato je važno koristiti opciju `--skip 1` da bi se preskočio prvi red sa zaglavljem.

**11. Kako `--skip 1` rešava taj problem?**

- Opcija `--skip 1` govori SQLite-u da preskoči prvi red CSV fajla prilikom uvoza. Na taj način se zaglavlje ne tretira kao običan podatak i ne pokušava da se ubaci u tabelu, čime se izbegavaju greške i neispravni unosi. Ovo omogućava ispravan uvoz podataka iz CSV fajla sa zaglavljem.

**12. Zašto staging tabela postoji pre prenosa u realnu tabelu?**

- Staging tabela služi kao privremeno skladište podataka koji se uvoze iz CSV fajla. Ona omogućava proveru i čišćenje podataka pre nego što se ubace u realnu tabelu. Na ovaj način se izbegavaju greške i neispravni podaci u glavnoj tabeli, jer se svi problemi mogu identifikovati i ispraviti u staging tabeli pre konačnog prenosa.

**13. Koje checkove treba uraditi pre uvoza proizvoda u `products`?**

- Pre uvoza proizvoda u tabelu `products`, treba proveriti da li su svi podaci u staging tabeli validni. To uključuje proveru da li su obavezna polja popunjena, da li su tipovi podataka ispravni (npr. cene su brojevi, datumi su u ispravnom formatu), da li ne postoje duplikati koji bi kršili jedinstvena ograničenja, i da li su svi strani ključevi validni. Ove provere pomažu da se izbegnu greške prilikom prenosa podataka iz staging tabele u realnu tabelu.

**14. Kako SQLAlchemy 2.0 čita read-only Brightwater podatke za izvoz?**

- SQLAlchemy 2.0 može čitati read-only Brightwater podatke tako što se kreira odgovarajući `Engine` sa parametrima koji omogućavaju samo čitanje. Na ovaj način se podaci mogu izvoziti bez rizika od modifikacije originalnih podataka. Tipično se koristi `create_engine` funkcija sa odgovarajućim URL-om baze podataka i opcijama za read-only pristup.

**15. Kako se u SQLAlchemy-u preskače CSV header pri uvozu?**

- U SQLAlchemy-u, kada se koristi `pandas` za čitanje CSV fajla pre uvoza u bazu, može se koristiti parametar `skiprows=1` u funkciji `pandas.read_csv` da bi se preskočio prvi red sa zaglavljem. Na primer:

```python
import pandas as pd
from sqlalchemy import create_engine

engine = create_engine("sqlite:///my_database.db")
df = pd.read_csv("data.csv", skiprows=1)
df.to_sql("my_table", engine, if_exists="append", index=False)
```

Ovo osigurava da prvi red CSV fajla, koji sadrži zaglavlje, neće biti ubačen u tabelu kao običan podatak.

**16. Kako se isti zadatak razlikuje u PostgreSQL-u?**

- U PostgreSQL-u, uvoz CSV fajla sa preskakanjem zaglavlja može se obaviti korišćenjem `COPY` komande sa opcijom `HEADER`. Na primer:

```sql
COPY my_table FROM '/path/to/data.csv' CSV HEADER;
```

Ova komanda automatski preskače prvi red `CSV fajla` koji **sadrži zaglavlje**, čime se izbegava ubacivanje neispravnih podataka u tabelu.

U `SQLAlchemy`-u, za `PostgreSQL` se može koristiti `pandas.read_csv` sa `skiprows=1` na isti način kao i za `SQLite`, ili se može koristiti `COPY` komanda preko `execute` metode engine-a.

**NAPOMENA:** Kada možeš tačno da objasniš poslednja tri pitanja i demonstriraš staging uvozne podatke, prelazak na lekciju 12/02 je spreman.
