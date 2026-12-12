# 13/03 — Sledeći koraci i završni pregled PostgreSQL kursa

## Cilj lekcije

Čestitam — završio si PostgreSQL kurs i završni Brightwater capstone. Ova lekcija ne uvodi novu SQL sintaksu niti novu administrativnu proceduru; ona povezuje znanje iz kursa sa samostalnim projektom, GitHub portfoliom, SQLAlchemy 2.0, FastAPI-jem i izveštavanjem.

Prethodni korak je [13/02 — Predaja zdrave PostgreSQL baze](./02_postgresql_healthy_database_handover.md), a SQLite završni pregled koji je poslužio kao osnova nalazi se u [lekciji 13/03](../../sqlite_for_beginners/13_capstone_and_wrap_up_UPDATED/03_next_steps.md) i njenom [transkriptu](../../sqlite_for_beginners/transcripts/13_capstone_and_wrap_up_UPDATED/03_next_steps_transcript.txt).

Glavni materijali PostgreSQL kursa završeni su ovom lekcijom. Dalja pitanja o PostgreSQL kursu beležićemo kao pitanje i detaljan odgovor u [pitanja_i_odgovori_postgresql/](../pitanja_i_odgovori_postgresql/); nova poglavlja i prateće kursne SQL, CLI ili SQLAlchemy vežbe nisu deo sledećeg koraka.

Ova završna lekcija je orijentaciona: nema zasebnu izmenljivu bazu, CLI skriptu ni novu SQLAlchemy vežbu. Za proveru koristi već pripremljene, read-only projekte iz kursa; trajne promene ostaju ograničene na namenske restore kopije i probne baze koje opisuju konkretne lekcije.

## Ishodi učenja

- Sažeti šta si naučio o prenosivom SQL-u, PostgreSQL-u kao serveru i operativnom radu sa bazom.
- Proveriti rezultate upita brojem redova, graničnim vrednostima i poznatim primerima umesto oslanjanja na izgled SQL-a.
- Pretvoriti projekte i capstone u razumljiv portfolio koji navodi poslovno pravilo, način pokretanja, nalaze i ograničenja.
- Koristiti AI kao pomoćnika za pitanja i proveru, a ne kao zamenu za samostalno pisanje, izvršavanje i tumačenje upita.
- Izabrati naredni mali projekat i povezati PostgreSQL sa SQLAlchemy 2.0, FastAPI-jem ili reporting alatom.
- Sačuvati podatke, pristupne tajne i baze u skladu sa pravilima izvora, licence i radnog okruženja.

## 1. Šta si sada naučio

Brightwater i Chinook nisu bili samo skupovi tabela za vežbanje operatora. Kroz kurs si radio na više nivoa: od pitanja koje traži poslovni odgovor, preko relacija i definicije metrike, do izvršavanja, provere, održavanja i dokumentovane predaje baze.

| Oblast                | Primer pitanja                                       | Veština koju pokazuješ                                                |
| --------------------- | ---------------------------------------------------- | --------------------------------------------------------------------- |
| Čitanje i filtriranje | Koje su porudžbine nastale u izabranom periodu?      | `SELECT`, uslov `WHERE`, tipizovani datum, sortiranje i straničenje   |
| Relacije              | Koji proizvodi pripadaju stavkama porudžbine?        | `JOIN`, ključevi, kardinalnost i kontrola umnožavanja redova          |
| Sažimanje             | Koliki je prihod po mesecu ili kategoriji?           | agregati, `GROUP BY`, `HAVING` i precizna definicija mere             |
| Analitički upiti      | Kako se kupci rangiraju prema potrošnji?             | CTE, podupit, `CASE` i prozorske funkcije                             |
| Tipovi i kvalitet     | Da li su iznos, datum i veza pravilno predstavljeni? | PostgreSQL tipovi, `NULL`, `CHECK`, `UNIQUE` i strani ključevi        |
| Izmena podataka       | Kako se promena primenjuje bez polovičnog rezultata? | DML, `ON CONFLICT`, transakcija i povrat promena                      |
| Promena šeme          | Kako se promena može ponoviti i proveriti?           | verzionisana migracija, Alembic i postuslovi                          |
| Performanse           | Zašto planer bira određeni plan?                     | indeksi, statistike, `EXPLAIN` i merenje na odgovarajućem opterećenju |
| Administracija        | Kako se baza obnavlja posle kvara?                   | `pg_dump`, `pg_restore`, health check i restore test                  |
| Aplikacioni rad       | Kako se upit poziva iz Python-a?                     | SQLAlchemy 2.0, bind parametri, `Engine`, `Connection` i `Session`    |

**Kardinalnost** opisuje koliko redova jedne tabele može da odgovara redu druge tabele, a **nivo detalja** opisuje šta predstavlja jedan red rezultata; oba pojma pomažu da ne pomešaš broj stavki sa brojem porudžbina. **Postuslov** je provera koja potvrđuje da je promena posle migracije ostavila podatke i šemu u očekivanom stanju. **Bind parametar** je imenovani placeholder za vrednost koju drajver prosleđuje odvojeno od SQL teksta, umesto da se korisnički unos konkatenira u SQL string. U SQLAlchemy-ju `Engine` upravlja izvorom konekcija, `Connection` predstavlja otvorenu vezu sa bazom, a `Session` vodi ORM rad i granicu transakcije.

**CTE** (_common table expression_) je imenovani međurezultat koji važi u okviru jednog SQL upita. **Prozorska funkcija** računa vrednost nad povezanim redovima, ali zadržava njihove pojedinačne redove u rezultatu; zato se razlikuje od agregacije koja ih sažima u grupe.

Znati SQL ne znači samo zapamtiti nazive naredbi. Znaš da rešavaš podatkovni zadatak kada umeš da prevedeš poslovno pitanje u tabele i pravila, napišeš upit, predvidiš kardinalnost spojeva, objasniš rezultat, proveriš poznat slučaj i navedeš ograničenja zaključka.

Samostalnost se vidi i u onome što ne radiš: ne uklanjaš `NULL` uslov bez razloga, ne koristiš `DISTINCT` da prikriješ loš spoj, ne menjaš produkcionu šemu bez migracije i plana povratka i ne tvrdiš da indeks ubrzava upit pre nego što to izmeriš.

```mermaid
flowchart LR
    Q["Poslovno pitanje"] --> D["Definicija podataka i metrike"]
    D --> S["SQL i relacije"]
    S --> V["Provera rezultata"]
    V --> M["Migracija i bezbedan rad"]
    M --> A["Aplikacija ili izveštaj"]
    A --> P["Dokumentovan portfolio"]
```

## 2. Prenosivi SQL i PostgreSQL specifičnosti

Relacioni koncepti kao što su `SELECT`, filtriranje, spajanje, grupisanje, podupiti, CTE, transakcije i ograničenja prenose se između sistema. Ipak, isti poslovni zahtev ne znači da je svaka funkcija, tip podataka, komanda ili operativni postupak identičan u SQLite-u i PostgreSQL-u.

| Tema             | Prenosivi princip                                                          | PostgreSQL razlika koju treba proveriti                                                                                                         |
| ---------------- | -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| Tipovi           | Kolona ima značenje i skup dozvoljenih vrednosti.                          | PostgreSQL ima strože tipove, uključujući `boolean`, `date`, `timestamp`, `numeric`, `uuid` i `jsonb`.                                          |
| Novac i decimale | Račun mora da koristi jasno definisanu preciznost i pravilo zaokruživanja. | `numeric`/`decimal` podržava tačnu decimalnu aritmetiku; ne zamenjuj ga automatski sa `real` ili `double precision`.                            |
| Datumi           | Period ima početak, kraj i vremensku zonu kada je relevantna.              | Datumi su tipizovani; poluotvoreni opseg `>= početak AND < sledeći_period` izbegava nejasnoće poslednjeg dana.                                  |
| Identifikatori   | Svaki entitet treba stabilan ključ.                                        | Koristi se `IDENTITY` ili drugi izabrani generator; ne prenosi se automatski SQLite `rowid` pretpostavka.                                       |
| JSON i pretraga  | Sadržaj i način pretrage moraju odgovarati upotrebi.                       | PostgreSQL ima `json`/`jsonb` i `tsvector`/`tsquery`, sa sopstvenim operatorima i indeksima.                                                    |
| Konekcija        | Aplikacija treba da otvori, koristi i zatvori konekciju predvidljivo.      | PostgreSQL je serverska baza sa bazama, šemama, rolama, mrežnim konekcijama i pool-om.                                                          |
| Rezervna kopija  | Kopija mora moći da se obnovi i proveri.                                   | `pg_dump`/`pg_restore` su logički alati; fizički backup i oporavak do tačke u vremenu (PITR, _point-in-time recovery_) imaju drugačije zahteve. |
| Migracija        | Promena baze mora imati verziju i proverljive postuslove.                  | Alembic je uobičajen alat za SQLAlchemy migracije; ručni `ALTER TABLE` nije sam po sebi sistem za verzionisanje.                                |

Primer stabilnog upita nad kursnom Brightwater šemom koristi tipizovane PostgreSQL datume i ostaje read-only:

```sql
SELECT
    o.order_id,
    o.order_date,
    o.status
FROM public.orders AS o
WHERE o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
ORDER BY o.order_date, o.order_id
LIMIT 10;
```

Ovaj upit koristi tipizovani poluotvoreni opseg: uključen je prvi dan oktobra, a isključen prvi dan novembra. `order_id` daje stabilno razrešenje redosleda za više porudžbina istog dana. Sintaksa upita je jednostavna, ali izbor granica, tip kolone i značenje izlaznih redova i dalje moraju biti provereni.

Kursni Brightwater izvori su na portu `5433`; za read-only vežbe koristi odgovarajuću bazu i README konkretne oblasti. Nikada ne pretpostavljaj da konekcija na `5432` pokazuje na isto okruženje. DDL i DML primeri iz capstone-a ciljaju samo izolovane restore kopije, ne izvornu `brightwater_postgresql_practice`.

## 3. AI kao partner za vežbu

AI je koristan kada ti pomaže da postaviš pitanje, pronađeš grešku ili proveriš alternativni pristup, ali nije dokaz da je upit tačan. Model može upotrebiti pogrešan naziv kolone, zaboraviti `NULL`, pomnožiti porudžbine posle spoja sa stavkama ili izračunati metriku koja ne odgovara poslovnoj definiciji.

Koristi disciplinovan redosled: prvo definiši pitanje i tabele, zatim napiši sopstveni plan i upit, izvrši ga na bezbednoj konekciji, uporedi rezultat sa poznatom proverom i tek onda traži AI pregled.

```text
Posmatraj Brightwater šemu koju ću navesti. Postavi mi jedan PostgreSQL zadatak
koji koristi JOIN i agregaciju. Nemoj mi dati SQL rešenje, hint sa gotovim
predikatom niti odgovor. Kada pošaljem svoj pokušaj, proveri da li JOIN
odgovara ključevima, da li COUNT broji traženi entitet, kako se tretiraju NULL
i otkazane porudžbine i koje dve provere mogu samostalno da pokrenem.
```

Kada već imaš upit, traži pregled koji te uči da ga proveriš, a ne da ga AI prepiše:

```text
Pregledaj sledeći PostgreSQL upit bez menjanja mog zadatka u novo rešenje.
Objasni šta predstavlja jedan izlazni red, proveri JOIN ključeve, agregaciju,
NULL ponašanje, datumske granice i mogući duplikat. Razdvoji sintaksni problem
od pogrešne poslovne logike. Predloži jedan poznati red ili granicu kojom mogu
da proverim rezultat.
```

Kada koristiš AI za poruku o grešci, ukloni lozinke, tokene, connection string-ove, stvarne lične podatke i druge tajne pre nego što ih pošalješ. AI odgovor pokreni tek pošto proveriš ciljnu bazu i posledice naredbe; naročito nemoj izvršavati generisan `DROP`, `TRUNCATE`, `DELETE`, `UPDATE` ili DDL nad kursnim izvorom.

## 4. Poznati odgovori i provere

Poznat odgovor je rezultat koji možeš nezavisno da proveriš iz unapred utvrđenog kursnog snapshot-a ili malog ručno proverljivog primera. Poznati brojevi nisu univerzalna istina za svaku buduću kopiju baze: ako se snapshot ili poslovno pravilo promeni, prvo proveri šta se promenilo.

Za kursni PostgreSQL Brightwater snapshot važe sledeće referentne vrednosti:

| Provera                                             |                 Očekivani rezultat | Napomena                                                            |
| --------------------------------------------------- | ---------------------------------: | ------------------------------------------------------------------- |
| `customers`                                         |                         500 redova | Početni Brightwater uzorak.                                         |
| `orders`                                            |                        3413 redova | Uključuje sve statuse.                                              |
| `order_items`                                       |                        6826 redova | Red stavke nije isto što i red porudžbine.                          |
| Najraniji / najkasniji datum                        |        `2025-01-01` / `2026-10-31` | Kursni snapshot završava se 31. oktobra 2026.                       |
| Project 1: Austin, oktobar 2026.                    |                      12 porudžbina | Dve su označene za proveru zbog statusa `Cancelled` ili `Returned`. |
| Project 1: problematične porudžbine svih prodavnica |                           7 redova | Uključuje Austin; `store_id IS NOT NULL`.                           |
| Project 1: Denver, septembar 2026.                  |                      19 porudžbina | U početnom snapshot-u nijedna nije `Cancelled` ili `Returned`.      |
| Project 2: prihod tokom 2025.                       |                          626570.54 | 1854 nekancelovane porudžbine.                                      |
| Project 2: prihod od januara do oktobra 2026.       |                          442467.68 | 1358 nekancelovanih porudžbina; 2026. nije puna godina.             |
| Udeo kanala                                         | Store 1883, Online 1360, Phone 170 | Svi statusi uključeni; ukupno 3413 porudžbina.                      |
| Loyalty predlog u 13/01                             |                          473 kupca | 359 Bronze, 103 Silver, 11 Gold; 27 kupaca nema predlog.            |
| Migracija 13/02                                     |                         500 kupaca | Kolona `new_tier` zadržava 27 `NULL` vrednosti.                     |

Prvi nivo provere je broj redova; drugi proverava granice i `NULL`; treći pregleda poznati ključ; četvrti poredi agregat sa nezavisnim obračunom; peti proverava da li je promena baze bezbedno primenjena i da li backup može da se obnovi. Ako jedan test ne uspe, pronađi uzrok pre nego što izmeniš SQL da bi samo dobio očekivani broj.

Kratka, read-only početna provera može da potvrdi da li je izabrana kursna baza i da li snapshot odgovara primerima:

```sql
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    (SELECT count(*) FROM public.customers) AS customers,
    (SELECT count(*) FROM public.orders) AS orders,
    (SELECT count(*) FROM public.order_items) AS order_items,
    (SELECT max(order_date) FROM public.orders) AS latest_order_date;
```

Za izvornu Brightwater bazu ne menjaš transakcioni režim niti podatke; uvek potvrdi read-only konekciju prema uputstvu kursa. Ako se broj razlikuje od tabele iznad, zabeleži stvarni rezultat i proveri koja kopija, dump ili snapshot se koristi umesto da uklanjaš uslove ili guard-e.

## 5. Project 1 — The October Store Report

[PostgreSQL Project 1](../08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.md) demonstrira filtriranje tipizovanih datuma, `CASE`, agregaciju i pažljivo tumačenje poslovnog zahteva. Njegova [read-only SQL skripta](../sql/08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.sql) i [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/09_project_1_the_october_store_report.py) ostaju praktična referenca.

U izveštaju za Austin oktobra 2026. `order_date` je `date`, zato se ceo mesec izražava kao `>= DATE '2026-10-01'` i `< DATE '2026-11-01'`. Rezultat sadrži 12 porudžbina; dve dobijaju oznaku za proveru zbog statusa `Cancelled` ili `Returned`. Agregat `COUNT(shipped_date)` broji redove sa datumom slanja i nije isto što i broj porudžbina čiji je tekstualni status `Shipped`.

Projekat sadrži i važan primer tumačenja zahteva: jedan upit traži problematične porudžbine svih prodavnica, što daje sedam redova, dok strogo tumačenje „prodavnice osim Austina“ daje pet. Jasno zabeleži koje tumačenje koristiš; nemoj da broj redova zameni objašnjenje uslova.

## 6. Project 2 — Sales Analysis for the Head of Retail

[PostgreSQL Project 2](../09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.md) povezuje `orders`, `order_items`, `products`, `categories` i `stores`. Njegov [read-only SQL](../sql/09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/10_project_2_sales_analysis_for_the_head_of_retail.py) pokazuju kako se isti poslovni izveštaj proverava na dva načina.

Pre upita definiši prihod kao `quantity * unit_price * (1 - discount)`. U prihod se ne uključuje `Cancelled`, dok se `Returned` uključuje prema pravilu kursnog brief-a; udeo porudžbina po kanalu računa se nad svim porudžbinama, uključujući otkazane. Zbog spoja porudžbine sa više stavki, prihod se sabira po stavkama, ali broj porudžbina mora da broji jedinstvene `order_id` vrednosti.

U početnom snapshot-u 2025. prihod iznosi `626570.54` za 1854 nekancelovane porudžbine. Od januara do oktobra 2026. iznosi `442467.68` za 1358 nekancelovanih porudžbina; nemoj taj nepotpun period opisivati kao punogodišnji rezultat. Store kanal čini 55.2%, Online 39.8%, a Phone 5.0% svih 3413 porudžbina.

Portfolio izveštaj ne treba da bude samo tabela. Uz broj navedi period, statusna pravila, jedinicu brojanja, izvor i jednu poslovnu posledicu. Ako se promeni pravilo za povrate, otkazane porudžbine ili popust, promeni definiciju metrike i ponovi provere.

## 7. Brightwater Loyalty Capstone

Capstone iz [13/01](./01_postgresql_brightwater_loyalty_capstone.md) proverava da li postojeći loyalty tierovi odgovaraju potrošnji, a [13/02](./02_postgresql_healthy_database_handover.md) pretvara rezultat u proverljiv handover. Prvi deo koristi CTE, spojeve, agregate, `CASE`, `NTILE` i view; drugi dodaje health provere, plan upita, indeks, verzionisanu migraciju, backup i restore test.

Za 12-mesečni loyalty predlog, kursni snapshot vraća 473 kupca: 359 Bronze, 103 Silver i 11 Gold. Preostalih 27 nema kvalifikovanu kupovinu u tom periodu i namerno nema predlog; migracija 13/02 ostavlja njihove `new_tier` vrednosti kao `NULL`, umesto da izmisli tier. Postojeći `loyalty_tier` se ne prepisuje bez odobrene poslovne odluke.

Capstone nije samo SQL koji vraća tabelu. On povezuje:

1. poslovni zahtev i eksplicitnu definiciju prihoda;
2. šemu, ključeve, `NULL` i pravila filtriranja;
3. upit, rezultat i granične provere;
4. read-only izvor i odvojenu restore kopiju za trajne promene;
5. migraciju sa verzijom, guard-om i postuslovima;
6. backup, stvarni restore test i belešku o predaji;
7. ograničenja, nepotvrđene pretpostavke i narednu odgovornost.

Materijal i skripta nisu dokaz da je migracija ili restore već pokrenut nad stvarnom bazom. U handover belešku upiši samo ono što si zaista izvršio i proverio; vrednosti koje nisu proverene označi kao takve.

## 8. GitHub portfolio

Nemoj objaviti repozitorijum kao nepovezanu gomilu SQL fajlova i snimaka ekrana. Glavni README treba da objasni poslovno pitanje, šemu, metrike, statusna pravila, način pokretanja, proverene nalaze i poznata ograničenja.

Primer organizacije projekta:

```text
postgresql-brightwater-portfolio/
├── README.md
├── project-1-october-store-report/
│   ├── report.sql
│   ├── findings.md
│   └── screenshots/
├── project-2-sales-analysis/
│   ├── sales_analysis.sql
│   ├── findings.md
│   └── screenshots/
├── brightwater-loyalty-capstone/
│   ├── loyalty_analysis.sql
│   ├── migration/
│   ├── handover_note.md
│   └── tests/
└── app-integration/
    ├── src/
    └── tests/
```

Za svaki projekat objasni: šta je jedan izlazni red, kako se obračunava mera, koji period se koristi, kako se tretiraju `NULL` i statusi, kako se proverava rezultat i šta rezultat ne dokazuje. Snimak ekrana može da pomogne čitaocu, ali mora da prati upit ili dokumentaciju koja proizvodi prikaz.

Ne commit-uj lozinke, tokene, `.env` fajlove, stvarne connection string-ove, kopije serverovih fajlova, neodobrene dump-ove ni `.custom` backup arhive. Ne objavljuj Brightwater ili drugi dataset ako licenca ne dozvoljava deljenje; objavi SQL, metodologiju i odobrene agregate ili koristi odgovarajući javni/sintetički dataset. Proveri `.gitignore` i sadržaj commit-a pre nego što ga podeliš.

## 9. Sledeći projekat sa javnim dataset-om

Dobar sledeći **javni skup podataka (dataset)** nije samo velik; ima jasan izvor, licencu, razumljive identifikatore, dokumentovan datum osvežavanja i pitanja na koja analiza može da odgovori. **Rečnik podataka (data dictionary)** je dokument koji opisuje kolone, tipove, jedinice mere, dozvoljene vrednosti i poreklo podataka. Pre uvoza proveri da li postoje lični ili poverljivi podaci i da li pravila izvora dozvoljavaju njihovo skladištenje i objavljivanje.

Koristi ponovljiv tok:

1. zabeleži izvor, licencu, vlasnika, verziju i datum preuzimanja;
2. pročitaj data dictionary i definiši očekivani format datuma, brojeva i praznih vrednosti;
3. uvezi sirove podatke u izdvojenu pripremnu (staging) tabelu ili šemu;
4. izmeri broj redova, duplikate, `NULL`, opsege i nepoznate kategorije;
5. izaberi ključ i napiši pravila očuvanja ili odbacivanja duplikata;
6. transformiši podatke u čistu šemu sa tipovima, ključevima i constraint-ima;
7. napiši nekoliko poslovnih upita i po jedan poznati test za svaki;
8. uporedi SQLAlchemy rezultat sa SQL rezultatima i dokumentuj razlike;
9. objavi samo dozvoljene fajlove, rezultate i objašnjenja.

**Staging** je izdvojeni ulazni sloj u kome se sirovi redovi proveravaju pre konačnog modelovanja; može biti privremen ili sačuvan, u zavisnosti od potrebe za ponovnim učitavanjem i revizijom.

Ne menjaj sirove vrednosti pre nego što sačuvaš poreklo i pravilo transformacije. Ako je nepoznato da li je prazna vrednost „nepoznato“, „nije primenljivo“ ili greška u izvoru, zabeleži pitanje umesto da je automatski pretvoriš u nulu ili prazan string.

## 10. Posle PostgreSQL kursa: samostalan rad

PostgreSQL kurs je završen; sledeći korak nije ponavljanje cele staze niti izrada novih kursnih lekcija, već primena naučenog na ograničenom projektu. Izaberi jedno poslovno pitanje, jedan javni dataset i mali skup merenja. Pre početka odredi ko je korisnik rezultata, šta treba da odluči, koji period i redovi ulaze u račun i kako će se rezultat nezavisno proveriti.

Za svoj projekat koristi namensku lokalnu ili testnu bazu sa jasnim imenom i najmanje potrebnim privilegijama. Ne koristi kursnu `brightwater_postgresql_practice` kao cilj za DDL/DML, ne prepisuj postojeće restore baze i ne oslanjaj se na samu činjenicu da se `psql` konektovao kao dokaz da je izabrana prava baza.

Dobar mali projekat obuhvata model podataka, validaciju uvoza, SQL izveštaj, poznate testove, verzionisanu migraciju, readme i instrukciju za backup/restore. Dodaj aplikacioni sloj ili dashboard tek kada baza i metrike već daju ponovljive rezultate. Ako je projekat samo analitički, ne mora da postane API da bi bio koristan portfolio primer.

## 11. SQLAlchemy 2.0 kao sledeći sloj

SQLAlchemy nije drugi SQL jezik i ne uklanja potrebu da razumeš SQL. SQLAlchemy 2.0 Core pomaže da se SQL izrazi kroz Python objekte ili bezbedno izvrši kao parametrizovan tekst; ORM povezuje Python klase sa redovima i vezama u bazi.

Naredni redosled rada može da bude:

```text
razumljiv SQL upit
  -> SQLAlchemy Core select/text i bind parametri
  -> rezultat kao mappings ili ORM objekti
  -> Session/Connection i transakcija
  -> izolovana testna baza
  -> migracije kroz Alembic
  -> aplikacioni endpoint i test
```

Za poznat SQL upit uporedi direktan rezultat iz editora sa SQLAlchemy Core rezultatom. Obrati pažnju na bind parametre, broj redova, tipove Python rezultata, vreme trajanja sesije i granicu transakcije. Ako ORM vrati neočekivan broj redova, ponovo proveri spoj, cardinality, učitavanje relacija, `DISTINCT` i stvarni SQL koji je izvršen.

Kursni [SQLAlchemy PostgreSQL Brightwater README](../sqlalchemy_postgresql_brightwater/README.md) povezuje teoriju sa read-only primerima, projektima oblasti 08–09 i izolovanim capstone primerima. Postojeće `SessionLocal` sesije za izvornu Brightwater bazu ostaju read-only; `Base.metadata.create_all()` nije zamena za migracije. Za trajne DDL/DML promene koristi samo odobrenu testnu ili restore kopiju iz odgovarajuće lekcije.

## 12. FastAPI i aplikacioni sloj

Kada su SQL upit i model jasni, aplikacioni tok može da bude: HTTP zahtev, validacija ulaza, dependency koja obezbeđuje sesiju, SQLAlchemy upit, mapiranje rezultata u response model i test odgovora. Svaki deo ima odvojenu odgovornost, što olakšava proveru grešaka i granica transakcije.

Za portfolio API počni sa jednom read-only rutom koja vraća provereni izveštaj, zatim dodaj jednu malu promenu podataka uz validaciju i transakciju. API ne treba direktno da izlaže svaki red iz baze; odgovori treba da sadrže samo polja koja klijent traži, a greške ne treba da otkrivaju SQL, stack trace ili pristupne tajne.

Za aplikacioni rad koristi zasebnu testnu bazu, migration tool kao Alembic, ograničenu rolu, testove za uspešan i neuspešan slučaj i proveru rollback-a. Ne koristi `Base.metadata.create_all()` kao migracioni sistem nad bazom koja već ima šemu. FastAPI, Pydantic i autentifikacija su naredni zasebni slojevi; ne moraš ih dodati sve u prvi projekat.

## 13. Reporting i Power BI

SQL ostaje mesto gde definišeš i proveravaš poslovnu metriku; dashboard je način da se već provereni rezultat prikaže korisniku. Pre povezivanja reporting alata odredi nivo detalja tabele — šta predstavlja jedan red — zatim dimenzije, datumsku granicu, statusna pravila i način na koji se tretiraju prazne ili neidentifikovane vrednosti.

Poveži alat na odobrenu read-only konekciju ili view, uporedi agregate sa SQL proverama i proveri da vizualizacija ne duplira vrednosti zbog relacija jedan-prema-više. Ako dashboard prikazuje prihod, obezbedi da se isti popust, status i vremenski opseg koriste u SQL-u i u meri izveštaja.

Praktičan redosled:

```text
SQL izvorni rezultat
  -> poznati count i total
  -> read-only veza ili dozvoljeni export
  -> model relacija
  -> business measure
  -> vizualizacija
  -> test filtera i perioda
```

Dashboard ne može da popravi pogrešnu metriku; on može samo da učini pogrešan rezultat uverljivijim. Zato dokumentuj definiciju mere pre nego što odabereš boje i grafikone.

## 14. Završni test i challenge

Završni test ne treba da meri samo pamćenje sintakse. Izaberi zadatak bez gotovog rešenja i za svaki rezultat zapiši poslovno značenje, ulazne tabele, jedinicu brojanja, očekivani opseg i proveru.

| Oblast                | Pokaži da umeš da objasniš                                                    |
| --------------------- | ----------------------------------------------------------------------------- |
| `SELECT` i `WHERE`    | koje kolone i redovi čine rezultat i kako `NULL` utiče na uslov               |
| `JOIN`                | koji su ključevi, kardinalnost i očekivani broj izlaznih redova               |
| Agregati              | šta broji `COUNT(*)`, `COUNT(column)` i `COUNT(DISTINCT ...)`                 |
| `GROUP BY` i `HAVING` | da li filtriraš pojedinačne redove ili već formirane grupe                    |
| CTE i podupit         | kako se međurezultat koristi i zašto je izabran taj oblik                     |
| Window funkcije       | kako se redovi rangiraju i šta se dešava kod izjednačenja                     |
| PostgreSQL tipovi     | zašto su `numeric`, `date`, `timestamp` ili `jsonb` odgovarajući              |
| Ograničenja           | koju grešku sprečavaju PK, FK, `UNIQUE`, `CHECK` i `NOT NULL`                 |
| Transakcije           | šta se potvrđuje ili vraća i koji rezultat se očekuje posle greške            |
| Migracije             | kako se prati verzija, proverava cilj i testiraju postuslovi                  |
| Performanse           | šta plan pokazuje i koje merenje bi opravdalo indeks                          |
| Backup i restore      | kako se potvrđuje da se arhiva može obnoviti                                  |
| Bezbednost            | gde se čuvaju tajne, kako se ograničavaju privilegije i parametrišu vrednosti |
| Capstone              | kako se poslovni zahtev povezuje sa upitom, migracijom i handover-om          |

Challenge za samostalni projekat može da prati ovaj format:

```text
1. Jednorečenično poslovno pitanje.
2. Izvorne tabele i značenje jednog izlaznog reda.
3. Vremenske, statusne i NULL granice.
4. Definicija mere i jedinica.
5. Očekivane izlazne kolone.
6. Tri poznate vrednosti ili granice za test.
7. SQL rešenje i objašnjenje spojeva.
8. SQLAlchemy Core ili ORM verzija.
9. Edge case koji se proverava.
10. Kratak nalaz i ograničenje zaključka.
```

Challenge je završen kada možeš da objasniš svaki rezultat bez gledanja u rešenje, a ne kada dobiješ tabelu koja samo izgleda uverljivo.

## 15. Završni self-review

Odgovori bez otvaranja rešenja, pa proveri tvrdnje primerom iz kursa ili testnom bazom:

1. Zašto `COUNT(*)` i `COUNT(column)` ne moraju dati isti broj?
2. Kako spoj `orders` sa `order_items` menja broj redova i zašto se ne koristi uvek samo `COUNT(*)`?
3. Kada bi koristio `INNER JOIN`, a kada `LEFT JOIN`?
4. Zašto filter nad desnom tabelom u `WHERE` može da ukloni redove koje si hteo da sačuvaš `LEFT JOIN`-om?
5. Koja je razlika između `WHERE` i `HAVING`?
6. Kako `NULL` utiče na `=`, `<>`, `IN` i `NOT IN`?
7. Zašto je `COUNT(DISTINCT order_id)` prikladan za broj porudžbina posle spoja sa stavkama?
8. Kako se izračunava Brightwater prihod jedne stavke i kako se tretira `discount`?
9. Zašto su `Cancelled` i `Returned` različita poslovna pravila u kursnim izveštajima?
10. Kako poluotvoreni datumski opseg obuhvata ceo mesec?
11. Kada je CTE koristan i da li je isto što i trajna tabela?
12. Kako se `ROW_NUMBER`, `RANK` i `DENSE_RANK` razlikuju kod jednakih vrednosti?
13. Kada `numeric` ima prednost nad `real` ili `double precision` za obračun novca?
14. Šta `CHECK` constraint garantuje, a šta ne proverava?
15. Koju razliku prave `ON CONFLICT` i ručno čitanje pa upis?
16. Šta transakcija garantuje, a šta ostaje izvan njene granice?
17. Zašto migracija treba da bude verzionisana i zašto su potrebni postuslovi?
18. Kako `EXPLAIN` pomaže i zašto kreiranje indeksa samo po sebi ne dokazuje ubrzanje?
19. Koja je razlika između uspešnog `pg_restore --list` i stvarnog restore testa?
20. Zašto `pg_dump` ne dokazuje spremnost za oporavak do tačke u vremenu (PITR) kada WAL arhiviranje nije provereno?
21. Kako bi proverio da li si povezan na pravi klaster, port i bazu?
22. Kako se bind parametri razlikuju od konkatenacije korisničkog teksta u SQL string?
23. Zašto `Base.metadata.create_all()` nije zamena za Alembic migraciju?
24. Koji deo tvog projekta još nije testiran i kako bi to pošteno naveo u handover-u?

Broj tačnih odgovora sam po sebi nije sertifikat. Ako na većinu možeš da odgovoriš primerom, da pokažeš proveru i objasniš granicu zaključka, spreman si da koristiš znanje u samostalnom projektu. Ako zapneš na jednoj temi, ponovi odgovarajuću lekciju; ne moraš ponavljati ceo kurs.

## 16. Predlog 30-dnevnog nastavka

Ovaj plan ne uvodi sledeći PostgreSQL kurs; on organizuje primenu već završenog gradiva. Promeni raspored prema vremenu koje imaš i sačuvaj svaki korak kao mali proverljiv ishod.

### Nedelja 1: portfolio i samoprocena

- Dan 1–2: izaberi jedan projekat i napiši README sa pitanjem, izvorom, značenjem jednog izlaznog reda, definicijom mere i načinom pokretanja.
- Dan 3–4: pokreni upite bez kopiranja rešenja i proveri count, granice i poznati red.
- Dan 5–6: dokumentuj nalaze i ograničenja; ukloni tajne i neodobrene podatke.
- Dan 7: uradi self-review iznad i napravi listu tema za ponavljanje.

### Nedelja 2: javni dataset

- Dan 8: izaberi dataset i proveri poreklo, licencu, datum i data dictionary.
- Dan 9–10: profiluj sirove redove, duplikate, prazne vrednosti i datumske/numeričke formate.
- Dan 11–12: definiši šemu i uvezi podatke u izolovanu probnu bazu.
- Dan 13: napravi pet SQL pitanja i za svako odredi poznatu proveru.
- Dan 14: napiši kratak nalaz koji se može ponoviti.

### Nedelja 3: SQLAlchemy i testovi

- Dan 15–16: pokreni jedan postojeći read-only SQLAlchemy primer i prati SQL koji se izvršava.
- Dan 17–18: napiši Core verziju jednog samostalnog upita sa bind parametrima.
- Dan 19–20: dodaj test za granicu, `NULL` ili duplikat posle `JOIN`.
- Dan 21: napravi Alembic migraciju samo nad namenskom probnom bazom i testiraj povratak ili sledeću migraciju.

### Nedelja 4: aplikacija, reporting i predaja

- Dan 22–24: napravi mali read-only FastAPI endpoint ili pripremi odobren reporting export.
- Dan 25–26: uporedi endpoint/dashboard brojke sa direktnim SQL rezultatima.
- Dan 27–28: zapiši kako se projekat pokreće, testira, backup-uje i obnavlja.
- Dan 29: proveri `.gitignore`, licence, tajne i sadržaj za objavljivanje.
- Dan 30: napravi portfolio review, zabeleži šta je provereno i izaberi sledeći nezavisan problem.

Za svaki radni dan zabeleži ulaz, komandu, rezultat, poznatu proveru i nerešeno ograničenje. Ako nemaš vremena za ceo plan, sačuvaj isti sled u manjim etapama.

## 17. Kada si spreman za samostalan projekat

Spreman si kada možeš da:

- napišeš i objasniš upit bez prepisivanja rešenja;
- odrediš šta predstavlja jedan red i koja je jedinica agregacije;
- predvidiš dupliranje koje nastaje posle `JOIN`;
- navedeš šta se dešava sa `NULL`, povratima i otkazanim porudžbinama;
- proveriš rezultat poznatom granicom ili redom;
- izmeniš šemu kroz migraciju, ne ručnim neponovljivim korakom;
- potvrdiš backup stvarnim restore testom kada je to deo zahteva;
- izabereš bazu, klaster i port pre izvršavanja;
- objasniš šta nije provereno i ne predstaviš pretpostavku kao rezultat;
- objaviš SQL i nalaze bez lozinki, ličnih podataka i nedozvoljenih baza.

Nijedan kriterijum ne zahteva da odmah izgradiš veliku aplikaciju. Jedan mali, ponovljiv projekat sa ispravnim poslovnim pravilima vredi više od velikog projekta čiji se rezultati ne mogu objasniti.

## 18. Završni ishod

Posle kursa ne pišeš samo upit da bi dobio tabelu. Prvo razumeš pitanje, zatim modeluješ podatke, proveravaš relacije, računaš meru, potvrđuješ rezultat i navodiš šta zaključak ne obuhvata.

Isti način razmišljanja koristi se u narednom projektu:

```text
poslovno pitanje
  -> podaci i model
  -> SQL
  -> poznate provere
  -> migracija i bezbednost
  -> aplikacija ili izveštaj
  -> dokumentovana predaja
```

PostgreSQL kursni materijal se ovde završava; pitanja o već obrađenim temama ostaju dobrodošla i biće dodata u Q&A folder prema radnom dogovoru. SQLite Q&A nastavlja se u svom postojećem folderu.

## 19. Ocena i povratna informacija

Ako želiš da ostaviš osvrt na kurs, najkorisnija povratna informacija navodi koja je oblast pomogla da razumeš prethodno gradivo, gde je objašnjenje bilo prebrzo, koja provera je bila korisna i šta bi želeo da vežbaš u sopstvenom projektu. Konkretan primer je korisniji od opšte ocene bez obrazloženja.

U javnoj recenziji nemoj objaviti lozinke, tokene, connection string-ove, privatne adrese, podatke o stvarnom poslodavcu ili lične podatke iz neke baze. Kursni primeri nisu dozvola da se stvarni poslovni podaci iznose van okruženja u kome su odobreni.

## 20. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 povezuje SQL znanje sa Python aplikacijom, ali ne menja semantiku upita: i dalje moraš znati šta se spaja, kako se agregira, koji se tip vraća i gde počinje ili se završava transakcija. Posle kursa koristi postojeći [Brightwater SQLAlchemy paket](../sqlalchemy_postgresql_brightwater/README.md) kao referencu za `Connection`, `Session`, Core izraze, ORM upite i capstone tokove, umesto da praviš novu kursnu skriptu za ovu završnu, refleksivnu lekciju.

U sopstvenom projektu najpre napiši provereni SQL, zatim izrazi isti zahtev kroz SQLAlchemy 2.0, uporedi rezultate i dodaj test. Koristi bind parametre, kratko upravljaj životnim vekom sesije, primeni migracije kroz Alembic i radi izmene samo nad namenskom testnom bazom. Time se završava veza između kursnog SQL-a i aplikacionog rada: SQLAlchemy je sledeći sloj nad znanjem koje si već izgradio, a ne prečica oko razumevanja baze.
