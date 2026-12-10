-- @block Vežba 1: BETWEEN uključuje obe granice
-- Lekcija: ../../04_postgresql_operators/01_postgresql_BETWEEN_operator.md
SELECT
    5 BETWEEN 5 AND 10 AS donja_granica_ukljucena,
    10 BETWEEN 5 AND 10 AS gornja_granica_ukljucena,
    11 BETWEEN 5 AND 10 AS izvan_opsega;

-- @block Vežba 2: Opseg iznosa Chinook računa
SELECT invoice_id, billing_country, total
FROM invoices
WHERE total BETWEEN 5.00 AND 10.00
ORDER BY total, invoice_id
LIMIT 10;

-- @block Vežba 3: BETWEEN i BETWEEN SYMMETRIC sa obrnutim granicama
SELECT
    7 BETWEEN 10 AND 5 AS obican_between,
    7 BETWEEN SYMMETRIC 10 AND 5 AS simetricni_between;
