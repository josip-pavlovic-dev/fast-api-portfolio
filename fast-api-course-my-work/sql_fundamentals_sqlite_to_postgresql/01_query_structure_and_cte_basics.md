# 01 — Kako čitati SQL upit i šta radi `WITH`

## Cilj lekcije

Ova lekcija objašnjava kako se delovi SQL upita uklapaju u jednu naredbu i zašto se ponekad pre `SELECT` pojavljuje `WITH`.

Primeri koriste osnovnu sintaksu koja važi i u `SQLite`-u i u `PostgreSQL`-u. Detalji **rekurzije** (`WITH RECURSIVE`), **skupovnih operacija** (`UNION`, `INTERSECT`, `EXCEPT`) i **razlika u tipovima** (`CAST`, `::`) slede u **narednim etapama.**

Za ponavljanje samog `SELECT`-a pogledaj i [SQLite lekciju iz oblasti 02](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md).

### Redosled rada

1. Prvo pokreni primere označene za `SQLite`. Samostalni primeri sa `VALUES` ne zahtevaju Chinook tabele; možeš ih pokrenuti u SQLite CLI-ju ili SQLTools konekciji.
2. Pre pokretanja predvidi rezultat. Zatim proveri redove, broj kolona i način na koji klijent prikazuje Boolean vrednosti.
3. Na kraju pokreni odgovarajuće `PostgreSQL` primere u lokalnoj bazi `sql_learning` na portu `5433`, kako je opisano u [README-ju ove staze](./README.md).
4. Uporedi značenje i rezultat, ne samo tekst upita. Kada se razlikuju, zabeleži da li je uzrok šema, tipovi, SQL dijalekt ili klijentski alat.

---

## 1. Jedan upit može imati više imenovanih koraka (`CTE`-jevi)

Osnovni upit može početi sa `SELECT`:

```sql
SELECT kolone_ili_izrazi
FROM izvor_redova
WHERE uslov
ORDER BY kriterijum;
```

Klauzule `FROM`, `WHERE` i `ORDER BY` **nisu obavezne u svakom upitu.**

Na primer, `SELECT 2 + 3;` može da izračuna izraz bez čitanja tabele i u `SQLite`-u i u `PostgreSQL`-u. Ovo se često koristi za **testiranje izraza ili jednostavne kalkulacije** unutar `SQL`-a. Takođe, možemo proveriti vrednosti `COLLATE` izraza, **vrednosne granice opsega izraza korišćenjem `BETWEEN` uslova ili drugih logičkih ili aritmetičkih uslova**, kao i **rezultate drugih funkcija** (kao što su `ABS`, `LENGTH` ili `SUBSTR`) koje **ne zavise od tabele.**

Ako želiš da imenuješ **jedan ili više pomoćnih upita**, napišeš ih u `WITH` delu **pre glavnog upita**:

```sql
WITH ime_koraka AS (
    SELECT ...
)
SELECT ...
FROM ime_koraka;
```

`WITH` i završni `SELECT` nisu dve odvojene naredbe. **Zajedno** čine jednu `SQL` naredbu, a završni `;` označava kraj **jedne naredbe** u `SQL` ili `PostgreSQL` skripti ili komandnom alatu (`sqlite3` ili `psql`).

**Važno:** `WITH` nije zasebna naredba koja se pokreće odvojeno od upita. U primerima u ovoj lekciji, `WITH` definiše pomoćni `SELECT` upit koji glavni iskaz može da koristi kao izvor redova. To ne znači da je CTE fizički napravljen ili sačuvan kao tabela. Pravila zavise od vrste CTE-ja i baze; razliku između običnog `SELECT` CTE-ja i PostgreSQL CTE-ja koji menja podatke objašnjavamo kasnije u lekciji.

Primer običnog, samo-čitajućeg CTE-ja:

```sql
-- With definiše pomoćni korak ali se on ne izvršava samostalno
WITH pomocni_korak AS (
    SELECT 1 AS vrednost
)
-- Ovaj CTE se ne izvršava samostalno, već se koristi u završnom SELECT-u
SELECT * FROM pomocni_korak;

╭──────────╮
│ vrednost │
╞══════════╡
│        1 │
╰──────────╯
```

```mermaid
flowchart LR
    W["WITH: definicije CTE-jeva"] -->|"deo iste SQL naredbe"| M["Glavni iskaz"]
    W -. "CTE imena su dostupna glavnom iskazu" .-> M
    M --> R["Rezultat iskaza"]
```

CTE možeš **zamišljati kao imenovani izvor redova ili pogled koji važi za jednu SQL naredbu**. To je analogija za lakše čitanje, a ne tvrdnja da je napravljena prava privremena tabela. Reč „virtualna tabela“ može da zbuni jer je u SQLite-u `virtual table` i naziv posebnog tehničkog mehanizma; zato ćemo ovde reći **imenovani rezultat upita** ili **izvor redova**.

Na taj način, `WITH` omogućava **modularno i čitljivo pisanje složenih upita**, gde se **logika** može razbiti na **više imenovanih koraka** koji se potom **kombinuju u završnom upitu.**

`CTE` se definiše unutar zagrada posle `AS`, a spoljašnji upit ga koristi kao izvor redova. Skraćenica `CTE` dolazi od _Common Table Expression_ — imenovani upitni izraz koji možeš koristiti u okviru naredbe.

---

## 2. Redosled pisanja i redosled razmišljanja

**Klauzule** (`WITH`, `SELECT`, `FROM`, `JOIN`, `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`) se pišu u **propisanom sintaksnom redosledu koji baza očekuje** i koji je **neophodno poštovati** da bi upit bio validan. `JOIN` je deo izraza izvora podataka posle `FROM`, a ne samostalni završni korak upita.

Uobičajen oblik za čitanje podataka je:

```sql
WITH pomocni_korak AS (
    SELECT ...
)
SELECT [DISTINCT] izraz_ili_kolone
FROM izvor_redova
JOIN druga_tabela ON uslov_spajanja
WHERE uslov_za_redove
GROUP BY kolone_za_grupisanje
HAVING uslov_za_grupe
ORDER BY kriterijum
LIMIT broj_redova OFFSET pomeranje;
```

U ovom pregledu `WITH` i `JOIN` su **primeri**, a **ne obavezni** delovi svakog upita.

**Uglaste zagrade** (`[]`) se često koriste u dokumentaciji da označe **opcioni deo**. U gornjem obrascu `[DISTINCT]` je samo oznaka opcije — **nemoj uglaste zagrade unositi doslovno u `SQL` kod**. Primer ispod pokazuje kako takva notacija izgleda kada se pogrešno prepiše:

```sql
CREATE TABLE ime_tabele (
    kolona1 TEXT,
    kolona2 INTEGER
);
-- Ubacite nekoliko redova da bi tabela imala podatke za testiranje
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost1', 1);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost3', 2);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES (NULL, NULL);

-- Primer upita sa opcionalnim delovima označenim uglastim zagradama.
SELECT kolona1, kolona2
FROM ime_tabele
[WHERE kolona2 = 1]
[GROUP BY kolona1]
[HAVING COUNT(kolona2) > 1]
[ORDER BY kolona1]
[LIMIT 10];

-- Vraća Error jer uglaste zagrade nisu validan SQL sintaksni element.
Parse error near line 9: near "[GROUP BY kolona1]": syntax error
  kolona1, kolona2 FROM ime_tabele [WHERE condition] [GROUP BY kolona1] [HAVING c
                                      error here ---^

-- Napomena: U stvarnom SQL upitu, uglaste zagrade se ne koriste. One su tu samo da vizuelno označe opcione delove upita.

-- Primer stvarnog upita bez uglastih zagrada:
SELECT kolona1, kolona2
FROM ime_tabele
WHERE kolona2 = 1
GROUP BY kolona1, kolona2
HAVING COUNT(kolona2) > 1
ORDER BY kolona1
LIMIT 10;

╭─────────┬─────────╮
│ kolona1 │ kolona2 │
╘═════════╧═════════╛

-- WHERE pronalazi red ('vrednost1', 1), ali ta grupa ima samo jedan red.
-- HAVING COUNT(kolona2) > 1 zato uklanja grupu i rezultat je prazan.

INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost1', 1);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost3', 2);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost4', 1);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost5', 2);
INSERT INTO ime_tabele (kolona1, kolona2) VALUES ('vrednost6', 1);

-- Ponavlja se primer upita sa novim podacima u tabeli.
SELECT kolona1, kolona2
FROM ime_tabele
WHERE kolona2 = 1
GROUP BY kolona1, kolona2
HAVING COUNT(kolona2) > 1
ORDER BY kolona1
LIMIT 10;

╭───────────┬─────────╮
│  kolona1  │ kolona2 │
╞═══════════╪═════════╡
│ vrednost1 │       1 │
╰───────────┴─────────╯

-- Rezultat sadrži grupe, ne pojedinačne ulazne redove.
-- Grupa ('vrednost1', 1) ima dva reda; grupe za 'vrednost4' i 'vrednost6' imaju po jedan.
-- Zato samo grupa ('vrednost1', 1) prolazi HAVING COUNT(kolona2) > 1.

SELECT * FROM ime_tabele;

╭───────────┬─────────╮
│  kolona1  │ kolona2 │
╞═══════════╪═════════╡
│ vrednost1 │       1 │
│ vrednost3 │       2 │
│ NULL      │ NULL    │
│ vrednost1 │       1 │
│ vrednost3 │       2 │
│ vrednost4 │       1 │
│ vrednost5 │       2 │
│ vrednost6 │       1 │
╰───────────┴─────────╯

SELECT kolona1, kolona2
FROM ime_tabele
WHERE kolona2 = 1;

╭───────────┬─────────╮
│  kolona1  │ kolona2 │
╞═══════════╪═════════╡
│ vrednost1 │       1 │
│ vrednost1 │       1 │
│ vrednost4 │       1 │
│ vrednost6 │       1 │
╰───────────┴─────────╯

-- Jasno se vidi da se 'vrednost1' pojavljuje više puta kao vrednost u koloni `kolona1` kada je `kolona2 = 1`, dok se ostale vrednosti koje se pojavljuju u `kolona1` i zadovoljavaju uslov da je vrednost kolone `kolona2 = 1` pojavljuju samo jednom.
```

### PostgreSQL primer grupisanja

Ovaj samostalan primer radi i u PostgreSQL-u i u SQLite-u. U PostgreSQL-u ga pokreni tek nakon SQLite vežbe, u `sql_learning` bazi:

```sql
WITH sample_rows(kolona1, kolona2) AS (
    VALUES
        ('vrednost1', 1),
        ('vrednost3', 2),
        (NULL, NULL),
        ('vrednost1', 1),
        ('vrednost3', 2),
        ('vrednost4', 1),
        ('vrednost5', 2),
        ('vrednost6', 1)
)
SELECT
    kolona1,
    COUNT(*) AS broj_redova
FROM sample_rows
WHERE kolona2 = 1
GROUP BY kolona1
HAVING COUNT(*) > 1
ORDER BY kolona1
LIMIT 10;
```

Očekivani rezultat u oba sistema:

| kolona1   | broj_redova |
| --------- | ----------: |
| vrednost1 |           2 |

| Korak                           | Šta se dešava                              | Redovi ili grupe koje ostaju                   |
| ------------------------------- | ------------------------------------------ | ---------------------------------------------- |
| Ulaz                            | `VALUES` daje osam redova                  | 8 redova                                       |
| `WHERE kolona2 = 1`             | Uklanjaju se redovi sa `2` i `NULL`        | 4 reda                                         |
| `GROUP BY kolona1`              | Grupisanje po imenu                        | `vrednost1`: 2, `vrednost4`: 1, `vrednost6`: 1 |
| `HAVING COUNT(*) > 1`           | Uklanjaju se grupe sa jednim redom         | `vrednost1`: 2                                 |
| `SELECT` / `ORDER BY` / `LIMIT` | Vraća se uređeni prikaz, najviše 10 redova | 1 red                                          |

```mermaid
flowchart LR
    A["VALUES<br/>8 redova"] --> B["WHERE kolona2 = 1<br/>4 reda"]
    B --> C["GROUP BY kolona1<br/>brojevi grupa: 2, 1, 1"]
    C --> D["HAVING COUNT(*) &gt; 1<br/>ostaje grupa sa 2 reda"]
```

U ranijem obliku ovog primera `kolona2` je bila navedena u `SELECT`-u, ali nije bila grupisana niti agregirana. SQLite dopušta takozvanu **golu kolonu** (_bare column_) u agregatnom upitu; njena vrednost može zavisiti od izabranog ulaznog reda. PostgreSQL takav upit odbija. Za prenosivost koristi samo grupne ključeve i agregate u `SELECT`-u, ili dodaj svaku neagregiranu izlaznu kolonu u `GROUP BY`. Ovde prikazujemo `kolona1` i `COUNT(*)`, što jasno opisuje grupe.

Imaj na umu da `ORDER BY` ovde uređuje završni rezultat. Redosled samih ulaznih vrednosti u `VALUES` ili redosled kojim ih mehanizam baze obrađuje ne predstavlja garanciju za rezultat bez završnog `ORDER BY`.

Za **lakše** razumevanje rezultata korisno je zamišljati pojednostavljen **logički** tok. Ovo je mentalni model za osnovni `SELECT`, a ne potpuna lista svih mogućih SQL klauzula:

1. `FROM` i `JOIN` određuju ulazne redove. Uslov `ON` određuje koje se vrste redova uparuju pri spajanju.
2. `WHERE` uklanja pojedinačne ulazne redove pre grupisanja. Prolaze samo redovi za koje je uslov `TRUE`; `FALSE` i `UNKNOWN` se odbacuju.
3. `GROUP BY` formira grupe od preostalih redova. Agregatne funkcije kao što su `COUNT`, `SUM`, `AVG`, `MIN` i `MAX` izračunavaju vrednosti za svaku grupu.
4. `HAVING` uklanja grupe koje ne ispunjavaju uslov. Za razliku od `WHERE`, ovde uslov može da koristi rezultat agregatne funkcije.
5. `SELECT` izračunava izlazne izraze za svaki red ili grupu i određuje koje će kolone biti vraćene. U prenosivom agregatnom upitu svaka izabrana kolona treba da bude grupisana ili obuhvaćena agregatnom funkcijom.
6. `DISTINCT`, ako se navede, uklanja duplirane cele redove iz rezultata.
7. `ORDER BY` sortira rezultat. Bez njega baza ne garantuje redosled redova.
8. `LIMIT` i `OFFSET` ograničavaju koliko redova se vrati i odakle rezultat počinje. Ako želiš ponovljiv izbor redova, koristi ih uz dovoljno precizan `ORDER BY`.

```mermaid
flowchart TD
    C["WITH: imenovani upiti<br/>(opciono)"] -.-> F["FROM + JOIN<br/>ulazni redovi"]
    F --> W["WHERE<br/>filtrira redove"]
    W --> G["GROUP BY<br/>formira grupe"]
    G --> H["HAVING<br/>filtrira grupe"]
    H --> S["SELECT<br/>izračunava izlaz"]
    S --> D["DISTINCT<br/>(opciono)"]
    D --> O["ORDER BY<br/>(opciono)"]
    O --> L["LIMIT / OFFSET<br/>(opciono)"]
```

`WHERE` i `HAVING` nisu zamenljivi. `WHERE` odgovara na pitanje „koji ulazni redovi ulaze u računanje?“, a `HAVING` — „koje već formirane grupe ostaju u rezultatu?“ Na primer, `WHERE kolona2 = 1` uklanja redove koji imaju drugu vrednost u `kolona2`; `HAVING COUNT(*) > 1` zatim zadržava samo grupe koje imaju više od jednog preostalog reda.

`COUNT(*)` broji sve redove grupe. `COUNT(kolona2)` broji samo redove u kojima `kolona2` nije `NULL`. U ovom primeru `WHERE kolona2 = 1` već isključuje `NULL`, pa bi obe funkcije dale isti broj; u drugim upitima ne moraju.

Uslov poput `NULL = 1` nema vrednost `TRUE`, već `UNKNOWN`, pa red ne prolazi kroz `WHERE`. Da pronađeš nedostajuće vrednosti, koristi `IS NULL`, a ne `= NULL`.

Ovo je **model za razumevanje**, a ne obećanje da će baza fizički izvršiti operacije baš tim redom. Optimizator može izabrati drugačiji plan koji daje isti propisani rezultat. Takođe, `WITH` imenuje pomoćni upit; ne treba pretpostaviti da je svaki CTE prvo izračunat i sačuvan u fizičkoj privremenoj tabeli. Pravila materijalizacije zavise od sistema, verzije i upita.

---

## 3. Primer `WITH` iz lekcije o `BETWEEN`

Ovaj upit koristi **male vrednosti** koje su navedene **direktno** u `SQL`-u, zato mu **nije** potrebna postojeća tabela:

```sql
WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
)
SELECT
    v,
    ABS(v) BETWEEN 5 AND 10 AS preko_between,
    (ABS(v) >= 5 AND ABS(v) <= 10) AS preko_dva_poredjenja
FROM sample
ORDER BY v;

╭─────┬───────────────┬──────────────────────╮
│  v  │ preko_between │ preko_dva_poredjenja │
╞═════╪═══════════════╪══════════════════════╡
│ -12 │             0 │                    0 │
│  -7 │             1 │                    1 │
│   5 │             1 │                    1 │
│  10 │             1 │                    1 │
╰─────┴───────────────┴──────────────────────╯
```

### PostgreSQL verzija istog primera

U PostgreSQL-u se koristi isti SQL. Kada ga pokreneš u `psql`-u, logičke vrednosti se prikazuju kao `f` i `t`, dok ih SQLite CLI prikazuje kao `0` i `1`:

```sql
WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
)
SELECT
    v,
    ABS(v) BETWEEN 5 AND 10 AS preko_between,
    (ABS(v) >= 5 AND ABS(v) <= 10) AS preko_dva_poredjenja
FROM sample
ORDER BY v;
```

**Logički rezultat oba izraza je isti u oba sistema (SQLite i PostgreSQL).**

Prikaz `Boolean` vrednosti zavisi od klijenta: `SQLite CLI` prikazuje `FALSE/TRUE` kao `0/1`, a `psql` kao `f/t`.

| `v` | Rezultat oba izraza | SQLite CLI | `psql` |
| --: | ------------------- | ---------: | -----: |
| -12 | `FALSE`             |          0 |      f |
|  -7 | `TRUE`              |          1 |      t |
|   5 | `TRUE`              |          1 |      t |
|  10 | `TRUE`              |          1 |      t |

`BETWEEN` uključuje obe granice. Zbog toga su apsolutne vrednosti `5`, `7` i `10` unutar opsega od 5 do 10, dok je `12` izvan njega.

---

### Čitanje `WITH` dela

- `WITH` najavljuje **početak definicije pomoćnog upita**, odnosno `CTE`-ja (_Common Table Expression_). Njegovo ime važi u okviru jedne SQL naredbe.

- `CTE` omogućava da se **složeni upiti razlože na manje, imenovane korake, što olakšava čitanje, razumevanje i održavanje SQL koda.** Svaki `CTE` je definisan **unutar jedne `SQL` naredbe** i postoji samo tokom njenog izvršavanja, što ga **razlikuje od trajnih tabela koje postoje nezavisno od pojedinačnih upita.**

- U praksi, `CTE`-jevi se često koriste za **organizovanje** složenih upita, **kreiranje** privremenih skupova podataka i **implementaciju** rekurzivnih upita bez potrebe za stvaranjem **trajnih tabela.**

- `sample` predstavlja **ime** `CTE`-a, relevantno za naš primer, iz kojeg dolazi **skup redova** definisan unutar `WITH` dela.

- `CTE` (Common Table Expression) možemo zamisliti kao **izvor redova koji je dostupan glavnom upitu.** Ime `CTE`-a (npr. `sample`) je **lokalno** za konkretnu `SQL` naredbu u kojoj je `CTE` definisan i **ne postoji van nje.**

- `(v)` daje ime jednoj izlaznoj koloni `CTE`-ja. Ovo ime se koristi u spoljašnjem `SELECT` delu kao **alias** za tu kolonu. Pod tim imenom se kolona može koristiti u **ostatku spoljašnjeg upita**. Moguće je koristiti i **više izlaznih kolona** za isti `CTE` i u tom slučaju se **imena navode unutar zagrada**, npr. `(v1, v2)`. Imena kolona u zagradama moraju odgovarati broju i redosledu kolona koje `CTE` vraća.

- Primer: Ako `CTE` vraća kolone `v1` i `v2`, spoljašnji upit može koristiti `SELECT v1, v2 FROM sample` da im pristupi po imenima. Često se koristi kada `CTE` vraća više kolona, a spoljašnji upit želi da im pristupi po imenima.

```sql
WITH sample(v1, v2) AS (
    VALUES (1, 'a'), (2, 'b'), (3, 'c')
)
SELECT v1, v2
FROM sample;

╭────┬────╮
│ v1 │ v2 │
╞════╪════╡
│  1 │ a  │
│  2 │ b  │
│  3 │ c  │
╰────┴────╯
```

- `AS (...)` sadrži **upit koji definiše redove `CTE`-ja.** Tako, na primer, `VALUES (-12), (-7), (5), (10)` pravi četiri reda sa po jednom vrednošću. Svaki par zagrada predstavlja jedan red. Broj vrednosti u svakom redu mora biti isti i odgovarati broju izlaznih kolona. Tipovi u istoj poziciji moraju biti kompatibilni prema pravilima konkretne baze; ne moraju uvek biti identični.

- Spoljašnji `SELECT` čita `CTE` preko njegovog imena u `FROM` delu, baš kao izvor redova. U spoljašnjem upitu koristi se ime `CTE`-ja, a ne ime fizičke tabele u bazi. Ime CTE-ja važi samo u okviru te SQL naredbe; ono **ne stvara trajnu tabelu niti garantuje fizičku privremenu tabelu**.

- `AS preko_between` i `AS preko_dva_poredjenja` pripadaju spoljašnjem `SELECT`-u i daju **imena kolonama rezultata.**

- `AS` **alijasi** u spoljašnjem `SELECT`-u **ne menjaju nazive kolona u bazi niti utiču na strukturu `CTE`-ja**. Drugim rečima, `AS` u spoljašnjem upitu služi samo za preimenovanje kolona u rezultatu koji se prikazuje korisniku.

- `CTE` je **nezavisan od imena kolona u spoljašnjem upitu i njegova struktura ostaje nepromenjena!**

- `ORDER BY v` izričito **određuje redosled prikazanih redova.** Bez njega, redosled nije garantovan. `ORDER BY` utiče na završni prikaz, a ne na samu strukturu `CTE`-ja ili tabele.

`CTE` je definisan **unutar jedne SQL naredbe**, predstavlja **skup redova**, a **ne** `Python` objekat. Nakon **završetka naredbe** njegovo ime više **nije** dostupno.

`VALUES` je zgodan za **kratke, samostalne primere i probne skupove podataka**. Ako je potrebno raditi sa **većim ili složenijim skupovima podataka**, obično se **koriste** tabele ili `CTE`-jevi.

U početnom primeru se koriste samo celi brojevi. Sledeće napomene pokazuju zašto čak i `VALUES` izraz može otkriti razliku između SQLite-ovog fleksibilnijeg tipiziranja i PostgreSQL-ovog određivanja zajedničkog tipa.

### Više CTE-jeva i zavisnosti među njima

Jedna `WITH` klauzula može definisati više CTE-jeva. Odvajaju se zarezima. U ovom prenosivom obrascu svaki sledeći CTE koristi prethodni, a završni upit koristi poslednji korak:

```sql
WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
),
in_range(v) AS (
    SELECT v
    FROM sample
    WHERE ABS(v) BETWEEN 5 AND 10
),
summary AS (
    SELECT
        COUNT(*) AS number_of_values,
        MIN(v) AS minimum_value,
        MAX(v) AS maximum_value
    FROM in_range
)
SELECT number_of_values, minimum_value, maximum_value
FROM summary;
```

Isti upit radi u SQLite-u i PostgreSQL-u. Rezultat je `3`, `-7`, `10`: tri vrednosti imaju apsolutnu vrednost između 5 i 10, a najmanja i najveća od stvarnih vrednosti su `-7` i `10`.

```mermaid
flowchart LR
    V["VALUES<br/>izvor vrednosti"] --> S["sample(v)"]
    S --> R["in_range(v)<br/>WHERE ABS(v)"]
    R --> T["summary<br/>COUNT, MIN, MAX"]
    T --> Q["Završni SELECT"]
```

U običnom prenosivom `WITH` nizu definiši zavisnosti redom: CTE može da koristi ranije definisan CTE. PostgreSQL uz `WITH RECURSIVE` dozvoljava neke reference unapred, ali to je dodatna mogućnost i ne treba je koristiti u zajedničkim SQLite/PostgreSQL primerima bez posebne potrebe.

### Tipovi vrednosti u `VALUES`

U svakoj listi `VALUES`, svaki red mora da ima **isti broj kolona**, a pozicija kolone ima isto značenje u svim redovima. Tipovi u istoj poziciji ne moraju uvek biti identični, ali njihovo ponašanje se razlikuje:

- SQLite može da čuva različite klase vrednosti u istoj koloni rezultata.
- PostgreSQL određuje jedan zajednički izlazni tip za svaku kolonu `VALUES`; vrednosti moraju moći da se uklope u kompatibilan tip.

Sledeći primer pokazuje razliku. U SQLite-u `1` ostaje `integer`, a `2.5` `real`; PostgreSQL za celu izlaznu kolonu odredi `numeric`:

#### SQLite — pokreni sada

```sql
WITH mixed(v) AS (
    VALUES (1), (2.5)
)
SELECT v, typeof(v) AS value_type
FROM mixed
ORDER BY v;
```

#### PostgreSQL — uporedi na kraju lekcije

```sql
WITH mixed(v) AS (
    VALUES (1), (2.5)
)
SELECT v, pg_typeof(v) AS resolved_type
FROM mixed
ORDER BY v;
```

`typeof()` i `pg_typeof()` su dijagnostičke funkcije specifične za svoje baze. Ako PostgreSQL ne može da pronađe zajednički tip za vrednosti na istoj poziciji, upit može da prijavi grešku; eksplicitni `CAST` razmatra se detaljnije u kasnijoj etapi.

### CTE nije automatski fizička privremena tabela

Ime CTE-ja omogućava da upit podeliš na čitljive korake, ali ne određuje samo po sebi fizički plan izvršavanja. Optimizator može da **ugradi** (_inline/fold_) običan CTE u glavni upit ili da ga **materijalizuje** kao međurezultat. To zavisi od sistema, verzije, broja referenci i samog upita.

- U PostgreSQL-u se običan, bez sporednih efekata `SELECT` CTE koji se koristi jednom često ugrađuje u glavni upit. CTE koji se koristi više puta se po pravilu računa odvojeno, osim ako se plan promeni pomoću `NOT MATERIALIZED`. `MATERIALIZED` i `NOT MATERIALIZED` utiču na odluku optimizatora.
- U SQLite-u od verzije 3.35.0 postoje `AS MATERIALIZED` i `AS NOT MATERIALIZED` kao **neobavezujuće smernice** optimizatoru. Ako nema dobrog razloga, ne navodi ih i prepusti bazi da izabere plan.
- „Materijalizovan“ znači da mehanizam baze može napraviti međurezultat tokom upita; to nije isto što i trajna tabela niti tabela koju kasnije možeš koristiti u drugoj naredbi.

Za sada zapamti da `CTE` prvenstveno pomaže čitljivosti i da sam po sebi **ne garantuje ubrzanje**. Ako performanse postanu problem, uporedi planove pomoću SQLite `EXPLAIN QUERY PLAN` i PostgreSQL `EXPLAIN`.

### Dublja PostgreSQL razlika: CTE koji menja podatke

PostgreSQL dozvoljava da telo CTE-ja bude i `INSERT`, `UPDATE`, `DELETE` ili `MERGE`, obično uz `RETURNING`. Takav CTE izvršava promenu **tačno jednom i do kraja**, čak i ako glavni upit ne pročita njegove vraćene redove. To je izuzetak od intuitivnog pravila za običan `SELECT` CTE.

SQLite dozvoljava da `WITH` stoji ispred glavnog `SELECT`, `INSERT`, `UPDATE` ili `DELETE`, ali telo SQLite CTE-ja mora biti upit koji vraća redove; PostgreSQL-ov obrazac `WITH changed AS (UPDATE ... RETURNING ...)` nije prenosiv u SQLite.

Sledeći je samo PostgreSQL primer. Koristi privremenu tabelu i transakciju koja se na kraju vraća (`ROLLBACK`), pa ne menja Chinook bazu niti čuva podatke:

```sql
BEGIN;

CREATE TEMP TABLE cte_demo (
    id INTEGER PRIMARY KEY,
    label TEXT NOT NULL
);
INSERT INTO cte_demo VALUES (1, 'pre');

WITH changed AS (
    UPDATE cte_demo
    SET label = 'posle'
    WHERE id = 1
    RETURNING id, label
)
SELECT 'Glavni upit ne čita changed' AS note;

SELECT id, label FROM cte_demo;

ROLLBACK;
```

Drugi `SELECT` prikazuje `posle`: `UPDATE` iz CTE-ja se izvršio iako glavni `SELECT` nije koristio `changed`. `ROLLBACK` poništava celu probu, uključujući kreiranje privremene tabele. Ne pokreći ovaj primer u SQLite-u; to je namerna PostgreSQL razlika i detaljnija tema za kasniji rad.

---

## 4. Prvi pogled na `WITH RECURSIVE` i `UNION ALL`

**Rekurzivni `CTE` je pomoćni upit koji u svojoj definiciji referencira sopstveno ime.** Sastoji se od početnog (_anchor_, odnosno nerekurzivnog) dela i rekurzivnog dela. Bazu podataka zamišljaj kao da prvo uzima početne redove, pa zatim ponavlja rekurzivni korak nad novim redovima dok taj korak više ne daje nove rezultate. To je logički model; baza ga uobičajeno obrađuje iterativno, a ne tako što rekurzivno poziva funkciju preko programskog steka. Sledeći primer broji od 1 do 3:

### SQLite — pokreni prvo

```sql
WITH RECURSIVE numbers(n) AS (
    VALUES (1)

    UNION ALL

    SELECT n + 1
    FROM numbers
    WHERE n < 3
)
SELECT n
FROM numbers
ORDER BY n;
```

### PostgreSQL — pokreni na kraju lekcije

```sql
WITH RECURSIVE numbers(n) AS (
    VALUES (1)

    UNION ALL

    SELECT n + 1
    FROM numbers
    WHERE n < 3
)
SELECT n
FROM numbers
ORDER BY n;
```

Rezultat su redovi `1`, `2` i `3`. Primer radi u oba sistema, ali postoji važna sintaksna razlika:

- PostgreSQL zahteva ključnu reč `RECURSIVE` kada CTE poziva samog sebe.
- SQLite dozvoljava da se `RECURSIVE` izostavi, ali ga je dobro uvek pisati ako isti upit treba da bude prenosiv.

`VALUES (1)` je početni deo (_anchor_). Drugi `SELECT` čita `numbers`, pa može da proizvede naredni broj. Uslov `WHERE n < 3` obezbeđuje da se stvaranje novih redova zaustavi. `UNION ALL` spaja redove početnog i rekurzivnog dela i čuva ponavljanja; **on sam nije naredba koja ponavlja korak** — rekurzivno pozivanje CTE-ja i način obrade baze čine upit rekurzivnim.

```mermaid
flowchart TD
    A["Anchor<br/>VALUES (1)"] --> W["Trenutni redovi<br/>n = 1, zatim 2, zatim 3"]
    W --> R["Rekurzivni SELECT<br/>dodaj 1 ako je n &lt; 3"]
    R -->|nastavak: dobija se sledeći broj| W
    R -->|nema novih redova| S["Rekurzija se završava"]
    S --> F["Završni SELECT vraća rezultat"]
```

Uslov zaustavljanja je obavezan deo razmišljanja o rekurziji. U brojaču je jasan (`n < 3`); u hijerarhiji ili grafu treba paziti na cikluse. `UNION ALL` čuva ponovljene redove, pa sam po sebi ne sprečava beskonačno kruženje. `UNION` uklanja ponovljene cele redove, ali nije uvek dovoljno za otkrivanje ciklusa ako se, na primer, uz isti čvor menja i kolona `depth`. Ciklusi se detaljnije obrađuju u [Etapi 2](./02_ctes_and_recursive_queries.md).

Ovo je samo pregled. Početni i rekurzivni deo, uslov zaustavljanja i ciklusi detaljno su obrađeni u [Etapi 2 — CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md). Razlika između skupovnih operatora `UNION` i `UNION ALL` sledi u [Etapi 3](./README.md#etapa-3--skupovne-operacije).

---

## 5. SQLite i PostgreSQL: šta je isto, a šta se razlikuje?

| Tema                                              | SQLite                                                    | PostgreSQL                                                                    |
| ------------------------------------------------- | --------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Osnovni `SELECT` i `WITH ime AS (...) SELECT ...` | Uobičajena sintaksa                                       | Ista u uobičajenim upitima                                                    |
| `VALUES` unutar primera sa CTE-jem                | Podržano                                                  | Podržano                                                                      |
| Tipovi kolona u `VALUES`                          | Vrednosti mogu zadržati različite skladišne klase         | Za svaku izlaznu kolonu razrešava se zajednički tip                           |
| Rekurzivni CTE                                    | Podržan; `RECURSIVE` može da se izostavi                  | Podržan; za rekurzivni CTE napiši `RECURSIVE`                                 |
| Pojednostavljen primer brojeva iznad              | Radi                                                      | Radi                                                                          |
| Neagregirana kolona u `GROUP BY` upitu            | SQLite dopušta neke „gole“ kolone; rezultat nije prenosiv | Uobičajeno mora biti grupisana ili agregirana                                 |
| Data-modifying CTE telo                           | CTE telo je upit koji vraća redove                        | `INSERT`, `UPDATE`, `DELETE` i `MERGE` mogu biti CTE telo                     |
| Materijalizacija običnog CTE-ja                   | Optimizator bira; smernice su neobavezujuće               | Pravila zavise od referenci; postoje `MATERIALIZED`/`NOT MATERIALIZED` opcije |
| Prikaz Boolean rezultata                          | SQLite CLI obično prikazuje `0` i `1`                     | `psql` prikazuje `f` i `t`                                                    |
| Tipovi i konverzije                               | Fleksibilnije ponašanje u običnim tabelama                | Strože određivanje tipova u mnogim izrazima                                   |
| Okruženje                                         | Često se koristi kao ugrađena baza u fajlu ili memoriji   | Uobičajeno se koristi kao serverska baza kojoj se klijent povezuje            |

Za prenosive rekurzivne primere uvek koristi `WITH RECURSIVE`. Za prenosive agregatne upite izaberi kolone koje su grupisane ili agregirane; nemoj se oslanjati na SQLite-ovo prihvatanje gole kolone. Kod `VALUES` izraza obrati pažnju na tipove: mali primer sa celim brojevima radi u oba sistema, ali SQLite i PostgreSQL mogu različito odrediti tip iste izlazne kolone.

`SQL` naredbe su odvojene od komandnih alata. Na primer, `SELECT ...;` je `SQL` naredba, dok je `.tables` posebna komanda `SQLite CLI`-ja. U `psql`-u postoje **druge meta-komande**, koje nisu `SQL` naredbe i biće obrađene u `PostgreSQL` okruženje.

---

## 6. Šta zapamtiti sada

- `WITH` stavlja jedan ili više imenovanih pomoćnih upita ispred glavne naredbe.
- `CTE` ime važi u okviru jedne `SQL` naredbe; ono samo po sebi ne pravi trajnu tabelu.
- Običan `SELECT` CTE nije samostalna naredba. PostgreSQL-ov data-modifying CTE je važan izuzetak: izvršava se jednom i kada glavni iskaz ne čita njegov izlaz.
- CTE ne znači nužno fizičku privremenu tabelu niti automatsko ubrzanje; optimizator može izabrati ugrađivanje ili materijalizaciju.
- `FROM sample` čita redove koje je definisao `sample`.
- `WHERE` filtrira redove pre grupisanja, a `HAVING` filtrira već formirane grupe.
- U prenosivom agregatnom upitu biraj grupisane kolone i agregatne izraze; ne oslanjaj se na SQLite-ove gole kolone.
- `COUNT(*)` broji redove; `COUNT(kolona)` zanemaruje `NULL` vrednosti u toj koloni.
- `VALUES` redovi moraju imati isti broj kolona, dok se pravila za tipove razlikuju između SQLite-a i PostgreSQL-a.
- Sintaksni redosled klauzula i konceptualni tok obrade nisu isto što ni fizički plan izvršavanja `SQL` naredbe.
- Bez `ORDER BY` nema garantovanog redosleda, čak ni kada upit koristi `LIMIT`.
- Za prenosivost napiši `WITH RECURSIVE` za rekurzivne CTE-jeve, čak i kada SQLite prihvata kraći oblik.
- `UNION ALL` čuva ponovljene redove; njegovu ulogu u rekurziji razmatra [Etapa 2](./02_ctes_and_recursive_queries.md), a skupovne operacije detaljno obrađuje [Etapa 3](./README.md#etapa-3--skupovne-operacije).

---

### Kratka samostalna provera

1. U `VALUES` primeru promeni vrednosti i predvidi rezultate pre pokretanja. Zatim proveri rezultat u SQLite-u i PostgreSQL-u.
2. Za osam redova u primeru sa `GROUP BY`-om napiši koliko redova ostane posle `WHERE`, koliko grupa nastane i koje prolaze `HAVING`.
3. Objasni zašto `SELECT kolona1, kolona2 ... GROUP BY kolona1` nije prenosiv, čak i ako SQLite vrati rezultat.
4. Uporedi `typeof(v)` u SQLite-u sa `pg_typeof(v)` u PostgreSQL-u za `VALUES (1), (2.5)`. Zašto se rezultati tipova razlikuju?
5. U primeru sa tri zavisna CTE-ja promeni uslov `ABS(v) BETWEEN 5 AND 10`. Koji CTE koraci moraju da se promene da bi se promenio konačni rezultat?
6. Promeni gornju granicu u rekurzivnom primeru sa `3` na `5`. Predvidi rezultat, pa pokreni primer u obe baze.
7. Samo u PostgreSQL-u pokreni DML CTE probu i proveri da `ROLLBACK` vrati privremeni eksperiment u početno stanje.

---

## Veza sa SQLAlchemy 2.0

`SQLAlchemy 2.0` Core gradi `SQL` upite pomoću `Python` izraza. `select()` predstavlja upit, a `.cte("ime")` ga izlaže kao imenovani CTE:

```python
from sqlalchemy import literal, select
from sqlalchemy.dialects import postgresql, sqlite

sample = select(literal(5).label("v")).cte("sample")
statement = select(sample.c.v)

print(statement.compile(dialect=sqlite.dialect()))
print(statement.compile(dialect=postgresql.dialect()))
```

Ovde `sample` jeste `Python` ime koje drži `SQLAlchemy` objekat, dok `sample` u generisanom `SQL`-u predstavlja `CTE`. `literal(5)` se pretvara u bind parametar, a dijalekti mogu ispisati različitu placeholder sintaksu. `compile()` prikazuje generisani SQL; on sam **ne izvršava** upit niti dokazuje da će baza prihvatiti njegove tipove ili semantiku.

SQLAlchemy pojednostavljuje sastavljanje i vezivanje parametara, ali ne može sam da ukloni razliku između SQLite-ovog i PostgreSQL-ovog ponašanja. Na primer, ORM ili Core upit i dalje mora da poštuje pravila grupisanja i tipove ciljne baze. Zato upit proveri izvršavanjem na SQLite-u, a zatim i na PostgreSQL-u.

---

## Zvanična dokumentacija i povezane lekcije

- [SQLite: WITH clause](https://www.sqlite.org/lang_with.html)
- [SQLite: SELECT statement](https://www.sqlite.org/lang_select.html)
- [SQLite: datatypes, storage classes, and type affinity](https://www.sqlite.org/datatype3.html)
- [SQLite: expression and `BETWEEN` rules](https://www.sqlite.org/lang_expr.html)
- [PostgreSQL 19: WITH queries](https://www.postgresql.org/docs/19/queries-with.html)
- [PostgreSQL 19: SELECT](https://www.postgresql.org/docs/19/sql-select.html)
- [PostgreSQL 19: `VALUES` lists and common output types](https://www.postgresql.org/docs/19/queries-values.html)
- [PostgreSQL 19: table expressions, `GROUP BY`, and `HAVING`](https://www.postgresql.org/docs/19/queries-table-expressions.html)
- [PostgreSQL 19: comparison operators and `BETWEEN`](https://www.postgresql.org/docs/19/functions-comparison.html)
- [Postojeća SQLite lekcija o CTE-jevima](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md)

- [Postojeća SQLite lekcija o UNION, INTERSECT i EXCEPT](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md)

---
