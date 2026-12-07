# Oblast 04 — Neki SQLite operatori

Ova oblast sistematski obrađuje operatore koji su se već pojavljivali u ranijim lekcijama i vežbama: `BETWEEN`, `IN`, `LIKE`, `GLOB` i `LIMIT`. Prođi lekcije redom i upoređuj slične operatore — naročito `LIKE` i `GLOB`, kao i `IN` i `NOT IN`.

## Lekcije

1. [BETWEEN](./01_sqlite_BETWEEN_operator.md)
2. [IN](./02_sqlite_IN_operator.md)
3. [LIKE](./03_sqlite_LIKE_operator.md)
4. [GLOB](./04_sqlite_GLOB_operator.md)
5. [LIMIT i OFFSET](./05_sqlite_LIMIT_clause.md)

## Cilj i prioritet

Posle oblasti treba da možeš da:

- izabereš **odgovarajući operator** za opseg (`BETWEEN`), skup vrednosti (`IN`/`NOT IN`) ili tekstualni obrazac (`LIKE`/`GLOB`);

- objasniš kako **granice** (`BETWEEN`, `IN`/`NOT IN`, `LIKE`/`GLOB`, `LIMIT`/`OFFSET`, `CHECK`, `EXISTS`, i druge), **NULL** (`IS NULL`, `IS NOT NULL`), **kolacija** (`COLLATE`) i **džokeri** (`%`, `_`, `*`, `?`) utiču na rezultat;

- koristiš **`ORDER BY`** sa jedinstvenim dodatnim kriterijumom (**npr. primarni ključ**, jedinstveni indeks, **jedinstvena kolona**, **kombinacija kolona**, **funkcija nad kolonama**, **eksplicitno definisana vrednost**, **konstanta**, **`CASE` izraz**, **rowid**, `ROW_NUMBER()`, `UUID()`, `random()`, `DEFAULT`, `CURRENT_TIMESTAMP`, **serijska kolona**, **autoinkrement kolona** i druge) pre nego što ograničiš rezultat ili ga podeliš na stranice;

- validiraš **korisničke filtere** (**npr. tip, opseg, skup vrednosti, tekstualni obrazac**), **veličinu stranice** (**npr. broj redova po stranici**) i **pomeraj** (**npr. `offset` ili broj stranice**) u aplikaciji;

- razlikuješ **prenosive SQL obrasce** (npr. standardni SQL operatori i funkcije podržani u više baza) od **SQLite specifičnog ponašanja** (npr. `rowid`, `WITHOUT ROWID` tabele, `GLOB` operator, `LIMIT`/`OFFSET` ponašanje, tipovi podataka i `COLLATE` specifične za SQLite).

**Temeljno nauči značenje uslova i logiku `NULL`** i kako različiti operatori i obrasci tretiraju `NULL` vrednosti. **Ne oslanjaj se samo na to da upit „izgleda kao da radi“**.

Plan učenja preporučuje da prvenstveno savladaš **prenosive SQL veštine**, a SQLite posebnosti razumeš dovoljno da znaš kada su važne — pogledaj [plan učenja](../plan_ucenja/sta_je_vazno.md).

## Na šta posebno da obratiš pažnju

### `BETWEEN` — uključive granice i vremenski opsezi

- `BETWEEN` **uključuje** i donju i gornju granicu. `NOT BETWEEN` ih **isključuje** iz skupa vrednosti koje vraća.
- Obrnute granice, kao `BETWEEN 10 AND 5`, ne znače da će se redosled automatski ispraviti. SQLite neće pokušati da preuredi granice, već će striktno proveravati da li je vrednost između prve i druge granice. Za uobičajene numeričke vrednosti neće biti poklapanja. Primer: `SELECT 7 BETWEEN 10 AND 5;` vraća `0` (FALSE).

```sql
-- Obrnute granice ne daju automatski rezultat TRUE.
SELECT 7 BETWEEN 10 AND 5; -- vraća 0 (FALSE)
SELECT 10 BETWEEN 10 AND 5; -- vraća 0 (FALSE)
SELECT 5 BETWEEN 10 AND 5; -- vraća 0 (FALSE)
```

- Ako je vrednost kolone koja je selektovana `NULL`, rezultat je `UNKNOWN`, tačnije `NULL`, pošto se `NULL` tretira kao nepoznata vrednost.

- Takođe, kada se koristi `BETWEEN` sa `NULL` granicom, rezultat može biti `FALSE` ako druga provera već nije zadovoljena. Za pronalaženje `NULL` vrednosti koristi `IS NULL`.

```sql
-- Ako je vrednost `NULL`, rezultat je `UNKNOWN`.
SELECT NULL BETWEEN 1 AND 10; -- vraća NULL (UNKNOWN)
SELECT 5 BETWEEN NULL AND 10; -- vraća NULL (UNKNOWN)
SELECT 5 BETWEEN 1 AND NULL; -- vraća NULL (UNKNOWN)

-- BETWEEN se ovde može razumeti kao:
-- (vrednost >= donja_granica) AND (vrednost <= gornja_granica).
-- Ako je jedna provera FALSE, FALSE AND NULL daje FALSE.
SELECT 5 BETWEEN NULL AND 4; -- vraća 0 (FALSE): 5 <= 4 je FALSE

-- NOT BETWEEN negira ceo rezultat: NOT NULL ostaje NULL.
SELECT 5 NOT BETWEEN NULL AND 10; -- vraća NULL (UNKNOWN)
SELECT 5 NOT BETWEEN 1 AND NULL; -- vraća NULL (UNKNOWN)
SELECT 5 NOT BETWEEN NULL AND 4; -- vraća 1 (TRUE), jer je BETWEEN iznad FALSE

-- Pronalaženje `NULL` vrednosti pomoću `IS NULL`.
SELECT NULL IS NULL; -- vraća 1 (TRUE)
SELECT 5 IS NULL; -- vraća 0 (FALSE)
```

Napomena za SQLite CLI: podrazumevano se rezultat `NULL` može prikazati kao prazno polje. Da bi se prikazala reč `NULL`, unesi `.nullvalue NULL` u CLI promptu pre SQL upita. To je SQLite CLI komanda, nije SQL naredba.

Tekstualni opseg (npr. `'a' <= kolona AND kolona <= 'z'`) zavisi od kolacije.

```sql
-- Tekstualni opseg zavisi od kolacije.
SELECT 'b' BETWEEN 'a' AND 'z'; -- vraća 1 (TRUE)
SELECT 'B' BETWEEN 'a' AND 'z'; -- vraća 0 (FALSE) uz podrazumevanu BINARY kolaciju

-- Kako videti binarnu vrednost teksta po kojoj SQLite upoređuje vrednosti
SELECT hex('b'); -- vraća 62 (binarna vrednost za 'b')
SELECT hex('B'); -- vraća 42 (binarna vrednost za 'B')

-- Opseg teksta zavisi od kolacije koja određuje kako se znakovi porede; različite kolacije mogu promeniti rezultat `BETWEEN` za tekstualne vrednosti.

-- Primer kako kolacija može uticati na rezultat
-- COLLATE je postfix operator i ovde pripada izrazu 'z'. Zato samo
-- poređenje sa gornjom granicom koristi NOCASE; donja provera ostaje BINARY.
SELECT 'B' BETWEEN 'a' AND 'z' COLLATE NOCASE; -- vraća 0 (FALSE): 'B' >= 'a' je FALSE po BINARY kolaciji

-- Primeni kolaciju na vrednost koja se poredi da bi važila za obe provere.
SELECT 'B' COLLATE NOCASE BETWEEN 'a' AND 'z'; -- vraća 1 (TRUE)
SELECT 'B' COLLATE BINARY BETWEEN 'a' AND 'z'; -- vraća 0 (FALSE)

-- Možeš koristiti i druge kolacije definisane u bazi ili prilagođene kolacije da kontrolišeš kako se tekst upoređuje u opsegu.

-- Ako želiš da upoređivanje ignoriše razliku velikih i malih slova, koristi kolaciju `NOCASE`. Ako želiš striktno binarno poređenje, koristi kolaciju `BINARY`.
```

- **Datumi i vreme u SQLite-u nemaju zasebnu storage klasu.** Za **timestampove** koristi dosledan format (`YYYY-MM-DD HH:MM:SS`) u kombinaciji sa **poluotvorenim opsegom** `>= početak AND < početak_sledećeg_perioda`, da obuhvatiš ceo dan ili mesec.

```sql
-- Primer poluotvorenog opsega za ceo dan
-- `timestamp` je ime kolone; njen deklarisani tip je TEXT.

CREATE TABLE tabela_datum_vreme (
    id INTEGER PRIMARY KEY,
    timestamp TEXT
);

INSERT INTO tabela_datum_vreme (timestamp) VALUES
('2024-06-01 10:00:00'),
('2024-06-01 15:30:00'),
('2024-06-02 09:00:00');

SELECT *
FROM tabela_datum_vreme
WHERE timestamp >= '2024-06-01 00:00:00'
  AND timestamp < '2024-06-02 00:00:00';

-- Rezultat će uključiti sve redove sa `timestamp` vrednostima unutar 1. juna 2024. i isključiti redove iz 2. juna 2024.
```

- `AND` unutar predikata `BETWEEN` razdvaja donju i gornju granicu. `AND` posle predikata spaja zaseban uslov u `WHERE`; SQL ih razlikuje po njihovom mestu u izrazu. Neočekivani rezultati češće nastaju kada se `AND` i `OR` kombinuju bez zagrada, jer `AND` ima veći prioritet od `OR`.
- Za opseg timestampova koji treba da obuhvati ceo dan koristi poluotvoreni opseg: uključi početak dana, a isključi početak sledećeg. Gornja granica `23:59:59` može propustiti vrednosti sa delićima sekunde.

```sql
-- Prvi AND razdvaja granice u BETWEEN; naredni AND dodaje WHERE uslov.
SELECT id, timestamp
FROM tabela_datum_vreme
WHERE timestamp BETWEEN '2024-06-01 10:00:00' AND '2024-06-01 15:30:00'
  AND id > 1;

-- BETWEEN uključuje obe granice, ali dodatni uslov izbacuje red sa id = 1.
-- Vraća red sa id = 2.

-- Poluotvoreni opseg obuhvata ceo dan bez dodatnog filtera.
SELECT id, timestamp
FROM tabela_datum_vreme
WHERE timestamp >= '2024-06-01 00:00:00'
  AND timestamp <  '2024-06-02 00:00:00'
ORDER BY id;

-- Vraća sve redove iz 1. juna, uključujući i timestampove sa delićima sekunde.

-- Bez zagrada se id = 3 primenjuje nezavisno od opsega zbog AND većeg prioriteta.
SELECT id, timestamp
FROM tabela_datum_vreme
WHERE timestamp >= '2024-06-01 00:00:00'
  AND timestamp <  '2024-06-02 00:00:00'
  AND id = 1 OR id = 3
ORDER BY id;

-- Ako OR uslov takođe treba da važi samo unutar opsega, grupiši ga.
SELECT id, timestamp
FROM tabela_datum_vreme
WHERE timestamp >= '2024-06-01 00:00:00'
  AND timestamp <  '2024-06-02 00:00:00'
  AND (id = 1 OR id = 3)
ORDER BY id;
```

---

### `IN` i `NOT IN` — skupovi, podupiti i `NULL`

- `IN` proverava članstvo u listi ili rezultatu podupita; duplikati u listi/podupitu ne dupliraju redove spoljnog upita. Podupit za obično poređenje treba da vrati jednu kolonu.

```sql
-- Duplirana vrednost u listi ne duplira redove iz tracks.
SELECT TrackId, Name
FROM tracks
WHERE MediaTypeId IN (1, 2, 2)
ORDER BY TrackId
LIMIT 5;

-- Podupit vraća jednu kolonu; duplirani TrackId-ovi ne umnožavaju rezultat.
SELECT t.TrackId, t.Name
FROM tracks AS t
WHERE t.TrackId IN (
    SELECT ii.TrackId
    FROM invoice_items AS ii
    WHERE ii.InvoiceId <= 5
)
ORDER BY t.TrackId
LIMIT 5;
```

- `NOT IN` može dati `UNKNOWN` za nepoklapajuću vrednost ako lista ili podupit sadrži `NULL`. Filtriraj `NULL` iz podupita ili razmotri `NOT EXISTS`.

```sql
WITH candidates(value) AS (VALUES (1), (2), (NULL)),
     candidate(value) AS (VALUES (3))
SELECT
    candidate.value NOT IN (SELECT value FROM candidates) AS not_in_with_null,
    candidate.value NOT IN (
        SELECT value FROM candidates WHERE value IS NOT NULL
    ) AS not_in_after_filtering_null
FROM candidate;
-- Rezultat: NULL, 1.

-- NOT EXISTS ne postaje UNKNOWN zato što candidates sadrži NULL.
WITH candidates(value) AS (VALUES (1), (2), (NULL)),
     candidate(value) AS (VALUES (3))
SELECT candidate.value
FROM candidate
WHERE NOT EXISTS (
    SELECT 1
    FROM candidates
    WHERE candidates.value = candidate.value
);
-- Vraća 3.
```

- Ako je leva vrednost `NULL`, poređenje sa nepraznom listom uglavnom je `UNKNOWN`; dodaj zaseban `IS NULL` uslov ako želiš da uključiš takve redove.

```sql
SELECT NULL IN (1, 2) AS null_membership; -- NULL (UNKNOWN)

WITH sample(value) AS (VALUES (NULL), (1), (2), (3))
SELECT value
FROM sample
WHERE value IN (1, 2) OR value IS NULL
ORDER BY value;
-- Vraća NULL, 1 i 2; IS NULL uključuje nedostajuću vrednost.
```

- SQLite prihvata praznu listu `IN ()` i ima definisano ponašanje za nju, ali ta sintaksa nije prenosiva na sve baze. U aplikaciji unapred odredi šta prazan spisak filtera treba da znači.

```sql
SELECT
    1 IN () AS one_in_empty_list,
    1 NOT IN () AS one_not_in_empty_list,
    NULL IN () AS null_in_empty_list,
    NULL NOT IN () AS null_not_in_empty_list;
-- SQLite vraća 0, 1, 0, 1. Druge baze mogu odbiti sintaksu IN ().
```

---

### `LIKE` i `GLOB` — obrasci nisu zamenljivi

- `LIKE` koristi `%` za nula ili više znakova i `_` za tačno jedan znak. `GLOB` koristi `*` i `?`; takođe podržava skupove znakova poput `[a-z]` i `[Mm]`.

```sql
SELECT
    'Chinook' LIKE 'Chin%' AS like_many_characters,
    'Track 7' LIKE 'Track _' AS like_one_character,
    'Chinook' GLOB 'Chin*' AS glob_many_characters,
    'Track 7' GLOB 'Track ?' AS glob_one_character,
    'M' GLOB '[A-M]' AS glob_range,
    'm' GLOB '[Mm]' AS glob_character_set;
-- Svi izrazi vraćaju 1.
```

- U SQLite-u ugrađeni `LIKE` podrazumevano zanemaruje razliku velikih i malih ASCII slova, ali nije puna Unicode ili lokalizovana pretraga. `GLOB` je podrazumevano osetljiv na velika i mala slova.

```sql
SELECT
    'A' LIKE 'a' AS like_ascii_case_insensitive,
    'A' GLOB 'a' AS glob_case_sensitive,
    'æ' LIKE 'Æ' AS like_non_ascii_case_sensitive;
-- Rezultat: 1, 0, 0. LIKE-ova podrazumevana neosetljivost važi za ASCII.
```

- Za doslovne `%` i `_` u `LIKE` obrascu koristi `ESCAPE`. `GLOB` nema `ESCAPE` klauzulu; doslovni `*` ili `?` može se navesti kao `[*]` ili `[?]`.

```sql
SELECT
    '50%' LIKE '50!%' ESCAPE '!' AS literal_percent,
    'a_b' LIKE 'a!_b' ESCAPE '!' AS literal_underscore,
    'file*name' GLOB 'file[*]name' AS literal_asterisk,
    'file?name' GLOB 'file[?]name' AS literal_question;
-- Svi izrazi vraćaju 1.
```

- `NULL LIKE ...`, `NULL NOT LIKE ...`, `NULL GLOB ...` i `NULL NOT GLOB ...` daju `NULL`, pa ih `WHERE` ne bira kao tačne.

```sql
SELECT
    NULL LIKE 'A%' AS null_like,
    NULL NOT LIKE 'A%' AS null_not_like,
    NULL GLOB 'A*' AS null_glob,
    NULL NOT GLOB 'A*' AS null_not_glob;
-- Svi izrazi vraćaju NULL, ne TRUE.
```

- Vezani SQL parametri štite strukturu upita, ali `%`, `_`, `*`, `?` i skupovi i dalje imaju značenje obrasca. Escapuj ih kada korisnik očekuje doslovnu pretragu.

U SQLite CLI-ju vrednost parametra možeš postaviti meta-komandom `.parameter` (to nije SQL):

```text
.parameter set :pattern 'A%'
```

```sql
SELECT Name
FROM artists
WHERE Name LIKE :pattern
ORDER BY Name
LIMIT 5;
```

`%` u vezanoj vrednosti i dalje je džoker za `LIKE`; za doslovno pretraživanje koristi escapovanje iz prethodnog primera.

- `GLOB` je SQLite specifičan. `PRAGMA case_sensitive_like` je zastareo način menjanja `LIKE` ponašanja i ne treba ga uvoditi kao novo rešenje. Za Unicode pretragu ili drugu bazu ponovo proveri kolaciju i ponašanje operatora.

```sql
SELECT Name
FROM artists
WHERE Name GLOB 'A*'
ORDER BY Name
LIMIT 5;
-- GLOB je SQLite operator; nemoj pretpostaviti da je podržan u drugim bazama.
```

- Običan indeks ponekad može pomoći obrascu sa fiksnim prefiksom, ali obrazac koji počinje džokerom, kao `'%pojam%'` ili `'*pojam'`, uglavnom nije obična pretraga prefiksa. Za veće tabele proveri plan upita i stvarne podatke.

```sql
EXPLAIN QUERY PLAN
SELECT TrackId FROM tracks WHERE Name LIKE 'A%';

EXPLAIN QUERY PLAN
SELECT TrackId FROM tracks WHERE Name LIKE '%A%';
```

Plan zavisi od postojanja odgovarajućeg indeksa, kolacije i uslova optimizacije; ovi upiti služe da ga pregledaš, ne garantuju da će indeks biti upotrebljen.

---

### `LIMIT` i `OFFSET` — predvidivi rezultati i straničenje

- Bez `ORDER BY` ne postoji garantovan redosled. Ako se vrednost sortiranja ponavlja, dodaj jedinstveni tie-breaker, obično primarni ključ.

```sql
-- Ovaj upit ne garantuje koji će redovi biti među prvih deset.
SELECT TrackId, Name
FROM tracks
LIMIT 10;

-- Sortiranje po jedinstvenom TrackId-u daje predvidiv izbor.
SELECT TrackId, Name
FROM tracks
ORDER BY Name, TrackId
LIMIT 10;
```

- `OFFSET 12` preskače 12 redova, pa prvi vraćeni red je 13. u sortiranom nizu. U SQLite obliku `LIMIT offset, count` redosled brojeva je drugačiji; u ovom kursu koristi čitljiviji `LIMIT count OFFSET offset`.

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 12 OFFSET 12;

-- SQLite-ov oblik sa zarezom je LIMIT offset, count.
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 12, 12;
```

- SQLite `LIMIT 0` vraća nula redova; negativan `LIMIT` može ukloniti gornju granicu, a negativan `OFFSET` se tretira kao nula. Aplikacija treba da validira veličinu stranice i pomeraj, umesto da se oslanja na ove SQLite posebnosti.

```sql
WITH sample(value) AS (VALUES (1), (2), (3))
SELECT value FROM sample ORDER BY value LIMIT 0; -- nula redova

WITH sample(value) AS (VALUES (1), (2), (3))
SELECT value FROM sample ORDER BY value LIMIT -1; -- svi redovi iz ovog uzorka

WITH sample(value) AS (VALUES (1), (2), (3))
SELECT value FROM sample ORDER BY value LIMIT 2 OFFSET -1; -- kao OFFSET 0: vraća 1 i 2
```

- `OFFSET` veći od broja pogodaka vraća prazan rezultat. `LIMIT` ograničava prikaz, ne daje ukupan broj pogodaka — za ukupan broj koristi `COUNT(*)`.

```sql
SELECT COUNT(*) AS total_matches
FROM tracks
WHERE Name LIKE 'A%';

SELECT TrackId, Name
FROM tracks
WHERE Name LIKE 'A%'
ORDER BY TrackId
LIMIT 5 OFFSET 1000000; -- prazan rezultat ako ima manje pogodaka od pomeraja
```

- Ako se podaci menjaju između zahteva, offset straničenje može preskočiti ili ponoviti redove. Za neke velike ili često menjane skupove razmotri keyset straničenje.

```sql
-- Offset primer za drugu stranicu od po 10 redova.
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 10 OFFSET 10;

-- Keyset primer: 10 je TrackId poslednjeg reda sa prethodne stranice.
SELECT TrackId, Name
FROM tracks
WHERE TrackId > 10
ORDER BY TrackId
LIMIT 10;
```

---

## Vežbe i bezbedan način rada

Svih pet SQL skripti nalazi se u [playground/sql/04_some_sqlite_operators/](../playground/sql/04_some_sqlite_operators/). One su samo za čitanje i namenjene su Chinook kopiji, ne bazi FastAPI aplikacije. U SQLite CLI-ju, iz korena repozitorijuma, otvori kopiju u read-only režimu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

Zatim učitaj jednu skriptu iz SQLite CLI prompta, na primer:

```text
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/04_some_sqlite_operators/01_sqlite_BETWEEN_operator.sql
```

Sledeće skripte možeš učitati u istoj read-only konekciji jer ne prave niti menjaju tabele i podatke. U SQLTools-u izaberi `ChinookPractice`, proveri da pokazuje na `playground/databases/chinook_practice.db` i pokreći pojedinačne `-- @block` odeljke. `.read` je SQLite CLI meta-komanda, a ne SQL upit.

Očekivani brojevi u komentarima i vodiču odnose se na priloženu Chinook kopiju; razlikovaće se ako su podaci promenjeni. Detaljna objašnjenja, očekivani rezultati i provera razumevanja nalaze se u [danu 08](../pitanja_i_odgovori/dan_08_some_sqlite_operators.md). Oznaka „Dan 08“ obuhvata vežbe iz cele oblasti 04 i ne znači da sav materijal treba završiti za jedan dan. Za opšta pravila rada u Playground-u pogledaj [Playground README](../playground/README.md).

Za svaku lekciju postoji i [SQLAlchemy primer](../sqlalchemy_chinook/playground/04_some_sqlite_operators/), povezan iz teorijskog fajla. Primeri koriste Chinook modele i `SessionLocal`, čiji je `engine` read-only; ne kreiraju tabele. Uputstvo za pokretanje je u [SQLAlchemy Chinook README-u](../sqlalchemy_chinook/README.md#oblast-04--operatori).

---

### Proverene vežbe

Svih pet SQL skripti uspešno je izvršeno u read-only režimu nad `chinook_practice.db`. Provereni su i očekivani brojevi pogodaka za primere sa `BETWEEN`, `IN`, `LIKE`, `GLOB` i `LIMIT`; njihove vrednosti važe za trenutnu kopiju baze.

---

### Prenosivo znanje i SQLite specifičnosti

`BETWEEN`, `IN`, `LIKE`, `LIMIT`, sortiranje i pažljivo rukovanje sa `NULL` predstavljaju korisne SQL obrasce i u drugim bazama. Prazna `IN` lista, `GLOB`, podrazumevana osetljivost na velika i mala slova, ponašanje negativnog `LIMIT`/`OFFSET` i **datum/vreme poređenja** zavise od SQLite-a ili konkretne baze. Pri **promeni DBMS-a** ponovo proveri **ponašanje, kolacije, sintaksu i straničenje**. `SQLAlchemy` ne uklanja te razlike.

Nazad na [glavni README kursa](../README.md).

---
