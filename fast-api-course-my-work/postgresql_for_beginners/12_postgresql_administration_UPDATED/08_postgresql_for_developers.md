# 08 — PostgreSQL za programere

Ova lekcija je PostgreSQL par SQLite lekcije [12/08 — SQLite for developers](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md). Cilj nije da prepišemo SQLite `PRAGMA` naredbe, već da prevedemo njihove namere na PostgreSQL arhitekturu: aplikacija se povezuje sa serverom, šalje parametre preko drajvera, koristi ograničene transakcije, a konekcije se najčešće pozajmljuju iz pool-a.

Praktični primeri prate isti redosled kao SQLite materijal: bezbedan parametar nad Brightwater podacima, zaštita od SQL injection-a, serverski enforcement stranog ključa, batch upis i `INSERT ... RETURNING`. Brightwater se koristi samo u eksplicitnoj read-only transakciji; svaki primer koji menja podatke radi nad privremenim tabelama u `sql_learning` i završava se `ROLLBACK`-om.

## Ciljevi lekcije

- Razlikovati PostgreSQL server, DBAPI drajver, SQLAlchemy `Engine`/`Session` i aplikacionu logiku.
- Bezbedno proslediti vrednosti kroz Psycopg ili SQLAlchemy bind parametre, bez konkatenacije SQL stringova.
- Razumeti zašto se nazivi tabela, kolona i smer sortiranja ne prosleđuju kao obične vrednosti.
- Povezati SQLite `PRAGMA` podešavanja sa PostgreSQL serverskim funkcijama, role privilegijama i GUC podešavanjima.
- Povezati SQLite `PRAGMA user_version` sa verzionisanjem PostgreSQL šeme pomoću migracionih revizija.
- Upisati batch unutar jedne transakcije, proveriti FK ograničenje i dobiti generisani ključ pomoću `RETURNING`.
- Ograničiti demo na Brightwater čitanje i privremene objekte u `sql_learning`.

## 1. Kako aplikacija pristupa PostgreSQL-u

U SQLite-u aplikacioni proces učitava biblioteku koja direktno otvara datoteku baze. PostgreSQL je serverski sistem: klijent uspostavlja konekciju sa određenom bazom na serveru, autentifikuje se kao rola, šalje SQL preko DBAPI drajvera i obrađuje serverov rezultat. SQLAlchemy dodaje apstrakciju nad konekcijama, transakcijama i SQL izrazima, ali nije ni drajver ni PostgreSQL server.

```mermaid
flowchart LR
    A[HTTP zahtev ili aplikacioni posao] --> B[SQLAlchemy Session ili Core Connection]
    B --> C[Engine i connection pool]
    C --> D[DBAPI drajver: psycopg]
    D --> E[PostgreSQL server i izabrana baza]
    E --> D
    D --> C
    C --> B
    B --> F[Rezultat ili obrađena greška]
```

Tipičan aplikacioni tok je: pročitati konfiguraciju i tajne iz odobrenog izvora, pozajmiti konekciju, započeti kratku transakciju, poslati SQL sa vezanim vrednostima, proveriti rezultat, pa potvrditi ili vratiti transakciju i vratiti konekciju u pool. Konekcioni pool ponovo koristi već otvorene serverske konekcije; zato promena sesijskog podešavanja koja nije vraćena na kraju zahteva može uticati na naredni zahtev koji dobije istu konekciju.

## 2. Parametri: vrednosti nisu deo SQL teksta

Parametar (_bind parameter_) je mesto u SQL izrazu čija se vrednost prosleđuje odvojeno od samog SQL teksta. Drajver zna tip i vrednost parametra, a PostgreSQL ih obrađuje kao podatak umesto da ponovo tumači njegov sadržaj kao SQL sintaksu. SQLAlchemy takođe čuva granicu između SQL izraza i vrednosti, a zatim prevodi svoj neutralni zapis u format koji odgovara izabranom DBAPI drajveru.

U Psycopg 3 su pozicioni placeholder-i `%s`, a imenovani placeholder-i oblika `%(ime)s`. Placeholder ne treba staviti u navodnike i ne treba koristiti Python `%` operator ni `+` da bi se vrednost spojila sa upitom:

```python
cursor.execute(
    """
    SELECT customer_id, first_name, last_name, city
    FROM public.customers
    WHERE customer_id = %s
    """,
    (customer_id,),
)
```

Imenovani Psycopg parametar olakšava čitanje upita sa više vrednosti:

```python
cursor.execute(
    """
    SELECT customer_id, first_name, last_name, city
    FROM public.customers
    WHERE customer_id = %(customer_id)s
    """,
    {"customer_id": customer_id},
)
```

SQLAlchemy `text()` koristi named oblik `:customer_id` i mapu Python vrednosti; to nije ista sintaksa kao Psycopg `%(customer_id)s`, jer SQLAlchemy prevodi neutralni izraz za konkretan drajver:

```python
row = session.execute(
    text("""
        SELECT customer_id, first_name, last_name, city
        FROM public.customers
        WHERE customer_id = :customer_id
        """),
    {"customer_id": customer_id},
).mappings().one()
```

U PostgreSQL SQL sintaksi server-side `PREPARE` koristi pozicione parametre `$1`, `$2` i tako dalje. Ovaj server-side objekat čuva pripremljeni iskaz tokom jedne sesije, dok Psycopg i SQLAlchemy imaju svoje API formate za prosleđivanje vrednosti. Nemoj poistovećivati `PREPARE` sa placeholder-om konkretnog Python drajvera.

```sql
PREPARE lesson_customer_by_id(integer) AS
SELECT customer_id, first_name, last_name, city
FROM public.customers
WHERE customer_id = $1;

EXECUTE lesson_customer_by_id(42);
DEALLOCATE lesson_customer_by_id;
```

SQLite CLI `.parameter` vrednost se veže uz naredbu; PostgreSQL `psql` promenljive, poput `\set`, rade na klijentskom nivou i zamenjuju tekst u komandnoj liniji. To nije razlog da aplikacija konkatenira input u SQL. Ova lekcija demonstrira server-side `$1` sintaksu kroz `PREPARE`, a aplikacioni kod koristi psycopg/SQLAlchemy bind parametre.

## 3. SQL injection i dinamički identifikatori

SQL injection nastaje kada nepouzdan input postane deo SQL sintakse, na primer kada aplikacija konkatenira prezime u string. Ako korisnik pošalje tekst `Smith' OR '1'='1`, naivno sklopljen uslov može postati uvek tačan i vratiti mnogo više redova nego što aplikacija namerava. Kada se isti tekst prosledi kao jedna vezana vrednost, PostgreSQL ga poredi sa jednim prezimenom i ne izvršava ga kao operator ili novi uslov.

```python
surname = "Smith' OR '1'='1"
count = session.execute(
    text("""
        SELECT count(*)
        FROM public.customers
        WHERE last_name = :surname
        """),
    {"surname": surname},
).scalar_one()
```

Na Brightwater kopiji normalno prezime `Smith` daje 13 redova, dok ceo injection tekst kao parametar daje 0 redova. To pokazuje razliku u tumačenju inputa, ali nije validacija ni autorizacija: aplikacija i dalje mora da proveri format, dužinu, pravo korisnika da vidi podatak i pravila poslovne operacije.

Vrednosni parametri ne predstavljaju identifikatore. Naziv tabele, kolone, schema-e i `ASC`/`DESC` ne može se bezbedno zameniti sa `:column_name` kao da je obična vrednost. Za njih koristi unapred definisanu allowlist-u i odgovarajući API za identifikatore; kod SQLAlchemy Core-a često je najčistije izabrati kolonu iz poznatog `Table.c` ili ORM modela, umesto sklapati SQL tekst.

```python
allowed_sort_columns = {
    "last_name": customers.c.last_name,
    "city": customers.c.city,
}

sort_column = allowed_sort_columns.get(requested_sort)
if sort_column is None:
    raise ValueError("Nepodržano polje za sortiranje")

statement = select(customers).order_by(sort_column)
```

Provera dozvoljenog izbora mora da se uradi pre nego što se izabere identifikator. U Psycopg-u `psycopg.sql.Identifier` služi za pravilno citiranje dinamičkog identifikatora, ali samo citiranje ne odlučuje da li je korisniku dozvoljeno da izabere tu tabelu ili kolonu; autorizacija i allowlist-a su i dalje potrebne.

## 4. SQLite startup `PRAGMA`-i i PostgreSQL ekvivalenti

SQLite aplikacija često mora na svakoj konekciji da podesi `foreign_keys`, `busy_timeout` ili druge `PRAGMA` vrednosti. PostgreSQL je centralizovan server sa deklarativnom šemom i serverovom konfiguracijom, pa neke postavke nema smisla kopirati kao aplikacioni startup SQL.

| SQLite obrazac                | PostgreSQL pristup                                                                            | Važna razlika                                                                                                                                      |
| ----------------------------- | --------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `PRAGMA foreign_keys = ON`    | Deklariši `FOREIGN KEY` constraint u šemi; PostgreSQL ga proverava na serveru.                | Ne postoji odgovarajući per-connection prekidač za uobičajenu aplikacionu konekciju. PostgreSQL primer proverava constraint na privremenoj tabeli. |
| `PRAGMA busy_timeout = 5000`  | Biraj zasebne timeout-e kao `lock_timeout`, `statement_timeout` i idle-transaction timeout.   | To nisu direktni ekvivalenti; vidi [lekciju 12/07](./07_postgresql_settings_locking_and_security.md) i ne tretiraj timeout kao retry politiku.     |
| `PRAGMA journal_mode = WAL`   | PostgreSQL server upravlja WAL-om kao delom sopstvene trajnosti i oporavka.                   | Aplikacija ne uključuje WAL režim po konekciji i ne kopira serverove WAL datoteke.                                                                 |
| `PRAGMA synchronous = NORMAL` | Podešavanja poput `synchronous_commit` utiču na PostgreSQL transakcioni durability trade-off. | Sličnost imena ne znači jednaku garanciju; ne menjaj durability postavke na aplikacionom zahtevu bez administrativnog dizajna.                     |
| `PRAGMA optimize`             | PostgreSQL koristi autovacuum, statistike planera i namenski `ANALYZE`/maintenance tok.       | Ne pokreći održavanje baze prilikom svakog aplikacionog starta; vidi [lekciju 12/05](./05_postgresql_maintenance.md).                              |
| Read-only URI konekcija       | Read-only rola i/ili read-only transakcija za konkretan rad.                                  | Transakcioni režim ne zamenjuje minimalne privilegije; vidi [lekciju 12/07](./07_postgresql_settings_locking_and_security.md).                     |

PostgreSQL constraint pripada šemi i postoji nezavisno od toga koji aplikacioni klijent otvara konekciju. Aplikacija ne mora da izvršava SQLite `PRAGMA foreign_keys` na svakoj pozajmljenoj konekciji, ali mora da obradi `IntegrityError`/SQLSTATE kada constraint odbije upis. Primer ove lekcije proverava taj slučaj unutar savepoint-a, tako da očekivana greška ne poništi ostatak vežbe.

Podešavanja konekcije i servera razdvoji po odgovornosti. `connect_timeout` ograničava uspostavljanje konekcije, a `statement_timeout`/`lock_timeout` ograničavaju rad nakon povezivanja; `application_name` može da označi sesiju u serverskoj dijagnostici. Tajne ne stavljaj u izvorni kod ili versioned URL, a sesijske GUC vrednosti koje zavise od jednog zahteva postavljaj transaction-local kada je to odgovarajuće, kako se ne bi prenele kroz pool.

## 5. Batch upisi i granica transakcije

Batch je grupa zapisa koja se šalje i proverava kao jedna poslovna jedinica. Ako se svaki red potvrđuje u zasebnoj transakciji, aplikacija može dobiti nepotpun rezultat, troši dodatno vreme na transakcione granice i teže razume koje izmene zajedno uspeju. Jedna transakcija omogućava da PostgreSQL potvrdi ceo batch ili ga vrati ako constraint, cast ili upit ne uspe.

SQLAlchemy 2.0 `Connection.execute()` može da dobije listu mapa parametara za executemany obrazac:

```python
connection.execute(
    text("""
        INSERT INTO lesson_items (item_number, amount)
        VALUES (:item_number, :amount)
        """),
    [
        {"item_number": item_number, "amount": item_number * 10}
        for item_number in range(1, 1001)
    ],
)
```

U izvođenju primera 1.000 privremenih redova daje `batch_rows = 1000` i `batch_sum = 5,005,000`. Ovaj broj služi kao proverljiv rezultat, a ne kao preporuka da se svaka produkciona datoteka učita u jedan beskonačan batch. Veličinu batch-a izaberi prema memoriji, latency-ju, trajnosti, retry mogućnostima i tome da li je delimičan uspeh dozvoljen. Za velike bulk import-e razmotri PostgreSQL `COPY` i staging pristup iz [lekcije 12/01](./01_postgresql_import_and_export_csv_and_json.md), umesto da bez merenja šalješ ogroman skup pojedinačnih parametara.

Drži transakciju kratkom: nemoj je ostaviti otvorenu dok aplikacija čeka HTTP poziv, korisnički unos ili spoljni servis. Ako batch ne uspe, transakcioni kontekst ili `ROLLBACK` vraća izmene; ako aplikacija namerno prihvata samo deo batch-a, savepoint-i i eksplicitno evidentiranje odbijenih redova moraju biti deo njenog poslovnog pravila, a ne slučajan rezultat greške.

## 6. `INSERT ... RETURNING`

`RETURNING` vraća vrednosti redova koje je naredba zaista umetnula, promenila ili obrisala. Kod `INSERT`-a se često koristi za identitet, server default ili drugi rezultat koji aplikacija odmah treba, bez zasebnog `SELECT` upita.

```sql
INSERT INTO lesson_items (item_number, amount)
VALUES (1001, 10010)
RETURNING item_id, item_number;
```

SQLAlchemy primer čita vraćeni identitet kroz `scalar_one()` ili više vraćenih kolona kroz `.mappings().one()`. Ne oslanjaj se na opšti `lastrowid` atribut kao prenosiv PostgreSQL obrazac i ne izvodi identifikator pomoću odvojenog `SELECT max(id)`, jer druga konekcija može istovremeno upisivati podatke.

Višeredni `INSERT ... RETURNING` može vratiti više redova. Ako je aplikaciji bitno da rezultat poveže sa ulaznim redom, nemoj pretpostaviti da je povratni redosled implicitno poslovno obećanje; uključi stabilan jedinstven ključ iz ulaza ili vrati drugu korelacionu vrednost u istom iskazu.

## 7. Bezbedan praktični tok

Runner prvo proverava PostgreSQL 19 endpoint i očekivane baze. SQL `PREPARE` upiti se izvršavaju nad Brightwater-om unutar `REPEATABLE READ READ ONLY` transakcije; SQLAlchemy čitanja ponovo potvrđuju režim. Svi batch, `RETURNING` i FK upisi koriste samo `TEMP` tabele u `sql_learning`, a Python primer bezuslovno vraća transakciju.

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/19_postgresql_for_developers.sh
```

Čisti SQL nalazi se u [SQL vežbi](../sql/12_postgresql_administration_UPDATED/08_postgresql_for_developers.sql), a objedinjeni tok i Python kod opisani su u [CLI README-u](../playground/cli/README.md) i [SQLAlchemy README-u](../sqlalchemy_postgresql_brightwater/README.md). Zaseban `.txt` fajl nije potreban: lekcija ne koristi PostgreSQL meta-komande, a runner obezbeđuje preflight, read-only Brightwater transakciju i scratch cleanup.

## 8. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 nudi dva bliska načina rada: ORM `Session` koristi mapirane entitete i transakcije aplikacionog nivoa, dok Core `Connection` izvršava SQL izraz ili `text()` bez obaveze da se učita ceo ORM objekat. U oba slučaja vrednosti se prosleđuju odvojeno kao mapa bind parametara; ne ubacuju se f-string-om u SQL. Brightwater primer koristi postojeći `SessionLocal` samo za čitanje i izričito potvrđuje `REPEATABLE READ READ ONLY`, a scratch primer koristi namenski `Engine` i privremene tabele.

`with SessionLocal() as session:` zatvara sesiju, ali granicu potvrđivanja i vraćanja promena treba izraziti namerno, na primer pomoću `with session.begin():` za uspešno potvrđivanje ili eksplicitnog `rollback()` kada je demo namerno poništen. Za grupu Core parametara koristi se `connection.execute(statement, list_of_mappings)`; za pojedinačni insert sa generisanim identitetom koristi se `RETURNING`. Ako je SQLAlchemy transakcija neuspešna, prvo vrati je ili savepoint pre nego što nastaviš istom konekcijom.

Connection pool smanjuje trošak ponovnog uspostavljanja serverske konekcije, ali zahteva pažljivo upravljanje session state-om. `SET LOCAL` važi samo u transakciji i zato je često bolji od trajnog `SET` za request-specific timeout; `application_name`, `connect_timeout`, TLS režim i credentials podešavaju se prema deployment okruženju. Ni ORM ni `Engine` ne zamenjuju privilegije PostgreSQL role, migracioni sistem, backup alat ili administratorsko održavanje.

SQLite developers checklist takođe podseća da treba pratiti promene šeme pomoću `PRAGMA user_version` — aplikaciono upravljanog celobrojnog markera u SQLite datoteci, koji nije verzija SQLite engine-a. PostgreSQL nema direktan ekvivalent te naredbe; SQLAlchemy projekti obično koriste migracioni alat poput Alembic-a, koji beleži primenjene revizije u tabeli `alembic_version`. To stanje ne treba mešati sa `server_version_num`, koji opisuje verziju PostgreSQL servera, a ne verziju aplikacione šeme; detaljan migracioni tok obrađen je u [lekciji 12/06](./06_postgresql_schema_and_data_migrations.md).

## 9. Vežbe i samoprovera

1. Objasni razliku između SQLite datoteke i PostgreSQL klijentske konekcije, uključujući ulogu DBAPI drajvera i SQLAlchemy engine-a.
2. Prikaži kako se ista vrednost šalje kroz Psycopg `%s`, Psycopg `%(name)s` i SQLAlchemy `:name` placeholder.
3. Zašto `%s` u Psycopg upitu ne treba staviti u SQL navodnike niti popuniti Python `%` operatorom?
4. Uporedi `PREPARE ... $1` sa SQLAlchemy bind parametrom i objasni zašto su to različiti slojevi API-ja.
5. Zašto parametar može da predstavlja `last_name`, ali ne i proizvoljan naziv kolone?
6. Objasni zašto PostgreSQL aplikacija ne postavlja `PRAGMA foreign_keys`, i kako primer proverava da server odbija nepostojeći strani ključ.
7. Pokaži da se 1.000 batch redova nalazi u jednoj transakciji i izračunaj očekivani broj redova i sumu.
8. Zašto je `INSERT ... RETURNING` pouzdaniji od `SELECT max(id)` za pribavljanje novog identiteta?
9. Zašto se SQLite `WAL`, `busy_timeout` i `PRAGMA optimize` ne kopiraju kao isti startup SQL u PostgreSQL aplikaciju?
10. Pokreni runner i potvrdi da su Brightwater upiti read-only, da je `IntegrityError` bio očekivani FK test i da je `ROLLBACK` uklonio privremene tabele.
11. Šta beleži SQLite `PRAGMA user_version`, kako PostgreSQL projekat prati primenjene migracije i zašto `server_version_num` nije zamena za verziju šeme?

## Sažetak

- Aplikacija razgovara sa PostgreSQL serverom preko DBAPI drajvera; SQLAlchemy organizuje SQL izraze, konekcije i transakcije iznad tog drajvera.
- Bind parametri drže vrednosti odvojene od SQL teksta, a Psycopg, PostgreSQL `PREPARE` i SQLAlchemy koriste različite placeholder sintakse.
- Identifikatori se biraju allowlist-om ili bezbednim SQL API-jem; običan bind parametar ne može da zameni ime tabele ili kolone.
- PostgreSQL primenjuje FK ograničenja na serveru, koristi server-managed WAL i ima više zasebnih timeout-a umesto SQLite per-connection `PRAGMA` podešavanja.
- Batch, `RETURNING`, savepoint-i i transakcioni konteksti daju proverljiv tok aplikacionih upisa.
- SQLite `PRAGMA user_version` prati aplikacionu verziju šeme; PostgreSQL projekti koriste migracione revizije, na primer Alembic.
- Brightwater ostaje read-only, a demo izmene su ograničene na `TEMP` objekte u `sql_learning` i vraćaju se.

## Zvanična dokumentacija

- [Psycopg 3 — Passing parameters to SQL queries](https://www.psycopg.org/psycopg3/docs/basic/params.html)
- [PostgreSQL 19 — `PREPARE`](https://www.postgresql.org/docs/19/sql-prepare.html)
- [PostgreSQL 19 — `EXECUTE`](https://www.postgresql.org/docs/19/sql-execute.html)
- [PostgreSQL 19 — `INSERT` i `RETURNING`](https://www.postgresql.org/docs/19/sql-insert.html)
- [PostgreSQL 19 — Foreign Keys](https://www.postgresql.org/docs/19/ddl-constraints.html#DDL-CONSTRAINTS-FK)
- [PostgreSQL 19 — Client Connection Defaults](https://www.postgresql.org/docs/19/runtime-config-client.html)
- [SQLAlchemy 2.0 — `text()` SQL expressions](https://docs.sqlalchemy.org/en/20/core/sqlelement.html#sqlalchemy.sql.expression.text)
- [SQLAlchemy 2.0 — `Connection.execute()`](https://docs.sqlalchemy.org/en/20/core/connections.html#sqlalchemy.engine.Connection.execute)
- [SQLAlchemy 2.0 — Insert expressions](https://docs.sqlalchemy.org/en/20/core/dml.html)
