-- Oblast 10, lekcija 01: PostgreSQL tipovi, SQLite afinitet i STRICT tabele
-- Teorija: ../../10_building_and_changing_data_UPDATED/01_postgresql_data_types_type_affinity_and_strict_tables.md
-- Read-only provere za brightwater_postgresql_practice na portu 5433.
-- Ne kreira tabele i ne menja Brightwater podatke ili šemu.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl preko psql \i.

-- @block Potvrdi bazu, port i verziju servera
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Tipovi SQL literala, eksplicitnih cast-ova i NULL vrednosti
SELECT
    pg_typeof(42) AS integer_literal,
    pg_typeof(4.2) AS decimal_literal,
    pg_typeof(4.2::real) AS approximate_real,
    pg_typeof('42') AS untyped_string_literal,
    pg_typeof('42'::text) AS text_value,
    pg_typeof('42'::integer) AS explicitly_converted_integer,
    pg_typeof(NULL) AS untyped_null,
    pg_typeof(NULL::integer) AS typed_null;
-- Očekivano: integer, numeric, real, unknown, text, integer, unknown, integer.

-- @block Numeric skala i tačna naspram približne aritmetike
SELECT
    123.456::numeric(5, 2) AS numeric_rounded_to_scale,
    0.1::numeric + 0.2::numeric AS exact_decimal_sum,
    0.1::double precision + 0.2::double precision AS approximate_sum,
    (0.1::double precision + 0.2::double precision)
        = 0.3::double precision AS approximate_equals;
-- Očekivano: 123.46, 0.3, približan zbir i false za poslednje poređenje.

-- @block Deklarisani tipovi važnih Brightwater kolona
SELECT
    table_name,
    column_name,
    data_type,
    udt_name,
    numeric_precision,
    numeric_scale,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      (table_name = 'products'
       AND column_name IN ('unit_price', 'unit_cost', 'discontinued', 'attributes'))
      OR
      (table_name = 'orders'
       AND column_name IN ('order_date', 'shipped_date'))
  )
ORDER BY table_name, ordinal_position;

-- @block Proveri osnovni tip postojećih Brightwater vrednosti
SELECT
    pg_typeof(p.unit_price) AS unit_price_type,
    pg_typeof(p.discontinued) AS discontinued_type,
    pg_typeof(p.attributes) AS attributes_type
FROM public.products AS p
ORDER BY p.product_id
LIMIT 1;

-- Sledeći cast namerno nije aktivan: ne-numerički tekst nije integer.
-- SELECT 'three'::integer;
