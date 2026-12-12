# 13/02 — Predaja zdrave PostgreSQL baze

## Cilj i obuhvat

Ova lekcija je PostgreSQL par SQLite capstone lekcije [13/02 — Predaja zdrave baze](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md). Njen prateći [transkript](../../sqlite_for_beginners/transcripts/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database_transcript.txt), [brief projekta](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_brief.txt), izvorni [SQL za terminal](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/6%20Capstone%20and%20wrap-up/46_capstone_part2_terminal.sql), SQLite migracija [`migration_001.sql`](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/migration_001.sql) i [predložak beleške o predaji](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/3%20Projects%20and%20capstone/Capstone_handover_note_template.txt) zajedno određuju poslovno pravilo i korake koje ovde prilagođavamo PostgreSQL-u.

U ovoj etapi proverićeš izolovanu Brightwater restore kopiju, pregledaćeš plan loyalty upita, dodaćeš indeks i ažurirati statistiku, primenićeš transakcionu i verzionisanu migraciju za `customers.new_tier`, napravićeš logički backup i potvrditi da može da se obnovi. Završni [predložak za PostgreSQL predaju](./02_postgresql_handover_note_template.md) ostavlja prostor da uneseš samo rezultate koje si zaista dobio.

Lekcija koristi PostgreSQL 19 na portu `5433`. Izvorna baza `brightwater_postgresql_practice` ostaje samo za čitanje; sve trajne promene rade se isključivo u novoj bazi `brightwater_restore_handover_13_02`. Ova baza mora biti sveža restore kopija izvornog Brightwater-a, a ne baza `brightwater_restore_capstone_13_01` iz prethodne lekcije. Nije kreirana tokom pripreme ovog materijala. Ako ciljna baza već postoji, ne briši je niti pokušavaj da je pregaziš; prvo utvrdi njeno stanje, a za novu probu izaberi jedinstveno ime i uskladi ga u SQL guard-u, psql fajlu, Python konstanti i backup runner-u.

## Ishodi učenja

- Razlikovati PostgreSQL proveru dostupnosti, statističko stanje, referentni integritet, poslovne provere, fizičku proveru i proveru mogućnosti oporavka.
- Proveriti da li su odabrani server, port, baza, šema i transakcioni režim očekivani pre nego što se izvrši DDL.
- Uporediti plan loyalty upita pre i posle indeksa bez obećanja da će mali uzorak obavezno koristiti indeks.
- Dodati nullable kolonu sa `CHECK` pravilom, izračunati tierove za postojeće kupce i sačuvati stanje migracije u verzionisanoj evidenciji.
- Razumeti razliku između logičkog `pg_dump` backup-a, uspešnog restore testa i oporavka iz WAL arhive.
- Zabeležiti šta je potvrđeno, šta nije testirano i koje su odgovornosti ostale administratoru ili vlasniku aplikacije.

## 1. Bezbedan cilj i početno stanje

**Restore kopija** je nova PostgreSQL baza u koju je vraćen provereni dump izvora. Postupak za ovu lekciju prvo pravi svež dump iz `brightwater_postgresql_practice`, a zatim ga vraća u `brightwater_restore_handover_13_02`; ne koristi kopiju iz 13/01, jer ona već sadrži view iz prethodnog capstone zadatka.

Iz korena repozitorijuma napravi izvorni Brightwater backup postojećim alatom:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/13_postgresql_create_brightwater_backup.sh
```

Sačuvaj putanju do `brightwater.custom` koju je skripta ispisala. Zatim pozovi postojeći restore alat sa tom putanjom i novim ciljem:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/14_postgresql_restore_brightwater_backup.sh \
  custom \
  /apsolutna/putanja/do/brightwater.custom \
  brightwater_restore_handover_13_02
```

Restore runner proverava port i verziju servera, kreira samo novu bazu i prekida rad ako cilj već postoji. Ne dodaj `--clean`, `--drop` ili `dropdb`. Ako obnova ne uspe, sačuvaj poruku greške i koristi novo ime za sledeći pokušaj; ne uklanjaj postojeći cilj kao prečicu.

Očekivano početno stanje kursnog uzorka je 500 kupaca, 3413 porudžbina, 6826 stavki porudžbina i poslednji datum porudžbine `2026-10-31`. SQL guard proverava identitet servera i uzorak pre izmene. Ako se brojevi ne slažu, stani i proveri izvor, dump i cilj; nemoj uklanjati guard da bi migracija nastavila nad nepoznatim stanjem.

```mermaid
flowchart LR
    src["brightwater_postgresql_practice<br/>read-only izvor"] --> dump["pg_dump<br/>custom arhiva"]
    dump --> restore["Nova restore kopija<br/>brightwater_restore_handover_13_02"]
    restore --> health["Identitet i health provere"]
    health --> index["EXPLAIN, indeks i ANALYZE"]
    index --> migration["Verzionisana transakciona migracija"]
    migration --> backup["Novi pg_dump"]
    backup --> test["Restore u drugo novo ime"]
    test --> handover["Dokumentovan rezultat i ograničenja"]
```

## 2. Zdravlje baze: nekoliko različitih dokaza

PostgreSQL nema jednu SQL komandu koja je potpuni ekvivalent SQLite `PRAGMA integrity_check`. Zato health provere razdvajaju konekciju i identitet cilja, validnost constraint-a, relacione upite za siročad, procene održavanja, strukturne alate i stvarni restore test. Svaki rezultat govori samo o sloju koji je proveren.

Početna provera u [SQL fajlu lekcije](../sql/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.sql) potvrđuje naziv baze, port `5433`, PostgreSQL major verziju 19, `public` šemu i read-write režim. Sledeći upit poredi konkretan kursni snapshot:

```sql
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_read_only') AS transaction_read_only;

SELECT
    (SELECT count(*) FROM public.customers) AS customers,
    (SELECT count(*) FROM public.orders) AS orders,
    (SELECT count(*) FROM public.order_items) AS order_items,
    (SELECT max(order_date) FROM public.orders) AS latest_order_date;
```

**Referentni integritet** je usaglašenost stranog ključa sa odgovarajućim roditeljskim redom. PostgreSQL aktivan i validiran foreign key sprovodi na serveru; nema SQLite `PRAGMA foreign_keys=ON` koji mora da se uključi za svaku konekciju. Dodatni anti-join upiti i dalje mogu biti korisni kao dijagnostika, naročito za proveru postojećih podataka ili constraint-a koji su namerno dodati kao `NOT VALID`.

Ova lekcija proverava veze `orders.customer_id → customers.customer_id`, `orders.store_id → stores.store_id`, `order_items.order_id → orders.order_id` i `order_items.product_id → products.product_id`. Za poznati snapshot očekuje se nula siročadi i nijedan nevalidiran constraint na tabelama koje učestvuju u migraciji. Nula iz tih provera nije dokaz da su svi datumi, cene, statusi ili poslovne odluke ispravni.

`pg_amcheck` je zaseban PostgreSQL klijentski alat za određene strukturne provere tabela i indeksa; ne popravlja automatski nalaz i nije zamena za SQL provere ni restore test. U trenutno pripremljenom Brightwater okruženju `amcheck` nije instaliran u izvornoj bazi. Ova lekcija ne instalira ekstenziju, ne koristi `--install-missing` i ne pokreće administratorske provere nad serverovim fajlovima. Ako administrator odobri ovu proveru u drugom okruženju, zabeleži tačan alat, cilj, režim i rezultat u handover belešci.

## 3. Plan upita, indeks i statistike

Capstone iz 13/01 računa potrošnju iz `orders` i `order_items`, isključuje otkazane porudžbine i redove bez kupca, i ograničava period na poslednjih dvanaest meseci od `2026-10-31`. Pošto je `order_date` tipa `date`, raspon je poluotvoren: `2025-10-31` je uključen, a dan posle kraja, `2026-11-01`, isključen.

Za provereni PostgreSQL snapshot plan pre novog indeksa bio je `HashAggregate` iznad `Hash Join`, sa sekvencijalnim čitanjem tabela `orders` i `order_items`. To je činjenica o trenutnom malom uzorku, a ne dokaz da nedostaje indeks: čitanje nekoliko hiljada redova može biti jeftinije od praćenja indeksa i dodatnog čitanja heap stranica.

Šema već sadrži indeks `ix_orders_customer_id`, a primarni ključ `order_items_pkey(order_id, line_no)` počinje sa `order_id` i već podržava spajanje stavki sa porudžbinama. Zato se ne kopira mehanički SQLite indeks `(customer_id, order_date)` niti se dodaje još jedan indeks nad `order_items.order_id`. Predloženi PostgreSQL indeks `ix_orders_order_date_customer_id(order_date, customer_id)` počinje datumom, jer je raspon datuma selektivni uslov ovog konkretnog upita; drugi ključ vraća kupca koji se grupiše.

Plan proveri pre i posle migracije pomoću `EXPLAIN (COSTS OFF)`. **Planer upita** procenjuje trošak mogućih planova na osnovu statistika, selektivnosti i konfiguracije. Posle migracije i kreiranja indeksa može i dalje izabrati sekvencijalno čitanje, što je očekivano za mali Brightwater uzorak i nije neuspeh migracije. Nemoj tvrditi da je indeks ubrzao upit samo zato što je kreiran; poredi plan, stvarno opterećenje i trošak održavanja indeksa na odgovarajućoj količini podataka.

Migracija pokreće `ANALYZE public.orders`, koji osvežava uzorkovane statistike što ih planer koristi. `ANALYZE` ne proverava fizički integritet i nije backup. U produkciji proceni veličinu tabele, učestalost upita i raspodelu podataka pre nego što zadržiš indeks. `CREATE INDEX CONCURRENTLY` može smanjiti blokiranje upisa na velikoj aktivnoj tabeli, ali ne može da se izvrši unutar standardne transakcije; ovde se običan `CREATE INDEX` koristi zato što je cilj izolovana restore kopija i ceo capstone korak treba da bude transakcioni.

## 4. Verziona migracija 13_02_001

PostgreSQL nema SQLite `PRAGMA user_version`. Ova samostalna psql/SQLAlchemy vežba zato koristi malu tabelu `public.course_migration_history` sa jedinstvenim `version`, opisom i vremenom primene. Ta tabela daje vidljiv guard za jednu ručno napisanu kursnu SQL migraciju; ona nije zamena za Alembic u aplikaciji. Alembic revizije, revision chain i `alembic_version` već su obrađeni u [oblasti 12/06 — Migracije](../12_postgresql_administration_UPDATED/06_postgresql_schema_and_data_migrations.md).

Verzionisana migracija [`1302_0001_add_customer_new_tier.sql`](../sql/13_capstone_and_wrap_up_UPDATED/migrations/1302_0001_add_customer_new_tier.sql) proverava da verzija `13_02_001` još nije upisana, da kolona `new_tier` nije već napravljena bez evidencije i da namenski indeks ne postoji bez migracije. Zatim u istoj transakciji pravi indeks, osvežava statistiku, pravi ili ažurira loyalty view, dodaje kolonu i constraint, popunjava redove koji imaju predlog i upisuje verziju tek kada postuslovi prođu.

```sql
ALTER TABLE public.customers
    ADD COLUMN new_tier text,
    ADD CONSTRAINT customers_new_tier_check
        CHECK (
            new_tier IS NULL
            OR new_tier IN ('Gold', 'Silver', 'Bronze')
        );

UPDATE public.customers AS c
SET new_tier = v.new_tier
FROM public.v_loyalty_proposal AS v
WHERE v.customer_id = c.customer_id;
```

Kolona je namerno nullable: `v_loyalty_proposal` obuhvata samo kupce sa kvalifikovanom prodajom u prozoru, pa 27 od ukupno 500 kupaca nema novi predlog i ostaje `NULL`. PostgreSQL `CHECK` constraint odbacuje `FALSE`, ali prihvata `TRUE` i `UNKNOWN`; zato je izraz `new_tier IN (...)` sam po sebi kompatibilan sa `NULL`. U skripti je `IS NULL` naveden eksplicitno da se poslovna namera vidi i čitaocu i budućem održavaocu.

Očekivani rezultat za trenutni uzorak je 359 Bronze, 103 Silver, 11 Gold i 27 `NULL` vrednosti; loyalty view ima 473 reda, dok broj kupaca ostaje 500. `Returned` porudžbine se tretiraju kao u delu 13/01, a pragovi ostaju Gold ≥ 4000 i Silver ≥ 1500. Migracija **ne menja** postojeći `loyalty_tier`; `new_tier` je predlog koji vlasnik poslovnog pravila tek treba da odobri.

`ALTER TABLE`, `CREATE INDEX` i backfill su u transakciji. Ako guard ili postuslov prijavi grešku, psql `ON_ERROR_STOP` prekida tok i konekcija vraća nezavršenu transakciju; SQLAlchemy `engine.begin()` radi isto kada se izuzetak ne uhvati. Drugo pokretanje migracije mora da se zaustavi na verzionom guard-u. Nemoj ukloniti guard, obrisati migration history ili ručno označiti verziju kao uspešnu da bi se greška zaobišla.

## 5. Backup, restore i WAL

PostgreSQL baza je deo serverskog klastera; nemoj ručno kopirati aktivne datoteke iz direktorijuma PostgreSQL servera. `pg_dump --format=custom` pravi logičku arhivu odabrane baze, `pg_restore --list` čita njen sadržaj, a `pg_restore` vraća arhivu u novu bazu. Nijedna od tih provera sama ne dokazuje da je ceo tok oporavka uspeo; potvrda zahteva stvarni restore i upite nad obnovljenom bazom.

Izolovani handover cilj backup-uje poseban alat [`24_postgresql_create_capstone_handover_backup.sh`](../playground/cli/24_postgresql_create_capstone_handover_backup.sh). Pokreni ga jednom pre izmene i ponovo nakon uspešne migracije:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/24_postgresql_create_capstone_handover_backup.sh \
  before_migration

# Posle uspešne migracije:
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/24_postgresql_create_capstone_handover_backup.sh \
  after_migration
```

Runner prihvata samo ta dva opisa, potvrđuje cilj `brightwater_restore_handover_13_02` na portu `5433` i PostgreSQL-u 19, pravi jedinstven direktorijum pod ignorisanim `playground/backups/13_02/`, pravi custom arhivu, pregleda je pomoću `pg_restore --list`, izračunava checksum i dodaje `COMPLETE` tek kada prethodni koraci uspeju. Backup-i mogu sadržati sve redove baze: tretiraj ih kao osetljive, nemoj ih dodavati u Git niti deliti. Direktorijum bez `COMPLETE` nije potvrđen backup.

Za restore test prosledi putanju do `brightwater.custom` iz `after_migration` direktorijuma postojećem restore alatu oblasti 12 i izaberi potpuno novo ime:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/14_postgresql_restore_brightwater_backup.sh \
  custom \
  /apsolutna/putanja/do/after_migration/brightwater.custom \
  brightwater_restore_handover_13_02_restore_check
```

Zatim pokreni read-only [handover verifikaciju](../sql/13_capstone_and_wrap_up_UPDATED/03_postgresql_handover_verification.sql) nad novom restore bazom:

```bash
psql -X \
  -h /var/run/postgresql \
  -p 5433 \
  -d brightwater_restore_handover_13_02_restore_check \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/13_capstone_and_wrap_up_UPDATED/03_postgresql_handover_verification.sql
```

Očekuje se da se poklapaju početni brojevi redova, migration history, tier brojevi, loyalty view, constraint i indeks. Restore alat ne briše cilj ako već postoji; ako postoji, sačuvaj ga i izaberi drugo ime. `pg_restore --list` i checksum potvrđuju čitljivost arhive i nepromenjenost fajla, dok restore test proverava da sadržaj može ponovo da se učita.

**WAL** (_Write-Ahead Log_) beleži izmene pre upisa odgovarajućih stranica podataka. SQLite `PRAGMA journal_mode=WAL` i PostgreSQL WAL nisu ista postavka niti se podešavaju na isti način: PostgreSQL WAL je serverski mehanizam, a `wal_level`, `archive_mode` i arhiviranje važe za klaster i traže administratorski plan. Read-only provera trenutnog kursnog klastera pokazala je `wal_level=replica`, `archive_mode=off` i `synchronous_commit=on`; zabeleži stvarne vrednosti iz svog okruženja. `archive_mode=off` znači da ova vežba ne potvrđuje WAL arhiviranje niti PITR (_Point-in-Time Recovery_). `pg_dump` backup/restore test nije PITR test i ne opravdava samostalnu izmenu serverove konfiguracije.

## 6. Beleška za predaju

Popuni [predložak za PostgreSQL predaju](./02_postgresql_handover_note_template.md) tek nakon što izvršiš vežbu. U njemu zabeleži cilj i verziju servera, stvarne rezultate health provera, primenjenu migraciju, indeks i plan, putanje do backup-a, checksum/restore ishod i WAL postavke. Polja koja nisi proverio ostavi označena kao „nije provereno”; nemoj ih popunjavati pretpostavkama.

Predaja treba da razlikuje potvrđene činjenice od nerešenih ograničenja. Ova vežba ne testira oporavak celog klastera, WAL archiving, PITR, aplikacioni smoke test ili autorizaciju korisničkih rola. Ako su potrebni za stvarnu produkciju, moraju biti deo zasebnog administratorskog i aplikacionog plana, a ne zaključak izveden iz uspešnog SQL upita.

## 7. SQLAlchemy 2.0 Core

Python primer [`02_postgresql_healthy_database_handover.py`](../sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.py) koristi SQLAlchemy 2.0 Core `Connection`, `text()` i `engine.begin()` i učitava imenovane `-- @block` SQL sekcije iz istih fajlova koje koristi psql. Pre DDL-a proverava ciljnu bazu, port, PostgreSQL major verziju i read-write stanje. Potom proverava početne brojeve i FK rezultate, izvršava istu verzionisanu migraciju i odbacuje transakciju ako bilo koja provera ili očekivani rezultat ne odgovara.

Primer namerno ne koristi postojeći read-only `SessionLocal`, ne poziva `Base.metadata.create_all()` i ne menja ORM modele koji opisuju originalnu šemu. Takođe ne pokreće `pg_dump` iz Python-a: backup i restore su PostgreSQL administrativni alati i rade se shell alatima iz prethodnog odeljka. Za stvarni SQLAlchemy aplikacioni projekat koristi Alembic revizije i konfiguraciju tajni van repozitorijuma, a ne kopiraj kursni migration ledger kao univerzalni deployment sistem.

## 8. Pokretanje i samostalne vežbe

Najpre napravi svežu restore kopiju i safety backup. Zatim iz korена repozitorijuma pokreni ceo [psql ulazni fajl](../playground/cli/23_postgresql_brightwater_healthy_handover.txt):

```bash
psql -X \
  -h /var/run/postgresql \
  -p 5433 \
  -d postgres \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/23_postgresql_brightwater_healthy_handover.txt
```

Izaberi ili psql tok ili SQLAlchemy tok za primenu migracije; nemoj pokretati oba redom nad istom kopijom, jer drugi tok treba ispravno da odbije već primenjenu verziju. SQLAlchemy primer pokreni iz korена repozitorijuma nakon što postoji restore cilj:

```bash
.venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_postgresql_healthy_database_handover.py
```

Read-only preflight i verifikacioni SQL blokovi mogu se pokretati kroz **Run Selected Query** uz proverenu konekciju na restore kopiju. Nemoj izvršavati migracione blokove jedan po jedan: pokreni ceo psql fajl da `ON_ERROR_STOP`, target guard i jedna transakcija obuhvate indeks, migraciju i postuslove. SQLAlchemy primer je zasebna alternativa. Posle uspešnog toka napravi `after_migration` backup, restore-uj ga u drugu novu bazu i pokreni handover verifikaciju.

1. Zašto validan foreign key i nula siročadi ne dokazuju fizički integritet celog PostgreSQL klastera?
2. Zašto je novi indeks zapisan kao `(order_date, customer_id)` i zašto mali uzorak može i posle toga koristiti sekvencijalno čitanje?
3. Koja je razlika između `CREATE INDEX` u izolovanoj transakciji i `CREATE INDEX CONCURRENTLY` nad velikom aktivnom tabelom?
4. Zašto 27 kupaca ostaje `NULL`, i zašto migracija ne prepisuje `loyalty_tier`?
5. Šta tačno dokazuje `pg_restore --list`, a šta tek uspešan restore u novu bazu?
6. Zašto se `archive_mode=off` mora navesti kao ograničenje kada se opisuje PITR spremnost?
7. Pokreni migraciju još jednom u istoj testnoj kopiji. Zapiši guard grešku i objasni zašto nijednu migracionu evidenciju ne treba ručno brisati da bi se komanda „progurala”.

## Sažetak

- Brightwater izvor se čita; DDL i DML ciljaju isključivo svežu `brightwater_restore_handover_13_02` kopiju.
- PostgreSQL health provere su slojevite; nijedna pojedinačna SQL provera ne zamenjuje strukturnu proveru, backup ili restore test.
- Loyalty upit već ima indeks na `orders.customer_id` i primarni ključ koji podržava `order_items.order_id`; novi indeks počinje datumom, a njegov stvarni plan treba proveriti umesto unapred obećati.
- Migracija 13_02_001 je verzionisana, transakciona, ima guard i ostavlja 27 kupaca bez predloga kao `NULL`.
- `pg_dump` je logički backup jedne baze; jedino restore test u drugoj novoj bazi dokazuje da se taj dump može obnoviti.
- WAL arhiviranje i PITR nisu potvrđeni ovom vežbom; trenutni `archive_mode=off` mora ostati vidljiv u belešci.

## Zvanična dokumentacija

- [PostgreSQL 19 — `CREATE INDEX`](https://www.postgresql.org/docs/19/sql-createindex.html)
- [PostgreSQL 19 — `ANALYZE`](https://www.postgresql.org/docs/19/sql-analyze.html)
- [PostgreSQL 19 — `ALTER TABLE`](https://www.postgresql.org/docs/19/sql-altertable.html)
- [PostgreSQL 19 — `CHECK` ograničenja](https://www.postgresql.org/docs/19/ddl-constraints.html)
- [PostgreSQL 19 — `pg_dump`](https://www.postgresql.org/docs/19/app-pgdump.html)
- [PostgreSQL 19 — `pg_restore`](https://www.postgresql.org/docs/19/app-pgrestore.html)
- [PostgreSQL 19 — WAL arhiviranje i PITR](https://www.postgresql.org/docs/19/continuous-archiving.html)
- [PostgreSQL 19 — `amcheck`](https://www.postgresql.org/docs/19/amcheck.html)
- [Alembic — tutorial](https://alembic.sqlalchemy.org/en/latest/tutorial.html)
- [SQLAlchemy 2.0 — Core Connections i transakcije](https://docs.sqlalchemy.org/en/20/core/connections.html)
