# 01 — SQLite `BETWEEN` operator

## Cilj lekcije

U ovoj lekciji naučićeš kako da pomoću operatora `BETWEEN` filtriraš vrednosti koje se nalaze unutar opsega. Koristićemo tabelu `invoices` iz Chinook baze, a zatim ćemo razmotriti tekstualne vrednosti, datume, `NOT BETWEEN` i česte granične slučajeve.

Prethodna lekcija: [Filtriranje redova pomoću `WHERE`](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md).

Operatori poput `BETWEEN`, `IN`, `LIKE` i `GLOB` pojavljivali su se i u ranijim primerima. Ova oblast ih obrađuje sistematski, tako da možeš prvo da pređeš gradivo, a zatim da ga ponavljaš.

---

## Čemu služi `BETWEEN`

`BETWEEN` proverava da li se izraz nalazi između donje i gornje granice:

```sql
izraz BETWEEN donja_granica AND gornja_granica
```

Uobičajeno se koristi kao uslov u `WHERE` klauzuli:

```sql
SELECT kolone
FROM tabela
WHERE izraz BETWEEN donja_granica AND gornja_granica;
```

Važno: `BETWEEN` uključuje **obe granice**. Uslov:

```sql
vrednost BETWEEN 5 AND 10
```

znači isto što i:

```sql
vrednost >= 5 AND vrednost <= 10
```

Ovakav način ponašanja znači da `BETWEEN` daje isti rezultat kada je izraz **deterministički** i zavisi samo od ulaznih vrednosti, a ne od spoljnog stanja ili slučajnih faktora.

**Deterministički izraz** je izraz koji vraća **isti rezultat za iste ulazne vrednosti.** Na primer, `ABS(v)` je deterministički za istu vrednost `v`. Jednostavno rečeno, **rezultat zavisi samo od ulaznih vrednosti, a ne od spoljnog stanja ili slučajnih faktora.**

`ABS(5)` uvek daje **istu izlaznu vrednost 5**, bez obzira na spoljne okolnosti, dok funkcije poput `CURRENT_DATE` ili `RANDOM()` mogu davati **različite rezultate pri svakom pozivu**, čak i za iste ulazne vrednosti.

Tako na primer funkcija `RANDOM()` **može vratiti različite brojeve pri svakom pozivu**, što znači da **nije deterministička funkcija.**

Isto tako `CURRENT_DATE` **može davati različite rezultate u različitim danima**, što takođe čini ovu funkciju nedeterminističkom.

Zbog svega navedenog, upotreba **ne determinističkih** izraza u `BETWEEN` uslovima može dovesti do **ne očekivanih rezultata**, jer rezultat zavisi od spoljnog stanja (npr. **trenutnog datuma**) ili slučajnih faktora (npr. funkcije `RANDOM()`), a ne samo od ulaznih vrednosti.

```sql
-- v je fiksna vrednost tekućeg reda; ABS(v) daje isti rezultat za isti v.
WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
)
SELECT
    v,
    ABS(v) BETWEEN 5 AND 10 AS preko_between,
    (ABS(v) >= 5 AND ABS(v) <= 10) AS preko_dva_poredjenja
FROM sample
ORDER BY v;
-- Dva oblika (preko BETWEEN i preko dva poređenja) daju isti rezultat za svaki red.
╭─────┬───────────────┬──────────────────────╮
│  v  │ preko_between │ preko_dva_poredjenja │
╞═════╪═══════════════╪══════════════════════╡
│ -12 │             0 │                    0 │
│  -7 │             1 │                    1 │
│   5 │             1 │                    1 │
│  10 │             1 │                    1 │
╰─────┴───────────────┴──────────────────────╯
```

Važno je razlikovati **vrednost izraza** od **broja njegovih izračunavanja (evaluacija).** Pod **evaluacijom** podrazumevamo koliko puta `SQLite` zapravo izračunava rezultat izraza tokom izvršavanja upita.

Na primer ako izraz sadrži funkciju `RANDOM()`, **svaka evaluacija može dati različitu vrednost**, dok deterministički izraz poput `ABS(v)` uvek daje isti rezultat za iste ulazne vrednosti.

```sql
-- Primer koji ilustruje evaluaciju izraza u BETWEEN i odvojenim poređenjima, deterministički izraz
WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
)
SELECT
    v,
    ABS(v) BETWEEN 5 AND 10 AS preko_between,
    (ABS(v) >= 5 AND ABS(v) <= 10) AS preko_dva_poredjenja
FROM sample;

-- Rezultat pokazuje da oba oblika (preko BETWEEN i preko dva poređenja) daju isti rezultat za deterministički izraz ABS(v).

╭─────┬───────────────┬──────────────────────╮
│  v  │ preko_between │ preko_dva_poredjenja │
╞═════╪═══════════════╪══════════════════════╡
│ -12 │             0 │                    0 │
│  -7 │             1 │                    1 │
│   5 │             1 │                    1 │
│  10 │             1 │                    1 │
╰─────┴───────────────┴──────────────────────╯


-- Primer koji ilustruje razliku u evaluaciji nedeterminističkog izraza RANDOM() između BETWEEN i odvojenih poređenja

WITH sample(v) AS (
    VALUES (-12), (-7), (5), (10)
)
SELECT
    v as vrednost,
    ABS(v) AS aps_vrednost,
    RANDOM() AS random_vrednost,
    ABS(v) BETWEEN 5 AND 10 AS aps_between,
    (ABS(v) >= 5 AND ABS(v) <= 10) AS aps_dva_poređenja,
    RANDOM() BETWEEN 5 AND 10 AS random_between,
    (RANDOM() >= 5 AND RANDOM() <= 10) AS random_dva_poređenja
FROM sample
ORDER BY aps_vrednost, vrednost DESC, random_vrednost DESC;

-- Rezultat pokazuje kako se RANDOM() evaluira svaki put kada se pozove, što može dovesti do različitih rezultata između BETWEEN i odvojenih poređenja.

╭──────────┬──────────────┬──────────────────────┬─────────────┬────────────────────┬────────────────┬──────────────────────╮
│ vrednost │ aps_vrednost │   random_vrednost    │ aps_between │ aps_dva_poređenja  │ random_between │ random_dva_poređenja │
╞══════════╪══════════════╪══════════════════════╪═════════════╪════════════════════╪════════════════╪══════════════════════╡
│        5 │            5 │   868658658575845329 │           1 │                  1 │              0 │                    1 │
│       -7 │            7 │ -5846495455679907005 │           1 │                  1 │              0 │                    0 │
│       10 │           10 │  4374884099390904344 │           1 │                  1 │              0 │                    0 │
│      -12 │           12 │  -184964072191721340 │           0 │                  0 │              0 │                    0 │
╰──────────┴──────────────┴──────────────────────┴─────────────┴────────────────────┴────────────────┴──────────────────────╯

-- Ponovni primer evaluacije RANDOM() funkcije u upitu daje različite rezultate pri svakom izvršavanju, jer se funkcija RANDOM() procenjuje nezavisno svaki put kada se pozove. Samim time i uslovi poređenja koji uključuju RANDOM() takođe mogu davati različite rezultate pri svakom izvršavanju upita.

╭──────────┬──────────────┬──────────────────────┬─────────────┬────────────────────┬────────────────┬──────────────────────╮
│ vrednost │ aps_vrednost │   random_vrednost    │ aps_between │ aps_dva_poređenja  │ random_between │ random_dva_poređenja │
╞══════════╪══════════════╪══════════════════════╪═════════════╪════════════════════╪════════════════╪══════════════════════╡
│        5 │            5 │  1867329813765685861 │           1 │                  1 │              0 │                    1 │
│       -7 │            7 │ -1437948444750279390 │           1 │                  1 │              0 │                    1 │
│       10 │           10 │ -2485163611448131027 │           1 │                  1 │              0 │                    0 │
│      -12 │           12 │   934652456507315432 │           0 │                  0 │              0 │                    0 │
╰──────────┴──────────────┴──────────────────────┴─────────────┴────────────────────┴────────────────┴──────────────────────╯
```

SQLite **procenjuje/izračunava** izraz `RANDOM()` svaki put kada ga napišeš u upitu. Samim time, rezultat može biti različit pri svakom evaluiranju funkcije `RANDOM()` .

Ako napišeš dva puta `RANDOM()` kao odvojena poređenja u upitu (npr. `RANDOM() >= 5 AND RANDOM() <= 10`), `SQLite` obično odvojeno procenjuje/izračunava vrednost koju vraća funkcija `RANDOM()` u upitu `RANDOM() >= 5` i da zatim iznova proceni/izračuna potpuno novu vrednost koju vraća funkcija `RANDOM()` u upitu `RANDOM() <= 10`.

Za deterministički izraz **evaluacija** ne menja rezultat ali za nedeterministički izraz može značajno uticati na konačni ishod upita, jer se vrednost izraza menja između evaluacija nedeterminističkih poziva.

Primer za **nedeterministički izraz** koji može dati različitu vrednost pri svakom pozivu je SQLite funkcija `random()`, jer svaki njen poziv vraća novu slučajnu vrednost.

```sql
-- Jedan poziv random() mora istovremeno biti >= 0 i <= -1, što je nemoguce.
SELECT random() BETWEEN 0 AND -1 AS jedan_poziv; -- uvek 0 (FALSE)

-- Ovde su dva odvojena poziva; prvi može biti nenegativan, a drugi negativan.
SELECT random() >= 0 AND random() <= -1 AS dva_poziva; -- može vratiti 1 (TRUE)

-- Ponavljanje čini razliku vidljivijom; tačan broj zavisi od slučajnih vrednosti.
WITH RECURSIVE pokušaji(n) AS (
    VALUES (1)
    UNION ALL
    SELECT n + 1 FROM pokušaji WHERE n < 1000
)
SELECT
    SUM(random() BETWEEN 0 AND -1) AS tačni_between,
    SUM(random() >= 0 AND random() <= -1) AS tačna_dva_poređenja,
    COUNT(*) AS broj_pokušaja
FROM pokušaji;

╭───────────────┬──────────────────────┬───────────────╮
│ tačni_between │ tačna_dva_poređenja  │ broj_pokušaja │
╞═══════════════╪══════════════════════╪═══════════════╡
│             0 │                  264 │          1000 │
╰───────────────┴──────────────────────┴───────────────╯

-- Ponavljanje eksperimenta pokazuje kako se rezultat menja pri svakom pokretanju.

╭───────────────┬─────────────────────┬───────────────╮
│ tačni_between │ tačna_dva_poređenja │ broj_pokušaja │
╞═══════════════╪═════════════════════╪═══════════════╡
│             0 │                 273 │          1000 │
╰───────────────┴─────────────────────┴───────────────╯
```

Prvi zbir (`tačni_between`) je uvek `0` zbog prirode operatora `BETWEEN`. Naime, nijedna slučajna vrednost ne može biti istovremeno veća ili jednaka `0` i manja ili jednaka `-1`. RANDOM() generiše celobrojne vrednosti (`INTEGER`) u intervalu od `-9223372036854775808` do `9223372036854775807`. Samim time, nijedna vrednost ne može zadovoljiti uslov između 0 i -1 pošto je taj opseg prazan i ne postoji nijedan broj koji bi mogao biti u njemu pa SQL izraz `random() BETWEEN 0 AND -1` uvek vraća `0` (FALSE).

Drugi zbir (`tačna_dva_poređenja`) obično sadrži neke tačne slučajeve, ali se broj tačnih slučajeva **menja** pri svakom pokretanju. Razlog je što se u izrazu `random() >= 0 AND random() <= -1` pozivaju dve **nezavisne slučajne vrednosti** za razliku od `random() BETWEEN 0 AND -1` kod kojeg se koristi **jedna vrednost za oba dela provere**. Dakle, prvi deo (`random() >= 0`) može biti tačan, dok drugi gotovo nikada neće biti tačan (`random() <= -1`), pa ukupni rezultat zavisi od kombinacije tih poziva pri svakom izvršavanju upita (procenjuje se istinitost različitih kombinacija `TRUE and FALSE`), što objašnjava zašto se vrednost `tačna_dva_poređenja` razlikuje između različitih pokretanja upita i **može biti različita svaki put kada se upit izvrši**, čak i kada se broj pokušaja (`broj_pokušaja`) ostane isti, jer se svaki put generišu nove slučajne vrednosti.

Ako pozoveš `random()` tokom `INSERT`-a i upišeš rezultat u tabelu, slučajna vrednost se izračunava tada. Kasniji `SELECT` čita već sačuvanu vrednost kolone; sam po sebi ne poziva ponovo `random()`.

```sql
-- Kreiranje tabele i ubacivanje slučajnih vrednosti u SQLite-u
-- Ovaj primer demonstrira kako se vrednosti generišu pomoću RANDOM() i čuvaju u tabeli,
-- što omogućava kasnije upite bez ponovnog generisanja slučajnih brojeva preko funkcije RANDOM().

-- Koristimo TEMP tabelu da ne menjamo Chinook bazu.
-- Ako ponovo pokreneš primer u istoj CLI sesiji, prethodna sačuvana TEMP tabela se prvo uklanja.
DROP TABLE IF EXISTS temp.random_vrednosti;

CREATE TEMP TABLE random_vrednosti (
    id INTEGER PRIMARY KEY,
    generisana_vrednost_pri_insertu INTEGER NOT NULL
);

-- RANDOM() se poziva prilikom INSERT-a, jednom za svaki red.
INSERT INTO random_vrednosti (generisana_vrednost_pri_insertu)
VALUES
    (random()),
    (random()),
    (random());

-- Čitamo vrednosti koje su sačuvane u tabeli.
SELECT * FROM random_vrednosti;

╭────┬──────────────────────╮
│ id │ generisana_vredno... │
╞════╪══════════════════════╡
│  1 │  7305576907753852218 │
│  2 │ -4972558503674157961 │
│  3 │  -172629790186752411 │
╰────┴──────────────────────╯

-- Čitanje na isti način, ali eksplicitno navodimo kolone koje želimo da prikažemo.
SELECT id, generisana_vrednost_pri_insertu
FROM random_vrednosti
ORDER BY id;

╭────┬──────────────────────╮
│ id │ generisana_vredno... │
╞════╪══════════════════════╡
│  1 │  7305576907753852218 │
│  2 │ -4972558503674157961 │
│  3 │  -172629790186752411 │
╰────┴──────────────────────╯

-- Ponovljeno čitanje vraća iste vrednosti iz kolone `generisana_vrednost_pri_insertu`, što potvrđuje da su vrednosti sačuvane u tabeli, a ne generisane ponovo.

SELECT id, generisana_vrednost_pri_insertu
FROM random_vrednosti
ORDER BY id;

╭────┬──────────────────────╮
│ id │ generisana_vredno... │
╞════╪══════════════════════╡
│  1 │  7305576907753852218 │
│  2 │ -4972558503674157961 │
│  3 │  -172629790186752411 │
╰────┴──────────────────────╯

-- Ovde se RANDOM() izričito poziva tokom SELECT-a i generiše novu vrednost za svaki red, nezavisno od sačuvane vrednosti.
-- Sačuvana vrednost ostaje ista, a nova vrednost se izračunava za svaki pojedinačni red u okviru upita.

SELECT
    id,
    generisana_vrednost_pri_insertu AS sačuvana_vrednost,
    random() AS nova_vrednost
FROM random_vrednosti
ORDER BY id;

╭────┬──────────────────────┬──────────────────────╮
│ id │  sačuvana_vrednost   │    nova_vrednost     │
╞════╪══════════════════════╪══════════════════════╡
│  1 │  7305576907753852218 │  1356359725303787797 │
│  2 │ -4972558503674157961 │ -6641868328319769406 │
│  3 │  -172629790186752411 │ -4029851110049015145 │
╰────┴──────────────────────┴──────────────────────╯

-- Pokreni isti upit ponovo: sačuvana_vrednost ostaje ista, nova_vrednost se generiše ponovo za svaki red, nezavisno od prethodnih vrednosti.

SELECT
    id,
    generisana_vrednost_pri_insertu AS sačuvana_vrednost,
    random() AS nova_vrednost
FROM random_vrednosti
ORDER BY id;

╭────┬──────────────────────┬──────────────────────╮
│ id │  sačuvana_vrednost   │    nova_vrednost     │
╞════╪══════════════════════╪══════════════════════╡
│  1 │  7305576907753852218 │ -3769699917390213390 │
│  2 │ -4972558503674157961 │  1588827300829580467 │
│  3 │  -172629790186752411 │  5397982524222975699 │
╰────┴──────────────────────┴──────────────────────╯

-- TEMP tabela važi samo u ovoj vezi i nestaje kada se SQLite CLI zatvori.
```

Prva dva `SELECT` upita prikazuju **iste vrednosti**, jer čitaju sačuvane podatke. U poslednja dva upita kolona `sačuvana_vrednost` ostaje ista, dok `random()` pravi nove slučajne vrednosti (`nova_vrednost`) tokom svakog izvršavanja upita.

Ovim se dokazuje da se funkcija `random()` poziva za **svaki red pojedinačno** kada se koristi u okviru `SELECT` upita, pošto se rezultat ne deli između redova pa `SELECT` vraća različite vrednosti za `nova_vrednost` čak i kada se upit ponovi.

**NAPOMENA:** Moguće je da se slučajno neka `nova_vrednost` **poklopi sa prethodnom.** Važno je da se funkcija ponovo poziva, a ne da njen **svaki rezultat mora biti drugačiji.**

---

## Opseg uključuje granice

Kao što je prethodno objašnjeno, `BETWEEN` uključuje granice. Zato su i `5` i `10` unutar opsega:

```sql
SELECT
    5 BETWEEN 5 AND 10 AS donja_granica_ukljucena,
    10 BETWEEN 5 AND 10 AS gornja_granica_ukljucena;
```

Oba izraza vraćaju `1` u SQLite-u, što predstavlja tačno (`TRUE`).

Reč `AND` između granica **deo je sintakse operatora** `BETWEEN`, znači **ne predstavlja logički operator u ovom kontekstu i gled se kao jedna celina.** Ne mešaj ga sa logičkim `AND`. Svaki dodatni uslov koji želiš da primeniš na rezultate `BETWEEN` stavi nakon cele provere opsega. U suprotnom može doći do pogrešnog tumačenja upita i neočekivanih rezultata.

Ne pokušavaj da menjaš redosled granica ili da koristiš logički `AND` unutar same provere opsega. Dodatne uslove navedi posle cele provere opsega. Velike ili male zagrade mogu učiniti grupisanje preglednijim: na taj način jasno odvajaš opseg od dodatnih logičkih uslova i izbegavaš konfuziju u interpretaciji upita. Uvek se drži sintakse `BETWEEN <donja_granica> AND <gornja_granica>` i koristi logički `AND` samo za spajanje sa drugim uslovima.

```sql
SELECT InvoiceId, Total
FROM invoices
WHERE (Total BETWEEN 5 AND 10)
  AND BillingCountry = 'USA';
```

Ovaj upit traži račune čiji je `Total` između 5 i 10, uključujući granice, i koji su za kupce iz SAD.

---

## Primer iz Chinook baze

U transkriptu se operator demonstrira nad kolonom `Total` iz tabele `invoices`. Pošto transkript ne navodi konkretne granice iz upita, ovde koristimo opseg od 5 do 10:

```sql
SELECT InvoiceId, BillingAddress, Total
FROM invoices
WHERE Total BETWEEN 5 AND 10
ORDER BY Total, InvoiceId;
```

Ovaj upit vraća račune čija je ukupna vrednost od `5` do `10`, uključujući oba iznosa. U priloženoj Chinook bazi uslov odgovara 115 redova. Zato se ovaj broj ne poklapa sa osam rezultata pomenutih u transkriptu: tamošnje granice nisu navedene, a broj redova zavisi od njih. Za pregled prvih pet, bez promene samog uslova:

```sql
SELECT InvoiceId, BillingAddress, Total
FROM invoices
WHERE Total BETWEEN 5 AND 10
ORDER BY Total, InvoiceId
LIMIT 5;
```

Očekivani rezultat:

| InvoiceId | BillingAddress         | Total |
| --------: | ---------------------- | ----: |
|         3 | Grétrystraat 63        |  5.94 |
|        10 | 3 Chatham Street       |  5.94 |
|        17 | 319 N. Frances Street  |  5.94 |
|        24 | Ullevålsveien 14       |  5.94 |
|        31 | 9, Place Louis Barthou |  5.94 |

`ORDER BY` daje predvidiv redosled prikaza. `LIMIT 5` prikazuje samo pet redova; ne menja to koji redovi ispunjavaju uslov `BETWEEN`.

Ako želiš samo da proveriš koliko računa ispunjava uslov, možeš koristiti agregat `COUNT`:

```sql
SELECT COUNT(*) AS broj_racuna
FROM invoices
WHERE Total BETWEEN 5 AND 10;
```

Rezultat u istoj bazi je `115`.

---

## Isključivanje opsega pomoću `NOT BETWEEN`

Dodavanjem `NOT` tražiš vrednosti koje nisu unutar opsega:

```sql
SELECT InvoiceId, Total
FROM invoices
WHERE Total NOT BETWEEN 5 AND 10
ORDER BY Total, InvoiceId
LIMIT 10;
```

Za običan izraz, ovo je ekvivalentno uslovu:

```sql
Total < 5 OR Total > 10
```

Pošto je `BETWEEN` uključivao granice, `NOT BETWEEN` ih isključuje iz rezultata: vrednosti `5` i `10` nisu „izvan“ opsega od 5 do 10.

Ako je donja granica veća od gornje, na primer `Total BETWEEN 10 AND 5`, nijedna obična numerička vrednost ne može istovremeno biti bar 10 i najviše 5. Nemoj zameniti granice nasumično; prvo odluči koji opseg želiš da predstaviš.

---

## Opsezi brojeva, teksta i datuma

`BETWEEN` može porediti brojeve, tekst i datume, ali poređenje mora odgovarati načinu na koji su vrednosti sačuvane.

---

### Brojevi

Brojevi su najčešći i najlakši primer:

```sql
SELECT TrackId, Name, Milliseconds
FROM tracks
WHERE Milliseconds BETWEEN 180000 AND 240000
ORDER BY Milliseconds, TrackId;
```

Ovaj uslov uključuje i numere koje traju tačno `180000` ili `240000` milisekundi. Brojeve piši bez navodnika kada želiš numeričko poređenje.

SQLite koristi dinamički sistem tipova. U običnoj tabeli kolona može sadržati vrednosti različitih klasa skladištenja, a afinitet kolone može uticati na konverzije pri poređenju.

Za pouzdane numeričke opsege čuvaj i poredi numeričke vrednosti dosledno; nemoj se oslanjati na slučajno mešanje brojeva i tekstualnih zapisa brojeva. Pogledaj i lekciju [Tipovi podataka i klase skladištenja u SQLite-u](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

### Tekst

Tekst se poredi prema pravilima kolacije, najčešće leksikografskim pravilima `BINARY`, a ne prema značenju reči:

```sql
SELECT 'pear' BETWEEN 'apple' AND 'plum' AS tekst_je_u_opsegu;
```

U podrazumevanoj `BINARY` kolaciji ovaj izraz vraća `1`. Poređenje teksta može zavisiti od velikih i malih slova, kolacije i znakova u tekstu. To nije isto što i pretraga prefiksa: za obrasce teksta koristi `LIKE` ili `GLOB`, u zavisnosti od obrasca koji želiš.

---

### Datumi i vremena

SQLite nema posebnu klasu skladištenja za datume i vremena. Često se čuvaju kao tekst u doslednom, sortirljivom ISO 8601 formatu ili kao numeričke vrednosti. Poređenje je pouzdanije kada su vrednosti istog formata i koriste doslednu vremensku zonu.

Za kolonu koja čuva samo datume u obliku `YYYY-MM-DD`, `BETWEEN` može jasno izraziti uključiv opseg:

```sql
WHERE invoice_date BETWEEN '2025-01-01' AND '2025-01-31'
```

Kod vremenskih oznaka sa satima, minutima i sekundama postoji važna zamka. Ako su vrednosti, na primer, `2025-01-31 14:30:00`, gornja granica `'2025-01-31'` označava početak tog dana kao tekstualne granice; ona ne obuhvata automatski ceo 31. januar. Takođe, granica `'23:59:59'` može propustiti vrednosti sa delićima sekunde.

Za ceo kalendarski mesec koristi poluotvoreni opseg: uključi početak prvog dana, a isključi početak sledećeg meseca:

```sql
SELECT InvoiceId, InvoiceDate
FROM invoices
WHERE InvoiceDate >= '2009-01-01 00:00:00'
  AND InvoiceDate <  '2009-02-01 00:00:00'
ORDER BY InvoiceDate, InvoiceId;
```

Ovaj obrazac obuhvata sve vrednosti iz januara, uključujući bilo koje vreme tokom poslednjeg dana, bez potrebe da pogađaš poslednju moguću sekundu ili preciznost baze.

---

## `NULL` i `BETWEEN`

Ako je izraz ili neka granica `NULL`, poređenje uglavnom daje `NULL` — u logici SQL-a to je nepoznat rezultat (`UNKNOWN`), a ne `TRUE` ili `FALSE`:

```sql
SELECT
    NULL BETWEEN 1 AND 10 AS u_opsegu,
    NULL NOT BETWEEN 1 AND 10 AS van_opsega;
```

Oba rezultata su `NULL`. `WHERE` zadržava samo redove čiji uslov je `TRUE`, pa se red sa `NULL` vrednošću neće pojaviti ni uz `BETWEEN` ni uz `NOT BETWEEN`. Ako želiš posebno da pronađeš nedostajuće vrednosti, koristi `IS NULL`:

```sql
SELECT InvoiceId, Total
FROM invoices
WHERE Total IS NULL;
```

U Chinook tabeli `invoices` kolona `Total` je obavezna, ali u drugim tabelama ili projektima vrednost koja se poredi može biti `NULL`.

Kada je **granica** `NULL`, postoji važan izuzetak. Za obične izraze razmišljaj o `x BETWEEN donja AND gornja` kao o `(x >= donja) AND (x <= gornja)`:

```sql
SELECT
    1 BETWEEN NULL AND 0 AS netacno,
    1 BETWEEN NULL AND 2 AS nepoznato,
    1 NOT BETWEEN NULL AND 0 AS tacno;
```

Rezultat je `0, NULL, 1`: `UNKNOWN AND FALSE` je `FALSE`, dok je `UNKNOWN AND TRUE` i dalje `UNKNOWN`. Zato `NOT BETWEEN` sa nepoznatom granicom ponekad može biti `TRUE` za poznatu vrednost. To se razlikuje od prethodnog primera u kojem je sama vrednost `NULL`.

---

## Redosled klauzula

Kada `BETWEEN` kombinuješ sa sortiranjem i ograničavanjem rezultata, klauzule pišeš u ovom redosledu:

```sql
SELECT kolone
FROM tabela
WHERE izraz BETWEEN donja_granica AND gornja_granica
ORDER BY kolona
LIMIT broj_redova;
```

`WHERE` filtrira redove, `ORDER BY` određuje redosled, a `LIMIT` ograničava koliko redova se vraća.

---

## Veza sa SQLAlchemy 2.0 i FastAPI-jem

U SQLAlchemy 2.0 `ColumnElement.between()` gradi isti uključivi opseg:

```python
from decimal import Decimal

from sqlalchemy import select

minimum = Decimal("5.00")
maximum = Decimal("10.00")

statement = (
    select(Invoice.invoice_id, Invoice.total)
    .where(Invoice.total.between(minimum, maximum))
    .order_by(Invoice.total, Invoice.invoice_id)
)
```

Primer pretpostavlja da ORM model `Invoice` ima atribute `invoice_id` i `total`. `between()` uključuje obe granice, kao i SQL `BETWEEN`. SQLAlchemy izrazi prosleđuju vrednosti kao parametre umesto da ih lepe u SQL tekst. U FastAPI endpointu proveri da su granice ispravnog formata i da je donja granica manja ili jednaka gornjoj.

Za opseg datuma i vremena koji treba da uključi ceo dan ili mesec koristi isti poluotvoreni obrazac: `>= početak` i `< početak_narednog_perioda`. U SQLAlchemy-ju se to može zapisati kao dva `.where()` uslova.

---

## Indeksi i opsežno filtriranje

Ako često filtriraš veliku tabelu prema istoj koloni, indeks na toj koloni ponekad može pomoći i upitima sa `BETWEEN`. To ne znači da svaki `BETWEEN` automatski koristi indeks ili da je indeks uvek koristan. Indeksiranje zavisi od šeme, podataka i plana upita; kada budeš učio indekse, proveravaj ga pomoću `EXPLAIN QUERY PLAN` i stvarnih podataka.

---

## Česte greške

- **Pretpostaviš da su granice isključene:** `BETWEEN` uključuje i donju i gornju granicu.
- **Koristiš pogrešan `AND`:** `AND` između granica pripada sintaksi `BETWEEN`; dodatni uslovi idu posle cele provere opsega.

- **Očekuješ da `NOT BETWEEN` pronađe `NULL`:** `NULL` ne postaje obična vrednost van opsega; koristi `IS NULL`.
- **Navedeš granice obrnutim redosledom:** numerički opseg od 10 do 5 ne predstavlja opseg od 5 do 10.
- **Porediš brojeve kao tekst:** mešanje klasa skladištenja može dati neočekivano poređenje; koristi dosledne tipove vrednosti.

- **Koristiš `BETWEEN` sa tekstom kao da je pretraga prefiksa:** tekst se poredi prema kolaciji; za obrasce koristi `LIKE` ili `GLOB`.

- **Koristiš datum bez vremena kao krajnju granicu za timestamp:** `'2025-01-31'` ne obuhvata automatski ostatak tog dana; koristi `>= početak AND < početak_sledećeg_perioda`.

- **Očekuješ da `LIMIT` menja kriterijum opsega:** `LIMIT` samo skraćuje prikazani rezultat.

---

## Provera razumevanja

1. Šta proverava operator `BETWEEN`?

- Proverava da li je vrednost unutar datog opsega, uključujući donju i gornju granicu.
- Vrednosti van opsega neće proći, uključujući one koje su manje od donje granice ili veće od gornje granice.

2. Da li su donja i gornja granica uključene?

- Da, `BETWEEN` uključuje i donju i gornju granicu opsega.
- Ako želiš da isključiš granice, moraš koristiti eksplicitne uslove sa `<` i `>`.

3. Koji uslov je ekvivalentan izrazu `Total BETWEEN 5 AND 10`?

- `Total >= 5 AND Total <= 10`, zato što `BETWEEN 5 AND 10` uključuje obe granice (donju i gornju).

4. Šta vraća `NOT BETWEEN` za vrednosti na samim granicama?

- `NOT BETWEEN 5 AND 10` vraća `FALSE` za vrednosti 5 i 10, jer su obe uključene u opseg.

5. Zašto `NULL NOT BETWEEN 1 AND 10` nije isto što i `TRUE`?

- U SQL-u, `NULL` predstavlja nepoznatu vrednost. Bilo koji upit koji uključuje `NULL` u poređenju sa opsegom (`BETWEEN` ili `NOT BETWEEN`) vraća `NULL`, što se tretira kao `FALSE` u kontekstu WHERE klauzule. Dakle, `NULL NOT BETWEEN 1 AND 10` ne vraća `TRUE`, već `NULL`.

6. Zašto je opseg `BETWEEN 10 AND 5` problematičan za uobičajene numeričke vrednosti?

- Za numeričke vrednosti, donja granica treba biti manja ili jednaka gornjoj. `BETWEEN 10 AND 5` nikada neće vratiti `TRUE` za standardne brojeve, jer nijedna vrednost ne može biti istovremeno veća ili jednaka 10 i manja ili jednaka 5.

7. Zašto opseg tekstualnih vrednosti zavisi od kolacije?

- Tekstualne vrednosti se porede prema kolaciji baze podataka, koja definiše redosled i pravila poređenja karaktera. Različite kolacije mogu dati različite rezultate za isti opseg tekstualnih vrednosti.

8. Zašto `InvoiceDate BETWEEN '2025-01-01' AND '2025-01-31'` može propustiti timestampove tokom 31. januara?

- Ako `InvoiceDate` uključuje vreme (timestamp), upit sa krajnjom granicom `'2025-01-31'` obuhvata samo `'2025-01-31 00:00:00'`. Timestampovi kasnije tokom dana 31. januara neće biti uključeni. Zato je bolje koristiti `>= '2025-01-01' AND < '2025-02-01'`.

9. Kada je korisno koristiti `>= početak AND < početak_narednog_perioda` umesto `BETWEEN`?

- Kada radiš sa timestampovima ili vremenskim periodima gde krajnja granica treba da bude ekskluzivna, ovaj pristup osigurava da svi podaci unutar željenog perioda budu uključeni, bez rizika da propustiš vrednosti kasnije tokom krajnjeg dana.

10. Da li `LIMIT` menja koje vrednosti ispunjavaju `BETWEEN` uslov?

- Ne, `LIMIT` samo ograničava broj prikazanih redova. Kriterijum opsega ostaje isti, i sve vrednosti koje zadovoljavaju `BETWEEN` uslov su i dalje validne, ali možda neće biti sve prikazane zbog ograničenja broja redova.

---

## Vežbe

> U ovim vežbama koristićeš `BETWEEN` operator da filtriraš podatke po opsegu vrednosti. Obrati pažnju na uključive granice i specifičnosti za numeričke, tekstualne i vremenske podatke.
>
> Napomena: `BETWEEN` uključuje granice, dok `NOT BETWEEN` isključuje vrednosti unutar opsega. Kada radiš sa datumima i timestampovima, obrati pažnju na to da krajnja granica može biti ekskluzivna ako uključuje vreme. Za timestampove je često sigurnije koristiti `>= početak AND < početak_narednog_perioda` kako bi se obuhvatile sve vrednosti unutar željenog perioda.

---

### Vežba 1 — Filtriraj račune po iznosu

U ovoj vežbi ćeš koristiti `BETWEEN` operator da filtriraš račune po ukupnom iznosu. Obrati pažnju na uključive granice i proveri kako `LIMIT` utiče na prikaz rezultata.

1. U tabeli `invoices` prikaži `InvoiceId`, `BillingAddress` i `Total` za račune čiji je `Total` između 5 i 10.
2. Uključi `ORDER BY Total, InvoiceId`.
3. Koliko redova odgovara uslovu? Proveri broj pomoću `COUNT(*)`.
4. Dodaj `LIMIT 5` i uporedi prikazan broj redova sa ukupnim brojem koji odgovara uslovu.

---

### Vežba 2 — Proveri uključive granice

Pokreni upit koji poredi vrednosti `5` i `10` sa opsegom `BETWEEN 5 AND 10`. Objasni zašto obe vrednosti prolaze, a vrednosti `4.99` i `10.01` ne prolaze.

---

### Vežba 3 — Izdvoji vrednosti izvan opsega

Prikaži `InvoiceId` i `Total` za račune čiji iznos nije između 5 i 10. U prvih deset rezultata proveri da li svaki iznos zadovoljava `Total < 5 OR Total > 10`.

---

### Vežba 4 — Kombinuj opseg sa dodatnim uslovom

Prikaži račune sa `Total` između 5 i 10 koji imaju `BillingCountry = 'USA'`. Uveri se da su granice deo jednog `BETWEEN` uslova, a država dodatni uslov.

---

### Vežba 5 — Opseg trajanja numera

Iz tabele `tracks` prikaži `TrackId`, `Name` i `Milliseconds` za numere koje traju između 180.000 i 240.000 milisekundi. Uključi granice, sortiraj po trajanju i zatim po `TrackId`.

---

### Vežba 6 — Opseg datuma sa vremenom

Napiši upit za sve račune iz januara 2009. Ako koristiš kolonu sa datumom i vremenom, izaberi oblik koji obuhvata ceo januar, uključujući poslednji dan, bez oslanjanja na pretpostavku da je poslednja moguća sekunda `23:59:59`.

---

### SQLAlchemy vežbe

Uporedi [SQL skriptu](../playground/sql/04_some_sqlite_operators/01_sqlite_BETWEEN_operator.sql) sa [Python primerom](../sqlalchemy_chinook/playground/04_some_sqlite_operators/01_between.py). Oba koriste read-only Chinook kopiju.

1. Promeni granice `Decimal` opsega i proveri da su uključene. Uporedi prvih pet redova sa istim SQL upitom.
2. Dodaj filter za `Invoice.billing_country == "USA"`; zatim objasni razliku između `NULL` vrednosti i `NULL` granice u ispisanim izrazima.

---
