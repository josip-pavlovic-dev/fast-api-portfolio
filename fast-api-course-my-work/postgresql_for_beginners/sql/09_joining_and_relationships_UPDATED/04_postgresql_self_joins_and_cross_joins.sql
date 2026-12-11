-- Oblast 09, lekcija 04: SELF JOIN i CROSS JOIN
-- Teorija: ../../09_joining_and_relationships_UPDATED/04_postgresql_self_joins_and_cross_joins.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Zaposleni i neposredni rukovodioci — LEFT SELF JOIN
SELECT
    e.employee_id,
    e.first_name AS employee_first_name,
    e.last_name AS employee_last_name,
    e.job_title,
    e.manager_id,
    m.employee_id AS manager_employee_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.manager_id
ORDER BY e.employee_id
LIMIT 15;
-- U proveravanoj kopiji Grace Okafor nema manager_id; LEFT JOIN čuva svih 41 zaposlenog.

-- @block Uporedi zaposlene sa i bez rukovodioca
SELECT COUNT(*) AS all_employees
FROM public.employees;

SELECT COUNT(*) AS employees_with_manager
FROM public.employees AS e
INNER JOIN public.employees AS m
    ON m.employee_id = e.manager_id;
-- U proveravanoj kopiji: 41 ukupno, 40 sa poklapanjem.

-- @block Kategorije i njihovi neposredni roditelji
SELECT
    c.category_id,
    c.category_name,
    c.parent_id,
    p.category_name AS parent_category
FROM public.categories AS c
LEFT JOIN public.categories AS p
    ON p.category_id = c.parent_id
ORDER BY c.category_id;
-- U proveravanoj kopiji: 14 kategorija, uključujući pet vršnih kategorija bez roditelja.

-- @block Vršne kategorije
SELECT
    c.category_id,
    c.category_name
FROM public.categories AS c
WHERE c.parent_id IS NULL
ORDER BY c.category_id;
-- U proveravanoj kopiji: pet kategorija nema roditelja.

-- @block Mreža svih prodavnica i različitih prodajnih kanala
SELECT
    s.store_name,
    c.channel
FROM public.stores AS s
CROSS JOIN (
    SELECT DISTINCT o.channel
    FROM public.orders AS o
) AS c
ORDER BY s.store_name, c.channel;
-- U proveravanoj kopiji: 6 prodavnica x 3 kanala = 18 mogućih parova.

-- @block Izbroj prodavnice, jedinstvene kanale i mrežne kombinacije
SELECT
    (SELECT COUNT(*) FROM public.stores) AS store_rows,
    (SELECT COUNT(DISTINCT o.channel) FROM public.orders AS o) AS distinct_channels,
    (
        SELECT COUNT(*)
        FROM public.stores AS s
        CROSS JOIN (
            SELECT DISTINCT channel
            FROM public.orders
        ) AS c
    ) AS store_channel_combinations;
-- Očekivano: 6 prodavnica, 3 kanala i 18 kombinacija.

-- @block Poređenje sa CROSS JOIN-om svih porudžbina
SELECT
    (SELECT COUNT(*) FROM public.stores) AS store_rows,
    (SELECT COUNT(*) FROM public.orders) AS order_rows,
    (
        SELECT COUNT(*)
        FROM public.stores AS s
        CROSS JOIN public.orders AS o
    ) AS combinations_without_distinct;
-- Očekivano: 6 x 3413 = 20478 redova.

-- @block Porudžbine po kanalu i dostupnost store_id
SELECT
    o.channel,
    COUNT(*) AS orders,
    COUNT(o.store_id) AS orders_with_store,
    COUNT(*) FILTER (WHERE o.store_id IS NULL) AS orders_without_store
FROM public.orders AS o
GROUP BY o.channel
ORDER BY o.channel;
-- Online: 1360 bez store_id; Phone: 170 bez store_id; Store: 1883 sa store_id.

-- @block Mreža prodavnica/kanal uz broj porudžbina, uključujući nule
WITH channels AS (
    SELECT DISTINCT o.channel
    FROM public.orders AS o
),
store_channel_grid AS (
    SELECT
        s.store_id,
        s.store_name,
        c.channel
    FROM public.stores AS s
    CROSS JOIN channels AS c
)
SELECT
    g.store_name,
    g.channel,
    COUNT(o.order_id) AS order_count,
    COUNT(*) AS joined_rows
FROM store_channel_grid AS g
LEFT JOIN public.orders AS o
    ON o.store_id = g.store_id
   AND o.channel = g.channel
GROUP BY g.store_id, g.store_name, g.channel
ORDER BY g.store_name, g.channel;
-- Za Online/Phone po prodavnici: COUNT(o.order_id)=0, ali COUNT(*)=1 zbog sačuvane mrežne kombinacije.
