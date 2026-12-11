-- @block Oblast 03, lekcija 06: DELETE
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve tabele su TEMP; otvori novu konekciju za ponovno pokretanje skripte.
-- Ne pokreći DELETE vežbe nad chinook_postgresql_practice ili bazom aplikacije.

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

-- @block Vežba 1: Pregledaj ciljne redove pre brisanja
SELECT group_id, name
FROM groups
ORDER BY group_id;

SELECT contact.contact_id, contact.email, contact_group.name AS group_name
FROM contact_groups AS membership
JOIN contacts AS contact USING (contact_id)
JOIN groups AS contact_group USING (group_id)
ORDER BY contact.contact_id, contact_group.group_id;

-- @block Vežba 2: Obriši samo članstvo, ne kontakt ili grupu
DELETE FROM contact_groups
WHERE contact_id = (
    SELECT contact_id
    FROM contacts
    WHERE email = 'johnny.cash@example.test'
)
AND group_id = (
    SELECT group_id
    FROM groups
    WHERE name = 'Accounts'
)
RETURNING contact_id, group_id;

SELECT contact.email, contact_group.name AS group_name
FROM contact_groups AS membership
JOIN contacts AS contact USING (contact_id)
JOIN groups AS contact_group USING (group_id)
ORDER BY contact.contact_id, contact_group.group_id;

SELECT count(*) AS contacts_still_present FROM contacts;
SELECT count(*) AS groups_still_present FROM groups;

-- Očekivano: obrisano je samo članstvo; oba kontakta i obe grupe ostaju.

-- @block Vežba 3: Ponovo dodaj vezu i proveri kaskadu unutar transakcije
INSERT INTO contact_groups (contact_id, group_id)
SELECT contact.contact_id, contact_group.group_id
FROM contacts AS contact
JOIN groups AS contact_group
    ON contact.email = 'johnny.cash@example.test'
   AND contact_group.name = 'Accounts';

BEGIN;

DELETE FROM groups
WHERE name = 'Accounts'
RETURNING group_id, name;

SELECT count(*) AS memberships_during_test
FROM contact_groups;

SELECT count(*) AS groups_during_test
FROM groups;

SELECT count(*) AS contacts_during_test
FROM contacts;

ROLLBACK;

SELECT count(*) AS memberships_after_rollback
FROM contact_groups;

SELECT group_id, name
FROM groups
ORDER BY group_id;

-- Tokom transakcije ostaju 2 članstva, 1 grupa i 2 kontakta.
-- Posle ROLLBACK-a se vraćaju 3 članstva i 2 grupe.

-- @block Vežba 4: Uslov bez odgovarajućeg reda
DELETE FROM groups
WHERE name = 'Missing group'
RETURNING group_id, name;

-- Očekivani komandni status je DELETE 0; nema SQL greške.

-- Ivični slučaj: obrisao bi sve grupe; namerno je samo komentar.
-- DELETE FROM groups;
