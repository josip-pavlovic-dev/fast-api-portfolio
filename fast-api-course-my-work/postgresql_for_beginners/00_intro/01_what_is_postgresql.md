# 01 — Šta je PostgreSQL: sistem baze podataka, server i klijent

## Cilj lekcije

U ovoj lekciji upoznaćeš PostgreSQL kao objektno-relacioni sistem za upravljanje bazom podataka, sa relacionim modelom kao osnovom, i razlikovaćeš PostgreSQL server, logičku bazu, SQL jezik i klijentski program `psql`. Razumevanje ovih razlika je važno jer se PostgreSQL-u ne pristupa otvaranjem jednog `.db` fajla: klijent uspostavlja konekciju sa serverom, bira bazu i šalje joj SQL naredbe.

Primeri su samo za čitanje i koriste PostgreSQL 19 klaster na portu `5433`, bazu `sql_learning` i lokalnu konekciju preko Unix socket-a. PostgreSQL 16 klaster na portu `5432` je odvojen; uvek proveri port pre povezivanja.

---

## Šta je PostgreSQL?

**Sistem za upravljanje bazom podataka** (DBMS — _Database Management System_) je softver koji omogućava **kreiranje, čitanje i menjanje podataka, čuvanje strukture baze i sprovođenje pravila pristupa i integriteta**.

**Relacioni DBMS** (RDBMS - _Relational Database Management System_) je softver koji **organizuje podatke u relacije** koje se obično predstavljaju **tabelama, kolonama i redovima**, a veze među podacima opisuju se **ključevima i ograničenjima.**

`PostgreSQL` je **objektno-relacioni sistem za upravljanje bazom podataka** (ORDBMS): njegov osnovni model je relacioni, a podržava i proširenja poput korisnički definisanih tipova. Serverski deo upravlja bazama i njihovim objektima (**tabelama, indeksima, sekvencama, funkcijama i slično**). Pri povezivanju proverava autentifikaciju i pravo pristupa izabranoj bazi, a pri izvršavanju naredbi proverava privilegije potrebne za pristup objektima i operacije. Klijenti su programi koji se povezuju sa serverom, npr. `psql` ili `FastAPI` aplikacija.

`SQL` je **standardizovani jezik** za definisanje strukture, upite i promene podataka u relacionim bazama. PostgreSQL podržava veliki deo SQL standarda i dodaje sopstvena proširenja, pa činjenica da različiti sistemi koriste SQL ne znači da je svaka njihova naredba potpuno prenosiva između sistema.

PostgreSQL projekat distribuira **serverski program i prateće klijentske alate**, uključujući `psql`. To su odvojeni programi; operativni sistem može da ih isporučuje u zasebnim paketima, pa instalacija servera ne garantuje da je `psql` instaliran u istom okruženju.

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

**Klijent** uspostavlja konekciju sa određenom krajnjom tačkom PostgreSQL servera. Kod `TCP/IP` veze krajnju tačku određuju adresa servera i port, na primer `localhost:5433`; port je broj koji bira serversku uslugu na toj adresi, a ne bazu. Kod lokalnog `Unix socket`-a komunikacija ne prolazi kroz `TCP/IP` port: klijent koristi lokalnu socket krajnju tačku. U `psql` komandi za socket, `-p` i dalje određuje broj koji se koristi u imenu te krajnje tačke. `psql` zatim održava sesiju preko konekcije i šalje SQL naredbe serveru; server proverava prijavu i dozvolu za bazu, izvršava naredbe i vraća rezultate ili greške.

```mermaid
flowchart LR
    terminal["Terminal"] --> psql["psql klijent"]
    app["FastAPI aplikacija"] --> driver["SQLAlchemy + PostgreSQL drajver"]
    psql -->|"SQL zahtev"| psql_conn["Konekcija<br/>TCP: host + port<br/>ili Unix socket"]
    driver -->|"SQL zahtev i parametri"| driver_conn["Konekcija<br/>TCP: host + port<br/>ili Unix socket"]
    psql_conn -->|"zahtev"| server["PostgreSQL serverska instanca<br/>(glavni, backend i pozadinski procesi)"]
    driver_conn -->|"zahtev"| server
    server -->|"rezultat ili greška"| psql_conn
    server -->|"rezultat ili greška"| driver_conn
    psql_conn --> psql
    driver_conn --> driver
    server -->|"upravlja"| cluster["PostgreSQL klaster"]
    cluster -->|"sadrži"| database["Izabrana baza, npr. sql_learning"]
```

Port, konekcija i mrežni prolaz (`gateway`) nisu isti pojmovi. Uobičajena analogija za port je numerisana vrata kroz koja klijent dolazi do određene usluge na serveru, ali to su logička vrata mrežnog endpoint-a, ne fizički priključak na računaru. Detaljniji primeri za `TCP/IP`, Unix socket i značenje reči `gateway` nalaze se u [Odgovoru 3 u Q&A za Dan 02](../pitanja_i_odgovori_postgresql/dan_02.md#odgovor-3).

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

`search_path` utiče na razrešavanje imena objekata koja nisu napisana sa prefiksom šeme. Njegov odnos sa šemama i privilegijama objašnjen je detaljnije u [sledećoj lekciji](./02_postgresql_cluster_database_schema_roles.md).

Detalji o **bazama, šemama i rolama** obrađuju se u [narednoj lekciji](./02_postgresql_cluster_database_schema_roles.md).

**Udaljeni PostgreSQL server** je `PostgreSQL` **serverska instanca kojoj klijentski program pristupa sa drugog računara preko mreže.**

Klijent može da se poveže sa serverom na istom računaru ili sa udaljenim serverom preko mreže. Za lokalnu vezu može se koristiti Unix socket, a za mrežnu vezu TCP/IP; udaljenost sama po sebi ne garantuje bezbednost. Detalji o izboru endpoint-a i autentifikaciji pripadaju [lekciji o povezivanju pomoću `psql`](./03_connecting_to_postgresql_with_psql.md).

**NAPOMENA:** U PostgreSQL-u termini **klaster**, **baza**, **šema** i **rola** imaju specifična značenja i detaljnije su objašnjeni u [lekciji o klasterima, bazama, šemama i rolama](./02_postgresql_cluster_database_schema_roles.md).

---

## PostgreSQL nije SQLite sa drugim nastavkom fajla

U tipičnom SQLite radu aplikacija ili `sqlite3` CLI koristi SQLite biblioteku koja se izvršava unutar procesa klijenta i pristupa fajlu baze. PostgreSQL radi kao poseban serverski proces: `psql` ili aplikacija povezuje se sa serverom, a server upravlja bazama i fajlovima.

| Pitanje                        | SQLite u tipičnom lokalnom radu                             | PostgreSQL                                                                       |
| ------------------------------ | ----------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Ko obrađuje SQL?               | SQLite biblioteka u procesu aplikacije ili CLI-ja           | Zaseban PostgreSQL serverski proces                                              |
| Kako klijent bira bazu?        | Otvara putanju do fajla baze                                | Povezuje se na serverski endpoint (TCP host/port ili lokalni socket) i bira bazu |
| Da li je CLI server?           | Ne; `sqlite3` CLI je klijent koji koristi SQLite biblioteku | Ne; `psql` je klijent koji se povezuje sa PostgreSQL serverom                    |
| Gde se čuvaju fizički fajlovi? | U fajlu ili fajlovima kojima SQLite upravlja                | U PostgreSQL direktorijumu podataka kojim upravlja server                        |

SQLite CLI može da otvori fajl kao glavnu bazu ili da koristi `ATTACH DATABASE`, dok `psql` može da se poveže sa drugom PostgreSQL bazom pomoću `\connect` (`\c`). Razliku između ova dva postupka detaljnije obrađuje [lekcija o `\connect` i SQLite `ATTACH`](./04_postgresql_switching_databases_vs_sqlite_attach.md).

---

## Proveri klijenta i server u ovom kursu

`psql --version` prikazuje verziju lokalnog klijenta bez povezivanja sa serverom. SQL upit `SELECT version()` prikazuje verziju aktivnog PostgreSQL servera; to su odvojene komponente i njihove verzije mogu da se razlikuju.

```bash
psql --version
```

Posle povezivanja sa serverom, proveru možeš da pokreneš ovim upitom:

```sql
SELECT version();
```

Upit je samo za čitanje. Kursni primeri ciljaju PostgreSQL 19 na portu `5433`; detalje o izboru porta, baze i role, Unix socket-u naspram TCP-a i autentifikaciji obrađuje [lekcija o povezivanju pomoću `psql`](./03_connecting_to_postgresql_with_psql.md). Pojmovi klastera, baze, šeme i role detaljnije su obrađeni u [lekciji 02](./02_postgresql_cluster_database_schema_roles.md), a razlika između `\connect` i SQLite `ATTACH` u [lekciji 04](./04_postgresql_switching_databases_vs_sqlite_attach.md).

Praktični odgovori o formatiranju izlaza, pager-u i Microsoft PostgreSQL ekstenziji ostaju u [dnevnom Q&A fajlu](../pitanja_i_odgovori_postgresql/dan_01.md); nisu potrebni za teorijsko objašnjenje ove lekcije.

---

## Kada ima smisla koristiti PostgreSQL?

**PostgreSQL** je koristan kada aplikacija treba centralizovanu bazu kojoj pristupa više klijenata, kontrolu pristupa kroz role, rad preko mreže ili funkcije servera za upravljanje podacima.

**SQLite** je često jednostavniji izbor za lokalni fajl, ugrađene scenarije, testove i aplikacije kojima ne treba zaseban serverski servis.

Ovo nisu apsolutna pravila izbora: **SQLite** se može koristiti u web aplikaciji, a **PostgreSQL** ne mora biti udaljen od aplikacije. Izbor zavisi od načina pristupa, broja i obrasca upisa, operativnih potreba i zahteva za konkurentnim radom. U ovoj oblasti cilj je da razumeš arhitekturu i konekciju; administraciju, optimizaciju i bezbednosna podešavanja obrađivaćemo tek kada budu relevantna.

---

## SQLAlchemy 2.0 veza

**SQLAlchemy 2.0** je Python alat koji može da se poveže sa `PostgreSQL`-om preko odgovarajućeg `DBAPI` drajvera (_Database API_), kao što je `psycopg`.

`Engine` upravlja dijalektom, konekcijama i njihovim skupom, dok ORM `Session` organizuje rad aplikacije sa ORM objektima i koristi `Engine` za izvršavanje naredbi.

DBAPI drajver (npr. `psycopg`) obavlja prenos naredbi i rezultata između Python procesa i servera. Sve su to klijentske komponente: **nisu `PostgreSQL` server, ne čuvaju fajlove baze i ne zamenjuju `psql`.** One služe za **komunikaciju sa serverom iz aplikacije.** U ovom prvom uvodu ne menjamo aplikacione modele niti pokrećemo SQLAlchemy vežbu.

---

## Provera razumevanja

**1. Koja je razlika između `SQL`-a i `PostgreSQL`-a?**

**Odgovor:** `SQL` je standardizovani deklarativni jezik za definisanje struktura i postavljanje upita i drugih operacija nad relacionim bazama. `PostgreSQL` je konkretan open-source sistem za upravljanje bazama podataka koji podržava značajan deo SQL standarda i dodaje sopstvene tipove, funkcije, operatore i druge mogućnosti. Zato je SQL jezik, a PostgreSQL softver koji njime upravlja bazama; SQL upit nije nužno prenosiv bez izmena između različitih sistema, jer svaki može imati svoj dijalekt i proširenja.

**2. Zašto `psql` nije PostgreSQL server niti sama baza?**

**Odgovor:** `psql` je klijentski komandno-linijski alat: uspostavlja konekciju sa PostgreSQL serverom, šalje SQL i prikazuje rezultate. Ne pokreće serverski proces niti upravlja fizičkim fajlovima PostgreSQL baze; to radi server. `psql` ipak može čitati i pisati lokalne fajlove za klijentske zadatke, na primer pomoću `\copy` ili preusmeravanjem izlaza sa `\o`; te mogućnosti ne pretvaraju `psql` u server niti znače da on čuva samu bazu.

**3. Ko obrađuje SQL koji `psql` pošalje?**

**Odgovor:** PostgreSQL server obrađuje SQL koji klijent pošalje: parsira naredbu, priprema plan i izvršava je, pa rezultate ili grešku vraća klijentu. `psql` prikazuje odgovor, ali ne izvršava SQL logiku baze. Treba razlikovati SQL naredbe od `psql` meta-komandi koje počinju obrnutom kosom crtom: na primer, `\conninfo` i `\q` obrađuje sam klijent, dok pojedine druge meta-komande mogu poslati upite serveru radi dobijanja metapodataka.

**4. Šta prikazuje `psql --version`, a šta `SELECT version()`?**

**Odgovor:** `psql --version` prikazuje verziju lokalnog `psql` klijenta, pre povezivanja sa bazom. `SELECT version()` je SQL upit koji se izvršava na aktivnom serveru i vraća njegovu verziju. Klijent i server su odvojeni programi, pa njihove verzije mogu biti različite; za verzijski zavisno ponašanje baze proverava se verzija servera.

**5. Zašto se u ovom kursu navodi port `5433`?**

**Odgovor:** U ovom okruženju PostgreSQL 19 kursni klaster sluša na portu `5433`, dok je postojeći PostgreSQL 16 klaster odvojen i koristi port `5432`. Navođenje porta bira željeni serverski endpoint i sprečava slučajno povezivanje sa pogrešnim klasterom; port sam po sebi nije bezbednosna granica niti garantuje izolaciju. Posle povezivanja proveri aktivnu bazu i server pomoću `\conninfo` ili `SELECT version()`.

**6. Po čemu se PostgreSQL konekcija razlikuje od otvaranja SQLite fajla?**

**Odgovor:** PostgreSQL koristi klijent-server arhitekturu: klijent se povezuje sa serverom koji obrađuje SQL i upravlja bazom. Server može biti na drugom računaru, ali može raditi i lokalno; u ovom kursu lokalni `psql` se povezuje preko Unix socket-a `/var/run/postgresql`, tako da nije svaka PostgreSQL konekcija mrežna TCP konekcija. SQLite je biblioteka koju aplikacija obično učitava direktno i koja radi sa lokalnim fajlom baze bez posebnog serverskog procesa. SQLite podržava više istovremenih čitalaca, a upisi se serijalizuju tako da u jednom trenutku samo jedna transakcija piše u isti fajl; zato razliku ne treba svesti na „PostgreSQL je za više korisnika, SQLite je samo za jednog“. Izbor zavisi od načina korišćenja, konkurentnosti upisa, operativnih zahteva i okruženja.

**7. Da li SQLAlchemy 2.0 zamenjuje PostgreSQL server? Objasni ulogu klijenta i drajvera.**

**Odgovor:** SQLAlchemy 2.0 ne zamenjuje PostgreSQL server; ona je klijentski Python alat koji aplikaciji pruža Core i ORM API. SQLAlchemy dijalekt za PostgreSQL prevodi SQLAlchemy izraze u odgovarajući SQL i parametre, dok DBAPI drajver, na primer `psycopg`, uspostavlja vezu, šalje naredbe i parametre kroz PostgreSQL protokol i vraća rezultate ili greške. PostgreSQL server i dalje parsira i izvršava SQL, upravlja transakcijama i čuva bazu; `Engine` i ORM sesija su delovi klijentske strane koji organizuju konekcije i rad aplikacije.

---
