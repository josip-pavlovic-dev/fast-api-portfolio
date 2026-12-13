# Pitanja i odgovori — Dan 01: Uvod u PostgreSQL

## Pitanje 1

Da li je tačno da PostgreSQL server znači jedan proces i da `psql` automatski pokreće server?

---

## Odgovor 1

Osnovna zamisao lekcije je ispravna: PostgreSQL je DBMS čiji serverski deo upravlja bazama, dok se `psql` i aplikacije povezuju kao klijenti. `PostgreSQL` se u tipičnom radu ne koristi otvaranjem jednog lokalnog `.db` fajla kao `SQLite`.

`psql --version` prikazuje verziju klijentskog programa, a `SELECT version()` prikazuje verziju servera na koji je sesija povezana. Ovo jasno ilustruje razliku između klijenta i servera, jer oni mogu imati različite verzije i nezavisno se ažurirati.

**ZAKLJUČAK:** `PostgreSQL` server nije jedan proces i `psql` ne pokreće automatski server. Server se **pokreće nezavisno**, a `psql` se povezuje na već aktivnu instancu pokrenutog servera preko odgovarajuće mrežne konekcije ili lokalnog socket-a.

---

### PostgreSQL je objektno-relacioni sistem

Zvanična dokumentacija klasifikuje PostgreSQL kao **objektno-relacioni sistem za upravljanje bazom podataka** (ORDBMS). Njegov osnovni model za potrebe ovog kursa ostaje relacioni: tabele, redovi, kolone, ključevi i veze. Reč „objektno-relacioni“ ukazuje da PostgreSQL pored toga podržava proširenja, na primer korisnički definisane tipove. Zato nije pogrešno naglašavati relacioni model, ali je preciznije nazvati ceo sistem objektno-relacionim.

---

### Serverska instanca nije jedan operativni sistemski proces

Najbitnija ispravka odnosi se na tvrdnju da PostgreSQL serverska instanca znači jedan `postgres` proces. PostgreSQL koristi **procesni model po konekciji**: glavni serverski proces, često nazvan `postmaster`, prihvata zahteve i pokreće zaseban _backend_ proces za svaku klijentsku konekciju. Server koristi i dodatne pozadinske procese. Ti procesi sarađuju nad istim klasterom baza, pa je i dalje smisleno govoriti o jednoj pokrenutoj serverskoj instanci, ali ne i o jednom jedinom procesu.

U PostgreSQL dokumentaciji, **klaster baza podataka** (_database cluster_) znači skup baza kojima upravlja jedna serverska instanca. To nije isto značenje kao „klaster“ u distribuiranoj arhitekturi sa više čvorova. Na primer, `Citus` je PostgreSQL proširenje koje može rasporediti rad na više čvorova; `CockroachDB` je distribuirani relacioni sistem. Oba primera koriste termin klaster u širem, distribuiranom smislu, što treba razlikovati od lokalnog PostgreSQL klastera baza.

Procesni model možeš posmatrati kroz sistemski prikaz aktivnosti. Ovaj upit je samo za čitanje; dostupni redovi i detalji zavise od privilegija i od toga koji su procesi aktivni:

```sql
SELECT pid, application_name, state
FROM pg_stat_activity
ORDER BY pid;
```

Pogled `pg_stat_activity` daje po jedan red za svaki serverski proces; klijentske konekcije se obrađuju u svojim _backend_ procesima, a prikaz može obuhvatiti i pozadinske procese. Upit je praktična ilustracija procesnog modela, ali nije zamena za zvanični opis arhitekture.

---

### Dodatna preciziranja o PostgreSQL serveru i klijentu

- **SQL i prenosivost:** SQL je standardizovan jezik, ali PostgreSQL podržava veliki deo standarda i dodaje sopstvena proširenja. Zbog toga SQL upit iz jednog sistema nije nužno potpuno prenosiv u drugi.

- **Šema `public`:** Putanja pretrage (`search_path`) je redosled šema kroz koji se razrešavaju imena objekata napisana bez prefiksa šeme. `public` je uobičajeno uključena u početnu putanju, ali ona može biti promenjena; zato `public` nije bezuslovno podrazumevana šema u svakom podešavanju.

- **Direktorijum podataka:** PostgreSQL server upravlja direktorijumom podataka klastera. _Tablespace_ je objekat koji određuje lokaciju za fizičke fajlove baze; tabele i indeksi zato mogu biti smešteni i izvan glavnog direktorijuma, pa nije tačno da su svi fajlovi uvek unutar jednog `PGDATA` direktorijuma.

- **Udaljeni server:** To znači da je PostgreSQL instanca dostupna klijentu preko mreže; server može biti na fizičkoj mašini, virtuelnoj mašini, VPS-u ili u upravljanom cloud servisu. TCP/IP se koristi za mrežno povezivanje, dok je Unix socket lokalni način konekcije na Unix-sličnim sistemima.

- **Bezbednost konekcije:** Server može da kontroliše više istovremenih klijenata i da primenjuje autentifikaciju, privilegije i pravila baze, ali udaljena konekcija nije automatski bezbedna. Potrebna je odgovarajuća konfiguracija rola, autentifikacije, mrežnog pristupa i enkripcije.

---

### Provera servera kome si povezan

U `psql` promptu možeš proveriti aktivnu bazu, rolu i verziju servera bez menjanja podataka:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       version() AS server_version;
```

`psql --version` i ovaj upit proveravaju različite komponente: prvi proverava lokalni klijentski alat, a drugi server preko već uspostavljene konekcije. U lokalnim vežbama navedi port `5433` kako se sesija ne bi slučajno povezala sa drugim klasterom na portu `5432`.

---

## Pitanje 2

Vodič za korišćenje PostgreSQL alata u WSL okruženju. Obuhvata instalaciju i konfiguraciju alata kao što su `pgcli` i `psql`, kao i integraciju sa VS Code ekstenzijama za PostgreSQL.

---

## Odgovor 2

`pgcli` je instaliran kao verzija `4.7.1` u zasebno korisničko Python okruženje `~/.local/share/pgcli-venv`, a komanda `~/.local/bin/pgcli` vodi do tog okruženja. Instalacija je izolovana od projektnog `.venv` i sistemskog Python-a; u WSL terminalu komanda `pgcli` je dostupna kroz `PATH`.

Ovaj vodič obuhvata PostgreSQL alate instalirane u WSL profilu `Ubuntu-24.04`, a ne sve ekstenzije za Python, SQLite ili GitHub. Ekstenzije rade unutar VS Code-a; `pgcli` i `psql` su samostalni terminalski klijenti i nisu VS Code ekstenzije.

| Alat                                                                       | Instalirana verzija | Uloga                                                                                           |
| -------------------------------------------------------------------------- | ------------------- | ----------------------------------------------------------------------------------------------- |
| PostgreSQL by Microsoft (`ms-ossdata.vscode-pgsql`)                        | `1.36.0`            | VS Code konekcije, Object Explorer, SQL editor, IntelliSense i prikaz planova upita             |
| SQLTools (`mtxr.sqltools`) + PostgreSQL driver (`mtxr.sqltools-driver-pg`) | `0.28.6` + `0.5.8`  | SQLTools konekcije i pokretanje upita nad PostgreSQL-om                                         |
| `pgcli`                                                                    | `4.7.1`             | Samostalni interaktivni PostgreSQL klijent sa kontekstualnim dovršavanjem i isticanjem sintakse |
| `psql`                                                                     | `19.0`              | Zvanični PostgreSQL klijent za komandnu liniju; ima ugrađeno Tab dovršavanje                    |

Ovi klijenti se povezuju sa istim PostgreSQL serverom, ali svaki ima svoja podešavanja konekcije. Konekcija napravljena u Microsoft ekstenziji ne pojavljuje se automatski u SQLTools-u, niti se SQLTools konekcija automatski kopira u pgcli.

```mermaid
flowchart LR
    VSCode["VS Code u WSL-u"] --> MS["PostgreSQL ekstenzija"]
    VSCode --> SQLTools["SQLTools + PostgreSQL driver"]
    Terminal["WSL terminal"] --> PGCLI["pgcli"]
    Terminal --> PSQL["psql"]
    MS --> Server["PostgreSQL 19<br/>port 5433"]
    SQLTools --> Server
    PGCLI --> Server
    PSQL --> Server
```

---

### PostgreSQL ekstenzija od Microsoft-a

Otvori **PostgreSQL** prikaz klikom na njegovu ikonu u Activity Bar-u ili prečicom `Ctrl+Alt+D` u VS Code-u za Windows/Linux. U odeljku **Connections** izaberi **Add New Connection** (`+`), popuni naziv servera, port, tip autentifikacije, korisničku rolu i bazu, a zatim izaberi **Save & Connect**. Za lokalne kursne primere koristi PostgreSQL 19 na portu `5433` i bazu `sql_learning`, osim kada uputstvo konkretne lekcije traži drugu bazu.

Kursni server je dokumentovan sa lokalnom Unix socket konekcijom i `peer` autentifikacijom. To nije isto što i TCP konekcija ka `localhost`: ona može zahtevati drugačiju autentifikaciju. Ako Microsoft ekstenzija ne prihvata putanju `/var/run/postgresql` kao lokalni socket, nemoj menjati PostgreSQL autentifikaciju niti pretpostavljati lozinku; koristi SQLTools konekciju ili `pgcli` za postojeći socket način povezivanja, ili zatraži podešavanje koje dozvoljava TCP. Lozinke, ako ih koristiš za drugi server, čuvaj u VS Code bezbednom skladištu akreditiva, ne u SQL fajlu ili deljenom podešavanju projekta.

Kada se server pojavi u stablu **Connections**, klikni desnim tasterom na njega i izaberi **New Query**. U SQL editoru koristi IntelliSense za nazive šema, tabela, kolona, funkcija i klauzula. `Ctrl+Shift+E` pokreće upit; za bezbedniji rad koristi **Run Current Statement** ili označi samo jednu naredbu umesto pokretanja celog fajla. Rezultati i poruke prikazuju se u editoru. Stablo objekata služi za pregled i skriptovanje objekata, a alati za query plan služe za analizu izvršavanja; imaj na umu da `EXPLAIN ANALYZE` zaista izvršava upit.

Microsoft ekstenzija može da otvori terminalsku `psql` sesiju za bazu iz Connections stabla. To i dalje pokreće `psql`, ne `pgcli`; njegov Tab dovršetak je opisan niže.

---

### SQLTools i PostgreSQL driver

U Activity Bar-u otvori prikaz **SQLTools**. Ako konekcija za PostgreSQL već postoji, izaberi je i pre povezivanja proveri da koristi port `5433` i bazu koju traži trenutna vežba. Ako praviš novu, pokreni **SQLTools: Add New Connection**, izaberi **PostgreSQL** driver, pa podesi host/socket, port, bazu, korisničku rolu i način autentifikacije u skladu sa lokalnim serverom. PostgreSQL driver je dodatak za već instalirani SQLTools; samostalno ne dodaje drugi SQL editor.

Otvori odgovarajući `.sql` fajl, proveri aktivnu konekciju i označi samo naredbu koju želiš da izvršiš. Koristi **Run Selected Query** ili odgovarajuću SQLTools komandu za pokretanje označenog upita; rezultat i istorija upita dostupni su kroz SQLTools prikaz. Koristi `sql_learning` za samostalne bezbedne primere, a `chinook_postgresql_practice` samo kada to lekcija izričito traži i ostavi je read-only. Ne pretpostavljaj da konekcija iz Microsoft ekstenzije važi i u SQLTools-u.

---

### pgcli — interaktivni autocomplete u terminalu

`pgcli` je najbliži PostgreSQL pandan alatu `litecli`: odvojen je program, a ne dodatak koji menja `psql`. Za lokalni kursni server poveži se iz WSL terminala ovako:

```bash
pgcli -h /var/run/postgresql -p 5433 -d sql_learning
```

Opcija `-h` zadaje Unix socket direktorijum, `-p` bira PostgreSQL 19 port, a `-d` bira bazu. U ovoj lokalnoj konfiguraciji bez `-U` koristi se podrazumevana rola vezana za WSL korisnika i `peer` autentifikacija. Ako se koristi drugačija rola, dodaj `-U naziv_role` samo ako ta rola i način autentifikacije postoje na serveru. Nemoj stavljati lozinku direktno u komandu jer ona može ostati u istoriji terminala.

Po povezivanju `pgcli` prikazuje kontekstualne predloge dok kucaš SQL i podržava dovršavanje pomoću Tab-a; predlozi zavise od mesta kursora, dostupnih objekata i privilegija. Upit izvrši tačka-zarezom, a sesiju zatvori sa `\q` ili `Ctrl+D`. `pgcli` podržava mnoge, ali ne nužno sve `psql` meta-komande.

Provereni jednokratni read-only poziv koji prikazuje aktivnu bazu, rolu i verziju servera:

```bash
pgcli -h /var/run/postgresql -p 5433 -d sql_learning \
  -c "SELECT current_database(), current_user, version();"
```

Nemoj koristiti `-y` ili `--yes`: ta opcija zaobilazi potvrdu za destruktivne upite. Za redovni interaktivni rad pokreni `pgcli` bez `-c`; opcija `-c` je samo za izvršavanje navedenog SQL-a i izlazak iz programa.

---

### psql — ugrađeno Tab dovršavanje

`psql` već ima readline podršku i kontekstualno dovršavanje; za to nije potrebna VS Code ekstenzija. Pokreni ga u interaktivnom WSL terminalu, bez `-n` ili `--no-readline`, i navedi port i bazu:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

Na `psql` promptu pritisni Tab posle početka SQL ključne reči ili imena objekta. Za meta-komande unesi `\` pa Tab; kada postoji više mogućnosti, ponovo pritisni Tab da prikažeš listu. `\?` prikazuje meta-komande, `\conninfo` proverava konekciju, a `\q` izlazi. Readline dovršavanje važi za interaktivni prompt; `psql -c` i `psql -f` rade neinteraktivno i ne koriste isti režim uređivanja.

Razlika je praktična: `psql` dovršava kada pritisneš Tab, `pgcli` daje bogatije kontekstualne predloge tokom kucanja, a IntelliSense Microsoft ekstenzije radi u SQL editoru VS Code-a. Nijedna od te dve VS Code ekstenzije ne dodaje dovršavanje u `psql` sam po sebi.

---

### Bezbedna rutina za sve alate

Pre pokretanja upita proveri port `5433` da ne bi slučajno koristio odvojeni PostgreSQL 16 klaster na `5432`; proveri i bazu (`sql_learning` za primere ili bazu koju lekcija izričito navodi). U `psql` koristi `\conninfo`, a u oba GUI alata proveri ime aktivne konekcije i bazu pre izvršavanja. Za postojeće kursne Chinook i Brightwater baze koristi samo read-only upite; ne izvršavaj `CREATE`, `ALTER`, `INSERT`, `UPDATE` ili `DELETE` osim ako lekcija izričito nalaže rad u odgovarajućoj izolovanoj bazi.

---

## Pitanje 3

Zašto se kreirao `er AS database_role,` kada sam pokrenuo -> `\conninfo`?

Kako da izađem iz prikaza koji je komanda kreirala na terminalu a da ne izađem sa `ctrl + D`?

---

## Odgovor 3

**Napomena:** Ako koristiš VS Code ekstenziju za PostgreSQL ili SQLTools, izlaz iz prikaza može zavisiti od toga kako je ekstenzija konfigurisana; u većini slučajeva dovoljno je zatvoriti panel sa rezultatima ili prebaciti fokus na SQL editor, bez potrebe za `ctrl + D`.

---

### Šta radi `\conninfo` i zašto se pojavio fajl

`\conninfo` je `psql` meta-komanda, odnosno komanda klijentskog programa `psql`, a ne SQL naredba. Ona prikazuje informacije o aktivnoj konekciji, kao što su baza, rola, socket ili host, port i stanje konekcije. U ovom okruženju je potvrđeno da je klijent `psql 19.0` i da njegova komanda `\conninfo` prikazuje formatiranu tabelu sa tim podacima; prikaz te tabele je očekivan i sam po sebi ne menja bazu.

Fajl `er AS database_role,` sadrži tabelu sa konekcionim informacijama, a njegovo ime se poklapa sa delom narednog SQL primera iz lekcije (`current_user AS database_role,`). To je trag da je izlaz verovatno sačuvan ili preusmeren tokom neke akcije u terminalu ili VS Code-u koja je obuhvatila i tekst iz SQL primera. Sama komanda `\conninfo` samo ispisuje podatke i ne bira to ime niti pravi fajl; iz sadržaja fajla se ne može pouzdano utvrditi koja je tačno akcija u editoru napravila kopiju.

Ako je u istoj `psql` sesiji ranije uključeno preusmeravanje izlaza pomoću `\o`, možeš ga vratiti na terminal tako što u `psql` promptu uneseš `\o` bez imena fajla. Zatim proveru pokreni zasebno:

```text
\o
\conninfo
```

Da izbegneš ponavljanje, pokreni `\conninfo` samo u interaktivnom `psql` terminalu, a ne preko SQLTools komande **Run Query**. U Microsoft PostgreSQL ekstenziji izaberi **Connect with PSQL** na čvoru baze; nemoj mešati tu komandu sa **Run file with PSQL**, koja pokreće fajl.

---

### Kako izaći iz prikaza bez zatvaranja sesije

Ako se prikaz trenutno nalazi u pager-u i `psql` prompt nije vidljiv, pritisni `q`. To zatvara samo pager i vraća te u istu `psql` sesiju. Ako je prompt već ponovo prikazan, nema posebnog prikaza iz kog treba izaći — možeš nastaviti sa sledećom komandom.

`\q` zatvara interaktivni `psql` klijent i vraća te iz sesije; ne zaustavlja PostgreSQL server. Microsoft ekstenzija pokreće `psql` u VS Code task terminalu, koji može ostati otvoren nakon izlaska iz klijenta da bi se video prethodni izlaz. Takav terminal zatvori pomoću komande **Terminal: Kill the Active Terminal Instance** ili dugmeta za gašenje terminala. `Ctrl+D` šalje EOF i može zatvoriti klijentski proces ili terminal, pa ga ne koristi ako samo želiš da napustiš pager.

```mermaid
flowchart TD
    Ext["PostgreSQL ekstenzija"] -->|"Connect with PSQL"| Term["VS Code task terminal"]
    Term --> Psql["Interaktivni psql prompt"]
    Psql -->|conninfo| Info["Informacije o konekciji"]
    Info -->|q samo ako je pager otvoren| Psql
    Psql -->|quit psql| End["psql se zatvara"]
    End --> Task["Task terminal može ostati otvoren"]
```

---

### Pokretanje CLI-ja kroz PostgreSQL ekstenziju

1. U prikazu **PostgreSQL** poveži se sa profilom za željenu bazu.
2. U stablu **Connections** klikni desnim tasterom na čvor te baze i izaberi **Connect with PSQL**. Alternativno, otvori Command Palette (`Ctrl+Shift+P`) i pokreni **PGSQL: Connect with PSQL**.

3. U task terminalu `PSQL: <ime profila>` pokreni `\conninfo` da proveriš gde si povezan. Kada se vrati prompt, nastavi sa naredbama; za izlaz iz `psql` unesi `\q`.

Za kursne primere proveri da profil cilja PostgreSQL 19 na portu `5433` i bazu `sql_learning`. Nemoj prihvatiti podrazumevani port `5432` bez provere, jer taj port pripada drugom PostgreSQL klasteru u ovom okruženju. Ekstenzija prosleđuje `psql`-u podatke iz konekcionog profila, pa za lokalnu `peer` autentifikaciju profil mora da odgovara Unix socket konfiguraciji `/var/run/postgresql`; ako ekstenzija ne može da uspostavi tu konekciju, koristi proverenu terminalsku komandu iz lekcije i nemoj menjati `pg_hba.conf` samo da bi se ekstenzija povezala.

Ako ekstenzija javi da ne može da pronađe `psql`, proveri u WSL terminalu:

```bash
psql --version
```

Ako `psql` postoji, ali ga ekstenzija ne pronalazi, u VS Code podešavanju `pgsql.pgBinaryDirs` navedi apsolutnu putanju do direktorijuma koji sadrži WSL `psql`, pa ponovo učitaj VS Code. To je samo putanja do postojećeg klijenta; ne instaliraj drugi klijent bez potrebe.

Microsoft ekstenzija otvara `psql` kao task terminal; dokumentacija takođe razlikuje tu interaktivnu komandu od **Run file with PSQL**, koji pokreće aktivni `.sql` fajl. Profil u Microsoft ekstenziji je odvojen od SQLTools profila.

---

## Pitanje 4

Koja je razlika između SQL jezika, PostgreSQL servera, klijentskog `psql` programa i lokalne SQLite baze? Kako se ove komponente međusobno razlikuju i kako funkcionišu zajedno?

---

## Odgovor 4

### SQL i PostgreSQL

`SQL` je standardizovani deklarativni jezik kojim se opisuju strukture i operacije nad relacionim bazama. `PostgreSQL` je sistem za upravljanje bazama podataka koji podržava značajan deo SQL standarda i dodaje sopstvene tipove, funkcije, operatore i druge mogućnosti. Zato SQL i PostgreSQL nisu dve verzije iste stvari: SQL je jezik, a PostgreSQL je softver koji koristi taj jezik za upravljanje bazama. Zbog dijalekata i proširenja, SQL tekst napisan za jedan sistem ponekad zahteva izmene da bi radio u drugom.

---

### Uloga `psql` i servera

`psql` je klijentski terminalski program: uspostavlja konekciju, šalje SQL naredbe, prikazuje odgovore i podržava klijentske meta-komande. PostgreSQL server je zasebna komponenta koja obrađuje primljeni SQL, upravlja transakcijama i bazama i čuva njihove fajlove. `psql` ipak može čitati ili pisati lokalne fajlove za klijentske zadatke, na primer `\copy` ili preusmeravanjem izlaza pomoću `\o`; to ne znači da upravlja fizičkim fajlovima same baze.

SQL naredba koju `psql` pošalje izvršava se na serveru. Nasuprot tome, `\conninfo` i `\q` su `psql` meta-komande: klijent ih prepoznaje kao svoje komande, a ne šalje ih serveru kao SQL. Neke druge meta-komande, poput `\d`, mogu interno zatražiti metapodatke od servera, ali i dalje nisu obične SQL naredbe koje je korisnik uneo.

---

### Verzije i port u kursnom okruženju

`psql --version` prikazuje verziju klijentskog programa instaliranog lokalno. `SELECT version()` se izvršava na aktivnom serveru i prikazuje njegovu verziju, pa verzije klijenta i servera mogu da se razlikuju.

U ovom repozitorijumu PostgreSQL 19 kursni klaster koristi port `5433`, a odvojeni PostgreSQL 16 klaster koristi port `5432`. Navođenje porta pomaže da se izabere željeni serverski endpoint, ali port sam po sebi nije bezbednosna granica niti garantuje izolaciju. Posle povezivanja proveri i bazu i server pomoću `\conninfo` ili `SELECT version()`.

---

### PostgreSQL konekcija i SQLite fajl

PostgreSQL koristi klijent-server arhitekturu, ali server ne mora biti na udaljenom računaru. Lokalni klijent može se povezati preko Unix socket-a, kao u kursnoj komandi sa `/var/run/postgresql`, ili preko TCP-a. SQLite se obično koristi preko biblioteke unutar aplikacije koja otvara lokalni fajl baze, bez zasebnog serverskog procesa. SQLite podržava više istovremenih čitalaca, a upisi se serijalizuju tako da u jednom trenutku samo jedna transakcija piše u isti fajl. Zbog toga nije precizno reći da je PostgreSQL isključivo za udaljeni ili višekorisnički rad, a SQLite isključivo za jednog korisnika; izbor zavisi od obrasca pristupa, konkurentnosti upisa i operativnih potreba.

---

### Uloge SQLAlchemy dijalekta i DBAPI drajvera

SQLAlchemy 2.0 je klijentski Python alat, a ne baza niti server. SQLAlchemy dijalekt za PostgreSQL prevodi Core/ORM izraze u SQL i odgovarajuće parametre. DBAPI drajver, kao što je `psycopg`, otvara DBAPI konekciju, prenosi naredbe i parametre do servera i vraća rezultate ili greške. PostgreSQL server i dalje izvršava SQL i čuva podatke; `Engine` i ORM sesija organizuju klijentsku stranu komunikacije i rad sa konekcijama.

---

## Pitanje 5

Proveri da li je lekcija koju sam ti poslao potpuno teoretski ispravna pošto sam je dopunjavao. Ako jeste prelazim na sledeću lekciju [01_what_is_postgresql.md](../00_intro/01_what_is_postgresql.md)

---

## Odgovor 5

Pregledao sam celu dopunjenu lekciju. Osnovno objašnjenje je tačno, ali nije bila potpuno precizna u nekoliko detalja, pa sam ih ispravio pre nego što nastaviš dalje.

### Procesni model i direktorijum podataka

Pošto se kursni server izvršava na Linux-u kroz WSL, lekcija sada izričito ograničava opis procesnog modela na to okruženje. Glavni `postgres` proces, poznat i kao `postmaster`, prihvata nove konekcije i pokreće _backend_ proces za svaku klijentsku konekciju; backend obrađuje SQL te konekcije. Pozadinski procesi imaju odvojene uloge: `WAL writer` upisuje WAL podatke na disk, `checkpointer` sprovodi kontrolne tačke, a autovacuum radnici po potrebi izvršavaju `VACUUM` ili `ANALYZE`. `VACUUM` označava prostor mrtvih verzija redova za ponovnu upotrebu, dok `ANALYZE` osvežava statistike planera; običan `VACUUM` uglavnom ne smanjuje fajlove baze niti vraća prostor operativnom sistemu.

Precizirano je i da se serverski procesi koordiniraju pomoću zajedničke memorije, semafora i zaključavanja, a ne kao nezavisni serveri sa zasebnim kopijama baze. Glavni direktorijum podataka klastera ne mora sadržati sve fizičke fajlove: tabela, indeks ili baza dodeljena dodatnom tablespace-u može biti smeštena na drugoj lokaciji. Time se usklađuju objašnjenje deljenih podataka i raniji opis tablespace-a.

---

### Konekcija, endpoint i WSL

PostgreSQL klijent se povezuje preko TCP host/port kombinacije ili preko lokalnog Unix socket-a. `-p 5433` bira odgovarajući port, uključujući sufiks lokalnog socket-a kada se koristi socket; zato tabela sada ne svodi PostgreSQL izbor endpoint-a na mrežni host i port. U kursnom okruženju je zabeleženo da lokalna Unix socket konekcija koristi `peer` autentifikaciju.

Uklonjena je generalizacija da je TCP/IP često praktičniji zbog WSL mreže. Ako su klijent i server unutar iste WSL distribucije, Unix socket je uobičajena lokalna opcija; TCP/IP je potreban za mrežni pristup ili kada ga konkretna konfiguracija zahteva. Ne postoji univerzalno pravilo da je jedan način uvek praktičniji u svakom WSL podešavanju.

---

### `search_path`, tok komunikacije i SQLAlchemy

Objašnjenje `search_path` sada navodi da se neimenovani objekat pri kreiranju podrazumevano smešta u prvu postojeću šemu putanje, uz potrebnu privilegiju `CREATE`; nedostatak privilegije izaziva grešku, a ne automatski prelazak u sledeću šemu. Mermaid dijagram je izmenjen tako da razdvaja SQL zahtev od rezultata ili greške i prikazuje da server upravlja klasterom, koji sadrži baze.

SQLAlchemy pasus sada preciznije razlikuje komponente: `Engine` upravlja dijalektom i konekcijama, ORM `Session` koristi `Engine` za rad sa ORM objektima, a DBAPI drajver prenosi naredbe i rezultate između Python procesa i servera. Nijedna od tih komponenti ne zamenjuje PostgreSQL server.

Ostali glavni pojmovi provereni su u kontekstu lekcije: razlika SQL-a i PostgreSQL-a, uloga `psql`, PostgreSQL klastera, baze, šeme, tablespace-a i udaljene konekcije, kao i tipičan model SQLite rada. Dodat je zvanični izvor za PostgreSQL server i pozadinske procese.

**Zaključak:** nakon ovih preciziranja lekcija je teorijski ispravna za uvodni nivo i kursno okruženje. Možeš preći na sledeću lekciju.

---

## Pitanje 6

Kako da izađem iz pager-a a da ne izađem iz psql?

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       version() AS server_version;
```

---

## Odgovor 6

U `psql` terminalu, kada se rezultat SQL upita prikaže u pager-u i vidi se `(END)` na dnu, to znači da je izlaz trenutno otvoren u pager-u, obično programu `less`. Da bi izašao iz pager-a a da ne zatvoriš `psql` sesiju, dovoljno je pritisnuti malo slovo `q`.

---

### Zašto je rezultat bio preširok

Na slici se vidi `(END)` na dnu terminala. To znači da je izlaz trenutno otvoren u pager-u, obično programu `less`; to nije zaseban PostgreSQL ekran niti je `psql` zatvorio sesiju. Rezultat je širok zato što `version()` vraća dugačak opis servera, uključujući izdanje, sistemski paket i podatke o kompajliranju. `psql` zato proširuje poslednju kolonu i može prikazati tabelu u pager-u.

Za kratak pregled koristi `current_setting('server_version')`, koji vraća sažetiji identifikator verzije. U `psql` terminalu najpre isključi pager za trenutnu sesiju, pa pokreni:

```text
\pset pager off
```

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       current_setting('server_version') AS server_version;
```

U proveri nad kursnim serverom rezultat je pravilno poravnata tabela:

```text
 database_name |   database_role   |          server_version
---------------+-------------------+----------------------------------
 sql_learning  | jole-pavlovic-dev | 19.0 (Ubuntu 19.0-2.pgdg24.04+1)
(1 row)
```

`\pset pager off` utiče samo na prikaz u trenutnoj `psql` sesiji; ne menja bazu niti server. Ako kasnije želiš da se dugi rezultati ponovo otvaraju u pager-u, unesi `\pset pager on`. Ako ti je potrebna puna informacija iz `version()`, možeš je prikazati u proširenom rasporedu pomoću `\x auto`; vrati standardni horizontalni prikaz pomoću `\x off`.

---

### Kako zatvoriti prikaz, a ostati u `psql`

Dok vidiš `(END)`, pritisni malo slovo `q`. Time zatvaraš samo pager i vraćaš se na `psql` prompt; sama sesija i konekcija ostaju otvorene. Kada vidiš `sql_learning=>` ili drugi `psql` prompt, možeš odmah uneti sledeći SQL upit.

Nemoj unositi `\q` ako želiš da ostaneš u `psql`: ta meta-komanda završava `psql` sesiju. `Ctrl+D` takođe može poslati EOF i zatvoriti klijentski proces. Ako je pager već zatvoren i prompt je vidljiv, ne moraš ništa posebno da „izađeš“ — `psql` je spreman za sledeću komandu.

U lekciji [01_what_is_postgresql.md](../00_intro/01_what_is_postgresql.md) primer je ažuriran da koristi kompaktnu verziju servera, a dodato je i objašnjenje kako privremeno isključiti pager i kako prikazati punu verziju kada je potrebna.

---

## Pitanje 7

Koje opcije za formatiranje izlaza u `psql` terminalu postoje, slične SQLite `.mode` komandi?

---

## Odgovor 7

U `psql`-u je najbliži ekvivalent SQLite CLI komandi `.mode` meta-komanda `\pset`, kojom podešavaš format i izgled rezultata. Nije potpuno ista komanda i opcije se ne poklapaju jedan-na-jedan, ali obe menjaju način na koji klijentski terminal prikazuje rezultate; ne menjaju bazu niti server.

Za čitljivu tabelu, približno kao SQLite `.mode box`, unesi u interaktivni `psql` prompt:

```text
\pset format aligned
\pset border 2
\pset linestyle unicode
\pset pager off
```

- `\pset format aligned` prikazuje poravnate kolone i predstavlja uobičajeni tabelarni režim `psql`-a.
- `\pset border 2` uključuje spoljne ivice i unutrašnje razdelnike tabele.
- `\pset linestyle unicode` koristi Unicode linije umesto ASCII znakova. Ako terminal ne prikazuje Unicode pravilno, koristi `\pset linestyle ascii`.
- `\pset pager off` isključuje pager samo za trenutnu sesiju; ova opcija ne bira oblik tabele, već sprečava otvaranje zasebnog prikaza za duži izlaz. Kasnije ga možeš vratiti sa `\pset pager on`.

Podešavanja formata možeš proveriti pokretanjem `\pset` bez argumenata. Važe samo u toj `psql` sesiji, osim ako ih sam ne upišeš u svoj `~/.psqlrc` fajl. Posle podešavanja prethodni upit daje, na primer:

```text
┌───────────────┬───────────────────┬──────────────────────────────────┐
│ database_name │   database_role   │          server_version          │
├───────────────┼───────────────────┼──────────────────────────────────┤
│ sql_learning  │ jole-pavlovic-dev │ 19.0 (Ubuntu 19.0-2.pgdg24.04+1) │
└───────────────┴───────────────────┴──────────────────────────────────┘
(1 row)
```

Ostali korisni formati su `\pset format unaligned` za redove razdvojene separatorom, `\pset format csv` za CSV prikaz, `\pset format wrapped` za prelamanje širokog sadržaja i `\pset format html` za HTML tabelu. Za mašinski obrađive podatke koristi CSV format ili odgovarajući izvoz, a ne tabelarni prikaz `aligned`.

Ako je problem samo to što je tabela preširoka za ekran, možeš umesto promene formata probati `\x auto`. Tada `psql` automatski koristi prošireni prikaz kada tabela ne staje u širinu terminala. `\x off` vraća običan horizontalni prikaz. `\pset format` bira format izlaza, dok `\pset pager` upravlja time da li se dugačak izlaz otvara u pager-u.

Ove opcije su `psql` meta-komande: unose se u `psql` prompt, počinju obrnutom kosom crtom i ne završavaju se tačka-zarezom.

---
