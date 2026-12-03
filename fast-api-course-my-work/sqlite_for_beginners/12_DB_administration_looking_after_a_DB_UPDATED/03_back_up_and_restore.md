# 03 - Backup i restore baze

## Cilj lekcije

---

Svaki DBA mora da zna odgovor na jedno pitanje:

```text
Ako je baza obrisana, oštećena ili pogrešno promenjena,
koliko podataka možemo izgubiti i koliko brzo možemo vratiti rad?
```

U ovoj lekciji učiš:

- razliku između backup-a i restore-a;
- pojmove RPO i RTO;
- kako `.backup` pravi konzistentnu binarnu kopiju;
- kako `VACUUM INTO` pravi kompaktni binary snapshot;
- kako `.dump` pravi tekstualni SQL script;
- zašto ručno kopiranje otvorene baze nije pouzdano;
- kako `.restore` vraća binary backup;
- kako `.read` vraća dump;
- kako proveriti `PRAGMA integrity_check`;
- kako proveriti broj kupaca i porudžbina posle restore-a;
- kako se isti zadatak radi u SQLAlchemy 2.0;
- razliku prema PostgreSQL backup alatima;
- koliko backup-ova čuvati i kada testirati restore.

Prethodna lekcija: [02 - Automatizacija reporta i čuvanje SQL skripti](./02_automate_a_report_run_saved_sql_scripts.md).

Sledeća lekcija: [04 - Health checks i popravka baze](./04_health_checks_and_repair.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/38_backup_restore_terminal.sql).

---

## 1. Šta je backup

---

Backup je sačuvana kopija stanja baze.

Backup mora da bude:

- konzistentan;
- čitljiv;
- proverljiv;
- na drugom mestu od live baze;
- dovoljno star koliko RPO zahteva;
- dovoljno brz da zadovolji RTO.

Backup nije iste gleda:

- CSV izvoz;
- JSON izvoz;
- export jedne tabele;
- kopija radnog fajla;
- weekly report;
- `git` commit.

CSV i JSON mogu da izvezu deo sadržaja.

Backup treba da sačuva celu bazu:

```text
tabele
indeksi
triggere
view-e
podaci
metapodaci šeme
virtualne tabele, kada ih podržava SQLite build
```

Backup nije samo provera da fajl postoji.

Mora da se može otvoriti i izvršiti nad njim:

```sql
PRAGMA integrity_check;
SELECT COUNT(*) FROM orders;
```

---

## 2. RPO i RTO

---

RPO znači Recovery Point Objective.

Odgovara na pitanje:

```text
Koliko najviše podataka smemo da izgubimo?
```

Primeri:

```text
RPO 24 sata -> dnevni backup može biti dovoljno
RPO 1 sat   -> backup mora biti češći ili se koristi druga arhitektura
RPO 0       -> nema dopuštenog gubitka, treba transaction/replication rešenje
```

RTO znači Recovery Time Objective.

Odgovara na pitanje:

```text
Koliko brzo moramo da vratimo rad?
```

Primeri:

```text
RTO 1 sat  -> restore mora biti brz i unapred proban
RTO 1 dan  -> duži postupak može biti dozvoljen
RTO 15 min -> treba gotov procеs i redundantan server
```

RPO i RTO utiču na plan:

- koliko često da se pravi backup;
- gde se čuva;
- koliko backup-ova zadržati;
- kako se testira restore;
- ko može da pokrene restore;
- koji redosled koraka postoji posle incidenta.

SQLite je jednostavna embedded baza, ali backup plan i dalje mora da postoji.

---

## 3. Tri načina kursne lekcije

---

Lekcija pokazuje tri načina pravljenja kopije:

| Način         | Tip                    | Prednost                                 | Kada koristiti               |
| ------------- | ---------------------- | ---------------------------------------- | ---------------------------- |
| `.backup`     | SQLite CLI dot-komanda | konzistentna binary kopija dok baza radi | najčešći jednostavan backup  |
| `VACUUM INTO` | SQL naredba            | binary snapshot sa kompaktanjem          | dated backup i schedule      |
| `.dump`       | SQLite CLI dot-komanda | čitljiv SQL text                         | prenos, poređenje i fallback |

Sve tri metode moraju da rade nad odvojenom odredišnom lokacijom.

Ne prepisuj referentnu bazu.

Ne pokreći restore nad otvorenom Brightwater radnom kopijom kojoj se radi u isto vreme.

Za ovu lekciju koristi:

```text
brightwater_practice.db -> izvor
backups/12_03/          -> odredišna lokacija
restore*.db             -> nove testne baze
```

---

## 4. `.backup` metoda

---

Otvorite Brightwater read-only:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Prvo kreirajte odredišni folder:

```bash
mkdir -p \
  fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03
```

Zatim:

```sql
.bail on
.backup fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_backup_2026_12_03.db
```

`.backup` koristi SQLite backup API i pravi konzistentnu kopiju.

Može se pokrenuti dok druge konekcije rade, ako je SQLite connection stabilan.

Ne koristi ručno kopiranje stranica.

Backup API poznaje logiku journal/WAL fajlova i čita dosledno stanje baze.

### 4.1 Kada koristiti `.backup`

---

`.backup` je dobar kada treba:

- sigurnu binary kopiju;
- brz dnevni backup;
- kopiju sa relativno istom strukturom stranica;
- pristup kroz SQLite CLI.

Nije isto što i `VACUUM INTO`.

`VACUUM INTO` može da napravi manje i kompaktno stanje.

`.backup` ne pretvara bazu u SQL text.

---

## 5. `VACUUM INTO` metoda

---

`VACUUM INTO` je SQL izjava, ne dot-komanda:

```sql
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_vacuum_2026_12_03.db';
```

Komanda je završena tačka-zarezom jer je SQL.

`VACUUM INTO` pravi novu, kompaktno organizovana bazu.

Sadrži isti logičan sadržaj kao izvor:

- iste redove;
- istu šemu;
- iste indekse;
- iste trigerske i view podatke koje baza podržava.

Može biti manja od originalne baze jer odbacuje nemapirane/freespace stranice.

### 5.1 Prvo kreiranje odredišne baze

---

Ciljni fajl ne sme već postojati.

Ako postoji:

```text
output file already exists
```

To je očekivan sigurnosni mehanizam.

Ne prepisuj postojeći backup bez svrsishodne odluke.

Za nov datum ili timestamp koristi novi naziv.

Primer:

```sql
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_vacuum_2026_12_03_182500.db';
```

Datum u nazivu olakšava pretragu i rotaciju.

### 5.2 Live baza i readonly

---

Teorijski kurs primer može koristiti read-only izvor:

```sql
VACUUM INTO '/tmp/brightwater_vacuum.db';
```

U praksi smo verifikovali da read-only Brightwater izvor može da kreira binary snapshot u odredišnom fajlu.

Izvor ne menja strukturu ni podatke.

`VACUUM INTO` zapisuje novu odredišnu bazu.

### 5.3 `VACUUM INTO` nije isti kao čist `VACUUM`

---

Obični:

```sql
VACUUM;
```

kompaktuje trenutnu otvorenu bazu.

`VACUUM INTO 'nova.db';`

stvara novu kopiju i ne menja trenutnu.

Za backup se uvek koristi drugo ime fajla.

---

## 6. `.dump` metoda

---

`.dump` pravi tekstualni SQL script.

Svi ili odabrani objekti mogu da se ispišu:

```sql
.output fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_dump_2026_12_03.sql
.dump
.output
```

Ako želiš samo jednu tabelu:

```sql
.dump stores
```

Na primer:

```sql
.output fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/stores_dump.sql
.dump stores
.output
```

Dump se može čitati u editoru.

Sadrži `CREATE TABLE`, `CREATE INDEX`, `INSERT` i ostala SQL stanja.

Nije jednako:

```text
kopija tekuće binarne stranice
```

je:

```text
SQL script koji ponovo gradi logički sadržaj
```

### 6.1 Prednost dump-a

---

Text dump je zgodan kada treba:

- pregledati promene u fajlu;
- preneti sadržaj u drugu konekciju;
- koristiti drugi SQLite sistem;
- čuvati čitljivu istoriju;
- napraviti sigurnosni ili migration fallback.

Dump nije automatski najbolji veliki backup:

- može biti veći;
- vraća sadržaj sporije;
- može izgubiti internu fizičku strukturu;
- zahteva `.read` i novu bazu.

Dump je koristan u read-only okolini i nije nužan binary snapshot.

---

## 7. Rukovanje live database fajlom

---

Ovo je najvažniji sigurnosni deo lekcije.

Ne kopiraj:

```text
brightwater.db
```

ručno u File Exploreru ili sa `cp` dok drugi proces piše u bazu.

SQLite može koristiti WAL mode:

```text
brightwater.db
brightwater.db-wal
brightwater.db-shm
```

Trenutne izmene mogu ostati u `-wal` fajlu.

Copy samo `brightwater.db` može napraviti staru ili nekonzistentnu kopiju.

Isti problem može se pojaviti u rollback journal načinu:

```text
brightwater.db
brightwater.db-journal
```

Ako program piše u bazu u trenutku kopiranja:

- glavni fajl može biti u neobuhvaćenom stanju;
- WAL fajl može zadržati promene koje nisu u glavni fajl;
- kopija može biti nepouzdana ili oštećena.

Pouzdana alternativa je:

```text
SQLite backup API (.backup)
VACUUM INTO
SQLite .dump
```

Sve ove metode rade kroz SQLite engine i dobijaju konsistentan rezultat.

Nikad ne mešaj binarne i text dump fajlove kao isti tip.

---

## 8. Restore sa `.restore`

---

Binary backup se vraća u novu testnu bazu.

Otvorite nov fajl:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_backup.db
```

Zatim u toj novoj bazi:

```sql
.bail on
.restore fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_backup_2026_12_03.db

PRAGMA integrity_check;

SELECT COUNT(*) AS customers
FROM customers;

SELECT COUNT(*) AS orders
FROM orders;
```

Očekivani rezultat:

```text
integrity_check -> ok
customers       -> 500
orders          -> 3413
```

`.restore` se mora koristiti nad otvorenom writable bazom.

On ne sme da se pokuša kao restore preko live aplikacione baze.

Ako restore fajl već postoji i ima druge podatke:

- `.restore` može zameniti njegov sadržaj;
- zato koristi novu testnu bazu;
- ne koristi postojeću radnu kopiju kao slučajni restore target.

Ne restauruj binary backup preko Brightwater radne kopije dok je aplikacija ili drugi korisnik u njoj.

Ne restauruj pre nego što:

- proveriš izvorni fajl;
- zatvoriš konekcije;
- testiraš restore u odvojenom fajlu;
- proveriš broj redova i integritet.

---

## 9. Restore sa dump-a

---

Nakon `.dump`, napravi drugu novu praznu bazu:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_dump.db
```

Zatim:

```sql
.bail on
.read fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_dump_2026_12_03.sql

PRAGMA integrity_check;

SELECT COUNT(*) AS customers
FROM customers;

SELECT COUNT(*) AS orders
FROM orders;
```

Ako dump pravi sve šeme i podatke:

```text
integrity_check -> ok
customers       -> 500
orders          -> 3413
```

Dump restore se izvodi kao sekvenca `CREATE TABLE`, `CREATE INDEX`, `INSERT`.

Nije isto kao `.restore`.

Dump može imati:

- naveden redosled CREATE;
- dependency redosled;
- trigger-e i view-e;
- binary-nebitne ili poredak-redne razlike.

Bitno je da se `.bail on` koristi jer jedna pogrešna SQL linija ne sme da omete ostatak procesa bez znanja.

---

## 10. Šta se može proveriti posle restore-a

---

Najmanje tri nivoa se treba proveriti:

### 10.1 Dostupnost

---

```sql
PRAGMA integrity_check;
```

Očekivani rezultat je `ok`.

To znači da SQLite scanner pronalazi strukturalnu konzistentnost.

Ne garantuje da su business podaci tačni.

Na primer 3413 porudžbina može biti tehnički validno, ali jedna pogrešna kategorija može ostati business greška.

### 10.2 Obim

---

```sql
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM orders;
```

U Brightwater uzorku:

```text
customers -> 500
orders    -> 3413
```

Broj se upoređuje sa live bazom.

Ako se restore vrši iz starijeg backup-a, razlika može biti očekivana.

Ali razlika mora biti poznata i dokumentovana.

### 10.3 Semantička provera

---

Primeri:

```sql
SELECT COUNT(*) FROM products;
SELECT COUNT(*) FROM stores;

SELECT MAX(order_date) FROM orders;

PRAGMA foreign_key_check;
```

Za Brightwater:

```text
products  -> 60
stores    -> 6
MAX date  -> 2026-10-31
```

Foreign key check treba da vrati nula redova u validnoj bazi.

Ako ne, restore nije semantički potvrđen.

### 10.4 Test aplikacije

---

Ako aplikacija radi nad bazom:

- pokreni najvažniji read-only upit;
- proveri login ili lookup;
- proveri jedan upis u probnoj kopiji;
- proveri report;
- proveri migracioni nivo.

Restore se ne završava kada se fajl otvori.

Završava kada aplikacija može da radi i očekivani podaci su na mestu.

---

## 11. SQLAlchemy 2.0 pristup

---

SQLAlchemy 2.0 ne zamenjuje SQLite backup API.

SQLAlchemy može da čita live podatke i da koristi sqlite3 DB-API funkcije za backup/restore.

Primer read-only engine-a:

```python
from sqlalchemy import create_engine, text

source_engine = create_engine(
    "sqlite+pysqlite:///.../brightwater_practice.db",
)
```

Za stvarni read-only URL koristi `URL.create` sa `mode=ro` ili `SessionLocal` iz projekta.

Za live provere:

```python
with source_engine.connect() as connection:
    integrity = connection.execute(
        text("PRAGMA integrity_check")
    ).scalar_one()

    customers = connection.execute(
        text("SELECT COUNT(*) FROM customers")
    ).scalar_one()

    orders = connection.execute(
        text("SELECT COUNT(*) FROM orders")
    ).scalar_one()
```

Za SQLite binary backup koristi standardnu Python DB-API konekciju:

```python
import sqlite3

source = sqlite3.connect(
    "file:.../brightwater_practice.db?mode=ro",
    uri=True,
)
destination = sqlite3.connect(".../backup.db")

source.backup(destination)

destination.close()
source.close()
```

`sqlite3.Connection.backup()` koristi SQLite backup API.

To je isti opšti mehanizam kao `.backup`.

Za restore iz backup-a:

```python
backup = sqlite3.connect(
    "file:.../backup.db?mode=ro",
    uri=True,
)
restore = sqlite3.connect(".../restore.db")

backup.backup(restore)

restore.close()
backup.close()
```

Nakon toga:

```python
restore_connection = sqlite3.connect(".../restore.db")
integrity = restore_connection.execute(
    "PRAGMA integrity_check"
).fetchone()[0]
```

Za `VACUUM INTO` preko SQLAlchemy:

```python
connection.exec_driver_sql(
    "VACUUM INTO '.../brightwater_vacuum.db'"
)
```

U ovoj lekciji Python skripta koristi siguran static/dynamic file name i ne prepisuje postоjeći backup.

Za dump:

```python
dump_lines = "\n".join(source_connection.iterdump())

restore = sqlite3.connect(".../restore_dump.db")
restore.executescript(dump_lines)
```

SQLAlchemy ne koristi `Base.metadata.create_all()` za backup ili restore.

`create_all()` nije postupak vraćanja postojeće baze.

Ne treba ga pozvati posle restore-a da se baza uskladi.

Kompletna skripta je:

- [SQLAlchemy backup/restore primer 12/03](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.py)

---

## 12. Razlike prema PostgreSQL-u

---

Osnovni cilj je isti:

- napraviti konzistentnu kopiju;
- vratiti je u testnu bazu;
- proveriti integritet;
- zadržati restore plan;
- testirati ga.

Glavne razlike:

| Pojam                 | SQLite                                      | PostgreSQL                                    |
| --------------------- | ------------------------------------------- | --------------------------------------------- |
| Binary backup         | `.backup`, SQLite backup API, `VACUUM INTO` | physical base backup/PITR                     |
| Logical backup        | `.dump`                                     | `pg_dump`, `pg_dumpall`                       |
| Restore logical       | `.read dump.sql`                            | `psql -f dump.sql` ili `pg_restore`           |
| Copy live server      | SQLite engine snapshot                      | `pg_basebackup`, replication, WAL archiving   |
| Point-in-time restore | nije ugrađen opći PostgreSQL nivo kursa     | PostgreSQL PITR sa WAL arhivom                |
| Integrity check       | `PRAGMA integrity_check`                    | database tools, SQL checkovi i replica verify |
| Online copy           | `.backup` i backup API                      | PostgreSQL backup proces i WAL                |

PostgreSQL ima server proces, WAL arhivu, replications slots i point-in-time recovery.

SQLite nema isti server model i ne treba porediti performanse samo po veličini.

PostgreSQL `pg_dump` je logical dump.

PostgreSQL `pg_basebackup` je physical backup-like procesa.

SQLite `.dump` je logical text.

SQLite `.backup` i backup API su engine-level binary snapshot.

U oba sistema restore mora da se testira.

Ne oslanja se samo na „backup je kreiran“ status.

---

## 13. Backup plan za malu organizaciju

---

Jednostavan plan:

```text
1. napravi dated copy svakog dana;
2. zadrži poslednjih 7 dnevnih kopija;
3. zadrži poslednjih 4 nedeljna backup-a;
4. čuvaj najmanje jedan backup na drugom drive-u ili cloudu;
5. testiraj restore jednom mesečno;
6. čuvaj RPO i RTO odluke;
7. zabeleži ko može da pokrene restore;
8. ne prepisuj istu dated backup putanju.
```

Backup plan može da koristi `VACUUM INTO`.

Primer:

```sql
VACUUM INTO 'backups/brightwater_2026_12_03.db';
```

Windows Task Scheduler može da pokrene skriptu svakog dana.

Linux/macOS cron može da pokrene isti job u 02:00.

Scheduled backup mora da:

- koristi apsolutnu putanju;
- pravi backup folder ako ne postoji;
- koristi vremenski stem;
- proveri da SQLite završi sa 0;
- proveri da backup fajl nije prazan;
- pokrene integrity check;
- rotira stare kopije;
- šalje log greške.

Ako backup folder ne postoji, scheduled skripta ga mora eksplicitno kreirati pre baze.

Ako backup fajl postoji, `VACUUM INTO` ga neće prepisati.

---

## 14. Restore plan

---

Kada dođe incident:

```text
1. zaustavi aplikaciju i druge pisanje veze;
2. ne prepisuj live bazu pre kopiranja incident state-a;
3. izaberi najnoviji poznati validan backup;
4. restoreuj u novu bazu;
5. pokreni integrity_check;
6. pokreni foreign_key_check;
7. uporedi kritične brojanja;
8. pokreni test upita i aplikacioni smoke test;
9. potvrdi RPO gubitka;
10. prebaci aplikaciju na restaurisanu bazu;
11. nakon stabilnosti napravi novi referentni backup.
```

Restore nije isti kao rollback.

Rollback vraća nedovršenu transakciju u istoj session.

Restore vraća ranije sačuvano stanje cele baze.

Ako je baza bila samo pogrešno promenjena tokom jedne transakcije, restore možda ne treba.

Pravilna posttransakciona strategija može biti rollback ili recovery iz dump-a.

Ako je poslednja transakcija potvrđena pogrešno, backup restore može biti jedini bezbedan put.

---

## 15. Rubni slučajevi

---

### 15.1 Backup fajl već postoji

---

`.backup` može da koristi postojeći odredišni fajl.

`VACUUM INTO` i `.dump` `.once/output` mogu imati drugu politiku.

Zato se uvek koristi:

- datum;
- timestamp;
- jedinstven broj;
- ili provereni replace procedure.

Ne prepisuj stari backup slučajno.

### 15.2 WAL fajl

---

Ne kopiraj glavni fajl dok baza ima živ `-wal`.

Osim backup API-ja, drugi siguran način je da sve writers završe ili da se koristi baza koja je zatvorena.

`VACUUM INTO` i `.backup` rade konsistentan snapshot bez ručnog kopiranja.

### 15.3 Oštećen izvor

---

Ako je izvorna baza oštećena:

- `.backup` može da pruži nepotpun rezultat;
- `.dump` može da pauzira na korumpiranom redom;
- `PRAGMA integrity_check` mora da se pokrene.

Najstariji poznati validan backup može biti jedina pouzdana tačka.

Ne prepisuj ga sa dump pokušajem pre nego što ga sačuvaš.

### 15.4 Restore fajl ima druge podatke

---

Kreiraj novi fajl sa jedinstvenim nazivom.

Proveri da su tabele u novom fajlu.

Ne otvaraj staru radnu bazu kao restore target.

### 15.5 Backup je kreiran, ali nikada nije restore-ovan

---

Očekivani RTO nije merljiv.

Test restore treba da uključuje:

- `integrity_check`;
- kritična tabela count;
- foreign keys;
- aplikacioni smoke test;
- vreme.

### 15.6 Dump fajl je čitljiv, ali restore pada

---

Dump sadrži SQL.

Greška u jednom INSERT ili trigeru može zaustaviti restore.

`.bail on` u CLI i raniji validation u dump-u mogu sprečiti delimičan nastala state.

Best practice je restore u potpuno novu bazu i testiranje cele sekvence.

---

## 16. Vežbe

---

### Vežba 1: Kreiraj `.backup`

---

Otvorite Brightwater radnu kopiju read-only.

Pokrenite:

```sql
.backup fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_backup_2026_12_03.db
```

Proverite da li fajl postoji i da nije `/tmp`.

Ne menjajte source bazu.

### Vežba 2: Kreiraj `VACUUM INTO`

---

Prvo obrišite samo dated backup ako već postoji i želite da ga ponovo kreirate.

Zatim:

```sql
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_vacuum_2026_12_03.db';
```

Ako dobijete `output file already exists`, proverite naziv i izaberite novi timestamp.

### Vežba 3: Kreiraj dump

---

Pokrenite:

```sql
.output fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_dump_2026_12_03.sql
.dump
.output
```

Otvorite fajl u editoru.

Pronađite jedan `CREATE TABLE` i jedan `INSERT`.

### Vežba 4: Restore binary

---

Otvorite novi restore fajl:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_backup.db
```

Restoreujte:

```sql
.restore fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_backup_2026_12_03.db
```

Proverite:

```sql
PRAGMA integrity_check;
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM orders;
```

### Vežba 5: Restore dump

---

Otvorite drugu novu bazu i učitajte dump:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_restore_dump.db
```

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/backups/12_03/brightwater_dump_2026_12_03.sql
PRAGMA integrity_check;
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM orders;
```

### Vežba 6: SQLAlchemy backup

---

Pokrenite:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.py
```

Proverite:

- `.backup` binarnu kopiju;
- `VACUUM INTO` snapshot;
- text dump;
- binary restore;
- dump restore;
- integrity i critical count.

### Vežba 7: Backup plan

---

Napiši za mali Brightwater sistem:

- RPO;
- RTO;
- 7 daily backup-ova;
- 4 weekly backup-a;
- offsite kopiju;
- mesečni restore test;
- schedule vreme;
- odgovor za backup koji se ne može restore.

Rešenja i skripte:

- [SQL backup i restore provere](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.sql)
- [CLI create backup](../playground/cli/11_create_backups.txt)
- [CLI restore binary](../playground/cli/12_restore_binary_backup.txt)
- [CLI restore dump](../playground/cli/13_restore_from_dump.txt)
- [SQLAlchemy backup/restore](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.py)

---

## 17. Samoprovjera

---

Odgovori bez gledanja rešenja:

1. Šta je razlika između backup-a i CSV/JSON export-a?
2. Šta znači RPO?
3. Šta znači RTO?
4. Šta `.backup` radi?
5. Šta `VACUUM INTO` radi i kako se razlikuje od `.backup`?
6. Zašto `VACUUM INTO` ne sme da prepiše postojeći fajl?
7. Šta `.dump` radi?
8. Zašto ručno kopiranje `.db` fajla nije sigurno u WAL mode-u?
9. Kako `.restore` radi?
10. Kako `.read` koristi dump za restore?
11. Zašto se restore radi u novu bazu?
12. Šta `PRAGMA integrity_check` potvrđuje i šta ne potvrđuje?
13. Zašto se status 500 kupaca i 3413 porudžbina proverava posle restore-a?
14. Kako SQLAlchemy može da koristi SQLite backup API?
15. Koja je razlika prema PostgreSQL `pg_dump` i `pg_basebackup`?
16. Kako mali sistem može da implementira 7 dnevnih i 4 nedeljna backup-a?

Kada možeš da objasniš poslednja tri pitanja i dokažeš dva restore načina, prelaz na lekciju 12/04 je spreman.
