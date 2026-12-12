# 05 — `ALTER TABLE`, `DROP TABLE` i generisane kolone u PostgreSQL-u

## Cilj lekcije

Tabela koja već sadrži podatke ponekad mora da dobije novu kolonu, promeni ime ili ukloni zastarelo polje. U ovoj lekciji menjaš šemu postojećih tabela, razmatraš posledice takvih promena i koristiš generisane kolone za vrednosti koje treba da budu izračunate iz drugih kolona.

SQLite polazna tačka je [lekcija 05](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md), njen [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns_transcript.txt) i [SQL vežba](../../sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.sql). PostgreSQL pruža više oblika `ALTER TABLE` nego SQLite, ali i dalje moraš da proveriš postojeće redove, zavisne objekte, zaključavanja i aplikacioni kod pre migracije.

## 1. Šema i podaci su povezani, ali nisu isto

**Šema** opisuje strukturu baze: tabele, kolone, tipove podataka, ograničenja, indekse i zavisne objekte. **Podaci** su vrednosti smeštene u redovima tih tabela. `ALTER TABLE` menja šemu postojeće tabele, dok `UPDATE` menja vrednosti u postojećim redovima, a `DROP TABLE` uklanja tabelu zajedno sa njenim podacima i definicijom.

Promena šeme mora da odgovara načinu na koji aplikacija koristi tabelu. Ako baza preimenuje `code` u `card_code`, PostgreSQL može da ažurira zavisnosti koje poznaje unutar baze, ali ne može sam da promeni Python atribute, SQL stringove, API polja, izveštaje ili klijentski kod.

Sledeće SQL vežbe koriste samo sesijske `TEMP` tabele u `sql_learning` na portu `5433`. Nemoj ih preusmeravati na Brightwater, Chinook ili bazu aplikacije; privremene tabele pripadaju jednoj PostgreSQL konekciji i nestaju kada se ona zatvori.

```mermaid
flowchart LR
    A["Pregledaj postojeću šemu i podatke"] --> B["Odredi kompatibilnu DDL promenu"]
    B --> C["Primeni ALTER TABLE u izolovanoj migraciji"]
    C --> D["Proveri podatke, ograničenja i zavisnosti"]
    D --> E["Uskladi SQLAlchemy model i aplikacioni kod"]
    E --> F["Potvrdi migraciju ili je poništi"]
```

## 2. Dodavanje kolone postojećoj tabeli

Osnovni oblik je `ALTER TABLE ime_tabele ADD COLUMN ime tip`, uz opcioni `DEFAULT` i ograničenja. U sledećem primeru se tabela `lesson05_gift_cards` već popunjava pre dodavanja `status` kolone:

```sql
ALTER TABLE lesson05_gift_cards
ADD COLUMN status text NOT NULL DEFAULT 'active'
CHECK (status IN ('active', 'suspended', 'cancelled'));
```

Postojeći redovi će pri čitanju imati `active`, a naredni `INSERT` može da izostavi `status` i prepusti `DEFAULT`-u da obezbedi početnu vrednost. `NOT NULL` zabranjuje `NULL`, dok `CHECK` dopušta samo navedene statuse; podrazumevana vrednost i ograničenja su odvojena pravila.

PostgreSQL može da doda `NOT NULL` kolonu sa podrazumevanom vrednošću i na tabelu koja već ima redove. U PostgreSQL-u 11 i novijim, nepromenljivi (`non-volatile`) podrazumevani izraz, kao što je tekstualni literal `'active'`, ne zahteva prepisivanje svakog reda: rezultat se čuva kao metapodatak i vraća kada se stari red čita. Izraz čija vrednost može da se razlikuje po redu, kao `clock_timestamp()`, zahteva izračunavanje za postojeće redove i može da izazove prepisivanje tabele. Brža putanja i dalje zahteva odgovarajuće DDL zaključavanje, pa vreme izvršavanja, konkurentnost i veličina tabele ostaju važni za produkcionu migraciju.

Ako kolona nema ispravnu univerzalnu početnu vrednost, dodaj je kao nullable, popuni postojeće redove pravilom koje odgovara podacima, proveri da nije ostao `NULL`, a tek zatim uvedi `NOT NULL`:

```sql
ALTER TABLE lesson05_gift_cards
ADD COLUMN expires_on date;

UPDATE lesson05_gift_cards
SET expires_on = DATE '2027-01-31'
WHERE expires_on IS NULL;

ALTER TABLE lesson05_gift_cards
ALTER COLUMN expires_on SET NOT NULL;
```

Ovaj primer koristi jednu vrednost samo da pokaže redosled operacija; stvarni rok dospeća mora da se odredi poslovnim pravilom, a ne kopira slepo na svaki red. Za velike tabele dopunu često razdvajaju na više kontrolisanih koraka, uz proveru aplikacione kompatibilnosti i trajanja migracije.

## 3. Preimenovanje kolone i tabele

PostgreSQL preimenuje kolonu pomoću `RENAME COLUMN`, a tabelu pomoću `RENAME TO`:

```sql
ALTER TABLE lesson05_gift_cards
RENAME COLUMN code TO card_code;

ALTER TABLE lesson05_gift_cards
RENAME TO lesson05_cards;
```

Redovi, njihove vrednosti i identitet tabele ostaju sačuvani. PostgreSQL prati interne zavisnosti kao što su ograničenja i indeksi, ali promenu moraš da preneseš i u SQLAlchemy model i sva mesta u aplikaciji koja koriste stari naziv. Posle preimenovanja, ORM model koji i dalje mapira `lesson05_gift_cards.code` više ne opisuje aktuelnu šemu.

PostgreSQL-ov `ALTER TABLE ... RENAME` menja objekat baze, ali `Base.metadata.create_all()` nije migracioni alat: njegov posao je da napravi nedostajuće tabele, ne da preimenuje ili prepravi postojeće. Za verzionisane promene aplikacione šeme koristi Alembic migracije, pregledaj generisani DDL i testiraj ga na izolovanoj bazi.

## 4. Promena tipa i opseg `ALTER TABLE`

Za razliku od ograničenog SQLite `ALTER TABLE`, PostgreSQL može direktno da promeni tip kolone i da navede kako da pretvori postojeće vrednosti:

```sql
ALTER TABLE lesson05_price_import
ALTER COLUMN unit_price TYPE numeric(12, 2)
USING unit_price::numeric(12, 2);
```

`USING` izraz se primenjuje na postojeće vrednosti. Konverzija može da ne uspe ako tekst nije broj, da izgubi preciznost ili da promeni značenje podataka; zato proveri reprezentativne i granične vrednosti pre izmene. Promena tipa može da prepiše tabelu i ponovo izgradi indekse ili ograničenja, pa je ne treba poistovećivati sa jednostavnim promenama imena.

PostgreSQL može da dodaje i uklanja ograničenja kroz `ALTER TABLE`, ali to ne znači da je svaka promena bezbedna bez validacije postojećih redova. Pravilo `CHECK` ili strani ključ mora odgovarati podacima koji već postoje. U složenim migracijama najpre utvrdi zavisnosti, pripremi ili ispravi vrednosti, a zatim aktiviraj ograničenje.

## 5. Uklanjanje kolone

Kolona se uklanja sa `DROP COLUMN`:

```sql
ALTER TABLE lesson05_cards
DROP COLUMN status;
```

`RESTRICT` je podrazumevano ponašanje: PostgreSQL odbija promenu ako objekat van tabele zavisi od kolone, na primer pogled ili strani ključ. `CASCADE` dopušta uklanjanje zavisnih objekata, dok `IF EXISTS` sprečava grešku samo ako kolona ne postoji:

```sql
ALTER TABLE lesson05_cards
DROP COLUMN IF EXISTS status RESTRICT;
```

Uklanjanje kolone odbacuje njene vrednosti i ograničenja koja zavise od nje. PostgreSQL može logički da ukloni kolonu brzo, ali prostor koji je koristila ne mora odmah biti fizički vraćen operativnom sistemu; nemoj zaključiti da je velika tabela već kompaktna samo zato što je `ALTER TABLE` uspeo. `CASCADE` nije prečica za rešavanje nepoznatih zavisnosti: najpre ih pregledaj, zatim odluči koji objekti zaista treba da nestanu.

## 6. Generisane kolone

**Generisana kolona** sadrži izraz koji se računa iz drugih kolona istog reda. Ona sprečava da se kolona ručno postavi na vrednost koja se ne slaže sa njenim izvorima, ali ne garantuje da je sam izraz ispravno poslovno pravilo. PostgreSQL 12–17 podržavao je samo sačuvane generisane kolone; `VIRTUAL` je dodat u PostgreSQL 18, pa je dostupan i na ovdašnjem PostgreSQL 19 serveru.

U PostgreSQL-u možeš eksplicitno izabrati `STORED` ili `VIRTUAL`; ako izostaviš izbor, PostgreSQL 18+ podrazumeva `VIRTUAL`. Bolje je da u nastavnim primerima navedeš vrstu direktno:

```sql
CREATE TEMP TABLE lesson05_price_check (
    product_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    unit_price numeric(10, 2) NOT NULL,
    unit_cost numeric(10, 2) NOT NULL,
    margin numeric(12, 2)
        GENERATED ALWAYS AS (unit_price - unit_cost) STORED,
    price_with_tax numeric(12, 2)
        GENERATED ALWAYS AS (round(unit_price * 1.08, 2)) VIRTUAL
);
```

`STORED` vrednost se izračunava pri upisu ili promeni izvornog reda i zauzima prostor u tabeli. `VIRTUAL` vrednost se izračunava pri čitanju i ne zauzima prostor kao sačuvana kolona. Obe se računaju na serveru, obe mogu da se koriste u upitima, i nijedna se ne menja kao obična ručno popunjena kolona:

```sql
INSERT INTO lesson05_price_check (unit_price, unit_cost)
VALUES (39.99, 16.88);

SELECT unit_price, unit_cost, margin, price_with_tax
FROM lesson05_price_check;
```

Vrednosti `margin` i `price_with_tax` izostavljene su iz `INSERT` liste, jer ih računa PostgreSQL. Pokušaj da direktno upišeš vrednost u generisanu kolonu završava se greškom; promeni `unit_price` ili `unit_cost`, pa će se izračunati rezultat uskladiti sa novim izvorom:

```sql
UPDATE lesson05_price_check
SET unit_cost = 15.00
WHERE product_id = 1;
```

Generisani izraz mora biti nepromenljiv (`IMMUTABLE`): može da koristi vrednosti istog reda i dozvoljene funkcije, ali ne podupite, druge tabele ili izraz čiji rezultat zavisi od trenutnog vremena. Ne može da referencira drugu generisanu kolonu, niti može da ima sopstveni `DEFAULT` ili `IDENTITY`. PostgreSQL postavlja i dodatna ograničenja za `VIRTUAL`, uključujući zabranu korisnički definisanih tipova i funkcija u izrazu. Pogledaj zvaničnu dokumentaciju za potpun spisak verzijski specifičnih pravila.

Generisanu kolonu možeš dodati i u tabelu koja već sadrži podatke:

```sql
ALTER TABLE lesson05_price_check
ADD COLUMN margin numeric(12, 2)
GENERATED ALWAYS AS (unit_price - unit_cost) STORED;

ALTER TABLE lesson05_price_check
ADD COLUMN price_with_tax numeric(12, 2)
GENERATED ALWAYS AS (round(unit_price * 1.08, 2)) VIRTUAL;
```

PostgreSQL izračunava vrednosti za postojeće redove. Dodavanje `STORED` generisane kolone prepisuje tabelu, dok dodavanje `VIRTUAL` kolone ne zahteva takvo prepisivanje. I jedno i drugo je šemska promena koju treba planirati u odnosu na veličinu tabele, zaključavanja i vreme dostupnosti aplikacije.

## 7. `DROP TABLE`, zavisnosti i transakcije

`DROP TABLE` uklanja tabelu, njene podatke i objekte koji pripadaju toj tabeli. Ne koristi se za pražnjenje redova:

```sql
DROP TABLE lesson05_cards;
```

Za brisanje redova uz očuvanje tabele koristi `DELETE` ili, kada odgovara nameri, `TRUNCATE`. PostgreSQL podrazumevano koristi `RESTRICT` i odbija da ukloni tabelu na koju se pozivaju pogled ili strani ključ druge tabele. `CASCADE` uklanja zavisne objekte; ako je zavisnost strani ključ, uklanja ograničenje stranog ključa, ali ne i tabelu koja ga sadrži. `IF EXISTS` pokriva slučaj da navedena tabela ne postoji, ne štiti od pogrešnog imena već postojeće tabele.

PostgreSQL može da poništi `DROP TABLE` dok je promena još u otvorenoj transakciji:

```sql
BEGIN;

DROP TABLE lesson05_cards;

SELECT to_regclass('pg_temp.lesson05_cards') AS table_after_drop;

ROLLBACK;

SELECT to_regclass('pg_temp.lesson05_cards') AS table_after_rollback;
```

Prvi upit posle `DROP` prikazuje `NULL`, a posle `ROLLBACK` tabela ponovo postoji. Ako potvrdiš promenu sa `COMMIT`, PostgreSQL neće automatski vratiti tabelu i njene podatke; tada su potrebni odgovarajuća rezervna kopija ili nova migracija.

DDL u lekciji radi nad `TEMP` tabelama i koristi `SAVEPOINT` za demonstraciju rollback-a. U produkciji nemoj da koristiš rollback kao zamenu za plan migracije, proveru zavisnosti ili rezervnu kopiju.

## 8. Poređenje sa SQLite-om

Prenosiva ideja je da `ALTER TABLE` menja postojeću šemu, da se pre `DROP` razmotre zavisnosti i gubitak podataka, i da se izračunate vrednosti ne održavaju ručno kada ih može bezbedno računati baza. Konkretne mogućnosti i posledice ipak zavise od dijalekta:

| Tema                        | SQLite                                                                                 | PostgreSQL                                                                                            |
| --------------------------- | -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| Dodavanje kolone            | `ALTER TABLE ... ADD COLUMN`; postojeći redovi moraju zadovoljiti nova ograničenja     | `ALTER TABLE ... ADD COLUMN`; nepromenljivi `DEFAULT` može da se primeni bez prepisivanja reda po red |
| Promena tipa                | obično kontrolisani rebuild tabele                                                     | `ALTER COLUMN ... TYPE ... USING` uz konverziju postojećih vrednosti                                  |
| Uklanjanje kolone           | zavisi od verzije i zavisnih objekata                                                  | `DROP COLUMN` uz `RESTRICT` ili eksplicitan `CASCADE`                                                 |
| Generisana kolona           | `STORED` i `VIRTUAL`                                                                   | `STORED` od PostgreSQL 12; `VIRTUAL` od PostgreSQL 18                                                 |
| Dodavanje generisane kolone | SQLite ima posebna ograničenja, uključujući ograničenja za `STORED` kroz `ALTER TABLE` | obe vrste mogu se dodati; `STORED` računa postojeće redove i prepisuje tabelu                         |
| `DROP TABLE`                | podržan u transakciji                                                                  | podržan u transakciji; zavisni objekti podrazumevano sprečavaju brisanje                              |

PostgreSQL `ALTER TABLE` ume da zaključa tabelu, a neke promene tipa ili dodavanje sačuvanih izračunatih vrednosti mogu da je prepišu. SQLite rebuild, PostgreSQL `ALTER TABLE` i Alembic migracija nisu međusobno zamenljivi recepti; prenosi razumevanje cilja i rizika, a sintaksu prilagodi serveru koji izvršava migraciju.

## 9. Povezivanje sa SQLAlchemy 2.0

SQLAlchemy predstavlja serverski izračunatu kolonu pomoću `Computed`. Za PostgreSQL `STORED` kolonu koristi tip koji odgovara vrednosti i prosledi izraz serveru:

```python
from decimal import Decimal

from sqlalchemy import Computed, Numeric
from sqlalchemy.orm import Mapped, mapped_column

margin: Mapped[Decimal] = mapped_column(
    Numeric(12, 2),
    Computed("unit_price - unit_cost", persisted=True),
)
```

`Computed` opisuje DDL i označava kolonu kao vrednost koju generiše server; aplikacija ne treba da je popunjava ručno. PostgreSQL `VIRTUAL` postoji od verzije 18, ali repozitorijumski SQLAlchemy 2.0.38 PostgreSQL dijalekat ne može da prevede `Computed(..., persisted=False)`: pri kompajliranju javlja `CompileError` da PostgreSQL computed columns ne podržavaju `virtual` persistence. Ta ograničenost je proverena nad instaliranim SQLAlchemy API-jem, pa primer koristi `Computed(..., persisted=True)` za ORM mapiranje, a `VIRTUAL` demonstrira direktnim PostgreSQL DDL-om kroz `Connection.exec_driver_sql()`.

Izmene postojeće šeme u nastavnom primeru izvršavaju se eksplicitnim DDL-om preko SQLAlchemy konekcije. U aplikaciji ih vodi kroz Alembic; promena Python klase sama po sebi ne menja tabelu, a `metadata.create_all()` ne služi za usklađivanje postojeće šeme. Za uklanjanje jedne probne tabele koristi precizan `DROP TABLE`; nemoj upotrebiti `Base.metadata.drop_all()` nad kursnom ili aplikacionom bazom.

## 10. Vežbe

Pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/05_postgresql_alter_table_drop_table_and_generated_columns.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/05_alter_table_drop_table_and_generated_columns.py) u izolovanom `sql_learning` okruženju. Obe vežbe proveravaju bazu i port, koriste samo privremene tabele i proveravaju da server podržava PostgreSQL 18+ `VIRTUAL` kolone.

1. Dodaj `status` i `expires_on` u postojeću probnu tabelu i proveri šta dobijaju već postojeći redovi.
2. Preimenuj `code`, preimenuj tabelu, a zatim ukloni `status`; proveri novu strukturu i podatke.
3. Dodaj `STORED` marginu i `VIRTUAL` cenu sa porezom u tabelu koja već ima ulazne vrednosti.
4. Promeni izvornu cenu i proveri da se obe generisane vrednosti ažuriraju.
5. Pokreni zaštićen test koji potvrđuje da direktan upis u generisanu kolonu bude odbijen.
6. Obriši probnu tabelu unutar `SAVEPOINT`-a, proveri da nedostaje, zatim je vrati pomoću `ROLLBACK TO SAVEPOINT`.
7. Uporedi SQLAlchemy `Computed(..., persisted=True)` sa eksplicitnim DDL-om za PostgreSQL `VIRTUAL`.

## 11. Samoprovjera

1. Zašto `NOT NULL` kolona dodata postojećoj tabeli zahteva da smisliš šta će dobiti postojeći redovi?
2. Zašto konstantni `DEFAULT` i volatile `DEFAULT` mogu imati različit uticaj na prepisivanje tabele?
3. Koja je razlika između preimenovanja kolone u bazi i preimenovanja atributa u SQLAlchemy modelu?
4. Čemu služi `USING` u `ALTER COLUMN ... TYPE` i koji podaci mogu učiniti konverziju neuspešnom?
5. Kako se `RESTRICT` razlikuje od `CASCADE` pri uklanjanju kolone ili tabele?
6. Zašto dodavanje `STORED` i `VIRTUAL` generisanih kolona ima različite posledice za postojeću tabelu?
7. Zašto `GENERATED ALWAYS AS` ne znači da je formula automatski ispravno poslovno pravilo?
8. Zašto PostgreSQL 19 može da izvrši `VIRTUAL`, dok SQLAlchemy 2.0.38 ne može da ga kompajlira kroz `Computed(persisted=False)`?
9. Šta vraća tabela posle `ROLLBACK` komande koja poništi `DROP TABLE`?
10. Zašto `create_all()` i promena Python modela nisu zamena za migracioni alat?

## Izvori

- [PostgreSQL 19 — `ALTER TABLE`](https://www.postgresql.org/docs/19/sql-altertable.html)
- [PostgreSQL 19 — generisane kolone](https://www.postgresql.org/docs/19/ddl-generated-columns.html)
- [PostgreSQL 19 — `DROP TABLE`](https://www.postgresql.org/docs/19/sql-droptable.html)
- [SQLAlchemy 2.0 — `Computed` i generisane kolone](https://docs.sqlalchemy.org/en/20/core/defaults.html#computed-columns-generated-always-as)
