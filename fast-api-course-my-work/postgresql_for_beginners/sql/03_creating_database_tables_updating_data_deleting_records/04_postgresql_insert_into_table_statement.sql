-- @block Oblast 03, lekcija 04: INSERT INTO
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve tabele su TEMP; otvori novu konekciju za ponovno pokretanje skripte.
-- Ne pokreći INSERT vežbe nad chinook_postgresql_practice ili bazom aplikacije.

-- @block Priprema: Proveri server, bazu i napravi privremene tabele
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

-- @block Vežba 1: Unesi jedan kontakt i vrati generisani ID
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES ('Johnny', 'Cash', 'johnny.cash@example.test', '+12025550101')
RETURNING contact_id, first_name, last_name, email, phone;

-- @block Vežba 2: Unesi više kontakata jednom naredbom
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Jane', 'Doe', 'jane.doe@example.test', '+12025550102'),
    ('Toni', 'Ivic', 'toni@example.test', NULL)
RETURNING contact_id, email, phone;

-- @block Vežba 3: Izostavi opcionu kolonu
INSERT INTO contacts (first_name, last_name, email)
VALUES ('Morgan', 'Lee', 'morgan.lee@example.test')
RETURNING contact_id, email, phone;

SELECT contact_id, first_name, last_name, email, phone
FROM contacts
ORDER BY contact_id;

-- Toni je uneo eksplicitni NULL; Morgan je izostavio phone bez DEFAULT-a.

-- @block Vežba 4: Unesi više grupa
INSERT INTO groups (name)
VALUES ('Cash Flow'), ('Accounts')
RETURNING group_id, name;

-- @block Vežba 5: Kreiraj članstva bez pretpostavke o ID brojevima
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
    )
RETURNING contact_id, group_id;

SELECT
    contact.first_name,
    contact.last_name,
    contact_group.name AS group_name
FROM contact_groups AS membership
JOIN contacts AS contact USING (contact_id)
JOIN groups AS contact_group USING (group_id)
ORDER BY contact.contact_id, contact_group.group_id;

-- @block Vežba 6: DEFAULT i DEFAULT VALUES
CREATE TEMP TABLE lesson04_default_demo (
    demo_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    status text NOT NULL DEFAULT 'pending',
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO lesson04_default_demo DEFAULT VALUES
RETURNING demo_id, status, created_at;

INSERT INTO lesson04_default_demo (status)
VALUES (DEFAULT)
RETURNING demo_id, status, created_at;

-- @block Ivični slučajevi: svaki INSERT ispod treba odbiti
-- Pokreni ih pojedinačno, nakon pripreme tabela i validnih redova.
-- Duplirani email krši UNIQUE.
-- INSERT INTO contacts (first_name, last_name, email)
-- VALUES ('Other', 'Person', 'johnny.cash@example.test');

-- Nedostajući obavezni email krši NOT NULL.
-- INSERT INTO contacts (first_name, last_name, email)
-- VALUES ('No', 'Email', NULL);

-- Duplirani telefon krši UNIQUE.
-- INSERT INTO contacts (first_name, last_name, email, phone)
-- VALUES ('Third', 'Person', 'third@example.test', '+12025550101');

-- Nepostojeći kontakt krši FOREIGN KEY.
-- INSERT INTO contact_groups (contact_id, group_id)
-- SELECT -1, group_id FROM groups WHERE name = 'Cash Flow';

-- Ponovljeni par krši složeni PRIMARY KEY.
-- INSERT INTO contact_groups (contact_id, group_id)
-- SELECT contact.contact_id, contact_group.group_id
-- FROM contacts AS contact
-- JOIN groups AS contact_group
--     ON contact.email = 'johnny.cash@example.test'
--    AND contact_group.name = 'Cash Flow';

-- varchar(80) odbija tekst duži od 80 karaktera.
-- INSERT INTO groups (name) VALUES (repeat('x', 81));

-- NULL ne pokreće DEFAULT; obavezni status odbija ga.
-- INSERT INTO lesson04_default_demo (status) VALUES (NULL);

-- Primer višerednog INSERT-a: ponovljeni email odbija celu naredbu.
-- INSERT INTO contacts (first_name, last_name, email)
-- VALUES
--     ('Would', 'Roll Back', 'statement-atomicity@example.test'),
--     ('Duplicate', 'Email', 'johnny.cash@example.test');
