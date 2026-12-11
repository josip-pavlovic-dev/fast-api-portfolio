-- Oblast 07, lekcija 05: read-only pregled Brightwater seme i nekoliko redova.
-- Povezi se na brightwater_postgresql_practice u klasteru na portu 5433.
-- Ovo su obicni SQL upiti; psql meta-komande za pregled nalaze se u CLI fajlu 08.

-- @block Pregled tabela u public semi
SELECT table_schema, table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- @block Pregled kolona tabele orders
SELECT ordinal_position,
       column_name,
       data_type,
       is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'orders'
ORDER BY ordinal_position;

-- @block Pregled primarnih i stranih kljuceva
SELECT tc.table_name,
       tc.constraint_name,
       tc.constraint_type,
       kcu.column_name,
       kcu.ordinal_position,
       ccu.table_name AS referenced_table,
       ccu.column_name AS referenced_column
FROM information_schema.table_constraints AS tc
LEFT JOIN information_schema.key_column_usage AS kcu
       ON kcu.constraint_catalog = tc.constraint_catalog
      AND kcu.constraint_schema = tc.constraint_schema
      AND kcu.constraint_name = tc.constraint_name
      AND kcu.table_schema = tc.table_schema
      AND kcu.table_name = tc.table_name
LEFT JOIN information_schema.referential_constraints AS rc
       ON rc.constraint_catalog = tc.constraint_catalog
      AND rc.constraint_schema = tc.constraint_schema
      AND rc.constraint_name = tc.constraint_name
LEFT JOIN information_schema.key_column_usage AS referenced_kcu
       ON referenced_kcu.constraint_catalog = rc.unique_constraint_catalog
      AND referenced_kcu.constraint_schema = rc.unique_constraint_schema
      AND referenced_kcu.constraint_name = rc.unique_constraint_name
      AND referenced_kcu.ordinal_position = kcu.position_in_unique_constraint
LEFT JOIN information_schema.constraint_column_usage AS ccu
       ON ccu.constraint_catalog = tc.constraint_catalog
      AND ccu.constraint_schema = tc.constraint_schema
      AND ccu.constraint_name = tc.constraint_name
      AND ccu.table_schema = referenced_kcu.table_schema
      AND ccu.table_name = referenced_kcu.table_name
      AND ccu.column_name = referenced_kcu.column_name
WHERE tc.table_schema = 'public'
  AND tc.table_name IN ('categories', 'orders', 'order_items', 'products')
  AND tc.constraint_type IN ('PRIMARY KEY', 'FOREIGN KEY')
ORDER BY tc.table_name,
         tc.constraint_type,
         tc.constraint_name,
         kcu.ordinal_position;

-- @block Pregled prvih pet proizvoda
SELECT product_id, sku, product_name, unit_price, discontinued
FROM public.products
ORDER BY product_id
LIMIT 5;
