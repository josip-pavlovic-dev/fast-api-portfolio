-- @block Vežba 1: Izbor određenih kolona
-- Lekcija: ../../02_retriving_data_and_manipulating_data/03_querying_data_from_specific_columns_in_a_table.md
SELECT album_id, title
FROM albums
ORDER BY album_id
LIMIT 5;

-- @block Vežba 2: Izračunavanje vrednosti u rezultatu
SELECT
    invoice_id,
    track_id,
    unit_price,
    quantity,
    unit_price * quantity AS line_total
FROM invoice_items
ORDER BY invoice_id, track_id
LIMIT 5;
