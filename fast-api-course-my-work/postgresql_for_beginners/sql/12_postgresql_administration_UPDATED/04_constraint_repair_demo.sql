-- Oblast 12, lekcija 04: izolovan NOT VALID / VALIDATE CONSTRAINT demo.
-- Pokreni ceo fajl jednom psql sesijom nad sql_learning na portu 5433.
-- Koriste se samo TEMP tabele; završni ROLLBACK uklanja celu demonstraciju.

BEGIN;

-- @block 1: Privremeni roditeljski i zavisni skup podataka
CREATE TEMP TABLE health_repair_products (
    product_id integer PRIMARY KEY,
    product_name text NOT NULL
);

CREATE TEMP TABLE health_repair_order_items (
    order_item_id integer PRIMARY KEY,
    product_id integer NOT NULL
);

INSERT INTO health_repair_products (product_id, product_name)
VALUES (1, 'Known product one'), (2, 'Known product two');

INSERT INTO health_repair_order_items (order_item_id, product_id)
VALUES (101, 1), (102, 61);

-- Dodavanje NOT VALID preskače postojeći red 102, ali pravilo važi za nove izmene.
ALTER TABLE health_repair_order_items
    ADD CONSTRAINT health_repair_order_items_product_id_fkey
    FOREIGN KEY (product_id)
    REFERENCES health_repair_products (product_id)
    NOT VALID;

-- @block 2: Pronađi postojeći orphan bez pretpostavke o pravoj vrednosti
SELECT
    oi.order_item_id,
    oi.product_id
FROM health_repair_order_items AS oi
LEFT JOIN health_repair_products AS p USING (product_id)
WHERE p.product_id IS NULL
ORDER BY oi.order_item_id;

-- @block 3: Popravi samo poznati testni red, pa validiraj constraint
-- U pravoj bazi zamenu vrednosti mora potvrditi autoritativan poslovni izvor.
UPDATE health_repair_order_items
SET product_id = 2
WHERE order_item_id = 102
  AND product_id = 61;

ALTER TABLE health_repair_order_items
    VALIDATE CONSTRAINT health_repair_order_items_product_id_fkey;

SELECT
    conname AS constraint_name,
    convalidated
FROM pg_constraint
WHERE conrelid = 'health_repair_order_items'::regclass
  AND conname = 'health_repair_order_items_product_id_fkey';

SELECT count(*) AS remaining_orphans
FROM health_repair_order_items AS oi
LEFT JOIN health_repair_products AS p USING (product_id)
WHERE p.product_id IS NULL;

-- @block 4: Namerno ne sačuvaj testni rad ni privremene tabele
ROLLBACK;
