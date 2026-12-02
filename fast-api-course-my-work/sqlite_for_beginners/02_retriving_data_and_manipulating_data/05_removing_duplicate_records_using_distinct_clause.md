# 05 — Uklanjanje ponovljenih vrednosti iz rezultata pomoću `DISTINCT`

## Cilj lekcije

U ovoj lekciji naučićeš kako `DISTINCT` uklanja ponovljene redove iz rezultata upita. Primeri koriste tabelu `customers` iz Chinook baze i pokazuju razliku između jedinstvenih vrednosti jedne kolone i jedinstvenih kombinacija više kolona.

Prethodna lekcija: [Sortiranje rezultata pomoću `ORDER BY`](04_sorting_data_using_order_by_clause.md).

---

## Zašto koristiti `DISTINCT`

Kada izabereš jednu kolonu iz tabele, ista vrednost može da se pojavi u mnogo redova. U Chinook tabeli `customers` postoji 59 kupaca, a neki od njih žive u istom gradu. Ako želiš spisak gradova, ponovljeni nazivi gradova obično nisu potrebni.

Bez `DISTINCT`, upit vraća vrednost grada za svakog kupca:

```sql
SELECT City
FROM customers;
```

Sa `DISTINCT` dobijaš samo jedinstvene vrednosti izabrane kolone:

```sql
SELECT DISTINCT City
FROM customers;
```

`DISTINCT` piše se odmah posle `SELECT`, pre liste kolona. U trenutnoj Chinook bazi prethodni upit vraća 53 različite vrednosti grada umesto 59 redova.

```mermaid
flowchart LR
    customers[("customers<br/>59 kupaca")] --> select["SELECT City<br/>59 vrednosti, neke se ponavljaju"]
    select --> distinct["DISTINCT"]
    distinct --> result["Rezultat<br/>53 jedinstvena grada"]
```

Ako želiš rezultat **sortiran po abecedi**, kombinuješ `DISTINCT` sa `ORDER BY`:

```sql
SELECT DISTINCT City
FROM customers
ORDER BY City;
```

`DISTINCT` uklanja ponavljanja, a `ORDER BY` određuje redosled prikaza. Bez `ORDER BY` ne treba se oslanjati na redosled rezultata.

---

## Šta se smatra ponovljenim redom

Kada je izabrana jedna kolona, ponovljene vrednosti te kolone se pojavljuju samo jednom. Na primer, Chinook podaci sadrže više kupaca iz sledećih gradova:

| City   | Broj redova kupaca | Koliko puta se pojavljuje uz `DISTINCT City` |
| ------ | -----------------: | -------------------------------------------: |
| Berlin |                  2 |                                            1 |
| London |                  2 |                                            1 |
| Paris  |                  2 |                                            1 |
| Prague |                  2 |                                            1 |

Ovo ne znači da su ti redovi kupaca duplikati. Kupci su različiti; samo dele istu vrednost u koloni `City`.

---

## `DISTINCT` sa više kolona

Kada navedeš više kolona, `DISTINCT` proverava kombinaciju vrednosti u svim izabranim kolonama:

```sql
SELECT DISTINCT Country, City
FROM customers
ORDER BY Country, City, CustomerId
LIMIT 15;
```

Izlaz na prethodni upit prikazuje prvih 15 jedinstvenih kombinacija države i grada, sortirane po državi, gradu i ID-u kupca.

```sql
╭───────────┬─────────────────────╮
│  Country  │        City         │
╞═══════════╪═════════════════════╡
│ Argentina │ Buenos Aires        │
│ Australia │ Sidney              │
│ Austria   │ Vienne              │
│ Belgium   │ Brussels            │
│ Brazil    │ Brasília            │
│ Brazil    │ Rio de Janeiro      │
│ Brazil    │ São José dos Campos │
│ Brazil    │ São Paulo           │
│ Canada    │ Edmonton            │
│ Canada    │ Halifax             │
│ Canada    │ Montréal            │
│ Canada    │ Ottawa              │
│ Canada    │ Toronto             │
│ Canada    │ Vancouver           │
│ Canada    │ Winnipeg            │
╰───────────┴─────────────────────╯
```

**ZAKLJUČAK:** `DISTINCT` uklanja duplikate na osnovu kombinacije svih navedenih kolona u `SELECT` listi. Ako se vrednosti razlikuju u bilo kojoj od kolona, red se smatra jedinstvenim. Primer je npr. **ista država sa različitim gradovima — svaki par država–grad se tretira kao jedinstven (naš primer)**.

**Dva reda su duplikati za ovaj upit** samo ako se vrednosti poklapaju i u `Country` i u `City`. Ako se država razlikuje, par je različit čak i kada bi naziv grada bio isti.

U Chinook bazi:

| Upit                                                                                               | Šta se broji                      | Rezultat |
| -------------------------------------------------------------------------------------------------- | --------------------------------- | -------: |
| `SELECT COUNT(DISTINCT Country) AS broj_jedinstvenih_drzava FROM customers;`                       | Različite države koje nisu `NULL` |       24 |
| `SELECT COUNT(*) AS broj_jedinstvenih_parova FROM (SELECT DISTINCT Country, City FROM customers);` | Različiti parovi države i grada   |       53 |

SQLite ne prihvata `COUNT(DISTINCT Country, City)`: `COUNT(DISTINCT ...)` prima jedan izraz. Zato drugi upit prvo izdvaja jedinstvene **parove** država–grad u podupitu, a zatim ih spoljašnji `COUNT(*)` broji. On ne broji samo jedinstvene države.

Važna razlika: `COUNT(DISTINCT Country)` ne broji `NULL`, dok `COUNT(*)` broji svaki par koji podupit vrati, čak i ako neka vrednost u paru jeste `NULL`. Navedeni brojevi važe za trenutnu Chinook kopiju.

---

### `DISTINCT` sa više od dve kolone

Kao što smo videli, `DISTINCT` može da se primeni na više kolona odjednom. SQLite tretira kombinaciju vrednosti u svim izabranim kolonama kao jedinstvenu. Na primer:

```sql
SELECT DISTINCT Country, City, Company
FROM customers
WHERE Company IS NOT NULL
ORDER BY Country, City, Company, CustomerId;
```

**IZLAZ:**

```text
╭────────────────┬─────────────────────┬──────────────────────────────────────────────────╮
│    Country     │        City         │                     Company                      │
╞════════════════╪═════════════════════╪══════════════════════════════════════════════════╡
│ Brazil         │ Rio de Janeiro      │ Riotur                                           │
│ Brazil         │ São José dos Campos │ Embraer - Empresa Brasileira de Aeronáutica S.A. │
│ Brazil         │ São Paulo           │ Banco do Brasil S.A.                             │
│ Brazil         │ São Paulo           │ Woodstock Discos                                 │
│ Canada         │ Edmonton            │ Telus                                            │
│ Canada         │ Vancouver           │ Rogers Canada                                    │
│ Czech Republic │ Prague              │ JetBrains s.r.o.                                 │
│ USA            │ Cupertino           │ Apple Inc.                                       │
│ USA            │ Mountain View       │ Google Inc.                                      │
│ USA            │ Redmond             │ Microsoft Corporation                            │
╰────────────────┴─────────────────────┴──────────────────────────────────────────────────╯
```

---

## `DISTINCT` ne garantuje redosled rezultata

Kada koristiš `DISTINCT`, SQLite uklanja duplikate, ali ne garantuje da će rezultat biti sortiran po određenom redosledu. Ako želiš da rezultat bude u određenom redosledu, uvek koristi `ORDER BY` klauzulu. Primer:

```sql
SELECT DISTINCT Country, City, Company
FROM customers
WHERE Company IS NOT NULL;
```

**IZLAZ:**

```text
╭────────────────┬─────────────────────┬──────────────────────────────────────────────────╮
│    Country     │        City         │                     Company                      │
╞════════════════╪═════════════════════╪══════════════════════════════════════════════════╡
│ Brazil         │ São José dos Campos │ Embraer - Empresa Brasileira de Aeronáutica S.A. │
│ Czech Republic │ Prague              │ JetBrains s.r.o.                                 │
│ Brazil         │ São Paulo           │ Woodstock Discos                                 │
│ Brazil         │ São Paulo           │ Banco do Brasil S.A.                             │
│ Brazil         │ Rio de Janeiro      │ Riotur                                           │
│ Canada         │ Edmonton            │ Telus                                            │
│ Canada         │ Vancouver           │ Rogers Canada                                    │
│ USA            │ Mountain View       │ Google Inc.                                      │
│ USA            │ Redmond             │ Microsoft Corporation                            │
│ USA            │ Cupertino           │ Apple Inc.                                       │
╰────────────────┴─────────────────────┴──────────────────────────────────────────────────╯
```

U ovom primeru, `DISTINCT` uklanja duplikate kombinacija `Country`, `City` i `Company`, tako da se svaka jedinstvena kombinacija pojavljuje samo jednom u rezultatu ali se **ne sortira automatski po tim kolonama (nema `ORDER BY` klauzule) pa je rezultat upita neuredan i može biti u proizvoljnom redosledu redova**.

Ako želiš da rezultat bude sortiran, moraš eksplicitno koristiti `ORDER BY` klauzulu, na primer:

```sql
SELECT DISTINCT Country, City, Company
FROM customers
WHERE Company IS NOT NULL
ORDER BY Country, City, Company, CustomerId;
```

**IZLAZ:**

```text
╭────────────────┬─────────────────────┬──────────────────────────────────────────────────╮
│    Country     │        City         │                     Company                      │
╞════════════════╪═════════════════════╪══════════════════════════════════════════════════╡
│ Brazil         │ Rio de Janeiro      │ Riotur                                           │
│ Brazil         │ São José dos Campos │ Embraer - Empresa Brasileira de Aeronáutica S.A. │
│ Brazil         │ São Paulo           │ Banco do Brasil S.A.                             │
│ Brazil         │ São Paulo           │ Woodstock Discos                                 │
│ Canada         │ Edmonton            │ Telus                                            │
│ Canada         │ Vancouver           │ Rogers Canada                                    │
│ Czech Republic │ Prague              │ JetBrains s.r.o.                                 │
│ USA            │ Cupertino           │ Apple Inc.                                       │
│ USA            │ Mountain View       │ Google Inc.                                      │
│ USA            │ Redmond             │ Microsoft Corporation                            │
╰────────────────┴─────────────────────┴──────────────────────────────────────────────────╯
```

U varijanti gde se koristi `DISTINCT`, `WHERE` i `ORDER BY`, redosled kolona u `ORDER BY` klauzuli određuje kako će rezultati biti sortirani a `WHERE` klauzula filtrira redove i uklanja one koji sadrže `NULL` pre nego što se sa `DISTINCT` klauzulom duplikati uklone, čime se osigurava da se u rezultatu prikažu samo jedinstvene i relevantne vrednosti.

**NAPOMENA** U varijanti sa `DISTINCT` i `ORDER BY`, bez `WHERE` klauzule koja filtrira `NULL` vrednosti, `DISTINCT` će tretirati `NULL` kao validnu vrednost i može se pojaviti jednom u rezultatu ako je `DISTINCT` primenjen samo na jednu kolonu. Ako je `DISTINCT` primenjen na više kolona, kombinacija vrednosti `NULL` sa drugim vrednostima će se tretirati kao jedinstvena i može se pojaviti više puta.

Primer **sa jednom kolonom** u klauzuli `DISTINCT` i `NULL` vrednostima u toj koloni:

```sql
SELECT DISTINCT Company
FROM customers
ORDER BY Company
LIMIT 30;
```

**IZLAZ:**

```text
╭──────────────────────────────────────────────────╮
│                     Company                      │
╞══════════════════════════════════════════════════╡
│ NULL                                             │
│ Apple Inc.                                       │
│ Banco do Brasil S.A.                             │
│ Embraer - Empresa Brasileira de Aeronáutica S.A. │
│ Google Inc.                                      │
│ JetBrains s.r.o.                                 │
│ Microsoft Corporation                            │
│ Riotur                                           │
│ Rogers Canada                                    │
│ Telus                                            │
│ Woodstock Discos                                 │
╰──────────────────────────────────────────────────╯
```

Primer **sa višestrukim kolonama** u klauzuli `DISTINCT` i `NULL` vrednostima u kolonama `Country`, `City` i `Company`:

```sql
SELECT DISTINCT Country, City, Company
FROM customers
ORDER BY Country, City, Company
LIMIT 30;
```

**IZLAZ:**

```text
╭────────────────┬─────────────────────┬──────────────────────────────────────────────────╮
│    Country     │        City         │                     Company                      │
╞════════════════╪═════════════════════╪══════════════════════════════════════════════════╡
│ Argentina      │ Buenos Aires        │ NULL                                             │
│ Australia      │ Sidney              │ NULL                                             │
│ Austria        │ Vienne              │ NULL                                             │
│ Belgium        │ Brussels            │ NULL                                             │
│ Brazil         │ Brasília            │ NULL                                             │
│ Brazil         │ Rio de Janeiro      │ Riotur                                           │
│ Brazil         │ São José dos Campos │ Embraer - Empresa Brasileira de Aeronáutica S.A. │
│ Brazil         │ São Paulo           │ Banco do Brasil S.A.                             │
│ Brazil         │ São Paulo           │ Woodstock Discos                                 │
│ Canada         │ Edmonton            │ Telus                                            │
│ Canada         │ Halifax             │ NULL                                             │
│ Canada         │ Montréal            │ NULL                                             │
│ Canada         │ Ottawa              │ NULL                                             │
│ Canada         │ Toronto             │ NULL                                             │
│ Canada         │ Vancouver           │ Rogers Canada                                    │
│ Canada         │ Winnipeg            │ NULL                                             │
│ Canada         │ Yellowknife         │ NULL                                             │
│ Chile          │ Santiago            │ NULL                                             │
│ Czech Republic │ Prague              │ NULL                                             │
│ Czech Republic │ Prague              │ JetBrains s.r.o.                                 │
│ Denmark        │ Copenhagen          │ NULL                                             │
│ Finland        │ Helsinki            │ NULL                                             │
│ France         │ Bordeaux            │ NULL                                             │
│ France         │ Dijon               │ NULL                                             │
│ France         │ Lyon                │ NULL                                             │
│ France         │ Paris               │ NULL                                             │
│ Germany        │ Berlin              │ NULL                                             │
│ Germany        │ Frankfurt           │ NULL                                             │
│ Germany        │ Stuttgart           │ NULL                                             │
│ Hungary        │ Budapest            │ NULL                                             │
╰────────────────┴─────────────────────┴──────────────────────────────────────────────────╯
```

---

## `DISTINCT` ne menja podatke u tabeli

`DISTINCT` utiče samo na rezultat upita. Ne briše redove, ne menja tabelu i ne spaja kupce koji imaju istu vrednost u `City`.

| Operacija                  | Menja rezultat upita?                  | Menja redove u tabeli?    |
| -------------------------- | -------------------------------------- | ------------------------- |
| `SELECT DISTINCT City ...` | Da, uklanja ponovljene vrednosti grada | Ne                        |
| `DELETE ...`               | Nije operacija za čitanje rezultata    | Da, briše izabrane redove |

Nemoj koristiti `DISTINCT` kao zamenu za brisanje neželjenih podataka. Ako tabela sadrži podatke koje treba ispraviti ili obrisati, to je zasebna operacija i zahteva pažljivu proveru.

Takođe, ako izabereš sve kolone, ponovljena vrednost u jednoj koloni nije dovoljna da bi ceo red bio duplikat. U tabeli `customers`, `CustomerId` je jedinstven, pa bi `SELECT DISTINCT * FROM customers;` i dalje vratio svakog kupca.

---

## Vrednosti `NULL`

Ako izabrana kolona sadrži više vrednosti `NULL`, SQLite ih pri primeni `DISTINCT` tretira kao ponovljene vrednosti i u rezultatu prikaže jednu `NULL` vrednost. U Chinook tabeli `customers` trenutno nema `NULL` vrednosti u `City`.

`NULL` nije isto što i prazan tekst. Detaljnije ćeš ga obrađivati u lekciji [Identifikovanje NULL vrednosti](07_identifying_null_values.md).

---

### Ivični slučajevi: kolacija, `NULL` i prazan tekst

`DISTINCT` koristi pravila poređenja (kolaciju) izraza. Sa podrazumevanom `BINARY` kolacijom, `Paris` i `PARIS` su različite tekstualne vrednosti. Ako izabrani izraz koristi ugrađenu `NOCASE` kolaciju, ASCII velika i mala slova se pri poređenju ne razlikuju. Ugrađeni `NOCASE` nije lokalizovano poređenje srpskog teksta niti puna Unicode provera jednakosti bez obzira na veličinu slova.

Više `NULL` vrednosti se u rezultatu `SELECT DISTINCT` svodi na jednu vrednost. Prazan tekst `''`, međutim, ostaje posebna vrednost i nije jednak `NULL`. Ispod je samostalna proba koja ne menja Chinook bazu:

```sql
WITH sample(city) AS (
    VALUES ('Paris'), ('PARIS'), ('Paris'), (NULL), (NULL), ('')
)
SELECT DISTINCT city
FROM sample
ORDER BY city;
```

Rezultat Upita:

```sql
╭───────╮
│ city  │
╞═══════╡
│       │
│       │
│ PARIS │
│ Paris │
╰───────╯
```

U ovom prikazu **prvi prazan red sadrži `NULL`, a drugi prazan tekst `''`**. SQLite CLI ovde prikazuje `NULL` kao prazno polje, pa obe vrednosti izgledaju isto. Podrazumevano SQLite sortira `NULL` pre tekstualnih vrednosti pri `ORDER BY city ASC`.

U SQLite CLI-ju možeš promeniti samo način prikazivanja `NULL` vrednosti u trenutnoj sesiji pomoću dot-komande:

```text
.nullvalue [NULL]
```

Kada ponovo pokreneš upit, prvi red biće prikazan kao `[NULL]` ili bilo koji drugi natpis koji odrediš (npr. `nullvalue NULL` u SQLite CLI-ju je u tabeli prikazano kao `NULL` bez `[]`), a drugi će ostati prazan. Ovo ne menja podatke ni SQL rezultat.

Rezultat upita posle `.nullvalue NULL` u SQLite CLI-ju može izgledati ovako:

```sql
╭───────╮
│ city  │
╞═══════╡
│ NULL  │
│       │
│ PARIS │
│ Paris │
╰───────╯
```

Drugi alati mogu drugačije prikazivati `NULL`. Natpis poput `[NULL]` ili `NULL` sam po sebi nije dokaz tipa ako tekstualni podatak ima isti sadržaj; za pouzdanu proveru možeš prikazati `quote(city)` i `typeof(city)` nad rezultatom `SELECT DISTINCT`, kao u [Danu 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md).

Prvi upit zadržava jedan `NULL`, jedan prazan tekst i po jedan zapis za `Paris` i `PARIS`.

Ako promeniš izraz u `city COLLATE NOCASE`, `Paris` i `PARIS` se svode na jednu vrednost:

```sql
WITH sample(city) AS (
    VALUES ('Paris'), ('PARIS'), ('Paris'), (NULL), (NULL), ('')
)
SELECT DISTINCT city COLLATE NOCASE AS city
FROM sample
ORDER BY city COLLATE NOCASE;
```

Rezultat upita sa `COLLATE NOCASE`:

```sql
╭───────╮
│ city  │
╞═══════╡
│ NULL  │
│       │
│ Paris │
╰───────╯
```

U ovom primeru, `COLLATE NOCASE` omogućava da se vrednosti `Paris` i `PARIS` tretiraju kao iste prilikom određivanja jedinstvenih vrednosti, pa se u rezultatu pojavljuje samo jedna od njih.

Ovo i dalje menja samo rezultat upita. Ne dodaje `UNIQUE` ograničenje i ne uklanja slične vrednosti iz stvarne tabele.

---

## Veza sa SQLAlchemy 2.0 i FastAPI-jem

U SQLAlchemy 2.0 možeš da zatražiš jedinstvene vrednosti grada ovako:

```python
from sqlalchemy import select

statement = (
    select(Customer.city)
    .distinct()
    .order_by(Customer.city)
)
```

Primer pretpostavlja da ORM model `Customer` ima atribut `city`. Naziv Python atributa može se razlikovati od naziva kolone u bazi.

Takav upit je koristan, na primer, kada API treba da ponudi listu gradova za izbor. Pažljivo odredi koje kolone uključuješ: `select(Customer.country, Customer.city).distinct()` daje jedinstvene parove država i gradova, a ne samo jedinstvene države.

Takođe, možemo primeniti `COLLATE NOCASE` na izabrani izraz i na sortiranje. Tako `DISTINCT` tretira tekst koji se razlikuje samo po velikim i malim ASCII slovima kao isti:

```python
from sqlalchemy import select

city_nocase = Customer.city.collate("NOCASE")
statement = (
    select(city_nocase.label("city"))
    .distinct()
    .order_by(city_nocase)
)
```

Generisani SQLite SQL odgovara obliku:

```sql
SELECT DISTINCT customers.city COLLATE "NOCASE" AS city
FROM customers
ORDER BY customers.city COLLATE "NOCASE";
```

`.collate("NOCASE")` je metod na SQLAlchemy izrazu; alternativno se može koristiti `collate(Customer.city, "NOCASE")` uz `from sqlalchemy.sql import collate`. Oba oblika ovde grade isti SQL. Metod ne zahteva poseban import funkcije `collate`.

`COLLATE` uz izraz u `SELECT`-u utiče na poređenje pri `DISTINCT`, a `COLLATE` u `ORDER BY` na sortiranje.

Samo po sebi, `.order_by(Customer.city.collate("NOCASE"))` ne menja kolaciju izabranog izraza: ako kolona inače koristi `BINARY`, `Paris` i `PARIS` ostaju dve različite vrednosti. Ako kolona već ima deklarisanu `NOCASE` kolaciju, `DISTINCT` može da je koristi i bez eksplicitnog `COLLATE` u izrazu. Primer:

```sql
-- Primer upita sa `COLLATE NOCASE` u `ORDER BY` ali ne u `SELECT`
SELECT DISTINCT customers.city
FROM customers
ORDER BY customers.city COLLATE "NOCASE";

-- Primer upita sa `COLLATE NOCASE` u `SELECT` i `ORDER BY`
SELECT DISTINCT customers.city COLLATE "NOCASE"
FROM customers
ORDER BY customers.city COLLATE "NOCASE";

-- Objašnjenje:
-- Prvi upit koristi `COLLATE NOCASE` samo u `ORDER BY`, pa `DISTINCT` i dalje razlikuje `Paris` i `PARIS`.
-- Drugi upit koristi `COLLATE NOCASE` i u `SELECT`-u, pa `DISTINCT` tretira `Paris` i `PARIS` kao iste vrednosti.
-- U oba slučaja, `NULL` i prazni tekst `''` ostaju različiti, jer `NOCASE` ne menja tretman `NULL` vrednosti niti praznog teksta.
```

Rezultat može sadržati jednu od varijanti `Paris` ili `PARIS`; ne oslanjaj se na to koja će biti prikazana. `NOCASE` ne menja sačuvani tekst, ne spaja `NULL` sa praznim tekstom i ugrađeno poređenje nije potpuno Unicode case-folding poređenje. Više o ovoj razlici nalazi se u [Danu 11](../pitanja_i_odgovori/dan_11_retriving_data_and_manipulating_data.md).

---

## Provera razumevanja

**1. Šta radi `DISTINCT` u upitu za `City`?**

- `DISTINCT` uklanja duplikate iz rezultata upita, tako da se svaka vrednost pojavljuje samo jednom. To znači da će se u rezultatu pojaviti samo jedinstvene vrednosti kolone `City`.

**2. Zašto Chinook upit bez `DISTINCT` može da vrati više od jednog reda za London?**

- Bez `DISTINCT`, upit vraća sve redove koji zadovoljavaju uslov, uključujući duplikate. Ako više kupaca živi u Londonu, svaki od njih će biti prikazan kao poseban red.

**3. Da li `SELECT DISTINCT Country, City` pravi jedinstvene gradove ili jedinstvene parove država–grad?**

- `SELECT DISTINCT Country, City` pravi jedinstvene parove država–grad. To znači da će kombinacija `Country` i `City` biti jedinstvena u rezultatu, ali isti grad može da se pojavi više puta ako je u različitim državama.

**4. Da li `DISTINCT` briše ponovljene redove iz tabele?**

- Ne, `DISTINCT` ne menja samu tabelu. On samo filtrira rezultate upita tako da se duplikati ne pojavljuju u rezultatu. Tabela ostaje nepromenjena.

**5. Zašto `SELECT DISTINCT * FROM customers` i dalje vraća sve kupce?**

- `SELECT DISTINCT *` vraća jedinstvene redove na osnovu svih kolona. Ako tabela `customers` nema potpuno identične redove (što je obično slučaj jer svaka kolona, uključujući primarni ključ `CustomerId`, razlikuje redove), svaki red će biti jedinstven i `DISTINCT` neće ukloniti nijedan od njih.

**6. Da li `DISTINCT` određuje redosled redova?**

- Ne, `DISTINCT` samo uklanja duplikate iz rezultata. Redosled redova nije garantovan i može zavisiti od implementacije baze podataka. Ako želiš određeni redosled, moraš koristiti `ORDER BY`.

**7. Zašto `NULL` i `''` nisu ista vrednost u rezultatu `DISTINCT`?**

- `NULL` predstavlja nepoznatu ili nedostajuću vrednost, dok `''` predstavlja prazan tekst. U kontekstu `DISTINCT`, `NULL` se ne smatra jednakim bilo kojoj drugoj vrednosti, uključujući prazan tekst, pa će se `NULL` i `''` tretirati kao različite vrednosti u rezultatu.

**8. Da li `DISTINCT` može da se koristi sa više kolona?**

- Da, `DISTINCT` može da se koristi sa više kolona. U tom slučaju, jedinstvenost se određuje kombinacijom svih navedenih kolona. Redovi će biti smatrani duplikatima samo ako su sve navedene kolone identične.

---

## Vežbe

### Vežba 1 — Spisak gradova

1. Izvrši `SELECT City FROM customers;`.
2. Zatim izvrši `SELECT DISTINCT City FROM customers;`.
3. Uporedi broj redova i objasni zašto se razlikuje.
4. Dodaj `ORDER BY City` i proveri kako se menja redosled prikaza.

---

### Vežba 2 — Spisak država

1. Napiši upit koji vraća jedinstvene države iz `customers`.
2. Dodaj `ORDER BY` da bi rezultat bio pregledan.
3. Prebroj vraćene države i uporedi sa brojem u tabeli iz lekcije.

---

### Vežba 3 — Jedinstveni parovi

1. Napiši upit koji vraća jedinstvene kombinacije `Country` i `City`.
2. Sortiraj prvo po `Country`, pa po `City`.
3. Objasni zašto ovaj rezultat ima više redova nego spisak jedinstvenih država.

---

### Vežba 4 — Predvidi rezultat

Bez pokretanja upita, predvidi da li će sledeći redovi rezultata biti isti ili različiti, pa zatim proveri odgovor u SQLite-u:

| Country | City           |
| ------- | -------------- |
| Brazil  | São Paulo      |
| Brazil  | São Paulo      |
| Brazil  | Rio de Janeiro |

Objasni koje redove bi `SELECT DISTINCT Country, City` zadržao i zašto.

---

### Vežba 5 — Razlikuj rezultat od tabele

Izvrši:

```sql
SELECT DISTINCT City
FROM customers
ORDER BY City;
```

Zatim ponovo prikaži `City` iz tabele bez `DISTINCT`. Objasni zašto su ponovljene vrednosti i dalje prisutne u tabeli. Razmisli o tome da `DISTINCT` samo filtrira rezultat upita, ali ne menja same podatke u tabeli.

```sql
SELECT City
FROM customers
ORDER BY City;
```

---

## Vežba u SQLAlchemy 2.0

1. Pokreni [ORM primer za lekciju 05](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py) i uporedi jedinstvene gradove sa jedinstvenim parovima države i grada.
2. Pregledaj izraz sa `Customer.city.collate("NOCASE")`; proveri da kolacija utiče na poređenje pri `DISTINCT` kada je primenjena na izabrani izraz, ne samo na sortiranje.
3. Uporedi sa [SQL Playground skriptom](../playground/sql/02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.sql). Rezultat može prikazati bilo koju od tekstualnih varijanti koje se smatraju istom vrednošću; ne oslanjaj se na to koja će biti zadržana.

---
