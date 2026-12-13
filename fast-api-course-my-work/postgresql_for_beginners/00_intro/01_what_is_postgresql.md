# 01 — Šta je PostgreSQL: sistem baze podataka, server i klijent

## Cilj lekcije

U ovoj lekciji upoznaćeš PostgreSQL kao objektno-relacioni sistem za upravljanje bazom podataka, sa relacionim modelom kao osnovom, i razlikovaćeš PostgreSQL server, logičku bazu, SQL jezik i klijentski program `psql`. Razumevanje ovih razlika je važno jer se PostgreSQL-u ne pristupa otvaranjem jednog `.db` fajla: klijent uspostavlja konekciju sa serverom, bira bazu i šalje joj SQL naredbe.

Primeri su samo za čitanje i koriste PostgreSQL 19 klaster na portu `5433`, bazu `sql_learning` i lokalnu konekciju preko Unix socket-a. PostgreSQL 16 klaster na portu `5432` je odvojen; uvek proveri port pre povezivanja.

---

## Šta je PostgreSQL?

**Sistem za upravljanje bazom podataka** (DBMS — _Database Management System_) je softver koji omogućava **kreiranje, čitanje i menjanje podataka, čuvanje strukture baze i sprovođenje pravila pristupa i integriteta**.

**Relacioni DBMS** (RDBMS - _Relational Database Management System_) je softver koji **organizuje podatke u relacije** koje se obično predstavljaju **tabelama, kolonama i redovima**, a veze među podacima opisuju se **ključevima i ograničenjima.**

`PostgreSQL` je **objektno-relacioni sistem za upravljanje bazom podataka** (ORDBMS): njegov osnovni model je relacioni, a podržava i proširenja poput korisnički definisanih tipova. Serverski deo upravlja bazama i njihovim objektima (**tabelama, indeksima, sekvencama, funkcijama i slično**), proverava autentifikaciju i dozvole i izvršava upite koje šalju klijenti (**programi koji se povezuju sa serverom**, npr. `psql` ili `FastAPI` aplikacija).

`SQL` je **standardizovani jezik** za definisanje strukture, upite i promene podataka u relacionim bazama. PostgreSQL podržava veliki deo SQL standarda i dodaje sopstvena proširenja, pa činjenica da različiti sistemi koriste SQL ne znači da je svaka njihova naredba potpuno prenosiva između sistema.

PostgreSQL softverska distribucija obuhvata **serverski program i prateće alate**, uključujući klijentski program `psql`. Server upravlja bazama i obrađuje upite; `psql` je odvojen program koji serveru šalje SQL naredbe i prikazuje rezultate.

| Pojam             | Šta predstavlja                                          | Primer                                       |
| ----------------- | -------------------------------------------------------- | -------------------------------------------- |
| PostgreSQL        | Objektno-relacioni sistem za upravljanje bazama podataka | Serverski program i prateći klijentski alati |
| SQL               | Jezik za definisanje, čitanje i menjanje podataka        | `SELECT current_database();`                 |
| Server            | Pokrenuta serverska instanca koja prihvata konekcije     | PostgreSQL 19 koji sluša na portu `5433`     |
| Baza (`database`) | Logički izabrana baza kojom upravlja server              | `sql_learning`                               |
| Klijent           | Program koji se povezuje sa serverom                     | `psql` ili FastAPI aplikacija                |
| `psql`            | PostgreSQL klijentski alat za komandnu liniju            | Program kojim šalješ SQL serveru             |

`PostgreSQL` server, **baza** i `psql` **nisu** nazivi koji se koriste za **istu stvar u smislu funkcionalnosti i uloge koje imaju u sistemu.**

Početnici često **prave grešku** misleći da pokretanje `psql` automatski pokreće server ili da `psql` sadrži bazu.

**VAŽNO:** Ne treba mešati uloge klijenta i servera. Istina je da **pokretanje `psql` ne pokreće `PostgreSQL` server, a `psql` ne sadrži bazu koju otvara sa diska.**

**Klijent** (`psql` ili neki drugi klijentski program) uspostavlja konekciju sa **već pokrenutim** `PostgreSQL` serverom i radi sa izabranom bazom.

`PostgreSQL` **server** upravlja bazama i izvršava SQL upite koje mu klijenti pošalju. `psql` šalje SQL i prikazuje odgovore, a ima i sopstvene meta-komande, poput `\conninfo`, koje nisu SQL naredbe.

---

## Kako klijent komunicira sa PostgreSQL serverom?

**Klijent** šalje zahtev preko **konekcije**. **Konekcija** može koristiti **mrežni `TCP` protokol ili lokalni `Unix socket`**. U oba slučaja zahtev obrađuje **`PostgreSQL` server**. Server **proverava** konekciju i dozvole, **izvršava** `SQL` upite u izabranoj bazi i **vraća** rezultate klijentu.

```mermaid
flowchart LR
    terminal["Terminal"] --> psql["psql klijent"]
    app["FastAPI aplikacija"] --> driver["SQLAlchemy + PostgreSQL drajver"]
    psql -->|"SQL zahtev"| psql_conn["Konekcija"]
    driver -->|"SQL zahtev i parametri"| driver_conn["Konekcija"]
    psql_conn -->|"zahtev"| server["PostgreSQL serverska instanca<br/>(glavni, backend i pozadinski procesi)"]
    driver_conn -->|"zahtev"| server
    server -->|"rezultat ili greška"| psql_conn
    server -->|"rezultat ili greška"| driver_conn
    psql_conn --> psql
    driver_conn --> driver
    server -->|"upravlja"| cluster["PostgreSQL klaster"]
    cluster -->|"sadrži"| database["Izabrana baza, npr. sql_learning"]
```

**PostgreSQL server** upravlja **direktorijumom podataka klastera** (_data directory_). Klijentski programi ne otvaraju niti menjaju fajlove baze direktno, već koriste konekciju kako bi slali zahteve serveru.

**Tablespace** je objekat koji **određuje lokaciju na disku za fizičke fajlove baze** (_physical storage location_), pa **fajlovi tabela i indeksa** mogu biti smešteni i izvan glavnog direktorijuma podataka ako je u pitanju dodatni tablespace definisan od strane administratora.

U PostgreSQL terminologiji, **klaster baza podataka** (_database cluster_) je skup baza sačuvanih u zajedničkom području podataka i kojima upravlja jedna pokrenuta **PostgreSQL serverska instanca.** Glavni direktorijum podataka klastera ne mora sadržati sve fizičke fajlove: objekti dodeljeni dodatnim tablespace-ovima mogu biti smešteni i na drugim lokacijama.

**NAPOMENA:** „Jedna instanca“ **ne znači** „jedan operativni sistemski proces.“

U ovom kursu koristimo PostgreSQL na Linux-u kroz WSL. U tom okruženju PostgreSQL koristi procesni model po konekciji: glavni `postgres` proces, tradicionalno nazvan `postmaster`, prihvata nove konekcije i pokreće zaseban _backend_ proces za svaku klijentsku konekciju.

- Glavni proces nadzire serversku instancu i prihvata nove konekcije; SQL zahteve obrađuju _backend_ procesi povezani sa klijentima.

- Svaki _backend_ proces obrađuje jednu klijentsku konekciju i izvršava SQL zahteve koji kroz nju stižu. Ovaj opis se odnosi na procesni model PostgreSQL servera u našem Linux/WSL okruženju; ne treba ga predstavljati kao detalj koji važi identično za svaku platformu.

- Dodatni **pozadinski procesi** obavljaju specijalizovane serverske zadatke. Na primer, `WAL writer` upisuje WAL podatke na disk, `checkpointer` sprovodi kontrolne tačke, a `autovacuum` pokreće radnike koji po potrebi izvršavaju `VACUUM` ili `ANALYZE`: `VACUUM` uklanja mrtve verzije redova koje više nisu potrebne nijednoj transakciji i označava njihov prostor za ponovnu upotrebu, dok `ANALYZE` osvežava statistike za planer upita. Običan `VACUUM` uglavnom ne smanjuje fizičku veličinu fajla niti vraća taj prostor operativnom sistemu. To nisu klijentski _backend_ procesi i njihove uloge se razlikuju.

Svi ovi procesi **zajedno** čine jednu instancu i rade nad istim klasterom baza. Backend procesi koordiniraju konkurentan pristup, između ostalog, pomoću zajedničke memorije, semafora i zaključavanja; ne rade kao nezavisni serveri sa zasebnim kopijama baze. Fizičke datoteke kojima upravlja server nalaze se u direktorijumu podataka i, kada su objekti dodeljeni tablespace-u, na njegovoj lokaciji.

Ne mešaj `PostgreSQL`-ov **klaster baza podataka** sa **distribuiranim klasterom** koji čini više servera ili čvorova. `Citus` je `PostgreSQL` **proširenje koje može rasporediti rad preko više čvorova/nodova**, dok je `CockroachDB` distribuirani relacioni sistem. U tim kontekstima reč „klaster“ opisuje drugačiju arhitekturu.

Mi koristimo **lokalni klaster baza podataka** kojom upravlja jedna PostgreSQL serverska instanca na lokalnom računaru.

Na **običnoj lokalnoj instalaciji** često postoji **jedna PostgreSQL serverska instanca koja upravlja jednim klasterom baza.**

**Klaster** može sadržati **više baza**, a svaka **baza** može sadržati više **šema i tabela.**

**Putanja pretrage** (`search_path`) je redosled šema koje se proveravaju za ime objekta navedeno bez prefiksa šeme. Neizmenjeno ime se razrešava kroz tu putanju, a novi objekat se bez eksplicitnog prefiksa šeme podrazumevano kreira u prvoj postojećoj šemi iz putanje. Korisniku je i dalje potrebna privilegija `CREATE` u ciljnoj šemi; nedostatak te privilegije izaziva grešku, a ne automatski prelazak na sledeću šemu. Šema `public` je obično uključena u početnu putanju, ali se ona može prilagoditi, pa `public` nije bezuslovno podrazumevana šema u svim podešavanjima.

Detalji o **bazama, šemama i rolama** obrađuju se u narednoj lekciji.

**Udaljeni PostgreSQL server** je `PostgreSQL` **serverska instanca kojoj klijentski program pristupa sa drugog računara preko mreže.**

**Udaljeni `PostgreSQL` server** može raditi na **fizičkom serveru** (dedikovanom ili deljenom), **virtuelnoj mašini** (npr. `VirtualBox`, `VMware`), **Virtual Private Server-u** (`VPS`-u) ili kao **kupljena cloud usluga** (`Amazon RDS`, `Google Cloud SQL`, `Azure Database for PostgreSQL`).

Termin **„udaljeni“ opisuje mrežni odnos klijenta i servera, a ne određenu vrstu hostinga.** Česta greška je pretpostaviti da je veza automatski bezbedna samo zato što je server udaljen. Za bezbednu komunikaciju i dalje je potrebno koristiti odgovarajuće mrežne protokole i enkripciju.

Što se tiče **mrežnih konekcija**, tipično se koriste **Transmission Control Protocol/Internet Protocol** (`TCP/IP`), po potrebi zaštićen **Transport Layer Security-jem** (`TLS`-om), dok je **Unix socket** (`Unix domain socket`, `UDS`, `AF_UNIX`) **lokalni način povezivanja** na Unix-sličnim sistemima (npr. Linux, macOS, BSD, itd.).

**NAPOMENA:** Ako su PostgreSQL server i klijent pokrenuti unutar iste WSL distribucije, Unix socket je lokalna opcija i ne zahteva TCP/IP. TCP/IP se koristi kada se klijent povezuje preko mreže ili kada konkretna konfiguracija to zahteva. WSL mrežno ponašanje zavisi od toga gde se nalaze klijent i server i od podešavanja sistema, zato nije tačno unapred tvrditi da je TCP/IP uvek praktičniji.

Takođe je bitno napomenuti da **server prima konekcije, proverava autentifikaciju i dozvole, koordinira konkurentan rad klijenata i primenjuje pravila baze.** Više klijenata može istovremeno raditi nad istom bazom, ali sama činjenica da je server udaljen ne čini vezu automatski bezbednom: zaštita zavisi od ispravnih rola i privilegija, mrežnih pravila, autentifikacije i odgovarajuće enkripcije. **Tačna lokacija i organizacija fajlova ostaju detalj kojim upravlja server.**

**NAPOMENA:** U PostgreSQL-u termini **klaster**, **baza**, **šema** i **rola** imaju specifična značenja i biće detaljnije objašnjeni u narednoj lekciji.

---

## PostgreSQL nije SQLite sa drugim nastavkom fajla

U tipičnom SQLite radu aplikacija ili `sqlite3` CLI koristi SQLite biblioteku koja se izvršava unutar procesa klijenta i pristupa fajlu baze. PostgreSQL radi kao poseban serverski proces: `psql` ili aplikacija povezuje se sa serverom, a server upravlja bazama i fajlovima.

| Pitanje                        | SQLite u tipičnom lokalnom radu                             | PostgreSQL                                                                       |
| ------------------------------ | ----------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Ko obrađuje SQL?               | SQLite biblioteka u procesu aplikacije ili CLI-ja           | Zaseban PostgreSQL serverski proces                                              |
| Kako klijent bira bazu?        | Otvara putanju do fajla baze                                | Povezuje se na serverski endpoint (TCP host/port ili lokalni socket) i bira bazu |
| Da li je CLI server?           | Ne; `sqlite3` CLI je klijent koji koristi SQLite biblioteku | Ne; `psql` je klijent koji se povezuje sa PostgreSQL serverom                    |
| Gde se čuvaju fizički fajlovi? | U fajlu ili fajlovima kojima SQLite upravlja                | U PostgreSQL direktorijumu podataka kojim upravlja server                        |

SQLite CLI može da otvori fajl kao glavnu bazu ili da u konekciji koristi `ATTACH DATABASE`. PostgreSQL `psql` komanda `\connect` odnosno `\c` uspostavlja konekciju sa drugom bazom; to nije isto što i SQLite `ATTACH`. PostgreSQL uobičajeno povezuje jednu sesiju sa jednom bazom, dok šeme organizuju tabele unutar te baze. Ove razlike ćemo razraditi u planiranim lekcijama o povezivanju i radu sa postojećom bazom.

---

## Proveri klijenta i server u ovom kursu

Iz korena repozitorijuma možeš u terminalu proveriti verziju instaliranog `psql` klijenta:

```bash
psql --version
```

Ta komanda se izvršava u terminalu, pre ulaska u `psql`. Zatim se poveži sa bezbednom bazom za samostalne primere:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

Ovde `-X` sprečava učitavanje ličnog `psql` startup fajla, `-h /var/run/postgresql` bira lokalni Unix socket direktorijum, `-p 5433` bira odgovarajući socket/server endpoint za PostgreSQL 19, a `-d sql_learning` bira bazu. U ovom lokalnom okruženju konekcija preko Unix socket-a koristi `peer` autentifikaciju; to ne znači da je svaka rola automatski dozvoljena.

U `psql` promptu prikaži aktivnu konekciju i proveri server:

```text
\conninfo
```

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       version() AS server_version;
```

`psql --version` prikazuje verziju **klijentskog programa** na računaru. `SELECT version()` prikazuje verziju **servera** sa kojim je aktivna konekcija uspostavljena. Te verzije ne moraju uvek biti iste; verzijski zavisno ponašanje određuje server. `\conninfo` je `psql` meta-komanda i ne završava se tačka-zarezom, dok je `SELECT` SQL naredba i završava se tačka-zarezom.

| Provera                                    | Gde se izvršava                     | Šta proverava                                     |
| ------------------------------------------ | ----------------------------------- | ------------------------------------------------- |
| `psql --version`                           | Terminal, pre povezivanja           | Verziju instaliranog klijenta                     |
| `\conninfo`                                | `psql` prompt                       | Aktivnu konekciju, bazu, rolu i način povezivanja |
| `SELECT version();`                        | `psql` prompt ili drugi SQL klijent | Verziju PostgreSQL servera                        |
| `SELECT current_database(), current_user;` | `psql` prompt ili drugi SQL klijent | Bazu i PostgreSQL rolu aktivne sesije             |

Prva vežba u [PostgreSQL CLI folderu](../playground/cli/README.md) pokreće ove provere zajedno. Svi upiti su samo za čitanje; ne kreiraju tabele, ne menjaju podatke i ne zahtevaju Chinook bazu.

---

### Pokretanje `psql` CLI-ja iz PostgreSQL ekstenzije

Microsoft PostgreSQL ekstenzija može da otvori interaktivni `psql` terminal za izabranu bazu. U prikazu **PostgreSQL** poveži se sa odgovarajućim serverom, zatim u stablu **Connections** klikni desnim tasterom na čvor baze i izaberi **Connect with PSQL**. Isto možeš pokrenuti iz Command Palette-a izborom komande **PGSQL: Connect with PSQL**. VS Code otvara task terminal nazvan `PSQL: <ime profila>`; u njemu radiš sa pravim `psql` promptom i možeš da uneseš `\conninfo`, a ne samo SQL naredbe. Komanda **Run file with PSQL** ima drugu namenu: izvršava otvoreni SQL fajl umesto da otvori interaktivnu sesiju.

Pre povezivanja proveri profil ekstenzije: kurs koristi PostgreSQL 19 na portu `5433` i bazu `sql_learning`, dok je podrazumevani PostgreSQL port često `5432`. Ekstenzija pokreće `psql` sa podacima profila, zato profil mora odgovarati načinu autentifikacije koji server dozvoljava. Kursna lokalna konekcija je proverena preko Unix socket-a `/var/run/postgresql` i `peer` autentifikacije; ako polje za host u profilu prihvata putanju socket-a, izaberi je. Ako profil ne može da koristi taj način autentifikacije, nemoj menjati serverovu autentifikaciju samo zbog ekstenzije, već koristi prethodno prikazanu proverenu terminalsku komandu.

Ekstenzija koristi instalirani `psql` klijent u svom okruženju. Ako prijavi da ne može da pronađe izvršnu datoteku, prvo proveri `psql --version` u WSL terminalu; ako je potrebno, podesi `pgsql.pgBinaryDirs` na direktorijum koji sadrži `psql` i ponovo učitaj VS Code. Nema potrebe instalirati drugi klijent ako postojeći WSL `psql` radi.

U `psql` promptu `\conninfo` prikazuje detalje aktivne konekcije; u ovom PostgreSQL 19 okruženju rezultat je formatirana tabela. Komanda ne kreira fajl niti menja bazu. Ako je izlaz ranije preusmeren pomoću `\o`, unesi `\o` bez imena fajla da ga vratiš u terminal. Ako se rezultat prikazuje u pager-u i prompt još nije vidljiv, pritisni `q` da se vratiš na `psql` prompt. Ako je prompt već prikazan, možeš odmah nastaviti sa radom. `\q` završava `psql` sesiju, ali VS Code task terminal može ostati otvoren radi pregleda izlaza; tada ga zatvori komandom **Terminal: Kill the Active Terminal Instance** ili dugmetom za gašenje terminala. `Ctrl+D` nije potreban za izlazak iz pager-a.

Zvanično uputstvo: [Use Psql in the Terminal — PostgreSQL extension for Visual Studio Code](https://learn.microsoft.com/en-us/azure/postgresql/development/vs-code-extension/postgresql-terminal).

---

## Kada ima smisla koristiti PostgreSQL?

PostgreSQL je koristan kada aplikacija treba centralizovanu bazu kojoj pristupa više klijenata, kontrolu pristupa kroz role, rad preko mreže ili funkcije servera za upravljanje podacima. SQLite je često jednostavniji izbor za lokalni fajl, ugrađene scenarije, testove i aplikacije kojima ne treba zaseban serverski servis.

Ovo nisu apsolutna pravila izbora: SQLite se može koristiti u web aplikaciji, a PostgreSQL ne mora biti udaljen od aplikacije. Izbor zavisi od načina pristupa, broja i obrasca upisa, operativnih potreba i zahteva za konkurentnim radom. U ovoj oblasti cilj je da razumeš arhitekturu i konekciju; administraciju, optimizaciju i bezbednosna podešavanja obrađivaćemo tek kada budu relevantna.

---

## SQLAlchemy 2.0 veza

SQLAlchemy 2.0 je Python alat koji može da se poveže sa PostgreSQL-om preko odgovarajućeg DBAPI drajvera, kao što je `psycopg`. `Engine` upravlja dijalektom, konekcijama i njihovim skupom, dok ORM `Session` organizuje rad aplikacije sa ORM objektima i koristi `Engine` za izvršavanje naredbi. DBAPI drajver obavlja prenos naredbi i rezultata između Python procesa i servera. Sve su to klijentske komponente: nisu PostgreSQL server, ne čuvaju fajlove baze i ne zamenjuju `psql`. U ovom prvom uvodu ne menjamo aplikacione modele niti pokrećemo SQLAlchemy vežbu.

---

## Provera razumevanja

**1. Koja je razlika između `SQL`-a i `PostgreSQL`-a?**

- Odgovor: `SQL` je standardizovani deklarativni jezik za definisanje struktura i postavljanje upita i drugih operacija nad relacionim bazama. `PostgreSQL` je konkretan open-source sistem za upravljanje bazama podataka koji podržava značajan deo SQL standarda i dodaje sopstvene tipove, funkcije, operatore i druge mogućnosti. Zato je SQL jezik, a PostgreSQL softver koji njime upravlja bazama; SQL upit nije nužno prenosiv bez izmena između različitih sistema, jer svaki može imati svoj dijalekt i proširenja.

**2. Zašto `psql` nije PostgreSQL server niti sama baza?**

- Odgovor: `psql` je klijentski komandno-linijski alat: uspostavlja konekciju sa PostgreSQL serverom, šalje SQL i prikazuje rezultate. Ne pokreće serverski proces niti upravlja fizičkim fajlovima PostgreSQL baze; to radi server. `psql` ipak može čitati i pisati lokalne fajlove za klijentske zadatke, na primer pomoću `\copy` ili preusmeravanjem izlaza sa `\o`; te mogućnosti ne pretvaraju `psql` u server niti znače da on čuva samu bazu.

**3. Ko obrađuje SQL koji `psql` pošalje?**

- Odgovor: PostgreSQL server obrađuje SQL koji klijent pošalje: parsira naredbu, priprema plan i izvršava je, pa rezultate ili grešku vraća klijentu. `psql` prikazuje odgovor, ali ne izvršava SQL logiku baze. Treba razlikovati SQL naredbe od `psql` meta-komandi koje počinju obrnutom kosom crtom: na primer, `\conninfo` i `\q` obrađuje sam klijent, dok pojedine druge meta-komande mogu poslati upite serveru radi dobijanja metapodataka.

**4. Šta prikazuje `psql --version`, a šta `SELECT version()`?**

- Odgovor: `psql --version` prikazuje verziju lokalnog `psql` klijenta, pre povezivanja sa bazom. `SELECT version()` je SQL upit koji se izvršava na aktivnom serveru i vraća njegovu verziju. Klijent i server su odvojeni programi, pa njihove verzije mogu biti različite; za verzijski zavisno ponašanje baze proverava se verzija servera.

**5. Zašto se u ovom kursu navodi port `5433`?**

- Odgovor: U ovom okruženju PostgreSQL 19 kursni klaster sluša na portu `5433`, dok je postojeći PostgreSQL 16 klaster odvojen i koristi port `5432`. Navođenje porta bira željeni serverski endpoint i sprečava slučajno povezivanje sa pogrešnim klasterom; port sam po sebi nije bezbednosna granica niti garantuje izolaciju. Posle povezivanja proveri aktivnu bazu i server pomoću `\conninfo` ili `SELECT version()`.

**6. Po čemu se PostgreSQL konekcija razlikuje od otvaranja SQLite fajla?**

- Odgovor: PostgreSQL koristi klijent-server arhitekturu: klijent se povezuje sa serverom koji obrađuje SQL i upravlja bazom. Server može biti na drugom računaru, ali može raditi i lokalno; u ovom kursu lokalni `psql` se povezuje preko Unix socket-a `/var/run/postgresql`, tako da nije svaka PostgreSQL konekcija mrežna TCP konekcija. SQLite je biblioteka koju aplikacija obično učitava direktno i koja radi sa lokalnim fajlom baze bez posebnog serverskog procesa. SQLite podržava više istovremenih čitalaca, a upisi se serijalizuju tako da u jednom trenutku samo jedna transakcija piše u isti fajl; zato razliku ne treba svesti na „PostgreSQL je za više korisnika, SQLite je samo za jednog“. Izbor zavisi od načina korišćenja, konkurentnosti upisa, operativnih zahteva i okruženja.

**7. Da li SQLAlchemy 2.0 zamenjuje PostgreSQL server? Objasni ulogu klijenta i drajvera.**

- Odgovor: SQLAlchemy 2.0 ne zamenjuje PostgreSQL server; ona je klijentski Python alat koji aplikaciji pruža Core i ORM API. SQLAlchemy dijalekt za PostgreSQL prevodi SQLAlchemy izraze u odgovarajući SQL i parametre, dok DBAPI drajver, na primer `psycopg`, uspostavlja vezu, šalje naredbe i parametre kroz PostgreSQL protokol i vraća rezultate ili greške. PostgreSQL server i dalje parsira i izvršava SQL, upravlja transakcijama i čuva bazu; `Engine` i ORM sesija su delovi klijentske strane koji organizuju konekcije i rad aplikacije.

---

## Izvori za dalje čitanje

- [PostgreSQL 19 — What Is PostgreSQL?](https://www.postgresql.org/docs/19/intro-whatis.html)
- [PostgreSQL 19 — Tutorial: Concepts](https://www.postgresql.org/docs/19/tutorial-concepts.html)
- [PostgreSQL 19 — Architectural Fundamentals](https://www.postgresql.org/docs/19/tutorial-arch.html)
- [PostgreSQL 19 — How Connections Are Established](https://www.postgresql.org/docs/19/connect-estab.html)
- [PostgreSQL 19 — The postgres server](https://www.postgresql.org/docs/19/app-postgres.html)
- [PostgreSQL 19 — Standard Unix Tools](https://www.postgresql.org/docs/19/monitoring-ps.html)
- [PostgreSQL 19 — Routine Vacuuming](https://www.postgresql.org/docs/19/routine-vacuuming.html)
- [PostgreSQL 19 — WAL Configuration](https://www.postgresql.org/docs/19/wal-configuration.html)
- [PostgreSQL 19 — Schemas and the Search Path](https://www.postgresql.org/docs/19/ddl-schemas.html#DDL-SCHEMAS-PATH)
- [PostgreSQL 19 — Tablespaces](https://www.postgresql.org/docs/19/manage-ag-tablespaces.html)
- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — Database Connection Control Functions](https://www.postgresql.org/docs/19/functions-info.html)
- [PostgreSQL 19 — SQL Conformance](https://www.postgresql.org/docs/19/features.html)
- [SQLite — Appropriate Uses for SQLite](https://sqlite.org/whentouse.html)
- [SQLAlchemy 2.0 — Engine Configuration](https://docs.sqlalchemy.org/en/20/core/engines.html)
- [Izvorna SQLite lekcija: Šta je SQLite](../../sqlite_for_beginners/00_intro/01_what_is_sqlite.md)

---
