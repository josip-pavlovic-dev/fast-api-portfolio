# 04 — PostgreSQL `INSERT INTO`

## Cilj lekcije

U ovoj lekciji dodajemo redove u `contacts`, `groups` i `contact_groups`, koje smo napravili u [prethodnoj lekciji o `CREATE TABLE`](./03_postgresql_create_table_statement_part_2.md). Naučićeš da eksplicitno navedeš kolone, uneseš jedan ili više redova, izostaviš vrednost koja ima podrazumevano ili opciono ponašanje i proveriš rezultat.

`INSERT` menja podatke. Vežbe zato rade nad privremenim tabelama u `sql_learning`, a ne nad `chinook_postgresql_practice` ili bazom aplikacije. U ovoj oblasti nema SQLAlchemy materijala.

## Osnovni oblik `INSERT`

Najjasniji oblik naredbe navodi tabelu, ciljne kolone i odgovarajuće vrednosti:

```sql
INSERT INTO table_name (column_a, column_b)
VALUES (value_a, value_b);
```

Vrednosti se uparuju sa kolonama po poziciji: prva vrednost pripada prvoj koloni, druga drugoj i tako dalje. Broj izraza mora odgovarati broju navedenih kolona, a svaka vrednost mora moći da se pretvori u tip ciljne kolone i zadovolji ograničenja tabele.

Uobičajeno je da uvek navedeš listu kolona:

```sql
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES ('Ana', 'Anic', 'ana@example.test', '+381601234567');
```

Lista kolona ne mora pratiti redosled u kom su kolone definisane u tabeli. Ona čini nameru jasnom i štiti naredbu od promene redosleda kolona u šemi. U primeru izostavljamo `contact_id`: PostgreSQL ga generiše jer je definisan kao `GENERATED ALWAYS AS IDENTITY`.

Izostavljanje liste kolona je dozvoljeno, ali tada naredba mora dati vrednost za svaku ciljnu kolonu redom, uključujući odgovarajuću upotrebu `DEFAULT` za identitet i ostale podrazumevane vrednosti. Takav kod se lako pokvari kada se šema promeni, zato ga za obične unose izbegavaj.

## Tekst, brojevi, navodnici i `NULL`

Tekstualne vrednosti pišu se u jednostrukim navodnicima, na primer `'Ana'`; brojevi se obično pišu bez navodnika, na primer `42`. SQL vrednost odsutnosti je ključna reč `NULL`, bez navodnika. `NULL` nije isto što i prazan tekst `''` ili tekst `'NULL'`.

Ako tekst sadrži jednostruki navodnik, u SQL literal-u udvostruči ga: `'O''Brien'`. Dvostruki navodnici služe za identifikatore, poput `"column_name"`, ne za uobičajene tekstualne vrednosti. Kada vrednosti stižu iz aplikacije, treba ih slati kao parametre umesto spajanjem u SQL tekst; u ovoj lekciji ostajemo na samostalnim SQL primerima.

## Unesi jedan red i saznaj generisani ID

PostgreSQL podržava `RETURNING`, kojim `INSERT` može vratiti kolone upravo ubačenih redova:

```sql
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES ('Johnny', 'Cash', 'johnny.cash@example.test', '+12025550101')
RETURNING contact_id, email;
```

Rezultat prikazuje stvarno generisani `contact_id` i email novog kontakta. To je pouzdanije nego pretpostaviti da će ID biti `1` ili da su ID-jevi uzastopni. Identitet koristi sekvencu; vrednosti sekvence se ne vraćaju unazad pri `ROLLBACK`-u i zato mogu imati praznine. Ne računaj ID-jeve ručno i ne očekuj da budu neprekinuti.

U PostgreSQL-u za ovu svrhu koristi `RETURNING`; SQLite funkcija `last_insert_rowid()` nije PostgreSQL funkcija. PostgreSQL `RETURNING` ne zavisi od SQLite verzijske granice 3.35.0.

## Unesi više redova

Jedna `INSERT` naredba može dodati više redova:

```sql
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES
    ('Jane', 'Doe', 'jane.doe@example.test', '+12025550102'),
    ('Toni', 'Ivic', 'toni@example.test', NULL)
RETURNING contact_id, email, phone;
```

Svaki red u `VALUES` mora imati isti broj vrednosti, u istom redosledu kao ciljna lista kolona. `NULL` za Toni-ja je dozvoljen jer je `phone` opcion u definiciji tabele. Prazan tekst `''` bio bi druga, prisutna tekstualna vrednost.

Ako jedan red u višerednom `INSERT`-u prekrši ograničenje, PostgreSQL odbija celu tu naredbu: ne ostavlja samo njen prvi ispravan red ubačen. U režimu autocommit-a prethodne, zasebno potvrđene naredbe ostaju sačuvane. Unutar eksplicitne transakcije neuspeh stavlja transakciju u nevažeće stanje dok ne izvršiš `ROLLBACK` ili se vratiš na odgovarajući savepoint.

## Izostavljena kolona, `DEFAULT` i `NULL`

Kada kolonu izostaviš iz ciljne liste, PostgreSQL koristi njen `DEFAULT`, ako je definisan; ako nije, pokušava da upiše `NULL`. Zatim se proveravaju ograničenja: izostavljena obavezna kolona bez podrazumevane vrednosti zato obično izaziva grešku `NOT NULL`.

U tabeli iz prethodne lekcije `phone` je opcioni i nema podrazumevanu vrednost:

```sql
INSERT INTO contacts (first_name, last_name, email)
VALUES ('Morgan', 'Lee', 'morgan.lee@example.test')
RETURNING contact_id, email, phone;
```

Izostavljeni `phone` dobija `NULL`. Isto možeš napisati eksplicitno:

```sql
INSERT INTO contacts (first_name, last_name, email, phone)
VALUES ('Toni', 'Ivic', 'toni@example.test', NULL);
```

`DEFAULT` je drugačiji od `NULL`: njime tražiš da se primeni podrazumevani izraz kolone. U samostalnom primeru:

```sql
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
```

Prvi unos traži podrazumevane vrednosti za sve kolone; drugi ih traži za izostavljene kolone i eksplicitno koristi `DEFAULT` za `status`. Oba reda dobijaju status `pending`, trenutni vremenski zapis i generisani `demo_id`. Eksplicitni `NULL` ne pokreće `DEFAULT`: `INSERT INTO lesson04_default_demo (status) VALUES (NULL)` bio bi odbijen jer je `status` `NOT NULL`.

## Dodaj grupe i članstva

Dodaj više grupa jednom naredbom:

```sql
INSERT INTO groups (name)
VALUES ('Cash Flow'), ('Accounts')
RETURNING group_id, name;
```

Svaki red u `contact_groups` mora referencirati postojeći kontakt i grupu. Nemoj pretpostaviti unapred generisane ID brojeve; umesto toga, pronađi ih preko jedinstvenih email adresa i naziva grupa:

```sql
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
```

Ovo koristi oblik `INSERT ... SELECT`: izabrani redovi upita postaju redovi koje umećemo. PostgreSQL proverava strane ključeve i složeni primarni ključ pre prihvatanja unosa. Ako kontakt ili grupa ne postoje, strani ključ odbija odgovarajuću naredbu; ako se isti par ponovi, odbija ga složeni `PRIMARY KEY`.

Pročitaj članstva i njihove nazive:

```sql
SELECT
    contact.first_name,
    contact.last_name,
    contact_group.name AS group_name
FROM contact_groups AS membership
JOIN contacts AS contact
    USING (contact_id)
JOIN groups AS contact_group
    USING (group_id)
ORDER BY contact.contact_id, contact_group.group_id;
```

Provera `SELECT`-om je važna zato što uspešno izvršena naredba potvrđuje samo da je PostgreSQL prihvatio unos; pregled rezultata potvrđuje da redovi predstavljaju očekivane kontakte, grupe i članstva.

## Očekivane greške za samostalno testiranje

Svaki primer pokreni pojedinačno, nakon pripreme tabela i validnih testnih redova. Uparena [SQL skripta](../sql/03_creating_database_tables_updating_data_deleting_records/04_postgresql_insert_into_table_statement.sql) ostavlja ih komentarisane:

| Pokušaj                                                  | Očekivano pravilo                        |
| -------------------------------------------------------- | ---------------------------------------- |
| Unos već postojećeg email-a                              | `UNIQUE` ograničenje email-a             |
| Unos već postojećeg telefona                             | `UNIQUE` ograničenje telefona            |
| Unos istog para kontakta i grupe                         | Složeni `PRIMARY KEY` u `contact_groups` |
| Referenca na nepostojeći kontakt ili grupu               | `FOREIGN KEY`                            |
| Izostavljanje obaveznog email-a ili unos `NULL` za njega | `NOT NULL`                               |
| Tekst duži od `varchar(80)` za naziv grupe               | PostgreSQL ograničenje dužine tipa       |

Ograničenja su detaljno obrađena u [lekciji 01](./01_postgresql_constraints.md). Kod testa sa višerednim unosom obrati pažnju da li je cela naredba poništena; ne proveravaj samo poruku greške.

## SQLite i PostgreSQL: razlike u ovoj lekciji

| Tema             | SQLite                                                                                      | PostgreSQL                                                                                                  |
| ---------------- | ------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Generisani ključ | U prethodnom modelu `INTEGER PRIMARY KEY` koristi SQLite `rowid`.                           | Izostavljena `IDENTITY` kolona dobija vrednost iz PostgreSQL sekvence; `RETURNING` prikazuje generisani ID. |
| Opciono polje    | Izostavljena opciona kolona bez `DEFAULT` dobija `NULL`.                                    | Isto osnovno pravilo: koristi se `DEFAULT`, a ako ga nema — `NULL`, uz naknadnu proveru ograničenja.        |
| Više redova      | `VALUES (...), (...)` unosi više redova jednom naredbom.                                    | Ista osnovna sintaksa; ako unos prekrši ograničenje, cela naredba se odbija.                                |
| Provera FK-a     | Mora biti uključena preko `PRAGMA foreign_keys` na konekciji.                               | PostgreSQL proverava FK bez dodatne postavke.                                                               |
| Povrat ID-ja     | SQLite 3.35+ podržava `RETURNING`; alternativa je `last_insert_rowid()` na istoj konekciji. | Koristi `RETURNING`; `last_insert_rowid()` nije dostupna PostgreSQL funkcija.                               |
| Dužina teksta    | SQLite `VARCHAR(n)` u običnoj tabeli sam ne sprovodi dužinu.                                | PostgreSQL `varchar(n)` odbija tekst duži od definisane granice.                                            |

Prenosivo znanje je usklađivanje liste kolona i vrednosti, razlikovanje `NULL` od `DEFAULT`, primena ograničenja i provera unetih redova. PostgreSQL sekvence i `RETURNING`, SQLite `rowid` i podešavanje `PRAGMA` razlike su koje treba prepoznati kada prenosiš primer.

## Vežbe za samostalnu proveru

Pokreni [04_postgresql_insert_into_table_statement.sql](../sql/03_creating_database_tables_updating_data_deleting_records/04_postgresql_insert_into_table_statement.sql) u novoj sesiji PostgreSQL 19 baze `sql_learning` na portu `5433`.

1. Unesi jedan kontakt sa eksplicitnim listama kolona i pročitaj njegov `contact_id` kroz `RETURNING`.
2. Unesi više kontakata u jednoj naredbi; jedan neka ima eksplicitni `NULL`, a kod drugog izostavi opcionu kolonu `phone`. Uporedi rezultate.
3. Izostavi obavezni `email` i objasni razliku između greške tipa i greške ograničenja.
4. Unesi više grupa u jednoj naredbi, pa poveži kontakte i grupe preko upita umesto pretpostavljenih ID vrednosti.
5. U `lesson04_default_demo` uporedi izostavljene kolone, `DEFAULT` i eksplicitni `NULL`.
6. Napravi višередни unos u kom drugi red krši `UNIQUE`; proveri da nije ubačen ni prvi red te iste naredbe.
7. Pokušaj da uneseš naziv grupe duži od 80 karaktera i objasni zašto ga PostgreSQL odbija.

## Provera razumevanja

1. Zašto se preporučuje eksplicitna lista kolona u `INSERT` naredbi?
2. Kako se povezuju kolone u listi i vrednosti u `VALUES`?
3. Šta dobija izostavljena kolona sa `DEFAULT`, a šta ona bez njega?
4. Zašto `NULL` ne pokreće podrazumevanu vrednost?
5. Kako `RETURNING` pomaže pri radu sa generisanim identifikatorima?
6. Zašto ID vrednosti generisane sekvencom ne treba tretirati kao neprekinut niz?
7. Kako se mogu umetnuti redovi u pomoćnu tabelu bez pretpostavke o konkretnim ID brojevima?
8. Šta se dešava ako jedan red u višerednom `INSERT`-u prekrši ograničenje?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `INSERT`](https://www.postgresql.org/docs/19/sql-insert.html)
- [PostgreSQL 19 — Returning Data from Modified Rows](https://www.postgresql.org/docs/19/dml-returning.html)
- [PostgreSQL 19 — Constraints](https://www.postgresql.org/docs/19/ddl-constraints.html)
- [SQLite: `INSERT`](https://www.sqlite.org/lang_insert.html)
- [SQLite izvorna lekcija o `INSERT INTO`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/04_sqlite_INSERT_INTO_table_statement.md)
- [PostgreSQL `CREATE TABLE`, drugi deo](./03_postgresql_create_table_statement_part_2.md)
