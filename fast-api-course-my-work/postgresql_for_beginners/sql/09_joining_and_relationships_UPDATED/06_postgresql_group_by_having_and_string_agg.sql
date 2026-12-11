-- Oblast 09, lekcija 06: GROUP BY, HAVING i STRING_AGG
-- Teorija: ../../../09_joining_and_relationships_UPDATED/06_postgresql_group_by_having_and_string_agg.md
-- Svi primeri su read-only; koristi brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačnu naredbu preko Run Selected Query ili učitaj fajl kroz psql.

-- @block Provera baze i verzije servera
SELECT current_database() AS database_name, version() AS server_version;

-- @block Vežba 1: Broj porudžbina po kanalu
SELECT
    channel,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY channel
ORDER BY order_count DESC, channel;

-- Očekivano u proveravanoj kopiji: Store 1883, Online 1360, Phone 170.

-- @block Vežba 2: Broj porudžbina po kanalu i statusu
SELECT
    channel,
    status,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY channel, status
ORDER BY channel, status;

-- Grupa je određena parom (channel, status); kombinacije bez redova ne izlaze.

-- @block Vežba 3: Kupci sa najmanje 12 porudžbina
SELECT
    o.customer_id,
    c.first_name,
    c.last_name,
    COUNT(*) AS order_count
FROM public.orders AS o
JOIN public.customers AS c
    ON c.customer_id = o.customer_id
WHERE o.customer_id IS NOT NULL
GROUP BY o.customer_id, c.first_name, c.last_name
HAVING COUNT(*) >= 12
ORDER BY order_count DESC, o.customer_id;

-- Očekivano: 10 kupaca; tri imaju po 14, tri po 13, a četiri po 12 porudžbina.

-- @block Vežba 4: Grupisanje NULL ključa kupca
SELECT
    customer_id,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY customer_id
ORDER BY customer_id NULLS FIRST
LIMIT 5;

-- Očekivano: prva grupa ima customer_id NULL i 472 porudžbine bez kupca.

-- @block Vežba 5: Zaposleni po prodavnici sa uređenim imenima
SELECT
    s.store_id,
    s.store_name,
    COUNT(e.employee_id) AS employee_count,
    STRING_AGG(
        e.first_name,
        ', ' ORDER BY e.last_name, e.first_name, e.employee_id
    ) AS team
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
GROUP BY s.store_id, s.store_name
ORDER BY s.store_id;

-- STRING_AGG-ov ORDER BY sortira imena unutar liste; završni ORDER BY sortira prodavnice.
-- COUNT(e.employee_id) broji stvarne zaposlene, ne NULL-produženi red spoljnog spoja.

-- @block Vežba 6: Broj porudžbina po statusu
SELECT
    status,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY status
ORDER BY order_count DESC, status;

-- Očekivano: Delivered 3097, Cancelled 201, Returned 96,
-- Processing 13 i Shipped 6.

-- @block Vežba 7: Statusi sa više od 100 porudžbina
SELECT
    status,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY status
HAVING COUNT(*) > 100
ORDER BY order_count DESC, status;

-- Očekivano: Delivered 3097 i Cancelled 201. HAVING filtrira grupe, ne ulazne redove.

-- @block Vežba 8: WHERE filtrira redove, HAVING zatim filtrira grupe
SELECT
    channel,
    COUNT(*) AS delivered_order_count
FROM public.orders
WHERE status = 'Delivered'
GROUP BY channel
HAVING COUNT(*) >= 100
ORDER BY delivered_order_count DESC, channel;

-- Očekivano: Store 1726, Online 1219, Phone 152 isporučenih porudžbina.

-- @block Vežba 9: LEFT JOIN bez zaposlenih i razlika između COUNT izraza
WITH sample_stores(store_id, store_name) AS (
    VALUES (1, 'Store A'), (2, 'Store B')
),
sample_employees(employee_id, store_id) AS (
    VALUES (101, 1)
)
SELECT
    s.store_name,
    COUNT(*) AS joined_rows,
    COUNT(e.employee_id) AS employee_count,
    STRING_AGG(e.employee_id::text, ', ' ORDER BY e.employee_id) AS employee_ids
FROM sample_stores AS s
LEFT JOIN sample_employees AS e
    ON e.store_id = s.store_id
GROUP BY s.store_id, s.store_name
ORDER BY s.store_id;

-- Store B ostaje u rezultatu: joined_rows je 1, employee_count je 0, employee_ids je NULL.

-- @block Vežba 10: Agregati nad praznim ulazom
WITH empty_employees(employee_name) AS (
    SELECT NULL::text
    WHERE FALSE
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(employee_name) AS non_null_names,
    STRING_AGG(employee_name, ', ') AS names
FROM empty_employees;

-- Očekivano: input_rows je 0, non_null_names je 0, a names je NULL.
