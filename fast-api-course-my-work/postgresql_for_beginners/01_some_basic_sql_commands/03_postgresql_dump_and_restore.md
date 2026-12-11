# 03 — Izvoz i obnavljanje PostgreSQL baze pomoću `pg_dump` i `pg_restore`

## Cilj lekcije

U ovoj lekciji upoznaćeš PostgreSQL **logički dump** — izvoz definicija i sadržaja baze u prenosivom obliku — i naučićeš kako da ga pregledaš i vratiš u novu, praznu bazu. Uporedićeš `pg_dump` i `pg_restore` sa SQLite CLI komandama `.dump` i `.backup`, proverićeš verzije klijentskih alata i uvežbaćeš postupak koji ne menja izvornu Chinook bazu.

Primeri ciljaju PostgreSQL 19 klaster na portu `5433`. Izvor za vežbu je postojeća baza `chinook_postgresql_practice`; izlazni dump čuva se na računaru na kojem pokrećeš `pg_dump`, a vraćanje ide u novu bazu sa jedinstvenim imenom. Nikada nemoj usmeriti vežbu na bazu aplikacije, `sql_learning`, izvornu SQLite bazu ili postojeću kursnu bazu kao odredište za restore.

---

## Dump i backup: šta čuvamo?

**Backup** ili rezervna kopija je sačuvana verzija podataka koja se može iskoristiti za vraćanje nakon greške ili gubitka. **Dump** je izvoz logičkog sadržaja baze: objekti kao što su šeme, tabele, funkcije i podaci opisuju se naredbama ili zapisima koje PostgreSQL može kasnije da obradi. Dump nije kopija PostgreSQL-ovih fizičkih datoteka i ne kopira direktorijum podataka servera.

`pg_dump` je zaseban klijentski program koji se povezuje sa serverom, čita jednu izabranu bazu i zapisuje njen dump. Može da napravi običnu SQL skriptu ili arhivu u PostgreSQL formatu. `pg_restore` je drugi klijentski program koji čita arhivske formate koje je napravio `pg_dump`; on može izabrati koje objekte vraća i kojim redosledom.

```mermaid
flowchart LR
    source[("PostgreSQL baza<br/>chinook_postgresql_practice")] --> dump["pg_dump klijent"]
    dump -->|"plain format"| sql[("SQL tekst .sql")]
    dump -->|"custom / directory / tar"| archive[("PostgreSQL arhiva")]
    sql -->|"psql -f"| target1[("Nova prazna baza")]
    archive -->|"pg_restore"| target2[("Nova prazna baza")]
    global["Globalni objekti klastera<br/>npr. role i tablespace"] -. "poseban dump" .-> all["pg_dumpall"]
```

Dump je logički snimak **jedne baze**, a ne celog PostgreSQL klastera. PostgreSQL **klaster** je jedna instanca servera sa zajedničkim direktorijumom podataka i više baza; u njemu mogu postojati i globalni objekti kao što su role i tablespaces. `pg_dump` ne izvozi te globalne objekte. Za njih postoji `pg_dumpall`, uključujući opciju `--globals-only`, ali to nije deo praktične vežbe jer takav izlaz može sadržati osetljive podatke o rolama.

`pg_dump` pravi međusobno dosledan snimak baze čak i dok druge konekcije rade nad njom, i u uobičajenom radu ne blokira čitanje ili pisanje. Ipak, jedan dump nije sam po sebi potpuna strategija oporavka produkcionog sistema: ne čuva WAL tok, server konfiguraciju ni ceo fizički klaster. PostgreSQL-ove fizičke kopije i administrativne procedure obrađivaće se u kasnijoj oblasti o održavanju i backup/restore-u.

---

## `pg_dump` i `pg_restore` nisu `psql` komande

`psql` je interaktivni SQL klijent i prepoznaje sopstvene meta-komande kao `\dt` i `\conninfo`. `pg_dump` i `pg_restore` su zasebni izvršni programi koji se pokreću u Bash terminalu, kao `psql --version`; ne unose se u `psql` prompt i nisu SQL naredbe za SQLTools.

SQLite CLI ima dot-komandu `.dump`, koja je deo SQLite komandnog alata i po podrazumevanom ponašanju ispisuje SQL tekst za trenutno otvorenu bazu. U PostgreSQL-u `pg_dump` je poseban program, a osim SQL teksta može praviti arhive koje `pg_restore` može selektivno da obradi. SQLite `.backup` pravi kopiju u SQLite formatu; PostgreSQL-ov logički dump nije direktan ekvivalent fizičkoj kopiji SQLite fajla ili PostgreSQL direktorijuma sa podacima.

| Zadatak                                       | SQLite CLI                                | PostgreSQL                                                                       |
| --------------------------------------------- | ----------------------------------------- | -------------------------------------------------------------------------------- |
| SQL tekst za rekonstrukciju baze              | `.dump`                                   | `pg_dump --format=plain`, vraćanje pomoću `psql`                                 |
| Arhiva pogodna za izbor objekata              | Nema isti ugrađeni arhivski format        | `pg_dump --format=custom` ili `--format=directory`, vraćanje pomoću `pg_restore` |
| Kopija u izvornom formatu baze                | `.backup` pravi SQLite fajl baze          | Fizički PostgreSQL backup je drugačiji postupak i obrađuje se kasnije            |
| Izvoz svih baza i globalnih objekata klastera | Nije isto što i `.dump` jedne SQLite baze | `pg_dumpall`; globalne objekte može izdvojiti sa `--globals-only`                |

---

## Proveri verziju svakog klijentskog alata

`psql`, `pg_dump` i `pg_restore` jesu zasebni programi i mogu imati različite verzije, čak i kada se pokreću iz istog terminala. Verzija servera proverava se sa `SELECT version()`; `--version` prikazuje samo verziju klijentskog programa. Za dump, `pg_dump` mora biti iste ili novije glavne verzije od servera — stariji `pg_dump` odbija da dump-uje noviji server.

U ovom WSL okruženju `psql` je verzije `19.0`, ali neversionisani `pg_dump` i `pg_restore` iz PATH-a su verzije `16.16`. PostgreSQL 19 izvršne datoteke postoje u `/usr/lib/postgresql/19/bin/`, zato ih u ovoj oblasti pozivamo punom putanjom umesto da slučajno upotrebimo stariju alatku.

Iz korena repozitorijuma proveri verzije:

```bash
psql --version
pg_dump --version
pg_restore --version
/usr/lib/postgresql/19/bin/pg_dump --version
/usr/lib/postgresql/19/bin/pg_restore --version
```

Zatim proveri server i konekciju:

```bash
psql -X -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice \
  -c "SELECT current_database(), version();"
```

Za vežbu koristi `/usr/lib/postgresql/19/bin/pg_dump` i `/usr/lib/postgresql/19/bin/pg_restore`. Ako te datoteke ne postoje na drugom računaru, pronađi klijentske alate odgovarajuće verzije za taj sistem; nemoj uklanjati verzijski prefiks iz primera dok `pg_dump --version` ne pokaže kompatibilnu verziju. Ne menjaj port da bi zaobišao ovu proveru.

---

## Izaberi format dump-a

`pg_dump` podržava tekstualni SQL i više arhivskih formata. Za početak su najvažniji **plain** i **custom**: plain format se izvršava pomoću `psql`, dok custom format pregledava i vraća `pg_restore`.

| Format    | Opcija                         | Sadržaj i upotreba                                                         | Alat za restore |
| --------- | ------------------------------ | -------------------------------------------------------------------------- | --------------- |
| Plain SQL | `--format=plain` ili `-Fp`     | Čitljiva SQL skripta, pogodna za pregled i jednostavno izvršavanje.        | `psql`          |
| Custom    | `--format=custom` ili `-Fc`    | Kompaktna arhiva za selektivni restore; praktičan format za ovu vežbu.     | `pg_restore`    |
| Directory | `--format=directory` ili `-Fd` | Arhiva u direktorijumu sa više fajlova; podržava paralelni dump i restore. | `pg_restore`    |
| Tar       | `--format=tar` ili `-Ft`       | Arhiva u `tar` formatu; postoje ograničenja u redosledu i kompresiji.      | `pg_restore`    |

Custom, directory i tar fajlovi nisu SQL tekst koji možeš direktno otvoriti u SQLTools-u. Za custom arhivu pregledaj sadržaj pomoću `pg_restore --list naziv_fajla`; za izvoz iz arhive u čitljiv SQL koristi `pg_restore --file=- naziv_fajla` i pažljivo pregledaj rezultat.

---

## Napravi i proveri custom arhivu

Sledeće komande rade u Bash terminalu, ne unutar `psql` prompta. Izvorna baza je samo izvor čitanja; putanja iza `--file` odnosi se na lokalni računar na kojem radi `pg_dump`, a ne na datotečni sistem PostgreSQL servera.

Prvo napravi zaseban privremeni direktorijum. `mktemp -d` dodeljuje mu jedinstveno ime i ograničene dozvole, tako da se primer ne oslanja na ime izlaznog foldera koje možda već postoji:

```bash
backup_dir="$(mktemp -d /tmp/pg_dump_restore.XXXXXX)" || exit 1
printf 'Privremeni folder: %s\n' "$backup_dir"
```

Zadrži ovaj Bash terminal otvoren dok traje vežba, jer naredni primeri koriste promenljivu `$backup_dir`. Ako terminal zatvoriš, ponovo napravi folder i ponovi dump umesto da nagađaš putanju.

Izvezi `chinook_postgresql_practice` kao custom arhivu:

```bash
/usr/lib/postgresql/19/bin/pg_dump \
  -h /var/run/postgresql \
  -p 5433 \
  -d chinook_postgresql_practice \
  --format=custom \
  --file="$backup_dir/chinook.custom"
```

`-h` i `-p` biraju lokalni PostgreSQL server i port, `-d` bira bazu, `--format=custom` traži arhivski format, a `--file` određuje izlazni fajl na klijentu. Komanda čita bazu i zapisuje novu arhivu; ne menja tabelu, šemu ni podatke izvora. Ako se pojavi upozorenje ili greška, pročitaj poruku i nemoj tretirati fajl kao proverenu kopiju.

Proveri da fajl postoji i da arhiva može da se pročita:

```bash
ls -lh "$backup_dir/chinook.custom"
/usr/lib/postgresql/19/bin/pg_restore --list "$backup_dir/chinook.custom"
```

`--list` prikazuje sadržaj arhive, ali ne vraća objekte u bazu. Ako pregled arhive ne uspe, stani i istraži grešku pre nego što pokušaš restore.

---

## Vrati arhivu u novu, praznu bazu

**Restore** je postupak ponovnog kreiranja šeme i podataka iz dump-a. Uvek ga vežbaj u novoj, praznoj bazi. Sledeći primer pravi jedinstveno ime na osnovu vremena i koristi `template0`, čisti PostgreSQL šablon za kreiranje baze:

```bash
target_db="chinook_restore_practice_$(date +%Y%m%d_%H%M%S)"
printf 'Ciljna baza: %s\n' "$target_db"

/usr/lib/postgresql/19/bin/createdb \
  -h /var/run/postgresql \
  -p 5433 \
  -T template0 \
  "$target_db"
```

Ako `createdb` prijavi da baza već postoji ili da nemaš dozvolu da je kreiraš, stani. Ne pokušavaj da oslobodiš ime brisanjem postojeće baze; izaberi drugo jedinstveno ime ili zatraži pomoć za privilegije. Potvrdi ime ciljne baze koju je ispisala komanda pre nego što nastaviš.

Vrati custom arhivu u tu bazu:

```bash
/usr/lib/postgresql/19/bin/pg_restore \
  -h /var/run/postgresql \
  -p 5433 \
  --dbname="$target_db" \
  --no-owner \
  --no-acl \
  --exit-on-error \
  "$backup_dir/chinook.custom"
```

`--dbname` bira cilj. `--no-owner` sprečava vraćanje vlasnika iz izvora, a `--no-acl` izostavlja privilegije iz dump-a; to je korisno za lokalnu probnu bazu u kojoj izvorne role možda ne postoje. `--exit-on-error` prekida restore na prvoj SQL grešci. Ne dodaj `--clean` ili `--create`: `--clean` može obrisati objekte u cilju, a `--create` pravi bazu pod imenom sačuvanim u arhivi umesto pod kontrolisanim imenom vežbe.

Posle uspešnog restore-a proveri da si povezan na cilj i uporedi broj redova sa izvorom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d "$target_db" \
  -v ON_ERROR_STOP=1 \
  -c "SELECT 'artists' AS table_name, count(*) AS row_count FROM public.artists
      UNION ALL
      SELECT 'albums', count(*) FROM public.albums
      UNION ALL
      SELECT 'tracks', count(*) FROM public.tracks
      ORDER BY table_name;"
```

Pokreni isti upit nad `chinook_postgresql_practice` i uporedi rezultate. Jednaki brojevi redova su korisna provera, ali ne dokazuju da su sve kolone, ograničenja, sekvence, pogledi i ostali objekti identični. Za veće baze, poslovno kritične podatke ili formalnu proveru integriteta potreban je širi plan validacije.

Ako `pg_restore` prijavi grešku, restore može ostaviti delimično popunjenu ciljnu bazu. Nemoj ponovo pokretati restore preko tog stanja niti koristiti `--clean` kao brzo rešenje; sačuvaj poruku greške, proveri šta je vraćeno i za novi pokušaj napravi drugo, novo ime ciljne baze.

---

## Plain SQL format i vraćanje pomoću `psql`

Plain dump je čitljiva SQL skripta. Za razliku od custom arhive, nju ne vraća `pg_restore`; izvršava je `psql`. Napravi dump uz izostavljanje vlasnika i ACL naredbi:

```bash
/usr/lib/postgresql/19/bin/pg_dump \
  -h /var/run/postgresql \
  -p 5433 \
  -d chinook_postgresql_practice \
  --format=plain \
  --no-owner \
  --no-acl \
  --file="$backup_dir/chinook.sql"
```

Pregledaj SQL fajl pre izvršavanja, posebno ako ne poznaješ izvor. Da bi ga vratio, napravi drugu praznu ciljnu bazu — ne koristi cilj koji je već popunjen custom restore-om — pa pokreni:

```bash
plain_target_db="chinook_plain_restore_$(date +%Y%m%d_%H%M%S)"
printf 'Ciljna baza za plain restore: %s\n' "$plain_target_db"

/usr/lib/postgresql/19/bin/createdb \
  -h /var/run/postgresql \
  -p 5433 \
  -T template0 \
  "$plain_target_db"

psql -X -h /var/run/postgresql -p 5433 -d "$plain_target_db" \
  -v ON_ERROR_STOP=1 \
  -f "$backup_dir/chinook.sql"
```

`-f` učitava SQL fajl kroz `psql`, `-X` isključuje korisnički `psqlrc`, a `ON_ERROR_STOP=1` zaustavlja skriptu pri prvoj grešci. Baza `$plain_target_db` mora već postojati i biti prazna; napravi je kao zasebnu novu bazu pre restore-a. Ako dump dolazi od nepouzdanog izvora, nemoj ga izvršavati: PostgreSQL dokumentacija upozorava da restore dump-a može izvršiti proizvoljan SQL kod.

---

## Važne razlike i česte greške

- **Dump nije server-side fajl.** `pg_dump --file` zapisuje fajl tamo gde radi klijentski program. SQL `COPY` i `psql \copy` imaju drugačije značenje i obrađeni su u drugim lekcijama.
- **Jedan `pg_dump` izvozi jednu bazu.** Za globalne objekte klastera postoji `pg_dumpall`; za fizičke kopije, WAL i oporavak celog servera potreban je zaseban pristup.
- **Ne mešaj formate pri restore-u.** Plain SQL ide kroz `psql`; custom, directory i tar arhive idu kroz `pg_restore`.
- **Proveri sve verzije.** Stariji `pg_dump` neće dump-ovati noviju glavnu verziju servera. Verzija `psql` ne dokazuje da `pg_dump` ima istu verziju.
- **Nemoj koristiti restore nad izvorom.** Restore može kreirati i menjati objekte; cilj mora biti nova prazna baza.
- **Ne pokreći dump od nepoznatog autora.** Restore SQL skripte ili arhive može izvršiti kod sa privilegijama korisnika koji je pokrenuo restore.
- **Čuvaj dump kao podatke.** Arhiva može sadržati ceo sadržaj baze. Nemoj je dodavati u Git, javno deliti ili čuvati na lokaciji sa neodgovarajućim pristupom.
- **Uspešan fajl nije automatski uspešan backup.** Sačuvaj izlaznu poruku, proveri da komanda nije vratila grešku, pregledaj arhivu i povremeno testiraj vraćanje u izdvojenu bazu.

---

## Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 upravlja konekcijama, transakcijama, SQL izrazima i ORM objektima aplikacije; on ne zamenjuje PostgreSQL backup alate. `Engine` ili `Session` ne bi trebalo da pokreće `pg_dump` unutar običnog API zahteva, jer dump je administrativna operacija koja koristi zaseban proces, konekciju, skladište i politiku pristupa.

U praksi SQLAlchemy aplikacija može učestvovati u kontrolisanim migracijama kroz Alembic, dok se backup/restore vodi operativnim alatima i zasebnim procedurama. Vraćanje baze ne menja ORM modele niti automatski sinhronizuje šemu sa Python klasama; posle restore-a aplikaciju i migracije proveravaš kao zaseban korak.

---

## Vežba

Vežbu uradi samo ako su PostgreSQL 19 alati dostupni i imaš pravo da kreiraš novu probnu bazu na portu `5433`.

1. Uporedi `psql --version`, `pg_dump --version` i `pg_restore --version`. Zatim proveri verziju servera pomoću `SELECT version()`.
2. Napravi privremeni folder sa `mktemp -d`, pa izvezi `chinook_postgresql_practice` u custom format.
3. Pregledaj arhivu pomoću `pg_restore --list`. Pronađi nekoliko objekata i objasni zašto ovaj fajl nije običan SQL tekst.
4. Napravi novu ciljnu bazu pomoću `createdb -T template0` sa jedinstvenim imenom. Zabeleži ime pre restore-a.
5. Vrati arhivu sa `pg_restore --no-owner --no-acl --exit-on-error`; proveri bazu, tabele i broj redova za `artists`, `albums` i `tracks`.
6. Ponovi poređenje nad izvornom Chinook bazom. Navedi šta potvrđuju jednaki brojevi, a šta još ne dokazuju.
7. Napravi i pregledaj plain SQL dump, ali ga nemoj vraćati u već popunjenu bazu. Objasni zašto se plain format izvršava sa `psql`, a custom arhiva sa `pg_restore`.
8. Objasni zašto `pg_dump` nije isto što i dump celog PostgreSQL klastera ili fizički backup servera.

## Provera razumevanja

1. Koja je razlika između SQL dump-a i fizičke kopije datoteka baze?
2. Koji program pravi PostgreSQL dump, a koji vraća custom arhivu?
3. Zašto se plain SQL restore izvršava kroz `psql`, a ne kroz `pg_restore`?
4. Šta `pg_dump` izvozi, a koji globalni objekti nisu obuhvaćeni?
5. Zašto se za vežbu koristi nova baza napravljena iz `template0`?
6. Šta rade `--no-owner`, `--no-acl` i `--exit-on-error` u prikazanom `pg_restore` primeru?
7. Zašto `psql --version` nije dovoljan da potvrdi da je `pg_dump` kompatibilan sa serverom?
8. Zašto ne treba vraćati neprovereni dump ili koristiti opciju `--clean` nad kursnom bazom?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `pg_dump`](https://www.postgresql.org/docs/19/app-pgdump.html)
- [PostgreSQL 19 — `pg_restore`](https://www.postgresql.org/docs/19/app-pgrestore.html)
- [PostgreSQL 19 — SQL dump i vraćanje tekstualnog dump-a](https://www.postgresql.org/docs/19/backup-dump.html)
- [SQLite izvorna lekcija: `.dump`](../../sqlite_for_beginners/01_some_basic_sql_commands/03_sqlite_dump_command.md)
- [Prethodna lekcija: često korišćene `psql` meta-komande](./02_commonly_used_psql_meta_commands.md)
- [PostgreSQL CLI vežbe](../playground/cli/README.md)
