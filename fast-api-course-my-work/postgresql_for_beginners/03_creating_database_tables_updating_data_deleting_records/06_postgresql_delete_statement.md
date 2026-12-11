# 06 — PostgreSQL `DELETE`

## Cilj lekcije

`DELETE` uklanja postojeće redove iz tabele. U ovoj lekciji ćemo obrisati članstvo i grupu `Accounts`, proveriti šta se uklonilo i videti kako PostgreSQL `ON DELETE CASCADE` utiče na povezničke redove.

Brisanje može biti teško ili nemoguće vratiti nakon potvrde transakcije. Primeri zato koriste privremene tabele u bazi `sql_learning`, nikada `chinook_postgresql_practice` ili bazu aplikacije.

## Priprema probne šeme

Samostalna vežba pravi model iz [lekcije o `CREATE TABLE`](./03_postgresql_create_table_statement_part_2.md): `contacts`, `groups` i `contact_groups`. Poveži se na PostgreSQL 19 port `5433`, bazu `sql_learning`, prema [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). U skripti su sve tabele `TEMP` i nestaju po zatvaranju konekcije.

U modelu je `contact_groups` povezan sa obe roditeljske tabele preko stranih ključeva sa `ON DELETE CASCADE`. PostgreSQL proverava strane ključeve podrazumevano; za razliku od SQLite-a, ne uključuje se `PRAGMA foreign_keys`.

## Osnovni oblik naredbe

```sql
DELETE FROM table_name
WHERE condition
RETURNING column_name, ...;
```

`DELETE FROM` navodi tabelu iz koje se uklanjaju redovi, `WHERE` određuje koji redovi su cilj, a opcioni PostgreSQL `RETURNING` prikazuje vrednosti redova koji su obrisani. `DELETE` uklanja redove, ali ne uklanja definiciju tabele.

Pre brisanja grupe proveri tačno koji red odgovara uslovu:

```sql
SELECT group_id, name
FROM groups
WHERE name = 'Accounts';
```

Pošto je `name` jedinstven u našem modelu, uslov može pogoditi najviše jedan red. Zatim možeš obrisati grupu i videti obrisanu vrednost:

```sql
DELETE FROM groups
WHERE name = 'Accounts'
RETURNING group_id, name;
```

`RETURNING` je naročito koristan za proveru rezultata, jer prikazuje red koji upravo uklanjaš. U produkcionom radu ipak prvo uradi pregled pomoću `SELECT`-a i potvrdi da ciljaš pravi podatak.

## Zašto je `WHERE` presudan?

Ako izostaviš `WHERE`, naredba uklanja **sve redove** navedene tabele:

```sql
-- OPASAN PRIMER: briše svaki red iz groups.
DELETE FROM groups;
```

PostgreSQL neće tražiti dodatnu potvrdu. Pre stvarnog brisanja pokreni `SELECT` sa potpuno istim uslovom `WHERE`, proveri redove i, kada je moguće, proveri da li njihov broj odgovara očekivanju. Za jedan red ciljaj primarni ključ ili drugo jedinstveno polje.

Ako uslov ne pogodi nijedan red, to nije samo po sebi greška: psql prikazuje `DELETE 0`, a `RETURNING` ne vraća rezultat. Proveri uslov i stvarne vrednosti umesto da pretpostaviš da je red postojao.

## Brisanje članstva nije brisanje kontakta ili grupe

Red u `contact_groups` predstavlja vezu, ne sam kontakt ili grupu. Ako želiš da ukloniš samo Johnny-jevo članstvo u grupi `Accounts`, obriši odgovarajući red povezničke tabele:

```sql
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
```

Podupiti pronalaze stvarne ID vrednosti, pa primer ne pretpostavlja da su ID-jevi `1` i `2`. Ova naredba uklanja samo članstvo. Johnny i grupa `Accounts` ostaju u svojim tabelama.

## Kaskadno brisanje povezanih redova

Kada obrišeš roditeljsku grupu `Accounts`, strani ključ u `contact_groups` primenjuje `ON DELETE CASCADE` i uklanja članstva koja referenciraju tu grupu. Članstva sa grupom `Cash Flow`, ostale grupe i kontakti ostaju:

```sql
SELECT contact_id, group_id
FROM contact_groups
ORDER BY contact_id, group_id;

DELETE FROM groups
WHERE name = 'Accounts'
RETURNING group_id, name;

SELECT contact_id, group_id
FROM contact_groups
ORDER BY contact_id, group_id;

SELECT contact_id, first_name, last_name
FROM contacts
ORDER BY contact_id;
```

Pre brisanja primer ima tri članstva: Johnny–Cash Flow, Johnny–Accounts i Jane–Cash Flow. Posle brisanja `Accounts` ostaju dva članstva i oba kontakta. Kaskada briše redove iz pomoćne tabele; ne briše kontakte koji su bili članovi niti druge grupe.

`RETURNING` i komandni status `DELETE n` odnose se na redove direktno obrisane iz navedene tabele `groups`. Kaskadno obrisani redovi iz `contact_groups` nisu uključeni u taj broj i nisu vraćeni kroz roditeljski `RETURNING`. Ako treba da proveriš kaskadni efekat, pregledaj povezničku tabelu posebnim `SELECT`-om.

Kaskada zavisi od FK definicije i izabrane akcije. Ako je FK definisan sa podrazumevanim `NO ACTION`/`RESTRICT`, brisanje roditelja koji još ima zavisne redove može biti odbijeno; odluku o kaskadi donosiš pri modelovanju i možeš je pregledati u [lekciji o ograničenjima](./01_postgresql_constraints.md).

## Proveri brisanje transakcijom

Za probu kaskade u kontrolisanom okruženju možeš pregledati početno stanje, obrisati grupu, proveriti posledice i vratiti promenu:

```sql
BEGIN;

DELETE FROM groups
WHERE name = 'Accounts'
RETURNING group_id, name;

SELECT count(*) AS memberships_during_test
FROM contact_groups;

SELECT count(*) AS groups_during_test
FROM groups;

ROLLBACK;
```

U ovom primeru tokom transakcije ostaju dva članstva i jedna grupa. `ROLLBACK` vraća probno brisanje i kaskadno uklonjena članstva; nakon njega treba ponovo da postoje tri članstva i dve grupe. Ako bi rezultat bio očekivan za stvarnu poslovnu promenu, `COMMIT` bi potvrdio brisanje umesto vraćanja.

`COMMIT` i `ROLLBACK` su alternativni završeci iste transakcije. Kada naredba padne zbog ograničenja u eksplicitnoj transakciji, uradi `ROLLBACK` pre nastavka; ne pokušavaj da nastaviš u transakciji koja je u stanju greške.

## Proveri broj redova

U psql-i PostgreSQL prikazuje komandni status `DELETE n`; `n` je broj redova direktno obrisanih iz ciljne tabele. Ako se obriše jedan red grupe, komanda prikazuje `DELETE 1`, iako je FK kaskada možda obrisala dodatne redove iz druge tabele. PostgreSQL nema SQLite funkciju `changes()`; koristi komandni status, `RETURNING` i `SELECT` nad povezanim tabelama.

## `DELETE` nije `DROP TABLE`

```sql
DELETE FROM groups
WHERE name = 'Accounts';
```

Ova naredba uklanja odgovarajući red i ostavlja tabelu `groups` i njene kolone u šemi. `DROP TABLE groups` uklanja samu tabelu, njenu definiciju i podatke; tu operaciju ćemo obraditi u [sledećoj lekciji](./07_postgresql_drop_table_statement.md). Ne mešaj brisanje jednog ili više redova sa uklanjanjem objekta baze.

## PostgreSQL i SQLite: razlike u ovoj lekciji

| Tema                  | SQLite                                                                        | PostgreSQL                                                                |
| --------------------- | ----------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| Direktno brisanje     | `DELETE FROM ... WHERE ...`                                                   | Isti osnovni oblik; `RETURNING` može vratiti obrisane redove.             |
| Izostavljen `WHERE`   | Briše sve redove; nema automatske potvrde.                                    | Isto: briše sve redove u tabeli i ne traži potvrdu.                       |
| Kaskadni FK           | `ON DELETE CASCADE` radi kada je `PRAGMA foreign_keys` uključen na konekciji. | FK se proverava podrazumevano, a akcija prati definiciju FK ograničenja.  |
| Broj obrisanih redova | `changes()` broji direktno obrisane redove, ne kaskadne.                      | `DELETE n` broji direktne redove ciljne tabele; proveri kaskadu odvojeno. |
| Transakcija           | `BEGIN` pa `COMMIT` ili `ROLLBACK`.                                           | Isti princip; posle greške eksplicitnu transakciju vrati sa `ROLLBACK`.   |
| Brisanje veze         | Obriši red iz povezničke tabele.                                              | Isto; kontakt i grupa ostaju ako brišeš samo red članstva.                |

Prenosivo znanje je razlika između brisanja reda i tabele, precizan uslov, posledice FK akcija i provera unutar transakcije. SQLite `PRAGMA`, `changes()` i PostgreSQL komandni status/`RETURNING` su razlike alata i sistema.

## Vežbe za samostalnu proveru

Pokreni [06_postgresql_delete_statement.sql](../sql/03_creating_database_tables_updating_data_deleting_records/06_postgresql_delete_statement.sql) u novoj sesiji PostgreSQL 19 baze `sql_learning` na portu `5433`.

1. Pregledaj grupu `Accounts` i sva članstva pre brisanja.
2. Obriši Johnny-jevo članstvo u `Accounts` i potvrdi da kontakt i grupa ostaju.
3. Ponovo napravi članstvo, pa obriši grupu `Accounts` unutar transakcije. Proveri direktno i kaskadno obrisane redove i uradi `ROLLBACK`.
4. Obriši grupu čiji naziv ne postoji. Objasni `DELETE 0` i prazan rezultat `RETURNING`.
5. Uporedi `DELETE n` sa brojem članstava uklonjenih kaskadom.
6. Objasni zašto `DELETE FROM groups` bez `WHERE` nije isto što i `DROP TABLE groups`.
7. U probnoj bazi isprobaj brisanje svih redova i odmah uradi `ROLLBACK`. Nikada to ne radi nad važnom bazom.

## Provera razumevanja

1. Koja je uloga `WHERE` u `DELETE` naredbi?
2. Šta PostgreSQL uradi kada nijedan red ne zadovolji uslov?
3. Koja je razlika između brisanja reda iz `contact_groups` i brisanja grupe iz `groups`?
4. Koje redove `ON DELETE CASCADE` briše kada se ukloni `Accounts`?
5. Zašto `DELETE 1` ne znači da je ukupno uklonjen samo jedan red u celoj povezanoj šemi?
6. Kako `RETURNING` pomaže pri proveri direktno obrisanih redova?
7. Zašto se kaskadno brisanje proverava odvojenim upitom?
8. Kada biraš `COMMIT`, a kada `ROLLBACK`?
9. Koja je razlika između `DELETE` i `DROP TABLE`?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `DELETE`](https://www.postgresql.org/docs/19/sql-delete.html)
- [PostgreSQL 19 — Returning Data from Modified Rows](https://www.postgresql.org/docs/19/dml-returning.html)
- [PostgreSQL 19 — Constraints](https://www.postgresql.org/docs/19/ddl-constraints.html)
- [PostgreSQL 19 — Transactions](https://www.postgresql.org/docs/19/tutorial-transactions.html)
- [SQLite izvorna lekcija o `DELETE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/06_sqlite_DELETE_statement.md)
- [PostgreSQL `UPDATE`](./05_postgresql_update_statement.md)
- [Sledeća PostgreSQL lekcija: `DROP TABLE`](./07_postgresql_drop_table_statement.md)
