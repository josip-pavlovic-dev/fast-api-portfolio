# 03 - JSON u SQLite-u

## Cilj lekcije

Brightwater proizvodi imaju različite tehničke detalje:

- nameštaj može imati boju i dimenzije;
- posuđe može imati materijal i količinu;
- lampe mogu imati tip sijalice;
- tkanine mogu imati boju i veličinu.

Ako se za svaki detalj napravi nova kolona, šema postaje široka i većina vrednosti ostaje `NULL`.

SQLite može čuvati takve raznolike detalje u JSON tekstu.

U ovoj lekciji učiš:

- šta je JSON i kako izgleda;
- kako razlikovati JSON tekst od tekstualne `attributes` kolone;
- kako proveriti validnost pomoću `json_valid()`;
- kako čitati vrednost pomoću `json_extract()`;
- razliku između `->` i `->>`;
- kako `json_type()` razlikuje tekst i broj;
- kako `json_each()` pretvara JSON u redove;
- kako čitati JSON u SQLAlchemy 2.0;
- kako se isti koncept razlikuje od PostgreSQL `JSON/JSONB`.

Prethodna lekcija: [02 - Window funkcije 2: kumulativni ukupci, pokretni proseci, `LAG` i `LEAD`](./02_window_functions_2_running_totals_moving_averages.md).

Sledeća lekcija: `04 - Full-text search sa FTS5`.

Materijal je napravljen prema [transkriptu](../transcripts/11_modern_SQLite_UPDATED/03_JSON_in_SQLite_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/4%20Modern%20SQLite/33_json.sql).

---

## 1. Šta je JSON

JSON znači JavaScript Object Notation.

Često se koristi u API-jevima i konfiguracijama. SQLite ga čuva u tekstualnoj koloni.

Primer proizvoda:

```json
{
  "material": "cast iron",
  "size_in": 10
}
```

Osnovna pravila:

- objekat počinje sa `{` i završava sa `}`;
- detalji su parovi `ključ: vrednost`;
- ključ je u dvostrukim navodnicima;
- tekstualna vrednost je u dvostrukim navodnicima;
- broj nema dvostruke navodnike;
- parovi se razdvajaju zarezom;
- nizovi koriste uglaste zagrade `[ ... ]`;
- `true`, `false` i `null` imaju posebne JSON vrednosti.

Pored objekta može se čuvati i niz:

```json
["red", "blue", "green"]
```

U Brightwater `products.attributes` čuva objekt sa različitim ključevima.

Primeri iz baze:

```json
{"material": "cast iron", "size_in": 10}
{"material": "aluminium", "size_in": 12}
{"material": "copper", "size_in": 11}
{"material": "steel", "capacity_qt": 2}
{"material": "steel", "pieces": 3}
```

Ne moraju svi proizvodi imati isti skup ključeva.

To je glavni razlog za JSON:

```text
jedna tabela
    -> različiti detalji po tipu proizvoda
    -> JSON čuva labelirane detalje
```

---

## 2. JSON nije obavezno posebna klasa skladištenja

Brightwater atribut kolona je u šemi mapiran kao `TEXT`.

To može značiti:

```sql
typeof(attributes) -> text
```

Za JSON se ne pretpostavlja posebna SQLite storage klasa.

JSON dokument je tekst koji SQLite JSON1 funkcije interpretiraju.

Ako je tekst nevažeći, funkcije mogu vratiti grešku ili specifične rezultate zavisno od upita.

Prvo proveri validnost:

```sql
SELECT
    json_valid(attributes) AS valid_json
FROM products
LIMIT 10;
```

U radnoj kopiji prva deset proizvoda vraća:

```text
1
1
1
1
1
1
1
1
1
1
```

`1` znači da je atribut validan JSON.

`0` znači da tekst nije validan JSON.

`json_valid(NULL)` vraća `NULL`, ne `0`.

---

### 2.1 JSON tekst i SQL string

Ne zamenjuj JSON sa Python rečnikom u SQL-u.

SQLite JSON tekst mora biti validan:

```json
{ "material": "copper" }
```

U SQL literalu se koristi jednostruki navodnik:

```sql
'{"material": "copper"}'
```

SQL `json_extract(...)` čita taj tekst.

Python program može proslediti JSON string kao vezani parametar.

Ne sastavlja SQL f-stringom sa korisničkim JSON tekstom.

---

## 3. `json_extract()`

Osnovni primer:

```sql
SELECT
    product_name,
    json_extract(
        attributes,
        '$.material'
    ) AS material
FROM products
LIMIT 10;
```

`json_extract` ima dva najvažnija argumenta:

1. JSON dokument;
2. JSON path.

`$` označava vrh objekta.

`$.material` znači ključ `material` na vrhu objekta.

Ako JSON ima:

```json
{ "material": "copper" }
```

onda `json_extract(attributes, '$.material')` vraća:

```text
copper
```

Ako JSON nema taj ključ:

```text
NULL
```

Nije isto što i prazan tekst.

---

### 3.1 Ugnježdeni path

Za JSON:

```json
{
  "dimensions": {
    "width": 30,
    "height": 12
  }
}
```

path može biti:

```sql
json_extract(attributes, '$.dimensions.width')
```

SQL ne koristi Python tačkasti pristup. Path je tekstualni argument funkcije.

Ako se JSON polje naziva neobičnim imenom:

```json
{ "size in": 10 }
```

može se koristiti oblik kao:

```sql
json_extract(attributes, '$."size in"')
```

Ne treba pretpostaviti da svaki JSON način upita radi isti način citiranja niza ili objekta.

---

## 4. Strelice `->` i `->>`

SQLite ima dve skraćene strelice.

### Jednostruka strelica `->`

```sql
attributes -> '$.material'
```

vraća JSON tip/format koji može biti čitljiv kao JSON.

Za text vrednost jednostruki operator može vratiti:

```text
"copper"
```

sa dvostrukim navodnicima kao deo JSON prikaza.

Nije isti kao broj ili plain text za poređenje.

---

### Dvostruka strelica `->>`

```sql
attributes ->> '$.material'
```

vraća SQL vrednost bez JSON navodnika.

Za isti JSON, `->>` vraća:

```text
copper
```

Zato se za:

- `WHERE`;
- poređenje;
- `GROUP BY`;
- `JOIN`;
- prikaz tekstualne vrednosti;

obično koristi `->>`.

Primer:

```sql
SELECT product_name
FROM products
WHERE attributes ->> '$.material' = 'copper';
```

Radna kopija vraća tri proizvoda sa bakarom u koloni `product_name`.

Pogrešan primer:

```sql
WHERE attributes -> '$.color' = 'sand'
```

može vratiti nula redova jer `->` može vratiti JSON tekst sa navodnicima, koji se ne poklapa sa plain textom `sand`.

Ispravan primer:

```sql
WHERE attributes ->> '$.color' = 'sand'
```

vratio je tri proizvoda u trenutnoj radnoj kopiji u koloni `product_name`.

---

### 4.1 Poređenje strelica

| Operacija        | Rezultat                                  | Kada                                    |
| ---------------- | ----------------------------------------- | --------------------------------------- |
| `->`             | JSON fragment ili vrednost u JSON formatu | ako treba sačuvati JSON oblik           |
| `->>`            | plain SQL vrednost                        | poređenje, prikaz, GROUP BY             |
| `json_extract()` | vrednost izrađena iz JSON dokumenta       | čitljiv, standardiziran, ekplicitan API |

Sve tri imaju sličan cilj.

`json_extract` je najjasniji u teoriji i najlakše ga je čitati u kompleksnom upitu.

`->>` je kraći i praktičan za upite.

`->` treba koristiti samo kada SQL konverzija u JSON rezultat odgovara zadatku.

---

## 5. Tipovi i `json_type`

JSON ima:

```text
object
array
string
integer
real
true
false
null
```

SQLite funkcija `json_type` može proveriti tip vrednosti na JSON path-u:

```sql
SELECT
    json_type(
        '{"material":"copper","size_in":11}',
        '$.material'
    ) AS material_type,
    json_type(
        '{"material":"copper","size_in":11}',
        '$.size_in'
    ) AS size_type;
```

Očekivan rezultat:

```text
text
integer
```

Na radnoj kopiji:

```sql
SELECT
    json_extract(attributes, '$.material') AS material,
    json_type(attributes, '$.material') AS material_type,
    json_extract(attributes, '$.size_in') AS size,
    json_type(attributes, '$.size_in') AS size_type
FROM products
LIMIT 10;
```

`json_type` može vratiti `NULL` ako putanja ne postoji.

Ne treba pomešati SQLite storage klasu proizvoda sa JSON tipom.

Na primer:

```text
attributes kolona može biti TEXT
    -> JSON dokument
    -> $.size_in je JSON integer
```

SQLAlchemy može čuvati JSON kao string ili koristiti `JSON` tip.

Razlika je u modelovanju i serializeru.

---

## 6. `json_each`

`json_each` pretvara svaki JSON ključ i vrednost u red.

Za dva proizvoda:

```sql
SELECT
    p.product_name,
    j.key,
    j.value,
    j.type
FROM products AS p,
     json_each(p.attributes) AS j
WHERE p.product_id <= 4;
```

Prva dva detalja po proizvodu mogu dati:

```text
Cast Iron Skillet 10in | material | cast iron | text
Cast Iron Skillet 10in | size_in | 10 | integer
Nonstick Frying Pan 12in | material | aluminium | text
Nonstick Frying Pan 12in | size_in | 12 | integer
```

`j.key` je ime JSON ključa.

`j.value` je vrednost.

`j.type` je JSON tip.

`j.id`, `j.parent`, `j.fullkey` i `j.atom` takođe mogu biti korisni u složenim JSON strukturama.

Za osnovnu lekciju najvažnije su `key`, `value`, `type`.

---

### 6.1 JSON niz i `json_each`

Za JSON niz:

```sql
SELECT *
FROM json_each('["red","blue","green"]');
```

`key` je indeks niza.

`value` je pojedinačni element.

`type` može biti `text`.

Za JSON objekat:

```sql
SELECT *
FROM json_each('{"material":"copper","size_in":11}');
```

`key` je ime svojstva.

`value` je sadržaj.

`type` može biti `text` ili `integer`.

---

## 7. Brojanje materijala

Kupci žele da znaju koliko proizvoda ima svaki materijal:

```sql
SELECT
    j.value AS material,
    COUNT(*) AS products
FROM products AS p,
     json_each(p.attributes) AS j
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC, material;
```

Provera radne kopije daje:

| material | products |
| -------- | -------: |
| steel    |        5 |
| teak     |        4 |
| copper   |        3 |
| seagrass |        2 |
| walnut   |        2 |

`json_each` razdvaja jedan JSON objekat u redove.

`WHERE j.key = 'material'` bira samo ključ materijala.

`GROUP BY j.value` broj redova po vrednosti.

`COUNT(*)` ne broji JSON ključ. Broji redove koji su nastali iz `json_each`.

---

## 8. Kupci sa oznakom boje

Kolona `attributes` može imati `color`.

Za broj proizvoda sa boja:

```sql
SELECT COUNT(*)
FROM products
WHERE attributes ->> '$.color' IS NOT NULL;
```

Radna kopija vraća 25 proizvoda.

Za boju sand:

```sql
SELECT product_name
FROM products
WHERE attributes ->> '$.color' = 'sand';
```

Tri proizvoda imaju boju sand u radnoj kopiji.

Za pogrešan single arrow upit:

```sql
WHERE attributes -> '$.color' = 'sand'
```

SQLite može imati JSON znakovni rezultat s navodnicima, pa ne odgovara plain textu `sand`.

Ne pretpostavljaj da je to automatski isti string.

---

## 9. `json_valid`

`json_valid()` vraća:

- `1` validan JSON;
- `0` nevažeći JSON;
- `NULL` za `NULL` ulaz.

Primer:

```sql
SELECT
    product_id,
    json_valid(attributes) AS valid
FROM products;
```

Za sve radne Brightwater redove treba da su validni JSON.

Ako validnost nije garantovana:

```sql
SELECT
    product_id,
    attributes
FROM products
WHERE json_valid(attributes) = 0;
```

Pre pisanog `json_extract` upita na nevalidnim podacima možeš dobiti grešku ili neočekivane vrednosti zavisno od funkcije i SQLite verzije.

Način za čuvanje validnosti je:

- API validacija;
- JSON test pre upisa;
- constraint u aplikaciji;
- `CHECK (json_valid(attributes))` u novim tabelama ako je potrebno.

SQLite `CHECK` može pozvati JSON funkciju:

```sql
CREATE TEMP TABLE json_sample (
    attributes TEXT
        CHECK (attributes IS NULL OR json_valid(attributes))
);
```

To sprečava nevažeći JSON u toj tabeli.

---

## 10. Uslovne JSON funkcije i JSON5

SQLite JSON funkcije u ovoj lekciji rade sa standardnim JSON dokumentom.

Ne treba pretpostaviti:

- JavaScript komentar;
- trailing comma;
- pojedinačne navodnike;
- necitirani JSON ključeve.

JSON5 i JavaScript objekti nisu isti kao standardni JSON.

Za SQLite API, koristimo validan JSON sa dvostrukim navodnicima i zarezima.

---

## 11. SQLAlchemy 2.0

SQLAlchemy može čuvati JSON na dva načina:

1. kao tekstualnu kolonu i ručno pozvati SQLite JSON funkcije;
2. kao SQLAlchemy `JSON` tip koji koristi JSON seriјаizaciju i interpretaciju.

Brightwater model trenutno koristi `Mapped[str | None]` sa `Text` za `attributes`:

```python
attributes: Mapped[str | None] = mapped_column(Text)
```

To znači da ORM atribut dobija JSON kao string.

SQLAlchemy ne pretvara string u rečnik automatski, jer nije definisan SQLAlchemy `JSON` tip.

Za čitanje JSON-a u radnoj kopiji SQLAlchemy Core može koristiti `text()` i bind parametre:

```python
from sqlalchemy import text

statement = text(
    """
    SELECT
        product_name,
        attributes ->> :material_path AS material
    FROM products
    WHERE attributes ->> :material_path = :material
    """
)

with SessionLocal() as session:
    rows = session.execute(
        statement,
        {
            "material_path": "$.material",
            "material": "copper",
        },
    ).all()
```

Bind parametar ne može lako zameniti sve JSON sintakse. Ovde je to samo primer na vrednostima.

`attributes ->> :material_path` koristi dvostruku strelicu i vraća plain text.

---

### 11.1 `json_extract` u SQLAlchemy

```python
statement = text(
    """
    SELECT
        product_name,
        json_extract(attributes, :material_path) AS material
    FROM products
    """
)

with SessionLocal() as session:
    for row in session.execute(
        statement,
        {"material_path": "$.material"},
    ):
        print(row)
```

`json_extract` je SQLite-specifična funkcija.

Ne može se koristiti isto u PostgreSQL bez izmene Dijalektni sintakse i JSON operatora.

---

### 11.2 `json_each` u SQLAlchemy

```python
statement = text(
    """
    SELECT
        p.product_name,
        j.key,
        j.value,
        j.type
    FROM products AS p,
         json_each(p.attributes) AS j
    WHERE p.product_id <= :limit
    """
)

with SessionLocal() as session:
    for row in session.execute(
        statement,
        {"limit": 4},
    ):
        print(tuple(row))
```

`json_each` se iz SQLAlchemy-a poziva kao normalna SQLite tabela virtualnog tipa.

---

### 11.3 SQLAlchemy `JSON` tip

Na novoj tabeli može se koristiti:

```python
from sqlalchemy import JSON

attributes: Mapped[dict[str, object] | None] = mapped_column(JSON)
```

Tada SQLAlchemy i dialekt mogu:

- serijalizovati Python rečnik u JSON tekst;
- deserializovati JSON u rečnik pri čitanju;
- koristiti `JSON` tip u definiciji;
- imati `NULL` i default pravila.

U postojećoj Brightwater radnoj bazi ne treba menjati postojeću `Text` kolonu u `JSON` model samo zato što tekst izgleda kao JSON.

Mora se proveriti:

- stvarna šema;
- podaci;
- dijalekt;
- migracija;
- serializer.

Postojeća radna kopija ostaje read-only.

---

## 12. PostgreSQL razlike

SQLite i PostgreSQL imaju uopšteni cilj — čuvaju i čitaju JSON.

Ali model je drugačiji.

| Pojem             | SQLite                                     | PostgreSQL                                                   |
| ----------------- | ------------------------------------------ | ------------------------------------------------------------ |
| Čuvanje           | tekst; često TEXT ili validacija           | `JSON` i `JSONB` tip                                         |
| Validacija        | `json_valid()` i JSON CHECK                | server proverava JSON tip                                    |
| Čitanje           | `json_extract`, `->`, `->>`, `json_each`   | `->`, `->>`, `jsonb_extract_path`, `json_each`, `jsonb_each` |
| Tekst/dobijanje   | `->>` vraća plain SQL vrednost             | operatori imaju JSON/JSONB semantiku                         |
| Indeksiranje      | mali upiti i JSON funkcije u INDEX/EXPLAIN | GIN indeksi za JSONB                                         |
| JSONB             | nema isti PostgreSQL binary JSON tip       | binarni, indeksabilan tip                                    |
| Množenje ključeva | json_each generiše redove                  | `jsonb_each` i `json_each` generišu redove                   |

PostgreSQL primer:

```sql
SELECT
    product_name,
    attributes ->> 'material' AS material
FROM products
WHERE attributes ->> 'material' = 'copper';
```

Iako sintaksa izgleda slična SQLite strelici, tip `attributes` i operatori moraju biti PostgreSQL `JSON` ili `JSONB`.

PostgreSQL `JSONB` čuva binarnu reprezentaciju i često omogućava indeksiranje i efikasnije upite.

SQLite tekstualni pristup čuva JSON kao tekst i koristi JSON1 funkcije.

---

## 13. Vežbe

Sve vežbe pokreni nad Brightwater radnom kopijom u read-only režimu.

---

### 13.1 json_valid i json_extract

```sql
SELECT
    product_id,
    product_name,
    json_valid(attributes) AS valid_json,
    json_extract(attributes, '$.material') AS material
FROM products
LIMIT 10;
```

Proveri da li su atributi validan JSON.

---

### 13.2 Kupci bakarnog materijala

```sql
SELECT product_name
FROM products
WHERE attributes ->> '$.material' = 'copper';
```

Očekivani broj je 3.

---

### 13.3 Deliberate mistake

Prvo probaj:

```sql
WHERE attributes -> '$.color' = 'sand'
```

Očekivan je mali broj ili nula, zavisno od JSON prikaza strelice.

Zatim ispravi:

```sql
WHERE attributes ->> '$.color' = 'sand'
```

Očekivana vrednost je tri proizvoda u trenutnoj radnoj kopiji.

---

### 13.4 json_each po materijalu

```sql
SELECT
    j.value AS material,
    COUNT(*) AS products
FROM products AS p,
     json_each(p.attributes) AS j
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC, material;
```

Ovaj upit mora vratiti:

- steel: 5;
- teak: 4;
- copper: 3;
- seagrass i walnut po 2;
- ostali materijali po 1.

---

### 13.5 JSON tipovi

```sql
SELECT
    json_extract(attributes, '$.material') AS material,
    json_type(attributes, '$.material') AS material_type,
    json_extract(attributes, '$.size_in') AS size_in,
    json_type(attributes, '$.size_in') AS size_type
FROM products
LIMIT 10;
```

Proveri:

- tekstualni JSON tip za material;
- broj za size_in.

---

### 13.6 SQLAlchemy vežba

Izvršivi zadatak mora:

1. otvarati Brightwater engine u read-only režimu;
2. koristiti `text()` i bind parametre za material;
3. koristiti `json_extract` ili `->>`;
4. pokrenuti `json_each` i grupisati materijale;
5. ispisati color sand proizvode;
6. objasniti razliku `->` i `->>`;
7. ne menjati radnu kopiju.

Rešenja:

- [SQL vežba za lekciju 11/03](../playground/sql/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.sql)
- [SQLAlchemy vežba za lekciju 11/03](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.py)

---

## 14. Samoprovjera

Odgovori bez gledanja rešenja:

1. Šta je JSON i kako izgleda?
2. Zašto Brightwater čuva različite atribute u jednoj koloni?
3. Kako `json_valid` proverava validnost?
4. Šta vraća `json_extract`?
5. Kada koristiš `->>`, a kada `->`?
6. Zašto `WHERE attributes -> '$.color' = 'sand'` može dati 0?
7. Šta vraća `json_each`?
8. Kako se grupeju materijali preko JSON ključa?
9. Kako SQLAlchemy čuva i čita JSON polje?
10. Koja je razlika između SQLite JSON teksta i PostgreSQL `JSON/JSONB`?

---
