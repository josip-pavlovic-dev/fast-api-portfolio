# Pitanja i odgovori — Dan 01: Uvod u PostgreSQL

## Pitanje 1

Da li je tačno da PostgreSQL server znači jedan proces i da `psql` automatski pokreće server?

Koja je razlika između PostgreSQL servera i `psql` klijenta?

Kako se proverava verzija servera, a kako verzija klijenta? Koja komanda ili SQL upit se koristi za svaku od njih?

---

## Odgovor 1

Osnovna zamisao lekcije je ispravna: PostgreSQL je DBMS čiji serverski deo upravlja bazama, dok se `psql` i aplikacije povezuju kao klijenti. `PostgreSQL` se u tipičnom radu ne koristi otvaranjem jednog lokalnog `.db` fajla kao `SQLite`.

`psql --version` prikazuje verziju klijentskog programa, a `SELECT version()` prikazuje verziju servera na koji je sesija povezana. Ovo jasno ilustruje razliku između klijenta i servera, jer oni mogu imati različite verzije i nezavisno se ažurirati.

```bash
psql --version
```

Izlaz prikazuje verziju klijentskog programa:

```text
psql (PostgreSQL) 19.0 (Ubuntu 19.0-2.pgdg24.04+1)
```

Verziju `psql` klijenta vidiš u broju **`19.0`**, odmah posle oznake `(PostgreSQL)`. Dakle, u ovom izlazu verzija klijenta je **19.0**. Delovi izlaza znače:

| Deo izlaza                    | Značenje                                                                        |
| ----------------------------- | ------------------------------------------------------------------------------- |
| `psql`                        | Ime pokrenutog klijentskog programa                                             |
| `(PostgreSQL)`                | Oznaka PostgreSQL projekta/proizvoda                                            |
| `19.0`                        | Verzija klijenta `psql` — ovo je odgovor na pitanje „koju verziju psql-a imam?“ |
| `(Ubuntu 19.0-2.pgdg24.04+1)` | Oznaka Ubuntu pakovanja i izgradnje; nije verzija servera                       |

Broj `19.0` se ponavlja na početku oznake paketa, ali ostatak `-2.pgdg24.04+1` opisuje izdanje paketa.

Na ovom računaru je instalirani paket `postgresql-client-19` verzije `19.0-2.pgdg24.04+1`, a `apt-cache policy` potvrđuje PGDG repozitorijum za Ubuntu 24.04 (`noble-pgdg`). Zato nemoj čitati ceo tekst u zagradi kao verziju `psql` programa: verzija programa je broj `19.0`, dok je duži tekst informacija o pakovanju.

Važno je razlikovati verziju klijenta od verzije servera. `psql --version` prikazuje klijentsku verziju bez povezivanja na server; `SELECT version()` izvršava se preko postojeće konekcije i prikazuje verziju servera. Njihovi brojevi mogu biti isti ili različiti.

Za proveru verzije servera koristi se SQL komanda:

```sql
SELECT version();
```

```txt
┌─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                                               version                                                               │
├─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ PostgreSQL 19.0 (Ubuntu 19.0-2.pgdg24.04+1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, 64-bit │
└─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
(1 row)
```

Rezultat ima jednu kolonu, `version`, i jedan red. Naziv kolone dolazi od funkcije `version()`, a okvir tabele i njeno poravnanje dodaje `psql`; server vraća tekstualnu vrednost funkcije.

Delovi teksta u jedinoj ćeliji znače:

- `PostgreSQL 19.0` — verzija PostgreSQL serverskog softvera kome je ova sesija povezana.
- `(Ubuntu 19.0-2.pgdg24.04+1)` — oznaka Ubuntu/PGDG pakovanja i izgradnje serverskog softvera; to nije verzija klijenta `psql`.

- `on x86_64-pc-linux-gnu` — ciljna platforma izgradnje: `x86_64` arhitektura i Linux/GNU sistem.
- `compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0` — server je izgrađen pomoću GCC kompajlera verzije `13.3.0`; tekst u unutrašnjoj zagradi je Ubuntu oznaka paketa kompajlera.

- `64-bit` — serverski program je izgrađen za 64-bitno okruženje.

Dakle, ovaj SQL rezultat opisuje **server** na koji si povezan. Ranija komanda `psql --version` opisuje lokalni **klijentski program**; čak i kada su brojevi verzija isti, komande proveravaju različite komponente.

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

```text
┌──────┬──────────────────┬────────┐
│ pid  │ application_name │ state  │
├──────┼──────────────────┼────────┤
│  294 │                  │        │
│  295 │                  │        │
│  296 │                  │        │
│  297 │                  │        │
│  560 │                  │        │
│  561 │                  │        │
│  562 │                  │        │
│ 8490 │ psql             │ active │
└──────┴──────────────────┴────────┘
(8 rows)
```

`pg_stat_activity` je dinamički sistemski pogled koji daje po jedan red za svaki PostgreSQL serverski proces u trenutku očitavanja. U ovom snimku ima `8 rows`, odnosno osam serverskih procesa — to **ne znači** osam korisnika ili osam `psql` prozora. Kolone koje upit bira znače:

- `pid` — identifikator operativnog procesa na serveru. Za klijentsku konekciju to je PID serverskog _backend_ procesa, ne PID klijentskog programa `psql`.

- `application_name` — naziv klijentske aplikacije prijavljen pri konekciji. U redu `pid 8490` vrednost `psql` označava klijentsku aplikaciju koja koristi tu konekciju.

- `state` — trenutno stanje klijentskog _backend_-a. `active` znači da taj backend izvršava upit; zato se `pid 8490` prikazuje kao `active` dok se ovaj `SELECT` izvršava. Posle završetka upita stanje može postati `idle`.

Ostali PID-ovi u prikazanom snimku predstavljaju interne serverske procese, a ne dodatne klijentske konekcije: dodatna provera procesa u ovom WSL okruženju identifikovala ih je kao dva I/O radnika (`294`, `295`), `checkpointer` (`296`), `background writer` (`297`), `WAL writer` (`560`), `autovacuum launcher` (`561`) i `logical replication launcher` (`562`). Ovi PID-ovi su samo vrednosti zabeležene u tom trenutku i mogu se promeniti pri ponovnom pokretanju servera.

Prazne ćelije treba tumačiti pažljivo: `psql` po podrazumevanom podešavanju prikazuje SQL `NULL` kao prazan tekst, dok i prazan string izgleda isto. U ovom primeru su `state` vrednosti za interne procese `NULL`, dok je njihov `application_name` prazan. Da bi se `NULL` vrednosti videle, u `psql` možeš privremeno uneti:

```text
\pset null '<NULL>'
```

Vrati podrazumevani prazan prikaz komandom `\pset null ''`. Možeš ih razlikovati i u samom upitu, na primer dodavanjem izraza `state IS NULL AS state_is_null`.

Ovaj rezultat je samo trenutni snimak: broj procesa, PID-ovi i stanja menjaju se dok se server koristi. Zvanična dokumentacija potvrđuje da `pg_stat_activity` sadrži jedan red po serverskom procesu; ova konkretna lista je praktična ilustracija i može se razlikovati pri sledećem izvršavanju.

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

```text
┌───────────────┬───────────────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│ database_name │   database_role   │                                                           server_version                                                            │
├───────────────┼───────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ sql_learning  │ jole-pavlovic-dev │ PostgreSQL 19.0 (Ubuntu 19.0-2.pgdg24.04+1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, 64-bit │
└───────────────┴───────────────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
(1 row)
```

---

### Značenje pojedinačnih delova izlaza

Upit izračunava tri vrednosti za trenutno povezanu sesiju. Pošto svaki izraz vraća jednu vrednost, rezultat ima jedan red. Nazivi `database_name`, `database_role` i `server_version` u zaglavlju su aliasi zadati pomoću `AS`; oni su oznake kolona u rezultatu, a ne nazivi tabela ili kolona iz kojih su čitani zapisi.

- `database_name` je alias za `current_database()`. Vrednost `sql_learning` znači da je sesija trenutno povezana sa bazom podataka koja se zove `sql_learning`. To je ime izabrane baze, a ne ime PostgreSQL klastera.

- `database_role` je alias za `current_user`. Vrednost `jole-pavlovic-dev` je rola koja predstavlja trenutni kontekst izvršavanja upita. Ako se u sesiji primeni `SET ROLE`, `current_user` može prikazati tu aktivnu rolu umesto role korišćene prilikom početnog povezivanja. Za poređenje sa identitetom sesije može se proveriti i `session_user`.

- `server_version` je alias za `version()`. Ova funkcija vraća opisnu tekstualnu vrednost o PostgreSQL serveru, a ne o lokalnom `psql` klijentu.

  U prikazanom primeru:
  - `PostgreSQL 19.0` je verzija serverskog softvera.

  - `(Ubuntu 19.0-2.pgdg24.04+1)` je oznaka Ubuntu/PGDG pakovanja i izgradnje servera; nije verzija klijenta niti druga verzija servera.

  - `on x86_64-pc-linux-gnu` opisuje ciljnu platformu izgradnje: arhitekturu `x86_64` i Linux/GNU okruženje.

  - `compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0` navodi GCC kao kompajler i `13.3.0` kao njegovu verziju; unutrašnja Ubuntu oznaka odnosi se na pakovanje kompajlera.

  - `64-bit` označava da je serverski program izgrađen kao 64-bitni.

Okvir, linije razdvajanja i poravnanje su formatiranje koje prikazuje `psql`; nisu deo vrednosti koje vraćaju funkcije. Završetak `(1 row)` kaže da je upit vratio jedan red sa tri vrednosti, a ne da je baza sadrži samo jedan zapis.

`psql --version` i ovaj upit proveravaju različite komponente: prvi proverava lokalni klijentski alat, a drugi server preko već uspostavljene konekcije. U lokalnim vežbama navedi port `5433` kako se sesija ne bi slučajno povezala sa drugim klasterom na portu `5432`.

---

## Pitanje 2

Koja je razlika između `pgcli` i `psql` alata i kako se oni integrišu sa VS Code ekstenzijama za PostgreSQL?

Koje su prednosti i mane korišćenja `pgcli` u odnosu na `psql` i kako se oba alata mogu koristiti zajedno sa VS Code ekstenzijama za PostgreSQL?

---

## Odgovor 2

`pgcli` je interaktivni PostgreSQL klijent koji pruža napredne funkcionalnosti kao što su kontekstualno dovršavanje komandi i isticanje sintakse. `psql` je zvanični komandno-linijski klijent PostgreSQL projekta, ali se može instalirati u zasebnom klijentskom paketu i nije nužno prisutan u istom okruženju kao server.

Prednosti `pgcli` uključuju bolje korisničko iskustvo kroz automatsko dovršavanje i isticanje sintakse, dok je `psql` zvaničan, široko dokumentovan klijent dostupan u PostgreSQL klijentskim paketima. Ne treba pretpostaviti da je instaliran zajedno sa serverskim paketom.

Oba alata se mogu koristiti zajedno sa VS Code ekstenzijama za PostgreSQL tako što se ekstenzije koriste za vizuelno upravljanje konekcijama i pregled objekata baze, dok se `pgcli` ili `psql` koriste za interaktivno izvršavanje SQL upita u terminalu.

---

### Instalacija i konfiguracija PostgreSQL alata u WSL okruženju

U ovom odeljku biće objašnjeno kako se instaliraju i konfigurišu PostgreSQL alati `pgcli` i `psql` u WSL okruženju, kao i kako se integrišu sa VS Code ekstenzijama za PostgreSQL. Ovaj pristup omogućava korišćenje naprednih funkcionalnosti alata u terminalu, dok se vizuelno upravljanje bazom i konekcijama obavlja kroz VS Code ekstenzije.

`pgcli` je instaliran kao verzija `4.7.1` u zasebno korisničko Python okruženje `~/.local/share/pgcli-venv`, a komanda `~/.local/bin/pgcli` vodi do tog okruženja. Instalacija je izolovana od projektnog `.venv` i sistemskog Python-a; u WSL terminalu komanda `pgcli` je dostupna kroz `PATH`.

Ovaj vodič obuhvata `PostgreSQL` alate instalirane u `WSL` profilu `Ubuntu-24.04`, a ne sve ekstenzije za `Python`, `SQLite` ili `GitHub`. Ekstenzije rade unutar VS Code-a. Bitno je napomenuti da `pgcli` i `psql` nisu VS Code ekstenzije, već **samostalni** terminalski klijenti.

Pod terminom **samostalni terminalski klijent** podrazumeva se da se alat koristi direktno u terminalu, nezavisno od VS Code ekstenzija i da su `psql` i `pgcli` potpuno funkcionalni bez VS Code-a. Takođe, konfiguracija konekcija i autentifikacija za ove alate može biti različita od one u VS Code ekstenzijama, što omogućava fleksibilnost u radu sa PostgreSQL serverom.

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

Otvori **PostgreSQL** prikaz klikom na njegovu ikonu u Activity Bar-u ili prečicom `Ctrl+Alt+D` u VS Code-u za Windows/Linux. U odeljku **Connections** izaberi **Add New Connection** (`+`) i ostavi karticu **Parameters** izabranu. Za prikazani formular, unesi sledeće vrednosti:

| Polje u formularu       | Vrednost ili objašnjenje                                                                                                                                                                                                                           |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Server name**         | `localhost` — PostgreSQL 19 u ovom WSL okruženju sluša na lokalnoj TCP adresi. Ovo polje očekuje ime hosta ili IP adresu; `/var/run/postgresql` je direktorijum Unix socket-a koji koristi terminalski `psql`, a ne vrednost za ovaj TCP formular. |
| **Authentication Type** | `Password` — koristi se za ovu TCP konekciju. Nemoj birati `None` da bi zaobišao lozinku: provera lokalnog TCP endpoint-a pokazala je da server traži lozinku.                                                                                     |
| **User name**           | `jole-pavlovic-dev` — PostgreSQL rola prikazana u izlazu `current_user`; ovo nije nužno isto što i korisničko ime Windows naloga.                                                                                                                  |
| **Password**            | Lozinka PostgreSQL role `jole-pavlovic-dev`. Nije Windows, Linux ni VS Code lozinka. Unesi je samo ako je znaš ili si je upravo postavio pomoću koraka ispod.                                                                                      |
| **Save Password**       | Opciono. Ova kućica ne postavlja lozinku na serveru; ona samo traži da VS Code sačuva već unetu lozinku u bezbednom skladištu akreditiva. Možeš je ostaviti isključenu dok testiraš konekciju.                                                     |
| **Database name**       | `sql_learning` — baza iz izlaza `current_database()`.                                                                                                                                                                                              |
| **Connection Name**     | Opciono, opisni naziv profila, na primer `PostgreSQL 19 - sql_learning (WSL)`. Ne mora biti naziv baze niti PostgreSQL role.                                                                                                                       |
| **Server Group**        | Ostavi podrazumevanu grupu `Servers`. Ona služi samo za organizovanje konekcija u stablu.                                                                                                                                                          |

---

### Advanced Connection Settings

U prikazanom **Advanced Connection Settings** panelu, **Save To: User Settings (Global)** je dobar izbor za ovu ličnu WSL konekciju. Profil će biti dostupan u tvojim VS Code radnim prostorima, umesto da se čuva u podešavanjima jednog workspace-a koja mogu biti deljena. Ovo nije isto što i **Save Password** u glavnom formularu: **Save To** određuje gde se čuva profil konekcije, a **Save Password** da li se lozinka čuva u bezbednom skladištu akreditiva.

| Podešavanje          | Vrednost sa slike        | Preporuka za kurs                                                                                                                                                                                              |
| -------------------- | ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Save To**          | `User Settings (Global)` | Ostavi ovako za ličnu konekciju. Izaberi workspace scope samo ako namerno želiš da profil važi za taj workspace; takva podešavanja mogu završiti u deljenom `.vscode/settings.json` fajlu.                     |
| **Port**             | `5433`                   | Tačno za PostgreSQL 19 kursni klaster. Nemoj zameniti sa `5432`, koji pripada drugom klasteru.                                                                                                                 |
| **Application Name** | `vscode-pgsql`           | Podrazumevana vrednost je sasvim dobra. Po želji je promeni u `vscode-pgsql-learning` da bi lakše prepoznao ovu konekciju u `pg_stat_activity`; ne menja bazu niti privilegije.                                |
| **Connect Timeout**  | `15`                     | Ostavi vrednost `15`: to je maksimalno čekanje pri uspostavljanju konekcije, u sekundama, a ne ograničenje trajanja SQL upita. Povećaj je samo ako spora udaljena veza ili SSH tunel zaista izazivaju timeout. |

---

### Polja u odeljcima Server i Client

| Polje                    | Značenje                                                                                                                                                                                      | Preporuka za ovaj profil                                                                                                        |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| **Host IP Address**      | Opciona numerička IP adresa servera. Može da se koristi kada želiš da odrediš tačnu adresu umesto DNS razrešavanja imena hosta.                                                               | Ostavi prazno: **Server name** je već `localhost`, a dodatna IP adresa nije potrebna.                                           |
| **Command-Line Options** | Opciona PostgreSQL `options` vrednost koja se prosleđuje serverskom backend-u pri uspostavljanju sesije; može, na primer, da postavi parametar sesije.                                        | Ostavi prazno dok lekcija ili konkretna potreba ne navedu tačnu vrednost. To nije polje za SQL naredbu ili celu komandu `psql`. |
| **Require Peer**         | Za Unix-domain socket konekciju može da proveri da li serverski proces radi pod navedenim operativnim korisnikom. To nije isto što i `peer` autentifikacija korisnika i ne zamenjuje lozinku. | Ostavi prazno: ovaj profil se povezuje preko TCP-a na `localhost`, ne preko Unix socket-a.                                      |
| **Client Encoding**      | Kodiranje teksta koje klijent koristi pri razmeni podataka sa serverom.                                                                                                                       | `utf8` je odgovarajući izbor za kurs; ostavi ga.                                                                                |
| **Service Name**         | Naziv unapred definisane konekcije iz PostgreSQL `pg_service.conf` konfiguracionog fajla.                                                                                                     | Ostavi prazno jer kursni profil ne koristi takav servisni unos.                                                                 |

Za lokalni server ne treba podešavati **SSH Tunnel**; on služi za udaljeni PostgreSQL iza SSH bastion hosta. **Server** i **Client** polja koja nisu navedena iznad, kao i **SSL** i **Security**, ostavi na podrazumevanim vrednostima dok konkretan server ili lekcija ne zahtevaju drugačije. Nemoj slabiti proveru sertifikata za udaljene servere.

U sekciji **Copilot** opcija **Read Only** ograničava Copilot operacije nad tom konekcijom na čitanje; **Read/Write** dopušta i Copilot operacije koje menjaju podatke ili šemu. **Use Global Setting** nasleđuje zajedničko VS Code podešavanje. Ovaj izbor ne menja PostgreSQL privilegije i ne sprečava te da ručno pokreneš SQL iz editora ili `psql`; to i dalje određuju tvoja akcija i prava role.

---

### Zašto polje Password nije ista lozinka kao kod `psql`?

Kursni `psql` primer koristi Unix socket `/var/run/postgresql` i `peer` autentifikaciju: server proverava WSL identitet lokalnog procesa i mapira ga na PostgreSQL rolu, pa `psql` ne traži lozinku. To ne znači da PostgreSQL rola nema lozinku, niti da `psql` prikazuje ili zna njenu vrednost. Formular sa **Server name** `localhost` koristi TCP; to je druga vrsta konekcije i može imati drugo pravilo autentifikacije. Proverio sam lokalni endpoint `localhost:5433`: pokušaj bez prosleđene lozinke vratio je `fe_sendauth: no password supplied`, što potvrđuje da TCP konekcija traži lozinku, ali ne otkriva da li je lozinka za rolu već postavljena niti koja je njena vrednost.

Ako već znaš PostgreSQL lozinku role `jole-pavlovic-dev`, unesi je u **Password**. Ako je nikada nisi postavio ili je ne znaš, prvo se poveži na uobičajen način preko Unix socket-a, a zatim u `psql` promptu pokreni:

```text
\password
```

Komanda bez argumenta traži novu lozinku za trenutno aktivnu rolu i traži da je uneseš dva puta. To menja lozinku te PostgreSQL role; izaberi jaku, jedinstvenu lozinku i unesi je samo u interaktivni prompt i zatim u formular. Nemoj je upisivati u SQL fajl, komandu terminala ili chat. U ovoj sesiji je `current_user` prikazao `jole-pavlovic-dev`, pa se komanda odnosi na tu rolu.

Po želji označi **Save Password** nakon uspešnog testa. Microsoft dokumentacija navodi da ekstenzija lozinku čuva preko VS Code `SecretStorage` API-ja i sistemskog skladišta akreditiva; na Linux-u je to `libsecret` (GNOME Keyring ili KWallet). Ako bezbedno skladište nije dostupno u WSL-u ili ne želiš trajno čuvanje, ostavi kućicu isključenu.

Prvo izaberi **Test Connection**; on proverava vrednosti bez čuvanja profila. Ako test uspe, **Save & Connect** čuva profil i povezuje se. Ako prijavi grešku, podeli tekst greške bez lozinke. Nemoj menjati `pg_hba.conf` niti širiti pristup serveru samo da bi formular proradio; ako ne želiš da postavljaš lozinku za TCP, nastavi sa proverenom socket konekcijom preko `psql` ili `pgcli`.

Kada se povežeš, ekstenzija može da otvori svoju landing stranicu. Na kartici **Get Started** izaberi **New Query** da otvoriš SQL editor povezan sa serverom. Ako se stranica ne pojavi, otvori Command Palette (`Ctrl+Shift+P`) i pokreni **PGSQL: Get Started**. Nije problem ako se opcija **New Query** ne pojavljuje u meniju desnog klika na čvor servera; taj meni zavisi od izabranog čvora i tvoje verzije ekstenzije.

Pre pokretanja upita proveri birače konekcije i baze u editoru, naročito da koristiš PostgreSQL 19 na portu `5433` i bazu koju traži vežba. U SQL editoru IntelliSense može pomoći da pronađeš nazive šema, tabela, kolona i funkcija, ali prvo pokušaj sam da napišeš upit. `Ctrl+Shift+E` pokreće upit; za bezbedniji rad koristi **Run Current Statement** ili označi samo jednu naredbu umesto pokretanja celog fajla. Rezultati i poruke prikazuju se u editoru. Stablo objekata služi za pregled i skriptovanje objekata, a alati za query plan služe za analizu izvršavanja; imaj na umu da `EXPLAIN ANALYZE` zaista izvršava upit.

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

Objasni zašto se pojavio fajl sa imenom koje sadrži `er AS database_role,` kada sam pokrenuo komandu `\conninfo` u `psql` i kako da izađem iz prikaza koji je komanda kreirala na terminalu bez korišćenja `ctrl + D`.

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

Objasni razliku između SQL jezika, PostgreSQL servera, klijentskog `psql` programa i lokalne SQLite baze, uključujući njihove uloge, način interakcije i kako se međusobno dopunjuju u kontekstu upravljanja i izvršavanja SQL upita.

---

## Odgovor 4

Ključna razlika je u tome što SQL predstavlja jezik za definisanje i manipulaciju podacima, dok PostgreSQL server predstavlja softverski sistem koji taj jezik interpretira i izvršava nad fizičkim bazama podataka. `psql` je alat koji omogućava korisniku da komunicira sa serverom, šalje SQL upite i prima rezultate. SQLite nema zasebnu serversku komponentu: njegova biblioteka radi unutar procesa aplikacije ili CLI-ja koji je koristi i pristupa fajlu baze.

U kontekstu upravljanja i izvršavanja SQL upita, SQL jezik definiše šta želimo da postignemo, PostgreSQL server je komponenta koja to realizuje, `psql` je interfejs preko kojeg korisnik komunicira sa serverom, dok SQLite omogućava sličnu funkcionalnost lokalno, bez potrebe za mrežnom komunikacijom ili zasebnim serverskim procesom.

---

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

Objasni detaljno kako PostgreSQL server koristi procesni model za obradu klijentskih konekcija, uključujući uloge glavnog procesa (`postmaster`), backend procesa koji obrađuju SQL zahteve i pozadinskih radnika kao što su `WAL writer`, `checkpointer` i `autovacuum`. Takođe, objasni kako se postiže izolacija konekcija, paralelna obrada i koordinacija kroz deljenu memoriju i zaključavanja.

---

## Odgovor 5

PostgreSQL koristi procesni model u kojem svaku klijentsku konekciju opslužuje zaseban backend proces; taj proces obrađuje SQL naredbe koje stižu kroz konekciju. Neki upiti mogu koristiti i paralelne radnike, pa model „jedan backend po konekciji“ ne znači da svaki upit uvek izvršava samo jedan proces. Glavni proces i pozadinski radnici obavljaju nadzorne i održavajuće zadatke, a serverski procesi koordiniraju rad preko deljene memorije i zaključavanja.

Glavni proces (`postmaster`) je odgovoran za inicijalizaciju servera, prihvatanje novih konekcija i pokretanje backend procesa. Backend procesi obrađuju SQL zahteve klijenata i održavaju stanje sesije. Pozadinski radnici, kao što su `WAL writer`, `checkpointer` i autovacuum, obavljaju zadatke koji nisu direktno vezani za pojedinačne klijentske konekcije, ali su ključni za integritet i performanse baze.

Svaki backend ima sopstveni adresni prostor i stanje svoje sesije, ali to ne predstavlja potpunu izolaciju od kvarova. Obična SQL greška se vraća klijentu koji je poslao naredbu; nasuprot tome, ako serverski podređeni proces neočekivano otkaže, glavni proces može prekinuti i druge konekcije kako bi ponovo uspostavio bezbedno stanje deljene memorije, a zatim automatski oporaviti server ili ga zaustaviti, zavisno od podešavanja. Zato se ne može tvrditi da ozbiljan kvar jednog backend procesa nikada ne utiče na druge konekcije.

Zvanični izvori: [Frontend/Backend Protocol — PostgreSQL 19](https://www.postgresql.org/docs/19/protocol.html), [Managing Kernel Resources — PostgreSQL 19](https://www.postgresql.org/docs/19/kernel-resources.html) i [Parallel Query — PostgreSQL 19](https://www.postgresql.org/docs/19/parallel-query.html).

---

### Procesni model i direktorijum podataka

Pošto se kursni server izvršava na Linux-u kroz WSL, lekcija sada izričito ograničava opis procesnog modela na to okruženje. Glavni `postgres` proces, poznat i kao `postmaster`, prihvata nove konekcije i pokreće _backend_ proces za svaku klijentsku konekciju; backend obrađuje SQL te konekcije. Pozadinski procesi imaju odvojene uloge: `WAL writer` upisuje WAL podatke na disk, `checkpointer` sprovodi kontrolne tačke, a autovacuum radnici po potrebi izvršavaju `VACUUM` ili `ANALYZE`. `VACUUM` označava prostor mrtvih verzija redova za ponovnu upotrebu, dok `ANALYZE` osvežava statistike planera; običan `VACUUM` uglavnom ne smanjuje fajlove baze niti vraća prostor operativnom sistemu.

Precizirano je i da se serverski procesi koordiniraju pomoću zajedničke memorije, semafora i zaključavanja, a ne kao nezavisni serveri sa zasebnim kopijama baze. Glavni direktorijum podataka klastera ne mora sadržati sve fizičke fajlove: tabela, indeks ili baza dodeljena dodatnom tablespace-u može biti smeštena na drugoj lokaciji. Time se usklađuju objašnjenje deljenih podataka i raniji opis tablespace-a.

---

### Konekcija, endpoint i WSL

Lekcija 01 sada samo uvodi da klijent može koristiti TCP ili lokalni Unix socket i upućuje na [lekciju 03](../00_intro/03_connecting_to_postgresql_with_psql.md) za parametre konekcije i autentifikaciju. Provereni kursni primer koristi Unix socket `/var/run/postgresql` i port `5433`; da li je TCP ili socket prikladniji zavisi od lokacije klijenta i servera i konkretne konfiguracije, ne od univerzalnog pravila za WSL.

---

### `search_path`, tok komunikacije i SQLAlchemy

Lekcija 01 sada samo uvodi da `search_path` utiče na razrešavanje imena bez prefiksa šeme i upućuje na [lekciju 02](../00_intro/02_postgresql_cluster_database_schema_roles.md) za detalje o šemama i privilegijama. Mermaid dijagram razdvaja SQL zahtev od rezultata ili greške i prikazuje da server upravlja klasterom, koji sadrži baze.

SQLAlchemy pasus sada preciznije razlikuje komponente: `Engine` upravlja dijalektom i konekcijama, ORM `Session` koristi `Engine` za rad sa ORM objektima, a DBAPI drajver prenosi naredbe i rezultate između Python procesa i servera. Nijedna od tih komponenti ne zamenjuje PostgreSQL server.

Ostali glavni pojmovi provereni su u kontekstu lekcije: razlika SQL-a i PostgreSQL-a, uloga `psql`, PostgreSQL klastera, baze, šeme, tablespace-a i udaljene konekcije, kao i tipičan model SQLite rada. Dodat je zvanični izvor za PostgreSQL server i pozadinske procese.

**Zaključak:** nakon ovih preciziranja lekcija je teorijski ispravna za uvodni nivo i kursno okruženje. Možeš preći na sledeću lekciju.

---

## Pitanje 6

Kako da izađem iz pager-a a da ne izađem iz `psql` sesije? Kada se rezultat SQL upita prikaže u pager-u, obično se vidi `(END)` na dnu terminala.

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       version() AS server_version;
```

---

## Odgovor 6

Najpre da razjasnimo šta je `pager` u kontekstu `psql` terminala. `Pager` je program koji omogućava pregled dugih izlaza po stranicama, umesto da se sve odmah ispiše u terminalu. U `psql`-u, kada rezultat SQL upita ne stane u jedan ekran, automatski se otvara pager, obično `less`, kako bi korisnik mogao da se kreće kroz rezultat. Pager omogućava pomeranje po tekstu koristeći tastere za navigaciju (`j`, `k`, `PageUp`, `PageDown`) i prikazuje `(END)` kada se dođe do kraja izlaza. Ovo je posebno korisno kada se radi sa tabelama koje imaju mnogo redova ili kolona, jer omogućava pregled bez gubitka konteksta i bez pretrpavanja terminala.

---

### Zašto je rezultat bio preširok

U `psql` terminalu, kada se rezultat SQL upita prikaže u pager-u i vidi se `(END)` na dnu, to znači da je izlaz trenutno otvoren u pager-u, obično programu `less`. Da bi izašao iz pager-a a da ne zatvoriš `psql` sesiju, dovoljno je pritisnuti malo slovo `q`.

Ako želiš da trajno isključiš pager za trenutnu `psql` sesiju, možeš koristiti komandu `\pset pager off`. Ovo će omogućiti da se svi rezultati SQL upita odmah ispisuju u terminalu, bez otvaranja pager-a. Kada želiš da ponovo uključiš pager, koristi `\pset pager on`.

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

`\pset pager off` utiče samo na prikaz u trenutnoj `psql` sesiji; ne menja bazu niti server. Ako kasnije želiš da se dugi rezultati ponovo otvaraju u pager-u, unesi `\pset pager on`.

Ako ti je potrebna puna informacija iz `version()`, možeš je prikazati u proširenom rasporedu, gde svaka kolona dobija svoj red, pomoću `\x auto`. Zatim ako želiš da se vrati standardni horizontalni prikaz, koristi `\x off`.

---

### Kako zatvoriti prikaz, a ostati u `psql`

Dok vidiš `(END)`, pritisni malo slovo `q`. Time zatvaraš samo pager i vraćaš se na `psql` prompt; sama sesija i konekcija ostaju otvorene. Kada vidiš `sql_learning=>` ili drugi `psql` prompt, možeš odmah uneti sledeći SQL upit.

Nemoj unositi `\q` ako želiš da ostaneš u `psql`: ta meta-komanda završava `psql` sesiju. `Ctrl+D` takođe može poslati EOF i zatvoriti klijentski proces. Ako je pager već zatvoren i prompt je vidljiv, ne moraš ništa posebno da „izađeš“ — `psql` je spreman za sledeću komandu.

---

## Pitanje 7

Koje opcije za formatiranje izlaza u `psql` terminalu postoje, slične SQLite `.mode` komandi? Kako se one koriste i na koji način utiču na prikaz rezultata?

---

## Odgovor 7

U `psql`-u je najbliži ekvivalent SQLite CLI komandi `.mode` meta-komanda `\pset`, kojom podešavaš format i izgled rezultata. Nije potpuno ista komanda i opcije se ne poklapaju jedan-na-jedan, ali obe menjaju način na koji klijentski terminal prikazuje rezultate; ne menjaju bazu niti server.

Za čitljivu tabelu, približno kao SQLite `.mode box`, unesi u interaktivni `psql` prompt sledeće komande:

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

## Pitanje 8

Gde se vidi verzija `psql` klijenta u izlazu `psql --version`?

---

## Odgovor 8

Verzija `psql` klijenta nalazi se u izlazu `psql --version` odmah posle oznake `(PostgreSQL)`: u primeru `psql (PostgreSQL) 19.0 (Ubuntu 19.0-2.pgdg24.04+1)`, to je **`19.0`**.

Završni deo `(Ubuntu 19.0-2.pgdg24.04+1)` nije dodatna verzija servera; to je identifikator pakovanja/izgradnje. U ovom WSL okruženju sam proverio da je instalirani paket `postgresql-client-19` verzije `19.0-2.pgdg24.04+1` i da dolazi iz PGDG repozitorijuma za Ubuntu 24.04. Broj programa je kraći `19.0`; ostatak govori o paketu kojim je klijent instaliran.

Za poređenje, `psql --version` proverava lokalni klijent bez konekcije, a `SELECT version()` prikazuje verziju servera na koji je trenutno uspostavljena konekcija. Dopunio sam i raniji odeljak u ovom fajlu tako da je svaki deo `psql --version` izlaza objašnjen u tabeli.

---

## Pitanje 9

Na koji način `SELECT version()` i `pg_stat_activity` prikazuju informacije o serveru i konekcijama, i kako tumačiti njihove izlaze?

Kako se razlikuju informacije koje pružaju `SELECT version()` i `pg_stat_activity`, i na šta treba obratiti pažnju prilikom tumačenja njihovih izlaza?

---

## Odgovor 9

`SELECT version()` vraća tekst o **PostgreSQL serveru** — njegovu verziju, Ubuntu/PGDG oznaku pakovanja, ciljnu platformu i podatak o kompajleru. Tabela je samo prikaz koji formatira `psql`.

Upit nad `pg_stat_activity` prikazuje jedan red po serverskom procesu u trenutku izvršavanja. Kolona `pid` označava PID procesa na serveru, `application_name` ime klijentske aplikacije, a `state = active` znači da backend tada izvršava upit. Zato osam redova u uzorku nije isto što i osam korisničkih konekcija: sedam PID-ova su interni procesi servera, a jedan je backend koji opslužuje `psql`. Vrednosti i broj redova mogu se promeniti kada se upit ponovo pokrene.

Za prikaz `NULL` vrednosti umesto praznih ćelija koristi `\pset null '<NULL>'`; time se menja samo prikaz u trenutnoj `psql` sesiji, a ne stvarne vrednosti u bazi.

---

## Pitanje 10

Kako pravilno popuniti formular za novu konekciju u PostgreSQL ekstenziji, posebno deo vezan za lozinku?

---

## Odgovor 10

U [odeljku o Microsoft PostgreSQL ekstenziji u Odgovoru 2](#postgresql-ekstenzija-od-microsoft-a) dodao sam tabelu sa vrednostima za lokalni WSL klaster: host `localhost`, port `5433`, rola `jole-pavlovic-dev` i baza `sql_learning`. Najvažnije je da **Password** očekuje lozinku PostgreSQL role, a ne lozinku Windows/Linux naloga ili VS Code-a.

Trenutni `psql` način rada koristi Unix socket i `peer` autentifikaciju, pa ne traži PostgreSQL lozinku. Formular sa `localhost` koristi TCP; provera ovog lokalnog endpoint-a bez lozinke vratila je `fe_sendauth: no password supplied`. Ako već znaš lozinku role, unesi je. Ako je ne znaš, `\password` u već povezanoj `psql` sesiji bezbedno postavlja novu lozinku za trenutnu rolu; ta promena je opciona i nije je potrebno izvršiti ako želiš da nastaviš samo sa socket klijentom.

**Save Password** je samo opcija za bezbedno pamćenje lozinke nakon što je postavljena; ona ne kreira niti menja PostgreSQL lozinku. Prvo koristi **Test Connection**, pa tek po uspehu **Save & Connect**. Ne šalji lozinku kroz chat niti je upisuj u fajl projekta.

---

## Pitanje 11

Kako pravilno popuniti napredna podešavanja i polje za čuvanje lozinke u PostgreSQL ekstenziji?

---

## Odgovor 11

Vidljiva polja odgovaraju prethodno opisanom profilu: **Server name** `localhost`, **Authentication Type** `Password`, **User name** `jole-pavlovic-dev`, **Database name** `sql_learning`, naziv konekcije i grupa `Servers`. **Save Password** može ostati označen ako želiš da VS Code bezbedno zapamti lozinku; to je opciono i ne menja lozinku na PostgreSQL serveru.

Pre povezivanja obavezno otvori **Advanced** i proveri da je **Port** postavljen na `5433`. Slika prikazuje zatvorena napredna podešavanja, pa se port na njoj ne vidi; ako ostane podrazumevani `5432`, konekcija bi ciljala drugi klaster.

Polje za lozinku je maskirano, zato ne mogu potvrditi da li je uneta prava vrednost. Ona mora biti lozinka PostgreSQL role `jole-pavlovic-dev`, ne lozinka Windows/Linux naloga ili VS Code-a. Kada proveriš port i lozinku, prvo izaberi **Test Connection**; ako test uspe, završi sa **Save & Connect**. Ne šalji lozinku u chat.

---

## Pitanje 12

Kako pravilno popuniti napredna podešavanja u formularu za novu konekciju, posebno polja **Port**, **Application Name**, **Connect Timeout** i **Save To**, kao i kada i kako koristiti opciju **Save Password**?

---

## Odgovor 12

Na slici su **Save To: User Settings (Global)** i **Port: 5433** ispravno izabrani za lični profil ka kursnom PostgreSQL 19 klasteru. **Save To** određuje gde se čuva profil konekcije; ostavi `User Settings (Global)` da detalji profila ne budu zapisani u workspace podešavanja koja se mogu deliti. To se razlikuje od kućice **Save Password**, koja čuva lozinku u bezbednom skladištu akreditiva.

`Application Name` može ostati `vscode-pgsql` ili se promeniti u `vscode-pgsql-learning`; taj naziv pomaže da prepoznaš klijentsku konekciju u `pg_stat_activity`. `Connect Timeout: 15` je dobar podrazumevani izbor: ograničava čekanje na uspostavljanje konekcije, ne trajanje upita.

Za lokalno učenje ostavi **Server**, **Client**, **SSL** i **Security** podešavanja na podrazumevanim vrednostima, a **SSH Tunnel** isključenim. Ako želiš dodatnu zaštitu od nenamernih Copilot izmena, izaberi **Copilot → Read Only**; to ne sprečava ručno pokretanje tvojih SQL upita. **Read/Write** koristi samo kada namerno dopuštaš Copilot-u da menja podatke ili šemu u odgovarajućoj probnoj bazi.

---

## Pitanje 13

Koja su pravila i preporuke za popunjavanje polja u Server i Client sekcijama, kao i kako pravilno koristiti Copilot režime za čitanje i upis podataka?

---

## Odgovor 13

Posebno obrati pažnju na to da li neka polja treba ostaviti praznim, koje vrednosti su podrazumevane i kada je preporučljivo koristiti određene opcije, kako bi konekcija bila ispravna i bezbedna za lokalno učenje i eksperimentisanje. Takođe, vodi računa o tome da pravilno popunjena polja u Server i Client sekcijama omogućavaju stabilnu i pouzdanu konekciju, dok pravilno korišćenje Copilot režima osigurava da tvoje akcije nad bazom budu u skladu sa željenim nivoom kontrole i bezbednosti.

---

### 1. Server i Client opcije

Za trenutnu konekciju `localhost:5433` ostavi **Host IP Address**, **Command-Line Options**, **Require Peer** i **Service Name** praznim. Polje **Client Encoding** već ima `utf8`, što je dobar izbor. Detalji o svakom polju i zašto ga ne treba menjati bez posebne potrebe dodati su u [odeljak Server i Client u Odgovoru 2](#polja-u-odeljcima-server-i-client).

---

### 2. Copilot: Read Only naspram Read/Write

Ako izabereš **Read Only**, Copilot preko ovog profila može da obavlja samo operacije čitanja i ne bi trebalo da izvršava izmene nad bazom preko konekcije ekstenzije. **Read/Write** dozvoljava Copilot-u da izvršava i operacije izmene kada se traže i kada su dostupne kroz ekstenziju.

Ograničenje se odnosi na Copilot-ove operacije preko ovog profila, ne na samu PostgreSQL konekciju: ono ne menja privilegije role `jole-pavlovic-dev`, ne blokira `INSERT`/`UPDATE`/`DELETE` koje ti ručno pokreneš iz editora ili `psql`, niti utiče na druge klijente. Copilot i dalje može da sastavi SQL tekst za upis; **Read Only** ograničava njegovo izvršavanje nad ovom konekcijom. Ako želiš da nijedan klijent ne može da upisuje, potrebna je posebna PostgreSQL rola sa samo `SELECT` privilegijama ili druga serverska zaštita, a ne samo Copilot režim.

---

## Pitanje 14

Da li sam dobro razumeo da `Require Peer` važi samo za Unix socket konekcije i da se ne primenjuje na TCP konekcije preko `localhost`?

---

## Odgovor 14

Nisi pogrešno razumeo lekciju; ja nisam dovoljno jasno rekao da govorim o **dva različita načina povezivanja**. Lekcija opisuje kursnu `psql` komandu sa `-h /var/run/postgresql`, dok sam za Microsoft ekstenziju predložio **Server name** `localhost`. Obe konekcije mogu stići do istog PostgreSQL 19 servera i baze, ali ne koriste isti transport.

| Konekcija                                                          | Šta znači adresa                       | Način povezivanja                                         | Autentifikacija                                                                            |
| ------------------------------------------------------------------ | -------------------------------------- | --------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| `psql -h /var/run/postgresql -p 5433 -d sql_learning`              | Putanja do direktorijuma Unix socket-a | Lokalna komunikacija između programa na istom WSL sistemu | `peer` proverava operativni identitet klijentskog procesa; zato ova veza ne traži lozinku. |
| Microsoft ekstenzija: **Server name** `localhost`, **Port** `5433` | Lokalna loopback adresa                | TCP/IP, iako su server i klijent na istoj mašini          | U ovom okruženju server za ovaj TCP profil traži lozinku PostgreSQL role.                  |

Isti server može da sluša i na Unix socket-u i na TCP portu. Zato je moguće da socket konekcija radi bez lozinke, a TCP konekcija zahteva lozinku; izbor zavisi od adrese/transporta i odgovarajućeg pravila autentifikacije, ne samo od toga što je server „lokalan“. Provera `\conninfo` iz socket sesije prikazala je `Socket Directory /var/run/postgresql` i `Password Used false`; TCP pokušaj bez lozinke vratio je `fe_sendauth: no password supplied`.

Postoje dve različite upotrebe reči „peer“ koje su se ovde pomešale. PostgreSQL metoda `peer` proverava **klijentski** operativni identitet i mapira ga na baznu rolu pri Unix socket konekciji. Ekstenzijsko polje **Require Peer** proverava **operativnog korisnika serverskog procesa** i odnosi se na socket; ono ne bira transport, ne uključuje `peer` autentifikaciju za `localhost` i ne zamenjuje lozinku. Zato je ispravno ostaviti **Require Peer** praznim u profilu `localhost`/TCP.

Lekciju sam dopunio kratkom tabelom koja poredi ove dve putanje, tako da razlika bude jasna i pri sledećem čitanju.

---

## Pitanje 15

Da li je moguće da opcija **New Query** bude dostupna samo preko landing stranice ekstenzije, a ne desnim klikom na server u panelu? Koliko je sama ekstenzija praktična i korisna u svakodnevnom radu sa PostgreSQL bazama?

---

## Odgovor 15

### Gde otvoriti New Query

Dobro si postupio: **New Query** na landing stranici ekstenzije je ispravan način da otvoriš SQL editor. Moja ranija tvrdnja da treba desnim klikom na server da dobiješ tu opciju nije odgovarala tvom prikazu i bila je previše kategorična. Ako se landing stranica ne otvori sama, u Command Palette pokreni **PGSQL: Get Started**, a zatim izaberi **New Query**.

Kada se editor otvori, proveri da su izabrani pravi server i baza — za samostalne kursne primere obično PostgreSQL 19, port `5433` i `sql_learning`. Tek tada izvrši upit, po mogućnosti označen ili trenutni SQL izraz, umesto celog fajla.

---

### Koliko ekstenzija pomaže u praksi

Učenje preko ekstenzije može dosta da pomogne u svakodnevnom radu: možeš da upravljaš konekcijama, pregledaš objekte baze, koristiš dopunjavanje naziva, izvršavaš upite, vidiš rezultate i poruke o greškama, kao i da istražuješ planove izvršavanja. Slične SQL editore i vizuelne alate srešćeš u mnogim razvojnim okruženjima, pa su te radne navike korisne i profesionalno.

Ekstenzija ipak ne zamenjuje razumevanje SQL-a niti je jedini način rada. Za dobar ritam učenja pokušaj prvo sam da sastaviš upit, a zatim koristi IntelliSense za proveru naziva i pregled šeme. Uvek proveri aktivnu bazu i konekciju, pokreni samo ono što želiš da testiraš i protumači rezultat samostalno. Povremeno ponovi jednostavne provere u `psql`; tako ćeš preneti znanje i u okruženje bez iste ekstenzije. Ne moraš učiti svaku opciju panela — prvo savladaj konekciju, bazu, SQL editor, izvršavanje pojedinačnog upita i pregled rezultata.

---

## Pitanje 16

[01_what_is_postgresql.md](../00_intro/01_what_is_postgresql.md) i [dan_01.md](./dan_01.md)

Završili smo sa prvom lekcijom. Molim te proveri fajlove koje sam ti poslao u smislu teoretske tačnosti. Ako smatraš da ih treba dopuniti ti to učini. Imaj na umu da je sledeće lekcije iz oblasti [00_intro](../00_intro). Ako se u njima objašnjavaju detaljnije neki koncepti onda nemaš potrebe da ih detaljnije objašnjavaš u fajlovima koje sam ti poslao.

---

## Odgovor 16

Osnovna teorija lekcije 01 je ispravna: PostgreSQL je objektno-relacioni DBMS, `SQL` je jezik, PostgreSQL server obrađuje SQL, a `psql` je klijentski alat. Uređene su sledeće formulacije koje su mogle da navedu na pogrešan zaključak:

- `psql` je zvanični klijentski alat PostgreSQL projekta, ali nije nužno instaliran zajedno sa serverskim paketom.
- SQLite nema zaseban server koji bi „kombinovao“ sa klijentom. SQLite biblioteka se izvršava u procesu aplikacije ili CLI-ja koji je koristi i pristupa fajlu baze.
- PostgreSQL pokreće backend proces po klijentskoj konekciji, ne po svakom SQL zahtevu. Određeni upiti mogu dodatno koristiti paralelne radnike; to ne znači da su svi upiti paralelni.
- Backend proces ima sopstveni adresni prostor i stanje sesije, ali nije potpuno izolovan od kvara: neočekivani prestanak podređenog procesa može navesti glavni proces da prekine i druge konekcije radi oporavka. Obična SQL greška nije isto što i procesni kvar.
- Opis prava je preciziran: autentifikacija i pravo povezivanja proveravaju se pri uspostavljanju konekcije, a privilegije nad tabelama i drugim objektima proveravaju se pri odgovarajućim operacijama.
- U instalaciji kursa `current_setting('server_version')` je proverom vratio `19.0 (Ubuntu 19.0-2.pgdg24.04+1)`. To je kraći tekst od `version()` i trenutni primer u Q&A fajlu je tačan.

Da se ne ponavljaju sledeće lekcije, obim lekcije 01 je sužen na uvodni pregled i kratku proveru verzije. Hijerarhija klastera, baza, šema i rola detaljno se obrađuje u [lekciji 02](../00_intro/02_postgresql_cluster_database_schema_roles.md); `psql` parametri, socket/TCP i autentifikacija u [lekciji 03](../00_intro/03_connecting_to_postgresql_with_psql.md); a `\connect` u odnosu na SQLite `ATTACH` u [lekciji 04](../00_intro/04_postgresql_switching_databases_vs_sqlite_attach.md). Raniji praktični odgovori o pager-u, izlaznom formatu i VS Code ekstenziji sačuvani su u ovom dnevnom fajlu.

Provera je zasnovana na zvaničnoj PostgreSQL dokumentaciji za [Frontend/Backend Protocol](https://www.postgresql.org/docs/19/protocol.html), [Managing Kernel Resources](https://www.postgresql.org/docs/19/kernel-resources.html), [Parallel Query](https://www.postgresql.org/docs/19/parallel-query.html) i [psql](https://www.postgresql.org/docs/19/app-psql.html), kao i na read-only upitu nad kursnom bazom.

---
