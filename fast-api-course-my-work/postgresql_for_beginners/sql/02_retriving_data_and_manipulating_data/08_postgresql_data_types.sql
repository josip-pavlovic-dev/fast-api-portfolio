-- @block Vežba 1: Tipovi iznosa i datuma
-- Lekcija: ../../02_retriving_data_and_manipulating_data/08_postgresql_data_types.md
SELECT
    invoice_id,
    total,
    pg_typeof(total) AS tip_izraza_iznosa,
    invoice_date,
    pg_typeof(invoice_date) AS tip_izraza_datuma
FROM invoices
ORDER BY invoice_id
LIMIT 5;

-- @block Vežba 2: Preciznost i skala kolone invoices.total
SELECT column_name, data_type, numeric_precision, numeric_scale
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'invoices'
  AND column_name = 'total';

-- @block Vežba 3: Celobrojno i decimalno deljenje
SELECT
    5 / 2 AS celobrojni_rezultat,
    CAST(5 AS numeric) / 2 AS numeric_rezultat;
