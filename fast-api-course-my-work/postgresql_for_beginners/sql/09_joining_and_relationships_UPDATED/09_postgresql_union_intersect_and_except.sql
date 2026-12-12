-- Oblast 09, lekcija 09: UNION, INTERSECT i EXCEPT u PostgreSQL-u
-- Teorija: ../../../09_joining_and_relationships_UPDATED/09_postgresql_union_intersect_and_except.md
-- Svi primeri su za čitanje; koristi brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni upit preko Run Selected Query ili učitaj datoteku kroz psql.

-- @block Provera baze i verzije servera
SELECT current_database() AS database_name, version() AS server_version;

-- @block Vežba 1: Jedinstveni parovi grad/država (UNION)
SELECT city, state
FROM public.stores
UNION
SELECT city, state
FROM public.customers
ORDER BY state NULLS FIRST, city NULLS FIRST
LIMIT 15;

-- Očekivano: prvih 15 od 21 različitog para grada i države.
-- NULLS FIRST usklađuje početni redosled sa podrazumevanim SQLite sortiranjem.

-- @block Vežba 2: Broj redova koje UNION ALL čuva
SELECT COUNT(*) AS all_location_rows
FROM (
    SELECT city, state FROM public.stores
    UNION ALL
    SELECT city, state FROM public.customers
) AS all_locations;

-- Očekivano: 506 redova (6 prodavnica + 500 kupaca).

-- @block Vežba 3: Zajednički gradovi (INTERSECT)
SELECT city
FROM public.stores
INTERSECT
SELECT city
FROM public.customers
ORDER BY city;

-- Očekivano: Atlanta, Austin, Boston, Chicago, Denver i Portland.

-- @block Vežba 3: Poredi lokacije po gradu i državi
SELECT city, state
FROM public.stores
INTERSECT
SELECT city, state
FROM public.customers
ORDER BY state NULLS FIRST, city NULLS FIRST;

-- Očekivano: šest parova grada i države.

-- @block Vežba 4: Proizvodi koji se ne pojavljuju u stavkama porudžbine (EXCEPT)
SELECT product_id
FROM public.products
EXCEPT
SELECT product_id
FROM public.order_items
ORDER BY product_id;

-- Očekivano: product_id 46 i 56.

-- @block Vežba 5: Jedna lista zaposlenih i kupaca (UNION ALL)
SELECT
    first_name,
    last_name,
    'employee'::text AS person_type
FROM public.employees
UNION ALL
SELECT
    first_name,
    last_name,
    'customer'::text AS person_type
FROM public.customers
ORDER BY last_name NULLS FIRST, first_name NULLS FIRST, person_type NULLS FIRST;

-- Očekivano: 541 red (41 zaposlenih + 500 kupaca).

-- @block Vežba 6: INTERSECT ALL čuva najmanji broj ponavljanja
SELECT value
FROM (VALUES (1), (1), (1), (2)) AS left_set(value)
INTERSECT ALL
SELECT value
FROM (VALUES (1), (1), (3)) AS right_set(value)
ORDER BY value;

-- Očekivano: dva reda sa vrednošću 1 (min(3, 2)).

-- @block Vežba 6: EXCEPT ALL oduzima broj ponavljanja
SELECT value
FROM (VALUES (1), (1), (1), (2)) AS left_set(value)
EXCEPT ALL
SELECT value
FROM (VALUES (1), (1), (3)) AS right_set(value)
ORDER BY value;

-- Očekivano: jedan red sa 1 i jedan red sa 2 (max(m - n, 0)).

-- @block Vežba 7: PostgreSQL prioritet operatora
SELECT 1 AS value
UNION
SELECT 2
INTERSECT
SELECT 2
ORDER BY value;

-- PostgreSQL tumači kao 1 UNION (2 INTERSECT 2) i vraća 1 i 2.
-- SQLite grupiše sleva nadesno i za ovaj izraz vraća samo 2.

-- @block Vežba 8: UNION deduplikuje NULL u istoj koloni
SELECT NULL::text AS value
UNION
SELECT NULL::text;

-- Očekivano: jedan red sa NULL vrednošću.

-- Neispravan primer (namerno ostavljen kao komentar):
-- SELECT city, state FROM public.stores
-- UNION
-- SELECT city FROM public.customers;
-- Leva i desna strana moraju imati isti broj kolona.
