
-- @block Oblast 03, lekcija 01: PostgreSQL constraints
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Ovaj skript koristi samo TEMP TABLE objekte; oni nestaju kada se sesija zatvori.
-- Za ponovno pokretanje otvori novu psql konekciju. Ne pokreći nad Chinook bazom.

-- @block Vežba 1: Napravi privremene tabele sa osnovnim ograničenjima
CREATE TEMP TABLE lesson01_categories (
    category_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name varchar(80) NOT NULL,
    CONSTRAINT uq_lesson01_categories_name UNIQUE (name),
    CONSTRAINT ck_lesson01_categories_name_nonblank
        CHECK (btrim(name) <> '')
);

CREATE TEMP TABLE lesson01_items (
    item_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id bigint NOT NULL,
    name varchar(120) NOT NULL
        CHECK (btrim(name) <> ''),
    price numeric(10, 2) NOT NULL
        CHECK (price >= 0),
    stock integer NOT NULL DEFAULT 0
        CHECK (stock >= 0),
    CONSTRAINT fk_lesson01_items_category
        FOREIGN KEY (category_id)
        REFERENCES lesson01_categories (category_id)
        ON DELETE RESTRICT
);

-- @block Vežba 2: Ubaci validne vrednosti i proveri DEFAULT
INSERT INTO lesson01_categories (name)
VALUES ('Books');

INSERT INTO lesson01_items (category_id, name, price)
SELECT category_id, 'PostgreSQL workbook', 12.50
FROM lesson01_categories
WHERE name = 'Books';

INSERT INTO lesson01_items (category_id, name, price, stock)
SELECT category_id, 'SQL notebook', 4.25, 7
FROM lesson01_categories
WHERE name = 'Books';

SELECT item_id, category_id, name, price, stock
FROM lesson01_items
ORDER BY item_id;

-- PostgreSQL dodeljuje identity vrednosti; skript ne pretpostavlja ID broj.
-- stock prvog artikla je 0 jer je kolona izostavljena iz INSERT liste.
-- price je NUMERIC, pa PostgreSQL odbija tekst koji nije pretvoriv u broj.

-- @block Vežba 3: Proveri definisane primarne i strane ključeve
SELECT
    conname AS constraint_name,
    contype AS constraint_type
FROM pg_constraint
WHERE conrelid IN (
    'lesson01_categories'::regclass,
    'lesson01_items'::regclass
)
ORDER BY conrelid::regclass::text, conname;

-- contype: p = PRIMARY KEY, f = FOREIGN KEY,
-- u = UNIQUE, c = CHECK.

-- @block Vežba 4: Više NULL vrednosti uz podrazumevani UNIQUE
CREATE TEMP TABLE lesson01_nullable_unique (
    optional_code text,
    CONSTRAINT uq_lesson01_nullable_unique_code UNIQUE (optional_code)
);

INSERT INTO lesson01_nullable_unique (optional_code)
VALUES (NULL), (NULL);

SELECT count(*) AS accepted_null_rows
FROM lesson01_nullable_unique;

-- @block Vežba 5: CHECK sa NULL rezultatom
CREATE TEMP TABLE lesson01_check_nulls (
    numeric_value integer,
    CONSTRAINT ck_lesson01_check_nulls_positive
        CHECK (numeric_value > 0)
);

INSERT INTO lesson01_check_nulls (numeric_value)
VALUES (NULL), (1);

SELECT numeric_value, numeric_value > 0 AS check_result
FROM lesson01_check_nulls
ORDER BY numeric_value NULLS FIRST;

-- @block Vežba 6: UNIQUE NULLS NOT DISTINCT u PostgreSQL 15+
CREATE TEMP TABLE lesson01_unique_nulls_not_distinct (
    optional_code text,
    CONSTRAINT uq_lesson01_unique_nulls_not_distinct
        UNIQUE NULLS NOT DISTINCT (optional_code)
);

INSERT INTO lesson01_unique_nulls_not_distinct (optional_code)
VALUES (NULL);

-- @block Ivični slučaj: svaki sledeći INSERT treba odbiti
-- Pokreni samo jednu naredbu po pokušaju, posle uspešnog kreiranja gornjih tabela.
-- Prazan tekst nije NULL; ovde ga odbija CHECK.
-- INSERT INTO lesson01_categories (name) VALUES ('   ');
-- INSERT INTO lesson01_categories (name) VALUES ('Books');
-- INSERT INTO lesson01_items (category_id, name, price)
-- VALUES (999999, 'Unknown category', 1.00);
-- INSERT INTO lesson01_items (category_id, name, price)
-- SELECT category_id, 'Negative price', -1.00
-- FROM lesson01_categories WHERE name = 'Books';
-- INSERT INTO lesson01_items (category_id, name, price, stock)
-- SELECT category_id, 'Negative stock', 1.00, -1
-- FROM lesson01_categories WHERE name = 'Books';
-- INSERT INTO lesson01_items (category_id, name, price, stock)
-- SELECT category_id, 'Null stock', 1.00, NULL
-- FROM lesson01_categories WHERE name = 'Books';
-- INSERT INTO lesson01_unique_nulls_not_distinct (optional_code)
-- VALUES (NULL);
