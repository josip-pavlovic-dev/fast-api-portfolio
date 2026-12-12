# 07 — Podešavanja, zaključavanje i bezbednost u PostgreSQL-u

Ova lekcija prati [SQLite lekciju 07](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md), ali polazi od važne razlike: SQLite je biblioteka koja radi nad datotekom i podešavanjima konekcije, dok je PostgreSQL serverski sistem sa sesijama, transakcijama, privilegijama, mrežnom autentifikacijom i konkurentnim pristupom podacima.

U ovoj lekciji proverićemo efektivna podešavanja servera i sesije, prepoznaćemo čekanje na zaključavanje, ograničićemo trajanje upita i pregledati kontrolu pristupa. Praktični primeri nad Brightwater bazom su isključivo za čitanje; simulacija čekanja koristi samo transakcioni advisory lock u bazi `sql_learning`, bez menjanja poslovnih podataka ili šeme.

> **Bezbednosna napomena za trenutno lokalno okruženje:** provera efektivnih privilegija je pokazala da lokalna uloga može imati neka prava pisanja nad Brightwater bazom, iako se ona u kursu koristi kao referentna baza za čitanje. Podešavanje `default_transaction_read_only` i konvencija da se baza ne menja nisu isto što i ograničene privilegije. Zato Brightwater skripte eksplicitno otvaraju read-only transakciju, prikazuju stvarne privilegije i ne izvršavaju DDL ili DML; rezultate privilegija proveri ponovo ako se lokalna konfiguracija promeni.

## 1. Podešavanja sesije i transakcije

PostgreSQL runtime parametar, poznat i kao GUC (_Grand Unified Configuration_), predstavlja konfiguracionu vrednost koju server, sesija ili transakcija mogu koristiti. Za razliku od SQLite `PRAGMA` naredbi, koja često menja stanje konkretne SQLite konekcije, PostgreSQL GUC može imati različite podrazumevane vrednosti i opseg važenja: server, bazu, rolu, sesiju ili jednu transakciju. Pogled na `pg_settings` prikazuje efektivnu vrednost, jedinicu, izvor i kontekst promene; `SHOW` i `current_setting()` su jednostavniji načini čitanja pojedinačnih vrednosti.

```sql
SELECT
    name,
    setting,
    unit,
    context,
    source
FROM pg_settings
WHERE name IN (
    'lock_timeout',
    'statement_timeout',
    'idle_in_transaction_session_timeout',
    'transaction_timeout',
    'default_transaction_read_only'
)
ORDER BY name;

SHOW lock_timeout;
SELECT current_setting('transaction_read_only');
```

`context` u `pg_settings` opisuje kada se parametar može menjati, a `source` pokazuje odakle dolazi njegova trenutno efektivna vrednost; nijedna od tih kolona nije zamena za proveru privilegija. Neki parametri mogu da se menjaju tokom sesije, neki samo pri pokretanju sesije, a pojedina podešavanja zahtevaju administratorske privilegije ili ponovno učitavanje konfiguracije servera.

| Način podešavanja                               | Opseg i trajanje                                                                              | Tipična namena                                                                                            |
| ----------------------------------------------- | --------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `SET name = value`                              | Sesija; traje do promene, `RESET`-a ili zatvaranja konekcije.                                 | Privremena izmena za interaktivnu sesiju; u connection pool-u može ostati na ponovo korišćenoj konekciji. |
| `SET LOCAL name = value`                        | Trenutna transakcija; vraća prethodnu vrednost na `COMMIT` ili `ROLLBACK`.                    | Timeout ili druga postavka koja treba da važi samo tokom jedne transakcije.                               |
| `SET TRANSACTION ...`                           | Samo trenutna transakcija; izolacija i read-only režim postavljaju se na početku transakcije. | Izričito ograničavanje konkretne jedinice rada.                                                           |
| `ALTER ROLE ... SET` / `ALTER DATABASE ... SET` | Podrazumevana vrednost pri otvaranju budućih sesija te role ili baze.                         | Administrativno podešavanje odobreno za ograničen opseg.                                                  |
| `ALTER SYSTEM`                                  | Podešavanje celog serverskog klastera koje se upisuje u serversku konfiguraciju.              | Administracija servera; nije deo kursnih demonstracija.                                                   |

`SET LOCAL` mora da se izvrši dok je transakcija otvorena. Kada se transakcija vrati ili potvrdi, podešavanje se automatski vraća na prethodnu vrednost, što je sigurnije od `SET` kada aplikacija ponovo koristi konekcije iz pool-a.

```sql
BEGIN;
SET LOCAL lock_timeout = '400ms';
SET LOCAL statement_timeout = '5s';

SELECT
    current_setting('lock_timeout') AS lock_timeout,
    current_setting('statement_timeout') AS statement_timeout;

ROLLBACK;

SELECT
    current_setting('lock_timeout') AS lock_timeout_after_rollback,
    current_setting('statement_timeout') AS statement_timeout_after_rollback;
```

`lock_timeout` prekida naredbu samo kada ona predugo čeka da dobije zaključavanje; vremensko ograničenje primenjuje se na svaki pokušaj pribavljanja zaključavanja. `statement_timeout` ograničava ukupno vreme izvršavanja pojedinačne naredbe, a `idle_in_transaction_session_timeout` prekida sesiju koja predugo ne radi dok joj je transakcija još otvorena. PostgreSQL 19 sadrži i `transaction_timeout`, koji ograničava ukupno trajanje transakcije i može prekinuti celu sesiju. Vrednost `0` kod ovih timeout-a znači da ograničenje nije aktivno.

Ovi timeout-i nisu sinonimi i ne obezbeđuju automatski ponovni pokušaj. Ako `lock_timeout` ili `statement_timeout` prekine naredbu unutar eksplicitne transakcije, transakcija je u stanju greške i aplikacija mora da je vrati (`ROLLBACK`) pre nego što nastavi. Timeout ograničava koliko dugo jedna operacija može čekati ili raditi; ponovni pokušaj je zasebna odluka aplikacije, koja mora da uzme u obzir idempotentnost i stanje transakcije.

### Read-only transakcija nije isto što i read-only uloga

`SET TRANSACTION READ ONLY` ili `BEGIN READ ONLY` ograničava jednu transakciju: ona ne može menjati trajne tabele, ali read-only status transakcije sam po sebi nije trajna ACL zabrana, a privremeni objekti mogu imati drugačiji tretman. `default_transaction_read_only=on` je početna vrednost novih transakcija, a ne privilegija koja uklanja prava upisa sa role. Stvarna kontrola pristupa dolazi od privilegija i vlasništva nad objektima.

Zato skripta za Brightwater proverava `transaction_read_only` i koristi eksplicitnu read-only transakciju, ali dodatno prikazuje efektivna prava role pomoću `has_database_privilege()`, `has_schema_privilege()` i `has_table_privilege()`. U bezbedno projektovanom okruženju referentni korisnik treba da ima samo neophodna prava čitanja; sesijski prekidač nije zamena za tu konfiguraciju.

## 2. Konkurentni rad i zaključavanja

PostgreSQL koristi MVCC (_Multi-Version Concurrency Control_), mehanizam koji čuva verzije redova tako da čitalac obično može da čita konzistentan snimak podataka dok druga transakcija upisuje. Zbog toga PostgreSQL nema SQLite-ov model „jedan pisac za celu bazu“: nezavisni upisi mogu napredovati paralelno, dok se operacije koje se sukobljavaju čekaju, mogu biti odbijene timeout-om ili mogu učestvovati u deadlock-u.

Zaključavanje je koordinacioni mehanizam koji sprečava dve transakcije da istovremeno izvrše međusobno neusaglašene operacije. PostgreSQL koristi zaključavanja na nivou tabela i redova, kao i interne zaključavanja drugih objekata. Čitaoci i pisači se često ne blokiraju međusobno, ali DDL, eksplicitni `LOCK`, `SELECT ... FOR UPDATE` i konkurentne promene istih redova mogu čekati. Tačan konflikt zavisi od lock mode-a i objekta, a ne samo od činjenice da dve transakcije rade istovremeno.

`pg_locks` prikazuje zahteve i stečena zaključavanja koja vodi PostgreSQL lock manager. Nije potpuna lista svakog zaključanog reda: zaključavanje reda može biti vidljivo kroz čekanje na identifikator transakcije, pa za pronalaženje sesije koja blokira drugu treba povezati `pg_stat_activity` i `pg_blocking_pids()`. Pristup detaljima drugih sesija zavisi od privilegija; u nastavku namerno ne prikazujemo SQL tekst drugih sesija.

```sql
SELECT
    activity.pid,
    activity.application_name,
    activity.wait_event_type,
    activity.wait_event,
    pg_blocking_pids(activity.pid) AS blocking_pids
FROM pg_stat_activity AS activity
WHERE activity.datname = current_database()
  AND cardinality(pg_blocking_pids(activity.pid)) > 0
ORDER BY activity.pid;

SELECT
    locktype,
    mode,
    granted,
    count(*) AS lock_count
FROM pg_locks
WHERE pid = pg_backend_pid()
GROUP BY locktype, mode, granted
ORDER BY locktype, mode, granted;
```

`pg_blocking_pids()` vraća PID-ove procesa koji trenutno sprečavaju navedenu sesiju da dobije zaključavanje. Prazan rezultat znači da u trenutku provere nema vidljivog blokatora, ali ne dokazuje da se čekanje nije dogodilo ranije ili da se neće dogoditi kasnije. Dijagnostički upit je snimak trenutka, ne istorijski log.

Deadlock je ciklus čekanja u kom se transakcije međusobno blokiraju, na primer transakcija A drži zaključavanje nad redom 1 i čeka red 2, dok transakcija B drži red 2 i čeka red 1. PostgreSQL detektuje ciklus i prekida jednu transakciju sa SQLSTATE `40P01`; aplikacija treba da vrati transakciju i tek zatim, ako je bezbedno, ponovi celu logičku operaciju. Kratke transakcije, stabilan redosled zaključavanja i dobro izabrani indeksi smanjuju rizik, ali ne uklanjaju potrebu da se deadlock greška obradi.

### Vežba sa transaction-scoped advisory lock-om

Advisory lock je aplikaciono dogovoreno zaključavanje: PostgreSQL ga ne vezuje automatski za konkretan red ili tabelu, već ga dve sesije koriste kada poštuju isti ključ. Transaction-scoped varijanta `pg_advisory_xact_lock()` automatski se oslobađa kada se transakcija potvrdi ili vrati. Advisory lock ključevi pripadaju serverovom prostoru zaključavanja, a ne samo jednoj bazi, pa ih treba imenovati ili generisati pažljivo i koristiti samo kada postoji dogovor među aplikacijama.

U bezbednoj Python vežbi druga konekcija postavlja `lock_timeout` samo za svoju transakciju, zatim pokuša da dobije isti advisory lock koji drži prva konekcija. Očekivani rezultat je SQLSTATE `55P03` zbog timeout-a; vežba posle toga vraća obe transakcije. Ne kreira se tabela, ne menja se red, a zaključavanje ne preživljava zatvaranje konekcija.

Istu ideju možeš ručno videti kroz dve `psql` sesije povezane na `sql_learning` na portu `5433`. U sesiji A prvo proveri da je `pg_try_advisory_xact_lock()` vratio `true`, pa ostavi transakciju otvorenu:

```sql
BEGIN;
SELECT pg_try_advisory_xact_lock(
    hashtextextended('course:12_07:lock-demo', 0)
) AS lock_acquired;
```

U sesiji B koristi isti ključ i kratak timeout. Očekuje se greška `55P03`; posle greške izvrši `ROLLBACK` u sesiji B, a zatim i u sesiji A. Ako sesija A nije dobila lock, nemoj nastaviti test sa sesijom B.

```sql
BEGIN;
SET LOCAL lock_timeout = '400ms';
SELECT pg_advisory_xact_lock(
    hashtextextended('course:12_07:lock-demo', 0)
);
ROLLBACK;
```

## 3. Kontrola pristupa i zaštita aplikacije

PostgreSQL ulogu (_role_) koristi kao identitet i nosioca privilegija; uloga može imati pravo prijave (`LOGIN`) ili služiti samo kao grupa privilegija. Najmanje privilegije znače da aplikaciona uloga dobije samo neophodan pristup, na primer `CONNECT` nad bazom, `USAGE` nad šemom i `SELECT` nad potrebnim tabelama, a ne vlasništvo ili administratorske atribute. `GRANT`/`REVOKE` i promene rola su administrativne operacije; ova lekcija ih ne izvršava nad Brightwater-om, `sql_learning` ili bazom aplikacije.

Privilegije postoje na različitim nivoima. Pravo `CONNECT` na bazu ne daje automatski pristup tabelama; `USAGE` na šemi omogućava razrešavanje objekata, ali samo po sebi ne daje `SELECT`; pravo nad tabelom ne daje pravo kreiranja novih tabela u šemi. `CREATEDB`, `CREATEROLE`, `SUPERUSER` i `BYPASSRLS` su posebni atributi role i ne treba ih dodeljivati običnom runtime korisniku.

```sql
SELECT
    current_user,
    has_database_privilege(current_user, current_database(), 'CONNECT')
        AS can_connect,
    has_database_privilege(current_user, current_database(), 'CREATE')
        AS can_create_schema,
    has_schema_privilege(current_user, 'public', 'USAGE')
        AS can_use_public_schema,
    has_schema_privilege(current_user, 'public', 'CREATE')
        AS can_create_in_public,
    has_table_privilege(current_user, 'public.products', 'SELECT')
        AS can_select_products,
    has_table_privilege(current_user, 'public.products', 'INSERT')
        AS can_insert_products;

SELECT
    rolname,
    rolsuper,
    rolcreaterole,
    rolcreatedb,
    rolreplication,
    rolbypassrls
FROM pg_roles
WHERE rolname = current_user;
```

Rezultat ovih provera zavisi od lokalnog korisnika, vlasništva i eksplicitnih ili nasleđenih privilegija; nemoj pretpostaviti da je svaka vrednost `false`. Čak i kada SQLAlchemy engine ima `default_transaction_read_only=on`, zaseban upit za ACL može pokazati da uloga i dalje ima pravo upisa. Kursni kod zbog toga proverava privilegije kao dijagnostiku i ne tretira read-only postavku kao bezbednosnu granicu.

Row-Level Security (RLS) je kontrola koja može ograničiti koje redove određena uloga čita ili menja, prema pravilima (`POLICY`) na tabeli. RLS dopunjuje, a ne zamenjuje privilegije na tabeli; vlasnik tabele obično zaobilazi RLS, osim kada se namerno uključi `FORCE ROW LEVEL SECURITY`, dok superuser i uloge sa `BYPASSRLS` takođe mogu zaobići politike. Zato se RLS testira kroz stvarnu aplikacionu ulogu, ne samo kao vlasnik šeme.

### Konekcije, autentifikacija i mrežni kanal

`pg_hba.conf` je serverska konfiguraciona datoteka koja određuje koje kombinacije baze, role, klijentske adrese, transporta i autentifikacije mogu da se povežu. PostgreSQL koristi prvi red koji se poklapa; ako autentifikacija tog reda ne uspe, server ne pokušava sledeći HBA red. Zbog toga je redosled pravila bitan, a promenu treba testirati i odobriti kao serversku konfiguraciju, ne ubacivati u kursni SQL fajl.

Za lozinke se prednost daje mehanizmu SCRAM-SHA-256 kada ga okruženje podržava. Tajne ne čuvaj u SQL, Python ili Bash fajlovima i ne stavljaj lozinku u komandnu istoriju; za lokalni `psql` može se koristiti odgovarajuće zaštićen `.pgpass` fajl, uz restriktivne dozvole sistema datoteka. Produkcioni tok koristi upravljanje tajnama koje odgovara platformi.

TLS (_Transport Layer Security_) štiti podatke tokom mrežnog prenosa. Klijent koji se povezuje preko mreže treba da koristi proveru sertifikata i imena servera, na primer `sslmode=verify-full`, kada su sertifikati ispravno postavljeni. `pg_stat_ssl` može prikazati stanje TLS-a za trenutnu konekciju; `ssl=false` nad lokalnim Unix socket-om znači da se ne koristi TLS transport, ali ne govori ništa o TLS-u na drugoj TCP konekciji.

### SQL injection i pouzdani parametri

SQL injection nastaje kada se nepouzdan tekst spoji sa SQL sintaksom tako da korisnički unos postane deo naredbe. Vrednosti podataka prenosi kao bind parametre, a ne interpolacijom u f-string ili konkatenacijom. Parametrizacija čuva razliku između koda i vrednosti, ali ne može da parametrizuje naziv tabele, kolone ili smer sortiranja; dinamičke identifikatore kontroliši eksplicitnom allowlist-om ili API-jem koji bezbedno kvotira identifikatore.

```python
from sqlalchemy import text

search_term = "O'Reilly"
row = session.execute(
    text("SELECT :search_term AS bound_value"),
    {"search_term": search_term},
).one()
```

U Python vežbi isti princip se proverava nad Brightwater konekcijom bez izvršavanja dinamičkog SQL-a. Vrednost koja sadrži apostrof vraća se kao jedan tekstualni podatak; ona ne menja strukturu upita.

## 4. Šta se razlikuje od SQLite-a?

| Tema                   | SQLite                                                                                                                                             | PostgreSQL                                                                                                                        |
| ---------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| Podešavanje konekcije  | `PRAGMA` često podešava konkretnu SQLite konekciju; neka podešavanja su vezana za datoteku ili režim rada.                                         | GUC podešavanja mogu važiti za server, bazu, rolu, sesiju ili transakciju; opseg se proverava kroz dokumentaciju i `pg_settings`. |
| Čekanje na upis        | `busy_timeout` određuje koliko SQLite konekcija čeka na zaključavanje; SQLite i dalje ograničava konkurentne pisce prema journal modu i konfliktu. | `lock_timeout` važi za čekanje na pojedinačno zaključavanje, dok MVCC omogućava nezavisnim čitaocima i piscima da rade paralelno. |
| Otklanjanje blokade    | Obično se analizira stanje baze/datoteke i konkretna SQLite konekcija.                                                                             | `pg_locks`, `pg_stat_activity` i `pg_blocking_pids()` daju serveru vidljivu dijagnostiku sesija i čekanja.                        |
| Kontrola pristupa      | Pristup datoteci i dozvole operativnog sistema predstavljaju važnu bezbednosnu granicu.                                                            | Pristup se deli između mrežne autentifikacije, rola, privilegija objekata, opcionog RLS-a i zaštite servera.                      |
| Read-only rad          | SQLite konekcija može biti otvorena u read-only režimu.                                                                                            | PostgreSQL ima read-only transakcije i privilegije; jedno ne zamenjuje drugo.                                                     |
| Povezivanje parametara | API zavisi od SQLite biblioteke/driver-a.                                                                                                          | SQLAlchemy i psycopg koriste bind parametre; ne interpolirati vrednosti u SQL string.                                             |

`busy_timeout` i `lock_timeout` nisu direktni ekvivalenti. SQLite timeout je deo njegovog modela čekanja na zaključavanje, dok PostgreSQL može čekati na različite tipove objekata i ima više zasebnih timeout-a za lock, statement, neaktivnu transakciju i trajanje transakcije. Prenesi nameru postavke, ne samo isto ime ili broj milisekundi.

## 5. Bezbedan tok za kursne primere

Sledeći dijagram prikazuje zašto prvo proveravamo cilj, zatim biramo read-only ili scratch putanju, pa tek onda izvršavamo primer:

```mermaid
flowchart TD
    A[Pokreni runner iz root-a repozitorijuma] --> B{PostgreSQL 19 na portu 5433?}
    B -- Ne --> C[Prekini bez izvršavanja SQL-a]
    B -- Da --> D{Koja je ciljna baza?}
    D -- Brightwater --> E[REPEATABLE READ READ ONLY]
    E --> F[Provera podešavanja, privilegija, SSL-a i lock-ova]
    D -- sql_learning --> G[Provera read-write scratch baze]
    G --> H[SET LOCAL i advisory-lock demonstracija]
    H --> I[ROLLBACK transakcije; oslobodi lock]
    F --> J[Ne menjaj Brightwater podatke ili šemu]
```

Za celu demonstraciju iz korena repozitorijuma pokreni:

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/18_postgresql_settings_locking_security.sh
```

Runner prvo proverava dostupnost PostgreSQL 19 i stvarnu bazu/port/verziju. Brightwater skriptu pokreće unutar `REPEATABLE READ READ ONLY` transakcije i dodatno proverava `transaction_read_only`; podešavanja i lock timeout demonstracija rade u `sql_learning`, a Python primer izričito vraća obe advisory-lock transakcije. Ako preflight ne odgovara očekivanom cilju ili režimu, primer se zaustavlja umesto da nastavi nad nepoznatom bazom.

Čisti SQL fajlovi su u [PostgreSQL SQL folderu](../sql/README.md), a automatizovani tok je u [CLI folderu](../playground/cli/README.md). Brightwater SQL fajl zahteva read-only transakciju i zato ga najbezbednije pokreće runner; ne uklanjaj preflight i ne izvršavaj fajl nad drugim bazama. Nema zasebnog `.txt` CLI primera jer se tema proverava običnim SQL-om i Bash runner-om, a ne specifičnim `psql` meta-komandama.

## 6. Veza sa SQLAlchemy 2.0

Brightwater SQLAlchemy paket izlaže `SessionLocal` sa `default_transaction_read_only=on`; ipak, primer prvo šalje `SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY` i proverava cilj, port, PostgreSQL verziju i trenutni read-only režim. To čini očekivani režim vidljivim u samom toku koda, dok zaseban ACL upit podseća da sesijsko podešavanje ne uklanja privilegije uloge.

Za transakcioni timeout koristi `set_config()` sa vezanim parametrima i trećim argumentom `true`, koji označava da važi lokalno za transakciju. Time vrednost ne ostaje na konekciji kada je connection pool kasnije pozajmi drugoj sesiji:

```python
session.execute(
    text("SELECT set_config('lock_timeout', :timeout, true)"),
    {"timeout": "400ms"},
)
```

Primer za zaključavanje koristi dve SQLAlchemy konekcije ka `sql_learning` sa `NullPool`, kako bi se osiguralo da demonstracija ima dva nezavisna PostgreSQL backend-a. Prva transakcija uzima nasumičan advisory lock ključ, druga čeka uz transaction-local `lock_timeout`, a kod prihvata samo očekivani SQLSTATE `55P03`; u `finally` bloku vraća obe transakcije i proverava da je `lock_timeout` vraćen na prethodnu vrednost. Vežba ne koristi ORM modele jer ne čita niti menja poslovne tabele.

Bind parametri ostaju obavezni kada se koristi `text()` sa korisničkim ili spoljnim vrednostima. Parametrizacija sprečava da vrednost promeni SQL sintaksu, ali za dinamičke nazive tabela i kolona koristi se odobrena lista identifikatora ili odgovarajući SQLAlchemy API, a ne bind parametar za identifikator.

## 7. Samoprovera

1. Objasni razliku između `SET`, `SET LOCAL` i `ALTER ROLE ... SET`, posebno kada se konekcija vraća u connection pool.
2. Zašto `lock_timeout` ne može da zameni `statement_timeout`, `idle_in_transaction_session_timeout` i retry logiku?
3. Koji SQLSTATE očekuješ kada sesija B ne dobije advisory lock u zadatom roku, i zašto nakon toga moraš da izvršiš `ROLLBACK`?
4. Zašto `pg_locks` nije uvek direktan spisak svih zaključanih redova i koju ulogu ima `pg_blocking_pids()`?
5. Zašto `default_transaction_read_only=on` nije ekvivalent read-only PostgreSQL ulozi, i koje provere u skripti prikazuju stvarne privilegije?
6. Objasni razliku između prava `CONNECT`, `USAGE`, `CREATE` i `SELECT`, kao i zašto RLS ne zamenjuje privilegije nad tabelom.
7. Zašto TLS stanje preko lokalnog Unix socket-a ne dokazuje da TCP konekcija koristi TLS?
8. Zašto bind parametri štite vrednosti, ali ne mogu da predstavljaju naziv tabele ili kolone?
9. Pokreni runner i proveri da li je Brightwater transakcija ostala read-only, da li je timeout vraćen posle `ROLLBACK`-a i da li je advisory lock oslobođen.

## Sažetak

- PostgreSQL GUC podešavanja imaju različite opsege; `SET LOCAL` je namenjen jednoj transakciji i vraća vrednost na njenom kraju.
- `lock_timeout`, `statement_timeout`, `idle_in_transaction_session_timeout` i `transaction_timeout` ograničavaju različite vrste čekanja ili trajanja.
- MVCC omogućava širi paralelizam nego SQLite-ov model upisa; `pg_locks` i `pg_blocking_pids()` pomažu da se dijagnostikuju stvarni konflikti.
- Read-only transakcija sprečava upise u toj transakciji, ali nije zamena za najmanje privilegije role.
- Bezbedna PostgreSQL aplikacija koristi uloge sa najmanjim privilegijama, odobrenu HBA/TLS konfiguraciju, zaštićene tajne i bind parametre.
- Brightwater ostaje referentna baza samo za čitanje; primeri podešavanja i lock timeout-a rade u `sql_learning` i završavaju se vraćanjem transakcija.

## Zvanična dokumentacija

- [PostgreSQL 19 — Client Connection Defaults](https://www.postgresql.org/docs/19/runtime-config-client.html)
- [PostgreSQL 19 — `SET`](https://www.postgresql.org/docs/19/sql-set.html)
- [PostgreSQL 19 — `SET TRANSACTION`](https://www.postgresql.org/docs/19/sql-set-transaction.html)
- [PostgreSQL 19 — `pg_settings`](https://www.postgresql.org/docs/19/view-pg-settings.html)
- [PostgreSQL 19 — `pg_locks`](https://www.postgresql.org/docs/19/view-pg-locks.html)
- [PostgreSQL 19 — funkcije za informacije o sesijama i blokatorima](https://www.postgresql.org/docs/19/functions-info.html)
- [PostgreSQL 19 — Row Security Policies](https://www.postgresql.org/docs/19/ddl-rowsecurity.html)
- [PostgreSQL 19 — `pg_hba.conf`](https://www.postgresql.org/docs/19/auth-pg-hba-conf.html)
- [PostgreSQL 19 — Password Authentication](https://www.postgresql.org/docs/19/auth-password.html)
- [PostgreSQL 19 — SSL/TLS](https://www.postgresql.org/docs/19/ssl-tcp.html)
- [SQLAlchemy 2.0 — Bound Parameters](https://docs.sqlalchemy.org/en/20/core/sqlelement.html#sqlalchemy.sql.expression.bindparam)
