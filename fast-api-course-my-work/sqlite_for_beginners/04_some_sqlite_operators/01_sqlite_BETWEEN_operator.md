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
    (random()), -- (<|predstavlja prvi red sa generisanom slučajnom vrednošću|>)
    (random()), -- (<|predstavlja drugi red sa generisanom slučajnom vrednošću|>)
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
    5 BETWEEN 5 AND 10 AS donja_granica_uključena,
    10 BETWEEN 5 AND 10 AS gornja_granica_uključena;
```

Oba izraza vraćaju `1` u SQLite-u, što predstavlja tačno (`TRUE`).

Reč `AND` između granica **deo je sintakse operatora** `BETWEEN`, što znači da **ne predstavlja logički operator u ovom kontekstu i gleda se kao jedna celina** u sklopu izraza `BETWEEN <donja_granica> AND <gornja_granica>`.

Ne mešaj `AND` iz `BETWEEN` sa logičkim `AND`. Svaki dodatni uslov koji želiš da primeniš na rezultate `BETWEEN` stavi nakon cele provere `BETWEEN <donja_granica> AND <gornja_granica>`. U suprotnom može doći do **pogrešnog tumačenja upita i neočekivanih rezultata.**

Ne pokušavaj da menjaš redosled granica ili da koristiš logički `AND` unutar same provere opsega. Dodatne uslove navedi posle cele provere opsega.

```sql
-- Pogrešan način korišćenja BETWEEN sa logičkim AND unutar same provere opsega
SELECT InvoiceId, Total
FROM invoices
WHERE Total BETWEEN 5 AND 10 AND BillingCountry = 'USA'; -- Ovo je pogrešan način korišćenja BETWEEN sa dodatnim logičkim uslovom unutar iste provere opsega. AND ne pripada samom BETWEEN izrazu, već spaja dodatni uslov, što može biti zbunjujuće.

╭───────────┬───────╮
│ InvoiceId │ Total │
╞═══════════╪═══════╡
│        17 │  5.94 │
│        38 │  5.94 │
│        39 │  8.91 │
│        59 │  5.94 │
│        60 │  8.91 │
│        81 │  8.91 │
│       115 │  5.94 │
│       136 │  5.94 │
│       137 │  8.91 │
│       157 │  5.94 │
│       158 │  8.91 │
│       179 │  8.91 │
│       200 │  8.91 │
│       213 │  5.94 │
│       234 │  5.94 │
│       255 │  5.94 │
│       256 │  8.91 │
│       277 │  8.91 │
│       310 │  7.96 │
│       332 │  5.94 │
│       353 │  5.94 │
│       354 │  8.91 │
│       374 │  5.94 │
│       375 │  8.91 │
│       396 │  8.91 │
╰───────────┴───────╯

-- U ovom primeru, komentar naglašava da je upit tehnički ispravan, ali može biti zbunjujući zbog načina na koji je dodatni logički uslov spojen sa BETWEEN izrazom. Zato je preporučljivo koristiti zagrade za jasnije grupisanje uslova.
```

Velike ili male zagrade mogu učiniti grupisanje preglednijim: na taj način jasno odvajaš opseg od dodatnih logičkih uslova i izbegavaš konfuziju u interpretaciji upita. Uvek se drži sintakse `BETWEEN <donja_granica> AND <gornja_granica>` i koristi logički `AND` samo za spajanje sa drugim uslovima.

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

Kod tekstualnih granica, `BETWEEN` poredi tekstualne vrednosti prema izabranoj **kolaciji**. Kolacija određuje kako baza odlučuje da li je jedan tekst manji, jednak ili veći od drugog. `BETWEEN` uključuje obe granice i, uobičajeno, možeš ga čitati kao dva poređenja: `vrednost >= donja_granica AND vrednost <= gornja_granica`.

SQLite ima tri ugrađene kolacije:

| Kolacija | Kako poredi tekst                                                                                                                                                          |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `BINARY` | Poredi bajtove tekstualnih vrednosti redom, od početka do prve razlike; ovo je podrazumevana kolacija ako druga nije izabrana.                                             |
| `NOCASE` | Poredi kao `BINARY`, ali pre poređenja zanemaruje razliku između velikih i malih **ASCII** slova (`A`–`Z`). Nije puna Unicode kolacija niti sortiranje po srpskom rečniku. |
| `RTRIM`  | Poredi kao `BINARY`, ali zanemaruje završne obične razmake.                                                                                                                |

`BINARY` **nije** kolacija po pravilima rečnika ili jezika: poredi bajtove teksta u encoding-u baze (`memcmp()`), a ne njegove prikazane znakove po srpskom abecednom redu. Zato je ranija formulacija da poređenje nije zasnovano na bajtovima ili kodnim vrednostima bila neprecizna. Funkcija `hex()` može da prikaže bajtove radi lakšeg učenja, ali `BINARY` ne poredi tekstualni prikaz heksadecimalnih cifara koji `hex()` vrati.

Ako u poređenju nema eksplicitnog `COLLATE` niti kolacije definisane na koloni, koristi se `BINARY`. `COLLATE` izabere pravilo poređenja za izraz; ne menja niti prepravlja vrednost koja je sačuvana.

Na primer:

```sql
SELECT 'pear' BETWEEN 'apple' AND 'plum' AS tekst_je_u_opsegu;
```

Uz `BINARY`, rezultat je `1`: `pear` dolazi posle `apple` i pre `plum` u leksikografskom redosledu bajtova. Ovo nije pretraga prefiksa; za pretragu tekstualnih obrazaca koristi `LIKE` ili `GLOB`, u zavisnosti od obrasca.

#### Unicode kodne tačke i `BINARY`

Važno je razlikovati tri pojma:

- **Unicode kodna tačka** je broj koji identifikuje znak. SQLite funkcija `unicode(tekst)` vraća kodnu tačku **prvog znaka**.
- **Encoding** je način na koji se znakovi predstavljaju bajtovima u bazi. `hex(tekst)` može da prikaže te bajtove kao heksadecimalne cifre.
- **`BINARY`** upoređuje encoded bajtove, a ne brojeve koje vraća `unicode()`.

Proveri encoding radne baze:

```sql
PRAGMA encoding;
```

U radnoj `chinook_practice.db` bazi u ovom okruženju rezultat je `UTF-8`. Kod ispravnog UTF-8 teksta, leksikografski redosled bajtova prati redosled Unicode kodnih tačaka. Zato u uobičajenoj UTF-8 bazi ne možeš dobiti različit redosled samo poređenjem `BINARY` bajtova i numeričkih Unicode kodnih tačaka. Sledeći primer prikazuje da se redosledi poklapaju za ASCII slovo i za `é`:

```sql
SELECT
    'B' COLLATE BINARY < 'a' AS ascii_binary_result,
    unicode('B') AS codepoint_B,
    unicode('a') AS codepoint_a,
    unicode('B') < unicode('a') AS ascii_codepoint_result,
    hex('B') AS utf8_B,
    hex('a') AS utf8_a;

SELECT
    'z' COLLATE BINARY < 'é' AS unicode_binary_result,
    unicode('z') AS codepoint_z,
    unicode('é') AS codepoint_e_acute,
    unicode('z') < unicode('é') AS unicode_codepoint_result,
    hex('z') AS utf8_z,
    hex('é') AS utf8_e_acute;
```

U prvom upitu oba poređenja daju `1`: `B` ima kodnu tačku `66` i UTF-8 bajt `42`, dok `a` ima kodnu tačku `97` i bajt `61`. U drugom upitu oba poređenja takođe daju `1`: `z` je `122` (`7A`), a `é` je `233` (`C3A9`). Heksadecimalni zapisi su prikaz bajtova, ne dodatno pravilo za sortiranje.

Ako želiš da **zaista vidiš različit rezultat između poređenja UTF-16LE bajtova i numeričkih Unicode kodnih tačaka**, otvori novi SQLite CLI nad praznom memorijskom bazom. Encoding se postavlja pre nego što baza dobije šemu; nemoj pokušavati da menjaš encoding postojeće Chinook baze.

U novom terminalu pokreni:

```text
sqlite3 :memory:
```

Zatim, u tom novom CLI promptu, pokreni:

```sql
PRAGMA encoding = 'UTF-16le';
PRAGMA encoding;

SELECT
    'Ā' COLLATE BINARY < 'ÿ' AS binary_less,
    unicode('Ā') AS codepoint_A_macron,
    unicode('ÿ') AS codepoint_y_diaeresis,
    unicode('Ā') < unicode('ÿ') AS codepoint_less,
    hex('Ā') AS utf16le_A_macron,
    hex('ÿ') AS utf16le_y_diaeresis;
```

**Očekivano:**

- `PRAGMA encoding` prikazuje `UTF-16le`
- `binary_less` je `1`, a `codepoint_less` je `0`
- `Ā` ima veću kodnu tačku (`256`) od `ÿ` (`255`), ali se u `UTF-16LE` bajtovima prikazuje kao `00 01`, dok je za `ÿ` prikaz u `UTF-16LE` bajtovima `FF 00`.

- `BINARY` upoređuje prvi bajt (`00` naspram `FF`), pa je prvi tekst manji po bajtovima.

**NAPOMENA:** Ovo je nameran demonstracioni primer za `UTF-16LE`. Tvoja uobičajena `Chinook` baza ima `UTF-8` encoding i u njoj se ovaj konkretan redosled **poklapa** sa poređenjem kodnih tačaka. Ako želiš da vidiš **da li je** tvoja baza `UTF-16LE` ili `UTF-8`, pokreni `PRAGMA encoding;` u SQLite CLI i proveri rezultat.

```sql
PRAGMA encoding;

╭──────────╮
│ encoding │
╞══════════╡
│ UTF-8    │
╰──────────╯

-- Rezultat pokazuje da je trenutna baza u UTF-8 encodingu i da možeš očekivati da se poređenja `BINARY` i kolacije ponašaju u skladu sa UTF-8 pravilima tj. redosledom kodnih tačaka za Unicode karaktere a ne po bajtovima kao u UTF-16LE.
```

---

#### Primeri u kojima druga kolacija menja rezultat

U praktičnim upitima ćeš češće porediti `BINARY` sa `NOCASE` nego sa numeričkim kodnim tačkama. `B` je manje od `a` po `BINARY` redosledu, ali `NOCASE` ga tretira kao `b`, pa prolazi kroz opseg `a`–`z`:

```sql
SELECT
    'B' COLLATE BINARY BETWEEN 'a' AND 'z' AS binary_between,
    'B' COLLATE NOCASE BETWEEN 'a' AND 'z' AS nocase_between;
```

Rezultat je `0` za `binary_between`, a `1` za `nocase_between`.

`NOCASE` u SQLite-u menja samo ASCII velika i mala slova. Ne radi potpunu Unicode normalizaciju niti case-folding srpskih slova:

```sql
SELECT
    'A' = 'a' COLLATE NOCASE AS ascii_letters_equal,
    'Č' = 'č' COLLATE NOCASE AS serbian_letters_equal;
```

Rezultati su `1` i `0`. Ako ti je potrebno sortiranje po pravilima jezika ili potpuno Unicode poređenje, ugrađena `NOCASE` nije dovoljna; potrebna je odgovarajuća ICU ili aplikaciono registrovana kolacija.

Kolacija se primenjuje na izraz na koji je postavljena. Ovo je važno za `BETWEEN`, jer SQLite ga tretira kao dva poređenja. U sledećem primeru `COLLATE NOCASE` uz gornju granicu primenjuje se samo na to jedno poređenje:

```sql
SELECT
    'B' BETWEEN 'a' AND 'z' COLLATE NOCASE AS collate_only_on_upper_bound,
    'B' COLLATE NOCASE BETWEEN 'a' AND 'z' AS collate_on_test_value;
```

Prvi rezultat je `0`: provera `'B' >= 'a'` i dalje koristi `BINARY`. Drugi rezultat je `1`, jer je kolacija postavljena na vrednost koja se proverava i koristi se za obe strane `BETWEEN` izraza.

`RTRIM` prikazuje drugu vrstu razlike: završni razmak se zanemaruje za poređenje, ali tekst nije izmenjen:

```sql
SELECT
    'pear' = 'pear ' COLLATE BINARY AS binary_equal,
    'pear' = 'pear ' COLLATE RTRIM AS rtrim_equal;
```

Rezultati su `0` i `1`. Ugrađena kolacija `RTRIM` zanemaruje završne obične razmake na kraju teksta, ali ne zanemaruje tab, novi red ili neprelomljivi razmak. To je kolacija, ne funkcija koja menja tekst.

Važno je razlikovati kolacije od funkcija:

- SQLite ima ugrađenu kolaciju `RTRIM`, ali nema ugrađene kolacije `LTRIM` ili `TRIM`. Zato `COLLATE LTRIM` i `COLLATE TRIM` daju grešku `no such collation sequence`, osim ako aplikacija nije registrovala prilagođenu kolaciju tih imena.

- `SQLite` ima **ugrađene skalarne funkcije** `ltrim(X[,Y])`, `rtrim(X[,Y])` i `trim(X[,Y])`. One vraćaju novi tekst iz kog su uklonjeni određeni znakovi; ne menjaju vrednost sačuvanu u tabeli.

Pregledaj kolacije koje su registrovane u trenutnoj SQLite vezi:

```sql
PRAGMA collation_list;
```

`BINARY`, `NOCASE` i `RTRIM` su ugrađene kolacije. CLI ili aplikacija mogu registrovati i dodatne, prilagođene kolacije; `LTRIM` i `TRIM` nisu ugrađene.

Za proveru `RTRIM` kolacije koristi `char()` za znakove koji se teško vide u izlazu:

```sql
SELECT
    'pear' = ('pear' || char(9)) COLLATE RTRIM AS rtrim_with_tab,
    'pear' = ('pear' || char(160)) COLLATE RTRIM AS rtrim_with_nonbreaking_space,
    'pear' = ('pear' || char(10)) COLLATE RTRIM AS rtrim_with_newline;
```

Sva tri rezultata su `0`: `RTRIM` ignoriše završni običan razmak (`U+0020`), ali ne i tab (`char(9)`), neprelomljivi razmak (`char(160)`) ili novi red (`char(10)`).

Funkcija `trim(X)` bez drugog argumenta uklanja obične razmake sa oba kraja. `ltrim(X)` uklanja ih sa početka, a `rtrim(X)` sa kraja. Ako navedeš drugi argument `Y`, funkcija uklanja sa odgovarajućeg kraja svaki znak koji se nalazi u `Y`.

```sql
SELECT
    ltrim(' pear') = 'pear' AS ltrim_default_space,
    ltrim(char(9) || 'pear') = 'pear' AS ltrim_default_tab,
    ltrim(char(9) || 'pear', char(9)) = 'pear' AS ltrim_explicit_tab,
    trim(' pear ') = 'pear' AS trim_default_spaces,
    trim(char(10) || 'pear' || char(10)) = 'pear' AS trim_default_newline,
    trim(char(10) || 'pear' || char(10), char(10)) = 'pear' AS trim_explicit_newline,
    trim(char(160) || 'pear' || char(160), char(160)) = 'pear' AS trim_explicit_nbsp;
```

Rezultati su `1`, `0`, `1`, `1`, `0`, `1`, `1`. Podrazumevani pozivi `ltrim()` i `trim()` ne uklanjaju tabove ili nove redove; drugi argument omogućava da izričito navedeš koje znakove treba ukloniti. U ovom primeru `char(160)` predstavlja neprelomljivi razmak (`U+00A0`).

Obrnuta kosa crta ne uvodi tab ili novi red u SQLite SQL tekstualnom literalu: `'\t'` su dva znaka, kosa crta i slovo `t`. Upotrebi `char(9)` za tab i `char(10)` za novi red:

```sql
SELECT
    hex('\t') AS backslash_t_literal,
    hex(char(9)) AS actual_tab,
    hex('\n') AS backslash_n_literal,
    hex(char(10)) AS actual_newline;
```

Rezultat je `5C74`, `09`, `5C6E` i `0A`. Zato su `char()` izrazi jasniji i pouzdaniji u ovakvim primerima nego nevidljivi znakovi ili `\t` i `\n`.

Za poređenje bez menjanja podataka možeš primeniti funkcije na obe strane:

```sql
SELECT
    trim(' pear ') = trim('pear') AS equal_after_trim,
    ltrim(char(9) || 'pear', char(9)) = ltrim('pear') AS equal_after_ltrim;
```

Funkcije uklanjaju znakove u svojim rezultatima, a kolacija bira pravilo poređenja. Za detalje pogledaj SQLite dokumentaciju za [skalarne funkcije](https://www.sqlite.org/lang_corefunc.html#trim) i [kolacije](https://www.sqlite.org/datatype3.html#collating_sequences).

Isti osnovni koncept `COLLATE` koristiš pri **sortiranju** i uz `DISTINCT`; pogledaj i lekcije o [`ORDER BY`](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md) i [`DISTINCT`](../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md).

Zvanični opis je u SQLite dokumentaciji za [kolacije](https://www.sqlite.org/datatype3.html#collating_sequences) i [poređenja](https://www.sqlite.org/datatype3.html#comparison_expressions).

---

### Datumi i vremena

SQLite nema posebnu klasu skladištenja za datume i vremena. Često se čuvaju kao tekst u doslednom, sortirljivom ISO 8601 formatu ili kao numeričke vrednosti. Poređenje je pouzdanije kada su vrednosti istog formata i koriste doslednu vremensku zonu.

Za kolonu koja čuva samo datume u obliku `YYYY-MM-DD`, `BETWEEN` može jasno izraziti uključiv opseg:

```sql
WHERE invoice_date BETWEEN '2025-01-01' AND '2025-01-31'
```

Kod vremenskih oznaka sa satima, minutima i sekundama (format `YYYY-MM-DD HH:MM:SS`) **postoji važna zamka.**

Ako su vrednosti, na primer, `2025-01-31 14:30:00`, gornja granica `'2025-01-31'` označava početak tog dana kao tekstualne granice; ona ne obuhvata automatski ceo 31. januar. Takođe, granica `'23:59:59'` može propustiti vrednosti sa delićima sekunde. Primer problema je kada pokušaš da koristiš `BETWEEN '2025-01-01' AND '2025-01-31'` za vremenske oznake sa satima, minutima i sekundama — poslednji dan neće biti u opsegu.

Sledeći primer koristi isključivo tekstualne vrednosti u istom ISO formatu. Pokreni ga u SQLite CLI-ju i uporedi tri načina postavljanja granica:

```sql
WITH sample_timestamps(timestamp_value) AS (
    VALUES
        ('2025-01-01 00:00:00'),
        ('2025-01-31'),
        ('2025-01-31 00:00:00'),
        ('2025-01-31 14:30:00'),
        ('2025-01-31 23:59:59'),
        ('2025-01-31 23:59:59.500'),
        ('2025-02-01 00:00:00')
)
SELECT
    timestamp_value,
    timestamp_value BETWEEN '2025-01-01' AND '2025-01-31'
        AS date_only_bound,
    timestamp_value BETWEEN '2025-01-01 00:00:00' AND '2025-01-31 23:59:59'
        AS second_precision_bound,
    timestamp_value >= '2025-01-01'
        AND timestamp_value < '2025-02-01'
        AS half_open_range
FROM sample_timestamps
ORDER BY timestamp_value;
```

U SQLite CLI-ju `1` znači `TRUE`, a `0` znači `FALSE`:

| `timestamp_value`         | `date_only_bound` | `second_precision_bound` | `half_open_range` |
| ------------------------- | ----------------: | -----------------------: | ----------------: |
| `2025-01-01 00:00:00`     |                 1 |                        1 |                 1 |
| `2025-01-31`              |                 1 |                        1 |                 1 |
| `2025-01-31 00:00:00`     |                 0 |                        1 |                 1 |
| `2025-01-31 14:30:00`     |                 0 |                        1 |                 1 |
| `2025-01-31 23:59:59`     |                 0 |                        1 |                 1 |
| `2025-01-31 23:59:59.500` |                 0 |                        0 |                 1 |
| `2025-02-01 00:00:00`     |                 0 |                        0 |                 0 |

Prvi opseg uključuje datum `2025-01-31` zapisan bez vremena, ali isključuje timestampove tog dana: tekst `'2025-01-31 00:00:00'` dolazi posle kraćeg teksta `'2025-01-31'`. Drugi opseg uključuje vreme do tačne sekunde `23:59:59`, ali isključuje `23:59:59.500`, jer ta vrednost dolazi posle gornje granice. Ova razlika je zabuna oko **preciznosti gornje granice**, a ne greška u operatoru `BETWEEN`.

Poluotvoreni opseg uključuje početak perioda, ali ne i početak sledećeg: `>= '2025-01-01' AND < '2025-02-01'`. Tako obuhvata sve vrednosti tokom januara, uključujući delove sekunde, a isključuje ponoć 1. februara. Radi pouzdano kada su timestampovi sačuvani u istom, sortirljivom formatu i koriste doslednu vremensku zonu.

Za ceo kalendarski mesec koristi poluotvoreni opseg: uključi početak prvog dana, a isključi početak sledećeg meseca:

```sql
SELECT InvoiceId, InvoiceDate
FROM invoices
WHERE InvoiceDate >= '2009-01-01 00:00:00'
  AND InvoiceDate <  '2009-02-01 00:00:00'
ORDER BY InvoiceDate, InvoiceId;

╭───────────┬─────────────────────╮
│ InvoiceId │     InvoiceDate     │
╞═══════════╪═════════════════════╡
│         1 │ 2009-01-01 00:00:00 │
│         2 │ 2009-01-02 00:00:00 │
│         3 │ 2009-01-03 00:00:00 │
│         4 │ 2009-01-06 00:00:00 │
│         5 │ 2009-01-11 00:00:00 │
│         6 │ 2009-01-19 00:00:00 │
╰───────────┴─────────────────────╯
```

Ovaj obrazac obuhvata **sve vrednosti iz januara**, uključujući bilo koje vreme tokom poslednjeg dana, bez potrebe da pogađaš poslednju moguću sekundu ili preciznost baze.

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

Kada `BETWEEN` **kombinuješ sa sortiranjem i ograničavanjem rezultata**, klauzule pišeš u ovom redosledu:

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

Ako **često filtriraš veliku tabelu prema istoj koloni, `indeks` na toj koloni ponekad može pomoći pri ubrzavanju upita sa `BETWEEN`.** Ovo ne znači da svaki `BETWEEN` automatski koristi `indeks` ili da je **indeks uvek koristan.**

Indeksiranje zavisi od šeme (npr. **strukture tabele i tipova kolona**), podataka (npr. **raspodele vrednosti u koloni**) i plana upita (npr. **kako SQLite odlučuje da koristi indeks**).

Kada budeš **učio indekse**, proveravaj ga pomoću `EXPLAIN QUERY PLAN` i stvarnih podataka. Lekcije o indeksiranju u **SQLite dokumentaciji** ([u SQLite dokumentaciji](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md)) mogu biti od pomoći.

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

**1. Šta proverava operator `BETWEEN`?**

- Proverava da li je vrednost u zatvorenom opsegu — obe granice su uključene. Za vrednosti koje mogu da se porede, rezultat je `TRUE` unutar opsega i `FALSE` van njega.
- Ako poređenje uključuje `NULL`, rezultat može biti `NULL` (nepoznato), a ne `TRUE` ili `FALSE`; zato takav uslov ne prolazi `WHERE`.

**2. Da li su donja i gornja granica uključene?**

- Da, `BETWEEN` uključuje i donju i gornju granicu opsega.
- Za opseg koji isključuje obe granice koristi stroga poređenja, na primer `vrednost > donja_granica AND vrednost < gornja_granica`. Ako isključuješ samo jednu granicu, za nju koristi `<` ili `>`, a za uključenu granicu `<=` ili `>=`.

**3. Koji uslov je ekvivalentan izrazu `Total BETWEEN 5 AND 10`?**

- `Total >= 5 AND Total <= 10`. Obe granice su uključene. U SQLite-u `BETWEEN` evaluira izraz sa leve strane jednom; ako ga zameniš sa dva poređenja, taj izraz se može evaluirati dvaput. To je bitno ako umesto kolone koristiš nedeterministički izraz, kao `random()`.

**4. Šta vraća `NOT BETWEEN` za vrednosti na samim granicama?**

- Vraća `FALSE`: `5` i `10` pripadaju uključenom opsegu `BETWEEN 5 AND 10`, pa je njegov `NOT` netačan. Za `NULL` operand rezultat je `NULL`, a ne `TRUE`.

**5. Zašto `NULL NOT BETWEEN 1 AND 10` nije isto što i `TRUE`?**

- `NULL` predstavlja nepoznatu vrednost, pa SQLite ne može da utvrdi da li je ona izvan opsega. Zato `NULL NOT BETWEEN 1 AND 10` vraća `NULL`. U `WHERE` uslov prolazi samo kada je rezultat `TRUE`; `NULL` red ne prolazi, ali sam rezultat se ne pretvara u `FALSE`.

**6. Zašto je opseg `BETWEEN 10 AND 5` problematičan za uobičajene numeričke vrednosti?**

- SQLite ne menja redosled granica automatski. Za numeričku vrednost, `v BETWEEN 10 AND 5` znači `v >= 10 AND v <= 5`, što ne može biti `TRUE` ni za jedan običan broj. Ako želiš opseg od 5 do 10, napiši `BETWEEN 5 AND 10`.

**7. Zašto opseg tekstualnih vrednosti zavisi od kolacije?**

- Kolacija određuje pravilo tekstualnog poređenja. Ako ni kolona ni izraz ne navode drugu kolaciju, SQLite koristi `BINARY`, koja poredi bajtove teksta u encoding-u baze. `NOCASE` zanemaruje razliku velikih i malih ASCII slova, dok `RTRIM` zanemaruje završne obične razmake. Zato ista tekstualna vrednost može proći opseg uz jednu kolaciju, a ne proći uz drugu. U UTF-8 bazi redosled `BINARY` za ispravan tekst prati redosled Unicode kodnih tačaka; kod drugog encoding-a redosledi se mogu razlikovati, kao u UTF-16LE primeru u odeljku „Tekst“.

**8. Zašto `InvoiceDate BETWEEN '2025-01-01' AND '2025-01-31'` može propustiti timestampove tokom 31. januara?**

- Ako je `InvoiceDate` sačuvan kao tekstualni timestamp u formatu poput `YYYY-MM-DD HH:MM:SS`, tekstualna granica `'2025-01-31'` je kraća i dolazi pre timestampova koji imaju nastavak sa vremenom. Zato neće proći ni `'2025-01-31 00:00:00'` ni kasnija vremena tog dana; tačno tekstualna vrednost `'2025-01-31'` bi prošla. Za sve tekstualne timestampove u januaru koristi `InvoiceDate >= '2025-01-01' AND InvoiceDate < '2025-02-01'`, uz dosledan, sortirljiv format i vremensku zonu.

**9. Kada je korisno koristiti `>= početak AND < početak_narednog perioda` umesto `BETWEEN`?**

- Kada filtriraš ceo vremenski period, naročito timestampove, poluotvoreni opseg uključuje početak perioda, a isključuje početak sledećeg. Tako ne moraš da pogađaš poslednju moguću sekundu ili delić sekunde, a susedni periodi se ne preklapaju. Granice ipak moraju odgovarati načinu na koji su vrednosti sačuvane.

**10. Da li `LIMIT` menja koje vrednosti ispunjavaju `BETWEEN` uslov?**

- Ne. `WHERE` sa `BETWEEN` određuje koje redove upit prihvata, a `LIMIT` ograničava koliko redova upit vrati. Ako odgovara više redova nego što je limit, videćeš samo deo njih. Bez `ORDER BY` nije garantovano koji će redovi biti izabrani; `LIMIT` ne menja sam kriterijum opsega.

---

## Vežbe

### Vežba 1 — Filtriraj račune po iznosu

U ovoj vežbi ćeš koristiti `BETWEEN` operator da filtriraš račune po ukupnom iznosu. Obrati pažnju na uključive granice i proveri kako `LIMIT` utiče na prikaz rezultata.

1. U tabeli `invoices` prikaži `InvoiceId`, `BillingAddress` i `Total` za račune čiji je `Total` između 5 i 10.
2. Uključi `ORDER BY Total, InvoiceId`.
3. Koliko redova odgovara uslovu? Proveri ukupan broj pomoću `COUNT(*)`.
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
