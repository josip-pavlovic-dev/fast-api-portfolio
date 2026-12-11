-- @block Oblast 03, lekcija 07: DROP TABLE
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve tabele su TEMP; otvori novu konekciju za ponovno pokretanje skripte.
-- Ne pokreći DROP vežbe nad chinook_postgresql_practice ili bazom aplikacije.

-- @block Priprema: Napravi privremene tabele i probne redove
SELECT current_database() AS database_name, version() AS server_version;

CREATE TEMP TABLE contacts (
    contact_id bigint GENERATED ALWAYS AS IDENTITY,
    first_name varchar(80) NOT NULL,
    last_name varchar(80) NOT NULL,
    email varchar(254) NOT NULL,
    phone varchar(32),
    CONSTRAINT pk_contacts PRIMARY KEY (contact_id),
    CONSTRAINT uq_contacts_email UNIQUE (email),
    CONSTRAINT uq_contacts_phone UNIQUE (phone)
);

CREATE TEMP TABLE groups (
    group_id bigint GENERATED ALWAYS AS IDENTITY,
    name varchar(80) NOT NULL,
    CONSTRAINT pk_groups PRIMARY KEY (group_id),
    CONSTRAINT uq_groups_name UNIQUE (name)
);

CREATE TEMP TABLE contact_groups (
    contact_id bigint NOT NULL,
    group_id bigint NOT NULL,
    CONSTRAINT pk_contact_groups PRIMARY KEY (contact_id, group_id),
    CONSTRAINT fk_contact_groups_contact
        FOREIGN KEY (contact_id) REFERENCES contacts (contact_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_contact_groups_group
        FOREIGN KEY (group_id) REFERENCES groups (group_id)
        ON DELETE CASCADE
);

INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Johnny', 'Cash', 'johnny.cash@example.test', '+12025550101'),
    ('Jane', 'Doe', 'jane.doe@example.test', '+12025550102');

INSERT INTO groups (name)
VALUES ('Cash Flow'), ('Accounts');

INSERT INTO contact_groups (contact_id, group_id)
SELECT contact.contact_id, contact_group.group_id
FROM contacts AS contact
JOIN groups AS contact_group
    ON (
        contact.email = 'johnny.cash@example.test'
        AND contact_group.name IN ('Cash Flow', 'Accounts')
    )
    OR (
        contact.email = 'jane.doe@example.test'
        AND contact_group.name = 'Cash Flow'
    );

-- @block Vežba 1: Pregledaj početno stanje i zavisne objekte
SELECT group_id, name
FROM groups
ORDER BY group_id;

SELECT count(*) AS membership_rows_before_drop
FROM contact_groups;

SELECT conname, pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'pg_temp.contact_groups'::regclass
ORDER BY conname;

-- Očekivano: 2 grupe, 3 članstva, PK, 2 strana ključa i NOT NULL ograničenja.

-- @block Ivični slučaj: RESTRICT je podrazumevan i odbija zavisni objekat
-- U ovoj pripremljenoj sesiji zasebno izvrši naredbu ispod.
-- Očekivano: greška zbog fk_contact_groups_group; tabela groups ostaje.
-- DROP TABLE groups RESTRICT;

-- @block Vežba 2: IF EXISTS preskače samo nepostojeću tabelu
DROP TABLE IF EXISTS pg_temp.lesson07_missing_table;

-- Očekivano: NOTICE da tabela ne postoji i da se naredba preskače.

-- @block Vežba 3: CASCADE uklanja FK zavisnost, ne redove zavisne tabele
BEGIN;

DROP TABLE groups CASCADE;

SELECT
    to_regclass('pg_temp.groups') IS NULL AS groups_table_removed,
    to_regclass('pg_temp.contact_groups') IS NOT NULL AS contact_groups_remains;

SELECT count(*) AS membership_rows_after_drop
FROM contact_groups;

SELECT conname, pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'pg_temp.contact_groups'::regclass
ORDER BY conname;

-- Očekivano: 3 reda članstva ostaju; FK ka groups je uklonjen.

ROLLBACK;

-- @block Vežba 4: Proveri da je ROLLBACK vratio šemu i podatke
SELECT
    to_regclass('pg_temp.groups') IS NOT NULL AS groups_table_restored,
    to_regclass('pg_temp.contact_groups') IS NOT NULL AS contact_groups_remains;

SELECT count(*) AS groups_after_rollback FROM groups;
SELECT count(*) AS memberships_after_rollback FROM contact_groups;

SELECT conname, pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'pg_temp.contact_groups'::regclass
ORDER BY conname;

-- Očekivano: 2 grupe, 3 članstva i vraćena oba strana ključa.
-- Zatvaranjem ove konekcije uklanjaju se sve privremene tabele.
