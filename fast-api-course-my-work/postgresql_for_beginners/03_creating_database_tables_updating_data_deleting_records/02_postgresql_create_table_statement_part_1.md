# 02 — PostgreSQL `CREATE TABLE` i planiranje modela (1. deo)

## Cilj lekcije

U prvom delu učimo kako da osmislimo relacijski model pre nego što napišemo kompletne `CREATE TABLE` naredbe. Upoznaćeš osnovni oblik naredbe, razliku između baze i šeme u PostgreSQL-u, privremene tabele i nekoliko važnih razlika u odnosu na SQLite.

Primer adresara koristi tri tabele: `contacts`, `groups` i `contact_groups`. Ovaj deo definiše šta one predstavljaju i kako su povezane; u [drugom delu](./03_postgresql_create_table_statement_part_2.md) napravićemo njihove PostgreSQL definicije i proveriti ključeve. Detaljno značenje ograničenja kao što su `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE` i `NOT NULL` obrađeno je u [prethodnoj lekciji](./01_postgresql_constraints.md).

## Šta radi `CREATE TABLE`?

`CREATE TABLE` je naredba jezika za definisanje podataka (`DDL`, Data Definition Language) koja registruje novu tabelu u šemi baze. Njome definišemo ime tabele, kolone, tip svake kolone i po potrebi ograničenja. Kreiranje strukture ne ubacuje redove — podaci se dodaju posebnim `INSERT` naredbama.

Pre pisanja DDL-a odgovori na nekoliko pitanja: šta predstavlja jedan red, koje vrednosti red sadrži, šta ga jedinstveno identifikuje, koje vrednosti smeju nedostajati i kako se red povezuje sa redovima u drugim tabelama. Dobro planiranje smanjuje kasnije izmene šeme i potrebu za premeštanjem već unetih podataka.

## Osnovni oblik naredbe

Sledeći obrazac prikazuje čest podskup PostgreSQL sintakse za početne tabele; uglaste zagrade označavaju opcione delove objašnjenja i ne unose se doslovno u SQL:

```sql
CREATE [TEMP | TEMPORARY] TABLE [IF NOT EXISTS] [schema_name.]table_name (
    column_name data_type [column_constraint ...],
    column_name data_type [column_constraint ...],
    [table_constraint ...]
);
```

`CREATE TABLE` započinje definiciju, `TEMP` ili `TEMPORARY` označava privremenu tabelu, a `IF NOT EXISTS` menja ponašanje kada objekat istog imena već postoji. Kvalifikacija `schema_name.` određuje šemu, dok svaka definicija kolone navodi ime i tip, a zatim može navesti ograničenja. Ograničenja na nivou tabele pišu se posle definicija kolona i korisna su, na primer, kada `PRIMARY KEY` ili `UNIQUE` obuhvata više kolona.

```sql
CREATE TEMP TABLE lesson02_reading_notes (
    note_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title varchar(160) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
```

Ovaj primer pravi privremenu tabelu sa identifikatorom, naslovom i vremenom kreiranja. `bigint`, `varchar(160)` i `timestamptz` su tipovi kolona; detalje o izboru tipova pogledaj u [lekciji o PostgreSQL tipovima podataka](../02_retriving_data_and_manipulating_data/08_postgresql_data_types.md). `GENERATED ... AS IDENTITY` traži da PostgreSQL automatski dodeljuje vrednost identifikatoru, a `PRIMARY KEY`, `NOT NULL` i `DEFAULT` izražavaju pravila koja su detaljnije objašnjena u prethodnoj lekciji.

Obrati pažnju da automatsko dodeljivanje vrednosti i jedinstvenost nisu ista osobina: identitet generiše vrednosti, dok je `PRIMARY KEY` deklarisano pravilo jedinstvenosti i obaveznosti. U PostgreSQL-u `bigint PRIMARY KEY` sam po sebi ne generiše brojeve; za to je potrebna `IDENTITY` kolona ili drugi eksplicitno izabran generator.

## Imena tabela i kolona

Koristi imena koja jasno opisuju podatak i drži se jednog stila, na primer `contacts`, `contact_groups`, `created_at` i `contact_id`. Izbegavaj ključne reči kao imena i nepotrebne razmake ili interpunkciju; takvi nazivi često zahtevaju navodnike i otežavaju čitanje upita.

PostgreSQL pretvara necitirane identifikatore u mala slova. Zbog toga se `CREATE TABLE Contacts (...)` i `CREATE TABLE contacts (...)` odnose na isto necitirano ime `contacts`, dok `"Contacts"` pod navodnicima čuva veliko slovo i posle zahteva isto citirano pisanje pri svakom pristupu. Za kursne tabele koristi mala slova i donje crte bez navodnika. Izbegavaj i prefiks `pg_`, koji je rezervisan za sistemske objekte PostgreSQL-a.

Za razliku od SQLite-a, PostgreSQL nema zabranu imena koja počinju sa `sqlite_`; to je SQLite-ovo pravilo imenovanja, ne prenosivo pravilo SQL-a. Ipak, smisleno ime koje opisuje entitet bolje je od prefiksa koji ne objašnjava ulogu tabele.

## Baza i šema u PostgreSQL-u

PostgreSQL klijent se prvo povezuje na jednu bazu, ovde `sql_learning`. Unutar te baze, **šema** je imenski prostor koji grupiše tabele i druge objekte. Zato je uobičajen oblik kvalifikovanog imena `schema_name.table_name`, na primer `public.contacts`; baza se ne dodaje kao treći deo običnog imena tabele u upitu.

```mermaid
flowchart TD
    cluster["PostgreSQL klaster"] --> database["Baza izabrana pri povezivanju<br/>sql_learning"]
    database --> schema1["Šema public"]
    database --> schema2["Druge šeme"]
    schema1 --> tables1["Tabele i ostali objekti"]
    schema2 --> tables2["Tabele i ostali objekti"]
```

Ako izostaviš ime šeme, PostgreSQL koristi **search path** (`search_path`) konekcije da razreši nešifrovano ime, a novu tabelu smešta u trenutnu šemu. `SHOW search_path;` prikazuje podešeni put, dok `current_database()` i `current_schema()` pomažu da proveriš bazu i trenutnu šemu. Nemoj pretpostaviti da je svaka tabela u `public` — proveri aktivnu konekciju i šemu.

Ovo nije isto što i SQLite `main`, `temp` i `ATTACH DATABASE`. SQLite može uz konekciju prikačiti dodatnu bazu pod aliasom, a PostgreSQL šema je imenski prostor unutar jedne izabrane baze. PostgreSQL šema nije zasebna baza i standardni upit ne prelazi automatski u drugu bazu istog klastera.

### Privremena tabela za izolovane vežbe

`CREATE TEMP TABLE` pravi tabelu dostupnu samo trenutnoj sesiji. PostgreSQL je smešta u svoju privremenu šemu, koja se automatski uklanja kada se sesija završi; zato je pogodna za ove vežbe i ne ostavlja trajnu tabelu u kursnoj bazi. Ime privremene tabele može se koristiti bez ručnog navođenja `pg_temp` šeme.

U psql-i privremena tabela ostaje dostupna dok se ista sesija konektovana drži otvorenom. Ako ponovo pokreneš skript koji sadrži `CREATE TEMP TABLE` u istoj sesiji, naredba može prijaviti da tabela već postoji; otvori novu konekciju da bi ponovio vežbu od početka. Za ovu lekciju koristi `sql_learning` na portu `5433`, kako je opisano u [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md).

### `IF NOT EXISTS` nije migracija

`CREATE TABLE IF NOT EXISTS` izbegava grešku kada tabela istog imena već postoji, ali ne proverava da li postojeća tabela ima kolone, tipove ili ograničenja koje navodiš u naredbi. Ako je prva definicija bila nepotpuna, ponovljena naredba je neće dopuniti niti ispraviti. Koristi ovu opciju samo kada je prihvatljivo preskočiti postojeći objekat; za kontrolisanu izmenu postojeće šeme koristi odgovarajuću migraciju ili `ALTER TABLE`.

U vežbi ćeš prvo napraviti tabelu, a zatim ponoviti `CREATE TEMP TABLE IF NOT EXISTS` sa jednom dodatnom kolonom. PostgreSQL će prijaviti da objekat već postoji i preskočiti kreiranje; pregled kolona će pokazati da dodatna kolona nije nastala.

## Planiranje modela adresara

**Model podataka** opisuje koje vrste stvari sistem čuva i kako su one međusobno povezane. Prvi korak je da odrediš šta predstavlja jedan red u svakoj tabeli. U ovom adresaru jedan red u `contacts` predstavlja kontakt, jedan red u `groups` predstavlja grupu, a jedan red u `contact_groups` predstavlja jedno članstvo kontakta u grupi.

Kontakt može biti član više grupa, a grupa može sadržati više kontakata. To je veza **više-prema-više** (`many-to-many`, N:M), koju relacioni model predstavlja pomoćnom tabelom. Ne čuvamo listu ID-jeva grupa kao zarezima razdvojen tekst u koloni kontakta, jer bi pojedinačne vrednosti tada bilo teže proveravati, povezivati i menjati.

```mermaid
erDiagram
    CONTACTS ||--o{ CONTACT_GROUPS : "ima clanstva"
    GROUPS ||--o{ CONTACT_GROUPS : "ima clanstva"
    CONTACTS {
        bigint contact_id PK
        varchar first_name
        varchar last_name
        varchar email UK
        varchar phone UK
    }
    GROUPS {
        bigint group_id PK
        varchar name UK
    }
    CONTACT_GROUPS {
        bigint contact_id PK, FK
        bigint group_id PK, FK
    }
```

Svaki red u `contact_groups` upućuje na tačno jedan postojeći kontakt i jednu postojeću grupu; zato su tamo potrebna dva strana ključa. Složeni primarni ključ `(contact_id, group_id)` označava jedinstveno članstvo: isti par ne može biti unet dvaput, ali svaki pojedinačni ID može se pojaviti u više različitih parova.

Ovaj model sam po sebi dopušta kontaktu da nema nijedno članstvo i grupi da nema članova. Strani ključevi garantuju da postoje članovi koji su navedeni u pomoćnoj tabeli, ali ne nameću da svaki kontakt mora biti naveden bar jednom. Ako je „svaki kontakt mora pripadati najmanje jednoj grupi“ poslovni zahtev, to je dodatno pravilo koje treba posebno osmisliti.

Prilikom izbora kolona razlikuj identifikator od opisa: `email` i `phone` su tekstualni podaci, čak i kada telefon sadrži samo cifre, jer mogu uključivati početnu nulu, znak `+` ili formatiranje. Odluči da li su vrednosti obavezne i jedinstvene prema stvarnom pravilu domena; na primer, opcioni telefon ne treba označiti kao `NOT NULL`. Ograničenja, njihovo ponašanje sa `NULL` vrednostima i FK akcije detaljnije su obrađeni u [lekciji o ograničenjima](./01_postgresql_constraints.md).

## PostgreSQL i SQLite: važne razlike pri projektovanju

| Tema                   | SQLite                                                                                                      | PostgreSQL                                                                                                                                                                           |
| ---------------------- | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Baza i šema            | `main`, `temp` i baze prikačene preko `ATTACH` koriste se kao kvalifikatori.                                | Konekcija bira jednu bazu; šema je imenski prostor unutar te baze.                                                                                                                   |
| Automatski ključ       | U običnoj rowid tabeli, `INTEGER PRIMARY KEY` je poseban alias za `rowid`.                                  | `PRIMARY KEY` sam ne generiše vrednost; za automatsko dodeljivanje koristi se `IDENTITY` ili drugi generator.                                                                        |
| Skriveni identifikator | Obična tabela ima SQLite `rowid`; `WITHOUT ROWID` menja taj oblik organizacije.                             | Ne postoji SQLite ekvivalent `rowid`-a niti opcija `WITHOUT ROWID`. `ctid` je sistemska oznaka fizičke verzije reda, nije stabilan aplikacioni ključ i ne treba ga koristiti kao PK. |
| Tipovi i dužina        | U običnoj tabeli deklarisani tip uglavnom određuje afinitet; `VARCHAR(n)` sam ne nameće ograničenje dužine. | Kolone imaju PostgreSQL tipove; `varchar(n)` sprovodi maksimalnu dužinu. Detalje i primere pogledaj u lekciji o tipovima.                                                            |
| `IF NOT EXISTS`        | Preskače stvaranje ako objekat postoji; ne usklađuje postojeću šemu.                                        | Ima istu osnovnu namenu: ne proverava da li postojeća tabela odgovara novoj definiciji.                                                                                              |

Ne moraš pamtiti interne SQLite detalje o B-tree organizaciji da bi projektovao PostgreSQL model. Temeljno savladaj šta predstavlja jedan red, PK/FK, kardinalnost veze i razliku između baze i šeme; `rowid`, `WITHOUT ROWID` i `ctid` prepoznaj kao posebnosti sistema, a ne kao prenosive identifikatore.

## Vežbe za samostalnu proveru

SQL vežba za ovu lekciju nalazi se u [02_postgresql_create_table_statement_part_1.sql](../sql/03_creating_database_tables_updating_data_deleting_records/02_postgresql_create_table_statement_part_1.sql). Pokreni je u `sql_learning` na portu `5433`, u novoj psql sesiji; skripta koristi samo privremene tabele.

1. Proveri `current_database()`, `current_schema()` i `SHOW search_path;`. Objasni zašto šema nije isto što i baza.
2. Napravi privremenu tabelu iz primera i pregledaj kolone u `information_schema.columns`.
3. Pokreni naredbu `IF NOT EXISTS` sa dodatom kolonom, pa potvrdi da nova kolona nije dodata.
4. Uporedi SQLite `INTEGER PRIMARY KEY` sa PostgreSQL `bigint GENERATED ... AS IDENTITY PRIMARY KEY`.
5. Objasni zašto `ctid` nije pouzdana zamena za `contact_id`.
6. Na ER dijagramu objasni šta predstavlja jedan red `contact_groups` i zašto su potrebne dve FK veze.
7. Da li postojeća FK ograničenja sama garantuju da svaki kontakt pripada najmanje jednoj grupi? Obrazloži odgovor.

## Veza sa drugim delom

Ovde smo isplanirali model i razjasnili gde i kako PostgreSQL imenuje tabele. U [drugom delu lekcije](./03_postgresql_create_table_statement_part_2.md) isti model ćemo realizovati sa tri `TEMP` tabele, povezati ih PK/FK ograničenjima, proveriti definicije i testirati validne i nevažeće slučajeve. SQLAlchemy materijal nije deo ove oblasti.

## Izvori za dalje čitanje

- [PostgreSQL 19 — `CREATE TABLE`](https://www.postgresql.org/docs/19/sql-createtable.html)
- [PostgreSQL 19 — Schemas](https://www.postgresql.org/docs/19/ddl-schemas.html)
- [PostgreSQL 19 — System Columns](https://www.postgresql.org/docs/19/ddl-system-columns.html)
- [PostgreSQL 19 — Lexical Structure](https://www.postgresql.org/docs/19/sql-syntax-lexical.html)
- [PostgreSQL ograničenja u ovoj oblasti](./01_postgresql_constraints.md)
- [SQLite `CREATE TABLE`, prvi deo](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/02_sqlite_create_table_statement_part_1.md)
- [SQLite `CREATE TABLE`, drugi deo](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/03_sqlite_create_table_statement_part_2.md)
