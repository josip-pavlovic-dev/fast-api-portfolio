# 01 — Uvoz i izvoz CSV i JSON podataka u PostgreSQL-u

Ova lekcija je PostgreSQL par SQLite lekcije [12/01 — Uvoz i izvoz CSV i JSON fajlova](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md). Isti poslovni zadatak — izvoz oktobarskih porudžbina i provera novog spiska proizvoda — rešavaćemo PostgreSQL alatima, ali uz važnu razliku: PostgreSQL je serverska baza, a `psql` je klijent koji može da čita i piše lokalne fajlove.

Pre rada pročitaj [README oblasti 12](./README.md). Ova lekcija koristi `brightwater_postgresql_practice` na portu `5433` samo za čitanje, dok se probni CSV uvoz izvršava u privremenoj tabeli unutar `sql_learning`. Ne učitavamo proizvode u Brightwater tabelu `products`.

## Ciljevi lekcije

- Razlikovati CSV od JSON-a i razumeti šta se gubi ili menja pri prenosu između tekstualnog fajla i tipizovane baze.
- Razlikovati serverski SQL `COPY` od klijentske `psql` komande `\copy`, naročito mesto na kojem se nalazi putanja do fajla.
- Izvesti CSV rezultat bez davanja PostgreSQL serveru pristupa lokalnom fajl-sistemu.
- Izvesti niz JSON objekata pomoću PostgreSQL JSON funkcija i bezbedno ga zapisati iz `psql` klijenta.
- Uvesti CSV u namensku privremenu staging tabelu i proveriti zaglavlje, parsiranje tipova, JSON, duplikate i reference pre bilo kakvog prenosa u poslovnu tabelu.
- Povezati PostgreSQL postupak sa SQLite CLI-jem i SQLAlchemy 2.0, bez pretpostavke da su njihove komande ili pravila uvoza ista.

## 1. CSV i JSON predstavljaju različite oblike prenosa podataka

CSV (_Comma-Separated Values_) je tekstualni, redno-kolonski format. Svaki red predstavlja zapis, a vrednosti se razdvajaju delimiterom, obično zarezom; ako vrednost sadrži zarez, navodnik ili znak novog reda, CSV parser mora ispravno da obradi navodnike i escape pravila. CSV sam po sebi ne nosi pouzdanu deklaraciju tipa kolone: `13`, `64.99`, `2026-10-01` i `true` u fajlu su tekstualni zapisi sve dok ih uvoznik ne pretvori i proveri.

JSON (_JavaScript Object Notation_) je tekstualni format za vrednosti, nizove i objekte. JSON objekat čuva nazive polja uz vrednosti, a niz može sadržati više takvih objekata; za razliku od CSV-a, JSON može predstavljati i ugnježdene strukture. JSON sintaksa razlikuje string, broj, boolean i `null`, ali baza i dalje mora da proveri da sadržaj odgovara očekivanom modelu i pravilima aplikacije.

| Svojstvo      | CSV                                               | JSON                                                    |
| ------------- | ------------------------------------------------- | ------------------------------------------------------- |
| Osnovni oblik | Redovi i kolone sa delimiterom                    | Vrednosti, objekti i nizovi                             |
| Nazivi polja  | Obično jedan red zaglavlja                        | Ugrađeni u svaki objekat                                |
| Gnežđenje     | Nije prirodno podržano                            | Podržano                                                |
| Tipovi        | Ne deklarisu se pouzdano u fajlu                  | Postoje JSON tipovi, ali ne i poslovna ograničenja baze |
| Česta namena  | Spreadsheet-i, masovni uvoz i tabelarni izveštaji | API-ji, razmena objekata i fleksibilna polja            |

`SQL NULL`, prazan CSV string i JSON `null` nisu ista stvar. PostgreSQL-ov CSV režim po podrazumevanom pravilu tumači nequoted prazno polje kao `NULL`, dok quoted prazno polje `""` predstavlja prazan string; konkretan ugovor može dodatno da promeni `NULL` opcija. U JSON-u je `null` vrednost unutar dokumenta, dok je SQL `NULL` odsustvo vrednosti u koloni. Uvek dogovori ova pravila sa proizvođačem fajla.

## 2. `COPY` je serverska SQL naredba, a `\copy` je klijentska `psql` komanda

`COPY` prenosi redove između PostgreSQL tabela/upita i ulazno-izlaznog toka ili fajla koji vidi **server**. Na primer, `COPY ... TO '/putanja/fajl.csv'` pokušava da piše u fajl na računaru i u direktorijumu PostgreSQL server procesa, a `COPY ... FROM '/putanja/fajl.csv'` traži da taj server pročita fajl. Serverski fajl pristup zahteva odgovarajuće privilegije i dozvole operativnog sistema; zato nije ispravno pretpostaviti da je putanja na računaru korisnika dostupna PostgreSQL-u.

`\copy` je `psql` meta-komanda. Ona čita ili piše lokalni fajl na računaru na kojem radi `psql`, a zatim prenosi sadržaj kroz PostgreSQL konekciju; korisniku i dalje trebaju odgovarajuća prava za tabelu, ali PostgreSQL server ne mora da ima pravo čitanja korisnikovog fajla. Ako su klijent i server na različitim računarima, putanja u `\copy` se odnosi na fajl-sistem **klijenta**.

| Operacija                           | `COPY`                                                           | `\copy`                                                               |
| ----------------------------------- | ---------------------------------------------------------------- | --------------------------------------------------------------------- |
| Ko obrađuje putanju fajla           | PostgreSQL server                                                | `psql` klijent                                                        |
| `COPY ... TO STDOUT` / `FROM STDIN` | Prenosi kroz konekciju, bez serverske putanje                    | Može da poveže prenos sa lokalnim fajlom ili terminalom               |
| Uobičajena prava                    | SQL prava i, za serverske fajlove, posebna serverska privilegija | SQL prava za tabelu i lokalna prava korisnika koji je pokrenuo `psql` |
| Preporuka za ovu vežbu              | Koristimo `TO STDOUT` za čist SQL primer                         | Koristimo `\copy` za lokalne CSV fajlove                              |

Komanda `COPY ... PROGRAM` pokreće program u okruženju PostgreSQL servera i nosi dodatni rizik; nije potrebna za ovu lekciju. Za lokalne kursne fajlove koristićemo `\copy`, a `COPY` fajl-putanju na serveru nećemo koristiti.

`COPY` i `\copy` su za CSV i tekstualne kolone. PostgreSQL nema `COPY FORMAT JSON` opciju: JSON izvoz se prvo formira SQL JSON funkcijama, pa ga `psql` zapisuje kao tekst. `psql` 19 nema `\pset format json`; u vežbi se JSON rezultat usmerava kroz `\o` dok su izlaz i zaglavlje podešeni na sirov, neporavnat tekst.

## 3. Bezbedan CSV izvoz oktobarskih porudžbina

Izvoz iz Brightwater-a je upit za čitanje: iz baze se uzima samo potreban skup kolona, filtriran poluotvorenim datumskim opsegom, a rezultat se zapisuje u lokalni CSV. Poluotvoreni opseg uključuje početak 1. oktobra, ali isključuje početak 1. novembra; ovaj obrazac ispravno radi i kada kolona kasnije postane vremenska oznaka.

```sql
COPY (
    SELECT
        order_id,
        customer_id,
        store_id,
        channel,
        order_date,
        status,
        shipped_date
    FROM orders
    WHERE order_date >= DATE '2026-10-01'
      AND order_date < DATE '2026-11-01'
    ORDER BY order_id
) TO STDOUT
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
```

`COPY ... TO STDOUT` šalje CSV kroz klijentsku konekciju i ne zahteva putanju na serveru. Za lokalni fajl koristi se ekvivalentna `\copy (...) TO 'putanja/fajl.csv' WITH (...)` forma iz [psql CLI izvozne vežbe](../playground/cli/09_postgresql_export_csv_and_json.txt). Provereno je da Brightwater na portu `5433` za ovaj opseg vraća 135 redova; rezultatni CSV zato ima zaglavlje i 135 redova podataka.

`HEADER true` pri izvozu dodaje red sa imenima izabranih kolona. Pri uvozu je bitno razlikovati običan `HEADER true`, koji samo preskoči prvi red, od `HEADER MATCH`, koji na PostgreSQL-u 19 proverava da nazivi i redosled zaglavlja odgovaraju navedenoj listi kolona. Ni `HEADER true` ni `HEADER MATCH` ne zamenjuju proveru vrednosti, tipova ili poslovnih pravila.

## 4. JSON izvoz pomoću SQL agregacije

Za JSON niz objekata SQL može pretvoriti svaki red u JSON objekat funkcijom `to_jsonb`, objediniti objekte funkcijom `jsonb_agg` i urediti ih unutar agregata. `COALESCE` vraća prazan niz `[]` umesto SQL `NULL` kada upit ne pronađe nijedan red; `jsonb_pretty` olakšava pregled izlaza, ali nije uslov za validnost JSON-a.

```sql
SELECT jsonb_pretty(
    COALESCE(
        jsonb_agg(to_jsonb(store_row) ORDER BY store_id),
        '[]'::jsonb
    )
) AS stores_json
FROM (
    SELECT store_id, store_name, city, state, opened_on, sq_ft
    FROM stores
) AS store_row;
```

Ovaj upit daje jedan JSON niz sa šest objekata. Ako je `sq_ft` SQL `NULL`, vrednost u odgovarajućem JSON objektu postaje JSON `null`; nemoj je neprimetno pretvarati u nulu ili prazan string. Za zapis u fajl koristi se `psql` preusmeravanje `\o`, sa `\pset format unaligned` i uključenim `\pset tuples_only`, kako bi fajl sadržao samo JSON vrednost, a ne zaglavlje ili formatiranu tabelu. Primer je u izvoznom CLI fajlu.

JSON agregacija može da stvori veliki rezultat u memoriji PostgreSQL servera i da vrati jedan veoma veliki red. Za veoma velike izvoze razmotri strimovanje manjih skupova, CSV ili alat aplikacionog nivoa umesto jednog neograničenog `jsonb_agg`.

## 5. Uvoz počinje u staging tabeli, a ne u poslovnoj tabeli

_Staging tabela_ je privremena ili pomoćna tabela u koju se prenose sirovi ulazni redovi radi pregleda i validacije pre nego što se razmatra njihov prenos u ciljnu tabelu. U ovoj lekciji CSV fajl [new_products.csv](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv) ima zaglavlje i pet redova; import u PostgreSQL-u se izvršava u posebnoj `sql_learning` bazi i `TEMP` tabeli, ne u Brightwater `products`.

Kada je kvalitet izvornog CSV-a nepoznat, staging kolone tipa `text` čuvaju sadržaj pre konverzije. Tako jedan neispravan broj ne mora odmah da prekine učitavanje celog fajla, a uzrok može da se pronađe i prijavi pre tipizacije. Uvozni primer koristi `HEADER MATCH`, UTF-8 i eksplicitnu listu kolona:

```sql
BEGIN;

CREATE TEMP TABLE new_products_raw (
    sku text,
    product_name text,
    category_id text,
    supplier_id text,
    unit_price text,
    unit_cost text,
    attributes text
) ON COMMIT DROP;

\copy new_products_raw (sku, product_name, category_id, supplier_id, unit_price, unit_cost, attributes) FROM 'fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_products.csv' WITH (FORMAT csv, HEADER MATCH, ENCODING 'UTF8')

SELECT COUNT(*) AS imported_rows
FROM new_products_raw;

ROLLBACK;
```

Ovaj primer je skraćen prikaz; puna skripta prvo proverava konekciju, prikazuje validacione upite i na kraju radi `ROLLBACK`. `CREATE TEMP TABLE` pravi objekat vidljiv samo trenutnoj konekciji, a `ON COMMIT DROP` sprečava da privremena tabela preživi uspešan commit. `ROLLBACK` u kursnoj vežbi uklanja uvoz i staging objekat; ni trajna tabela ni Brightwater podaci se ne menjaju.

PostgreSQL 19 pruža `pg_input_is_valid(tekst, tip)` za proveru da li je tekst moguće parsirati kao navedeni tip. Funkcija vraća `false` za nevažeći unos umesto da obori ceo validacioni upit:

```sql
SELECT
    sku,
    pg_input_is_valid(category_id, 'integer') AS category_id_is_valid,
    pg_input_is_valid(unit_price, 'numeric') AS unit_price_is_valid,
    pg_input_is_valid(attributes, 'jsonb') AS attributes_are_valid_json
FROM new_products_raw
ORDER BY sku;
```

Poseban upit treba da pronađe ponovljene SKU vrednosti:

```sql
SELECT sku, COUNT(*) AS occurrences
FROM new_products_raw
GROUP BY sku
HAVING COUNT(*) > 1;
```

Tek kada su format, obavezne vrednosti, tipovi, duplikati i reference provereni može se formirati tipizovan `SELECT` iz staging tabele. Na stvarnom uvozu se moraju proveriti strani ključevi prema ciljnoj bazi, postojanje istog SKU-a i dogovorena politika za duplikate; provera ID-jeva u `sql_learning` ne dokazuje da oni važe u nekoj drugoj bazi. Ova lekcija namerno ne sadrži `INSERT` u Brightwater niti automatsko ažuriranje postojećeg proizvoda.

## 6. Važni CSV rubni slučajevi

CSV je protokol razmene, ne potpuna šema podataka. Pre uvoza proveri da li delimiter zaista jeste zarez, kako su quoted vrednosti escapovane, da li fajl koristi UTF-8, da li su svi redovi istog broja kolona i da li zaglavlje odgovara dogovorenom redosledu. Ne deli CSV redove ručno funkcijom `split(",")`, jer zarez može legitimno da se pojavi unutar quoted polja.

Prazno polje, SQL `NULL`, broj nula i tekst `"NULL"` mogu imati različito značenje. Dokumentuj pravilo za svaku nullable kolonu i, ako je potrebno, definiši eksplicitnu `NULL` vrednost kroz `COPY` opciju. Nemoj zameniti neispravan broj ili JSON podrazumevanom vrednošću samo da bi batch prošao; sačuvaj red, prijavi grešku i dogovori korekciju na izvoru.

`HEADER MATCH` je korisna zaštita od slučajne promene naziva ili redosleda kolona, ali nije validacija poslovne vrednosti. `pg_input_is_valid` proverava parsiranje tipa, ali ne proverava da li je cena dozvoljena, SKU jedinstven, kategorija aktivna ili dobavljač ispravan. Ograničenja baze i zasebne provere integriteta i dalje su potrebne.

Putanje u `\copy` i `\o` su lokalne za `psql` proces i relativne su prema njegovom radnom direktorijumu. Pokreni primere iz korena repozitorijuma, proveri da li izlazna fascikla postoji i ne pokreći izvoz nad postojećim fajlom bez provere: `\copy TO` može da prepiše lokalni fajl. Kursni izlazi se čuvaju u ignorisanoj fascikli `postgresql_for_beginners/playground/exports/`.

## 7. Poređenje sa SQLite pristupom

| Zadatak          | SQLite CLI                                                           | PostgreSQL                                                                                |
| ---------------- | -------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| CSV izvoz        | `.headers on`, `.mode csv`, `.once` ili `.output`                    | SQL `COPY ... TO STDOUT` ili `psql` `\copy (...) TO ...`                                  |
| CSV uvoz         | `.import --csv`; uz postojeću tabelu proveriti preskakanje zaglavlja | `COPY FROM` ili `\copy FROM`; PostgreSQL 19 podržava `HEADER MATCH`                       |
| JSON izvoz       | `.mode json` formatira redove u JSON                                 | `jsonb_agg`/`to_jsonb` formiraju sadržaj, `psql \o` zapisuje tekst                        |
| Tipovi pri uvozu | SQLite afinitet može ostaviti tekst i za numerički sadržaj           | Tipizovana kolona odbija nevažeće vrednosti; `text` staging omogućava odvojenu validaciju |
| Gde se čita fajl | Lokalni SQLite CLI                                                   | `COPY` server ili `\copy` lokalni `psql` klijent                                          |

SQLite `.import` i PostgreSQL `\copy` nisu zamenljive komande. `\copy` nije SQL i ne može se poslati SQLAlchemy-ju ili SQLTools-u kao običan SQL upit; SQL skripta zato koristi `COPY TO STDOUT` za SQL primer, dok se lokalni fajl uvozi kroz poseban `psql` CLI fajl.

## 8. Vežbe i očekivani rezultati

1. Pokreni [SQL skriptu](../sql/12_postgresql_administration_UPDATED/01_import_export_csv_json.sql) na `brightwater_postgresql_practice`, portu `5433`. Pre izvoza proveri `current_database()`, verziju servera i stanje transakcije.
2. Napravi novu lokalnu izlaznu fasciklu i pokreni [CLI izvoz](../playground/cli/09_postgresql_export_csv_and_json.txt). Proveri da CSV ima zaglavlje i 135 porudžbina, a da JSON sadrži šest prodavnica i zadržava SQL `NULL` kao JSON `null`.
3. Pokreni [CLI uvoz](../playground/cli/10_postgresql_import_csv_staging.txt) nad `sql_learning`. Očekuje se pet CSV redova, bez neispravnih integer, numeric ili JSONB vrednosti i bez dupliranog SKU-a; skripta se završava `ROLLBACK`-om.
4. Pokreni [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/01_import_export_csv_json.py). Uporedi izvezene redove sa CLI rezultatima i proveri da SQLAlchemy staging koristi samo privremenu tabelu u `sql_learning`.
5. U probnoj kopiji promeni naziv zaglavlja u CSV-u ili redosled dve kolone, zatim posmatraj kako `HEADER MATCH` odbija nepoklapanje. Ne menjaj verzionisani izvorni CSV; napravi zasebnu lokalnu kopiju i po završetku je ukloni.

Odgovori za proveru: Zašto `\copy` može da čita fajl sa laptopa kada PostgreSQL server ne može? Zašto `HEADER true` nije isto što i `HEADER MATCH`? Kako se razlikuju CSV prazna ćelija, SQL `NULL` i JSON `null`? Zašto uspešno parsiranje `unit_price` kao `numeric` ne dokazuje da je cena poslovno dozvoljena?

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy ne izvršava `psql` meta-komande kao `\copy` i ne zamenjuje `csv`/`json` parser biblioteke. SQLAlchemy 2.0 može da čita redove preko `Session`/`Connection`, a Python moduli `csv` i `json` mogu da ih zapisuju u fajl; to je obrazac read-only Brightwater izvoza u pratećem [Python primeru](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/01_import_export_csv_json.py). Za numeričke PostgreSQL `numeric` kolone u Python-u koristi `Decimal`, ne `float`, a datume i SQL `NULL` serijalizuj sa jasno određenim pravilima.

Isti Python primer otvara zasebnu SQLAlchemy konekciju ka `sql_learning`, proverava bazu, port i read-only stanje pre rada, a CSV redove parsira i validira pre izvršavanja vezanog `INSERT`-a u `TEMP` tabelu sa `JSONB` atributima. Privremena tabela ima `ON COMMIT DROP`, a engine koristi `NullPool` da bi se po završetku zatvorila fizička konekcija; Brightwater sesija ostaje read-only, a u postojeće Brightwater tabele se ne izvršava nijedan upis. Za PostgreSQL `COPY` protokol postoje drajver-specifične mogućnosti, ali ih ova osnovna vežba ne koristi: prvo treba razumeti običan CSV parser, vezane parametre, transakciju i granicu između izvora i ciljne baze.
