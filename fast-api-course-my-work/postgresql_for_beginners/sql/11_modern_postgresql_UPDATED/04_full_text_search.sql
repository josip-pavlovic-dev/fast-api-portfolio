-- Oblast 11, lekcija 04: Full-text search u PostgreSQL-u
-- Teorija:
--   ../../11_modern_postgresql_UPDATED/04_postgresql_full_text_search.md
-- SQLAlchemy:
--   ../../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/04_full_text_search.py
--
-- Svi primeri su read-only i namenjeni bazi brightwater_postgresql_practice
-- na portu 5433. Pokreni pojedinačni blok kroz Run Selected Query ili učitaj
-- ceo fajl u psql nakon provere baze i porta.
-- Ne postoji zaseban CLI .txt fajl: primeri su običan SQL.

-- @block 1: Jezička obrada dokumenta i različiti query parseri
SELECT
    to_tsvector('english', 'The lamps are running') AS english_vector,
    to_tsvector('simple', 'The lamps are running') AS simple_vector,
    plainto_tsquery('english', 'copper pan') AS all_terms,
    websearch_to_tsquery('english', 'copper OR teak') AS either_term,
    phraseto_tsquery('english', 'dinner set') AS exact_phrase,
    to_tsquery('english', 'copp:*') AS prefix_query;

-- @block 2: OR pretraga, rang i isticanje pogotka
WITH search AS (
    SELECT websearch_to_tsquery('english', 'copper OR teak') AS query
)
SELECT
    p.product_id,
    p.product_name,
    ts_rank(
        to_tsvector('english', p.product_name),
        s.query
    ) AS relevance,
    ts_headline(
        'english',
        p.product_name,
        s.query,
        'StartSel=<mark>, StopSel=</mark>'
    ) AS headline
FROM products AS p
CROSS JOIN search AS s
WHERE to_tsvector('english', p.product_name) @@ s.query
ORDER BY relevance DESC, p.product_name, p.product_id
LIMIT 10;

-- @block 3: Rangiranje kada red odgovara na oba pojma
WITH search AS (
    SELECT websearch_to_tsquery('english', 'copper OR saucepan') AS query
),
documents AS (
    SELECT
        product_id,
        product_name,
        to_tsvector('english', product_name) AS document
    FROM products
)
SELECT
    d.product_id,
    d.product_name,
    ts_rank(d.document, s.query) AS relevance
FROM documents AS d
CROSS JOIN search AS s
WHERE d.document @@ s.query
ORDER BY relevance DESC, d.product_name, d.product_id;

-- @block 4: Plain text query povezuje pojmove sa AND
SELECT product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ plainto_tsquery('english', 'copper pan')
ORDER BY product_name;

-- @block 5: Fraza
SELECT product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ phraseto_tsquery('english', 'dinner set')
ORDER BY product_name;

-- @block 6: Prefiks preko tsquery sintakse
SELECT product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ to_tsquery('english', 'copp:*')
ORDER BY product_name;

-- @block 7: Engleski stemming pronalazi pluralni unos
SELECT product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ plainto_tsquery('english', 'lamps')
ORDER BY product_name;

-- @block 8: Upit koji sadrži samo stop-reči nema lekseme
SELECT
    numnode(plainto_tsquery('english', 'the and')) AS lexeme_count;

-- @block 9: Poređenje sa substring pretragom
SELECT product_name
FROM products
WHERE product_name ILIKE '%copper%'
ORDER BY product_name;
