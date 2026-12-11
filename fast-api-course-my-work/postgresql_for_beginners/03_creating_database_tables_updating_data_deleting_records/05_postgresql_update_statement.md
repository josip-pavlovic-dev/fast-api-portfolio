# 05 — PostgreSQL `UPDATE`

## Cilj lekcije

`UPDATE` menja vrednosti u postojećim redovima. U ovoj lekciji ćemo bezbedno promeniti kontakt, proveriti pogođene redove, menjati više kolona i više redova i videti kako PostgreSQL ograničenja i transakcije utiču na promenu.

Koristićemo privremenu tabelu u namenskoj bazi `sql_learning`, a ne `chinook_postgresql_practice` ili bazu aplikacije. `UPDATE` bez odgovarajućeg uslova može izmeniti celu tabelu, zato ćemo pre promene pregledati ciljne redove i iskoristiti `RETURNING`.

## Priprema probne tabele

Primer prati model `contacts` iz [lekcije o `CREATE TABLE`](./03_postgresql_create_table_statement_part_2.md), ali je samostalan: skripta za ovu lekciju sama kreira privremenu tabelu i probne kontakte. Poveži se na PostgreSQL 19 port `5433`, bazu `sql_learning`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md).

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

INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Johnny', 'Cash', 'johnny.cash@example.test', '+12025550101'),
    ('Jane', 'Doe', 'jane.doe@example.test', '+12025550102');
```

Probna tabela je `TEMP`, pa ne menja trajnu šemu. Skripta koristi nov psql proces; zatvaranjem konekcije privremena tabela i njeni redovi nestaju.

## Osnovni oblik `UPDATE`

```sql
UPDATE table_name
SET column_name = expression
WHERE condition
RETURNING column_name, ...;
```

`UPDATE` bira tabelu, `SET` navodi nove vrednosti, a `WHERE` određuje koje postojeće redove treba menjati. `RETURNING` je opcioni PostgreSQL dodatak koji vraća vrednosti izmenjenih redova i olakšava proveru ishoda.

Prvo pregledaj Jane-in postojeći red pomoću jedinstvenog email-a:

```sql
SELECT contact_id, first_name, last_name, email
FROM contacts
WHERE email = 'jane.doe@example.test';
```

Pošto je `email` jedinstven u ovoj šemi, ovaj uslov može pogoditi najviše jedan red. Zatim izmeni prezime i prikaži novi red:

```sql
UPDATE contacts
SET last_name = 'Johnson'
WHERE email = 'jane.doe@example.test'
RETURNING contact_id, first_name, last_name, email;
```

`UPDATE` menja postojeći red; ne dodaje novi. `RETURNING` vraća novu vrednost prezimena, pa nije potrebno zasebno pogađati ID koji je dodeljen u toj sesiji.

## Zašto je `WHERE` važan?

Uslov `WHERE email = 'jane.doe@example.test'` ograničava izmenu na kontakt sa tim email-om. Ako izostaviš `WHERE`, naredba menja **svaki red** u tabeli:

```sql
-- OPASAN PRIMER: menja prezime svakog kontakta u ciljnoj tabeli.
UPDATE contacts
SET last_name = 'Johnson';
```

PostgreSQL neće tražiti dodatnu potvrdu. Pre stvarne izmene pokreni `SELECT` sa istim `WHERE` uslovom i proveri tačne redove, njihove identifikatore i koliko ih ima. Kada očekuješ jedan red, uslov koristi primarni ključ ili drugo jedinstveno pravilo. `WHERE last_name = 'Doe'` može, na primer, odgovarati većem broju kontakata.

Ako `WHERE` ne pronađe red, PostgreSQL ne prijavljuje grešku samo zato što je rezultat prazan: komanda prikazuje `UPDATE 0`, a `RETURNING` ne vraća redove. Proveri uslov i identifikator umesto da pretpostaviš da je promena uspela.

## Menjaj više kolona ili više redova

Jednom `UPDATE` naredbom možeš dodeliti nove vrednosti većem broju kolona:

```sql
UPDATE contacts
SET first_name = 'Jane',
    last_name = 'Johnson'
WHERE email = 'jane.doe@example.test'
RETURNING contact_id, first_name, last_name, email;
```

Dodele u `SET` delu razdvajaju se zarezima. Izrazi sa desne strane računaju se na osnovu vrednosti reda pre izmene, a ne kao niz uzastopnih naredbi. Ako menjaš više polja čije nove vrednosti zavise jedna od druge, napiši izraz tako da jasno koristi željene početne vrednosti.

Uslov može namerno odgovarati većem broju redova. Na primer, ispravljanje domena email-a može se primeniti svima koji ga koriste:

```sql
SELECT contact_id, email
FROM contacts
WHERE email LIKE '%@example.test';

UPDATE contacts
SET email = replace(email, '@example.test', '@new.example.test')
WHERE email LIKE '%@example.test'
RETURNING contact_id, email;
```

Prvi upit je pregled pre izmene; drugi koristi isti uslov. `replace()` obrađuje vrednost svake pogođene kolone. Proveri da nova vrednost neće prekršiti `UNIQUE` ili neko drugo ograničenje.

## Provera rezultata i broja redova

U `psql`-u PostgreSQL prikazuje komandni status kao `UPDATE n`, gde je `n` broj redova obuhvaćenih naredbom. Ovaj broj može uključiti red i kada je vrednost posle izmene ista kao ranije; zato sam broj nije dokaz da se sadržaj zaista promenio.

`RETURNING` prikazuje konkretne vrednosti pogođenih redova:

```sql
UPDATE contacts
SET last_name = 'Cash'
WHERE email = 'johnny.cash@example.test'
RETURNING contact_id, last_name;
```

Iako Johnny već ima prezime `Cash`, naredba pogodi jedan red i PostgreSQL prikazuje `UPDATE 1`. U PostgreSQL-u ne postoji SQLite `changes()` funkcija; u interaktivnom radu koristi komandni status i, kada treba proveriti vrednosti, `RETURNING` ili naknadni `SELECT`.

## Transakcija za pažljivu izmenu

Kod važnijih promena možeš pregledati cilj, izvršiti izmenu i proveriti rezultat unutar transakcije:

```sql
BEGIN;

SELECT contact_id, first_name, last_name
FROM contacts
WHERE email = 'jane.doe@example.test';

UPDATE contacts
SET last_name = 'Johnson'
WHERE email = 'jane.doe@example.test'
RETURNING contact_id, first_name, last_name;

ROLLBACK;
```

Ovde `ROLLBACK` namerno vraća probnu izmenu. Kada si u stvarnom radu proverio da je promenjen pravi red i da su vrednosti ispravne, izaberi `COMMIT` umesto `ROLLBACK` da potvrdiš promenu. To su alternativni završeci iste transakcije. `ROLLBACK` ne može da poništi ranije potvrđeni `COMMIT`.

Ako `UPDATE` prekrši ograničenje, naredba ne ostavlja samo deo svojih izmena. U eksplicitnoj transakciji greška stavlja celu transakciju u neuspešno stanje; pre nastavka uradi `ROLLBACK`. Ograničenja `UNIQUE`, `NOT NULL`, `CHECK` i FK važe i za izmenjene vrednosti, kao što je objašnjeno u [lekciji o ograničenjima](./01_postgresql_constraints.md).

## Ivični slučajevi za proveru

Sledeće naredbe namerno treba da budu odbijene kada se izvrše pojedinačno nad probnim podacima:

```sql
-- Jane pokušava da preuzme email koji već pripada Johnny-ju: UNIQUE greška.
UPDATE contacts
SET email = 'johnny.cash@example.test'
WHERE email = 'jane.doe@example.test';

-- NOT NULL greška.
UPDATE contacts
SET first_name = NULL
WHERE email = 'jane.doe@example.test';
```

Nemoj uklanjati ograničenje samo da bi upit prošao. Prvo utvrdi poslovno značenje konflikta i proveri stanje reda nakon očekivane greške. U [SQL vežbi](../sql/03_creating_database_tables_updating_data_deleting_records/05_postgresql_update_statement.sql) je konfliktni `UNIQUE` primer komentarisan; izvrši ga samostalno tek posle pripreme probnih kontakata.

## PostgreSQL i SQLite: razlike u ovoj lekciji

| Tema                       | SQLite                                                                      | PostgreSQL                                                                                                    |
| -------------------------- | --------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| Osnovni oblik              | `UPDATE table SET ... WHERE ...`                                            | Isti osnovni oblik; PostgreSQL podržava i `RETURNING` izmenjenih redova.                                      |
| Izostavljen `WHERE`        | Menja sve redove; nema automatske potvrde.                                  | Isto: menja sve redove i ne traži potvrdu.                                                                    |
| Broj izmenjenih redova     | `changes()` vraća broj redova izmenjenih poslednjom DML naredbom.           | `psql` prikazuje `UPDATE n`; `RETURNING` daje vrednosti pogođenih redova.                                     |
| Ista nova i stara vrednost | SQLite može brojati red koji je obuhvaćen i kada je vrednost ista.          | PostgreSQL takođe može prikazati `UPDATE 1` kada je ciljni red pogođen, čak i ako je dodeljena ista vrednost. |
| Ograničenja                | Proveravaju se pri promeni; FK proveru treba uključiti na SQLite konekciji. | Ograničenja se proveravaju pri promeni, a FK se podrazumevano sprovodi.                                       |
| Transakcija                | `BEGIN`/`COMMIT` ili `BEGIN`/`ROLLBACK`.                                    | Isti koncept; posle greške u eksplicitnoj transakciji uradi `ROLLBACK` pre nastavka.                          |

Prenosivi principi su precizan `WHERE`, provera ciljanih redova, razumevanje efekta `SET` izraza, ograničenja integriteta i svesno potvrđivanje transakcije. PostgreSQL komandni status, `RETURNING` i SQLite `changes()` su različiti načini prikaza rezultata.

## Vežbe za samostalnu proveru

Pokreni [05_postgresql_update_statement.sql](../sql/03_creating_database_tables_updating_data_deleting_records/05_postgresql_update_statement.sql) u novoj sesiji PostgreSQL 19 baze `sql_learning` na portu `5433`.

1. Pregledaj Jane-in kontakt pomoću `SELECT`, pa promeni prezime sa `UPDATE ... WHERE ... RETURNING`.
2. Ponovi istu vrednost i uporedi komandni status sa vrednostima koje vraća `RETURNING`.
3. Izmeni dve kolone jednom naredbom i potvrdi da je pogođen samo očekivani kontakt.
4. Upitom bez rezultata pronađi šta PostgreSQL prikazuje kada `WHERE` ne pogodi nijedan red.
5. U transakciji promeni prezime, proveri rezultat i uradi `ROLLBACK`. Potvrdi da se vratila stara vrednost.
6. Pre grupne izmene pokreni `SELECT` sa istim `WHERE` uslovom; proveri koliko email adresa će se promeniti.
7. Pokušaj da Jane dodeliš Johnny-jev email. Zabeleži ograničenje koje odbija promenu i potvrdi da email Jane ostaje neizmenjen.
8. Objasni zašto u PostgreSQL-u ne pozivaš SQLite `changes()` funkciju.

## Provera razumevanja

1. Šta određuju `SET` i `WHERE`?
2. Šta se dešava ako `WHERE` izostane ili ne pronađe nijedan red?
3. Zašto se pre izmene proverava `SELECT` sa istim `WHERE` uslovom?
4. Kako `RETURNING` pomaže pri proveri rezultata?
5. Zašto `UPDATE 1` ne dokazuje da se nova vrednost razlikovala od stare?
6. Šta se dešava ako nova email vrednost prekrši `UNIQUE`?
7. Kada koristiš `COMMIT`, a kada `ROLLBACK`?
8. Zašto se posle greške unutar eksplicitne PostgreSQL transakcije moraš vratiti u ispravno stanje pre nastavka?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `UPDATE`](https://www.postgresql.org/docs/19/sql-update.html)
- [PostgreSQL 19 — Returning Data from Modified Rows](https://www.postgresql.org/docs/19/dml-returning.html)
- [PostgreSQL 19 — Transactions](https://www.postgresql.org/docs/19/tutorial-transactions.html)
- [PostgreSQL ograničenja u ovoj oblasti](./01_postgresql_constraints.md)
- [SQLite izvorna lekcija o `UPDATE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/05_sqlite_UPDATE_statement.md)
- [PostgreSQL `INSERT INTO`](./04_postgresql_insert_into_table_statement.md)
