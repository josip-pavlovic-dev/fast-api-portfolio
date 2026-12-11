# 01 — Šta je PostgreSQL: sistem baze podataka, server i klijent

## Cilj lekcije

U ovoj lekciji upoznaćeš PostgreSQL kao relacioni sistem za upravljanje bazom podataka i razlikovaćeš PostgreSQL server, logičku bazu, SQL jezik i klijentski program `psql`. Razumevanje ovih razlika je važno jer se PostgreSQL-u ne pristupa otvaranjem jednog `.db` fajla: klijent uspostavlja konekciju sa serverom, bira bazu i šalje joj SQL naredbe.

Primeri su samo za čitanje i koriste PostgreSQL 19 klaster na portu `5433`, bazu `sql_learning` i lokalnu konekciju preko Unix socket-a. PostgreSQL 16 klaster na portu `5432` je odvojen; uvek proveri port pre povezivanja.

## Šta je PostgreSQL?

**Sistem za upravljanje bazom podataka** (DBMS — _Database Management System_) je softver koji omogućava kreiranje, čitanje i menjanje podataka, čuvanje strukture baze i sprovođenje pravila pristupa i integriteta. **Relacioni DBMS** (RDBMS) organizuje podatke u relacije koje se obično predstavljaju tabelama, kolonama i redovima, a veze među podacima opisuju se ključevima i ograničenjima.

PostgreSQL je relacioni sistem za upravljanje bazom podataka. On razume SQL, upravlja bazama i njihovim objektima, proverava pristup i izvršava upite koje mu pošalju klijenti. SQL je jezik kojim opisuješ upite i promene; PostgreSQL je sistem koji ih obrađuje.

| Pojam             | Šta predstavlja                                             | Primer                                   |
| ----------------- | ----------------------------------------------------------- | ---------------------------------------- |
| PostgreSQL        | Sistem za upravljanje bazama podataka                       | Server koji obrađuje SQL i čuva baze     |
| SQL               | Jezik za definisanje, čitanje i menjanje podataka           | `SELECT current_database();`             |
| Server            | Serverski proces koji prihvata konekcije i obrađuje zahteve | PostgreSQL 19 koji sluša na portu `5433` |
| Baza (`database`) | Logički izabrana baza kojom upravlja server                 | `sql_learning`                           |
| Klijent           | Program koji se povezuje sa serverom                        | `psql` ili FastAPI aplikacija            |
| `psql`            | PostgreSQL klijentski alat za komandnu liniju               | Program kojim šalješ SQL serveru         |

PostgreSQL server, baza i `psql` nisu zamenljivi nazivi. Pokretanje `psql` ne pokreće PostgreSQL server, a `psql` ne sadrži bazu koju otvara sa diska. Klijent uspostavlja konekciju sa već pokrenutim serverom i radi sa izabranom bazom.

## Kako klijent komunicira sa PostgreSQL serverom?

Klijent šalje zahtev preko konekcije. Konekcija može koristiti mrežni TCP protokol ili lokalni Unix socket; u oba slučaja zahtev obrađuje PostgreSQL server. Server proverava konekciju i dozvole, izvršava SQL u izabranoj bazi i vraća rezultate klijentu.

```mermaid
flowchart LR
    terminal["Terminal"] --> psql["psql klijent"]
    app["FastAPI aplikacija"] --> driver["SQLAlchemy + PostgreSQL drajver"]
    psql --> connection["Konekcija preko socket-a ili TCP-a"]
    driver --> connection
    connection --> server["PostgreSQL serverski proces"]
    server --> cluster["PostgreSQL klaster"]
    cluster --> database["Izabrana baza, npr. sql_learning"]
    database --> result["Rezultat ili poruka o grešci"]
    result --> psql
    result --> driver
```

Server upravlja svojim direktorijumom podataka i fizičkim fajlovima. Klijentski programi ne treba da otvaraju ili menjaju te fajlove direktno; oni koriste konekciju. PostgreSQL termin **klaster** ovde označava skup baza kojima upravlja jedna PostgreSQL serverska instanca, a ne nužno grupu računara. Klaster, baza, šema i rola biće detaljnije objašnjeni u narednoj lekciji.

## PostgreSQL nije SQLite sa drugim nastavkom fajla

U tipičnom SQLite radu aplikacija ili `sqlite3` CLI koristi SQLite biblioteku koja se izvršava unutar procesa klijenta i pristupa fajlu baze. PostgreSQL radi kao poseban serverski proces: `psql` ili aplikacija povezuje se sa serverom, a server upravlja bazama i fajlovima.

| Pitanje                        | SQLite u tipičnom lokalnom radu                             | PostgreSQL                                                    |
| ------------------------------ | ----------------------------------------------------------- | ------------------------------------------------------------- |
| Ko obrađuje SQL?               | SQLite biblioteka u procesu aplikacije ili CLI-ja           | Zaseban PostgreSQL serverski proces                           |
| Kako klijent bira bazu?        | Otvara putanju do fajla baze                                | Povezuje se na server, port i bazu                            |
| Da li je CLI server?           | Ne; `sqlite3` CLI je klijent koji koristi SQLite biblioteku | Ne; `psql` je klijent koji se povezuje sa PostgreSQL serverom |
| Gde se čuvaju fizički fajlovi? | U fajlu ili fajlovima kojima SQLite upravlja                | U PostgreSQL direktorijumu podataka kojim upravlja server     |

SQLite CLI može da otvori fajl kao glavnu bazu ili da u konekciji koristi `ATTACH DATABASE`. PostgreSQL `psql` komanda `\connect` odnosno `\c` uspostavlja konekciju sa drugom bazom; to nije isto što i SQLite `ATTACH`. PostgreSQL uobičajeno povezuje jednu sesiju sa jednom bazom, dok šeme organizuju tabele unutar te baze. Ove razlike ćemo razraditi u planiranim lekcijama o povezivanju i radu sa postojećom bazom.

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

## Kada ima smisla koristiti PostgreSQL?

PostgreSQL je koristan kada aplikacija treba centralizovanu bazu kojoj pristupa više klijenata, kontrolu pristupa kroz role, rad preko mreže ili funkcije servera za upravljanje podacima. SQLite je često jednostavniji izbor za lokalni fajl, ugrađene scenarije, testove i aplikacije kojima ne treba zaseban serverski servis.

Ovo nisu apsolutna pravila izbora: SQLite se može koristiti u web aplikaciji, a PostgreSQL ne mora biti udaljen od aplikacije. Izbor zavisi od načina pristupa, broja i obrasca upisa, operativnih potreba i zahteva za konkurentnim radom. U ovoj oblasti cilj je da razumeš arhitekturu i konekciju; administraciju, optimizaciju i bezbednosna podešavanja obrađivaćemo tek kada budu relevantna.

## SQLAlchemy 2.0 veza

SQLAlchemy 2.0 je Python alat koji može da se poveže sa PostgreSQL-om preko odgovarajućeg DBAPI drajvera, kao što je psycopg. SQLAlchemy `Engine` i ORM sesija su klijentske komponente: šalju SQL serveru i obrađuju njegove rezultate, ali nisu PostgreSQL server, ne čuvaju fajlove baze i ne zamenjuju `psql`. U ovom prvom uvodu ne menjamo aplikacione modele niti pokrećemo SQLAlchemy vežbu.

## Provera razumevanja

1. Koja je razlika između SQL-a i PostgreSQL-a?
2. Zašto `psql` nije PostgreSQL server niti sama baza?
3. Ko obrađuje SQL koji `psql` pošalje?
4. Šta prikazuje `psql --version`, a šta `SELECT version()`?
5. Zašto se u ovom kursu navodi port `5433`?
6. Po čemu se PostgreSQL konekcija razlikuje od otvaranja SQLite fajla?
7. Da li SQLAlchemy 2.0 zamenjuje PostgreSQL server? Objasni ulogu klijenta i drajvera.

## Izvori za dalje čitanje

- [PostgreSQL 19 — What Is PostgreSQL?](https://www.postgresql.org/docs/19/intro-whatis.html)
- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — Database Connection Control Functions](https://www.postgresql.org/docs/19/functions-info.html)
- [Izvorna SQLite lekcija: Šta je SQLite](../../sqlite_for_beginners/00_intro/01_what_is_sqlite.md)
