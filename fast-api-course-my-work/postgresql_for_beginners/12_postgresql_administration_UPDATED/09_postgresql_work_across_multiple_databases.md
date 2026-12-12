# 09 — Rad sa više PostgreSQL baza

Ova lekcija je PostgreSQL par SQLite lekcije [12/09 — Rad sa više baza](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md). SQLite može da pridruži drugi `.db` fajl istoj konekciji pomoću `ATTACH DATABASE`, dok PostgreSQL konekcija u datom trenutku radi unutar jedne izabrane baze. PostgreSQL zato koristi drugi obrazac: `psql` može da promeni cilj pomoću `\connect`, aplikacija može da otvori zasebne konekcije, a `postgres_fdw` ili `dblink` mogu da izlože udaljene podatke u upitu kada su administrativno konfigurisani.

SQLite izvorna lekcija koristi glavnu Brightwater datoteku i zasebni `archive.db` sa prošlogodišnjim porudžbinama. U kursnom PostgreSQL klasteru nije pripremljena posebna Brightwater archive baza, pa ova vežba ne kreira novu bazu niti pretpostavlja da su postojeće baze arhivske kopije jedna druge. Umesto toga, read-only primer proverava postojeće `brightwater_postgresql_practice` i `chinook_postgresql_practice` baze, a SQLAlchemy zatim prenosi samo njihove zbirne brojeve redova u privremenu tabelu u `sql_learning`; to demonstrira zasebne konekcije, ne spajanje osoba ili transakcija iz dva ista poslovna skupa.

## Ciljevi lekcije

- Razlikovati PostgreSQL klaster, bazu, šemu i konekciju, kao i njihovu vezu sa SQLite datotekama i `ATTACH` aliasima.
- Prebaciti `psql` klijenta sa jedne baze na drugu pomoću `\connect` i potvrditi stvarni cilj pomoću `\conninfo` i `current_database()`.
- Razumeti zašto običan PostgreSQL upit ne može da koristi `database.schema.table` niti da spoji dve baze samo dodavanjem prefiksa.
- Izabrati između odvojenih SQLAlchemy konekcija, `postgres_fdw`, `dblink` i pripreme izveštajne/staging baze.
- Razlikovati SQL poređenje redova od backup-a i replikacije i ne poistovećivati `sqldiff` ili `sqlite3_rsync` sa PostgreSQL alatima.
- Održati Brightwater i Chinook read-only, a svaku probnu materializaciju ograničiti na `TEMP` tabelu u `sql_learning` i završiti `ROLLBACK`-om.

## 1. Klaster, baza, šema i konekcija

**PostgreSQL klaster** je skup baza kojima upravlja jedna pokrenuta PostgreSQL serverska instanca. Na kursnom PostgreSQL 19 klasteru na portu `5433` postoje, između ostalih, `brightwater_postgresql_practice`, `chinook_postgresql_practice` i `sql_learning`. **Baza** je zaseban prostor podataka; **šema** je imenovani prostor za objekte unutar jedne baze, na primer `public.customers`; **konekcija** se uspostavlja prema tačno jednoj bazi i njen identitet se može proveriti pomoću `current_database()`.

SQLite `ATTACH` uvede dodatni fajl u namespace iste konekcije, pa `main.orders` i `archive.orders` mogu biti dostupni u istom SQL iskazu. U PostgreSQL-u `public.customers` kvalifikuje tabelu šemom unutar trenutno izabrane baze, ali `brightwater_postgresql_practice.public.customers` nije standardni način da se iz druge baze čita Brightwater tabela. Za upit koji stvarno pristupa udaljenoj bazi potreban je drugi klijentski priključak, foreign data wrapper ili drugi eksplicitni prenosni mehanizam.

```mermaid
flowchart LR
    P["PostgreSQL 19 klaster :5433"] --> B["brightwater_postgresql_practice"]
    P --> C["chinook_postgresql_practice"]
    P --> S["sql_learning"]
    B --> EB["Brightwater SessionLocal<br/>read-only"]
    C --> EC["Chinook SessionLocal<br/>read-only"]
    EB --> APP["Aplikacioni izveštaj"]
    EC --> APP
    APP --> TEMP["sql_learning TEMP staging"]
```

Važno je razlikovati zajednički klaster od zajedničke baze: baze mogu deliti server, port i klaster, a ipak ostaju odvojeni SQL konteksti. PostgreSQL foreign key ograničenja povezuju tabele unutar jedne baze; ona ne proveravaju referencu ka tabeli u drugoj bazi.

## 2. Prebacivanje baze u `psql`-u

`psql` meta-komanda `\connect` (skraćeno `\c`) zatvara trenutnu vezu i uspostavlja novu prema izabranoj bazi. Ako se navedu samo ime baze, postojeći host, port i korisnik se zadržavaju; zato se prvo poveži na eksplicitni kursni port, a zatim proveri rezultat posle svakog prebacivanja:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

U `psql` promptu:

```text
\conninfo
SELECT current_database(), current_setting('port');
\connect chinook_postgresql_practice
\conninfo
SELECT current_database(), current_setting('port');
```

`SELECT current_database()` je SQL koji izvršava server, dok su `\conninfo` i `\connect` komande samog `psql` klijenta. `\connect` nije SQL naredba i neće raditi iz Python `Session.execute()` ili običnog SQL alata. U SQLAlchemy aplikaciji isti koncept predstavlja drugačiji `Engine`/konekcioni URL ili drugačiji `SessionLocal`, a ne promena imena baze u tekstu upita.

## 3. SQL upiti, kvalifikacija i skupovni operatori

Jedan PostgreSQL SQL iskaz vidi lokalne objekte u bazi na koju je njegova konekcija povezana. Kvalifikacija `schema.table` rešava dvosmislenost između šema iste baze, na primer `public.customers` i `reporting.customers`; ne bira drugu bazu. Ako SQLAlchemy kod otvori dve sesije, prva može pročitati Brightwater, a druga Chinook, ali nijedna sesija ne može da referencira drugu bazu kao treći deo imena tabele.

`UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT` kombinuju rezultatne skupove koji su dostupni istom upitu. Oni ne uspostavljaju vezu sa drugom bazom. `UNION ALL` zadržava sve redove, dok `UNION` uklanja duplikate na osnovu svih izabranih kolona; ako se kombinuju rezultati preuzeti iz više baza u aplikaciji, izvor treba sačuvati kao deo ključa, jer se `customer_id = 42` u Brightwater-u ne mora odnositi na istu osobu kao `customer_id = 42` u Chinook-u.

U ovoj radnoj kopiji read-only provere daju 500 redova u `public.customers` baze `brightwater_postgresql_practice` i 59 redova u istoimenoj tabeli baze `chinook_postgresql_practice`. Zbir 559 je broj redova pročitanih iz dva različita kursna skupa, a ne broj jedinstvenih kupaca niti dokaz da su podaci duplikati. SQL skripta iz vežbe izvršava isti lokalni upit odvojeno nad obe baze i ispisuje `current_database()` da se izvor ne bi pomešao.

## 4. Načini pristupa podacima iz više baza

### 4.1 Zasebne konekcije u aplikaciji

Ovo je najjednostavniji i najjasniji izbor kada aplikacija već zna kako da pristupi svakoj bazi. Svaki `Engine` ima svoj URL i connection pool, svaka sesija šalje upite samo u jednu bazu, a aplikacija prenosi potrebne rezultate u memoriji ili u staging tabelu. Ovo je i obrazac praktične vežbe: postojeći `SessionLocal` iz Brightwater i Chinook paketa otvara odvojene read-only transakcije; dodatni scratch `Engine` piše samo sažetke u privremenu tabelu `sql_learning`.

Ovaj obrazac je pogodan za mali broj redova ili zbirne rezultate, ali aplikacija mora sama da definiše vreme očitavanja, timeout-e, delimične greške i retry pravila. Dve odvojene `REPEATABLE READ` transakcije ne garantuju da su njihovi snapshot-i nastali u istom trenutku, pa izveštaj o podacima koji menjaju obe baze mora imati jasno definisanu doslednost.

### 4.2 `postgres_fdw`

`postgres_fdw` je PostgreSQL foreign data wrapper (FDW): proširenje koje predstavlja tabele sa udaljenog PostgreSQL servera kao **foreign table** objekte u lokalnoj bazi. Nakon administrativne konfiguracije može se pisati lokalni SQL koji spaja običnu lokalnu tabelu sa foreign tabelom. Konfiguracija tipično zahteva instalirano proširenje, foreign server, user mapping i foreign table definicije ili `IMPORT FOREIGN SCHEMA`; udaljeni korisnik treba da ima samo neophodne privilegije, a tajne se obezbeđuju van versioned SQL fajlova.

Sledeći primer je samo konfiguraciona skica, nije deo izvršive vežbe: nazivi servera, hosta, remote role i šeme su ilustrativni, a ne postoje u kursnom klasteru. Potrebna je odgovarajuća ekstenzija i privilegije administratora/DBA; nemoj je pokretati nad Brightwater-om ili Chinook-om.

```sql
CREATE EXTENSION postgres_fdw;

CREATE SERVER archive_server
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (host 'db.example', port '5433', dbname 'archive_db');

CREATE USER MAPPING FOR CURRENT_USER
SERVER archive_server
OPTIONS (user 'report_reader');

CREATE SCHEMA archive_remote;

IMPORT FOREIGN SCHEMA public
LIMIT TO (orders, order_items)
FROM SERVER archive_server
INTO archive_remote;
```

`IMPORT FOREIGN SCHEMA` u lokalnoj bazi kreira opise foreign tabela; sam po sebi ne kopira sve udaljene redove. Čitanje foreign tabele i dalje zahteva udaljenu konekciju i odgovarajuću autentifikaciju. `postgres_fdw` može da prosledi deo filtriranja i agregacije udaljenom serveru, ali performanse zavise od mreže, plana upita, kompatibilnosti tipova i količine podataka koji se prenose.

### 4.3 `dblink` i izveštajna baza

`dblink` je ekstenzija za slanje upita kroz eksplicitnu udaljenu konekciju i vraćanje rezultata u lokalni upit. Može biti koristan u starijim sistemima ili u uskom administrativnom zadatku, ali je manje transparentan od foreign-table pristupa i zahteva pažljivo upravljanje konekcijom, tipovima vraćenih kolona i poverljivim podacima za autentifikaciju. Za novi PostgreSQL dizajn najpre proceni `postgres_fdw`; nijedno od ova dva proširenja nije uključeno ili konfigurisano za ovu vežbu.

Za redovne izveštaje nad mnogo podataka često je prikladnije kontrolisano ETL/ELT punjenje izveštajne baze: podaci se prenose u staging, proveravaju se duplikati, broj redova, šema i poslovna pravila, a zatim se objavljuje kompletan rezultat. Ako su zapisi i njihove integritetske veze uvek jedna transakciona celina, obično je bolje držati ih u istoj PostgreSQL bazi nego graditi aplikacionu imitaciju međubaznih foreign key ograničenja.

## 5. Poređenje, backup i održavanje kopije

SQLite alat `sqldiff` generiše SQL promene između dva SQLite fajla; PostgreSQL nema identičan ugrađeni alat koji automatski izbacuje poslovno ispravan `INSERT`/`UPDATE`/`DELETE` diff za proizvoljne dve baze. Za poređenje redova koristi SQL `EXCEPT` kada su obe strane dostupne u istoj bazi, `postgres_fdw` kada je odobren i podešen, ili kontrolisan izvoz/staging i aplikacionu validaciju. Pre poređenja moraš odrediti da li porediš sve kolone, ključeve, verzije ili poslovno značenje redova.

`pg_dump` pravi logički dump jedne baze i može da se vrati pomoću `psql` ili `pg_restore`, u zavisnosti od formata; postupak je obrađen u [lekciji 12/03](./03_postgresql_backup_and_restore.md). `pg_dumpall` može da izveze više baza i cluster-wide objekte, ali pojedinačni dump-ovi baza nisu automatski jedan zajednički vremenski snapshot. Ako je potreban oporavak celog klastera u tačno definisanu tačku, proučavaju se fizički backup, WAL arhiviranje i point-in-time recovery.

`sqlite3_rsync` šalje promenjene SQLite stranice i nema jednostavan PostgreSQL ekvivalent na nivou jedne baze. `pg_basebackup` je PostgreSQL alat za fizički backup celog klastera, a streaming/logical replication rešavaju različite scenarije replikacije; nijedno nije samo „rsync jedne live baze“. PostgreSQL upravlja data directory-jem i WAL-om, zato ne kopiraj aktivni `PGDATA` običnim `cp`/`rsync`-om kao da je SQLite `.db` fajl. Za izbor alata proveri [PostgreSQL backup dokumentaciju](https://www.postgresql.org/docs/19/backup.html), [SQL dump](https://www.postgresql.org/docs/19/backup-dump.html) i [`pg_basebackup`](https://www.postgresql.org/docs/19/app-pgbasebackup.html).

## 6. Integritet i transakcije preko granice baze

Foreign key, unique i check ograničenja važe u bazi u kojoj su definisana; PostgreSQL ne može deklarativnim `FOREIGN KEY` ograničenjem da garantuje da ključ postoji u drugoj bazi. Ako se podaci prebacuju aplikacionim putem, zabeleži stabilan izvorni ključ, validiraj roditeljske i zavisne redove, upiši batch u staging, potvrdi rezultat i tek potom označi ili ukloni izvorne redove prema unapred definisanoj politici.

Kada aplikacija koristi dva obična SQLAlchemy `Session` objekta, svaki poseduje sopstvenu transakciju. Potvrda Brightwater sesije ne potvrđuje automatski Chinook ili `sql_learning` sesiju; ako drugi korak ne uspe, prva baza se neće sama vratiti unazad. Zato su idempotentni koraci, evidencija prenosa i reconciliation važni za međubazne tokove. Distributed transaction ili FDW transakcioni tok zahtevaju zasebnu procenu kvarova, oporavka i administrativnog podešavanja i nisu demonstrirani na kursnim bazama.

U ovoj lekciji su izvori striktno read-only. Jedini SQLAlchemy upis je u `TEMP` tabelu scratch baze `sql_learning`, pa rollback uklanja privremeni rezultat i ne ostavlja trajnu izmenu.

## 7. SQLAlchemy 2.0 obrazac

SQLAlchemy `Engine` predstavlja konekcioni izvor i njegov pool, a `Session` vodi ORM/Core upite i transakciju za jednu konkretnu konekciju. Za više PostgreSQL baza napravi ili koristi poseban engine/session factory za svaku bazu; nemoj pokušavati da dodaš naziv druge baze ispred tabele u `text()` upitu. U kursu već postoje `Brightwater SessionLocal` i `Chinook SessionLocal`, oba podešena read-only.

Osnovni obrazac je da svaki izvor očita svoj rezultat u zasebnoj read-only transakciji, a zatim aplikacioni kod kombinuje samo potrebne vrednosti:

```python
with BrightwaterSessionLocal() as session:
    with session.begin():
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        brightwater_rows = session.execute(
            text("SELECT count(*) FROM public.customers")
        ).scalar_one()

with ChinookSessionLocal() as session:
    with session.begin():
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        chinook_rows = session.execute(
            text("SELECT count(*) FROM public.customers")
        ).scalar_one()

combined_rows = int(brightwater_rows) + int(chinook_rows)
```

Izvršivi [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.py) dodatno proverava svaku ciljnu bazu i server, zatim prenosi samo dva sažetka u privremenu tabelu `sql_learning`. Ta tabela se u istoj transakciji proverava i vraća pomoću `ROLLBACK`; primer ne poziva `Base.metadata.create_all()` i ne menja nijednu trajnu tabelu.

## 8. Pokretanje vežbe

Čisti [SQL primer](../sql/12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.sql) proverava konekciju i broj redova u trenutno izabranoj bazi u `REPEATABLE READ READ ONLY` transakciji. [psql primer](../playground/cli/20_postgresql_work_across_multiple_databases.txt) koristi `\connect` da isti SQL fajl pokrene prvo nad Brightwater-om, a zatim nad Chinook-om. Objedinjeni runner proverava PostgreSQL 19, port `5433` i sva tri očekivana imena baza pre SQLAlchemy scratch demonstracije:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/20_postgresql_work_across_multiple_databases.sh
```

Pokreni runner iz korena repozitorijuma. Ne pravi archive bazu, ne menjaj port i ne pokreći dodatne FDW/`dblink` naredbe na kursnom klasteru; teorijski primer njihove konfiguracije služi samo za poređenje mogućih arhitektura.

## 9. Vežbe i samoprovera

1. Objasni razliku između SQLite `ATTACH DATABASE` i PostgreSQL klastera sa više baza.
2. Pokreni `\connect` iz [psql vežbe](../playground/cli/20_postgresql_work_across_multiple_databases.txt) i posle svake promene proveri `\conninfo` i `current_database()`.
3. Zašto `public.customers` bira šemu u trenutnoj bazi, a `brightwater_postgresql_practice.public.customers` ne predstavlja validan direktan međubazni upit?
4. Zašto `UNION ALL`, `INTERSECT` i `EXCEPT` ne otvaraju sami po sebi drugu PostgreSQL bazu?
5. Uporedi zasebne SQLAlchemy sesije, `postgres_fdw` i `dblink`; navedi koji od tih pristupa je stvarno podešen u kursnoj vežbi.
6. Objasni zašto foreign key ne može da garantuje postojanje povezanog reda u drugoj bazi.
7. Zašto se potvrda jedne SQLAlchemy transakcije ne može smatrati potvrdom druge baze?
8. Zašto 559 redova u praktičnom izveštaju nije dokaz o 559 jedinstvenih ljudi?
9. Zašto `pg_dump`, `pg_dumpall` i `pg_basebackup` nisu međusobno zamenljivi ni direktne kopije `sqldiff`/`sqlite3_rsync` alata?
10. Pokreni runner i potvrdi da su Brightwater i Chinook upiti read-only, a da je TEMP staging tabela nestala nakon rollback-a.

## Sažetak

- Jedna PostgreSQL konekcija radi u jednoj izabranoj bazi; `schema.table` ne služi za prelazak u drugu bazu.
- `psql \connect`, odvojeni SQLAlchemy engine-i/sesije, `postgres_fdw` i `dblink` različiti su načini za rad sa više baza i zahtevaju različit nivo konfiguracije.
- SQL set operatori kombinuju upite u istom SQL kontekstu; kod aplikacionog spajanja treba zadržati identitet izvora i ne tretirati iste ID-jeve iz različitih baza kao istu osobu.
- PostgreSQL nema identičan ugrađeni `sqldiff` ili SQLite file-sync postupak; backup, poređenje i replikacija imaju različite PostgreSQL alate.
- Brightwater i Chinook ostaju read-only, a scratch rezultat se čuva samo u `TEMP` tabeli `sql_learning` i uklanja rollback-om.

## Zvanična dokumentacija

- [PostgreSQL 19 — `postgres_fdw`](https://www.postgresql.org/docs/19/postgres-fdw.html)
- [PostgreSQL 19 — `dblink`](https://www.postgresql.org/docs/19/dblink.html)
- [PostgreSQL 19 — `psql` meta-komande](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — SQL dump i više baza](https://www.postgresql.org/docs/19/backup-dump.html)
- [PostgreSQL 19 — `pg_basebackup`](https://www.postgresql.org/docs/19/app-pgbasebackup.html)
- [SQLAlchemy 2.0 — `Session`](https://docs.sqlalchemy.org/en/20/orm/session.html)
