# 04 - Full-text search sa FTS5

## Cilj lekcije

Veb tim želi pretragu proizvoda po nazivu.

Ako kupac unese `copper` ili `teak`, relevantni proizvodi treba da se pojave prvi.

SQL `LIKE '%copper%'` skenira tekstualne vrednosti i ne koristi isti indeksni model kao pretraga reči.

FTS5 je full-text search engine unutar SQLite-a.

U ovoj lekciji učiš:

- razliku između `LIKE` i FTS5 `MATCH`;
- virtualnu tabelu FTS5;
- external-content indeks;
- `rebuild`;
- booleovske pretrage i fraze;
- prefiks `*`;
- `rank`;
- `highlight()` i `snippet()`;
- INSERT/UPDATE/DELETE sync trigger-e;
- SQLAlchemy pristup FTS5;
- razliku prema PostgreSQL full-text search-u.

Prethodna lekcija: [03 - JSON u SQLite-u](./03_JSON_in_SQLite.md).

Sledeća lekcija: [05 - Indeksi i `EXPLAIN QUERY PLAN`](./05_indexes_and_EXPLAIN_QUERY_PLAN.md).

Materijal je napravljen prema [transkriptu](../transcripts/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5_transcript.txt) i kursnim [FTS5 primerima](../07_course_updates_intro/SQLite_course_lesson_files/fts5_sync_triggers.sql).

---

## 1. Zašto `LIKE` nije isto što i full-text search

Jednostavan upit:

```sql
WHERE product_name LIKE '%copper%'
```

traži podtekst u svakoj vrednosti.

Na 60 proizvoda može izgledati dovoljno brzo.

Na milion proizvoda može skenirati mnogo redova i čitati veliki tekst.

`LIKE`:

- ne koristi isti indeks reči;
- ne rangira automatski relevantnost;
- ne razume frazu na isti način;
- ima različito ponašanje zavisno od kolacije i patterna;
- može koristiti indeks samo za određene prefiks obrasce.

`MATCH` u FTS5 pretražuje FTS5 indeks reči i pozicija reči.

---

## 2. Šta je FTS5

FTS5 je **virtualna tabela** koju pokreće SQLite modul.

```sql
CREATE VIRTUAL TABLE product_search
USING fts5(
    product_name,
    content='products',
    content_rowid='product_id'
);
```

Sastavni delovi:

| Deo                          | Značenje                                    |
| ---------------------------- | ------------------------------------------- |
| `CREATE VIRTUAL TABLE`       | kreira tabelu koju upravlja modul           |
| `USING fts5`                 | koristi FTS5 module                         |
| `product_name`               | indeksirana kolona                          |
| `content='products'`         | tekst se čita iz postojeće tabele           |
| `content_rowid='product_id'` | linkuje FTS red na primarni rowid proizvoda |

Virtualna tabela ne znači da je sama `products` tabela promenjena u FTS5.

To znači da FTS5 indeks čuva poseban reprezentativni upit i mapu reči.

---

### 2.1 External-content tabela

U primeru:

```text
products = glavni sadržaj
product_search = FTS5 indeks
```

Glavni sadržaj ostaje u `products`.

`product_search` čuva indeks.

Ovaj model se zove external-content FTS5.

---

### 2.2 FTS5 podrška

Proveri verziju i modul:

```sql
SELECT sqlite_version();
SELECT sqlite_compileoption_used('ENABLE_FTS5');
```

Ako je rezultat `1`, FTS5 je uključen u trenutno kompajlirani SQLite.

Ako je `0`, ta verzija nije imala FTS5 ili je nije aktivirala.

Python SQLite i SQLite CLI mogu imati različite kompajlirane module.

---

## 3. Rebuild indeksa

Posle kreiranja external-content FTS5 tabele:

```sql
INSERT INTO product_search(product_search)
VALUES ('rebuild');
```

Rebuild:

- čita sve trenutne redove iz `products`;
- dodaje reči u indeks;
- uklanja stari FTS5 sadržaj;
- postavlja indeks u sklad sa baznom tabelom.

Rebuild je koristan posle početnog seta podataka.

Nakon dnevnog INSERT/UPDATE/DELETE u aplikaciji, triggeri održavaju indeks.

Ako nema trigera, novi ili izmenjeni proizvodi mogu ostati van indeksa.

---

### 3.1 Rebuild nije zamena za triggere

Rebuild je pun indeksni posao.

Triggere se koriste u transakciji:

```text
INSERT -> dodaj u FTS
UPDATE -> izbriši stari i dodaj novi
DELETE -> izbriši iz FTS
```

Rebuild je ručna ili admin operacija za usklađivanje.

---

## 4. `MATCH`

FTS5 koristi `MATCH`, ne `LIKE`.

---

### 4.1 OR

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copper OR teak'
ORDER BY rank;
```

Proizvod se može uključiti ako sadrži `copper` ili `teak`.

Ovaj upit je primer da se nekoliko reči može tražiti u jednoj MATCH klauzuli.

---

### 4.2 Implicitni AND

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copper pan';
```

Po FTS5 sintaksi reči mogu biti implicitno povezane i dovesti do opsežne pretrage.

Koristi eksplicitne testove za konkretan query.

---

### 4.3 fraza

Tačna fraza:

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH '"Dinner Set"';
```

Fraza traži reči u istom redosledu i blizini.

Rezultati mogu pronaći:

```text
Stoneware Dinner Set
```

i slične nazive.

Nepretpostaviti da svaka reč u frazi mora imati istu kolaciju kao LIKE.

---

### 4.4 Prefiks

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'source*';
```

Zvezdica na kraju znači prefiks.

Prefiks može naći:

```text
sauce
saucepans
```

ako su termini indeksirani i počinju istim prefiksom.

---

## 5. `ORDER BY rank`

Rezultate možeš sortirati:

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copper OR teak'
ORDER BY rank;
```

`rank` je FTS5 specifična relevantnost.

Ne pokušava se isti numerički rank u svim upitima.

Ako rank nije dovoljno pregledan:

```sql
ORDER BY product_name
```

može dati stabilniji alfabetični red, ali ne po relevantnosti.

Najbolji obrazac za korisničku pretragu:

```text
FTS5 MATCH
    -> rank
    -> podređeni stabilan poredak
    -> LIMIT
```

---

## 6. `highlight` i `snippet`

`highlight()` ističe match reči:

```sql
SELECT
    highlight(product_search, 0, '[', ']') AS highlighted
FROM product_search
WHERE product_search MATCH 'copper';
```

Broj `0` označava prvu FTS kolonu.

Marker `[` i `]` mogu biti:

```text
<mark>copper</mark>
```

ili drugi HTML.

Ako se prikazuje u HTML-u, escape/markup mora biti sigurnosti validan.

`snippet()` vraća kratki isječak:

```sql
SELECT
    snippet(product_search, 0, '[', ']', '...', 12) AS snippet
FROM product_search
WHERE product_search MATCH 'copper';
```

Argumenti su zavisni od FTS5 API-ja:

- tabela;
- column index;
- start marker;
- end marker;
- ellipsis;
- broj tokena.

Nije obavezno koristiti oba u svakoj lekciji.

---

## 7. Razlika nad `LIKE`

| Pojam      | `LIKE`                        | FTS5                       |
| ---------- | ----------------------------- | -------------------------- |
| Indeks     | zavisi od patterna i kolacije | FTS word indeks            |
| Rang       | nema                          | postoji `rank`             |
| Fraza      | ručni pattern                 | navodnici                  |
| Prefiks    | `%`                           | `sauce*`                   |
| Više reči  | složen pattern                | booleovska sintaksa        |
| Održavanje | nema indeksa za reči          | indeks plus rebuild/triger |

`LIKE` i dalje koristi:

- jednostavne substring pretrage;
- mali skup redova;
- specifičan pattern;
- bez potrebe za rangiranjem.

FTS5 koristi:

- veliki skup tekstova;
- pretragu reči i fraza;
- rangiranje;
- više korisničkih termina.

---

## 8. External-content i sync

External-content virtualna tabela:

```sql
CREATE VIRTUAL TABLE product_search
USING fts5(
    product_name,
    content='products',
    content_rowid='product_id'
);
```

FTS5 indeks može čitati `products.product_name`.

Nakon inserta:

```sql
INSERT INTO product_search(product_search)
VALUES ('rebuild');
```

provera je potrebna da se prvi put indeks popuni.

---

### 8.1 Proveri novi red

Dodaj novi proizvod u products:

```sql
INSERT INTO products (
    sku,
    product_name,
    category_id,
    unit_price,
    unit_cost
)
VALUES (
    'TEST-001',
    'Copper Kettle',
    13,
    64.99,
    29.10
);
```

Pre rebuild-a novi red možda nije u FTS indexu.

Posle rebuild-a:

```sql
INSERT INTO product_search(product_search)
VALUES ('rebuild');
```

pretraga `kettle` vraća novi proizvod.

---

### 8.2 INSERT trigger

```sql
CREATE TRIGGER products_ai
AFTER INSERT ON products
BEGIN
    INSERT INTO product_search(rowid, product_name)
    VALUES (new.product_id, new.product_name);
END;
```

Trigger:

- čita `NEW.product_id`;
- čita `NEW.product_name`;
- dodaje novi red u FTS indeks.

---

### 8.3 DELETE trigger

```sql
CREATE TRIGGER products_ad
AFTER DELETE ON products
BEGIN
    INSERT INTO product_search(
        product_search,
        rowid,
        product_name
    )
    VALUES (
        'delete',
        old.product_id,
        old.product_name
    );
END;
```

Specijalni `'delete'` komanda uklanja stari FTS red.

---

### 8.4 UPDATE trigger

```sql
CREATE TRIGGER products_au
AFTER UPDATE OF product_name ON products
BEGIN
    INSERT INTO product_search(
        product_search,
        rowid,
        product_name
    )
    VALUES (
        'delete',
        old.product_id,
        old.product_name
    );

    INSERT INTO product_search(rowid, product_name)
    VALUES (
        new.product_id,
        new.product_name
    );
END;
```

Prva INSERT komanda briše stari indeksni red.

Druga INSERT komanda dodaje novi indeksni red.

---

## 9. Rukovanje sa `rank`

FTS5 sortiranje:

```sql
ORDER BY rank
```

ne treba shvatiti kao SQL `RANK()`.

`rank` je FTS5 evaluacija relevantnosti.

Postoje termini koji mogu imati isti ili različiti broj pozicija.

Za stabilan sekundarni poredak:

```sql
ORDER BY rank, product_name
```

može biti čitljiviji, ali rank i dalje ostaje prvi kriterij.

Ne garantuj uniformnu numeričku skalu rank-a.

Koristi ga za sortiranje rezultata, ne kao poslovni procenat.

---

## 10. SQLAlchemy 2.0

---

SQLAlchemy može otvoriti FTS5 kroz `text()` i parametre.

### 10.1 Kreiranje FTS5 tablice

```python
from sqlalchemy import text

with engine.begin() as connection:
    connection.exec_driver_sql(
        """
        CREATE VIRTUAL TABLE product_search
        USING fts5(
            product_name,
            content='products',
            content_rowid='product_id'
        )
        """
    )
    connection.exec_driver_sql(
        """
        INSERT INTO product_search(product_search)
        VALUES ('rebuild')
        """
    )
```

Nema potrebe da se FTS5 virtualna tabela mapira u svaki ORM model.

Za pretragu može se koristiti SQLAlchemy text upit.

---

### 10.2 MATCH upit sa vezanim parametrom

```python
statement = text(
    """
    SELECT product_name
    FROM product_search
    WHERE product_search MATCH :query
    ORDER BY rank
    """
)

with SessionLocal() as session:
    rows = session.execute(
        statement,
        {"query": "copper OR teak"},
    ).all()
```

`MATCH :query` koristi bind parametar.

Ne sastavlja se korisnički string u SQL.

FTS5 parser i dalje mora validirati upit.

---

### 10.3 Phrase i prefiks

```python
phrase_query = '"Dinner Set"'
prefix_query = 'sauce*'

session.execute(statement, {"query": phrase_query})
session.execute(statement, {"query": prefix_query})
```

SqlAlchemy ne treba da zna frazu i prefiks.

To je deo FTS5 query parsera.

---

### 10.4 Highlight i snippet

```python
statement = text(
    """
    SELECT
        highlight(product_search, 0, '[', ']') AS highlighted,
        snippet(product_search, 0, '[', ']', '...', 12) AS snippet
    FROM product_search
    WHERE product_search MATCH :query
    """
)
```

HTML escape ili druge sigurnosne kontrole moraju biti u aplikaciji ako se marker prikazuje u browseru.

---

### 10.5 Trigeri u SQLAlchemy

Trigger se može kreirati `exec_driver_sql` u memorijskoj/probnoj bazi:

```python
connection.exec_driver_sql(
    """
    CREATE TRIGGER products_ai
    AFTER INSERT ON products
    BEGIN
        INSERT INTO product_search(rowid, product_name)
        VALUES (new.product_id, new.product_name);
    END;
    """
)
```

Potom se:

- dodaju UPDATE i DELETE triggeri;
- testira novi proizvod;
- koristi `rebuild`;
- pokreće `MATCH`.

Ne treba izostaviti trigger sinhronizaciju ako external-content indeks mora automatski da prati baznu tabelu.

---

## 11. PostgreSQL razlike

PostgreSQL ne koristi isti FTS5 modul.

Umesto toga koristi:

- `to_tsvector`;
- `to_tsquery`;
- `plainto_tsquery`;
- `phraseto_tsquery`;
- `@@` operator;
- GIN/GiST indeks;
- `ts_rank`.

Primer:

```sql
SELECT
    product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ to_tsquery('english', 'copper | teak');
```

Sa rangom:

```sql
ORDER BY ts_rank(
    to_tsvector('english', product_name),
    to_tsquery('english', 'copper | teak')
) DESC;
```

PostgreSQL može imati generisanu `tsvector` kolonu i GIN indeks.

To je drugačiji indeksni i rangirani model od SQLite FTS5.

---

## 12. Vežbe

---

Sve vežbe pokreni u memorijskoj bazi ili probnoj kopiji.

### 12.1 Kreiraj FTS5 tabelu

Ako podaci od Brightwater-a postoje u probnoj bazi:

```sql
CREATE VIRTUAL TABLE product_search
USING fts5(
    product_name,
    content='products',
    content_rowid='product_id'
);

INSERT INTO product_search(product_search)
VALUES ('rebuild');
```

Proveri:

```sql
SELECT COUNT(*)
FROM product_search;
```

---

### 12.2 OR pretraga

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copper OR teak'
ORDER BY rank;
```

Očekivani rezultat može imati oko pet proizvoda u radnoj kopiji.

---

### 12.3 Jedna reč i fraza

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'set'
ORDER BY rank;
```

Zatim:

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH '"Dinner Set"'
ORDER BY rank;
```

Uporedi rezultate:

- `set` može pronaći više naziva;
- fraza traži redosled `Dinner Set`.

---

### 12.4 Prefiks

```sql
SELECT product_name
FROM product_search
WHERE product_search MATCH 'sauce*'
ORDER BY rank;
```

Proveri kako prefiks nalazi nazive koji počinju istim prefiksom.

---

### 12.5 Highlight i snippet

```sql
SELECT
    highlight(product_search, 0, '[', ']') AS highlighted,
    snippet(product_search, 0, '[', ']', '...', 12) AS snippet
FROM product_search
WHERE product_search MATCH 'copper';
```

Objasni razliku:

- highlight ističe u celom prikazu;
- snippet vraća kratki odlomak.

---

### 12.6 Sync trigger

U probnoj bazi napravi FTS5 i trigere:

```sql
CREATE TRIGGER products_ai
AFTER INSERT ON products
BEGIN
    INSERT INTO product_search(rowid, product_name)
    VALUES (new.product_id, new.product_name);
END;
```

Dodaj DELETE i UPDATE trigger-e iz kursnog primera.

Zatim dodaj novi proizvod i pretraži ga.

Ne pokreći ovaj upis nad radnom Brightwater kopijom.

---

### 12.7 SQLAlchemy vežba

SQLAlchemy zadatak treba da:

1. napravi FTS5 virtualnu tabelu u memoriji;
2. podesi `rebuild`;
3. izvrši `MATCH` sa vezanim parametrom;
4. isproba frazu i prefiks;
5. ispiše highlight/snippet;
6. testira sync trigger za INSERT;
7. ne menja Brightwater radnu kopiju.

Rešenja:

- [SQL vežba za lekciju 11/04](../playground/sql/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.sql)
- [SQLAlchemy vežba za lekciju 11/04](../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.py)

---

## 13. Samoprovjera

---

Odgovori bez gledanja rešenja:

1. Zašto `LIKE` nije isti kao FTS5?
2. Šta je FTS5 virtualna tabela?
3. Kada se koristi `rebuild`?
4. Šta radi `MATCH 'copper OR teak'`?
5. Kako se traži tačna fraza?
6. Šta znači prefiks `source*`?
7. Kako se rangira rezultat?
8. Zašto external-content FTS5 treba trigere?
9. Koja je razlika između `highlight` i `snippet`?
10. Kako se FTS5 razlikuje od PostgreSQL full-text search-a?
