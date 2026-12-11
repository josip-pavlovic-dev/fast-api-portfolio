# 03 — Povezivanje sa PostgreSQL-om pomoću `psql`

## Cilj lekcije

U ovoj lekciji naučićeš kako `psql` uspostavlja konekciju sa već pokrenutim PostgreSQL serverom i kako se biraju server, port, baza i opciona rola. Naučićeš da proveriš aktivnu konekciju pre rada i da prepoznaš česte razlike između Unix socket i TCP konekcije.

Primeri su namenjeni lokalnom PostgreSQL 19 klasteru na portu `5433` i bazi `sql_learning`. Ne menjaju podatke ili šemu. PostgreSQL 16 klaster na portu `5432` je odvojen i ne treba ga slučajno izabrati.

## Povezivanje se dešava pre SQL upita

`psql` je klijentski program: prvo pokušava da se poveže sa već pokrenutom PostgreSQL instancom, a tek nakon uspešne konekcije možeš da šalješ SQL naredbe. Komanda za povezivanje zato navodi gde se server nalazi i kojoj bazi želiš da pristupiš.

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

U ovom kursnom okruženju `/var/run/postgresql` je direktorijum lokalnih Unix socket-a. `-p 5433` bira PostgreSQL 19 instancu, a `-d sql_learning` bira bazu unutar tog klastera. `-X` sprečava učitavanje ličnog `psql` startup fajla, pa početno ponašanje primera ne zavisi od podešavanja u `~/.psqlrc`.

| Opcija | Značenje                                                          | Primer u ovom okruženju                |
| ------ | ----------------------------------------------------------------- | -------------------------------------- |
| `-h`   | Host servera ili direktorijum Unix socket-a, zavisno od vrednosti | `/var/run/postgresql`                  |
| `-p`   | Port izabrane serverske instance                                  | `5433`                                 |
| `-d`   | Ime baze unutar klastera                                          | `sql_learning`                         |
| `-U`   | PostgreSQL rola kojom klijent traži prijavu                       | Navodi se samo ako želiš određenu rolu |
| `-X`   | Ne učitava `psql` startup fajl                                    | Koristi se za ponovljive primere       |

Komanda sadrži `-h`, `-p` i `-d` namerno: podrazumevane vrednosti mogu zavisiti od lokalnog sistema ili promenljivih okruženja. Port je naročito važan jer `5433` i `5432` ovde vode do odvojenih klastera.

## Unix socket i TCP konekcija

**Unix socket** je lokalni kanal za komunikaciju procesa na istoj mašini. Kada navedeš `-h /var/run/postgresql`, `psql` koristi taj lokalni socket direktorijum; ne povezuje se preko TCP mrežne adrese. Konekcija i dalje ide do PostgreSQL servera i i dalje koristi serverov port.

Za TCP konekciju `-h` obično sadrži ime hosta ili IP adresu, na primer `localhost`. Takva konekcija uspeva samo ako server sluša na toj adresi i njegova pravila autentifikacije i mrežni pristup je dozvoljavaju. U ovom kursnom okruženju provereni primer koristi Unix socket, pa nemoj pretpostaviti da je TCP prijava podešena na isti način.

```mermaid
flowchart LR
    cmd["psql -h ... -p ... -d ..."] --> endpoint{"Izabrani endpoint"}
    endpoint -->|Unix socket| socket["Lokalni socket direktorijum"]
    endpoint -->|TCP| tcp["Host ili IP adresa"]
    socket --> server["PostgreSQL instanca na portu 5433"]
    tcp --> server
    server --> auth["Provera autentifikacije i privilegija"]
    auth --> database["Izabrana baza: sql_learning"]
    database --> prompt["psql prompt za SQL i meta-komande"]
```

## PostgreSQL rola i autentifikacija

`-U` bira PostgreSQL rolu kojom `psql` pokušava da se prijavi; sama opcija ne kreira rolu i ne dodeljuje joj privilegije. Rola mora da postoji u izabranom klasteru, server mora da prihvati izabrani način autentifikacije, a rola mora imati pravo povezivanja na bazu.

Za lokalni Unix socket u ovom okruženju koristi se podešena lokalna autentifikacija, koja može uključivati `peer` proveru identiteta operativnog sistema. To ne znači da je svaki Linux nalog automatski PostgreSQL rola ili da svaka rola ima isti pristup. Pravila zavise od PostgreSQL konfiguracije, posebno od `pg_hba.conf`.

Nemoj stavljati lozinku u komandnu liniju, fajl vežbe ili Git. Kada server zahteva lozinku, koristi bezbedan prompt ili upravljanje tajnama koje obezbeđuje tvoje okruženje; `-W` može zatražiti lozinku interaktivno, ali ne menja serverovu politiku autentifikacije. Ovaj kursni primer koristi lokalnu konekciju i ne zahteva unos lozinke.

## Proveri gde si se povezao

Posle povezivanja proveri aktivnu konekciju pre nego što izvršiš druge naredbe:

```text
\conninfo
```

`\conninfo` je `psql` meta-komanda. Prikazuje izabranu bazu, rolu i detalje endpoint-a; ne šalje SQL serveru i ne završava se tačka-zarezom.

SQL upit može prikazati bazu, rolu, podešeni port servera i da li je konekcija preko TCP-a:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       current_setting('port') AS configured_server_port,
       inet_server_addr() AS tcp_server_address,
       inet_server_port() AS tcp_server_port;
```

Za provereni Unix socket primer `current_setting('port')` vraća `5433`, dok su `inet_server_addr()` i `inet_server_port()` `NULL`: te dve funkcije vraćaju TCP endpoint kada je konekcija TCP, a ne adresu Unix socket-a. Uporedi rezultat sa `\conninfo`; nemoj zaključiti da server nije dostupan samo zato što je TCP adresa `NULL`.

Kada završiš, izađi iz `psql`-a pomoću:

```text
\q
```

Izlazak zatvara klijentsku sesiju, ali ne zaustavlja PostgreSQL server i ne briše bazu.

## Česti problemi i bezbedna provera

| Simptom                                                   | Moguće objašnjenje                                                              | Sledeća bezbedna provera                                                                          |
| --------------------------------------------------------- | ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `connection refused` ili socket fajl nije pronađen        | Server nije pokrenut na izabranoj adresi/portu ili je putanja socket-a pogrešna | Proveri port `5433`, socket putanju i stanje serverske instance                                   |
| `database ... does not exist`                             | `-d` navodi bazu koja ne postoji u izabranom klasteru                           | Proveri `-p` i ime baze; PostgreSQL neće napraviti novu bazu samo zato što si se pokušao povezati |
| `role ... does not exist` ili autentifikacija nije uspela | Rola nije prisutna u tom klasteru ili ne odgovara pravilima prijave             | Proveri `-p`, `-U` i dozvoljeni način autentifikacije; ne menjaj role radi zaobilaženja greške    |
| Povezivanje uspe, ali vidiš neočekivane podatke           | Izabran je drugi klaster ili baza                                               | Proveri `\conninfo`, `current_database()` i verziju servera                                       |

Pogrešna SQLite putanja može otvoriti ili napraviti prazan fajl baze; pogrešan PostgreSQL naziv baze obično dovodi do greške pri povezivanju, a ne do automatskog kreiranja baze. Ipak, pogrešan port može voditi do druge postojeće instance, zato proveri konekciju pre rada.

Ako se konekcija uspostavi, SQL naredbe koje sama izvršiš i dalje mogu menjati podatke. Ova lekcija i prateći CLI fajl koriste samo provere za čitanje i ne pokreću `INSERT`, `UPDATE`, `DELETE` niti DDL.

## PostgreSQL i SQLite: povezivanje

| Tema                                | SQLite CLI                                            | PostgreSQL `psql`                                    |
| ----------------------------------- | ----------------------------------------------------- | ---------------------------------------------------- |
| Šta bira argument putanje ili hosta | Putanju do fajla baze                                 | Server ili lokalni socket endpoint                   |
| Kako se bira baza                   | Fajl koji CLI otvara kao glavnu bazu                  | Baza preko opcije `-d` nakon povezivanja sa serverom |
| Ako cilj ne postoji                 | Otvaranje pogrešne putanje može napraviti prazan fajl | Povezivanje sa nepostojećom bazom ne kreira je       |
| Kako se proverava aktivna konekcija | `.databases`                                          | `\conninfo` i SQL funkcije kao `current_database()`  |
| Ko obrađuje upit                    | SQLite biblioteka u procesu CLI-ja                    | PostgreSQL server kojem `psql` šalje SQL             |

Osnovni prenosivi princip je da pre rada potvrdiš ciljnu bazu i konekciju. Konkretni parametri su specifični za alat: SQLite CLI radi sa putanjom i dot-komandama, a `psql` sa endpoint-om, bazom, rolom i svojim meta-komandama.

## Vežbe za samostalnu proveru

Koristi [CLI fajl za proveru konekcije](../playground/cli/03_psql_connection_check.txt) ili se poveži ručno na PostgreSQL 19 port `5433`, bazu `sql_learning`.

1. Objasni šta u komandnoj liniji biraju `-h`, `-p` i `-d`.
2. Poveži se preko socket putanje iz primera, pokreni `\conninfo` i proveri port i bazu.
3. Uporedi `current_setting('port')` sa `inet_server_port()` u Unix socket konekciji. Zašto poslednja vrednost može biti `NULL`?
4. Objasni zašto `-U` bira rolu, ali ne garantuje da ta rola može da se poveže.
5. Objasni razliku između greške zbog nepostojeće baze u PostgreSQL-u i pogrešne putanje do SQLite fajla.
6. Pre bilo kakve izmene podataka navedi koje informacije bi proverio da potvrdiš da si u pravom klasteru i bazi.

## Provera razumevanja

1. Da li `psql` pokreće PostgreSQL server? Objasni tok od komande do SQL prompta.
2. Koja je razlika između Unix socket i TCP konekcije?
3. Zašto ovaj kurs navodi port `5433`?
4. Šta prikazuje `\conninfo`, a šta `current_database()`?
5. Zašto `inet_server_port()` može vratiti `NULL` kada je konekcija uspešna?
6. Da li `psql -d nepostojeca_baza` kreira bazu? Šta treba proveriti?
7. Zašto lozinku ne treba stavljati u komandnu liniju ili kursni fajl?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — Connection Strings](https://www.postgresql.org/docs/19/libpq-connect.html)
- [PostgreSQL 19 — Client Authentication](https://www.postgresql.org/docs/19/client-authentication.html)
- [PostgreSQL 19 — Information Functions](https://www.postgresql.org/docs/19/functions-info.html)
- [SQLite izvorna lekcija: Povezivanje sa bazom](../../sqlite_for_beginners/00_intro/03_how_to_connect_to_sqlite.md)
- [Uputstvo za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md)

## SQLAlchemy 2.0 veza

SQLAlchemy `Engine` se povezuje sa serverom preko PostgreSQL drajvera i konekcionih podataka koji određuju host ili socket, port, bazu i rolu. Aplikacija zato mora da koristi pravi PostgreSQL endpoint kao i `psql`; ORM sesija ne bira automatski pravi klaster niti zaobilazi autentifikaciju i privilegije servera. U ovoj lekciji nema aplikacionih izmena niti SQLAlchemy vežbe.
