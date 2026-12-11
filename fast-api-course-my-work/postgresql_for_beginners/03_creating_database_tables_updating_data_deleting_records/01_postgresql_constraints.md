# 01 — Ograničenja u PostgreSQL-u (`constraints`)

## Cilj lekcije

U ovoj lekciji učiš kako PostgreSQL ograničenja štite integritet podataka: `NOT NULL`, `UNIQUE`, `PRIMARY KEY`, `FOREIGN KEY` i `CHECK`. Obradićemo i `DEFAULT`, koji određuje vrednost pri unosu, ali nije ograničenje i sam ne odbija neispravne vrednosti. Ova lekcija prati [SQLite lekciju o ograničenjima](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md), ali primere i pravila prilagođava PostgreSQL-u.

Posle lekcije treba da umeš da izabereš ograničenje prema pravilu podataka, prepoznaš PostgreSQL razlike u odnosu na SQLite i objasniš zašto validacija u aplikaciji nije zamena za pravilo na nivou baze.

## Šta je ograničenje?

**Ograničenje** (`constraint`) je deklarisano pravilo koje sistem za upravljanje bazom podataka proverava kada se red ubacuje ili menja. **Integritet podataka** znači da sačuvani podaci ostaju ispravni i međusobno saglasni, bez obzira na to koji klijent ih je uneo: aplikacija, skripta, `psql`, SQLTools ili drugi program.

Validacija u aplikaciji može korisniku brzo prikazati razumljivu poruku, ali ne može pouzdano sprovesti pravilo nad svim načinima pristupa bazi. Na primer, dva istovremena zahteva mogu oba proveriti da li je email slobodan; samo `UNIQUE` ograničenje u bazi sprečava da oba upisa naprave duplikat.

```mermaid
flowchart LR
    app["Aplikacija / validacija ulaza"] -->|"ulaz je prihvatljiv"| sql["SQL INSERT ili UPDATE"]
    app -->|"ulaz nije prihvatljiv"| reject["Jasna poruka korisniku"]
    cli["psql / SQLTools / druga skripta"] --> sql
    sql --> constraint{"PostgreSQL ograničenja"}
    constraint -->|"pravila su zadovoljena"| save["Upis se prihvata"]
    constraint -->|"pravilo je prekršeno"| error["Upis se odbija sa SQL greškom"]
```

Validacija aplikacije i ograničenja baze rešavaju povezane, ali različite probleme: prva poboljšava iskustvo korisnika, a druga je poslednja zaštita integriteta. PostgreSQL proverava ograničenja za svaki relevantan `INSERT` i `UPDATE`, a neka ograničenja mogu biti odložena do kraja transakcije ako su tako deklarisana.

## Gde se ograničenja pišu i zašto ih imenovati?

Ograničenje na nivou kolone nalazi se uz definiciju kolone, na primer `email text NOT NULL UNIQUE`. Ograničenje na nivou tabele navodi se posle kolona i može obuhvatiti više kolona, na primer `UNIQUE (owner_id, title)` ili `PRIMARY KEY (playlist_id, track_id)`. `NOT NULL` se piše kao ograničenje kolone.

Ključna reč `CONSTRAINT` omogućava da ograničenju dodeliš ime: `CONSTRAINT uq_users_email UNIQUE (email)`. Ime olakšava čitanje šeme, upravljanje ograničenjem kroz `ALTER TABLE` i prepoznavanje pravila u poruci greške. Ako ime izostaviš, PostgreSQL ga obično generiše.

Imenuj ograničenja prema ulozi i tabeli, na primer `pk_users`, `uq_users_email`, `fk_tasks_user` ili `ck_tasks_priority`. To su samo konvencije; baza ne zaključuje poslovno značenje iz imena.

## `NOT NULL` — vrednost mora biti prisutna

`NOT NULL` odbija red kada kolona dobije SQL vrednost `NULL`, koja predstavlja nedostajuću ili nepoznatu vrednost. Ne odbija prazan tekst `''` niti tekst koji sadrži samo razmake; za ta pravila je potreban dodatni `CHECK`.

```sql
CREATE TEMP TABLE lesson01_required_fields (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email varchar(254) NOT NULL,
    display_name text NOT NULL
        CHECK (btrim(display_name) <> '')
);
```

U ovom primeru `email` je obavezan, `varchar(254)` ograničava dužinu teksta, a `CHECK` odbija prazan naziv i naziv sastavljen samo od običnih razmaka. PostgreSQL-ov `btrim()` bez drugog argumenta uklanja obične razmake sa početka i kraja; ako pravilo mora obuhvatiti tabulatore i druge whitespace znakove, treba definisati i testirati odgovarajuće pravilo za taj domen.

`NOT NULL` i `CHECK` nisu zamenljivi. `NOT NULL` izražava obaveznost, a `CHECK` proverava uslov nad vrednošću. PostgreSQL daje prednost namenskom `NOT NULL` ograničenju u odnosu na `CHECK (column IS NOT NULL)`; koristi konstrukciju koja direktno izražava pravilo.

Za razliku od obične, fleksibilno tipizovane SQLite tabele, PostgreSQL kolona ima deklarisani tip i odbija vrednost koju ne može da pretvori u taj tip. Zato je za cenu tipa `numeric` neispravan tekst odbijen kao neodgovarajuća vrednost tipa i pre nego što bi `CHECK (price >= 0)` mogao da ga prihvati. Za poređenje PostgreSQL tipova pogledaj [lekciju o tipovima podataka](../02_retriving_data_and_manipulating_data/08_postgresql_data_types.md).

## `UNIQUE` — sprečavanje duplikata

`UNIQUE` zahteva da vrednost kolone ili kombinacija vrednosti u navedenim kolonama ne bude duplirana. Jednokolonsko ograničenje možeš pisati uz kolonu, a složeno kao ograničenje tabele:

```sql
CREATE TEMP TABLE lesson01_tasks_unique (
    owner_id bigint NOT NULL,
    title text NOT NULL,
    CONSTRAINT uq_lesson01_tasks_owner_title UNIQUE (owner_id, title)
);
```

Ovo ograničenje zabranjuje ponavljanje istog para `(owner_id, title)`. Naslov `Pročitaj lekciju` može postojati kod više vlasnika, ali ne može dvaput kod istog vlasnika. Složeni `UNIQUE` ne čini svaku kolonu zasebno jedinstvenom.

PostgreSQL po podrazumevanom pravilu tretira `NULL` vrednosti kao različite u `UNIQUE` ograničenju. Zato je dozvoljeno više redova sa `NULL` u jedinstvenoj koloni:

```sql
CREATE TEMP TABLE lesson01_optional_codes (
    code text,
    CONSTRAINT uq_lesson01_optional_codes_code UNIQUE (code)
);

INSERT INTO lesson01_optional_codes (code)
VALUES (NULL), (NULL);

SELECT count(*) AS sacuvani_null_redovi
FROM lesson01_optional_codes;
```

Upit vraća `2`. PostgreSQL 15 i noviji podržava i `UNIQUE NULLS NOT DISTINCT`, koje smatra `NULL` vrednosti jednakim za potrebe tog jedinstvenog pravila:

```sql
CREATE TEMP TABLE lesson01_codes_nulls_not_distinct (
    code text,
    CONSTRAINT uq_lesson01_codes_nulls_not_distinct
        UNIQUE NULLS NOT DISTINCT (code)
);

INSERT INTO lesson01_codes_nulls_not_distinct (code)
VALUES (NULL);
```

Prvi `NULL` je dozvoljen, ali drugi red sa `NULL` bi pao zbog `UNIQUE` ograničenja. Ova opcija nije isto što i `NOT NULL`: ona i dalje dopušta najviše jedan `NULL`. SQLite podrazumevano takođe dopušta više `NULL` vrednosti u `UNIQUE` koloni, ali ne nudi PostgreSQL-ovu sintaksu `NULLS NOT DISTINCT`.

Ograničenja teksta prate pravila poređenja i kolaciju. U tipičnoj PostgreSQL konfiguraciji, tekstualni `UNIQUE` razlikuje velika i mala slova, ali posebna kolacija može promeniti pravila jednakosti. Ako email adrese treba porediti bez obzira na velika i mala slova, definiši to namerno, na primer jedinstvenim indeksom nad `lower(email)` ili odgovarajućom kolacijom; običan `UNIQUE (email)` ne izražava automatski takvo pravilo.

PostgreSQL sprovodi `UNIQUE` pomoću jedinstvenog indeksa, koji se automatski pravi uz ograničenje. Nemoj dodavati još jedan isti indeks bez razloga. `UNIQUE` ograničenje i samostalni jedinstveni indeks nisu isto što i „baza proverava duplikate nekako“: ograničenje je deklarativno pravilo šeme, a indeks je struktura kojom se ono sprovodi.

## `PRIMARY KEY` — identitet reda

Primarni ključ (`PRIMARY KEY`, `PK`) identifikuje svaki red jedinstveno. PostgreSQL dozvoljava najviše jedan PK po tabeli; PK može sadržati jednu ili više kolona. Sve njegove kolone su obavezne (`NOT NULL`) i jedinstvene kao skup.

```sql
CREATE TEMP TABLE lesson01_projects (
    project_id bigint GENERATED ALWAYS AS IDENTITY,
    project_name text NOT NULL,
    CONSTRAINT pk_lesson01_projects PRIMARY KEY (project_id),
    CONSTRAINT uq_lesson01_projects_name UNIQUE (project_name)
);
```

Ovde `PRIMARY KEY` nameće jedinstvenost i obaveznost identifikatora, dok `IDENTITY` obezbeđuje automatsko dodeljivanje vrednosti. To su različite odgovornosti: kolona `IDENTITY` sama po sebi nije jedinstvena, pa za jedinstveni ključ i dalje treba `PRIMARY KEY` ili `UNIQUE`.

Ovo se razlikuje od posebnog SQLite slučaja `INTEGER PRIMARY KEY`, koji u običnoj rowid tabeli služi i kao alias za `rowid`. PostgreSQL `integer PRIMARY KEY` sam po sebi ne generiše brojeve. Za automatski generisan ključ koristi se, na primer, `GENERATED ALWAYS AS IDENTITY` ili `GENERATED BY DEFAULT AS IDENTITY`, uz posebno definisan PK/`UNIQUE`.

Složeni PK je koristan kada identitet reda čini kombinacija kolona, često u povezničkoj tabeli:

```sql
PRIMARY KEY (playlist_id, track_id)
```

To sprečava ponavljanje istog para, ali dozvoljava da se `playlist_id` i `track_id` pojedinačno ponavljaju u drugim parovima. PK je često dobar cilj za strani ključ; poslovno pravilo može zahtevati dodatne `UNIQUE` ograničenja.

## `FOREIGN KEY` — referencijalni integritet

Strani ključ (`FOREIGN KEY`, `FK`) u tabeli deteta zahteva da svaka navedena referenca odgovara ključu u tabeli roditelja. Roditeljske kolone moraju biti primarni ključ, jedinstveno ograničenje ili odgovarajući jedinstveni indeks; u jednostavnim šemama je najjasnije referencirati PK ili `UNIQUE` ograničenje.

```sql
CREATE TEMP TABLE lesson01_departments (
    department_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TEMP TABLE lesson01_employees (
    employee_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL,
    department_id bigint,
    CONSTRAINT fk_lesson01_employees_department
        FOREIGN KEY (department_id)
        REFERENCES lesson01_departments (department_id)
        ON DELETE SET NULL
);

INSERT INTO lesson01_departments (name)
VALUES ('IT');

INSERT INTO lesson01_employees (name, department_id)
SELECT 'Ana', department_id
FROM lesson01_departments
WHERE name = 'IT';
```

`lesson01_employees` je tabela deteta; `lesson01_departments` je roditelj. Više zaposlenih može referencirati isto odeljenje — FK kolona deteta ne mora biti jedinstvena. FK ne zahteva da svaki roditeljski red ima dete, već samo da dete ne pokazuje na roditelja koji ne postoji.

`department_id` u primeru dozvoljava `NULL`. Jednostavan FK sa `NULL` u referentnoj koloni ne zahteva odgovarajući roditeljski red; `NULL` znači da referenca nije navedena. Ako svako zaposleno lice mora pripadati odeljenju, dodaj `NOT NULL`. Kod složenog FK-a, podrazumevani `MATCH SIMPLE` dopušta proveru da se preskoči ako je makar jedna referentna kolona `NULL`; `MATCH FULL` zahteva ili sve `NULL` ili nijednu `NULL`.

PostgreSQL nudi akcije za promenu ili brisanje roditelja:

| Akcija        | Efekat                                                                                                              |
| ------------- | ------------------------------------------------------------------------------------------------------------------- |
| `NO ACTION`   | Podrazumevano; odbija promenu koja bi ostavila nevažeću referencu. Provera se može odložiti ako je FK `DEFERRABLE`. |
| `RESTRICT`    | Odbija promenu dok postoje zavisni redovi; ne odlaže proveru kao `NO ACTION`.                                       |
| `CASCADE`     | Prenosi brisanje ili izmenu na zavisne redove.                                                                      |
| `SET NULL`    | Postavlja referentnu kolonu deteta na `NULL`; zato ona ne sme biti `NOT NULL` za tu akciju.                         |
| `SET DEFAULT` | Postavlja podrazumevanu vrednost; ta vrednost i dalje mora zadovoljiti FK.                                          |

Izaberi akciju prema poslovnom pravilu, ne zato što je najkraća za pisanje. `CASCADE` može obrisati više redova nego što se očekuje. U gornjem primeru `ON DELETE SET NULL` čuva zaposlenog, ali uklanja njegovu vezu sa obrisanim odeljenjem.

PostgreSQL **ne pravi automatski indeks na kolonama deteta** samo zato što si definisao FK. FK i bez njega proverava integritet, ali indeks na `department_id` može biti koristan za spajanje tabela i za pronalaženje zavisnih redova pri brisanju ili izmeni roditelja. Dodaj ga prema obrascima upita i veličini podataka, a ne rutinski.

## `CHECK` — uslov nad jednim redom

`CHECK` prihvata red ako izraz daje `TRUE` ili `NULL`, a odbija ga ako daje `FALSE`. Izraz mora biti logički (`boolean`) i obično proverava jednu kolonu ili odnos između kolona istog reda.

```sql
CREATE TEMP TABLE lesson01_date_ranges (
    start_date date NOT NULL,
    end_date date NOT NULL,
    CONSTRAINT ck_lesson01_date_ranges_order
        CHECK (end_date >= start_date)
);
```

Ovo ograničenje zahteva da datum završetka nije pre datuma početka. Možeš definisati i pravilo koje obuhvata više kolona, na primer `CHECK (discounted_price <= regular_price)`.

`CHECK (age >= 18)` sam po sebi dopušta `NULL`, zato što se poređenje sa `NULL` vrednošću u SQL-u ne svodi na `FALSE`, već daje nepoznat rezultat (`NULL`). Ako starost mora biti prisutna, definiši i `age integer NOT NULL CHECK (age >= 18)`.

PostgreSQL ne može da koristi `CHECK` kao pouzdan način za proveru drugih redova ili tabela: podupiti u `CHECK` nisu podržani, a uslov treba da zavisi od reda koji se proverava. Za vezu sa drugim redom koristi `FOREIGN KEY`, `UNIQUE` ili odgovarajuće drugo ograničenje. PostgreSQL takođe pretpostavlja da je izraz `CHECK` nepromenljiv za istu vrednost reda; izbegavaj pravila koja zavise od promenljivog vremena ili promenjenog ponašanja korisničke funkcije.

Tekstualno pravilo „nije prazan“ i dalje je drugačije od `NOT NULL`:

```sql
display_name text NOT NULL
    CHECK (btrim(display_name) <> '')
```

`NOT NULL` odbija nedostajuću vrednost, a `CHECK` odbija prazan tekst i obične razmake. Za ograničenje dužine koristi tip kao `varchar(80)` ili eksplicitni `CHECK`; za razliku od SQLite obične tabele, PostgreSQL sprovodi ograničenje dužine `varchar(n)`.

## `DEFAULT` — vrednost koja se koristi pri izostavljanju

`DEFAULT` nije ograničenje. On daje vrednost kada `INSERT` izostavi kolonu ili navede ključnu reč `DEFAULT`; ne ograničava šta upit sme eksplicitno da upiše.

```sql
CREATE TEMP TABLE lesson01_statuses (
    status text NOT NULL DEFAULT 'open'
        CHECK (status IN ('open', 'in_progress', 'done'))
);

INSERT INTO lesson01_statuses DEFAULT VALUES;
INSERT INTO lesson01_statuses (status) VALUES ('done');
```

Prvi red dobija podrazumevani status `open`, a drugi `done`. Eksplicitni `NULL` ne pokreće `DEFAULT`; u ovom primeru bi bio odbijen zbog `NOT NULL`. `CHECK` definiše skup dozvoljenih vrednosti, a `DEFAULT` samo praktičnu početnu vrednost.

## Ograničenja koja se proveravaju na kraju transakcije

Većina ograničenja se proverava odmah po završetku naredbe. PostgreSQL dozvoljava da `UNIQUE`, `PRIMARY KEY`, `FOREIGN KEY` i `EXCLUDE` ograničenja budu `DEFERRABLE`, pa se njihova provera može odložiti do kraja transakcije:

```sql
CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id)
    REFERENCES customers (customer_id)
    DEFERRABLE INITIALLY DEFERRED
```

`NOT DEFERRABLE` je podrazumevano ponašanje. Kod odložive veze možeš unutar transakcije privremeno napraviti stanje koje još nije konačno validno, ako do `COMMIT`-a obezbediš ispravnu završnu celinu. `SET CONSTRAINTS constraint_name DEFERRED` može odložiti proveru odloživog ograničenja u tekućoj transakciji. `NOT NULL` i `CHECK` ne mogu se odlagati.

Odlaganje je napredna mogućnost, ne način da se zaobiđe pravilo. Ako uslov nije zadovoljen kada treba da se izvrši provera, transakcija ne može da se potvrdi.

## Dodavanje ograničenja postojećoj tabeli

Za razliku od ograničene podrške SQLite-a za izmenu postojeće šeme, PostgreSQL može dodati ograničenje pomoću `ALTER TABLE`. U većoj tabeli `CHECK` ili FK može se dodati sa `NOT VALID`: postojeći redovi se ne skeniraju odmah, ali se novi i izmenjeni redovi proveravaju. Kada se postojeći podaci pregledaju ili isprave, `VALIDATE CONSTRAINT` proverava i ranije sačuvane redove.

```sql
ALTER TABLE existing_table
    ADD CONSTRAINT ck_existing_table_amount
    CHECK (amount >= 0) NOT VALID;

ALTER TABLE existing_table
    VALIDATE CONSTRAINT ck_existing_table_amount;
```

Ovo je sintaksni obrazac, ne upit za izvršavanje nad Chinook tabelom. `NOT VALID` se koristi za `CHECK` i `FOREIGN KEY`, ne za svaku vrstu ograničenja. U produkcionoj migraciji razmotri postojeće podatke, trajanje zaključavanja i plan oporavka pre izmene.

## Celovit primer u privremenim tabelama

Samostalne primere ove lekcije pokreći u bazi `sql_learning` na PostgreSQL 19 portu `5433`, ne nad `chinook_postgresql_practice`. Povezivanje je opisano u [uputstvu za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md). `TEMP TABLE` pripada samo trenutnoj konekciji i automatski nestaje kada se sesija zatvori; za ponovno pokretanje primera otvori novu `psql` konekciju.

```sql
CREATE TEMP TABLE lesson01_users (
    user_id bigint GENERATED ALWAYS AS IDENTITY,
    email varchar(254) NOT NULL,
    display_name text NOT NULL,
    CONSTRAINT pk_lesson01_users PRIMARY KEY (user_id),
    CONSTRAINT uq_lesson01_users_email UNIQUE (email),
    CONSTRAINT ck_lesson01_users_display_name
        CHECK (btrim(display_name) <> '')
);

CREATE TEMP TABLE lesson01_tasks (
    task_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id bigint NOT NULL,
    title varchar(200) NOT NULL,
    status text NOT NULL DEFAULT 'open',
    priority smallint NOT NULL DEFAULT 3,
    CONSTRAINT fk_lesson01_tasks_user
        FOREIGN KEY (user_id) REFERENCES lesson01_users (user_id)
        ON DELETE RESTRICT,
    CONSTRAINT uq_lesson01_tasks_user_title UNIQUE (user_id, title),
    CONSTRAINT ck_lesson01_tasks_title
        CHECK (btrim(title) <> ''),
    CONSTRAINT ck_lesson01_tasks_status
        CHECK (status IN ('open', 'in_progress', 'done')),
    CONSTRAINT ck_lesson01_tasks_priority
        CHECK (priority BETWEEN 1 AND 5)
);

INSERT INTO lesson01_users (email, display_name)
VALUES ('ana@example.test', 'Ana')
RETURNING user_id, email, display_name;

INSERT INTO lesson01_tasks (user_id, title)
SELECT user_id, 'Pročitaj lekciju o ograničenjima'
FROM lesson01_users
WHERE email = 'ana@example.test'
RETURNING task_id, user_id, title, status, priority;
```

Očekivani rezultat prvog `INSERT`-a sadrži generisani `user_id`. Drugi upit koristi taj identifikator preko email-a, pa ne pretpostavlja unapred koji je broj dodeljen. Pošto izostavlja `status` i `priority`, drugi `INSERT` dobija `open` i `3`; uslovi `CHECK` i FK važe i za ovaj unos.

Primer namerno koristi privremene tabele i testne podatke, ali i dalje otvaraj `sql_learning`, kako je navedeno u README-ju oblasti. U `psql`-u su naredbe van eksplicitne transakcije podrazumevano autocommit. Ako radiš u eksplicitnoj transakciji i namerno izazoveš grešku ograničenja, transakcija ostaje u stanju greške dok ne izvršiš `ROLLBACK`.

### Probaj ograničenja pojedinačno

Svaki sledeći upit je namerno nevažeći i treba ga izvršiti samostalno nakon uspešnog kreiranja gornjih privremenih tabela. Ne pokreći ih sve kao jedan blok u klijentu koji grupiše upite u jednu transakciju.

```sql
-- Duplira email i krši UNIQUE.
INSERT INTO lesson01_users (email, display_name)
VALUES ('ana@example.test', 'Druga Ana');

-- Nedostaje obavezan email i krši NOT NULL.
INSERT INTO lesson01_users (email, display_name)
VALUES (NULL, 'Osoba bez email-a');

-- Samo razmaci nisu NULL, ali krše CHECK.
INSERT INTO lesson01_users (email, display_name)
VALUES ('razmaci@example.test', '   ');

-- Referencirani korisnik ne postoji i krši FOREIGN KEY.
INSERT INTO lesson01_tasks (user_id, title)
VALUES (999999, 'Zadatak bez korisnika');

-- Prioritet je van dozvoljenog opsega i krši CHECK.
INSERT INTO lesson01_tasks (user_id, title, priority)
SELECT user_id, 'Nevažeći prioritet', 0
FROM lesson01_users
WHERE email = 'ana@example.test';

-- Isti korisnik ne može dobiti isti naslov dvaput.
INSERT INTO lesson01_tasks (user_id, title)
SELECT user_id, 'Pročitaj lekciju o ograničenjima'
FROM lesson01_users
WHERE email = 'ana@example.test';
```

## Kako prepoznati grešku ograničenja?

PostgreSQL server vraća petoznakovni `SQLSTATE` kod. Aplikacije i alati treba da se oslanjaju na kod, a ne da analiziraju engleski tekst poruke, koji zavisi od lokalizacije i može se menjati.

| SQLSTATE | Ime uslova              | Tipičan uzrok                                                               |
| -------- | ----------------------- | --------------------------------------------------------------------------- |
| `23502`  | `not_null_violation`    | Pokušan upis `NULL` u obaveznu kolonu.                                      |
| `23505`  | `unique_violation`      | Pokušan duplikat vrednosti ili jedinstvenog skupa.                          |
| `23503`  | `foreign_key_violation` | Referentni red ne postoji ili se roditelj menja dok postoje zavisni redovi. |
| `23514`  | `check_violation`       | Vrednost ne zadovoljava uslov `CHECK`.                                      |

PostgreSQL može da vrati i ime ograničenja koje je prekršeno. To je razlog više da ograničenja imaju smislena imena, ali nemoj praviti poslovnu logiku koja zavisi od tačne rečenice greške.

## SQLite i PostgreSQL: šta je prenosivo, a šta se razlikuje?

| Tema            | Zajednički princip                                                                 | Važna razlika                                                                                                                                                          |
| --------------- | ---------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `NOT NULL`      | Odbija SQL `NULL`; ne odbija sam po sebi prazan tekst.                             | PostgreSQL striktno proverava tip kolone; obična SQLite tabela koristi afinitet i može prihvatiti druge klase vrednosti.                                               |
| `UNIQUE`        | Obezbeđuje da se vrednosti ili kombinacija vrednosti ne ponavljaju.                | Oba sistema podrazumevano dozvoljavaju više `NULL` vrednosti; PostgreSQL 15+ dodaje `NULLS NOT DISTINCT`.                                                              |
| `PRIMARY KEY`   | Jedinstveno identifikuje red i podrazumeva obaveznost.                             | SQLite `INTEGER PRIMARY KEY` ima posebnu vezu sa `rowid`; PostgreSQL generisanje ID-ja definiše odvojeno, npr. pomoću `IDENTITY`.                                      |
| `FOREIGN KEY`   | Održava validne reference između roditeljske i dečje tabele.                       | SQLite provera mora biti uključena na svakoj konekciji; PostgreSQL je sprovodi podrazumevano. Indeks na FK koloni deteta nije automatski napravljen ni u PostgreSQL-u. |
| `CHECK`         | Proverava uslov nad vrednostima reda; `NULL` rezultat sam po sebi ne odbija red.   | PostgreSQL tipizacija je stroža; PostgreSQL `CHECK` ne treba da zavisi od drugih redova ili tabela.                                                                    |
| Naknadna izmena | Šemu treba menjati kontrolisano.                                                   | PostgreSQL nudi širu `ALTER TABLE` podršku, uključujući `NOT VALID`/`VALIDATE CONSTRAINT` za određene migracije.                                                       |
| `DEFAULT`       | Vrednost se koristi kada se kolona izostavi, ne kada se eksplicitno navede `NULL`. | Sintaksa i podržani izrazi zavise od sistema; `DEFAULT` nije validaciono ograničenje ni u jednom od njih.                                                              |

Ne moraš pamtiti sve PostgreSQL interne detalje. Temeljno savladaj šta svako ograničenje garantuje, razliku između `NULL` i prazne vrednosti, referencijalni integritet i način testiranja odbijenog upisa. PostgreSQL specifičnosti — `NULLS NOT DISTINCT`, `IDENTITY`, akcije stranog ključa, odloživa ograničenja i `NOT VALID` — razumi dovoljno da ih prepoznaš i namerno upotrebiš.

## Vežbe za samostalnu proveru

1. Uvećaj privremenu šemu tako da jedan korisnik može imati mnogo zadataka, ali da isti naslov zadatka ne može ponoviti kod istog korisnika.
2. Isprobaj `UNIQUE` kolonu koja dozvoljava više `NULL` vrednosti, zatim uporedi je sa `UNIQUE NULLS NOT DISTINCT`.
3. Ukloni `NOT NULL` sa jedne kolone u probnoj tabeli i proveri šta `CHECK` sa `NULL` rezultatom dozvoljava.
4. Uporedi `ON DELETE RESTRICT`, `ON DELETE CASCADE` i `ON DELETE SET NULL` koristeći privremene roditeljske i dečje tabele.
5. Objasni zašto `FOREIGN KEY` koloni deteta može trebati običan indeks i zašto ga samo FK ograničenje ne kreira.
6. Objasni razliku između `IDENTITY` i `PRIMARY KEY` u PostgreSQL-u.

## Provera razumevanja

1. Zašto validacija aplikacije ne zamenjuje `UNIQUE` ograničenje u bazi?
2. Koja je razlika između `NOT NULL` i `CHECK (btrim(name) <> '')`?
3. Koliko `NULL` vrednosti podrazumevani `UNIQUE` dozvoljava u PostgreSQL-u i šta menja `NULLS NOT DISTINCT`?
4. Da li `IDENTITY` sam garantuje jedinstven ID?
5. Šta strani ključ proverava, a šta ne zahteva od roditeljske tabele?
6. Zašto se `CHECK (age >= 18)` i dalje kombinuje sa `NOT NULL` kada je starost obavezna?
7. Zašto `DEFAULT` ne zamenjuje dozvoljene vrednosti iz `CHECK` ograničenja?
8. Koja je razlika između `NO ACTION` i `RESTRICT` kada je FK odloživa?
9. Zašto PostgreSQL `CHECK` nije pravo mesto za pravilo koje zavisi od drugog reda?

## Izvori za dalje čitanje

- [PostgreSQL 19 — Constraints](https://www.postgresql.org/docs/19/ddl-constraints.html)
- [PostgreSQL 19 — `CREATE TABLE`](https://www.postgresql.org/docs/19/sql-createtable.html)
- [PostgreSQL 19 — `ALTER TABLE`](https://www.postgresql.org/docs/19/sql-altertable.html)
- [PostgreSQL 19 — Unique Indexes](https://www.postgresql.org/docs/19/indexes-unique.html)
- [PostgreSQL 19 — Error Codes](https://www.postgresql.org/docs/19/errcodes-appendix.html)
- [PostgreSQL tipovi podataka u ovoj stazi](../02_retriving_data_and_manipulating_data/08_postgresql_data_types.md)
- [SQLite izvorna lekcija o ograničenjima](../../sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md)
