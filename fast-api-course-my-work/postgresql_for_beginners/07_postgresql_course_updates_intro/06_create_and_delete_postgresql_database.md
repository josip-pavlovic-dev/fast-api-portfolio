# 06 — Kreiranje i uklanjanje izolovane PostgreSQL baze

## Cilj lekcije

U ovoj lekciji upoznajemo kako se u PostgreSQL-u kreira nova baza, kako joj se pristupa, kako se razlikuje od šeme ili tabele i kako se bezbedno uklanja samo kada je zaista privremena. Za praktičan primer koristimo isključivo novu, vremenski označenu probnu bazu; postojeće kursne i aplikacione baze ostaju netaknute.

SQLite izvorna lekcija [Kreiranje i brisanje baze](../../sqlite_for_beginners/07_course_updates_intro/06_create_and_delete_database.md) radi sa memorijskom bazom i lokalnim fajlom. PostgreSQL bazom upravlja serverski klaster, pa se njeno kreiranje i uklanjanje obavlja preko PostgreSQL alata ili administrativnog SQL-a, a ne brisanjem fajla iz projekta.

## 1. Baza nije šema niti tabela

**PostgreSQL klaster** je serverska instanca koja upravlja jednom ili više baza. **Baza** je logička celina unutar tog klastera; ona sadrži šeme, tabele i druge objekte. **Šema** je imenski prostor unutar jedne baze, a **tabela** čuva redove i kolone. Kreiranje baze ne kreira automatski kursne tabele, a uklanjanje baze uklanja sve objekte i podatke koji pripadaju toj bazi.

```mermaid
flowchart TD
    cluster["PostgreSQL klaster<br/>port 5433"] --> db1["brightwater_postgresql_practice"]
    cluster --> db2["chinook_postgresql_practice"]
    cluster --> sandbox["Nova, izolovana probna baza"]
    sandbox --> schema["Šema"]
    schema --> tables["Tabele, pogledi i drugi objekti"]
```

U ovom kursnom klasteru već postoje `brightwater_postgresql_practice`, `chinook_postgresql_practice`, `sql_learning` i baza za administrativnu konekciju `postgres`. Nijedna od njih nije cilj ove vežbe. Posebno nemoj usmeravati `DROP DATABASE` ili `dropdb` na Brightwater, Chinook, `sql_learning` ili bazu aplikacije.

## 2. Šta rade `CREATE DATABASE` i `DROP DATABASE`

`CREATE DATABASE` pravi novu PostgreSQL bazu u klasteru. Potrebna je rola sa atributom `CREATEDB` ili superuser privilegija; novoj bazi se po podrazumevanom ponašanju dodeljuje vlasnik koji ju je kreirao. `CREATE DATABASE` ne kreira poslovnu šemu i ne uvozi podatke.

`DROP DATABASE` uklanja ciljnu bazu i sve njene objekte i podatke. To je destruktivna operacija koja se ne može poništiti sa `ROLLBACK`; vraćanje sadržaja zahtevalo bi odgovarajuću rezervnu kopiju i zaseban restore. Uobičajeno je potrebno da budeš vlasnik baze ili superuser.

`createdb` i `dropdb` su zasebni terminalski programi koji predstavljaju praktične klijentske omotače za kreiranje i uklanjanje baze. Pokreću se u Bash-u, ne kao `psql` meta-komande i ne kao SQLTools upit. Direktne SQL naredbe `CREATE DATABASE` i `DROP DATABASE` postoje, ali ne mogu da se izvršavaju unutar običnog transakcionog bloka; `DROP DATABASE` ne može da ukloni bazu na koju je trenutna konekcija povezana, a aktivne konekcije obično sprečavaju njeno uklanjanje.

**Ne koristi** `dropdb --force` niti `DROP DATABASE ... WITH (FORCE)` kao prečicu: takva opcija može prekinuti druge sesije. Za ovu lekciju biramo novu bazu kojoj ne pristupa niko drugi, zatvaramo svoju konekciju i koristimo interaktivnu potvrdu.

## 3. Proveri klaster, cilj i dozvole

Pre bilo kakve administrativne komande proveri port i bazu. U ovoj oblasti koristi se PostgreSQL 19 klaster na portu `5433`; port `5432` vodi na drugi klaster.

Sa korena repozitorijuma poveži se na postojeću administrativnu bazu `postgres` samo radi pregleda:

```bash
psql -X -h /var/run/postgresql -p 5433 -d postgres
```

U `psql` promptu prikaži baze:

```text
\conninfo
\l
```

`postgres` je ovde baza preko koje se obavlja administrativna konekcija; ona nije cilj za brisanje. Isti spisak možeš pregledati SQL-om:

```sql
SELECT datname,
       pg_get_userbyid(datdba) AS database_owner,
       datistemplate,
       datallowconn
FROM pg_database
ORDER BY datname;
```

Proveri da li aktivna rola sme da kreira baze:

```sql
SELECT current_user AS active_role,
       rolcreatedb,
       rolsuper
FROM pg_roles
WHERE rolname = current_user;
```

Ako su `rolcreatedb` i `rolsuper` obe `false`, ta rola ne može da kreira novu bazu i treba da staneš. U trenutno proveravanoj kursnoj konekciji `rolcreatedb` je `true`, a `rolsuper` `false`; zato je lifecycle ciklus mogao da se proveri bez superuser-a, ali isključivo nad jedinstvenom probnom bazom. Privilegije se mogu promeniti, pa ih proveri ponovo pre svake administrativne vežbe.

## 4. Napravi novo, jedinstveno ime za probnu bazu

Kada imaš odobren sandbox klaster i rolu sa potrebnom dozvolom, otvori novi Bash terminal iz korena repozitorijuma i formiraj ime sa vremenskom oznakom. Zadrži isti terminal otvoren kroz sve korake da bi promenljiva `sandbox_db` ostala dostupna:

```bash
sandbox_db="pg_lesson06_sandbox_$(date +%Y%m%d_%H%M%S_%N)"
printf 'Probna baza: %s\n' "$sandbox_db"
```

Vrednost počinje fiksnim prefiksom, a vremenska oznaka smanjuje verovatnoću sudara sa postojećim imenom. Pre kreiranja proveri da takva baza još ne postoji; upit koristi `psql` promenljivu kao bezbedno SQL literalno ime:

```bash
psql -X -h /var/run/postgresql -p 5433 -d postgres \
  -v ON_ERROR_STOP=1 \
  -v dbname="$sandbox_db" \
  -f - <<'SQL'
SELECT datname
FROM pg_database
WHERE datname = :'dbname';
SQL
```

Očekuje se nula redova. Ako se prikaže ime, **stani** i formiraj drugo ime; nemoj pokušavati da oslobodiš zauzeto ime brisanjem baze. Ako psql prijavi grešku ili ne znaš na koji klaster si povezan, ne nastavljaj.

Tek kada je provera prazna i imaš dozvolu, kreiraj bazu koristeći PostgreSQL 19 klijentski alat:

```bash
/usr/lib/postgresql/19/bin/createdb \
  --maintenance-db=postgres \
  -h /var/run/postgresql \
  -p 5433 \
  --template=template0 \
  "$sandbox_db"
```

`--maintenance-db=postgres` bira bazu preko koje alat uspostavlja administrativnu konekciju, `-h` i `-p` biraju server, a `--template=template0` traži novu bazu zasnovanu na čistom šablonu. Ako `createdb` prijavi da baza već postoji, da nemaš dozvolu ili da server nije dostupan, pročitaj grešku i stani; ne pokreći `dropdb` kao pokušaj oporavka.

## 5. Poveži se sa probnom bazom i dodaj probne objekte

Samo ako je prethodni `createdb` uspeo, poveži se na bazu čije ime je ispisano u promenljivoj:

```bash
psql -X -h /var/run/postgresql -p 5433 -d "$sandbox_db"
```

U `psql` promptu potvrdi da je aktivna baza upravo ta probna baza:

```text
\conninfo
```

```sql
SELECT current_database() AS database_name,
       current_user AS active_role;
```

Tek posle ove provere napravi malu tabelu, unesi probne redove i pročitaj ih. Ove promene ciljaju samo izolovanu probnu bazu:

```sql
CREATE TABLE notes (
    note_id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    note_text text NOT NULL
);

INSERT INTO notes (note_text)
VALUES ('Prva probna beleška'),
       ('Druga probna beleška');

SELECT note_id, note_text
FROM notes
ORDER BY note_id;
```

U ovom primeru `CREATE DATABASE` je napravio kontejner baze, a `CREATE TABLE` je napravio tabelu unutar nje. `INSERT` je uneo dva reda, a `SELECT` ih je samo pročitao. Ovi primeri se ne izvršavaju nad `brightwater_postgresql_practice`, `chinook_postgresql_practice`, `sql_learning` ili aplikacionom bazom.

Pre uklanjanja probne baze izađi iz njene `psql` sesije:

```text
\q
```

`DROP DATABASE` ne može ukloniti bazu koju koristi aktivna konekcija; zato se iz ciljne baze prvo izlazi, a zatim se iz Bash-a povezuje kroz `postgres`.

## 6. Ukloni samo bazu koju si upravo napravio

Pre brisanja ponovo proveri da `sandbox_db` sadrži tačno ime koje si malopre ispisao i da si ga kreirao u ovoj vežbi. Zatim traži interaktivnu potvrdu:

```bash
printf 'Proveri pažljivo: ciljna baza za uklanjanje je %s\n' "$sandbox_db"

/usr/lib/postgresql/19/bin/dropdb \
  --interactive \
  --maintenance-db=postgres \
  -h /var/run/postgresql \
  -p 5433 \
  "$sandbox_db"
```

Na promptu potvrdi samo ako je prikazano ime tačno ime tvoje privremene baze. Nemoj potvrditi ako se ime razlikuje, ako nisi siguran ko je vlasnik ili ako si promenio terminal i ne možeš pouzdano da utvrdiš cilj. Ne dodaj `--force` i nemoj koristiti `--if-exists`, jer želimo da se greška zbog pogrešnog imena jasno prikaže.

`dropdb` može odbiti brisanje ako postoje aktivne konekcije. U tom slučaju stani; zatvori samo svoje sesije koje pouzdano prepoznaješ ili zatraži pomoć. Ne pokušavaj da prekineš tuđe sesije i ne briši bazu sa istim imenom na drugom portu.

Posle uspešnog uklanjanja proveri da se ime više ne pojavljuje u katalogu klastera. `psql -f -` čita SQL sa standardnog ulaza, a `:'dbname'` bezbedno predstavlja vrednost promenljive:

```bash
psql -X -h /var/run/postgresql -p 5433 -d postgres \
  -v ON_ERROR_STOP=1 \
  -v dbname="$sandbox_db" \
  -f - <<'SQL'
SELECT datname
FROM pg_database
WHERE datname = :'dbname';
SQL
```

Posle brisanja upit treba da vrati nula redova. Ako se ime i dalje pojavljuje ili se desila greška, sačuvaj poruku i proveri stanje; nemoj ponavljati komandu nad drugim imenom.

## 7. Brisanje baze, tabele i redova nisu isto

| Operacija                                           | Šta uklanja                        | Opseg                                               |
| --------------------------------------------------- | ---------------------------------- | --------------------------------------------------- |
| `DELETE FROM notes;`                                | Redove u tabeli                    | Ciljana tabela; bez `WHERE` uslova svi njeni redovi |
| `DROP TABLE notes;`                                 | Tabelu i njene redove              | Ciljana tabela u aktivnoj bazi                      |
| `DROP DATABASE naziv_baze;` ili `dropdb naziv_baze` | Bazu i sve njene objekte i podatke | Cela ciljana baza u izabranom klasteru              |

`DROP DATABASE` nije „pražnjenje“ baze i nije zamena za `DELETE`. Ne može se poništiti običnim `ROLLBACK`, a PostgreSQL-ove fizičke datoteke baze ne treba ručno tražiti ni brisati iz direktorijuma servera.

Kod SQLite-a je uobičajen model rada vezan za otvaranje lokalnog fajla ili memorijske baze; PostgreSQL baza je objekat kojim upravlja serverski klaster. Zato se PostgreSQL baza ne uklanja brisanjem fajla u repozitorijumu. Pomoćne datoteke i journal/WAL detalji SQLite-a pripadaju SQLite ponašanju, dok se ovde koristi PostgreSQL serverov `DROP DATABASE` ili `dropdb`.

## 8. Najčešće greške i bezbedni postupci

| Simptom                                     | Tumačenje i postupak                                                                                                                  |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| `permission denied to create database`      | Rola nema atribut `CREATEDB` niti superuser pravo; stani i koristi samo ovlašćeni sandbox.                                            |
| `database ... already exists`               | Ime je zauzeto; nemoj brisati postojeću bazu da bi ga oslobodio, već izaberi drugo jedinstveno ime.                                   |
| `cannot drop the currently open database`   | Povezan si na cilj; izađi iz njega i koristi maintenance bazu kao `postgres`.                                                         |
| `database is being accessed by other users` | Postoje aktivne sesije; ne koristi `--force`, već utvrdi da li su to tvoje sesije i zatraži pomoć ako nisu.                           |
| Povezivanje uspe, ali sadržaj nije očekivan | Proveri `\conninfo`, `current_database()` i port; isto ime baze može postojati u različitim klasterima.                               |
| `createdb` uspe, ali naredni korak ne       | Ne pokušavaj ponovo sa istim neproverenim imenom; proveri tačnu bazu preko `postgres` i odluči o cleanup-u samo za sopstveni sandbox. |

PostgreSQL prihvata `DROP DATABASE` samo van transakcije i ne dopušta da ga izvršiš nad bazom na koju si trenutno povezan. `DROP DATABASE ... WITH (FORCE)` može prekinuti druge konekcije na verzijama koje ga podržavaju; ova lekcija ga namerno ne koristi. Interaktivna potvrda nije zamena za proveru cilja.

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy `Engine` se povezuje sa već postojećom PostgreSQL bazom; `Base.metadata.create_all(engine)` može kreirati tabele opisane metapodacima, ali ne kreira novu PostgreSQL bazu. Slično tome, `Base.metadata.drop_all(engine)` uklanja mapirane tabele, a ne celu bazu. Kreiranje i uklanjanje baze su administrativne operacije koje se obavljaju preko PostgreSQL alata ili kontrolisanog administrativnog SQL-a, a ne kao uobičajeni ORM upis.

ORM aplikacija ne bi trebalo da uklanja bazu tokom normalnog rada. Za tabele i promene šeme koriste se migracije; za rezervne kopije i restore zasebni PostgreSQL alati i procedure. [SQLAlchemy primer za ovu lekciju](../sqlalchemy_postgresql_brightwater/playground/07_course_updates_intro/06_create_and_delete_postgresql_database.py) radi samo read-only proveru konekcije i privilegija; ne izvršava `CREATE DATABASE` ni `DROP DATABASE`.

## 10. Vežbe za samostalnu proveru

1. U `psql`-u povezanom na `postgres` uporedi `\l` sa read-only upitom nad `pg_database`. Objasni zašto katalog prikazuje više baza istog klastera.
2. Pokreni upit za `rolcreatedb` i `rolsuper`. Ako obe vrednosti nisu dovoljne za kreiranje baze, stani; nemoj pokušavati da dodeliš sebi veća prava.
3. Objasni razliku između kreiranja baze, kreiranja šeme i kreiranja tabele.
4. U ovlašćenom izolovanom klasteru prođi kroz create/connect/create table/insert/select/disconnect/drop korake iz lekcije; koristi samo ime koje si ti upravo napravio.
5. Ako korak za brisanje prijavi aktivnu konekciju, objasni zašto ne treba dodati `--force`.
6. Objasni zašto se PostgreSQL baza ne briše uklanjanjem fajla iz foldera kursa i zašto `DROP TABLE` nije isto što i `DROP DATABASE`.

## Izvori za dalje čitanje

- [PostgreSQL 19 — `CREATE DATABASE`](https://www.postgresql.org/docs/19/sql-createdatabase.html)
- [PostgreSQL 19 — `DROP DATABASE`](https://www.postgresql.org/docs/19/sql-dropdatabase.html)
- [PostgreSQL 19 — `createdb`](https://www.postgresql.org/docs/19/app-createdb.html)
- [PostgreSQL 19 — `dropdb`](https://www.postgresql.org/docs/19/app-dropdb.html)
- [PostgreSQL Brightwater baza i pravila za postojeće podatke](../brightwater/README.md)
- [SQLite izvorna lekcija o kreiranju i brisanju baze](../../sqlite_for_beginners/07_course_updates_intro/06_create_and_delete_database.md)
