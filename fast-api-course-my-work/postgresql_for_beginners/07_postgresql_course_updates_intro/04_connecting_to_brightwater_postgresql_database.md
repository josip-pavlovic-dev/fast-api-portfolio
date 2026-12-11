# 04. Povezivanje sa Brightwater PostgreSQL bazom

## Cilj lekcije

U ovoj lekciji povezaćemo `psql` sa već pripremljenom bazom `brightwater_postgresql_practice`. Naučićeš da izričito izabereš kursni PostgreSQL klaster i Brightwater bazu, a zatim da potvrdiš gde si povezan pre nego što nastaviš sa radom. Opšti način povezivanja sa PostgreSQL-om obrađen je u [oblasti 00](../00_intro/03_connecting_to_postgresql_with_psql.md); ovde ga primenjujemo na novu bazu.

SQLite izvorna lekcija [Otvaranje Brightwater baze](../../sqlite_for_beginners/07_course_updates_intro/04_open_the_brightwater_database.md) otvara datoteku pomoću SQLite CLI-ja. PostgreSQL ne otvara `.db` datoteku: `psql` se povezuje sa serverom, a opcijom `-d` bira postojeću bazu unutar tog klastera.

## 1. Izaberi pravi klaster i bazu

U ovom okruženju PostgreSQL 19 kursni klaster sluša na portu `5433`; port `5432` vodi ka odvojenoj PostgreSQL 16 instanci. Brightwater baza je već pripremljena pod imenom `brightwater_postgresql_practice`, pa se povezujemo direktno na nju iz Bash terminala, počevši od korena repozitorijuma:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

| Deo komande                          | Značenje u ovom primeru                                                                                    |
| ------------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| `psql`                               | Pokreće PostgreSQL klijentski program.                                                                     |
| `-X`                                 | Sprečava učitavanje ličnog `~/.psqlrc` fajla, pa početno ponašanje nije promenjeno lokalnim podešavanjima. |
| `-h /var/run/postgresql`             | Koristi lokalni Unix socket direktorijum; ovo nije naziv baze niti TCP host.                               |
| `-p 5433`                            | Bira kursni PostgreSQL 19 klaster.                                                                         |
| `-d brightwater_postgresql_practice` | Bira postojeću Brightwater bazu u izabranom klasteru.                                                      |

Ove opcije rešavaju dva različita izbora: `-h` i `-p` određuju PostgreSQL serversku instancu, dok `-d` određuje bazu u toj instanci. Ako promeniš port, možeš se povezati na drugi klaster sa drugačijim bazama i rolama čak i kada ime baze izgleda isto.

```mermaid
flowchart LR
    bash["Bash terminal"] --> psql["psql -h ... -p 5433 -d brightwater_postgresql_practice"]
    psql --> socket["Unix socket: /var/run/postgresql"]
    socket --> cluster["PostgreSQL 19 klaster: port 5433"]
    cluster --> database["brightwater_postgresql_practice"]
    database --> verify["Provera konekcije u psql-u i SQL-u"]
```

Ako si već u `psql` sesiji na istom klasteru, `\connect brightwater_postgresql_practice` može promeniti aktivnu bazu te sesije. Za prvu vezu u ovoj lekciji koristimo eksplicitnu Bash komandu iznad, kako bi izabrani port i baza bili vidljivi pre povezivanja. Razlika između `\connect` i SQLite `ATTACH` objašnjena je u [lekciji 04 oblasti 00](../00_intro/04_postgresql_switching_databases_vs_sqlite_attach.md).

## 2. Potvrdi aktivnu vezu

Uspostavljena konekcija sama po sebi nije dovoljna potvrda da radiš nad očekivanom bazom. Dok si u `psql` promptu, pokreni CLI proveru iz [07_brightwater_connection_check.txt](../playground/cli/07_brightwater_connection_check.txt), a zatim SQL proveru iz [04_connecting_to_brightwater_database.sql](../sql/07_postgresql_course_updates_intro/04_connecting_to_brightwater_database.sql). Prva prikazuje detalje endpoint-a kroz `\conninfo`; druga vraća ime aktivne baze i port koji server prijavljuje.

Očekivane vrednosti su `brightwater_postgresql_practice` i `5433`. Vrednost role zavisi od lokalnog načina autentifikacije, pa je proveri, ali nemoj pretpostaviti određeno ime. `\conninfo` je `psql` meta-komanda koju obrađuje klijent; `current_database()` i `current_setting('port')` su SQL izrazi koje obrađuje PostgreSQL server.

Kada završiš pregled, `\q` zatvara `psql` klijentsku sesiju. Ne zaustavlja PostgreSQL server, ne briše bazu i ne menja podatke.

## 3. PostgreSQL konekcija nije SQLite read-only otvaranje

SQLite CLI podržava `-readonly` pri otvaranju datoteke. `psql` nema direktnu istoimenu opciju koja svaku konekciju automatski čini read-only; sama komanda za povezivanje ne garantuje da rola nema pravo izmene. Zato ova lekcija koristi samo proveru konekcije, a povezani SQL fajl sadrži samo `SELECT`. Nemoj pokretati `INSERT`, `UPDATE`, `DELETE`, DDL ili importer nad Brightwater bazom.

Ova baza je već pripremljena. Nemoj ponovo izvršavati `schema.sql`, `import_data.py` ili komandu za brisanje baze nad `brightwater_postgresql_practice`. Ako kasnija vežba zahteva promenu baze ili šeme, koristi isključivo posebnu probnu bazu koju ta lekcija izričito navede; Brightwater i Chinook ostaju sačuvane radne/reference baze.

## 4. Ako povezivanje ne uspe

| Poruka ili simptom                                          | Bezbedna sledeća provera                                                                                                                                                       |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `connection refused` ili socket nije pronađen               | Proveri host `/var/run/postgresql`, port `5433` i dostupnost kursnog servera; nemoj naslepo menjati port na `5432`.                                                            |
| `database "brightwater_postgresql_practice" does not exist` | Proveri port i tačan naziv baze. PostgreSQL ne kreira bazu samo zato što si pokušao da se povežeš. Nemoj pokretati `createdb` ili importer kao pokušaj oporavka.               |
| Autentifikacija ili rola nije prihvaćena                    | Proveri da li koristiš predviđenu lokalnu konekciju i rolu. Ne stavljaj lozinku u komandnu liniju ili kursni fajl i ne menjaj serversku autentifikaciju da bi zaobišao grešku. |
| Povezivanje uspe, ali vidiš neočekivan endpoint ili bazu    | Proveri izlaz `\conninfo` i SQL proveru iz vežbe; zatvori sesiju ako port ili baza nisu očekivani.                                                                             |

Kada se veza uspostavi, sledeća lekcija je pregled Brightwater tabela i kolona pomoću PostgreSQL alata. U ovoj lekciji ne izvršavamo šemu, uvoz podataka, pregled celog modela ili izmene podataka.

## 5. Veza sa SQLAlchemy 2.0

SQLite primer [04_open_the_brightwater_database.py](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/07_course_updates_intro/04_open_the_brightwater_database.py) koristi `SessionLocal` i Brightwater ORM modele, pa se povezuje na SQLite engine iz paketa `sqlalchemy_brightwater`; nije konfiguracija PostgreSQL konekcije. U SQLAlchemy-ju URL, dijalekat, driver, privilegije i izabrana baza određuju odredište, pa promena samo imena baze u Python kodu ne pretvara SQLite engine u PostgreSQL engine.

Upareni [PostgreSQL SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/07_course_updates_intro/04_connecting_to_brightwater_postgresql_database.py) koristi PostgreSQL `SessionLocal` i zasebne ORM modele, pa ne nasleđuje SQLite engine ni njegovu konfiguraciju. Uporedi potvrdu endpoint-a preko `psql` sa čitanjem prodavnica i roditeljske kategorije preko PostgreSQL ORM-a.
