# 03 — PostgreSQL `CREATE TABLE` (2. deo)

## Veza sa prvim delom

U [prvom delu](./02_postgresql_create_table_statement_part_1.md) isplanirali smo model adresara i utvrdili da se veza više-prema-više između kontakata i grupa predstavlja povezničkom tabelom. Sada ćemo konkretno napraviti `contacts`, `groups` i `contact_groups`, pregledati njihovu šemu, uneti probne podatke i proveriti kako ograničenja štite veze.

Koristićemo PostgreSQL pravila, a ne preslikavati SQLite sintaksu. `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE` i `NOT NULL` detaljno su objašnjeni u [lekciji o ograničenjima](./01_postgresql_constraints.md); ovde ćemo ih primeniti na model adresara. U ovoj oblasti nema SQLAlchemy materijala.

## Bezbedno okruženje za vežbu

Poveži se na PostgreSQL 19, port `5433`, bazu `sql_learning`, kako je opisano u [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). Sve tabele u primeru su `TEMP` tabele: postoje samo u trenutnoj sesiji i uklanjaju se kada se konekcija zatvori. Ne pokreći ove DDL vežbe nad `chinook_postgresql_practice` niti bazom aplikacije.

PostgreSQL proverava strane ključeve podrazumevano; ne postoji potreba za SQLite naredbom `PRAGMA foreign_keys = ON`. Skripta za vežbu nalazi se u [03_postgresql_create_table_statement_part_2.sql](../sql/03_creating_database_tables_updating_data_deleting_records/03_postgresql_create_table_statement_part_2.sql). Za ponavljanje cele skripte otvori novu psql sesiju, jer privremene tabele ostaju aktivne tokom sesije.

## Napravi tri tabele

Roditeljske tabele `contacts` i `groups` pravimo pre `contact_groups`, jer poslednja sadrži strane ključeve koji moraju da upućuju na već definisane ključeve. Sledeći DDL blok koristi `IDENTITY` za generisanje ID-jeva i imenuje ograničenja da bi šema i greške bile lakše čitljive:

```sql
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
```

### Tabela `contacts`

Svaki red u `contacts` predstavlja jedan kontakt i ima zaseban `contact_id` primarni ključ. `GENERATED ALWAYS AS IDENTITY` traži od PostgreSQL-a da pri unosu dodeli vrednost; za razliku od SQLite `INTEGER PRIMARY KEY`, PostgreSQL ID se ne generiše samo zato što je kolona primarni ključ.

Ime i prezime su obavezna tekstualna polja, a email je i obavezan i jedinstven u ovoj šemi. Telefon je opcioni: `phone` nema `NOT NULL`, pa može biti `NULL`, dok `UNIQUE` sprečava ponavljanje upisanog broja. Podrazumevano PostgreSQL dozvoljava više `NULL` vrednosti u jedinstvenoj koloni, kao što je objašnjeno u [lekciji 01](./01_postgresql_constraints.md).

Tipovi `varchar(80)`, `varchar(254)` i `varchar(32)` ograničavaju dužinu teksta u PostgreSQL-u. To je bitna razlika u odnosu na običnu SQLite tabelu: SQLite deklaracija `VARCHAR(n)` sama po sebi ne sprovodi maksimalnu dužinu. Izaberi granicu prema pravilima domena; nemoj smatrati da su ove dužine univerzalni standard za imena ili email adrese.

### Tabela `groups`

Svaki red u `groups` predstavlja jednu grupu kontakata. `group_id` je njen primarni ključ, a `name` je obavezan i jedinstven naziv. Ime tabele `groups` je ovde necitirani PostgreSQL identifikator; u sopstvenim šemama i dalje biraj jasna imena koja ne zahtevaju navodnike.

### Poveznička tabela `contact_groups`

Svaki red u `contact_groups` predstavlja jedno članstvo. `contact_id` i `group_id` su istovremeno obavezni i zajedno čine složeni primarni ključ. Zato isti kontakt može pripadati različitim grupama, ista grupa može sadržati različite kontakte, ali se isti par članstva ne može ponoviti.

Dva `FOREIGN KEY` ograničenja zahtevaju da svaki navedeni kontakt i grupa postoje. Za razliku od SQLite-a, PostgreSQL sprovodi ovu proveru bez posebne postavke konekcije. Strani ključ, međutim, ne zahteva da svaki kontakt ima makar jedno članstvo; obezbeđuje validnost postojećih referenci, a ne minimalan broj povezničkih redova.

`ON DELETE CASCADE` je eksplicitno pravilo ovog modela: kada se obriše kontakt ili grupa, PostgreSQL briše povezane redove članstva iz `contact_groups`. To ne briše drugu roditeljsku tabelu — brisanje kontakta ne uklanja grupe, a brisanje grupe ne uklanja kontakte. Izaberi `CASCADE` samo kada takvo ponašanje odgovara poslovnom pravilu.

## Proveri definisanu šemu

`information_schema.columns` prikazuje kolone koje su definisane u tabelama. Sledeći upit ograničava rezultat na privremenu šemu tekuće sesije:

```sql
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
```

Za pregled definisanih ograničenja možemo koristiti PostgreSQL sistemski katalog `pg_constraint`:

```sql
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
```

U koloni `constraint_type`, `p` označava primarni ključ, `u` jedinstveno ograničenje, a `f` strani ključ. `pg_get_constraintdef()` prikazuje definiciju u čitljivom obliku. `pg_constraint` je PostgreSQL katalog; za prenosiv pregled kolona koristi se `information_schema`.

## Unesi i proveri validne primere

Unesi nekoliko kontakata i grupa. `RETURNING` prikazuje vrednosti koje je PostgreSQL upravo generisao, umesto da pretpostavljamo unapred koji će ID brojevi biti dodeljeni:

```sql
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Ana', 'Anic', 'ana@example.test', '+381601234567'),
    ('Milan', 'Milic', 'milan@example.test', NULL),
    ('Toni', 'Ivic', 'toni@example.test', NULL)
RETURNING contact_id, email, phone;

INSERT INTO groups (name)
VALUES ('Family'), ('Work')
RETURNING group_id, name;
```

`RETURNING` je ovde praktičan način da vidiš generisane vrednosti; detaljnije ćemo ga obrađivati uz `INSERT` u [lekciji 04](./04_postgresql_insert_into_table_statement.md). Dva kontakta bez telefona potvrđuju da opciona jedinstvena kolona dozvoljava više `NULL` vrednosti.

Sada dodaj tri članstva koristeći email i naziv grupe za pronalaženje stvarnih ID-jeva:

```sql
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
```

Rezultat treba da sadrži tri različita para. Proveri ih kroz opisne kolone:

```sql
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
```

Očekivana članstva su Ana–Family, Ana–Work i Milan–Family. Toni postoji kao kontakt, ali nema članstvo; to je dozvoljeno jer model ne zahteva minimum od jedne grupe po kontaktu.

## Proveri `ON DELETE CASCADE` bez trajnog brisanja

Za probu brisanja koristi transakciju i na kraju je poništi:

```sql
BEGIN;

DELETE FROM contacts
WHERE email = 'ana@example.test'
RETURNING contact_id, email;

SELECT count(*) AS memberships_during_test
FROM contact_groups;

SELECT count(*) AS groups_during_test
FROM groups;

ROLLBACK;
```

Tokom probe treba da ostane jedno članstvo, a obe grupe i dalje postoje. `ROLLBACK` vraća i kontakt i njegova članstva, pa se posle probe vraćamo na tri članska reda. Bez `ROLLBACK` bi se brisanje potvrdilo kada se završi transakcija; `ROLLBACK` ne može da poništi već potvrđenu izmenu.

## Nevažeći primeri — pokreni pojedinačno

Svaka naredba ispod treba da bude odbijena zbog svog ograničenja. Ostavili smo ih kao komentare u [SQL vežbi](../sql/03_creating_database_tables_updating_data_deleting_records/03_postgresql_create_table_statement_part_2.sql); odkomentariši i pokreni samo jednu po pokušaju, nakon kreiranja tabela i validnih redova.

```sql
-- Email već postoji: UNIQUE.
INSERT INTO contacts (first_name, last_name, email)
VALUES ('Other', 'Person', 'ana@example.test');

-- Isti kontakt i grupa već su povezani: složeni PRIMARY KEY.
INSERT INTO contact_groups (contact_id, group_id)
SELECT contact.contact_id, contact_group.group_id
FROM contacts AS contact
JOIN groups AS contact_group
    ON contact.email = 'ana@example.test'
   AND contact_group.name = 'Family';

-- Kontakt ne postoji: FOREIGN KEY.
INSERT INTO contact_groups (contact_id, group_id)
SELECT -1, group_id
FROM groups
WHERE name = 'Family';

-- Telefon već postoji: UNIQUE.
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES ('Third', 'Person', 'third@example.test', '+381601234567');

-- Ime je obavezno: NOT NULL.
INSERT INTO contacts (first_name, last_name, email)
VALUES (NULL, 'Person', 'null-name@example.test');

-- Naziv je duži od varchar(80) granice koju PostgreSQL sprovodi.
INSERT INTO groups (name)
VALUES (repeat('x', 81));
```

U `psql`-u su naredbe van eksplicitne transakcije podrazumevano u autocommit režimu. Ako namerno nevažeći upit pokreneš unutar `BEGIN`/`COMMIT` transakcije, greška stavlja transakciju u neuspešno stanje; pre nastavka izvrši `ROLLBACK`. Za prepoznavanje vrste greške gledaj SQLSTATE i ime ograničenja, ne samo tekst poruke.

## Razlike u odnosu na SQLite primer

| Tema                     | SQLite primer                                                    | PostgreSQL primer                                                                          |
| ------------------------ | ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Privremene tabele        | Koristi se `CREATE TABLE` u novoj `:memory:` bazi.               | Koristi se `CREATE TEMP TABLE` u sesiji baze `sql_learning`.                               |
| Automatski ključ         | `INTEGER PRIMARY KEY` u rowid tabeli alias je za SQLite `rowid`. | `GENERATED ALWAYS AS IDENTITY` dodeljuje vrednosti; PK je posebno deklarisano ograničenje. |
| Provera stranih ključeva | Potrebno je uključiti `PRAGMA foreign_keys` na svakoj konekciji. | PostgreSQL ih proverava podrazumevano.                                                     |
| Ograničenje dužine       | SQLite `VARCHAR(n)` samo po sebi ne nameće dužinu.               | PostgreSQL `varchar(n)` sprovodi maksimalnu dužinu.                                        |
| Poveznička tabela        | Koristi `WITHOUT ROWID` kao SQLite specifičnu opciju.            | Nema `WITHOUT ROWID` klauzule; koristi se složeni PK bez te opcije.                        |
| Brisanje roditelja       | `ON DELETE CASCADE` deluje kada je FK provera uključena.         | `ON DELETE CASCADE` deluje uz standardno sprovođenje FK ograničenja.                       |

Prenosivi koncepti su model N:M, primarni i strani ključevi, jedinstvenost para i promišljen izbor ponašanja pri brisanju. PostgreSQL-ove `IDENTITY`, stroga ograničenja tipa i SQLite-ove `PRAGMA`, `rowid` i `WITHOUT ROWID` prepoznaj kao razlike sistema.

## Vežbe za samostalnu proveru

1. Pokreni [SQL skriptu lekcije 03](../sql/03_creating_database_tables_updating_data_deleting_records/03_postgresql_create_table_statement_part_2.sql) u novoj sesiji baze `sql_learning`. Proveri da li su sve tri privremene tabele kreirane.
2. Pronađi sve kolone i ograničenja pomoću upita iz lekcije. Objasni koja ograničenja su PK, FK i `UNIQUE`.
3. Dodaj još jedan kontakt bez telefona i objasni zašto jedinstveno ograničenje telefona to dozvoljava.
4. Isprobaj nevažeće primere pojedinačno i poveži svaku grešku sa konkretnim ograničenjem.
5. U transakciji izbriši grupu umesto kontakta. Proveri da se brišu njena članstva, ali ne i kontakti, pa uradi `ROLLBACK`.
6. Objasni zašto `contact_groups` koristi složeni PK umesto posebnog ID-ja za članstvo.
7. Da li dva FK-a u `contact_groups` zahtevaju da svaki kontakt i svaka grupa imaju najmanje jedno članstvo? Obrazloži.

## Provera razumevanja

1. Zašto se `contacts` i `groups` kreiraju pre `contact_groups`?
2. Koju razliku prave `IDENTITY` i `PRIMARY KEY`?
3. Šta sprečava ponavljanje istog para u `contact_groups`, a šta dopušta ponavljanje pojedinačnih ID-jeva?
4. Zašto PostgreSQL-u nije potrebno SQLite podešavanje `PRAGMA foreign_keys`?
5. Koje redove briše `ON DELETE CASCADE` kada se obriše kontakt?
6. Šta se dešava ako strani ključ pokazuje na kontakt koji ne postoji?
7. Zašto ova šema može imati više kontakata bez telefona?
8. Zašto `ROLLBACK` koristimo za bezbednu probu brisanja i šta ne može da vrati?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `CREATE TABLE`](https://www.postgresql.org/docs/19/sql-createtable.html)
- [PostgreSQL 19 — Constraints](https://www.postgresql.org/docs/19/ddl-constraints.html)
- [PostgreSQL 19 — Information Schema `columns`](https://www.postgresql.org/docs/19/infoschema-columns.html)
- [PostgreSQL 19 — System Catalog `pg_constraint`](https://www.postgresql.org/docs/19/catalog-pg-constraint.html)
- [SQLite izvorna lekcija: `CREATE TABLE`, drugi deo](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/03_sqlite_create_table_statement_part_2.md)
- [PostgreSQL ograničenja u ovoj oblasti](./01_postgresql_constraints.md)
- [Prvi deo PostgreSQL lekcije o `CREATE TABLE`](./02_postgresql_create_table_statement_part_1.md)
