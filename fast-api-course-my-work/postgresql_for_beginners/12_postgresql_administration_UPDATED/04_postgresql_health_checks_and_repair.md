# 04 — Provera zdravlja i popravka PostgreSQL baze

Ova lekcija je PostgreSQL par SQLite lekcije [12/04 — Health checks i popravka baze](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md). Poredi fizičku proveru, referentni integritet i poslovnu validnost, ali ne izjednačava SQLite `PRAGMA` ili `.recover` sa PostgreSQL serverskim alatima.

Prethodna lekcija: [12/03 — Backup i restore PostgreSQL baze](./03_postgresql_backup_and_restore.md). Ova lekcija koristi `brightwater_postgresql_practice` na PostgreSQL 19 portu `5433` samo za čitanje. Jedini SQL primer koji menja stanje koristi privremene tabele u `sql_learning` i završava se `ROLLBACK`-om; ne pravi se oštećena PostgreSQL baza i ne pokreću se popravke nad Brightwater-om, Chinook-om ili bazom aplikacije.

U trenutno pripremljenoj Brightwater bazi PostgreSQL paket sadrži `amcheck` ekstenziju, ali ona nije instalirana u toj bazi. Skripte zato ne pokreću `pg_amcheck --install-missing`, ne instaliraju ekstenziju i ne menjaju katalog kursne baze.

## Ciljevi lekcije

- Razlikovati dostupnost servera, statističke pokazatelje, fizičku konzistentnost, referentni integritet i poslovnu validnost.
- Razumeti šta `pg_isready`, `pg_amcheck`, `pg_checksums` i `pg_verifybackup` proveravaju — i šta ne mogu da dokažu.
- Pregledati statistiku baze i tabela, nevalidirane constraint-e i potencijalne siročadi read-only SQL upitima.
- Objasniti kako PostgreSQL `NOT VALID` i `VALIDATE CONSTRAINT` pomažu pri bezbednom uvođenju ili proveri ograničenja.
- Prikazati popravku FK problema samo u privremenim tabelama, sa poznatim testnim podacima i završnim `ROLLBACK`-om.
- Odabrati između popravke podataka, kontrolisanog `REINDEX` postupka i restore-a iz poznatog backup-a, bez nagađanja i ručnog menjanja serverovih fajlova.
- Koristiti SQLAlchemy 2.0 za bezbednu read-only dijagnostiku, a ne kao zamenu za PostgreSQL administrativne alate.

## 1. „Zdrava baza” obuhvata više različitih provera

**Health check** je skup provera koje pružaju dokaze o stanju sistema; nijedna pojedinačna komanda ne dokazuje da je cela aplikacija, baza i infrastruktura ispravna. U PostgreSQL-u zato razdvajamo dostupnost servera, statistiku opterećenja i održavanja, strukturnu konzistentnost, referentne veze i poslovna pravila.

| Sloj                              | Pitanje                                                                                | Tipična provera                                            | Šta rezultat ne dokazuje                                                           |
| --------------------------------- | -------------------------------------------------------------------------------------- | ---------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| Dostupnost                        | Da li server prihvata konekcije i da li je izabrana prava baza?                        | `pg_isready`, `psql`, `current_database()` i port          | Ne dokazuje da su podaci, indeksi ili aplikacioni upiti ispravni.                  |
| Operativna statistika             | Da li se menjaju transakcije, deadlock-i, privremene datoteke i procene mrtvih redova? | `pg_stat_database`, `pg_stat_user_tables`                  | Brojači su kumulativni ili procenjeni; sami po sebi nisu dokaz korupcije.          |
| Fizička/strukturna konzistentnost | Da li su stranice ili indeksne strukture oštećene?                                     | `pg_amcheck`, checksum provera kada je podržana i bezbedna | Odsustvo prijavljene greške ne dokazuje odsustvo svih vrsta oštećenja.             |
| Referentni integritet             | Da li redovi imaju odgovarajuće roditeljske redove?                                    | FK constraint-i, `pg_constraint` i anti-join provere       | Validni FK ne proveravaju proizvoljna poslovna pravila.                            |
| Poslovna validnost                | Da li vrednosti imaju smisao za aplikaciju?                                            | Provere koje definiše domen                                | Baza ne može sama da zaključi da li je iznos, status ili datum poslovno ispravan.  |
| Oporavljivost                     | Može li se sistem vratiti iz rezervne kopije?                                          | Restore proba i, za PITR, WAL procedura                    | Backup fajl, checksum fajla ili spreman server ne potvrđuju da je restore uspešan. |

```mermaid
flowchart TD
    ready["Dostupnost<br/>pg_isready + psql"] --> stats["Operativni signali<br/>pg_stat_*"]
    stats --> structure["Strukturna provera<br/>pg_amcheck / checksums"]
    structure --> relation["Relacije i constraint-i<br/>FK + VALIDATE"]
    relation --> business["Poslovna pravila<br/>domenski upiti"]
    business --> recovery["Oporavljivost<br/>restore test + WAL plan"]
    structure -. "greška ne znači automatsku popravku" .-> response["Sačuvaj dokaze<br/>potvrdi uzrok<br/>odaberi bezbedan oporavak"]
```

Važno je razlikovati **fizičko ili strukturno oštećenje** od **logičke greške podataka**. Na primer, siroče koje ne prolazi FK pravilo može nastati u loše kontrolisanom uvozu ili uz `NOT VALID` constraint, a da datoteke servera i dalje budu strukturno čitljive. Obrnuto, indeks može biti strukturno oštećen iako pojedinačni SQL upiti još vraćaju naizgled uverljive rezultate.

SQLite `PRAGMA integrity_check` i `PRAGMA foreign_key_check` nisu dve komande koje se mogu doslovno preimenovati u PostgreSQL upite. PostgreSQL je serverski klaster sa WAL-om, katalogom, statistikom, constraint-ima i dodatnim proverama; rezultat jednog sloja ne zamenjuje druge slojeve.

## 2. Dostupnost servera nije provera integriteta

`pg_isready` proverava da li PostgreSQL server na zadatom host-u i portu prihvata konekcije. Ne mora da autentifikuje korisnika niti da proveri da li određena tabela ili upit rade; zato posle njega proveravamo pravu bazu pomoću `psql`.

```bash
/usr/lib/postgresql/19/bin/pg_isready \
  -h /var/run/postgresql \
  -p 5433
```

Exit status `0` znači da server prihvata konekcije, `1` da ih odbija, `2` da nema odgovora, a `3` da pokušaj konekcije nije ni napravljen. Skripta [15_postgresql_health_checks.sh](../playground/cli/15_postgresql_health_checks.sh) nastavlja tek kada su i endpoint i očekivana Brightwater baza potvrđeni.

U `psql` ili SQLAlchemy sesiji proveri stvarni cilj i režim transakcije:

```sql
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_read_only') AS transaction_read_only;
```

U ovoj lekciji očekivana baza je `brightwater_postgresql_practice`, port `5433`, PostgreSQL 19, a administrativne provere nad Brightwater-om rade se u read-only transakciji. Ako identitet ne odgovara, zaustavi se pre provere ili popravke; nemoj nagađati da je konekcija bezbedna zato što je naziv terminalskog prozora ili DSN-a poznat.

I `pg_isready` i uspešan `SELECT 1` mogu biti zeleni dok u bazi postoji pogrešan podatak, loš indeks ili nedostupan disk. Sistemsku popunjenost diska proverava administrator na host-u, na primer odgovarajućim OS alatima; `pg_database_size()` prikazuje veličinu baze, a ne slobodan prostor na disku.

## 3. Statistika baze i tabela

Katalog `pg_stat_database` sadrži brojače aktivnosti baze, kao što su potvrđene i vraćene transakcije, deadlock-i i privremene datoteke. Većina tih vrednosti sabira se od poslednjeg resetovanja statistike ili od početka praćenja ako reset vreme nije zabeleženo; poredi ih kroz vreme i sa očekivanim opterećenjem umesto da jedan veliki kumulativni broj proglasiš kvarom.

`pg_stat_user_tables` sadrži pokazatelje kao `n_live_tup`, `n_dead_tup`, `last_autovacuum` i `last_autoanalyze`. Brojevi redova su procene statističkog podsistema, ne egzaktni rezultati `COUNT(*)`; u trenutno pripremljenom Brightwater-u procene `n_live_tup` su nula iako tabele sadrže podatke, što pokazuje da statistike mogu biti zastarele. SQL fajl prikazuje i zasebne tačne brojeve redova za mali kursni skup; za velike produkcione tabele `COUNT(*)` može zahtevati čitanje mnogo podataka, pa ga nemoj pokretati često bez procene troška.

[Read-only SQL provere](../sql/12_postgresql_administration_UPDATED/04_health_checks.sql) prikazuju statistiku baze i tabela, veličinu baze, nevalidirane constraint-e, provere poznatih FK veza i dostupnost ili instalacioni status `amcheck` ekstenzije. Posmatraj ih kao indikatore za dalje ispitivanje, ne kao automatski „zelen/crven” sertifikat cele instance.

## 4. Provera struktura i stranica

### 4.1 `amcheck` i `pg_amcheck`

`amcheck` je PostgreSQL ekstenzija koja nudi funkcije za proveru određenih strukturnih svojstava tabela i indeksa. `pg_amcheck` je klijentski alat koji te provere može da pokrene nad odabranim bazama i relacijama. To nisu repair komande: mogu da prijave problem, ali ne popravljaju automatski korumpirani sadržaj.

Primer komande za bazu u kojoj je administrator već odobrio i instalirao ekstenziju:

```bash
/usr/lib/postgresql/19/bin/pg_amcheck \
  -h /var/run/postgresql \
  -p 5433 \
  --database=brightwater_postgresql_practice \
  --no-password
```

Pre pokretanja proveri da li je ekstenzija instalirana baš u ciljnoj bazi:

```sql
SELECT name, default_version, installed_version
FROM pg_available_extensions
WHERE name = 'amcheck';
```

`installed_version IS NULL` znači da ekstenzija nije instalirana u trenutno izabranoj bazi. U pripremljenom Brightwater-u to je trenutno stanje, pa ova lekcija ne pokreće `pg_amcheck` nad njim. Nemoj dodavati `--install-missing`: ta opcija menja bazu instaliranjem ekstenzije, a potrebna prava i odobrenje pripadaju administratoru.

Podrazumevane provere `pg_amcheck` koriste blaži nivo B-tree provere. Opcije kao `--parent-check` i `--rootdescend` traže snažnije lock-ove ili više resursa; posebno `--parent-check` može blokirati istovremene `INSERT`, `UPDATE` i `DELETE` operacije dok traje provera indeksa. Odabir režima mora odgovarati veličini baze i zahtevu za dostupnošću.

`amcheck` može potvrditi da je pronašao određenu nedoslednost, ali uspešan prolaz ne dokazuje da ne postoji nijedna vrsta korupcije. Neke provere razmatraju samo podržane tipove relacija/indeksa, a rezultat može zavisiti od pristupa stranicama i odabrane jačine provere. Pročitaj PostgreSQL 19 dokumentaciju i razmotri uticaj na produkcioni sistem pre upotrebe.

### 4.2 `pg_checksums`

PostgreSQL data checksums mogu pomoći u otkrivanju promena na stranicama podataka, ali nisu SQL provera i ne popravljaju sadržaj. `pg_checksums --check` radi nad direktorijumom celog klastera, ima smisla kada su checksums uključeni i zahteva da server bude čisto zaustavljen. Zbog toga se ne pokreće nad aktivnim PostgreSQL klasterom `5433`, `5432` niti nad putanjom koju korisnik nije eksplicitno potvrdio.

Primer komande je samo za administratora u planiranom prozoru održavanja, sa već zaustavljenim serverom i potvrđenom putanjom `PGDATA`:

```bash
# Ne pokretati nad aktivnim serverom; putanju mora potvrditi administrator.
/usr/lib/postgresql/19/bin/pg_checksums \
  --check \
  --pgdata=/apsolutna/putanja/do/zaustavljenog/PGDATA
```

Checksum greška je dijagnostički signal, ne uputstvo da se stranica ručno menja ili da se server „popravi” ponavljanjem iste komande. Sačuvaj logove i koordiniraj restore iz poznate dobre kopije ili drugi odobreni oporavak.

### 4.3 `pg_verifybackup` nije provera žive baze

`pg_verifybackup` proverava manifest i fajlove fizičkog backup-a koji je napravio podržani `pg_basebackup` tok. Ne proverava aktivnu bazu, ne zamenjuje restore test i ne proverava custom `pg_dump` arhivu. Logički restore i kontrolisane provere vežbali smo u [lekciji 12/03](./03_postgresql_backup_and_restore.md).

## 5. Referentni i poslovni integritet

U PostgreSQL-u FK pravila primenjuje server; ne postoji SQLite `PRAGMA foreign_keys=ON` koji treba uključiti za svaku konekciju. Ako je FK constraint validiran i aktivan, normalni `INSERT`/`UPDATE` postupci proveravaju ga, ali constraint ne proverava svako poslovno pravilo aplikacije.

`pg_constraint.convalidated` govori da li su svi postojeći redovi provereni za constraint. Constraint dodat sa `NOT VALID` preskače početno skeniranje starih redova, ali PostgreSQL ga i dalje primenjuje na naredne izmene; nakon pregleda i sređivanja starih redova administrator može da pokrene `ALTER TABLE ... VALIDATE CONSTRAINT`.

SQL anti-join provera može da otkrije FK siročad koja je ostala iz starog uvoza, restore-a ili namerno nevalidirane constraint konfiguracije. U SQL fajlu se proveravaju veze kao `orders.customer_id → customers.customer_id`, `order_items.order_id → orders.order_id` i `order_items.product_id → products.product_id`, kao i postojeći Brightwater `CHECK` uslovi za pozitivnu cenu proizvoda i pozitivnu količinu.

Prazan rezultat anti-join-a ili nula izbrojanih prekršaja odgovara samo na konkretno postavljeno pitanje. To ne potvrđuje da su svi datumi, cene, statusi i poslovne odluke ispravni. U realnoj popravci prvo sačuvaj stanje i utvrdi poreklo problema; zatim, uz poznat autoritativni podatak, odluči da li treba ispraviti ključ, dodati ispravan roditeljski red, ukloniti nevažeći red ili restore-ovati dobru kopiju.

Ne zaključuj koji je pravi `product_id`, iznos ili korisnik na osnovu sličnog naziva. Baza može da pokaže šta ne prolazi pravilo, ali samo pouzdan izvor podataka ili vlasnik domena može da odredi poslovno ispravno rešenje.

## 6. Bezbedna demonstracija `NOT VALID` i popravke

SQL fajl [04_constraint_repair_demo.sql](../sql/12_postgresql_administration_UPDATED/04_constraint_repair_demo.sql) demonstrira isti koncept bez diranja kursnih tabela. Povezuje se na `sql_learning`, pravi samo privremene tabele, ubacuje testni orphan **pre** dodavanja FK pravila, zatim dodaje constraint sa `NOT VALID` i prikazuje postojeći prekršaj.

Demo zatim ispravlja testnu referencu ka već postojećem roditeljskom redu, pokreće `VALIDATE CONSTRAINT`, potvrđuje `convalidated = true` i na kraju izvršava `ROLLBACK`. Ovo je izričito ograničen primer, a ne preporuka da se u pravoj bazi redovi automatski prepravljaju ili brišu.

Pokreni ceo fajl u jednoj `psql` sesiji da privremene tabele ostanu dostupne tokom transakcije:

```bash
psql -X \
  -h /var/run/postgresql \
  -p 5433 \
  -d sql_learning \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/04_constraint_repair_demo.sql
```

Poslednji `ROLLBACK` uklanja privremeni rad te sesije; `TEMP` tabele nisu trajna šema i ne ostaju u `sql_learning`. Ako se bilo koja naredba pre rollback-a završi greškom, `ON_ERROR_STOP` zatvara konekciju i PostgreSQL poništava otvorenu transakciju. Za ovu vežbu ne uklanjaj `ROLLBACK` i ne preusmeravaj komandu na Brightwater ili bazu aplikacije.

## 7. Šta popravlja, a šta ne popravlja PostgreSQL

| Postupak                    | Koristan za                                                                                         | Nije zamena za                                                                                                                     |
| --------------------------- | --------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| `VACUUM` / autovacuum       | Oslobađanje i ponovnu upotrebu dead tuple prostora i održavanje visibility informacija.             | Ne popravlja neispravan FK, proizvoljnu korupciju stranice ili pogrešnu poslovnu vrednost.                                         |
| `ANALYZE`                   | Osvežavanje statistike koju planner koristi pri izboru plana upita.                                 | Ne proverava sadržaj svih redova i nije korak za popravku korupcije.                                                               |
| `REINDEX`                   | Ponovna izgradnja indeksa kada je indeks identifikovan kao problem i plan oporavka to opravdava.    | Nije generička „repair database” komanda; može tražiti prostor/lock-ove, a uzrok može biti tabela, storage, server ili drugi sloj. |
| `VALIDATE CONSTRAINT`       | Provera postojećih redova za određeni `NOT VALID` constraint.                                       | Ne popravlja redove koji ne prolaze constraint; prvo ih mora rešiti pouzdan postupak.                                              |
| `pg_checksums --check`      | Otkrivanje checksum neslaganja u celom zaustavljenom klasteru kada su checksums dostupni.           | Ne menja ili vraća oštećene stranice.                                                                                              |
| Restore iz backup-a i WAL-a | Vraćanje poznatog konzistentnog stanja ili point-in-time recovery prema prethodno testiranom planu. | Ne bira automatski koji noviji poslovni podaci treba ručno ponovo uneti.                                                           |

`VACUUM` nije ekvivalent SQLite `VACUUM INTO` niti fizičkom repair-u. `REINDEX` se ne pokreće nasumično čim `pg_amcheck` prijavi problem; PostgreSQL dokumentacija upozorava da `REINDEX` možda neće popraviti otkrivenu korupciju. Potrebno je utvrditi uzrok, sačuvati logove i backup, proceniti uticaj na dostupnost i izabrati plan sa administratorom.

PostgreSQL nema generički `.recover` koji bezbedno izvlači upotrebljive redove iz aktivnog oštećenog serverovog direktorijuma. Ne kopiraj, ne menjaj i ne premeštaj relation fajlove ručno; ne pokreći `pg_resetwal` kao rutinsku popravku. Za potvrđenu korupciju plan se zasniva na validnom base backup-u, WAL/PITR proceduri ili drugom odobrenom izvoru oporavka. Ako je problem samo logički FK red, rešava se kao kontrolisana korekcija podataka, a ne kao popravka stranice.

## 8. Poređenje sa SQLite lekcijom

| SQLite postupak                          | PostgreSQL poređenje                                                                     | Ključna razlika                                                                                             |
| ---------------------------------------- | ---------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `PRAGMA quick_check` / `integrity_check` | `pg_amcheck`, checksum opcije, server logovi i restore testovi                           | Ne postoji jedna ugrađena SQL komanda koja odgovara svim SQLite proverama.                                  |
| `PRAGMA foreign_key_check`               | Aktivni constraint-i, `pg_constraint`, `VALIDATE CONSTRAINT` i ciljane anti-join provere | PostgreSQL constraint enforcement je serverski; `NOT VALID` predstavlja eksplicitnu fazu migracije/provere. |
| `.recover` u novu SQLite bazu            | Restore logičkog `pg_dump`-a ili fizičkog base backup-a uz WAL/PITR                      | Nema generičkog live `.recover` toka; PostgreSQL fizički fajlovi pripadaju serveru.                         |
| `VACUUM`                                 | PostgreSQL `VACUUM`, autovacuum i `ANALYZE`                                              | PostgreSQL vacuum održava MVCC prostor i vidljivost; ne popravlja arbitrary corruption ili FK greške.       |
| Popravka load-test redova u kopiji       | `NOT VALID` constraint demo nad `TEMP` tabelama u `sql_learning`                         | Kursni Brightwater ostaje samo za čitanje; nema izmišljenog oštećenog PostgreSQL dump-a.                    |

SQLite primeri ove lekcije i dalje služe da razumeš razliku fizičkih, referentnih i poslovnih provera. Za PostgreSQL je glavni prenosivi princip da dijagnostiku razdvojiš od izmene podataka i da pre stvarne popravke sačuvaš poznatu dobru tačku oporavka.

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 može da pokrene read-only `SELECT` upite nad `pg_stat_*`, `pg_constraint` i poslovnim tabelama, uz iste konekcione i transakcione provere kao ostale Brightwater vežbe. Primer [04_health_checks.py](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/04_health_checks.py) koristi `SessionLocal`, potvrđuje bazu, port, PostgreSQL verziju i read-only režim pre dijagnostike.

SQLAlchemy ORM nije fizički checksum proverivač, `pg_amcheck` ili recovery alat. Zato Python primer samo čita stanje Brightwater-a; `pg_amcheck` i `pg_checksums` ostaju namenski alati, a test popravke ograničen je na privremene SQL tabele sa `ROLLBACK`-om. Ne koristi se `Base.metadata.create_all()` i ne menja se postojeća šema.

## 10. Vežbe

1. Iz korena repozitorijuma pokreni [health check skriptu](../playground/cli/15_postgresql_health_checks.sh) i zabeleži šta `pg_isready` proverava, a šta proverava naknadni `psql` upit.
2. Pokreni [read-only SQL provere](../sql/12_postgresql_administration_UPDATED/04_health_checks.sql) nad Brightwater-om. Objasni razliku između tačnog broja FK prekršaja i procene `n_dead_tup`.
3. Pronađi red `amcheck` u izlazu `pg_available_extensions`; objasni razliku između `default_version` i `installed_version`.
4. Nemoj instalirati `amcheck` u Brightwater. Objasni koji administrator treba da odobri instalaciju i zašto `pg_amcheck --install-missing` nije bezazlena read-only opcija.
5. Pokreni [izolovanu constraint repair demonstraciju](../sql/12_postgresql_administration_UPDATED/04_constraint_repair_demo.sql) isključivo nad `sql_learning`. Potvrdi da se pre korekcije vidi jedan testni orphan, a posle `VALIDATE CONSTRAINT` da je constraint validiran.
6. Nakon skripte proveri da se nijedna trajna tabela nije pojavila u `sql_learning`; objasni ulogu privremenih tabela i `ROLLBACK`-a.
7. Pokreni [SQLAlchemy read-only dijagnostiku](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/04_health_checks.py) iz korena repozitorijuma i uporedi njene poslovne i statističke rezultate sa SQL fajlom.
8. Za prijavljeni indeksni problem objasni kako bi proverio backup, logove, extension status, tip relacije i uticaj lock-ova pre nego što bi predložio `REINDEX`.
9. Za sumnju na page corruption objasni zašto se aktivni klaster ne proverava komandom `pg_checksums --check`, zašto `pg_amcheck` nije repair i zašto je restore test važan.
10. Napiši kratku proceduru eskalacije: šta sačuvati, koga obavestiti, koji backup potvrditi i kako izbeći izmene nad pogrešnom bazom.

Pokretanje Python primera:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/04_health_checks.py
```

## 11. Samoprovera

1. Zašto `pg_isready` ne dokazuje da su podaci ispravni?
2. Koja je razlika između operativnih statistika, strukturne konzistentnosti, FK integriteta i poslovne validnosti?
3. Šta prikazuje `n_dead_tup` i zašto to nije egzaktan broj mrtvih redova?
4. Šta proverava `pg_amcheck`, koja ekstenzija mu je potrebna i zašto rezultat bez grešaka ne dokazuje da nema svake vrste korupcije?
5. Zašto Brightwater health check ne instalira `amcheck` automatski?
6. Kada je dozvoljeno koristiti `pg_checksums --check`, a zašto se ne pokreće nad aktivnim klasterom?
7. Zašto `pg_verifybackup` nije provera žive baze?
8. Šta `NOT VALID` preskače, a šta PostgreSQL i dalje proverava za buduće izmene?
9. Šta proverava `VALIDATE CONSTRAINT`, a šta se mora uraditi pre njega ako postojeći redovi krše pravilo?
10. Zašto je repair demo u `sql_learning` napravljen sa privremenim tabelama i `ROLLBACK`-om?
11. Zašto `VACUUM`, `ANALYZE` i `REINDEX` nisu zamenljivi alati za generičku popravku?
12. Koji postupci su odgovarajući za logički FK problem, indeksnu grešku i potvrđenu fizičku korupciju?
13. Zašto se PostgreSQL data directory nikada ne popravlja ručnim kopiranjem fajlova?
14. Kako SQLAlchemy 2.0 može da doprinese bezbednoj dijagnostici, a zašto ne zamenjuje administratorske alate?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `pg_isready`](https://www.postgresql.org/docs/19/app-pg-isready.html)
- [PostgreSQL 19 — `pg_amcheck`](https://www.postgresql.org/docs/19/app-pgamcheck.html)
- [PostgreSQL 19 — `amcheck`](https://www.postgresql.org/docs/19/amcheck.html)
- [PostgreSQL 19 — `pg_checksums`](https://www.postgresql.org/docs/19/app-pgchecksums.html)
- [PostgreSQL 19 — Monitoring database activity](https://www.postgresql.org/docs/19/monitoring-stats.html)
- [PostgreSQL 19 — `ALTER TABLE` i `VALIDATE CONSTRAINT`](https://www.postgresql.org/docs/19/sql-altertable.html)
- [PostgreSQL 19 — `REINDEX`](https://www.postgresql.org/docs/19/sql-reindex.html)
- [PostgreSQL 19 — Backup i restore](https://www.postgresql.org/docs/19/backup.html)
- [SQLite izvorna lekcija 12/04](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md)
- [SQLite SQL health provere](../../sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.sql)
