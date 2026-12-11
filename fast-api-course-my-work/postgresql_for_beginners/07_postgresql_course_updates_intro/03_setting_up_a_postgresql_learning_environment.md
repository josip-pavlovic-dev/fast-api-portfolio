# 03 — Priprema PostgreSQL okruženja za učenje

## Cilj lekcije

U ovoj lekciji pripremamo klijentsko okruženje za bezbedan rad sa već instaliranim PostgreSQL-om i Brightwater bazom. Razlikovaćemo proveru komandnog klijenta od provere servera, izabraćemo tačan klaster i bazu, potvrditi konekciju i izvršiti prvi read-only upit.

Ovo uputstvo opisuje konkretno kursno WSL/Linux okruženje; ne instalira server i ne pravi novu bazu. Detalji o PostgreSQL procesu, klasteru, `psql` opcijama i načinu konekcije obrađeni su u [oblasti 00](../00_intro/README.md), a ovde ih primenjujemo na postojeću [Brightwater bazu](../brightwater/README.md).

## 1. Delovi radnog okruženja

Za SQL rad potreban je DBMS koji obrađuje upite, klijentski alat koji se sa njim povezuje, baza koja sadrži očekivane tabele i rola koja ima pristup. **Klijentski alat** kao `psql` ne predstavlja PostgreSQL server; njegovo pokretanje ne pokreće niti instalira server.

| Deo                    | Uloga u ovom kursu                                                                   |
| ---------------------- | ------------------------------------------------------------------------------------ |
| PostgreSQL server      | Obrada upita i upravljanje bazama; kursni PostgreSQL 19 koristi port `5433`.         |
| `psql`                 | Klijentski komandni program kojim se uspostavlja konekcija i šalju upiti.            |
| Endpoint               | Lokalna Unix socket putanja `/var/run/postgresql` i serverov port `5433`.            |
| Baza                   | `brightwater_postgresql_practice`, postojeća kursna Brightwater kopija.              |
| Rola                   | PostgreSQL identitet koji server proverava pri prijavi i kome dodeljuje privilegije. |
| SQL editor u VS Code-u | Drugi klijent koji može slati SQL kada je povezan na isti ciljni server i bazu.      |

Povezivanje zahteva da se poklope endpoint, port, ime baze i način autentifikacije. Promena jednog od tih delova može povezati klijenta sa drugom instancom ili bazom; ime baze samo po sebi ne određuje server.

```mermaid
flowchart LR
    terminal["WSL terminal"] --> psql["psql klijent"]
    editor["SQL editor u VS Code-u"] --> driver["PostgreSQL drajver"]
    psql --> endpoint["Unix socket<br/>/var/run/postgresql"]
    driver --> endpoint
    endpoint --> server["PostgreSQL 19<br/>port 5433"]
    server --> database["brightwater_postgresql_practice"]
    database --> result["Rezultat SQL upita"]
```

## 2. Provera komandnog klijenta

Primeri pretpostavljaju da je trenutni terminal WSL/Linux i da je trenutni direktorijum koren repozitorijuma. Proveri lokaciju i dostupnost `psql` klijenta pre povezivanja:

```bash
pwd
command -v psql
psql --version
```

`command -v psql` pokazuje izvršni fajl koji Bash nalazi preko `PATH` promenljive, a `psql --version` prikazuje verziju klijentskog programa. Ovo još ne dokazuje da je server pokrenut, da je baza dostupna ili da klijent koristi pravi port.

U trenutnom kursnom okruženju PostgreSQL serveri su već pripremljeni: PostgreSQL 19 je na portu `5433`, a zasebni PostgreSQL 16 klaster na portu `5432`. Nemoj menjati port nasumično niti ponovo instalirati ili inicijalizovati server da bi „popravio“ neuspešnu konekciju; prvo pročitaj poruku o grešci i proveri izabrani endpoint. Na drugom računaru instalacija zavisi od operativnog sistema i načina hostovanja, zato koristi odgovarajuće [zvanično PostgreSQL uputstvo za preuzimanje i instalaciju](https://www.postgresql.org/download/) umesto komandi namenjenih nepovezanom sistemu.

## 3. Povezivanje sa postojećom Brightwater bazom

Iz korena repozitorijuma pokreni:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

| Deo komande                          | Šta izabira                                                                      |
| ------------------------------------ | -------------------------------------------------------------------------------- |
| `psql`                               | PostgreSQL klijentski program.                                                   |
| `-X`                                 | Sprečava učitavanje ličnog `~/.psqlrc` fajla radi ponovljivog ponašanja primera. |
| `-h /var/run/postgresql`             | Lokalni Unix socket direktorijum; nije ime baze.                                 |
| `-p 5433`                            | Kursni PostgreSQL 19 klaster; port `5432` je druga instanca.                     |
| `-d brightwater_postgresql_practice` | Postojeća Brightwater baza unutar izabranog klastera.                            |

Ova komanda samo pokušava da se poveže; ne kreira bazu i ne primenjuje šemu. PostgreSQL proverava rolu i dozvole prema serverskim pravilima. Ako konekcija ne uspe, nemoj uklanjati `-p` ili menjati bazu nasumično, jer podrazumevane vrednosti mogu izabrati drugo odredište.

## 4. Potvrda konekcije pre SQL rada

Kada se pojavi `psql` prompt, proveri aktivnu vezu pomoću `psql` meta-komande:

```text
\conninfo
```

Zatim proveri odredište i verziju servera SQL upitom:

```sql
SELECT current_database() AS database_name,
       current_schema() AS schema_name,
       current_user AS database_role,
       current_setting('port') AS server_port,
       version() AS server_version;
```

Očekivana baza je `brightwater_postgresql_practice`, a port servera `5433`. `\conninfo` obrađuje `psql` klijent, dok `SELECT` šalje PostgreSQL serveru; `psql --version` prikazuje klijentsku verziju, a `version()` serversku verziju. Vrednost role zavisi od lokalne autentifikacije i ne treba unapred pretpostavljati određeno ime.

U SQL editoru koji nije `psql` pokreći samo SQL naredbe; meta-komande kao `\conninfo` i `\q` nisu SQL. Ako koristiš VS Code SQL ekstenziju, potvrdi da njena konekcija koristi port `5433` i bazu `brightwater_postgresql_practice`, jer otvoren `.sql` fajl ne bira automatski PostgreSQL odredište.

## 5. Prvi read-only upit

Posle potvrde baze možeš pročitati nekoliko postojećih porudžbina:

```sql
SELECT order_id, order_date, status
FROM public.orders
ORDER BY order_date DESC, order_id DESC
LIMIT 5;
```

`public.orders` precizira šemu i tabelu, `ORDER BY` daje ponovljiv redosled, a `LIMIT 5` ograničava prikaz. `SELECT` ne menja redove; ovaj primer je namenjen proveri pristupa i čitanju. Kada završiš u `psql`-u, izađi sa `\q`; to zatvara klijentsku sesiju, ali ne zaustavlja PostgreSQL server.

## 6. Bezbedne granice kursnog okruženja

`brightwater_postgresql_practice` je već popunjena kursna baza. Nemoj ponovo pokretati `schema.sql`, importer ili naredbe koje brišu i kreiraju bazu nad njom. Za ovu lekciju koristi samo `SELECT`; naredba za povezivanje ne čini sesiju automatski read-only, a `psql` nema opciju koja svaku konekciju automatski čini read-only.

Upise, DDL i eksperimente sa ograničenjima radi samo kada kasnija vežba izričito imenuje namensku probnu bazu i objašnjava njenu pripremu. Ne stavljaj lozinke u SQL fajl, komandnu istoriju, izvorni kod ili Git; koristi bezbedan interaktivni prompt ili odobreni mehanizam tajni kada autentifikacija to zahteva.

| Simptom                                        | Šta proveriti bez menjanja baze                                                                                |
| ---------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| `psql: command not found`                      | Proveri da li je terminal WSL/Linux i rezultat `command -v psql`; to samo po sebi ne govori da li server radi. |
| Konekcija je odbijena ili socket nije pronađen | Proveri endpoint `/var/run/postgresql`, port `5433` i da li je kursni server dostupan.                         |
| Baza ne postoji                                | Potvrdi port i tačno ime; neuspešno povezivanje ne kreira bazu.                                                |
| Rola ili autentifikacija nije prihvaćena       | Proveri da li koristiš odobrenu lokalnu konekciju; nemoj menjati autentifikaciju da bi zaobišao grešku.        |
| Povezivanje uspe, ali podaci nisu očekivani    | Pokreni `\conninfo` i SQL proveru iz odeljka 4; zatvori sesiju ako baza ili port nisu očekivani.               |

## 7. Veza sa postojećim PostgreSQL uputstvima

Ova lekcija je praktičan uvod u okruženje za Brightwater. Detaljno objašnjenje servera i klijenta nalazi se u [lekciji 01 oblasti 00](../00_intro/01_what_is_postgresql.md), hijerarhija klastera, baza i šema u [lekciji 02 oblasti 00](../00_intro/02_postgresql_cluster_database_schema_roles.md), a Unix socket, TCP i `psql` opcije u [lekciji 03 oblasti 00](../00_intro/03_connecting_to_postgresql_with_psql.md). Za strukturu postojeće Brightwater baze nastavi na [lekciju 05 oblasti 07](./05_postgresql_brightwater_schema_tour.md).

## 8. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 povezuje Python aplikaciju sa PostgreSQL-om preko `Engine`, PostgreSQL dijalekta i DBAPI drajvera; ti delovi su klijentske komponente, a ne server niti baza. Konekcioni URL određuje endpoint, port, bazu i rolu, pa aplikacija mora koristiti isto ispravno odredište koje smo proverili pomoću `psql`. U [SQLAlchemy Brightwater paketu](../sqlalchemy_postgresql_brightwater/README.md) primer `03_setting_up_a_postgresql_learning_environment.py` čita iste podatke o bazi, roli, portu i verziji preko read-only SQLAlchemy konekcije.
