# Pitanja i odgovori — Dan 02: PostgreSQL klaster, baze, šeme i role

## Pitanje 1

Moje prvo pitanje: Objasni mi detaljno šta je peer, šta predstavlja Unix socket,Linux korisnik i peer?

Lekcija: [02_postgresql_cluster_database_schema_roles.md](../00_intro/02_postgresql_cluster_database_schema_roles.md#L47)

---

## Odgovor 1

Najlakše je da razdvojiš četiri pojma: **Linux korisnik** je identitet operativnog sistema; **PostgreSQL rola** je identitet unutar PostgreSQL klastera; **Unix socket** je lokalni kanal preko kog klijentski program komunicira sa serverom; a **`peer`** je jedan od načina na koji PostgreSQL može da proveri identitet klijenta kada se ta lokalna veza koristi. Dakle, socket je način povezivanja, a `peer` je način autentifikacije preko tog povezivanja.

---

### Linux korisnik naspram PostgreSQL role

**Linux korisnik** je nalog operativnog sistema kome Linux dodeljuje korisničko ime i numerički identifikator UID-a (_user ID_). Proces dobija identitet korisnika pod kojim je pokrenut, a operativni sistem koristi taj identitet pri proverama pristupa datotekama, procesima i drugim resursima. Na primer, `psql` klient može biti pokrenut iz WSL terminala pod tvojim Linux nalogom.

**PostgreSQL rola** je identitet koji postoji u PostgreSQL klasteru. Rola može imati `LOGIN` pravo, posedovati objekte i dobiti privilegije za baze, šeme i tabele. Iako se Linux nalog i PostgreSQL rola često namerno imenuju isto, to su odvojeni nalozi u odvojenim sistemima: kreiranje Linux korisnika ne kreira PostgreSQL rolu, a kreiranje PostgreSQL role ne kreira Linux korisnika.

PostgreSQL server obično radi pod posebnim Linux servisnim nalogom, često nazvanim `postgres`. To nije identitet koji `peer` proverava za klijenta. `peer` proverava identitet **klijentskog procesa** koji je otvorio vezu, na primer procesa `psql`; ne poredi rolu sa Linux nalogom pod kojim radi server.

---

### Šta je Unix socket?

**Unix-domain socket** je mehanizam operativnog sistema za lokalnu komunikaciju između procesa. PostgreSQL klijent i server koriste ga kada rade u istom Linux okruženju; podaci se prenose kroz lokalni socket, a ne preko TCP/IP mrežne veze. Na Linuxu PostgreSQL obično objavi socket u direktorijumu kao `/var/run/postgresql`. Sa kursnim portom `5433`, uobičajeno ime socket-a u tom direktorijumu je `.s.PGSQL.5433`.

U komandi `psql -h /var/run/postgresql -p 5433 -d sql_learning`, `-h` navodi direktorijum Unix socket-a, a `-p` bira port čiji broj se koristi i u socket endpoint-u. Socket nije fajl sa podacima baze niti SQLite fajl; to je lokalna komunikaciona krajnja tačka koju upravlja operativni sistem. Ako se klijent povezuje na `localhost`, to je TCP/IP loopback konekcija, iako su klijent i server na istom računaru. `localhost` zato nije isto što i Unix socket.

---

### Šta znači `peer` u PostgreSQL-u?

U svakodnevnom engleskom, reč _peer_ može značiti „druga strana“ ili „ravnopravan učesnik“. U PostgreSQL-u je `peer` naziv metode autentifikacije koja na Unix-sličnim sistemima proverava operativni identitet klijentskog procesa pri lokalnoj konekciji preko Unix socket-a. Operativni sistem obezbeđuje serveru identitet procesa sa druge strane socket-a; server zatim proverava da li taj Linux korisnik odgovara PostgreSQL roli koju klijent traži. Pravila konekcije u `pg_hba.conf` određuju da li će se koristiti `peer`, a opciono mapiranje u `pg_ident.conf` može dozvoliti da se jedno Linux korisničko ime mapira na drugačije PostgreSQL ime.

Pojednostavljen primer: ako Linux korisnik `alice` pokrene `psql` i zatraži PostgreSQL rolu `alice`, a odgovarajuće lokalno pravilo servera koristi `peer`, podrazumevano poklapanje imena može potvrditi identitet bez traženja PostgreSQL lozinke. Ako isti Linux korisnik zatraži rolu `report_reader`, provera neće proći samo zato što oba naloga postoje; potrebno je odgovarajuće mapiranje ako se njihova imena razlikuju. Primer je konceptualan — stvarni rezultat zavisi od serverovih pravila i od toga koje role postoje.

```bash
psql -X -h /var/run/postgresql -p 5433 -U alice -d sql_learning
```

U ovom primeru `alice` je zamišljeno i kao Linux nalog koji pokreće `psql` i kao PostgreSQL rola izabrana opcijom `-U`. Uspeh ne proizilazi iz podudaranja imena samo po sebi: mora postojati odgovarajuće `peer` pravilo, rola mora postojati i imati pravo prijave, a roli mora biti dozvoljeno povezivanje sa izabranom bazom. Kada se uspostavi sesija, PostgreSQL zasebno proverava privilegije potrebne za pristup šemama i objektima. Autentifikacija odgovara na pitanje „ko se povezuje?“, dok privilegije određuju „šta sme da radi?“.

Ako `-U` nije naveden i nije podešena promenljiva okruženja `PGUSER`, PostgreSQL klijentske biblioteke obično koriste ime trenutnog operativnog korisnika kao podrazumevano ime PostgreSQL role. To je samo podrazumevana vrednost pri pokušaju povezivanja; ona ne stvara rolu i ne garantuje da će prijava uspeti.

```mermaid
flowchart LR
    client["psql proces<br/>Linux nalog: alice"] -->|"lokalna Unix socket veza"| server["PostgreSQL server"]
    kernel["Linux operativni sistem<br/>identitet klijentskog procesa"] --> server
    server --> check{"peer pravilo:<br/>Linux identitet odgovara traženoj roli<br/>ili postoji mapiranje?"}
    check -->|"da"| role["PostgreSQL rola autentifikovana"]
    check -->|"ne"| reject["Konekcija odbijena"]
    role --> access["Odvojeno se proveravaju<br/>LOGIN, CONNECT i privilegije objekata"]
```

Važno je i da `peer` autentifikacija **ne koristi PostgreSQL lozinku** za tu vezu. To ne znači da rola nema lozinku ili da je lozinka uklonjena; znači samo da konkretno `peer` pravilo potvrđuje lokalni identitet na drugi način. `peer` nije metoda za TCP konekciju ka `localhost`; TCP konekcija koristi pravila `host` iz `pg_hba.conf` i serverom dozvoljenu metodu za tu konekciju.

---

### Kako da razlikuješ identitete u praksi?

U WSL/Linux terminalu `id -un` prikazuje Linux korisnika pod kojim se komanda izvršava. Nakon povezivanja u `psql`, SQL upit `SELECT current_user;` prikazuje PostgreSQL rolu aktivne sesije. Ako imena deluju jednaka, to samo po sebi ne dokazuje da je korišćen `peer`; način povezivanja i endpoint možeš proveriti u `psql` pomoću `\conninfo`.

```bash
id -un
```

```sql
SELECT current_user;
```

**Ukratko:** Unix socket je lokalni komunikacioni kanal; Linux korisnik je identitet klijentskog procesa u operativnom sistemu; PostgreSQL rola je identitet u bazi; `peer` je lokalni metod autentifikacije koji koristi Linux identitet klijenta da proveri koju PostgreSQL rolu traži. Socket ne dodeljuje dozvole, a uspešna `peer` provera ne daje automatski pristup svim bazama ili tabelama.

---

## Pitanje 2

Da li se instancom PostgreSQL servera smatra svaka njegova instalacija različite verzije? Na primer, ja imam verziju 19 i verziju 16.

Lekcija: [02_postgresql_cluster_database_schema_roles.md](../00_intro/02_postgresql_cluster_database_schema_roles.md)

---

## Odgovor 2

Ne sasvim. Osnovna ideja da jedan PostgreSQL klaster sadrži baze kojima upravlja jedna serverska instanca jeste ispravna, ali rečenica nije precizna kada izjednačava **instalaciju** sa **instancom**. Instalacija PostgreSQL-a označava softver — izvršne programe i prateće fajlove određene verzije. Serverska instanca je pokrenuti PostgreSQL server, zajedno sa njegovim povezanim serverskim procesima, koji radi nad određenim klasterom podataka. Zato instaliran softver može postojati i kada server nije pokrenut.

| Pojam                             | Značenje                                                                                                 | Primer                                   |
| --------------------------------- | -------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| PostgreSQL softverska instalacija | Serveri i alati izdate verzije PostgreSQL-a, na primer verzije 16 ili 19.                                | Paketi koji sadrže PostgreSQL 16 ili 19. |
| Serverska instanca                | Pokrenuti PostgreSQL server koji koristi određenu verziju softvera i upravlja jednim klasterom podataka. | Aktivna instanca `19/main`.              |
| PostgreSQL klaster baza podataka  | Skup baza i globalnih objekata, uključujući role, kojima upravlja jedna instanca.                        | Baze i role u klasteru `19/main`.        |

Jedna instalacija PostgreSQL verzije može da se koristi za pokretanje više odvojenih klastera, pri čemu svaki klaster ima svoj direktorijum podataka i svoju instancu servera. I obrnuto, samo zato što su instalirane dve različite verzije ne mora da znači da su obe trenutno pokrenute. Svaka pokrenuta instanca koristi jedan odgovarajući klaster podataka; različite major verzije ne treba pokretati nad istim direktorijumom podataka.

U tvom okruženju obe instance su zaista pokrenute. Provera `pg_lsclusters` vratila je:

```text
Ver Cluster Port Status Owner    Data directory
16  main    5432 online postgres /var/lib/postgresql/16/main
19  main    5433 online postgres /var/lib/postgresql/19/main
```

`online` znači da je odgovarajuća instanca aktivna. Redovi pokazuju da PostgreSQL 16 koristi klaster `16/main`, direktorijum `/var/lib/postgresql/16/main` i port `5432`, dok PostgreSQL 19 koristi zaseban klaster `19/main`, direktorijum `/var/lib/postgresql/19/main` i port `5433`. Dakle, kod tebe postoje dve aktivne serverske instance i dva odvojena klastera — ne zato što se svaka instalacija automatski naziva instancom, već zato što su oba servera pokrenuta i svaki upravlja svojim direktorijumom podataka.

Rola je globalna u okviru svog klastera, ali to ne znači da svaka rola ima dozvole nad svim bazama ili objektima u njemu. Postojanje role i privilegije koje su joj dodeljene su odvojena pitanja; zato je u lekciji precizirano da se privilegije dodeljuju posebno.

---

## Pitanje 3

Šta predstavlja port, konekcija i gate u kontekstu PostgreSQL-a?

---

## Odgovor 3

U kontekstu PostgreSQL-a:

- **Port** je broj koji identifikuje mrežnu uslugu PostgreSQL servera na određenom računaru.
- **Konekcija** je dvosmerni komunikacioni kanal između klijenta (npr. `psql`) i servera.
- **`Gate`** nije standardni `PostgreSQL` pojam. U prethodnom objašnjenju korišćen je samo kao metafora „vrata“; stvarni endpoint je TCP adresa i port ili Unix socket putanja.

Detaljnije objašnjenje može se naći u [01_what_is_postgresql.md](../00_intro/01_what_is_postgresql.md#L44-L61).

Kada u Bash-u uneseš `psql`, operativni sistem pokreće **klijentski program**. `psql` zatim pokušava da se poveže sa serverom koji je već pokrenut, koristeći TCP endpoint ili Unix socket koji su izabrani parametrima konekcije. Tek kada server prihvati zahtev i prođu provere prijave, `psql` dobija SQL prompt i uspostavljenu sesiju. Dakle, otvaranje terminala pokreće klijenta; ne pokreće PostgreSQL server.

PostgreSQL server radi odvojeno od `psql`-a i može biti pokrenut unapred: na primer, servisni upravljač operativnog sistema ga pokrene pri startovanju Linux/WSL-a ako je automatsko pokretanje podešeno, ili ga pokrene administrator. U ovom Ubuntu okruženju `pg_lsclusters` trenutno prikazuje `16/main` na portu `5432` i `19/main` na portu `5433` kao `online`. To potvrđuje da su instance sada aktivne, ali ne govori tačno kada su pokrenute. Ako server nije pokrenut, `psql` prijavljuje grešku povezivanja; standardni `psql` sam ne pokreće server.

Na Linux-u PostgreSQL obično pokreće zaseban _backend_ proces za svaku prihvaćenu konekciju. Taj proces obrađuje zahteve te sesije, dok glavni serverski proces ostaje aktivan i može da prihvati druge klijente. `psql` obično koristi istu konekciju za više SQL naredbi; `\q` zatvara tu klijentsku konekciju, ali ne gasi PostgreSQL instancu.

---

### Port: broj serverske usluge kod TCP/IP veze

**Port** je numerički identifikator mrežne usluge na računaru. IP adresa ili ime hosta, kao što je `localhost`, označava mrežni računar ili interfejs do kog se klijent povezuje, a port određuje kojoj usluzi na tom računaru treba dostaviti TCP vezu. PostgreSQL najčešće koristi podrazumevani port `5432`, ali administrator može podesiti drugi port. U tvom okruženju PostgreSQL 16 sluša na `5432`, a PostgreSQL 19 na `5433`; zato izbor porta pomaže da `psql` stigne do željenog servera.

Kod TCP/IP konekcije klijent zapravo cilja serverski endpoint — kombinaciju hosta/adrese i porta. Na primer:

```bash
psql -X -h localhost -p 5433 -d sql_learning
```

Ovde `localhost` označava lokalni računar, `5433` bira PostgreSQL server koji sluša na tom portu, a `-d sql_learning` bira bazu unutar tog serverovog klastera. Port zato ne predstavlja bazu, tabelu, korisnika niti jednu pojedinačnu konekciju. Više klijenata može istovremeno da se poveže na isti PostgreSQL port; server prihvata njihove zasebne konekcije.

Port nije fizička rupa ili priključak na kućištu računara. To je logički broj koji operativni sistem koristi da prosledi mrežni saobraćaj odgovarajućem programu. Kada PostgreSQL sluša na portu, server je spreman da prihvati nove TCP konekcije namenjene tom endpoint-u.

---

### Konekcija: stvarna komunikacija između klijenta i servera

Konekcija nije sam port. Port je deo adrese na serverskoj strani do koje klijent pokušava da stigne; konekcija je uspostavljeni kanal kroz koji klijent i server razmenjuju poruke. Pri TCP konekciji klijent takođe koristi privremeni lokalni port, pa se jedna veza u mreži razlikuje po adresama i portovima obe strane. Za početak je najvažnije da zapamtiš da `5433` u primeru označava odredišni PostgreSQL endpoint, a ne „broj konekcije“.

Konekcija takođe nije isto što i potvrđena prijava. Prvo se izabere transport i endpoint, zatim server prihvati ili odbije pokušaj povezivanja, proveri autentifikaciju i pravo povezivanja sa traženom bazom, pa tek onda `psql` dobije interaktivnu sesiju. Kada je sesija uspostavljena, server obrađuje naredne SQL upite koje klijent šalje kroz tu konekciju.

---

### TCP/IP naspram Unix socket-a

Kod **TCP/IP** veze klijent komunicira preko mrežnog steka operativnog sistema i koristi host/adresu i port. `localhost:5433` je TCP konekcija ka samom računaru, a ne Unix socket; reč „lokalno“ sama po sebi ne određuje transport.

**Unix socket** je odvojen, lokalni mehanizam komunikacije između procesa na istom Unix/Linux okruženju. Klijent i server komuniciraju preko socket krajnje tačke umesto preko TCP/IP adrese i porta. U kursnoj komandi:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

`-h /var/run/postgresql` bira direktorijum Unix socket-a. `-p 5433` i dalje se navodi, ali u ovom slučaju ne znači da su SQL podaci poslati kroz TCP port `5433`; taj broj se koristi za izbor odgovarajućeg socket endpoint-a, čije je uobičajeno ime `.s.PGSQL.5433`. Isti PostgreSQL server može da prihvata konekcije preko TCP-a i Unix socket-a, a za svaki transport mogu važiti različita pravila autentifikacije.

```mermaid
flowchart TD
    client["psql klijent"] --> transport{"Izbor transporta"}
    transport -->|"TCP/IP"| tcp["Serverski endpoint<br/>host ili IP + port<br/>npr. localhost:5433"]
    transport -->|"Unix socket"| uds["Lokalni socket endpoint<br/>direktorijum + port u imenu<br/>npr. .s.PGSQL.5433"]
    tcp --> server["PostgreSQL serverska instanca"]
    uds --> server
    server --> auth["Provera prijave i prava<br/>za izabranu bazu"]
    auth --> session["Uspostavljena sesija<br/>SQL zahtevi i rezultati"]
```

---

### Da li je `gate` isto što i port?

`Gate` na engleskom znači „kapija“ ili „vrata“; samo po sebi to nije standardni PostgreSQL pojam za port ili konekciju. Možeš koristiti „vrata“ kao početnu analogiju: računar/host je adresa zgrade, a port je broj vrata usluge na toj adresi. Konekcija je onda stvarni komunikacioni kanal kroz ta vrata, ali ta analogija nije doslovna — isti port može prihvatati više istovremenih klijentskih konekcija.

Nemoj mešati **port** sa **gateway**-em. Mrežni gateway (često ruter ili drugi mrežni uređaj) prosleđuje saobraćaj između mreža. Gateway nije PostgreSQL port niti deo obavezne lokalne konekcije `psql`–servera; ni Unix socket ni TCP konekcija preko `localhost` ne zahtevaju da korisnik posebno navodi gateway.

**Sažetak:**

- Kod `TCP/IP` veze **host/adresa i port** definišu **serverski endpoint** tako da klijent zna gde da pošalje svoje zahteve. Primer je `localhost:5433` gde je `localhost` host/adresa, a `5433` port na kojem server očekuje konekcije. Sa ovim informacijama klijent može uspostaviti konekciju sa serverom i poslati svoje `SQL` zahteve.

- Serverski endpoint je mesto na kojem server očekuje konekcije, na primer `localhost:5433`. Instalacija i konfiguracija PostgreSQL servera određuje koji port će server koristiti, a klijent mora koristiti odgovarajući host i port da bi uspostavio konekciju.

- **Konekcija** predstavlja uspostavljeni komunikacioni kanal preko kog klijent i server razmenjuju poruke i podatke, omogućavajući izvršavanje `SQL` zahteva i prijem rezultata.

- **Unix socket** je lokalni alternativni transport **bez `TCP` porta**, koji omogućava komunikaciju između klijenta i servera na istom računaru bez potrebe za mrežnim portom.

- `gate` je samo metafora „vrata“, dok je `gateway` zaseban mrežni pojam. U lekcijama 01 i 02 dodato je kratko objašnjenje i veza ka ovom detaljnijem Q&A odgovoru.

---

## Pitanje 4

[02_postgresql_cluster_database_schema_roles.md](../00_intro/02_postgresql_cluster_database_schema_roles.md)

Proveri da li su odgovori na obeležena pitanja tačni i ispravi ih ili dopuni ako je potrebno. Zatim analiziraj celu lekciju 02, uzimajući u obzir lekcije 03 i 04 iz oblasti `00_intro`, kako se ne bi ponavljala objašnjenja koja su detaljnije obrađena u njima.

---

## Odgovor 4

Provera znanja i razumevanja ključnih pojmova iz lekcije 02

---

### Provera osam odgovora

1. **Klaster baze podataka:** Klasterom upravlja jedna pokrenuta PostgreSQL serverska instanca i on nije po definiciji grupa servera za visoku dostupnost.

**Preciznije je reći da je klaster povezan sa svojim direktorijumom podataka, uz mogućnost da tablespace-ovi čuvaju neke datoteke na drugim lokacijama**. To ih ne čini zasebnim klasterima.

2. **Klaster naspram baze:** Klaster je skup baza podataka kojima upravlja jedna PostgreSQL serverska instanca (jedan pokrenut serverski proces) i uključuje globalne objekte poput rola; baza je jedna logička celina unutar klastera.

3. **Više šema u bazi:** Kao glavni razlozi navode se **organizacija objekata i sprečavanje konflikata imena**. Kontrola pristupa (npr. privilegije `USAGE` ili `CREATE`) **može se dodeljivati** na nivou šeme, ali šema sama po sebi **nije bezbednosna granica**. Za stvarnu kontrolu pristupa nad objektima unutar šeme potrebno je **dodeljivanje odgovarajućih privilegija nad tim objektima**. Kombinacijom privilegija nad šemom i nad objektima unutar nje, a ne samo privilegijama nad šemom, može se postići željeni nivo kontrole pristupa.

4. **Šema naspram baze:** Ovde je važno naglasiti **razliku u hijerarhiji**. Baza i šema su **logički** nivoi, ali na **različitim** mestima u hijerarhiji:

**Baza** je unutar klastera i predstavlja **jednu logičku celinu podataka** kojom upravlja ta instanca `PostgreSQL` servera.

**Šema** se nalazi unutar baze i predstavlja **logičku organizaciju objekata (_tabela, funkcija, indeksa_ itd.) unutar te baze**, omogućavajući grupisanje tabela, funkcija i drugih objekata radi bolje preglednosti i kontrole pristupa.

`PostgreSQL` bazu ne treba zamišljati kao **jedan samostalan fajl** poput tipične `SQLite` baze. Njeni podaci se čuvaju kroz `PostgreSQL` direktorijum podataka i, po potrebi, `tablespace`-ove.

5. **`search_path` i kvalifikovano ime:** `search_path` određuje redosled pretrage za nekvalifikovana imena, dok `schema.table` izričito navodi šemu.

6. **`USAGE` nad šemom:** Dozvola `USAGE` omogućava **pronalaženje/korišćenje** objekata u šemi po **imenu**. U tom kontekstu dozvola `USAGE` nad šemom znači samo da rola **može da vidi i koristi** objekte u šemi po **imenu**, ali **pristup šemi ne znači automatski pristup njenim objektima**. Za **čitanje** tabele i dalje je potrebna privilegija `SELECT` nad tabelom.

7. **PostgreSQL rola i Linux korisnik:** Ovo su odvojeni identiteti. Rola može imati `LOGIN`, ali autentifikacija je proces provere prijave; na primer, `peer` može proveriti ili mapirati Linux identitet klijentskog procesa na PostgreSQL rolu kada konfiguracija to dozvoljava. Isto ime ne pretvara ih u isti nalog.

8. **Portovi 5433 i 5432:** Veoma je važno precizirati ulogu parametara konekcije (`psql` opcija `-h` za host, `-p` za port, `-d` za bazu, `-U` za rolu, itd.): host i port biraju serverski endpoint/instancu (tj. koji PostgreSQL server i port će biti korišćeni za konekciju), a `-d` bira bazu unutar izabranog klastera. Isti naziv baze na dva različita endpoint-a, dve različite PostgreSQL instance (npr. `localhost:5432` i `localhost:5433`), ne znači da se podaci između njih automatski dele, niti da promena u jednoj instanci automatski utiče na drugu.

---

## Pitanje 5

Šta se dešava kada u Bash terminalu pokreneš `psql`? Kada se pokreće PostgreSQL server i kako se klijent povezuje sa njim?

---

## Odgovor 5

Najvažnije je da razlikuješ **pokretanje klijenta** od **pokretanja servera**. Kada u Bash-u pokreneš `psql`, pokreće se samo klijentski program. On ne pokreće PostgreSQL server; pokušava da se poveže sa serverskom instancom koja je već aktivna.

---

### Redosled događaja

1. **Operativni sistem pokrene PostgreSQL servis.** To se može desiti automatski pri startovanju Linux/WSL-a ako je servis tako podešen, ili ručno kada administrator pokrene servis/instancu. „Samostalan server“ znači da PostgreSQL može da radi bez otvorenog `psql` klijenta, a ne da se pokreće bez ikakvog okidača.

2. **Server pripremi klaster i endpoint-e.** U zavisnosti od konfiguracije, instanca prihvata TCP konekcije na određenom portu, lokalne konekcije preko Unix socket-a, ili oboje. Zatim čeka zahteve klijenata. Nijedan `psql` prozor ne mora biti otvoren dok server čeka.

3. **Kasnije Bash pokrene `psql`.** Klijent pročita parametre konekcije i izabere endpoint, bazu i rolu. Kod TCP-a endpoint uključuje host i port; kod Unix socket-a koristi se lokalna socket putanja. Broj naveden uz `-p` pomaže da se izabere odgovarajući socket endpoint, ali tada se podaci ne šalju kroz TCP port.

4. **Klijent pošalje zahtev, a server ga obradi.** Server prihvati ili odbije zahtev, proveri autentifikaciju i pravo povezivanja sa bazom. Kada je povezivanje uspešno, PostgreSQL na Linux-u pokreće _backend_ proces za tu konekciju, a `psql` prikaže SQL prompt. Tada možeš da šalješ naredbe; one koriste istu konekciju dok je ne zatvoriš.

5. **Zatvaranje `psql` ne gasi server.** `\q` završava klijentsku sesiju/konekciju. PostgreSQL instanca ostaje aktivna i može da opsluži drugi `psql` ili aplikaciju.

```mermaid
flowchart TD
    trigger["Linux/WSL startuje servis<br/>ili administrator ga pokreće"] --> server["PostgreSQL serverska instanca se pokreće"]
    server --> endpoint["Učitava klaster i priprema<br/>konfigurisane TCP/socket endpoint-e"]
    endpoint --> waiting["Server čeka klijente<br/>i bez otvorenog psql-a"]
    bash["Kasnije: uneseš psql u Bash"] --> client["Operativni sistem pokreće<br/>psql klijentski proces"]
    client --> request["psql šalje zahtev<br/>izabranom endpoint-u"]
    waiting --> check{"Server dostupan?<br/>Autentifikacija uspešna?"}
    request --> check
    check -->|"da"| backend["Server pokreće backend<br/>za tu konekciju"]
    backend --> session["Sesija je uspostavljena<br/>i psql prikazuje SQL prompt"]
    session --> close["\q zatvara klijentsku sesiju"]
    close --> waiting
    check -->|"ne"| error["psql prikaže grešku;<br/>ne pokreće server"]
```

Komanda `pg_lsclusters` prikazuje stanje klastera, ne tačan trenutak njihovog pokretanja. Proverom koju sam uradio sada, `16/main` i `19/main` su `online`; to znači da su već pokrenuti pre te provere i spremni za konekcije. Ako želiš da saznaš tačan čas pokretanja, proveri status PostgreSQL servisa ili serverski log — sama činjenica da `psql` prikaže prompt taj podatak ne otkriva.

---
