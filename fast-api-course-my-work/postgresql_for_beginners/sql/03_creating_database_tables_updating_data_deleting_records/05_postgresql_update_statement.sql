-- @block Oblast 03, lekcija 05: UPDATE
-- Koristi PostgreSQL 19 bazu sql_learning na portu 5433.
-- Povezivanje: psql -X -h /var/run/postgresql -p 5433 -d sql_learning
-- Sve tabele su TEMP; otvori novu konekciju za ponovno pokretanje skripte.
-- Ne pokreći UPDATE vežbe nad chinook_postgresql_practice ili bazom aplikacije.

-- @block Priprema: Napravi privremenu contacts tabelu i probne redove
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

INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Johnny', 'Cash', 'johnny.cash@example.test', '+12025550101'),
    ('Jane', 'Doe', 'jane.doe@example.test', '+12025550102');

-- @block Vežba 1: Proveri ciljni red pre izmene
SELECT contact_id, first_name, last_name, email
FROM contacts
WHERE email = 'jane.doe@example.test';

-- @block Vežba 2: UPDATE sa RETURNING unutar transakcije; zatim vrati izmenu
BEGIN;

UPDATE contacts
SET last_name = 'Johnson'
WHERE email = 'jane.doe@example.test'
RETURNING contact_id, first_name, last_name, email;

SELECT contact_id, first_name, last_name, email
FROM contacts
WHERE email = 'jane.doe@example.test';

ROLLBACK;

SELECT contact_id, first_name, last_name, email
FROM contacts
WHERE email = 'jane.doe@example.test';

-- Posle ROLLBACK-a Jane ponovo ima prezime Doe.

-- @block Vežba 3: Promeni više kolona i proveri izmenjeni red
UPDATE contacts
SET first_name = 'Jane',
    last_name = 'Johnson'
WHERE email = 'jane.doe@example.test'
RETURNING contact_id, first_name, last_name, email;

-- @block Vežba 4: Uslov bez pogodaka vraća nula redova
UPDATE contacts
SET last_name = 'Nobody'
WHERE email = 'missing@example.test'
RETURNING contact_id, first_name, last_name, email;

-- @block Vežba 5: PostgreSQL prijavi pogođeni red i kada je vrednost ista
UPDATE contacts
SET last_name = 'Cash'
WHERE email = 'johnny.cash@example.test'
RETURNING contact_id, last_name;

-- Očekivani komandni status je UPDATE 1, iako je prezime već bilo Cash.

-- @block Vežba 6: Pregledaj pa izmeni više email adresa
SELECT contact_id, email
FROM contacts
WHERE email LIKE '%@example.test'
ORDER BY contact_id;

UPDATE contacts
SET email = replace(email, '@example.test', '@new.example.test')
WHERE email LIKE '%@example.test'
RETURNING contact_id, email;

-- @block Ivični slučajevi: svaki UPDATE ispod treba odbiti ili je rizičan
-- Pokreni očekivanu grešku pojedinačno, posle pripreme tabela.
-- Jane pokušava da preuzme email koji već pripada Johnny-ju: UNIQUE.
-- UPDATE contacts
-- SET email = 'johnny.cash@new.example.test'
-- WHERE email = 'jane.doe@new.example.test';

-- NOT NULL greška.
-- UPDATE contacts
-- SET first_name = NULL
-- WHERE email = 'jane.doe@new.example.test';

-- OPASAN PRIMER: menja sve kontakte jer nema WHERE. Ne pokreći nad važnim podacima.
-- UPDATE contacts SET last_name = 'Johnson';
