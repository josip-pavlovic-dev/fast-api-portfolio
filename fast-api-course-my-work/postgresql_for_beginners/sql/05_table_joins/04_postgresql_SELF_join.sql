-- Vežbe za PostgreSQL SELF JOIN.
-- Lekcija: ../../05_table_joins/04_postgresql_SELF_join.md
-- Pokreni nad chinook_postgresql_practice na portu 5433; svi blokovi su read-only.

-- @block Vežba 1: Zaposleni sa neposrednim rukovodiocem
SELECT
    m.employee_id AS manager_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name,
    e.employee_id AS direct_report_id,
    e.first_name AS direct_report_first_name,
    e.last_name AS direct_report_last_name,
    e.title AS direct_report_title
FROM public.employees AS e
INNER JOIN public.employees AS m
    ON m.employee_id = e.reports_to
ORDER BY m.employee_id, e.employee_id;

-- @block Vežba 2: Broj parova, zaposlenih sa rukovodiocem i rukovodilaca
SELECT
    COUNT(*) AS manager_report_pairs,
    COUNT(DISTINCT e.employee_id) AS employees_with_manager,
    COUNT(DISTINCT m.employee_id) AS managers_with_reports
FROM public.employees AS e
INNER JOIN public.employees AS m
    ON m.employee_id = e.reports_to;

-- @block Vežba 3: LEFT JOIN čuva sve zaposlene
SELECT
    e.employee_id,
    e.first_name AS employee_first_name,
    e.last_name AS employee_last_name,
    m.employee_id AS manager_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.reports_to
ORDER BY e.employee_id;

-- @block Vežba 4: Zaposleni bez rukovodioca
SELECT
    e.employee_id,
    e.first_name,
    e.last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.reports_to
WHERE m.employee_id IS NULL
ORDER BY e.employee_id;

-- @block Vežba 5: Broj direktnih izveštaja po zaposlenom u ulozi rukovodioca
SELECT
    m.employee_id AS manager_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name,
    COUNT(e.employee_id) AS direct_report_count
FROM public.employees AS m
LEFT JOIN public.employees AS e
    ON e.reports_to = m.employee_id
GROUP BY m.employee_id, m.first_name, m.last_name
ORDER BY m.employee_id;
