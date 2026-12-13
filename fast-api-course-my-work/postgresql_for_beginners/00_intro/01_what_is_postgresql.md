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
    psql --> connection["Konekcija preko socket-a ili TCP-a"]
    driver --> connection
    connection --> server["PostgreSQL serverska instanca<br/>(glavni, backend i pozadinski procesi)"]
    server --> cluster["PostgreSQL klaster"]
    cluster --> database["Izabrana baza, npr. sql_learning"]
    database --> result["Rezultat ili poruka o grešci"]
    result --> psql
    result --> driver
```

PostgreSQL server upravlja direktorijumom podataka klastera; klijentski programi ne otvaraju niti menjaju fajlove baze direktno, već koriste konekciju. **Tablespace** je objekat koji određuje lokaciju na disku za fizičke fajlove baze, pa fajlovi tabela i indeksa mogu biti smešteni i izvan glavnog direktorijuma podataka.

U PostgreSQL terminologiji, **klaster baza podataka** (_database cluster_) je skup baza kojima upravlja jedna pokrenuta PostgreSQL serverska instanca. „Jedna instanca“ ne znači „jedan operativni sistemski proces“: glavni `postgres` proces nadzire server i prihvata konekcije, zaseban _backend_ proces obrađuje svaku klijentsku konekciju, a dodatni pozadinski procesi obavljaju serverske zadatke. Ti procesi zajedno čine jednu instancu i rade nad njenim klasterom baza.

Ne mešaj PostgreSQL-ov **klaster baza podataka** sa distribuiranim klasterom koji čini više servera ili čvorova. `Citus` je PostgreSQL proširenje koje može rasporediti rad preko više čvorova, dok je `CockroachDB` distribuirani relacioni sistem; u tim kontekstima reč „klaster“ opisuje drugačiju arhitekturu.

Na običnoj lokalnoj instalaciji često postoji jedna PostgreSQL serverska instanca koja upravlja jednim klasterom baza. Klaster može sadržati više baza, a svaka baza može sadržati više šema i tabela. Putanja pretrage (`search_path`) je redosled šema koje se proveravaju za ime objekta navedeno bez prefiksa šeme; neizmenjeno ime se razrešava kroz tu putanju, a novi objekat se podrazumevano kreira u prvoj važećoj šemi. Šema `public` je obično uključena u početnu putanju, ali se ona može prilagoditi, pa `public` nije bezuslovno podrazumevana šema u svim podešavanjima. Detalji o bazama, šemama i rolama obrađuju se u narednoj lekciji.

**Udaljeni PostgreSQL server** je PostgreSQL instanca kojoj klijentski program pristupa sa drugog računara preko mreže. Može raditi na fizičkom serveru, virtuelnoj mašini, VPS-u ili kao upravljana cloud usluga; „udaljeni“ opisuje mrežni odnos klijenta i servera, a ne određenu vrstu hostinga. Mrežne konekcije tipično koriste TCP/IP, po potrebi zaštićen TLS-om, dok je Unix socket lokalni način povezivanja na Unix-sličnim sistemima.

Server prima konekcije, proverava autentifikaciju i dozvole, koordinira konkurentan rad klijenata i primenjuje pravila baze. Više klijenata može istovremeno raditi nad istom bazom, ali sama činjenica da je server udaljen ne čini vezu automatski bezbednom: zaštita zavisi od ispravnih rola i privilegija, mrežnih pravila, autentifikacije i odgovarajuće enkripcije. Tačna lokacija i organizacija fajlova ostaju detalj kojim upravlja server.

**NAPOMENA:** U PostgreSQL-u termini **klaster**, **baza**, **šema** i **rola** imaju specifična značenja i biće detaljnije objašnjeni u narednoj lekciji.

---

## PostgreSQL nije SQLite sa drugim nastavkom fajla

U tipičnom SQLite radu aplikacija ili `sqlite3` CLI koristi SQLite biblioteku koja se izvršava unutar procesa klijenta i pristupa fajlu baze. PostgreSQL radi kao poseban serverski proces: `psql` ili aplikacija povezuje se sa serverom, a server upravlja bazama i fajlovima.

| Pitanje                        | SQLite u tipičnom lokalnom radu                             | PostgreSQL                                                    |
| ------------------------------ | ----------------------------------------------------------- | ------------------------------------------------------------- |
| Ko obrađuje SQL?               | SQLite biblioteka u procesu aplikacije ili CLI-ja           | Zaseban PostgreSQL serverski proces                           |
| Kako klijent bira bazu?        | Otvara putanju do fajla baze                                | Povezuje se na server, port i bazu                            |
| Da li je CLI server?           | Ne; `sqlite3` CLI je klijent koji koristi SQLite biblioteku | Ne; `psql` je klijent koji se povezuje sa PostgreSQL serverom |
| Gde se čuvaju fizički fajlovi? | U fajlu ili fajlovima kojima SQLite upravlja                | U PostgreSQL direktorijumu podataka kojim upravlja server     |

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

Ovde `-X` sprečava učitavanje ličnog `psql` startup fajla, `-h /var/run/postgresql` bira lokalni Unix socket direktorijum, `-p 5433` bira PostgreSQL 19 klaster, a `-d sql_learning` bira bazu. U ovom lokalnom okruženju konekcija preko Unix socket-a koristi podešenu lokalnu autentifikaciju; to ne znači da je svaka rola automatski dozvoljena.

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

## Kada ima smisla koristiti PostgreSQL?

PostgreSQL je koristan kada aplikacija treba centralizovanu bazu kojoj pristupa više klijenata, kontrolu pristupa kroz role, rad preko mreže ili funkcije servera za upravljanje podacima. SQLite je često jednostavniji izbor za lokalni fajl, ugrađene scenarije, testove i aplikacije kojima ne treba zaseban serverski servis.

Ovo nisu apsolutna pravila izbora: SQLite se može koristiti u web aplikaciji, a PostgreSQL ne mora biti udaljen od aplikacije. Izbor zavisi od načina pristupa, broja i obrasca upisa, operativnih potreba i zahteva za konkurentnim radom. U ovoj oblasti cilj je da razumeš arhitekturu i konekciju; administraciju, optimizaciju i bezbednosna podešavanja obrađivaćemo tek kada budu relevantna.

---

## SQLAlchemy 2.0 veza

SQLAlchemy 2.0 je Python alat koji može da se poveže sa PostgreSQL-om preko odgovarajućeg DBAPI drajvera, kao što je psycopg. SQLAlchemy `Engine` i ORM sesija su klijentske komponente: šalju SQL serveru i obrađuju njegove rezultate, ali nisu PostgreSQL server, ne čuvaju fajlove baze i ne zamenjuju `psql`. U ovom prvom uvodu ne menjamo aplikacione modele niti pokrećemo SQLAlchemy vežbu.

---

## Provera razumevanja

1. Koja je razlika između `SQL`-a i `PostgreSQL`-a?

- Odgovor: `SQL` je standardizovani jezik za rad sa relacionim bazama podataka, dok je `PostgreSQL` konkretna implementacija baze podataka koja koristi `SQL` i dodaje sopstvena proširenja. U praksi, to znači da se osnovni SQL upiti mogu koristiti u PostgreSQL-u, ali on takođe nudi dodatne funkcionalnosti koje nisu deo standarda SQL-a.

2. Zašto `psql` nije PostgreSQL server niti sama baza?

- Odgovor: `psql` je klijentski alat koji omogućava interakciju sa PostgreSQL serverom. On ne čuva podatke samostalno niti upravlja fizičkim fajlovima baze; samo šalje SQL upite serveru i prikazuje rezultate. PostgreSQL server je taj koji zapravo obrađuje upite, upravlja transakcijama i čuva podatke na disku.

3. Ko obrađuje SQL koji `psql` pošalje?

- Odgovor: SQL koji `psql` pošalje obrađuje PostgreSQL server. Server parsira, optimizuje i izvršava upit, a zatim vraća rezultate klijentu (`psql`-u) koji ih prikazuje. Klijent (`psql`) je samo interfejs za komunikaciju sa serverom i ne učestvuje u samom izvršavanju SQL upita.

4. Šta prikazuje `psql --version`, a šta `SELECT version()`?

- Odgovor: `psql --version` prikazuje verziju lokalnog `psql` klijentskog alata, dok `SELECT version()` prikazuje verziju PostgreSQL servera sa kojim je uspostavljena konekcija. Ovo naglašava razliku između klijentskog softvera i servera, jer oni mogu imati različite verzije.

5. Zašto se u ovom kursu navodi port `5433`?

- Odgovor: Port `5433` se koristi kako bi se izbegla slučajna konekcija sa drugim PostgreSQL klasterom koji može koristiti podrazumevani port `5432`. To omogućava da lokalne vežbe budu izolovane od drugih instanci servera. Ovaj pristup je posebno koristan u razvoju i testiranju, gde je važno imati kontrolu nad specifičnom instancom servera sa kojom se radi.

6. Po čemu se PostgreSQL konekcija razlikuje od otvaranja SQLite fajla?

- Odgovor: PostgreSQL konekcija uspostavlja komunikaciju sa udaljenim serverom koji obrađuje SQL upite i čuva podatke, dok otvaranje SQLite fajla direktno pristupa lokalnom fajlu baze podataka bez potrebe za serverom. PostgreSQL zahteva mrežnu konekciju, autentifikaciju i konfiguraciju servera, dok SQLite radi "out-of-the-box" sa fajlom na disku. Ovo takođe znači da PostgreSQL može podržati višekorisnički pristup i kompleksne scenarije skaliranja, dok je SQLite više pogodan za jednostavne, lokalne aplikacije.

7. Da li SQLAlchemy 2.0 zamenjuje PostgreSQL server? Objasni ulogu klijenta i drajvera.

- Odgovor: SQLAlchemy 2.0 ne zamenjuje PostgreSQL server. Ona je klijentska biblioteka koja omogućava Python aplikacijama da komuniciraju sa serverom preko odgovarajućeg DBAPI drajvera (npr. psycopg). Draјver prevodi SQLAlchemy upite u SQL koji server može da razume, šalje ih serveru i vraća rezultate nazad klijentu. Server i dalje obrađuje upite i čuva podatke. Ovo jasno razdvaja uloge klijenta i servera, gde klijent generiše i šalje upite, a server ih izvršava i upravlja skladištenjem podataka.

---

## Izvori za dalje čitanje

- [PostgreSQL 19 — What Is PostgreSQL?](https://www.postgresql.org/docs/19/intro-whatis.html)
- [PostgreSQL 19 — Tutorial: Concepts](https://www.postgresql.org/docs/19/tutorial-concepts.html)
- [PostgreSQL 19 — Architectural Fundamentals](https://www.postgresql.org/docs/19/tutorial-arch.html)
- [PostgreSQL 19 — How Connections Are Established](https://www.postgresql.org/docs/19/connect-estab.html)
- [PostgreSQL 19 — Schemas and the Search Path](https://www.postgresql.org/docs/19/ddl-schemas.html#DDL-SCHEMAS-PATH)
- [PostgreSQL 19 — Tablespaces](https://www.postgresql.org/docs/19/manage-ag-tablespaces.html)
- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — Database Connection Control Functions](https://www.postgresql.org/docs/19/functions-info.html)
- [Izvorna SQLite lekcija: Šta je SQLite](../../sqlite_for_beginners/00_intro/01_what_is_sqlite.md)

---
