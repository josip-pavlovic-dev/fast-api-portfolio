# 06 — Migracije šeme i podataka u PostgreSQL-u

Ova lekcija je PostgreSQL par SQLite lekcije [12/06 — Migracije](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md). Cilj nije da se SQLite `PRAGMA user_version` zameni drugim brojem, već da se razume kako se promene šeme i podataka planiraju, verzionišu, primenjuju i proveravaju u PostgreSQL aplikaciji.

Prethodna lekcija: [12/05 — Održavanje PostgreSQL baze](./05_postgresql_maintenance.md). Sledeća planirana tema je podešavanja, zaključavanje i bezbednost ([plan lekcija oblasti](./README.md)).

Primeri koriste PostgreSQL 19 na portu `5433`. Brightwater i Chinook ostaju samo za čitanje. SQL demonstracija pravi privremene tabele u `sql_learning` i završava se `ROLLBACK`-om; Alembic primer napravi izolovanu probnu šemu unutar nekomitovane transakcije u `sql_learning`, a zatim je poništi. Primeri koriste samo sintetičke `customers_demo` i `gift_cards_demo` podatke.

## Ciljevi lekcije

- Objasniti zašto su migracije verzionisane, uređene promene šeme i podataka, a ne samo skup DDL naredbi.
- Razlikovati početno stanje baze, pojedinačnu migraciju, trenutno primenjenu verziju i istoriju revizija u Alembic-u.
- Bezbedno dodati kolonu, popuniti je za postojeće redove i tek potom zahtevati `NOT NULL`.
- Uvesti `CHECK` pravilo za postojeće podatke pomoću `NOT VALID` i `VALIDATE CONSTRAINT`.
- Razumeti transakcije, zaključavanja, `downgrade` ograničenja i slučajeve u kojima migracija ne može da bude obična transakcija.
- Pokrenuti demonstracije isključivo nad `sql_learning`, bez trajnih promena baze.

## 1. Šta je migracija?

**Migracija baze podataka** je imenovana, verzionisana i uređena promena kojom se šema, podaci ili oboje prelaze iz poznatog stanja u sledeće poznato stanje. Šema opisuje strukturu kao što su tabele, kolone, tipovi, ključevi i ograničenja, dok migracija podataka menja ili dopunjava redove tako da odgovaraju novoj strukturi i pravilima.

Promena aplikacionog koda i promena baze moraju biti usklađene. Ako novi kod očekuje kolonu koja još ne postoji, ili baza počne da zahteva vrednost koju stari kod ne šalje, jedan deo sistema više ne može ispravno da radi. Zato migracije pripadaju kontrolisanom toku isporuke: pregledaju se, testiraju na reprezentativnoj kopiji, primenjuju u predvidivom redosledu i proveravaju nakon izvršavanja.

**Revizija** (_revision_) je jedinstveni identifikator jedne migracije. Migracija obično ima funkciju `upgrade`, koja primenjuje promenu, i opcionalnu funkciju `downgrade`, koja pokušava da vrati prethodno stanje. `downgrade` nije automatski bezbedan: ako je migracija obrisala kolonu ili preoblikovala vrednosti uz gubitak informacija, podaci se ne mogu nužno rekonstruisati.

**Popunjavanje unazad** (_backfill_) je kontrolisano izračunavanje ili prenos vrednosti za redove koji su postojali pre dodavanja nove kolone ili pravila. DDL koji napravi novu kolonu ne određuje sam po sebi šta njena vrednost treba da bude za stare redove; ta vrednost dolazi iz poznatog poslovnog pravila i treba je proveriti.

```mermaid
flowchart LR
    old["Poznata verzija šeme"] --> revision["Pregledana revizija"]
    revision --> preflight["Provera baze, porta i početne revizije"]
    preflight --> transaction["Transakcija migracije"]
    transaction --> ddl["Promena šeme"]
    transaction --> backfill["Promena ili popunjavanje podataka"]
    ddl --> validation["Validacija rezultata i ograničenja"]
    backfill --> validation
    validation --> history["Upis nove Alembic revizije"]
    history --> new["Nova poznata verzija šeme"]
```

Migracija treba da bude jasna i pregledljiva: njen identifikator, prethodna revizija, namera, SQL/DDL i eventualna promena podataka moraju biti vidljivi u verzionisanim fajlovima. Migracioni alat beleži trenutno stanje baze, ali sama tabela sa verzijom nije potpuna poslovna evidencija svih izmena; izvor migracionog lanca ostaje u repozitorijumu.

## 2. SQLite `user_version` i PostgreSQL Alembic revizije

SQLite izvorna lekcija koristi celobrojni `PRAGMA user_version` i zaštitne provere koje ne dozvoljavaju da se migracija 001 primeni na pogrešnu početnu verziju ili da se migracija 002 primeni pre 001. Neke SQLite promene zahtevaju pravljenje nove tabele i kopiranje redova, pa je primer posebno pažljiv oko stranih ključeva, transakcije i provere integriteta.

PostgreSQL nema ekvivalent SQLite `PRAGMA user_version` komande. Uobičajen Alembic projekat čuva trenutni identifikator revizije u tabeli `alembic_version`, a povezane fajlove revizija čuva u repozitorijumu. Tabela obično pokazuje trenutno primenjenu reviziju ili revizije na granama; lanac prethodnih koraka dolazi iz migracionih fajlova, ne iz niza zapisa koji se nužno čuva u samoj tabeli.

| Pojam                  | SQLite primer                                   | PostgreSQL primer                                                       |
| ---------------------- | ----------------------------------------------- | ----------------------------------------------------------------------- |
| Trenutna verzija       | Aplikaciono upravljani `PRAGMA user_version`    | Trenutna revizija u Alembic `alembic_version`                           |
| Promena kolone         | Često rebuild tabele, kopiranje redova i rename | Najčešće `ALTER TABLE`, uz procenu zaključavanja i uticaja              |
| Provera starog stanja  | Guard proverava očekivani broj verzije          | Alembic bira neprimenjene revizije; ručni SQL treba eksplicitnu proveru |
| Provera stranog ključa | Zavisi od `PRAGMA foreign_keys` konekcije       | PostgreSQL server sprovodi aktivna FK ograničenja                       |
| Čuvanje istorije       | Migracioni SQL fajlovi i aplikaciona verzija    | Fajlovi Alembic revizija u repozitorijumu i trenutna baza               |

Nemoj koristiti `CREATE TABLE IF NOT EXISTS` ili `ADD COLUMN IF NOT EXISTS` kao zamenu za evidenciju migracija. Takav izraz može da sakrije da postojeći objekat ima pogrešan tip, pogrešno ograničenje ili nepotpunu prethodnu izmenu; istorija revizija i validacija stvarne šeme odgovaraju na druga pitanja.

## 3. Primer: dodavanje roka važenja i validacija statusa

Izvorna SQLite lekcija dodaje `expires_on`, računa datum iz `issued_on` i zatim uvodi dozvoljene vrednosti statusa. PostgreSQL može direktno da doda kolonu pomoću `ALTER TABLE`, ali podatke i dalje treba migrirati pravilnim redosledom.

Prva revizija dodaje kolonu kao nullable, popunjava je za postojeće redove, proverava rezultat i tek potom postavlja `NOT NULL`. U primeru je pravilo da kartica važi dve godine od datuma izdavanja; to je sintetičko pravilo ove vežbe, a ne pretpostavka koju treba automatski preneti na stvarne podatke.

```sql
ALTER TABLE gift_cards_demo
    ADD COLUMN expires_on date;

UPDATE gift_cards_demo
SET expires_on = (issued_on + INTERVAL '2 years')::date;

ALTER TABLE gift_cards_demo
    ALTER COLUMN expires_on SET NOT NULL;
```

Ovaj redosled je važan jer postojeći redovi nemaju vrednost nove kolone. Učenje razlike između `ADD COLUMN`, `UPDATE` i `SET NOT NULL` pomaže da se migracija ponaša predvidivo i da svaki korak može da se proveri. Kod velike produkcione tabele backfill može biti podeljen u kontrolisane serije, umesto da se sva istorijska promena podataka obavi u jednom dugom upitu.

Druga revizija ograničava `status` na `Active`, `Frozen` ili `Expired`. `CHECK` sa `NOT VALID` preskače početno skeniranje starih redova, ali pravilo odmah važi za nove i izmenjene redove; `VALIDATE CONSTRAINT` zatim proverava i ranije sačuvane redove.

```sql
ALTER TABLE gift_cards_demo
    ADD CONSTRAINT ck_gift_cards_demo_status
    CHECK (status IN ('Active', 'Frozen', 'Expired')) NOT VALID;

ALTER TABLE gift_cards_demo
    VALIDATE CONSTRAINT ck_gift_cards_demo_status;
```

`NOT VALID` nije način da se trajno ignorišu neispravni podaci. Pre validacije treba da pronađeš i rešiš postojeće redove prema pouzdanom poslovnom pravilu; PostgreSQL nastavlja da proverava buduće `INSERT` i `UPDATE` promene. `NOT VALID` je podržan za određene tipove ograničenja, uključujući `CHECK` i `FOREIGN KEY`, ali nije univerzalna opcija za svaki constraint.

`CHECK` izrazi ne odbijaju sami po sebi `NULL`: u demonstraciji je `status` takođe `NOT NULL`. Ako pravilo zahteva i postojanje i pripadnost skupu vrednosti, obe osobine moraju biti izražene šemom.

Povezani [SQL fajl](../sql/12_postgresql_administration_UPDATED/06_migrations_demo.sql) prikazuje obe izmene u jednoj prolaznoj transakciji nad `TEMP` tabelama. [Alembic revizije](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/alembic_06_migrations/migrations/versions/1206_0001_add_expiration_date.py) i [druga revizija](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/alembic_06_migrations/migrations/versions/1206_0002_constrain_status.py) sadrže isti obrazac kroz migracioni API.

## 4. Transakcije, zaključavanja i planiranje

PostgreSQL podržava transakcioni DDL za većinu uobičajenih promena šeme, pa se neuspešna promena može zajedno sa DML-om poništiti. To ne znači da je svaka PostgreSQL administrativna naredba dozvoljena unutar transakcije: na primer, `CREATE INDEX CONCURRENTLY` ne može da se izvrši u običnom transakcionom bloku, a postoje i druge naredbe sa posebnim ograničenjima.

`ALTER TABLE` uzima zaključavanje čiji nivo zavisi od konkretne podnaredbe; mnogi oblici koriste snažno zaključavanje. `NOT VALID` i kasnija validacija mogu smanjiti uticaj početne provere starih redova za podržane constraint-e, ali ne znače da promena nema zaključavanje ili trošak. Pre migracije velike tabele proveri zvaničnu dokumentaciju za tačan oblik DDL-a, verziju servera, trajanje operacije i konkurentne upise.

`CREATE INDEX CONCURRENTLY` je korisna posebna operacija kada se indeks pravi nad tabelom kojoj su potrebni upisi tokom izgradnje, ali ne može da se pokrene unutar standardnog transakcionog bloka. Alembic ima `autocommit_block()` za takve slučajeve; njegova upotreba menja granicu transakcije i može potvrditi raniji rad, zato migraciju organizuj tako da neuspeh i delimičan napredak budu razumljivi i popravljivi.

Za promenu koju treba uvoditi dok stara i nova verzija aplikacije mogu privremeno da postoje zajedno, koristi obrazac **expand and contract**: najpre dodaj kompatibilnu nullable kolonu ili novu tabelu, objavi kod koji ume da radi sa starim i novim oblikom, popuni postojeće redove, pređi na novu kolonu, pa tek kasnije ukloni staru strukturu. Ovaj obrazac je posebno koristan kada jedna deployment transakcija ne može bez prekida da obuhvati aplikaciju i bazu.

Za svaku migraciju proceni:

- Koliko redova treba pregledati ili promeniti i koliko dugo će transakcija trajati.
- Koja zaključavanja nastaju i da li aplikacija tokom njih mora da čita ili upisuje tabelu.
- Da li postojeći podaci zadovoljavaju novo pravilo i kako će se naći prekršaji pre validacije.
- Da li se promena može bezbedno vratiti i da li `downgrade` odbacuje podatke.
- Kako ćeš proveriti rezultat i vratiti bazu iz backupa ili point-in-time recovery ako plan migracije ne uspe.

Backupi su deo plana oporavka, a ne zamena za testiranje migracije. Pre produkcione promene testiraj postupak na kopiji i proveri da stvarno možeš da obnoviš backup; ne pokreći nasumični `downgrade` samo zato što je naredba dostupna.

## 5. Alembic i SQLAlchemy 2.0

**Alembic** je alat za upravljanje verzionisanim migracijama SQLAlchemy projekata. Revizija povezuje jedinstveni `revision` sa `down_revision`; `upgrade()` primenjuje promenu, a `downgrade()` definiše mogući povratak. Alembic izvršava samo revizije koje nedostaju u odnosu na upisano stanje baze.

U uobičajenom aplikacionom projektu Alembic komande su, na primer:

```bash
alembic revision -m "add gift card expiration date"
alembic upgrade head
alembic current
alembic history
alembic downgrade -1
```

`alembic revision --autogenerate` može da pripremi predlog razlike između SQLAlchemy `MetaData` opisa i baze, ali generisani fajl mora da se pregleda i dopuni. Autogenerate ne može pouzdano da zaključi svaku nameru: preimenovanje često izgleda kao uklanjanje i dodavanje, a poslovno pravilo za backfill podataka zahteva da ga napiše programer.

Tipična revizija može da koristi `op.add_column()`, `op.execute()` za preračunavanje postojećih redova i `op.alter_column()` za konačni `NOT NULL`. `Base.metadata.create_all()` nije zamena za migracije: on kreira objekte koji nedostaju, ali ne predstavlja verzionisani i pregledljivi lanac promene postojeće šeme.

U ovom kursu [Python demonstracija](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/06_migrations.py) poziva Alembic programatski na istoj SQLAlchemy konekciji na kojoj je otvorena spoljašnja transakcija. [Alembic konfiguracija](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/alembic_06_migrations/alembic.ini) namerno ne sadrži URL ili lozinku; runner prosleđuje proverenu konekciju ka `sql_learning` i stavlja version table u izolovanu probnu šemu.

Python demonstracija namerno poništava celu transakciju i nakon uspešnog Alembic `upgrade head` toka. Zato je njen `env.py` konfigurisan da zahteva prosleđenu konekciju; nemoj pokretati `alembic upgrade head` direktno nad Brightwater-om, Chinook-om ili bazom aplikacije. U stvarnom projektu se koriste odgovarajući konfiguracioni fajl, tajne van repozitorijuma, odobrena ciljna baza i deployment postupak koji namerno potvrđuje migraciju.

## 6. Bezbedno pokretanje demonstracija

Pokreni ceo [CLI runner](../playground/cli/17_postgresql_migrations.sh) iz korena repozitorijuma:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/17_postgresql_migrations.sh
```

Runner prvo proverava PostgreSQL 19 endpoint i bazu `sql_learning`, zatim pokreće SQL migracioni primer i Alembic/SQLAlchemy primer. SQL primer koristi samo `TEMP` tabele, a Alembic primer koristi jedinstvenu, izolovanu šemu unutar transakcije koja se na kraju eksplicitno vraća; nijedan primer ne menja Brightwater, Chinook, `public` tabele, `alembic_version` tabelu kursne baze ili bazu aplikacije.

Python primer može da se pokrene i zasebno iz korена repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/06_migrations.py
```

Nemoj ručno izvršavati samo deo SQL fajla: guard migracije zavisi od prethodnog stanja, a test odbijenog `INSERT`-a koristi unutrašnji blok koji hvata tačno očekivani `CHECK` prekršaj. Pokretanje punog fajla kroz `psql` runner čuva jedan redosled i jednu konekciju; `ROLLBACK` uklanja demonstracionu transakciju.

Posle runner-a možeš potvrditi da Alembic demo šema nije ostala u bazi:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning \
  -v ON_ERROR_STOP=1 -Atc \
  "SELECT to_regnamespace('migration_demo_12_06') IS NULL;"
```

Očekivani rezultat je `t`. SQL demo tabele su privremene i vezane za svoju `psql` sesiju; zatvaranjem konekcije nestaju, dok završni `ROLLBACK` poništava i DDL i DML iz transakcije.

## 7. Samostalne vežbe

1. Objasni zašto nova kolona u primeru prvo može da prima `NULL`, zatim se popunjava, a tek potom dobija `NOT NULL`.
2. Izmeni sintetičko pravilo u sopstvenoj kopiji primera tako da `expires_on` bude izveden iz drugog eksplicitnog pravila; objasni zašto ne treba nagađati poslovno značenje.
3. Objasni razliku između dodavanja `CHECK ... NOT VALID` ograničenja i `VALIDATE CONSTRAINT`.
4. Pokreni Alembic primer i pronađi reviziju koju čuva `alembic_version`; zatim objasni zašto se ceo probni objekat uklanja rollback-om.
5. Zašto `CREATE INDEX CONCURRENTLY` zahteva drugačiji transakcioni plan od običnog `ALTER TABLE`?
6. Navedi podatke koji bi se izgubili `downgrade`-om koji uklanja `expires_on` i opiši kako bi procenio da li je povratak prihvatljiv.
7. Objasni zašto `--autogenerate` mora da se pregleda i zašto `metadata.create_all()` nije migracioni sistem.
8. Pokreni završnu `to_regnamespace()` proveru i potvrdi da runner nije ostavio `migration_demo_12_06` šemu.

## Sažetak

- Migracija je uređena, verzionisana promena šeme ili podataka; njen početni uslov, rezultat i plan oporavka moraju biti poznati.
- SQLite primer koristi `user_version`; PostgreSQL projekti često koriste Alembic revizije i tabelu `alembic_version`.
- Kod dodavanja obavezne vrednosti postojećoj tabeli prvo uvedi kompatibilnu strukturu, popuni stare redove, proveri rezultat i tek onda nametni ograničenje.
- `NOT VALID` i `VALIDATE CONSTRAINT` omogućavaju fazno uvođenje podržanih constraint-a, ali ne popravljaju podatke i ne uklanjaju potrebu za procenom zaključavanja.
- PostgreSQL transakcioni DDL je koristan, ali ne važi za svaku administrativnu naredbu; migracije sa `CONCURRENTLY` zahtevaju posebnu granicu transakcije.
- Brightwater ostaje read-only; ovaj kursni demo koristi samo sintetičke objekte u `sql_learning` i poništava ih.

## Zvanična dokumentacija

- [PostgreSQL 19 — `ALTER TABLE`](https://www.postgresql.org/docs/19/sql-altertable.html)
- [PostgreSQL 19 — `CREATE INDEX` i `CONCURRENTLY`](https://www.postgresql.org/docs/19/sql-createindex.html)
- [PostgreSQL 19 — transakcioni blokovi](https://www.postgresql.org/docs/19/sql-begin.html)
- [Alembic — tutorial](https://alembic.sqlalchemy.org/en/latest/tutorial.html)
- [Alembic — autogenerate](https://alembic.sqlalchemy.org/en/latest/autogenerate.html)
- [Alembic — operacije migracija](https://alembic.sqlalchemy.org/en/latest/ops.html)
