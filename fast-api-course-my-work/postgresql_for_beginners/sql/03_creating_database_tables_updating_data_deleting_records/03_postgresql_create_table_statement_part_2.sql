-- @block Oblast 03, lekcija 03: CREATE TABLE, povezani model adresara
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve tabele su TEMP; otvori novu konekciju za ponovno pokretanje skripte.
-- Ne pokreći DDL vežbu nad chinook_postgresql_practice ili bazom aplikacije.

-- @block Vežba 1: Potvrdi server i izabranu bazu
SELECT current_database() AS database_name, version() AS server_version;

-- @block Vežba 2: Kreiraj roditeljske tabele pa povezničku tabelu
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
    CONSTRAINT pk_contact_groups
        PRIMARY KEY (contact_id, group_id),
    CONSTRAINT fk_contact_groups_contact
        FOREIGN KEY (contact_id)
        REFERENCES contacts (contact_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_contact_groups_group
        FOREIGN KEY (group_id)
        REFERENCES groups (group_id)
        ON DELETE CASCADE
);

-- @block Vežba 3: Pregledaj kolone privremenih tabela
SELECT
    table_name,
    column_name,
    data_type,
    character_maximum_length,
    is_nullable,
    is_identity
FROM information_schema.columns
WHERE table_schema = (
    SELECT nspname
    FROM pg_namespace
    WHERE oid = pg_my_temp_schema()
)
  AND table_name IN ('contacts', 'groups', 'contact_groups')
ORDER BY table_name, ordinal_position;

-- @block Vežba 4: Pregledaj PK, FK i UNIQUE ograničenja
SELECT
    relation.relname AS table_name,
    constraint_row.conname AS constraint_name,
    constraint_row.contype AS constraint_type,
    pg_get_constraintdef(constraint_row.oid) AS definition
FROM pg_constraint AS constraint_row
JOIN pg_class AS relation
    ON relation.oid = constraint_row.conrelid
WHERE relation.relnamespace = pg_my_temp_schema()
  AND relation.relname IN ('contacts', 'groups', 'contact_groups')
ORDER BY relation.relname, constraint_row.conname;

-- @block Vežba 5: Unesi kontakt i grupu sa automatski dodeljenim ID vrednostima
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Ana', 'Anic', 'ana@example.test', '+381601234567'),
    ('Milan', 'Milic', 'milan@example.test', NULL),
    ('Toni', 'Ivic', 'toni@example.test', NULL)
RETURNING contact_id, email, phone;

INSERT INTO groups (name)
VALUES ('Family'), ('Work')
RETURNING group_id, name;

-- Više kontakata može imati NULL telefon uz podrazumevani UNIQUE.
SELECT count(*) AS contacts_without_phone
FROM contacts
WHERE phone IS NULL;

-- @block Vežba 6: Napravi tri N:M članstva bez pretpostavke o ID brojevima
INSERT INTO contact_groups (contact_id, group_id)
SELECT contact.contact_id, contact_group.group_id
FROM contacts AS contact
JOIN groups AS contact_group
    ON (
        contact.email = 'ana@example.test'
        AND contact_group.name IN ('Family', 'Work')
    )
    OR (
        contact.email = 'milan@example.test'
        AND contact_group.name = 'Family'
    )
RETURNING contact_id, group_id;

SELECT
    contact.first_name,
    contact.email,
    contact_group.name AS group_name
FROM contact_groups AS membership
JOIN contacts AS contact
    USING (contact_id)
JOIN groups AS contact_group
    USING (group_id)
ORDER BY contact.email, contact_group.name;

-- @block Vežba 7: Proveri ON DELETE CASCADE i vrati početno stanje
BEGIN;

DELETE FROM contacts
WHERE email = 'ana@example.test'
RETURNING contact_id, email;

SELECT count(*) AS memberships_during_test
FROM contact_groups;

SELECT count(*) AS groups_during_test
FROM groups;

ROLLBACK;

SELECT count(*) AS memberships_after_rollback
FROM contact_groups;

-- Očekivani brojevi: tokom brisanja ostaje 1 članstvo i 2 grupe;
-- posle ROLLBACK-a se vraćaju sva 3 članstva.

-- @block Ivični slučajevi: svaki naredni INSERT treba odbiti
-- Pokreni ih pojedinačno nakon uspešnog izvršavanja gornjih blokova.
-- Duplirani email krši UNIQUE.
-- INSERT INTO contacts (first_name, last_name, email)
-- VALUES ('Other', 'Person', 'ana@example.test');

-- Ponovljeni par krši složeni PRIMARY KEY.
-- INSERT INTO contact_groups (contact_id, group_id)
-- SELECT contact.contact_id, contact_group.group_id
-- FROM contacts AS contact
-- JOIN groups AS contact_group
--     ON contact.email = 'ana@example.test'
--    AND contact_group.name = 'Family';

-- Nepostojeći kontakt krši FOREIGN KEY.
-- INSERT INTO contact_groups (contact_id, group_id)
-- SELECT -1, group_id FROM groups WHERE name = 'Family';

-- Duplirani telefon krši UNIQUE.
-- INSERT INTO contacts (first_name, last_name, email, phone)
-- VALUES ('Third', 'Person', 'third@example.test', '+381601234567');

-- NULL u obaveznom imenu krši NOT NULL.
-- INSERT INTO contacts (first_name, last_name, email)
-- VALUES (NULL, 'Person', 'null-name@example.test');

-- Tekst duži od varchar(80) granice biva odbijen u PostgreSQL-u.
-- INSERT INTO groups (name) VALUES (repeat('x', 81));
