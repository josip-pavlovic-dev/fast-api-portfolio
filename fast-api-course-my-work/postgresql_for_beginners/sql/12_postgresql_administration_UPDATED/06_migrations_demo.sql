-- Oblast 12, lekcija 06: izolovan demo dve migracije šeme i podataka.
-- Pokreni ceo fajl u jednoj psql sesiji nad sql_learning, PostgreSQL 19, port 5433.
-- Koriste se samo TEMP tabele; završni ROLLBACK uklanja celu demonstraciju.

BEGIN;

-- @block 1: Proveri eksplicitni cilj i read-write režim transakcije
DO $preflight$
BEGIN
    IF current_database() <> 'sql_learning'
       OR current_setting('port') <> '5433'
       OR current_setting('server_version_num')::integer / 10000 <> 19
       OR current_setting('transaction_read_only') <> 'off' THEN
        RAISE EXCEPTION
            'Ovaj demo zahteva sql_learning na PostgreSQL 19 portu 5433 u read-write režimu.';
    END IF;
END
$preflight$;

-- @block 2: Napravi sintetičku početnu šemu i početnu verziju migracije
CREATE TEMP TABLE customers_demo (
    customer_id integer PRIMARY KEY
) ON COMMIT PRESERVE ROWS;

CREATE TEMP TABLE gift_cards_demo (
    card_id integer PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customers_demo(customer_id),
    card_code text NOT NULL UNIQUE,
    balance numeric(10, 2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on date NOT NULL,
    status text NOT NULL DEFAULT 'Active'
) ON COMMIT PRESERVE ROWS;

CREATE TEMP TABLE schema_migrations_demo (
    version_no integer PRIMARY KEY,
    revision_name text NOT NULL,
    applied_at timestamptz NOT NULL DEFAULT transaction_timestamp()
) ON COMMIT PRESERVE ROWS;

INSERT INTO customers_demo (customer_id)
VALUES (12), (48), (101);

INSERT INTO gift_cards_demo (
    card_id, customer_id, card_code, balance, issued_on, status
)
VALUES
    (1, 12, 'DEMO-12-A', 100.00, DATE '2025-01-15', 'Frozen'),
    (2, 48, 'DEMO-48-A', 25.00, DATE '2025-02-20', 'Active'),
    (3, 101, 'DEMO-101-A', 75.00, DATE '2025-03-10', 'Active');

INSERT INTO schema_migrations_demo (version_no, revision_name)
VALUES (0, 'baseline');

SELECT
    version_no AS current_version,
    revision_name
FROM pg_temp.schema_migrations_demo
ORDER BY version_no DESC
LIMIT 1;

-- @block 3: Migracija 001 očekuje verziju 0 i dodaje popunjeni rok važenja
DO $migration_001_guard$
DECLARE
    actual_version integer;
BEGIN
    SELECT max(version_no)
    INTO actual_version
    FROM pg_temp.schema_migrations_demo;

    IF actual_version IS DISTINCT FROM 0 THEN
        RAISE EXCEPTION
            'Migracija 001 zahteva verziju 0; trenutno stanje je %.',
            actual_version;
    END IF;
END
$migration_001_guard$;

ALTER TABLE pg_temp.gift_cards_demo
    ADD COLUMN expires_on date;

UPDATE pg_temp.gift_cards_demo
SET expires_on = (issued_on + INTERVAL '2 years')::date;

ALTER TABLE pg_temp.gift_cards_demo
    ALTER COLUMN expires_on SET NOT NULL;

INSERT INTO pg_temp.schema_migrations_demo (version_no, revision_name)
VALUES (1, 'add gift card expiration date');

SELECT
    card_id,
    issued_on,
    expires_on
FROM pg_temp.gift_cards_demo
ORDER BY card_id;

-- @block 4: Migracija 002 očekuje verziju 1 i validira dozvoljene statuse
DO $migration_002_guard$
DECLARE
    actual_version integer;
BEGIN
    SELECT max(version_no)
    INTO actual_version
    FROM pg_temp.schema_migrations_demo;

    IF actual_version IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION
            'Migracija 002 zahteva verziju 1; trenutno stanje je %.',
            actual_version;
    END IF;
END
$migration_002_guard$;

ALTER TABLE pg_temp.gift_cards_demo
    ADD CONSTRAINT ck_gift_cards_demo_status
    CHECK (status IN ('Active', 'Frozen', 'Expired')) NOT VALID;

ALTER TABLE pg_temp.gift_cards_demo
    VALIDATE CONSTRAINT ck_gift_cards_demo_status;

INSERT INTO pg_temp.schema_migrations_demo (version_no, revision_name)
VALUES (2, 'constrain gift card status');

SELECT
    history.version_no AS current_version,
    history.revision_name,
    history.applied_at
FROM pg_temp.schema_migrations_demo AS history
ORDER BY history.version_no DESC
LIMIT 1;

SELECT
    cards.card_id,
    cards.card_code,
    cards.status,
    cards.expires_on,
    constraint_row.convalidated AS status_constraint_is_valid
FROM pg_temp.gift_cards_demo AS cards
JOIN pg_catalog.pg_constraint AS constraint_row
    ON constraint_row.conrelid = 'pg_temp.gift_cards_demo'::regclass
   AND constraint_row.conname = 'ck_gift_cards_demo_status'
ORDER BY cards.card_id;

-- @block 5: Potvrdi da aktivan CHECK odbija nepoznat status
DO $invalid_status_test$
BEGIN
    BEGIN
        INSERT INTO pg_temp.gift_cards_demo (
            card_id,
            customer_id,
            card_code,
            balance,
            issued_on,
            status,
            expires_on
        )
        VALUES (
            4,
            12,
            'DEMO-INVALID-STATUS',
            10.00,
            DATE '2025-04-01',
            'Pending',
            DATE '2027-04-01'
        );

        RAISE EXCEPTION
            'Test nije uspeo: CHECK constraint je prihvatio nepoznat status.';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'Očekivani rezultat: CHECK constraint je odbio status Pending.';
    END;
END
$invalid_status_test$;

-- @block 6: Poništi DDL i DML; nijedan objekat ne ostaje u sql_learning
ROLLBACK;
