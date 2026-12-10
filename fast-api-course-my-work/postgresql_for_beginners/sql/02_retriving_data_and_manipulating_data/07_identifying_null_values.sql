-- @block Vežba 1: Redovi bez upisane kompanije
-- Lekcija: ../../02_retriving_data_and_manipulating_data/07_identifying_null_values.md
SELECT customer_id, first_name, last_name
FROM customers
WHERE company IS NULL
ORDER BY customer_id
LIMIT 10;

-- @block Vežba 2: Redovi sa upisanom kompanijom
SELECT customer_id, first_name, last_name, company
FROM customers
WHERE company IS NOT NULL
ORDER BY customer_id
LIMIT 10;

-- @block Vežba 3: COUNT(*) broji redove, COUNT(kolona) samo poznate vrednosti
SELECT
    count(*) AS svi_kupci,
    count(company) AS kupci_sa_upisanom_kompanijom
FROM customers;

-- @block Vežba 4: Obično poređenje i test za NULL nisu isto
SELECT
    NULL = NULL AS obicno_poredjenje,
    NULL IS NULL AS test_nedostajuce_vrednosti;
