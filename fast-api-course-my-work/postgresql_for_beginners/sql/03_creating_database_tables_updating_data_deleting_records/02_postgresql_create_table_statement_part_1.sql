-- @block Oblast 03, lekcija 02: CREATE TABLE i planiranje modela, prvi deo
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve napravljene tabele su privremene i važe samo u ovoj konekciji.
-- Za ponavljanje skripta otvori novu psql konekciju; ne koristi Chinook bazu.

-- @block Vežba 1: Proveri izabranu bazu, šemu i search_path
SELECT
    current_database() AS database_name,
    current_schema() AS current_schema,
    current_schemas(true) AS visible_schemas;

SHOW search_path;

-- @block Vežba 2: Definiši tabelu i pregledaj njene kolone
CREATE TEMP TABLE lesson02_reading_notes (
    note_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title varchar(160) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

SELECT
    column_name,
    data_type,
    character_maximum_length,
    is_nullable,
    is_identity,
    identity_generation
FROM information_schema.columns
WHERE table_schema = (
    SELECT nspname
    FROM pg_namespace
    WHERE oid = pg_my_temp_schema()
)
  AND table_name = 'lesson02_reading_notes'
ORDER BY ordinal_position;

-- @block Vežba 3: IF NOT EXISTS ne usklađuje postojeću tabelu
CREATE TEMP TABLE IF NOT EXISTS lesson02_reading_notes (
    note_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title varchar(160) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    review_note text
);

SELECT EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = (
        SELECT nspname
        FROM pg_namespace
        WHERE oid = pg_my_temp_schema()
    )
      AND table_name = 'lesson02_reading_notes'
      AND column_name = 'review_note'
) AS did_if_not_exists_add_review_note;

-- Očekivani rezultat je false: CREATE IF NOT EXISTS preskače postojeću tabelu.

-- @block Vežba 4: PostgreSQL ctid nije stabilan primarni ključ
CREATE TEMP TABLE lesson02_ctid_demo AS
SELECT 'privremeni primer'::text AS label;

SELECT ctid, label
FROM lesson02_ctid_demo;

-- ctid označava fizičku verziju reda; ne koristi ga kao trajni identifikator.

-- @block Plan za sledeću lekciju — modeliranje adresara
-- contacts: jedan red po kontaktu, sa stabilnim contact_id.
-- groups: jedan red po grupi, sa stabilnim group_id.
-- contact_groups: jedan red po članstvu; par (contact_id, group_id) je jedinstven.
-- Sledeća lekcija kreira ove tabele i dodaje njihove PK/FK veze.
