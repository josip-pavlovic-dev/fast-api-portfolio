# 07 — PostgreSQL `DROP TABLE`

## Cilj lekcije

`DROP TABLE` uklanja tabelu, njene redove i objekte koji pripadaju toj tabeli. To je DDL naredba koja menja šemu, a ne naredba za brisanje pojedinačnih podataka. U ovoj lekciji razdvajamo `DROP TABLE` od `DELETE`, proučavamo zavisnosti stranih ključeva i proveravamo kako `RESTRICT`, `CASCADE`, `IF EXISTS` i transakcije utiču na uklanjanje tabele.

Vežba koristi PostgreSQL 19 na portu `5433` i bazu `sql_learning`. Primeri prave samo privremene tabele (`TEMP`), koje nestaju kada se zatvori konekcija. Nemoj pokretati destruktivne primere nad bazom `chinook_postgresql_practice` ili bazom aplikacije.

## Osnovni oblik naredbe

```sql
DROP TABLE [ IF EXISTS ] [ ONLY ] name [ * ] [, ...] [ CASCADE | RESTRICT ];
```

Za sada je dovoljan oblik sa jednom tabelom. `ONLY` i `*` odnose se na nasleđivanje tabela u PostgreSQL-u, što nije tema ove lekcije. Ako ne navedeš `CASCADE` ili `RESTRICT`, PostgreSQL podrazumeva `RESTRICT`:

```sql
DROP TABLE groups;
DROP TABLE groups RESTRICT;
DROP TABLE groups CASCADE;
DROP TABLE IF EXISTS groups;
```

Ovi primeri nisu bezbedni za nasumično izvršavanje: tabela `groups` u vežbi ima zavisnu tabelu `contact_groups`. Pokreni ih samo nad privremenom šemom pripremljenom u [pratećoj SQL vežbi](../sql/03_creating_database_tables_updating_data_deleting_records/07_postgresql_drop_table_statement.sql).

## Šta uklanja `DROP TABLE`?

`DROP TABLE groups` uklanja definiciju tabele `groups` i sve redove koji su bili u njoj. PostgreSQL uklanja i objekte koji pripadaju toj tabeli, kao što su njeni indeksi, ograničenja i okidači (triggers). Sama šema i baza ostaju, kao i nepovezane tabele.

| Naredba                         | Efekat                                                                         |
| ------------------------------- | ------------------------------------------------------------------------------ |
| `DELETE FROM groups WHERE ...;` | Uklanja redove koji odgovaraju uslovu, ali ostavlja tabelu i njenu definiciju. |
| `DELETE FROM groups;`           | Uklanja sve redove iz `groups`, ali tabela ostaje.                             |
| `DROP TABLE groups;`            | Uklanja tabelu `groups`, njene redove i objekte koji joj pripadaju.            |

`DROP TABLE` nema `WHERE` uslov. Ako želiš da ukloniš redove, koristi `DELETE` sa pažljivo proverenim uslovom; ako želiš da ukloniš samu tabelu, moraš razmotriti zavisne objekte i posledice po šemu.

## Zavisnosti, `RESTRICT` i `CASCADE`

U modelu iz [lekcije o `CREATE TABLE`](./03_postgresql_create_table_statement_part_2.md), strani ključ u tabeli `contact_groups` referencira `groups`. Tabela i strani ključ predstavljaju zavisnost: PostgreSQL ne može da ukloni roditeljsku tabelu dok taj strani ključ postoji, osim ako izričito ne odabereš šta da se desi sa zavisnim objektom.

Podrazumevani `RESTRICT` odbija uklanjanje roditeljske tabele dok postoje zavisni objekti:

```sql
DROP TABLE groups RESTRICT;
```

PostgreSQL prijavljuje da postoje objekti koji zavise od `groups` i ne uklanja tabelu. Izostavljanje reči `RESTRICT` ima isti rezultat, jer je to podrazumevano ponašanje.

`CASCADE` uklanja zavisne objekte zajedno sa ciljnom tabelom:

```sql
DROP TABLE groups CASCADE;
```

U našem modelu PostgreSQL uklanja tabelu `groups` i strani ključ `fk_contact_groups_group` koji je upućivao na nju. **Ne uklanja** tabelu `contact_groups` niti njene redove. Članstva zato ostaju, ali kolona `group_id` više nema taj strani ključ koji bi proveravao referencu. U drugim šemama `CASCADE` može ukloniti i druge zavisne objekte, na primer poglede (views), pa pre izvršavanja pregledaj sve posledice.

`ON DELETE CASCADE` u definiciji stranog ključa nije isto što i `DROP TABLE ... CASCADE`. Prvo je pravilo za brisanje roditeljskih **redova** pomoću `DELETE`; drugo je pravilo za uklanjanje **objekata šeme** i njihovih zavisnosti.

```mermaid
flowchart TD
    A["DELETE roditeljskog reda"] --> B{"FK ima ON DELETE CASCADE?"}
    B -->|Da| C["Brišu se odgovarajući zavisni redovi"]
    B -->|Ne| D["FK pravilo može odbiti brisanje"]
    E["DROP TABLE roditelj"] --> F{"Postoje zavisni objekti?"}
    F -->|RESTRICT, podrazumevano| G["Greška; tabela ostaje"]
    F -->|CASCADE| H["Uklanjaju se zavisni objekti, npr. FK"]
    H --> I["Zavisna tabela i njeni redovi ostaju"]
```

U ovoj vežbi `contact_groups` počinje sa tri reda. Posle `DROP TABLE groups CASCADE` ta tri reda ostaju, za razliku od [SQLite lekcije](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/07_sqlite_DROP_table_statement.md), gde SQLite pri uključenoj proveri stranih ključeva može prvo implicitno obrisati roditeljske redove i primeniti `ON DELETE CASCADE` na redove članstva.

## `IF EXISTS`

`IF EXISTS` sprečava grešku samo kada navedena tabela ne postoji:

```sql
DROP TABLE IF EXISTS groups;
```

Ako tabela ne postoji, PostgreSQL prikaže obaveštenje i preskoči uklanjanje. Ako tabela postoji, naredba je i dalje uklanja. `IF EXISTS` nije potvrda da je izabrana prava baza ili tabela i ne uklanja zavisnosti; bez `CASCADE`, postojeća zavisnost i dalje može dovesti do greške `RESTRICT`.

Koristi ovu opciju samo kada je moguće da ciljna tabela ne postoji, na primer pri čišćenju namenske probne šeme. Pre izvršavanja destruktivne naredbe proveri bazu, šemu i ime objekta.

## Transakcija i mogućnost vraćanja

PostgreSQL podržava `DROP TABLE` unutar eksplicitne transakcije. Dok je transakcija otvorena, možeš pregledati posledice i zatim poništiti uklanjanje:

```sql
BEGIN;

DROP TABLE groups CASCADE;

SELECT to_regclass('pg_temp.groups') AS groups_table;
SELECT count(*) AS memberships_remaining FROM contact_groups;

ROLLBACK;
```

Tokom transakcije `groups_table` je `NULL`, dok `contact_groups` i njena tri reda postoje. `ROLLBACK` vraća tabelu `groups`, njene redove i strani ključ koji je uklonjen kaskadno. Da se promena trajno potvrdi, koristio bi se `COMMIT` umesto `ROLLBACK`; nakon potvrde ova transakcija više ne može da je poništi.

Ako naredba ne uspe unutar eksplicitne transakcije, transakcija je u stanju greške. Izvrši `ROLLBACK` pre nastavka. Transakcija je korisna za kontrolisanu probu i grupisanje promena, ali nije rezervna kopija i ne štiti od kasnijeg gubitka podataka.

## Kako radi prateća SQL vežba?

Pokreni [07_postgresql_drop_table_statement.sql](../sql/03_creating_database_tables_updating_data_deleting_records/07_postgresql_drop_table_statement.sql) u novoj sesiji baze `sql_learning` na portu `5433`:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

Skripta priprema privremene tabele `contacts`, `groups` i `contact_groups`, zatim prikazuje njihove početne redove i ograničenja. Probaj zasebno komentarisanu naredbu `DROP TABLE groups RESTRICT` da vidiš očekivanu grešku zavisnosti; zbog greške se tabela ne uklanja. Skripta potom demonstrira `IF EXISTS` nad tabelom koja ne postoji i `DROP TABLE groups CASCADE` unutar transakcije, pa proverava stanje pre i posle `ROLLBACK`.

Očekivano stanje pre uklanjanja su dve grupe i tri reda članstva. Tokom kaskadnog uklanjanja tabela `groups` i strani ključ ka njoj nestaju, ali tabela `contact_groups` i sva tri reda ostaju. Posle `ROLLBACK` vraćaju se dve grupe i strani ključ. Zatvori sesiju da ukloniš sve privremene tabele; za ponovno pokretanje skripte otvori novu konekciju.

## PostgreSQL i SQLite: razlike u ovoj lekciji

| Tema                                     | SQLite                                                                                                   | PostgreSQL                                                                                                           |
| ---------------------------------------- | -------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| Podrazumevano ponašanje pri zavisnostima | Uklanjanje može uključiti implicitno brisanje redova i aktivirati FK akcije ako je provera uključena.    | Podrazumevano `RESTRICT` odbija uklanjanje ako postoje zavisni objekti.                                              |
| `CASCADE` pri uklanjanju tabele          | Uz uključene strane ključeve, implicitno brisanje može primeniti `ON DELETE CASCADE` na povezane redove. | Uklanja zavisne objekte šeme, kao što je FK ograničenje; zavisna tabela i njeni redovi ne nestaju samo zbog FK veze. |
| `IF EXISTS`                              | Preskače grešku kada tabela ne postoji, ali ne proverava da li je postojeća tabela bezbedna za brisanje. | Isto osnovno značenje; ne uklanja zavisnosti niti štiti od pogrešnog postojećeg cilja.                               |
| Transakcija                              | `DROP TABLE` može biti deo transakcije i poništen sa `ROLLBACK`.                                         | `DROP TABLE` može biti deo transakcije; `ROLLBACK` vraća uklonjenu tabelu i zavisne objekte.                         |
| CLI provera šeme                         | SQLite CLI ima dot-komande kao što su `.tables` i `.schema`.                                             | U `psql` se koriste meta-komande kao `\dt` i `\d`; one nisu SQL naredbe.                                             |

Prenosivo znanje je razlika između DML brisanja redova i DDL uklanjanja tabele, kao i potreba da se pre destruktivne izmene provere zavisnosti. Tačno značenje kaskadnog uklanjanja i oblici provere šeme zavise od sistema.

## Vežbe za samostalnu proveru

Pokreni svaku probu isključivo u novoj PostgreSQL 19 sesiji baze `sql_learning` na portu `5433`.

1. Pregledaj dve grupe, tri reda u `contact_groups` i oba strana ključa pre brisanja.
2. Posle pripreme probaj `DROP TABLE groups RESTRICT`. Pročitaj grešku i potvrdi da su tabela i podaci ostali.
3. Izvrši `DROP TABLE IF EXISTS` nad nepostojećom privremenom tabelom. Objasni šta ova opcija sprečava, a šta ne.
4. Izvrši `DROP TABLE groups CASCADE` u transakciji. Proveri da li je `contact_groups` ostao, koliko redova ima i koji strani ključevi su preostali.
5. Uradi `ROLLBACK`, pa potvrdi da su vraćeni tabela `groups`, njena dva reda i strani ključ prema njoj.
6. Objasni zašto tri reda članstva ostaju pri PostgreSQL `DROP TABLE ... CASCADE`, iako strani ključ ima `ON DELETE CASCADE`.
7. Uporedi ovu vežbu sa SQLite primerom i navedi razliku između kaskadnog brisanja redova i kaskadnog uklanjanja objekata.
8. Objasni zašto `IF EXISTS` i `CASCADE` nisu zamena za proveru baze, ciljne tabele i zavisnosti.

## Provera razumevanja

1. Koja je razlika između `DELETE FROM groups` i `DROP TABLE groups`?
2. Šta PostgreSQL podrazumeva kada izostaviš `RESTRICT` i `CASCADE`?
3. Šta se uklanja naredbom `DROP TABLE groups CASCADE` u modelu sa `contact_groups`?
4. Da li `ON DELETE CASCADE` automatski briše redove iz zavisne tabele kada se uklanja cela tabela? Zašto?
5. Šta `IF EXISTS` radi kada tabela ne postoji i šta ne garantuje?
6. Kako `ROLLBACK` vraća tabelu i zavisni strani ključ tokom kontrolisane vežbe?
7. Zašto `CASCADE` treba koristiti oprezno u trajnoj bazi?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `DROP TABLE`](https://www.postgresql.org/docs/19/sql-droptable.html)
- [PostgreSQL 19 — Tracking Dependencies](https://www.postgresql.org/docs/19/ddl-depend.html)
- [PostgreSQL 19 — Foreign Keys](https://www.postgresql.org/docs/19/ddl-constraints.html#DDL-CONSTRAINTS-FK)
- [PostgreSQL 19 — Transactions](https://www.postgresql.org/docs/19/tutorial-transactions.html)
- [SQLite — `DROP TABLE`](https://www.sqlite.org/lang_droptable.html)
- [Izvorna SQLite lekcija o `DROP TABLE`](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/07_sqlite_DROP_table_statement.md)

## Povezanost sa SQLAlchemy 2.0

SQLAlchemy `Session.delete(obj)` označava ORM objekat za brisanje reda; ne uklanja tabelu iz šeme. SQLAlchemy Core operacije `Table.drop()` i `MetaData.drop_all()` emituju DDL, pa važe pravila baze koja se koristi: PostgreSQL i dalje proverava zavisnosti, a `CASCADE` ne znači isto što i `ON DELETE CASCADE`.

`MetaData.drop_all()` može obuhvatiti više registrovanih tabela, zato ga koristi samo nad namenskom probnom bazom ili šemom. U aplikacijama se trajne promene šeme obično vode kroz migracije, na primer Alembic. Oblast 03 nema zasebne SQLAlchemy vežbe; ovaj odeljak služi samo da poveže pojam sa ORM radom.
