# 01 — `BETWEEN` u PostgreSQL-u

## Cilj lekcije

`BETWEEN` proverava da li se vrednost nalazi unutar zadatog opsega. PostgreSQL, kao i SQLite, uključuje donju i gornju granicu. `PostgreSQL` je relacioni sistem za upravljanje bazama podataka, odnosno DBMS (_Database Management System_): server čuva podatke i obrađuje upite, dok klijent kao `psql` šalje SQL naredbe. U ovoj lekciji fokus je na tome kako PostgreSQL poredi vrednosti čiji tipovi su definisani u šemi.

Važno je odmah razlikovati prenosivu SQL logiku od ponašanja konkretnog sistema. Značenje uključivih granica i logika `NULL` zajednički su SQL koncepti; tipizirani datumi i vremenske zone, način razrešavanja tipova i `BETWEEN SYMMETRIC` zahtevaju posebnu pažnju u PostgreSQL-u. SQLite često čuva datume i vremena kao tekst ili brojeve, dok PostgreSQL ima zasebne tipove kao `date`, `timestamp` i `timestamptz`.

Kolona u PostgreSQL-u ima deklarisan tip, ali to ne znači da PostgreSQL nikada ne pretvara tipove: za neke povezane tipove postoji implicitna konverzija, dok nekompatibilna poređenja mogu završiti greškom. Zato u objašnjenjima koristimo kompatibilne vrednosti i eksplicitne tipizirane literale kada želimo da tip bude očigledan.

`NULL` označava vrednost koja nedostaje ili nije poznata. Poređenje koje zavisi od `NULL` često daje `UNKNOWN` („nepoznato“), a ne `TRUE` ili `FALSE`; kasnije ćemo videti kako to utiče na `BETWEEN` i `WHERE`.

`BETWEEN SYMMETRIC` je dodatna mogućnost koju PostgreSQL podržava, a SQLite ne prihvata. Vremenski opseg treba graditi prema stvarnom tipu kolone, dok tekstualni redosled određuje **kolacija** — skup pravila po kojima se tekst poredi i sortira.

Ovo je PostgreSQL par SQLite lekcije [`BETWEEN`](../../sqlite_for_beginners/04_some_sqlite_operators/01_sqlite_BETWEEN_operator.md). PostgreSQL oblast 04 nastavlja se lekcijom o [`IN` i `NOT IN`](./02_postgresql_IN_operator.md).

---

## Osnovni oblik i uključive granice

Osnovni oblik je:

```sql
izraz BETWEEN donja_granica AND gornja_granica
```

`BETWEEN` se najčešće koristi u `WHERE` uslovu, ali se može pojaviti i u drugim logičkim izrazima. Njegov opseg je **zatvoren interval**, zapisan matematički kao `[donja_granica, gornja_granica]`; uglaste zagrade znače da su obe krajnje vrednosti uključene. Uslov je tačan kada vrednost nije manja od donje i nije veća od gornje granice:

```mermaid
flowchart LR
    below["Vrednost ispod opsega<br/>nije uključena"] --> lower["Donja granica<br/>uključena"]
    lower --> inside["Vrednosti unutar opsega"]
    inside --> upper["Gornja granica<br/>uključena"]
    upper --> above["Vrednost iznad opsega<br/>nije uključena"]
```

Proverimo granice i vrednosti izvan opsega:

```sql
SELECT
    5 BETWEEN 5 AND 10 AS donja_granica,
    10 BETWEEN 5 AND 10 AS gornja_granica,
    4 BETWEEN 5 AND 10 AS ispod_opsega,
    11 BETWEEN 5 AND 10 AS iznad_opsega;
```

PostgreSQL vraća `TRUE`, `TRUE`, `FALSE`, `FALSE`. Tip rezultata je `boolean`; `psql` ga obično prikazuje kao `t` ili `f`.

Za obične, uporedive vrednosti, `5 BETWEEN 1 AND 10` ima isto logičko značenje kao dve nejednakosti povezane operatorom `AND`:

```sql
5 >= 1 AND 5 <= 10
```

Koristi `BETWEEN` kada poslovno pravilo traži opseg sa uključenim krajevima. Ako gornja granica treba da bude isključena, koristi `vrednost < gornja_granica`; ako donja treba da bude isključena, koristi `vrednost > donja_granica`. Nemoj menjati samu granicu za najmanju moguću decimalu ili sekundu — takav pristup zavisi od preciznosti tipa.

U Chinook šemi `invoices.total` je `NUMERIC(10,2)`, pa možeš filtrirati iznose ovako:

```sql
SELECT invoice_id, billing_country, total
FROM invoices
WHERE total BETWEEN 5.00 AND 10.00
ORDER BY total, invoice_id
LIMIT 10;
```

`NUMERIC(10,2)` je decimalni tip sa najviše deset cifara ukupno, od kojih su dve iza decimalne tačke. Ovaj upit uključuje iznose `5.00` i `10.00`; `ORDER BY` određuje redosled, a `LIMIT 10` samo ograničava broj vraćenih redova. Uslov opsega i ograničavanje rezultata su zasebni delovi upita.

---

## Obrnute granice: `BETWEEN` i `BETWEEN SYMMETRIC`

Obični `BETWEEN` **ne preuređuje** granice:

```sql
SELECT
    7 BETWEEN 10 AND 5 AS ordinary_between,
    7 BETWEEN SYMMETRIC 10 AND 5 AS symmetric_between,
    7 NOT BETWEEN SYMMETRIC 10 AND 5 AS not_symmetric_between;
```

Rezultati su `FALSE`, `TRUE`, `FALSE`. Ovo pokazuje da obični `BETWEEN` zahteva da donja granica bude manja ili jednaka gornjoj, dok `BETWEEN SYMMETRIC` automatski sortira granice za poređenje.

- `7 BETWEEN 10 AND 5` ne prolazi: vrednost ne može istovremeno biti bar 10 i najviše 5. Ovo je zato što obični `BETWEEN` ne preuređuje granice.

- `7 BETWEEN SYMMETRIC 10 AND 5` sortira krajeve za potrebe poređenja; opseg se ponaša kao `BETWEEN 5 AND 10`. Dakle, redosled granica nije bitan kada se koristi `SYMMETRIC`.

- `NOT BETWEEN SYMMETRIC` negira tako dobijen rezultat. Drugim rečima, vraća `TRUE` kada vrednost nije unutar simetričnog opsega, bez obzira na redosled granica.

`BETWEEN SYMMETRIC` je podržan u PostgreSQL-u, ali SQLite nema tu sintaksu. Koristi ga samo ako namerno želiš da prihvatiš krajeve u bilo kom redosledu. Ako obrnut redosled znači grešku u korisničkom unosu, obično je jasnije validirati granice u aplikaciji nego tiho promeniti njihov redosled.

---

## Tipovi u PostgreSQL-u

Za razliku od SQLite-ovog dinamičkog tipiziranja i afiniteta, PostgreSQL kolona ima deklarisan tip. Da bi `BETWEEN` mogao da poredi izraz i granice, PostgreSQL mora da pronađe uporedive tipove i odgovarajuće operatore poređenja; neke povezane tipove može implicitno da uskladi, ali ne može proizvoljno da poredi, na primer, broj i proizvoljan tekst. **Tipizirani literal** je vrednost kojoj se tip navodi neposredno u SQL-u, poput `DATE '2025-01-31'` ili `TIMESTAMP '2025-01-31 12:00:00'`. Eksplicitno navođenje tipa olakšava čitanje primera i izbegava dvosmislenost:

```sql
SELECT
    DATE '2025-01-31'
        BETWEEN DATE '2025-01-01' AND DATE '2025-01-31'
        AS date_is_inclusive,
    7::integer BETWEEN 5::integer AND 10::integer
        AS integer_is_inclusive;
```

`DATE '...'` je datum bez vremena; `::integer` je PostgreSQL zapis za eksplicitno pretvaranje izraza u tip `integer` (_cast_). Parametre iz aplikacije prosleđuj u tipu koji odgovara koloni. PostgreSQL ponekad može da zaključi tip običnog string literala iz konteksta, ali za aplikacione bind parametre ne oslanjaj se na to da će tekstualni broj uvek biti prihvaćen kao broj.

---

## Datumski i vremenski opsezi

### Kolona tipa `date`

`date` predstavlja kalendarski datum bez sata, minuta ili vremenske zone. Ako kolona sadrži samo datume, obe granice mogu biti tipizirani datumi:

```sql
SELECT DATE '2025-01-31'
    BETWEEN DATE '2025-01-01' AND DATE '2025-01-31' AS january_date;
```

Rezultat je `TRUE`: vrednost je 31. januar i jednaka je uključenoj gornjoj granici. Zato je `BETWEEN` prirodan izbor za kolonu `date` kada želiš da uključiš oba datuma. To ne znači da isti datum kao granica obuhvata ceo dan u koloni koja čuva i vreme.

---

### Kolona tipa `timestamp without time zone`

`timestamp` je skraćeni naziv za `timestamp without time zone`: čuva kalendarski datum i vreme, ali ne identifikuje vremensku zonu ni jedinstven trenutak u svetu. Vrednost `2025-01-31 14:30:00` je samo lokalni zapis sata; bez dodatnog podatka o zoni ne možeš zaključiti da li odgovara UTC-u, Beogradu ili nekom drugom mestu. PostgreSQL poredi tipizirane vremenske vrednosti, a ne tekstualne zapise kao što to može biti slučaj u SQLite-u.

Primer ispod koristi `WITH` da definiše **CTE** (_Common Table Expression_), odnosno imenovani privremeni rezultat koji postoji samo tokom ove SQL naredbe. CTE ovde samo obezbeđuje nekoliko test-vrednosti; ne pravi tabelu i ne menja bazu.

```sql
WITH sample(occurred_at) AS (
    VALUES
        (TIMESTAMP '2025-01-31 00:00:00'),
        (TIMESTAMP '2025-01-31 14:30:00'),
        (TIMESTAMP '2025-01-31 23:59:59.999999'),
        (TIMESTAMP '2025-02-01 00:00:00')
)
SELECT
    occurred_at,
    occurred_at BETWEEN
        TIMESTAMP '2025-01-01 00:00:00'
        AND TIMESTAMP '2025-01-31 00:00:00'
        AS end_at_midnight,
    occurred_at BETWEEN
        TIMESTAMP '2025-01-01 00:00:00'
        AND TIMESTAMP '2025-01-31 23:59:59'
        AS end_at_second,
    occurred_at >= TIMESTAMP '2025-01-01 00:00:00'
        AND occurred_at < TIMESTAMP '2025-02-01 00:00:00'
        AS half_open_month
FROM sample
ORDER BY occurred_at;
```

Rezultat:

| `occurred_at`                | `end_at_midnight` | `end_at_second` | `half_open_month` |
| ---------------------------- | ----------------: | --------------: | ----------------: |
| `2025-01-31 00:00:00`        |            `TRUE` |          `TRUE` |            `TRUE` |
| `2025-01-31 14:30:00`        |           `FALSE` |          `TRUE` |            `TRUE` |
| `2025-01-31 23:59:59.999999` |           `FALSE` |         `FALSE` |            `TRUE` |
| `2025-02-01 00:00:00`        |           `FALSE` |         `FALSE` |           `FALSE` |

Granica `TIMESTAMP '2025-01-31'` znači ponoć na početku 31. januara; ne obuhvata automatski ostatak tog dana. Granica do `23:59:59` može propustiti delić sekunde; PostgreSQL podržava preciznost timestamp-a do mikrosekunde, ali oslanjanje na poslednju moguću decimalu vezuje upit za detalje tipa. Za ceo dan, mesec ili drugi vremenski period obično je pouzdaniji **poluotvoreni opseg**, koji uključuje početak perioda i isključuje početak sledećeg:

```sql
occurred_at >= TIMESTAMP '2025-01-01 00:00:00'
AND occurred_at <  TIMESTAMP '2025-02-01 00:00:00'
```

U matematičkom zapisu poluotvoreni interval je `[početak, početak_sledećeg_perioda)`: `[` označava uključenu donju granicu, a `)` isključenu gornju. Tako se obuhvataju svi trenuci januara, uključujući delove sekunde, a ponoć 1. februara ostaje izvan januarskog rezultata.

```mermaid
flowchart LR
    start["2025-01-01 00:00<br/>uključeno"] --> january["Svi trenuci januara<br/>uključujući delove sekunde"]
    january --> next_month["2025-02-01 00:00<br/>isključeno"]
```

Ovaj obrazac je prenosiva SQL tehnika, a ne posebnost PostgreSQL-a. U PostgreSQL-u je naročito koristan jer je timestamp tipizirana vrednost sa preciznošću do mikrosekunde; u SQLite-u rezultat dodatno zavisi od doslednog formata i načina čuvanja datuma.

---

### Kolona tipa `timestamp with time zone`

`timestamptz` je PostgreSQL skraćenica za `timestamp with time zone` i predstavlja određeni trenutak u vremenu. Vrednosti koje opisuju isti trenutak sa različitim UTC pomacima porede se kao isti trenutak. UTC (_Coordinated Universal Time_) je zajednička referentna vremenska skala sa pomakom `+00`; `+01` označava vreme jedan sat ispred UTC-a. PostgreSQL ne čuva originalni naziv zone kao deo `timestamptz` vrednosti, a prikazuje trenutak prema podešavanju `TimeZone` aktivne sesije — sesija je jedna konekcija klijenta sa serverom.

Za vremenski period definisan u UTC-u navedi vremensku zonu i na granicama:

```sql
WHERE occurred_at >= TIMESTAMPTZ '2025-01-01 00:00:00+00'
  AND occurred_at <  TIMESTAMPTZ '2025-02-01 00:00:00+00'
```

Ako poslovno pravilo traži kalendarski mesec u drugoj vremenskoj zoni, granice treba da predstavljaju ponoć u toj konkretnoj zoni. To je naročito važno oko prelaska na letnje ili zimsko računanje vremena, kada se u nekim zonama pomera UTC odstupanje pa lokalni dan ne mora trajati tačno 24 sata. Proveri trenutnu sesijsku zonu pomoću `SHOW TimeZone;`.

Pri poređenju `date` ili `timestamp without time zone` sa `timestamptz`, PostgreSQL mora pretvoriti vrednost bez zone u trenutak; ta konverzija koristi sesijsko podešavanje `TimeZone`. Zato su eksplicitne `TIMESTAMPTZ` granice sa vremenskim zonama često jasnije kada je kolona `timestamptz`. Kada su obe vrednosti već `timestamptz` i imaju eksplicitan pomak, promena sesijske zone menja njihov prikaz, ali ne menja koji je trenutak raniji ili kasniji.

**Važna razlika tipa:** `TIMESTAMP '2025-01-01 00:00:00+01'` je i dalje `timestamp without time zone`; PostgreSQL kod tog tipa ignoriše oznaku zone. `TIMESTAMPTZ` sa istim ulazom tumači `+01` i predstavlja odgovarajući trenutak. Proveri razliku:

```sql
SELECT
    TIMESTAMP '2025-01-01 00:00:00+01' AS timestamp_without_zone,
    TIMESTAMPTZ '2025-01-01 00:00:00+01'
        AT TIME ZONE 'UTC' AS same_instant_in_utc;
```

Prvi rezultat je `2025-01-01 00:00:00`, jer `TIMESTAMP` odbacuje pomak. Drugi je `2024-12-31 23:00:00`, jer isti trenutak sa pomakom `+01` nastupa sat ranije po UTC-u. `AT TIME ZONE 'UTC'` ovde prikazuje taj trenutak kao UTC lokalni datum i vreme.

---

## `NULL` u granici ili vrednosti

Poređenje sa `NULL` je nepoznato, pa rezultat `BETWEEN` može biti `UNKNOWN`/`NULL`, a ne `TRUE` ili `FALSE`:

```sql
SELECT
    NULL::integer BETWEEN 1 AND 10 AS null_value,
    5 BETWEEN NULL::integer AND 10 AS null_lower_bound,
    5 BETWEEN 1 AND NULL::integer AS null_upper_bound,
    5 BETWEEN NULL::integer AND 4 AS false_and_unknown,
    5 NOT BETWEEN NULL::integer AND 4 AS negated_false_and_unknown,
    NULL::integer NOT BETWEEN 1 AND 10 AS null_value_not_between,
    5 NOT BETWEEN 1 AND NULL::integer AS null_upper_bound_not_between;
```

`BETWEEN` se može razumeti kao dve provere povezane operatorom `AND`: donja granica proverava `vrednost >= donja`, a gornja `vrednost <= gornja`. SQL koristi **trovalentnu logiku**: pored `TRUE` i `FALSE`, rezultat može biti `UNKNOWN` kada nedostaje podatak potreban za poređenje. U PostgreSQL-u se takav boolean rezultat prikazuje kao `NULL`.

```mermaid
flowchart TD
    comparisons["Provera donje i gornje granice"] --> combine{"Kombinacija sa AND"}
    combine -->|"nema FALSE, obe TRUE"| true_result["TRUE"]
    combine -->|"bar jedna FALSE"| false_result["FALSE"]
    combine -->|"nema FALSE, bar jedna UNKNOWN"| unknown_result["UNKNOWN"]
    unknown_result --> negation["NOT UNKNOWN ostaje UNKNOWN"]
    unknown_result --> where_filter["WHERE odbacuje red<br/>ali ne menja rezultat"]
```

| Prva provera | Druga provera | Rezultat `AND` |
| ------------ | ------------- | -------------- |
| `TRUE`       | `TRUE`        | `TRUE`         |
| `FALSE`      | `UNKNOWN`     | `FALSE`        |
| `UNKNOWN`    | `TRUE`        | `UNKNOWN`      |
| `UNKNOWN`    | `UNKNOWN`     | `UNKNOWN`      |

Prva tri izraza vraćaju `NULL`, jer poređenje vrednosti ili granice sa `NULL` ostaje nepoznato. Četvrti vraća `FALSE`: iako je donja provera `UNKNOWN`, gornja provera `5 <= 4` je `FALSE`, a `FALSE AND UNKNOWN` je `FALSE`. Peti vraća `TRUE`, jer `NOT` negira konačni `FALSE`. Poslednja dva izraza vraćaju `NULL`; posebno, `NOT BETWEEN` ne pretvara `UNKNOWN` u `TRUE`.

`WHERE` zadržava samo redove čiji uslov je `TRUE`; redovi za koje je uslov `FALSE` ili `UNKNOWN` ne prolaze filter. To ne znači da se `UNKNOWN` pretvara u `FALSE`: ako želiš da proveriš da li vrednost nedostaje, napiši `IS NULL`, a ne `= NULL`, `BETWEEN` ili `NOT BETWEEN`.

---

## Tekst i kolacija

`BETWEEN` može da poredi i tekst, ali se tekstualni redosled određuje kolacijom. Kolacija je skup pravila za poređenje i sortiranje teksta; ona može odrediti kako se tretiraju velika i mala slova, akcenti i jezički redosled. PostgreSQL koristi podrazumevanu kolaciju baze ili kolonu možeš izričito uporediti pomoću `COLLATE`. Zbog toga nemoj automatski pretpostaviti isto ponašanje kao SQLite `BINARY`, `NOCASE` ili `RTRIM`.

Kolacija `"C"` koristi deterministički redosled bajtova; za prikazane ASCII znakove taj redosled odgovara njihovim ASCII kodovima. Primer namerno koristi `COLLATE "C"` kako bi rezultat bio predvidljiv:

```sql
WITH names(name) AS (
    VALUES ('A'), ('Bach'), ('M'), ('Mountain'), ('Zebra')
)
SELECT
    name,
    name COLLATE "C" BETWEEN 'A' AND 'M' AS between_A_and_M
FROM names
ORDER BY name COLLATE "C";
```

`A`, `Bach` i `M` prolaze ovaj opseg, dok `Mountain` ne prolazi: pri leksikografskom poređenju tačan tekst `M` dolazi pre dužeg teksta `Mountain`. Zato `BETWEEN 'A' AND 'M'` nije pretraga prefiksa i ne bira pouzdano sve nazive koji počinju slovima od A do M. Za uslov „počinje sa“ koristi operator obrasca; `LIKE` i PostgreSQL-ov `ILIKE` obrađuju obrasce, dok `GLOB` pripada SQLite-u i nema isti operator u PostgreSQL-u.

---

## Kombinovanje sa drugim `WHERE` uslovima

`AND` između granica pripada sintaksi `BETWEEN`; dodatni uslovi dolaze posle celog predikata:

```sql
SELECT invoice_id, billing_country, total
FROM invoices
WHERE total BETWEEN 5.00 AND 10.00
  AND (billing_country = 'USA' OR billing_country = 'Canada')
ORDER BY total, invoice_id;
```

Zagrade oko `OR` jasno određuju da se izbor države primenjuje zajedno sa opsegom. Ako se granice ili kolone mogu menjati u aplikaciji, validiraj ih pre nego što pošalješ upit.

---

## Indeksi i plan upita — samo osnovna ideja

Indeks je dodatna struktura podataka koja bazi može ubrzati pronalaženje redova, uz cenu prostora i održavanja pri izmenama. PostgreSQL-ov podrazumevani tip indeksa je **B-tree** (_balanced tree_), uređena struktura pogodna za jednakost i raspon pretrage. Zbog toga uslov `BETWEEN` nad indeksiranom kolonom može biti podoban za indeksni raspon, ali to **ne garantuje** da će planer upita izabrati indeks: planer procenjuje trošak mogućih planova na osnovu veličine tabele, statistika i očekivanog broja redova. Za malu tabelu ili uslov koji vraća veliki deo redova sekvencijalno skeniranje — pregled redova redom iz tabele — može biti jeftinije.

`EXPLAIN` prikazuje plan koji PostgreSQL namerava da koristi; `EXPLAIN ANALYZE` izvršava upit i dopunjava plan stvarnim merenjima. Za čitanje konkretnog plana, a ne radi prisiljavanja indeksa, možeš probati:

```sql
EXPLAIN
SELECT invoice_id, total
FROM invoices
WHERE total BETWEEN 5.00 AND 10.00;
```

Nemoj dodavati indeks samo zato što vidiš `BETWEEN`; indeksiranje se uči kao posebna tema i proverava se na stvarnom upitu i podacima.

---

## Poređenje sa SQLite-om

| Tema                | PostgreSQL                                                                                                                                              | SQLite                                                                               |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| Uključive granice   | `BETWEEN` uključuje oba kraja                                                                                                                           | Isto                                                                                 |
| Obrnute granice     | Obični `BETWEEN` ne preuređuje krajeve; podržan je i `BETWEEN SYMMETRIC`                                                                                | `BETWEEN SYMMETRIC` nije podržan                                                     |
| Datumi i vreme      | Zasebni tipovi `date`, `timestamp` i `timestamptz`                                                                                                      | Datum/vreme se obično čuvaju kao tekst, realan broj ili ceo broj                     |
| Vremensko poređenje | PostgreSQL poredi tipizirane datumske i vremenske vrednosti; `timestamptz` predstavlja trenutak, dok zona utiče na tumačenje ulaza bez zone i na prikaz | SQLite nema poseban tip za datum/vreme; poređenje zavisi od načina čuvanja i formata |
| `NULL`              | Trovalentna logika: rezultat može biti `UNKNOWN`/`NULL`                                                                                                 | Isto osnovno SQL ponašanje                                                           |
| Tipovi granica      | Deklarisani tipovi i dostupni operatori određuju koje poređenje je moguće; implicitne konverzije postoje za neke tipove                                 | Afinitet i klase skladištenja mogu uticati na poređenje                              |
| Kolacija            | Podrazumevana ili eksplicitna kolacija određuje redosled teksta                                                                                         | `BINARY`, `NOCASE` i `RTRIM` su česti ugrađeni izbori                                |

Prenosivi SQL koncepti su uključive granice, poređenje vrednosti istog uporedivog tipa i trovalentna logika za `NULL`; poluotvoreni uslov `>= početak AND < sledeći_period` takođe je prenosiv idiom. PostgreSQL podržava `BETWEEN SYMMETRIC`, ali podrška za tu sintaksu zavisi od DBMS-a i nije dostupna u SQLite-u. U PostgreSQL-u su deklarisani tipovi i namenski vremenski tipovi centralni za poređenje, dok SQLite datum i vreme često tretira kroz tekstualne ili numeričke vrednosti; zato uvek proveri konkretan tip, kolaciju i vremensku zonu.

---

## Veza sa SQLAlchemy 2.0

SQLAlchemy je Python alat za sastavljanje SQL upita i mapiranje podataka; njegov **Core** API gradi SQL izraze, a **ORM** povezuje Python klase sa tabelama. U primeru je `Invoice` ORM model invoices tabele, dok `.between(lower, upper)` gradi uslov opsega u SQLAlchemy izrazu. `Decimal` predstavlja decimalne brojeve bez binarne aproksimacije tipične za `float`, što je prikladno za novčane iznose:

```python
from decimal import Decimal

from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice

statement = (
    select(Invoice.invoice_id, Invoice.total)
    .where(Invoice.total.between(Decimal("5.00"), Decimal("10.00")))
    .order_by(Invoice.total, Invoice.invoice_id)
)

with SessionLocal() as session:
    rows = session.execute(statement).all()
```

Za PostgreSQL opciju sa simetričnim granicama koristi:

```python
Invoice.total.between(
    Decimal("10.00"),
    Decimal("5.00"),
    symmetric=True,
)
```

SQLAlchemy koristi **dijalekt** da prilagodi generisanje SQL-a konkretnom DBMS-u. `SessionLocal` pravi sesiju, odnosno jedinicu rada sa konekcijom i transakcijom; `session.execute(statement)` izvršava sastavljeni upit. Kada koristiš `symmetric=True`, proveri da li ciljni DBMS podržava tu sintaksu. `Decimal` čuva nameru da vrednosti odgovaraju PostgreSQL `NUMERIC` tipu za iznos računa.

---

## Česte greške

- **Zaboraviš da su obe granice uključene:** `BETWEEN 5 AND 10` uključuje i `5` i `10`.

- **Pretpostaviš da se obrnute granice automatski zamene:** obični `BETWEEN 10 AND 5` ne nalazi uobičajene numeričke vrednosti; samo `BETWEEN SYMMETRIC` tretira redosled granica kao nebitan.

- **Koristiš datum kao gornju granicu timestamp-a:** ponoć prvog dana nije kraj tog dana. Uzimajući u obzir granice perioda, razmotri `>= početak AND < početak_sledećeg_perioda`. Ovo je posebno važno kada želiš da uključiš ceo dan u opseg.

- **Postavljaš `23:59:59` kao poslednju moguću vrednost:** to može izostaviti delove sekunde. Umesto toga, koristi poluotvoreni opseg koji završava u ponoć sledećeg dana. Na taj način obuhvataš ceo dan bez rizika da propustiš delove sekunde.

- **Zanemaruješ tip kolone:** koristi granice odgovarajućeg `date`, `timestamp` ili `timestamptz` tipa. U suprotnom možeš dobiti neočekivane rezultate ili greške pri poređenju različitih tipova.

- **Mešaš prikaz `timestamptz` vrednosti sa njenim poređenjem:** eksplicitno zadati `timestamptz` trenuci porede se kao vremenski trenuci; `TimeZone` sesije utiče na njihov prikaz i na tumačenje ulazne vrednosti bez zone. Za poslovni kalendarski period odredi zonu u kojoj računaš granice.

- **Očekuješ da `NOT BETWEEN` pronađe `NULL`:** kada je operand ili potrebna granica `NULL`, rezultat je najčešće `UNKNOWN`/`NULL`, a ne `TRUE`. `WHERE` ne vraća takav red jer zadržava samo `TRUE`; za nedostajuće vrednosti koristi `IS NULL`.

- **Koristiš tekstualni opseg kao pretragu prefiksa:** za obrasce koristi `LIKE`/`ILIKE` ili odgovarajući PostgreSQL operator obrasca. `BETWEEN` nad tekstom poredi vrednosti leksikografski, što nije isto što i pretraga prefiksa, pa može dati neočekivane rezultate kada želiš da pronađeš sve vrednosti koje počinju određenim nizom.

---

## Provera razumevanja

**1. Da li `BETWEEN 5 AND 10` uključuje `5` i `10`?**

- ODGOVOR: Da, `BETWEEN 5 AND 10` uključuje i `5` i `10`. `BETWEEN` u PostgreSQL-u je inkluzivan za obe granice, što znači da će vrednosti koje su tačno na granicama takođe biti uključene u rezultat. Ovo važi za sve tipove podataka koji podržavaju `BETWEEN`, uključujući numeričke, datumske i vremenske tipove. Za obrnut opseg `BETWEEN 10 AND 5` bez `SYMMETRIC` dobićeš `FALSE`, jer početna granica mora biti manja ili jednaka krajnjoj granici.

**2. Zašto `7 BETWEEN 10 AND 5` i `7 BETWEEN SYMMETRIC 10 AND 5` daju različite rezultate?**

- ODGOVOR: `7 BETWEEN 10 AND 5` vraća `FALSE`, jer bi običan `BETWEEN` zahtevao da `7` istovremeno bude najmanje `10` i najviše `5`. `7 BETWEEN SYMMETRIC 10 AND 5` vraća `TRUE`: PostgreSQL poredi vrednost sa granicama bez obzira na njihov redosled, pa je efektivni opseg od `5` do `10`. `SYMMETRIC` ne menja podatke niti granice u aplikaciji; menja samo način na koji se uslov tumači. Podrška za ovu sintaksu zavisi od DBMS-a.

**3. Koja je razlika između opsega za `DATE` kolonu i opsega za `TIMESTAMP` kolonu?**

- ODGOVOR: `DATE` čuva kalendarski datum bez vremena, pa `BETWEEN DATE '2025-01-01' AND DATE '2025-01-31'` uključuje redove sa datumima od 1. do 31. januara. `TIMESTAMP` čuva datum i vreme, pa gornja granica `TIMESTAMP '2025-01-31'` znači ponoć na početku 31. januara, a ne kraj tog dana. Za ceo vremenski period koristi poluotvoreni opseg `>= početak AND < početak_sledećeg_perioda`; `timestamptz` dodatno zahteva jasne granice vremenske zone.

**4. Zašto `TIMESTAMP '2025-01-31'` nije kraj celog 31. januara?**

- ODGOVOR: `TIMESTAMP '2025-01-31'` predstavlja datum i vreme `2025-01-31 00:00:00`, odnosno ponoć na početku tog dana; ne obuhvata ostatak dana. Za ceo 31. januar koristi `occurred_at >= TIMESTAMP '2025-01-31 00:00:00' AND occurred_at < TIMESTAMP '2025-02-01 00:00:00'`. Isključena granica na početku sledećeg dana je pouzdanija od ručnog navođenja poslednje moguće sekunde ili mikrosekunde.

**5. Zašto se početak sledećeg meseca koristi kao isključena gornja granica?**

- ODGOVOR: U poluotvorenom opsegu početna granica je uključena, a završna isključena. Za januar zato koristiš `>= TIMESTAMP '2025-01-01 00:00:00' AND < TIMESTAMP '2025-02-01 00:00:00'`: vrednosti od 1. januara do trenutka neposredno pre ponoći 1. februara prolaze, dok sama ponoć 1. februara ne prolazi. Ta ponoć nije uključena u januar; ona je početak sledećeg perioda. Tako se izbegava nagađanje o najpreciznijoj mogućoj vrednosti timestamp-a.

**6. Šta može da utiče na rezultat poređenja `timestamptz` granica?**

- ODGOVOR: Dve vrednosti `timestamptz` predstavljaju tačne trenutke, pa se porede prema tome koji je trenutak raniji ili kasniji, čak i kada su unete sa različitim UTC pomacima. `TimeZone` sesije utiče na prikaz tih trenutaka i na pretvaranje ulaznih vrednosti bez vremenske zone u `timestamptz`; ne menja redosled već tipiziranih, eksplicitno zoniranih trenutaka. Zato za kalendarski mesec najpre odredi zonu poslovnog pravila, a zatim zadaj granice koje predstavljaju ponoć u toj zoni.

**7. Zašto običan `BETWEEN` sa `NULL` granicom može vratiti `NULL`?**

- ODGOVOR: `NULL` označava da vrednost nedostaje ili nije poznata, pa poređenje koje zavisi od nje obično daje `UNKNOWN`, prikazan kao `NULL` u PostgreSQL-u. `NOT UNKNOWN` je i dalje `UNKNOWN`, pa `NOT BETWEEN` ne pretvara nepoznat rezultat u `TRUE`. `WHERE` zadržava samo redove sa rezultatom `TRUE`; red sa `UNKNOWN` se zato ne prikazuje, ali sam rezultat izraza nije postao `FALSE`. Za proveru nedostajuće vrednosti koristi `IS NULL`.

**8. Zašto `BETWEEN` nad tekstom nije isto što i pretraga prefiksa?**

- ODGOVOR: Tekstualni `BETWEEN` poredi vrednosti leksikografski prema kolaciji, dok pretraga prefiksa proverava početak teksta. Uz `COLLATE "C"`, `'Mountain'` je veće od `'M'`, pa ne prolazi `BETWEEN 'A' AND 'M'` iako počinje slovom M. Ponašanje za velika slova, mala slova i akcente može se razlikovati među kolacijama; zato opseg teksta nije zamena za `LIKE` ili drugi operator obrasca.

**9. Da li `BETWEEN` garantuje korišćenje indeksa?**

- ODGOVOR: Ne. `BETWEEN` izražava raspon uslov i može biti podoban za B-tree indeks nad kolonom, ali PostgreSQL-ov planer bira plan na osnovu procenjenog troška; sekvencijalno čitanje može biti jeftinije, naročito za malu tabelu ili uslov koji vraća mnogo redova. `EXPLAIN` prikazuje izabrani plan, a `EXPLAIN ANALYZE` izvršava upit i prikazuje stvarne mere. Funkcija ili transformacija nad kolonom može zahtevati poseban izrazni indeks da bi indeks bio upotrebljiv.

**10. Koji deo ove lekcije je specifičan za PostgreSQL, a koji je prenosivo SQL ponašanje?**

- ODGOVOR: Prenosivi koncepti su inkluzivne granice `BETWEEN`, poređenja uporedivih vrednosti i trovalentna logika za `NULL`; poluotvoreni opseg `>= početak AND < početak_sledećeg_perioda` takođe je prenosiv obrazac. PostgreSQL podržava `BETWEEN SYMMETRIC`, ali podrška zavisi od konkretnog DBMS-a i SQLite ga ne podržava. PostgreSQL-ovi tipovi `date`, `timestamp` i `timestamptz`, njegova pravila za kolacije i izbor plana upita imaju sistemski specifične detalje, pa proveri ih na PostgreSQL primerima umesto da pretpostaviš identično ponašanje u svim bazama.

---

## Vežbe

### Vežba 1 — Uključive numeričke granice

1. Proveri `5`, `10`, `4` i `11` pomoću `BETWEEN 5 AND 10`.
2. Prepiši uslov pomoću `>=`, `<=` i `AND`.
3. Objasni rezultat za obrnut opseg `BETWEEN 10 AND 5`.

---

### Vežba 2 — `BETWEEN SYMMETRIC`

Pokreni `7 BETWEEN SYMMETRIC 10 AND 5` i uporedi ga sa običnim `BETWEEN`. Objasni zašto u aplikaciji ipak može biti bolje odbaciti pogrešno unesene granice nego ih tiho preurediti.

---

### Vežba 3 — Ceo mesec za `timestamp`

Koristi `CTE` iz lekcije ili zameni granice sopstvenim vrednostima. Proveri zašto se razlikuju opseg koji završava u ponoć, opseg do `23:59:59` i **poluotvoreni opseg do ponoći sledećeg meseca.**

---

### Vežba 4 — Datumski tipovi

Napiši po jedan uslov za kolonu `date`, `timestamp without time zone` i `timestamp with time zone`. Za `timestamptz` zapiši vremensku zonu koju predstavljaju granice.

---

### Vežba 5 — Chinook iznos računa

Prikaži `invoice_id`, `billing_country` i `total` za račune sa ukupnim iznosom od `5.00` do `10.00`, uključujući granice. Dodaj filter za dve države i zagrade oko `OR` uslova.

---

### SQLAlchemy vežba

Pokreni SQLAlchemy primer iz odeljka iznad. Uporedi `.between()` sa SQL uslovom nad `invoices.total`, a zatim promeni `symmetric=True` granice i objasni zašto se to ponašanje razlikuje od podrazumevanog.

---

## Zvanična dokumentacija

- [PostgreSQL 19 — Comparison Functions and Operators](https://www.postgresql.org/docs/19/functions-comparison.html)
- [PostgreSQL 19 — Date/Time Types](https://www.postgresql.org/docs/19/datatype-datetime.html)
- [PostgreSQL 19 — Date/Time Functions and Operators](https://www.postgresql.org/docs/19/functions-datetime.html)
