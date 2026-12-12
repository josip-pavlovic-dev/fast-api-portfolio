# 02 — Automatizacija izveštaja i pokretanje sačuvanih SQL skripti

Ova lekcija je PostgreSQL par SQLite lekcije [12/02 — Automatizacija izveštaja i pokretanje sačuvanih SQL skripti](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md). Umesto ponavljanja ručnih koraka, sačuvaćemo četiri obična SQL upita, pokrenuti ih kroz `psql`, izvesti rezultate u CSV i demonstrirati kako se isti postupak može pozvati iz shell skripte ili SQLAlchemy 2.0.

Prethodna lekcija: [12/01 — Uvoz i izvoz CSV/JSON podataka](./01_postgresql_import_and_export_csv_and_json.md). Sledeća lekcija: [12/03 — Rezervna kopija i obnavljanje PostgreSQL baze](./README.md).

Za ovu vežbu Brightwater se koristi samo za čitanje na PostgreSQL 19 portu `5433`. SQL upiti su read-only, a `psql` izlazi se zapisuju u posebnu lokalnu fasciklu pod `playground/exports/`; shell runner za svako pokretanje pravi novi UTC podfolder umesto da prepisuje starije izveštaje.

## Ciljevi lekcije

- Razlikovati sačuvanu SQL skriptu od `psql` meta-komandi i shell komande koja tu skriptu pokreće.
- Pokrenuti iste SQL fajlove iz `psql` prompta sa `\i` i iz terminala sa `-f`.
- Automatizovati izvoz nekoliko izveštaja uz eksplicitnu bazu, port, CSV format i obradu grešaka.
- Izračunati sedmodnevni period bez fiksnog datuma i sa jasnom inkluzivnom/ekskluzivnom granicom.
- Obezbediti da svi delovi jednog sedmičnog izveštaja čitaju isti PostgreSQL snapshot.
- Razumeti ograničenja automatizovanog izlaza, kodove izlaza procesa, logovanje i raspoređivače kao što su `cron` i Windows Task Scheduler.
- Pokrenuti ista sačuvana SQL pitanja kroz SQLAlchemy 2.0 bez zaobilaženja read-only Brightwater konekcije.

## 1. Sačuvani SQL i automatizacija

SQL skripta je tekstualni fajl sa jednom ili više SQL naredbi; ona čuva logiku izveštaja tako da se upit može ponovo pokrenuti, pregledati u Git-u i koristiti iz više alata. U PostgreSQL-u sadržaj `.sql` fajla može da bude običan SQL, dok su komande koje počinju sa `\`, kao `\i`, `\o` i `\pset`, meta-komande klijenta `psql`, a ne naredbe koje razume server.

Automatizacija je širi tok u kojem se unapred određen raspored koraka pokreće jednom komandom ili raspoređivačem operativnog sistema: bira se ciljna baza, izvršava se SQL, čuvaju se rezultati, beleži se uspeh ili greška, a zatim se proces završava odgovarajućim statusom. SQL skripta nije sama po sebi cron zadatak niti rezervna kopija baze; ona je ponovljiv deo tog toka.

```mermaid
flowchart LR
    A["Ručna komanda ili cron"] --> B["Bash runner"]
    B --> C["psql -f"]
    C --> D["Sačuvani SQL upiti"]
    D --> E["Brightwater<br/>read-only"]
    E --> F["CSV izveštaji"]
    C --> G{"psql exit status"}
    G -->|0| H["COMPLETE oznaka"]
    G -->|ne-nula| I["Greška; nema COMPLETE oznake"]
```

Kompletan primer sadrži četiri odvojena izveštaja: sedmodnevnu prodaju nakon popusta, broj porudžbina po kanalu, pet proizvoda sa najviše prodatih jedinica i aktuelni spisak obustavljenih proizvoda. Četiri rezultata imaju različite kolone i zato se čuvaju u četiri CSV fajla, umesto da se spoje u jedan CSV čiji se zaglavlje menja između sekcija.

## 2. Pokretanje sačuvanog SQL fajla kroz `psql`

`psql` može da pročita SQL naredbe iz fajla pomoću `-f`:

```bash
psql -X \
  -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql \
  -p 5433 \
  -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/02_weekly_revenue.sql
```

Opcija `-f` navodi ulazni fajl, a `-d`, `-h` i `-p` eksplicitno određuju bazu, Unix socket i port. U ovom kursnom okruženju port `5433` je PostgreSQL 19; port `5432` je drugi klaster i ne treba ga koristiti za ovu vežbu. `-X` sprečava da korisnički `~/.psqlrc` promeni ponašanje automatizovanog poziva.

Opcija `-v ON_ERROR_STOP=1` kaže `psql`-u da prekine batch pri prvoj SQL grešci i da vrati nenulti status procesa. Nenulti status mogu da provere shell skripta, cron ili CI zadatak; zato je on bitniji od poruke „završeno” koju bi skripta mogla da ispiše nakon greške.

U interaktivnom `psql` promptu isti SQL fajl pokreće se sa:

```text
\i fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/02_weekly_revenue.sql
```

Putanje u primerima su relativne prema trenutnom direktorijumu `psql` procesa. Shell runner se zato prvo postavlja u koren repozitorijuma. Ako se fajl pokreće iz drugog direktorijuma, koristi odgovarajuću apsolutnu putanju.

## 3. Definisanje poslednjih sedam dana

SQLite izvorni primer koristi najnoviji datum iz radne Brightwater kopije kao sidro, umesto sistemskog „danas”. Isti pristup je koristan za statičan kursni uzorak: provereni PostgreSQL podaci imaju poslednju porudžbinu `2026-10-31`, pa se sedam kalendarskih dana obuhvata od `2026-10-25` do zaključno `2026-10-31`.

Sačuvani upiti računaju granice jednom CTE sekvencom:

```sql
WITH latest_order AS (
    SELECT MAX(order_date) AS latest_order_date
    FROM orders
),
report_window AS (
    SELECT
        latest_order_date - 6 AS period_start_date,
        latest_order_date AS period_end_date,
        latest_order_date + 1 AS period_end_exclusive
    FROM latest_order
)
```

`DATE - integer` u PostgreSQL-u daje datum pomeren za odgovarajući broj kalendarskih dana, pa `latest_order_date - 6` uključuje ukupno sedam datuma kada se koristi sa `>=`, a `latest_order_date + 1` je isključiva gornja granica. Taj poluotvoreni opseg (`>= početak` i `< kraj`) je pouzdan obrazac i kada kolona kasnije postane timestamp; izbegava ručno izmišljanje vrednosti kao što je `23:59:59`.

Sidro `MAX(order_date)` je namerno izabrano zbog nepromenljivog kursnog uzorka, čiji podaci staju 31. oktobra. Za izveštaj uživo najčešće želiš period vezan za `CURRENT_DATE`, a ne za poslednji red u tabeli. Ako je učitavanje podataka zastalo, `MAX(order_date)` pomera izveštaj unazad i može sakriti zastarelost; produkcioni posao treba da prati svežinu podataka odvojeno i da prijavi neočekivano star poslednji datum.

`CURRENT_DATE` koristi vremensku zonu sesije za određivanje datuma. Kada je raspored vezan za poslovni dan, odredi željenu vremensku zonu i granicu dana u specifikaciji zadatka; za timestamp kolone posebno razmotri `timestamptz` i eksplicitnu konverziju vremenske zone.

## 4. Četiri sačuvana izveštaja

### 4.1 Prihod nakon popusta

[02_weekly_revenue.sql](../sql/12_postgresql_administration_UPDATED/02_weekly_revenue.sql) spaja `orders` i `order_items`, sabira `quantity * unit_price * (1 - discount)` i zaokružuje rezultat na dve decimale. Upit isključuje status `Cancelled`, ali ne oduzima povraćaje, poreze, dostavu niti druge finansijske korekcije; naziv „prodaja nakon popusta” precizniji je od tvrdnje da je to računovodstveni neto prihod.

Rezultat uključuje početni i završni datum perioda, broj uključenih porudžbina i iznos prodaje nakon popusta. `COUNT(DISTINCT order_id)` je potreban jer JOIN sa stavkama pravi više redova za jednu porudžbinu; običan `COUNT(*)` bi u toj agregaciji brojao stavke, a ne porudžbine. `COALESCE(..., 0.00::numeric)` vraća nulu ako u periodu nema prihvatljivih stavki, ali ostali izveštaji i dalje mogu imati nula redova.

### 4.2 Broj porudžbina po kanalu

[02_weekly_orders_by_channel.sql](../sql/12_postgresql_administration_UPDATED/02_weekly_orders_by_channel.sql) grupiše iste sedmodnevne porudžbine po `channel`. PostgreSQL varijanta primenjuje isti `status <> 'Cancelled'` kriterijum kao izveštaj prodaje, pa zbir po kanalima odgovara broju porudžbina koje su uključene u poslovni izveštaj.

SQLite demonstraciona skripta broji sve statuse u svom drugom upitu, pa u slučaju otkazanih porudžbina taj broj nije nužno uporediv sa iznosom prihoda. U PostgreSQL primeru je razlika namerno uklonjena; kada poslovno pravilo zaista zahteva da se otkazane porudžbine broje po kanalu, naziv kolone i dokumentacija treba da kažu da je to ukupan broj bez obzira na status.

### 4.3 Pet proizvoda sa najviše prodatih jedinica

[02_weekly_top_products.sql](../sql/12_postgresql_administration_UPDATED/02_weekly_top_products.sql) sabira količine za svaku kombinaciju proizvoda i imena, uz isti datum i status filter. Sortiranje po `units DESC`, pa po nazivu i ID-u proizvoda, daje stabilan rezultat i kada više proizvoda ima isti broj jedinica ili isto ime. Ovo je rangiranje po komadima, a ne po prihodu.

### 4.4 Proizvodi koji su obustavljeni

[02_discontinued_products.sql](../sql/12_postgresql_administration_UPDATED/02_discontinued_products.sql) je zaseban trenutni pregled proizvoda za koje je PostgreSQL Boolean kolona `discontinued` jednaka `TRUE`. `IS TRUE` jasno izražava Boolean uslov; sortiranje po nazivu i ID-u daje ponovljiv CSV redosled. Ovaj spisak nije istorijski sedmodnevni izveštaj, već stanje kataloga u trenutku izvršavanja.

## 5. Jedan CSV rezultat po fajlu

U `psql`-u `\pset format csv` menja prikaz izlaznih tabela u CSV, a `\pset footer off` uklanja završni tekst `(n rows)`, koji nije CSV red. `\o putanja` preusmerava izlaz upita u lokalni fajl; `\o` bez putanje vraća izlaz na terminal. CLI fajlovi podešavaju CSV format, pa koriste `\i` da učitaju sačuvane `.sql` upite jedan po jedan.

CSV zaglavlje se generiše iz naziva kolona rezultata. Svaki od četiri izveštaja dobija zaseban fajl sa tačno jednim stabilnim zaglavljem, što olakšava otvaranje u spreadsheet-u i automatsku dalju obradu. Prazan rezultat pojedinačnog upita može i dalje da proizvede validan CSV koji sadrži samo zaglavlje. Sedmični izveštaji, međutim, zahtevaju bar jednu porudžbinu u tabeli `orders` da bi utvrdili datumsko sidro; ako je tabela prazna, `psql` prijavljuje grešku i vraća nenulti status pre nego što napravi izveštaje.

Prvi CLI primer je [11_postgresql_weekly_report.txt](../playground/cli/11_postgresql_weekly_report.txt), a drugi [12_postgresql_discontinued_products.txt](../playground/cli/12_postgresql_discontinued_products.txt). Oni se pokreću kroz `psql`; nisu Bash fajlovi niti obične SQL skripte. `\o` i `\i` su klijentske komande, dok se sadržaj `.sql` upita šalje PostgreSQL serveru.

## 6. Doslednost i bezbednost jednog pokretanja

Sedmični CLI izveštaj izvršava tri upita u jednoj transakciji `REPEATABLE READ READ ONLY`. `READ ONLY` ograničava transakciju na čitanje, dok `REPEATABLE READ` daje isti MVCC snapshot za sva tri izveštaja čak i ako se drugi korisnik u međuvremenu poveže i unese novu porudžbinu. To sprečava da revenue i channel fajlovi u istom paketu koriste različit presek podataka.

Pre izrade CSV fajlova psql skripta proverava da `orders` ima bar jedan datum. Ako je baza prazna, ne proizvodi prividno uspešan sedmodnevni izveštaj; komanda prekida izvršavanje nenultim statusom. Skripta koristi `\set ON_ERROR_STOP on`, a spoljašnji poziv dodatno prosleđuje `-v ON_ERROR_STOP=1`.

Bash runner koristi `set -euo pipefail`, proverava propuste komandi, pravi nov UTC izlazni direktorijum i postavlja `umask 077` tako da fajlovi nisu javno čitljivi drugim lokalnim korisnicima. Nakon uspešnog završetka oba `psql` fajla kreira marker `COMPLETE`. Ako izvršavanje padne, proces se završava greškom i marker ne postoji; eventualne delimične fajlove u direktorijumu bez markera ne treba isporučiti kao kompletan izveštaj.

`COMPLETE` je marker uspešnog procesa, ne potpis, checksum ni rezervna kopija. Pre slanja ili daljeg uvoza izveštaja proveri ciljnu bazu, datum perioda, veličinu fajlova i očekivani broj redova; ako se podaci smatraju poverljivim, ograniči i pristup direktorijumu i logovima.

## 7. Ručno, terminalski i zakazano pokretanje

Iz korena repozitorijuma pokreni obe `psql` vežbe kroz runner:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/run_brightwater_reports.sh
```

Runner se može pokrenuti ručno, iz `cron`-a ili iz drugog raspoređivača. On pronalazi koren repozitorijuma na osnovu svoje lokacije, uspostavlja eksplicitnu konekciju sa `brightwater_postgresql_practice` na portu `5433` i čuva izveštaje pod:

```text
fast-api-course-my-work/postgresql_for_beginners/playground/exports/12_02_cli/<UTC timestamp>/
```

Očekivani fajlovi su `weekly_revenue.csv`, `weekly_orders_by_channel.csv`, `weekly_top_products.csv`, `discontinued_products.csv` i `COMPLETE`. Svako pokretanje dobija nov UTC direktorijum sa slučajnim sufiksom, tako da ni istovremena pokretanja ne prepisuju jedna drugo.

Na Linux sistemu se sedmični raspored može dodati preko `crontab -e`, na primer:

```cron
0 7 * * 1 /usr/bin/bash /apsolutna/putanja/do/fast-api-portfolio/fast-api-course-my-work/postgresql_for_beginners/playground/cli/run_brightwater_reports.sh
```

Ovaj primer pokreće runner svakog ponedeljka u 07:00 prema vremenskoj zoni cron servisa. Putanju zameni stvarnom putanjom, obezbedi da `psql` bude u `PATH`-u koji cron koristi i odluči gde se čuvaju cron logovi. Cron često ima manji `PATH` nego interaktivni terminal i izvršava zadatak pod određenim sistemskim korisnikom; PostgreSQL `peer` autentifikacija zato radi samo kada se poklapa OS korisnik i PostgreSQL rola.

U ovom kursnom WSL okruženju servis i raspoređivač moraju biti pokrenuti kada zadatak treba da se izvrši; WSL instanca koja je ugašena ne izvršava cron. Windows Task Scheduler može da pokrene `wsl.exe` i pozove isti Bash runner, ali konfiguraciju zadatka, korisnika i radnu putanju treba zasebno proveriti. Lekcija ne kreira niti aktivira raspored na računaru.

Ne ugrađuj lozinke u `.sh`, `.txt`, `.sql`, crontab ili Git. U lokalnom Linux okruženju preferiraj `peer` autentifikaciju; za password-based vezu koristi odgovarajuće zaštićen `.pgpass` fajl i odgovarajuća prava pristupa.

## 8. SQLAlchemy 2.0 i sačuvani SQL

[SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/02_automate_reports_and_run_saved_sql.py) čita iste četiri `.sql` datoteke pomoću `Path.read_text()` i izvršava svaku kroz `Session.execute(text(...))`. Tako upit nije dupliran u Python-u; SQL fajlovi ostaju jedino mesto na kojem se uređuje logika reporta.

Brightwater `SessionLocal` engine je konfigurisan sa `default_transaction_read_only=on`. Primer na početku transakcije dodatno postavlja `REPEATABLE READ READ ONLY`, zatim proverava bazu, port, read-only režim i postojanje poslednjeg datuma pre izvršavanja sačuvanih upita. Rezultati se pretvaraju u CSV preko standardnog Python `csv.DictWriter`-a; `Decimal` vrednosti se serijalizuju bez ručne konverzije u binarni `float`.

Python fajl pravi zaseban vremenski označen izlazni folder i zapisuje `COMPLETE` tek kada su svi upiti i svi CSV zapisi uspešni. Izuzeci se ne gutaju: kod greške proces se završava neuspešno i raspoređivač može da je evidentira. Primer ne zahteva novu zavisnost, ne koristi `Base.metadata.create_all()` i ne menja podatke ni šemu.

## 9. PostgreSQL i SQLite razlike

| Zadatak                          | SQLite CLI                                         | PostgreSQL                                               |
| -------------------------------- | -------------------------------------------------- | -------------------------------------------------------- |
| Učitavanje sačuvanog fajla       | `.read report.txt`                                 | `psql -f report.sql` ili `\i report.sql`                 |
| Zaustavljanje batch-a pri grešci | `.bail on`                                         | `-v ON_ERROR_STOP=1` ili `\set ON_ERROR_STOP on`         |
| CSV izlaz                        | `.mode csv`, `.headers on`, `.output`              | `\pset format csv`, `\pset footer off`, `\o` ili `\copy` |
| Današnji datum                   | `date('now')`                                      | `CURRENT_DATE`, u vremenskoj zoni sesije                 |
| Kursni dinamički datum           | `MAX(order_date)` sa SQLite `date()` modifikatorom | CTE sa `MAX(order_date)` i PostgreSQL `date - integer`   |
| Automatizacija                   | shell/Task Scheduler pokreće `sqlite3`             | shell/Task Scheduler pokreće `psql` ili Python proces    |
| Read-only režim                  | `sqlite3 -readonly`                                | read-only rola/konekcija/transakcija                     |

`psql -f` nije ekvivalent SQLite `.read` po sintaksi: oba pokreću sačuvane komande, ali `.read` je SQLite dot-komanda, `-f` je opcija programa `psql`, a `\i` je `psql` meta-komanda. PostgreSQL serverski `COPY` nije potreban za ove izveštaje; izlazne fajlove pravi lokalni `psql` proces.

## 10. Vežbe i samoprovera

1. Pokreni [SQL izveštaj o prihodu](../sql/12_postgresql_administration_UPDATED/02_weekly_revenue.sql) direktno preko `psql -f` i proveri da se period računa prema `MAX(order_date)`, a ne prema hardkodovanom datumu.
2. Pokreni [sedmični CLI report](../playground/cli/11_postgresql_weekly_report.txt) kao deo runner-a i proveri da sva tri CSV fajla imaju stabilno zaglavlje i isti period.
3. Pokreni [stock check](../playground/cli/12_postgresql_discontinued_products.txt) i proveri da je `discontinued` poređen kao Boolean `TRUE`, a ne kao SQLite ceo broj `1`.
4. Pokreni [Bash runner](../playground/cli/run_brightwater_reports.sh), proveri `COMPLETE` i četiri CSV fajla, zatim izračunaj broj njihovih redova podataka. Nemoj uređivati ili brisati druge postojeće izlazne foldere.
5. Pokreni [SQLAlchemy verziju](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/02_automate_reports_and_run_saved_sql.py) iz korena repozitorijuma i uporedi datumske granice i broj redova sa `psql` verzijom.
6. U kopiji SQL fajla privremeno uvedi sintaksnu grešku, pokreni ga sa `-v ON_ERROR_STOP=1` i proveri da proces vraća nenulti status. Ne menjaj verzionisane izvorne fajlove radi ove namerne greške.

Samoprovera: Zašto se tri sedmična upita pokreću u jednoj `REPEATABLE READ READ ONLY` transakciji? Zašto je `COUNT(DISTINCT order_id)` potreban kada se prihod računa kroz JOIN sa stavkama? Po čemu se `MAX(order_date)` razlikuje od `CURRENT_DATE` u živom sistemu? Šta `COMPLETE` marker potvrđuje, a šta ne potvrđuje? Kako cron može da koristi drugačiji `PATH` i PostgreSQL identitet od tvog terminala?
