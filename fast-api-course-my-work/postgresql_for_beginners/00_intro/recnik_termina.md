# Rečnik termina — oblast 00: Uvod u PostgreSQL

Ovaj dokument prikuplja stručne termine iz završenih lekcija koji mogu biti novi ili nejasni. To su predlozi za proveru, a ne pretpostavka da je svaki pojam tebi nepoznat. Rečnik se dopunjava po lekcijama; možeš reći da ti je neki termin već poznat ili tražiti detaljnije objašnjenje.

## Lekcija 01 — Šta je PostgreSQL: sistem baze podataka, server i klijent

### Sistemi baze podataka i njihova organizacija

- **DBMS (_Database Management System_)** — sistem za upravljanje bazom podataka: softver koji čuva strukturu, upravlja podacima, obrađuje upite i primenjuje pravila pristupa i integriteta.
- **RDBMS (_Relational Database Management System_)** — sistem za upravljanje bazama zasnovan na relacionom modelu; relacije se uobičajeno predstavljaju tabelama, a veze i pravila podataka ključevima i ograničenjima.
- **ORDBMS (_Object-Relational Database Management System_)** — relacioni sistem koji pored relacionog modela podržava i određene objektne mogućnosti, poput korisnički definisanih tipova; PostgreSQL se uobičajeno klasifikuje kao ORDBMS.
- **SQL standard** — zajednički standard koji definiše deo SQL sintakse i ponašanja; različiti sistemi podržavaju različite delove standarda.
- **SQL dijalekt** — sintaksa i ponašanje specifično za određeni sistem baze; zato upit iz jednog dijalekta ponekad zahteva izmene u drugom.
- **Proširenje SQL-a** — funkcionalnost koju sistem dodaje povrh standardnog SQL-a, na primer PostgreSQL tip, operator ili funkcija.
- **Klijent-server arhitektura** — način rada u kojem klijentski program šalje zahteve serveru, server ih obrađuje i vraća rezultate; `psql` i Python aplikacija mogu biti klijenti PostgreSQL servera.
- **Serverska instanca** — pokrenuta PostgreSQL serverska celina koja prihvata konekcije i upravlja jednim klasterom baza podataka.
- **PostgreSQL klaster baza podataka** — skup baza kojima upravlja jedna PostgreSQL instanca i koje pripadaju zajedničkom području podataka; u ovom PostgreSQL terminu „klaster“ ne znači automatski više mrežnih servera.
- **Distribuirani klaster** — više servera ili čvorova koji sarađuju kroz mrežu; to je drugačiji arhitekturni pojam od PostgreSQL klastera baza.
- **Baza podataka** — logička celina unutar PostgreSQL klastera; klijent se pri povezivanju opredeljuje za bazu sa kojom će njegova sesija raditi.
- **Šema (_schema_)** — imenovani prostor unutar baze koji organizuje objekte kao što su tabele i funkcije; puna putanja do tabele može, na primer, biti `public.artists`.
- **Rola (_role_)** — PostgreSQL identitet koji može posedovati objekte i imati privilegije; role sa `LOGIN` mogu se koristiti za prijavu, a role bez prijave često služe za grupisanje privilegija.
- **`search_path`** — uređena lista šema kroz koju PostgreSQL traži objekte čije ime nije kvalifikovano šemom; utiče i na šemu u koju se podrazumevano kreira novi objekat.
- **Nekvalifikovano ime** — ime objekta bez prefiksa šeme, kao `artists` umesto `public.artists`.
- **Privilegija `CREATE`** — dozvola za kreiranje objekata u određenoj šemi; ako korisnik nema ovu dozvolu u podrazumevanoj ciljnoj šemi, naredba ne prelazi automatski u sledeću šemu iz `search_path`.
- **Autentifikacija i autorizacija** — autentifikacija proverava ko se povezuje, dok autorizacija/privilegije određuju koje operacije ta rola sme da obavi.
- **Ograničenje (_constraint_)** — pravilo koje ograničava dozvoljene podatke, na primer `NOT NULL`, `PRIMARY KEY`, `FOREIGN KEY` ili `CHECK`.
- **Indeks (_index_)** — dodatna struktura koja može ubrzati pronalaženje redova, uz cenu dodatnog prostora i održavanja pri izmenama podataka.
- **Sekvenca (_sequence_)** — PostgreSQL objekat koji generiše sledeće vrednosti iz niza, često za numeričke identifikatore.

### Konekcije, skladištenje i hosting

- **Konekcioni endpoint** — odredište servera do kojeg se klijent povezuje: tipično kombinacija hosta i porta za TCP, ili putanja do lokalnog Unix socket-a.
- **Port** — broj koji bira mrežni servis; u ovom workspace-u PostgreSQL 19 koristi `5433`, dok `5432` pripada odvojenom PostgreSQL 16 klasteru. Port nije bezbednosna granica.
- **TCP/IP** — skup mrežnih protokola: IP omogućava adresiranje i usmeravanje, a TCP obezbeđuje uređeni prenos podataka između klijenta i servera.
- **Unix domain socket (`UDS`, `AF_UNIX`)** — lokalni mehanizam međuprocesne komunikacije na Unix-sličnim sistemima; umesto mrežne adrese koristi lokalni socket, često predstavljen putanjom kao `/var/run/postgresql`.
- **TLS (_Transport Layer Security_)** — protokol koji može da šifruje mrežnu konekciju i proveri identitet servera kada su sertifikati i podešavanja pravilno konfigurisani.
- **Peer autentifikacija** — metoda lokalne autentifikacije koja proverava identitet operativnog sistema i povezuje ga sa PostgreSQL rolom, uz mogućnost dodatnog mapiranja imena.
- **Direktorijum podataka (`PGDATA`)** — glavno područje u kojem PostgreSQL čuva podatke i konfiguracione datoteke klastera; `PGDATA` je često naziv promenljive okruženja koja pokazuje na taj direktorijum.
- **Tablespace** — imenovana lokacija na disku na koju administrator može smestiti fajlove baze, tabela ili indeksa izvan podrazumevane lokacije klastera.
- **WSL (_Windows Subsystem for Linux_)** — Windows okruženje koje omogućava pokretanje Linux distribucije i Linux alata; ovde PostgreSQL server i klijentski alati rade u Ubuntu distribuciji.
- **VPS (_Virtual Private Server_)** — virtuelni server koji pružalac usluge dodeljuje korisniku kao izdvojeno okruženje za operativni sistem i aplikacije.
- **Upravljana cloud baza** — usluga u kojoj pružalac cloud platforme održava serverski deo baze; dostupne administratorske mogućnosti zavise od konkretnog provajdera i plana.

### Serverski procesi i održavanje

- **`postmaster`** — tradicionalni naziv za glavni PostgreSQL proces koji nadzire instancu, prihvata nove konekcije i pokreće serverske procese za njih.
- **Backend proces** — serverski proces koji obrađuje jednu klijentsku konekciju u PostgreSQL-ovom procesnom modelu; parsira i izvršava SQL zahteve te konekcije.
- **Pozadinski proces** — interni PostgreSQL proces koji izvršava serverski zadatak, a nije backend namenjen jednoj klijentskoj konekciji.
- **WAL (_Write-Ahead Log_)** — dnevnik promena koji PostgreSQL koristi za oporavak nakon pada i druge funkcije; pravilo „write-ahead“ znači da se odgovarajući zapis u WAL-u obezbeđuje pre upisa izmenjene podatkovne stranice.
- **WAL writer** — pozadinski proces koji upisuje WAL podatke na disk.
- **Kontrolna tačka (_checkpoint_) i `checkpointer`** — kontrolna tačka označava poziciju oporavka u WAL-u; `checkpointer` koordinira upis izmenjenih stranica i zapis kontrolne tačke.
- **Autovacuum** — PostgreSQL mehanizam koji automatski pokreće održavanje tabela, uključujući `VACUUM` i, kada je potrebno, `ANALYZE`.
- **Mrtva verzija reda (_dead tuple_)** — verzija reda koju nijedna aktivna transakcija više ne mora da vidi; `UPDATE` i `DELETE` mogu ostaviti takve verzije dok ih održavanje ne obradi.
- **`VACUUM`** — naredba održavanja koja uklanja mrtve verzije redova kada je bezbedno i označava zauzeti prostor za ponovnu upotrebu; običan `VACUUM` uglavnom ne smanjuje fajl niti vraća prostor operativnom sistemu.
- **`ANALYZE`** — naredba koja prikuplja statistike o podacima u tabelama kako bi planer upita mogao bolje da proceni broj redova i izabere plan.
- **Planer upita (_query planner_)** — PostgreSQL komponenta koja procenjuje moguće načine izvršavanja SQL upita i bira plan na osnovu dostupnih statistika i troškova.

### Klijentski alati, SQLite i SQLAlchemy

- **`psql`** — PostgreSQL terminalski klijent; šalje SQL serveru, prikazuje odgovore i podržava sopstvene meta-komande.
- **`psql` meta-komanda** — komanda koja počinje obrnutom kosom crtom i koju obrađuje klijent `psql`, na primer `\conninfo`, `\connect` i `\q`; neke meta-komande mogu dodatno zatražiti podatke od servera.
- **Ugrađeni (_embedded_) model SQLite-a** — SQLite biblioteka radi unutar procesa aplikacije i obično direktno pristupa fajlu baze; ne zahteva zaseban SQLite serverski proces.
- **SQLite `ATTACH DATABASE` naspram `psql \connect`** — `ATTACH DATABASE` dodaje drugu SQLite bazu postojećoj konekciji, dok `\connect` zatvara trenutnu PostgreSQL konekciju i uspostavlja novu prema izabranoj bazi.
- **ORM (_Object-Relational Mapping_)** — pristup koji povezuje Python klase i objekte sa relacionim tabelama i redovima.
- **DBAPI** — standardni Python interfejs za komunikaciju sa bazama podataka; Python drajveri ga implementiraju da bi ih biblioteke kao SQLAlchemy mogle koristiti.
- **SQLAlchemy dijalekt** — deo SQLAlchemy-ja koji prilagođava generisanje SQL-a i povezivanje konkretnom tipu baze i DBAPI drajveru; razlikuje se od šireg značenja „SQL dijalekta“.
- **`Engine`** — SQLAlchemy komponenta koja povezuje dijalekt, skup konekcija i DBAPI; nije PostgreSQL server niti sama konekcija sa trajno otvorenom bazom.
- **ORM `Session`** — SQLAlchemy objekat koji prati ORM objekte i transakcioni rad aplikacije i koristi `Engine` kada treba da komunicira sa bazom.
- **DBAPI drajver (`psycopg`)** — Python biblioteka koja uspostavlja vezu sa PostgreSQL-om i prenosi SQL naredbe, parametre, rezultate i greške.
- **Citus** — PostgreSQL proširenje koje dodaje mogućnosti raspoređivanja podataka i upita preko više čvorova.
- **CockroachDB** — zaseban distribuirani relacioni sistem sastavljen od više čvorova; nije PostgreSQL klaster.

---

Sledeću lekciju dodaj kao novu podsekciju u ovom fajlu tek kada završiš njenu obradu. Kada pređeš u novu PostgreSQL oblast, napravićemo poseban rečnik u folderu te oblasti.

## Izvori

- [Lekcija 01 — Šta je PostgreSQL](./01_what_is_postgresql.md)
- [PostgreSQL 19 — How Connections Are Established](https://www.postgresql.org/docs/19/connect-estab.html)
- [PostgreSQL 19 — Routine Vacuuming](https://www.postgresql.org/docs/19/routine-vacuuming.html)
- [PostgreSQL 19 — Tablespaces](https://www.postgresql.org/docs/19/manage-ag-tablespaces.html)
- [SQLAlchemy 2.0 — Engine Configuration](https://docs.sqlalchemy.org/en/20/core/engines.html)
