# Dan 14 — Ponavljanje

## Pitanje: Zašto se u koloni `nova_vrednost` pojavljuju tri slučajne vrednosti?

Tvoja pretpostavka je blizu, ali je važno precizno odvojiti **broj redova** od **vrednosti u koloni**. U upitu koji čita `random_vrednosti`, tabela je izvor redova (`FROM random_vrednosti`). Ako izvor ima tri reda i nijedan nije uklonjen uslovom `WHERE`, rezultat upita ima tri reda.

`SELECT` zatim određuje koje se vrednosti prikazuju za svaki od tih redova. U ovom izrazu:

```sql
SELECT
    id,
    generisana_vrednost_pri_insertu AS sačuvana_vrednost,
    random() AS nova_vrednost
FROM random_vrednosti
ORDER BY id;
```

- `id` i `generisana_vrednost_pri_insertu` čitaju vrednosti već sačuvane u trenutnom redu tabele.

- `random()` je poziv funkcije u izrazu za rezultat. Za svaki red koji upit vrati, SQLite izračunava tu funkciju i stavlja njen rezultat u `nova_vrednost`.

- Zato tri izvorna reda daju tri izlazna reda, a u svakom od njih nalazi se po jedna nova vrednost iz `random()`.

Dakle, nije **sadržaj** kolone `sačuvana_vrednost` ono što pokreće generisanje brojeva. Razlog je to što `FROM` daje tri reda koje upit obrađuje, a izraz `random()` je deo rezultata za svaki od tih redova. Čak i kada bi sačuvane vrednosti bile iste, i dalje bi se dobio po jedan poziv `random()` za svaki vraćeni red.

---

### Proveri ovo u SQLite CLI-ju

Ovaj samostalan primer pravi tri ulazna reda pomoću `VALUES`, pa možeš pokrenuti bez tabele iz prethodne lekcije:

```sql
WITH izvorni_redovi(id, sacuvana_vrednost) AS (
    VALUES
        (1, 100),
        (2, 200),
        (3, 300)
)
SELECT
    id,
    sacuvana_vrednost,
    random() AS nova_vrednost
FROM izvorni_redovi
ORDER BY id;

╭────┬───────────────────┬──────────────────────╮
│ id │ sacuvana_vrednost │    nova_vrednost     │
╞════╪═══════════════════╪══════════════════════╡
│  1 │               100 │  3455419400322556073 │
│  2 │               200 │ -3367399061354849669 │
│  3 │               300 │  3554819441628536269 │
╰────┴───────────────────┴──────────────────────╯
```

Rezultat ima tri reda. Brojevi u `nova_vrednost` biće drugačiji pri sledećem izvršavanju, ali će broj redova ostati tri dok ulazni skup i uslovi upita ostaju isti.

Uporedi to sa upitom bez izvora redova:

```sql
SELECT random() AS jedna_vrednost;

╭──────────────────────╮
│    jedna_vrednost    │
╞══════════════════════╡
│ -1327821081427875426 │
╰──────────────────────╯
```

U `SQLite`-u ovaj upit **vraća jedan red**, pa se u rezultatu vidi jedna vrednost. Ako izvorne redove **filtriraš**, broj vidljivih vrednosti se smanjuje zajedno sa brojem preostalih redova:

```sql
WITH izvorni_redovi(id, sacuvana_vrednost) AS (
    VALUES
        (1, 100),
        (2, 200),
        (3, 300)
)
SELECT
    id,
    random() AS nova_vrednost
FROM izvorni_redovi
WHERE id > 1
ORDER BY id;

╭────┬─────────────────────╮
│ id │    nova_vrednost    │
╞════╪═════════════════════╡
│  2 │ 6795658553426647152 │
│  3 │ 4032851900017360977 │
╰────┴─────────────────────╯
```

Ovde `WHERE` ostavlja dva reda (`id` 2 i 3), zato rezultat prikazuje dve nove slučajne vrednosti.

**Zapamti tok:**

1. `FROM` daje redove koji će biti obrađeni u upitu.
2. `WHERE` po potrebi uklanja neke od redova dobijenih iz `FROM` klauzule.
3. `SELECT` izračunava izlazne izraze za preostale redove nakon primene `WHERE` uslova.
4. `ORDER BY id` samo uređuje te redove; ne uzrokuje dodatne pozive funkcije za generisanje novih vrednosti.

Poziv `random()` ne zavisi od sačuvane vrednosti i ne garantuje jedinstvene brojeve. Moguće je da se dve generisane vrednosti slučajno poklope.

**Bitno je da se funkcija izračunava za svaki red rezultata, a ne da svaki broj mora biti različit.**

Ovo je isti obrazac kao u [primeru lekcije o `BETWEEN`](../04_some_sqlite_operators/01_sqlite_BETWEEN_operator.md).

---

### Zaključak

```sql
WITH izvorni_redovi(id, sacuvana_vrednost) AS (
    VALUES
        (1, 100),
        (2, 200),
        (3, 300)
)

-- Izvorni redovi su definisani, sada se generišu nasumični brojevi za svaki red.
SELECT
    random() as random_broj
FROM izvorni_redovi;

╭─────────────────────╮
│     random_broj     │
╞═════════════════════╡
│ 7356441200270402129 │
│ -892699111958905758 │
│  376010440946675297 │
╰─────────────────────╯
```

Ako se izvor redova `FROM` promeni ili filtrira (`WHERE` uslovom, `ORDER BY` klauzulom, `LIMIT` ili drugim mehanizmima koji utiču na broj redova), **broj generisanih nasumičnih vrednosti će se prilagoditi broju preostalih redova.**

Funkcija `random()` se poziva za **svaki red koji ostane** nakon primene `FROM` i eventualnog `WHERE` uslova, što znači da se **broj poziva funkcije direktno povezuje sa brojem redova koji se obrađuju.**

---

## Pitanje: Zašto `SELECT 'free' > 0` vraća `1`?

U `SQLite`-u, `'free'` je vrednost klase skladištenja `TEXT`, dok je `0` vrednost klase `INTEGER`. Obe strane su literali, a ne kolone tabele, pa ovde nema afiniteta kolone koji bi pokušao da ih pretvori u isti tip.

**VAŽNO:** U redosledu klasa za sortiranje, `NULL` je pre svih ostalih vrednosti, numeričke vrednosti (`INTEGER` i `REAL`) dolaze pre `TEXT` vrednosti, a `TEXT` pre `BLOB` vrednosti. Zato je svaka ne-`NULL` tekstualna vrednost **uvek veća od** numeričke vrednosti, a svaki `BLOB` veći od tekstualne vrednosti u direktnom poređenju bez afiniteta kolone. `INTEGER` i `REAL` čine numeričku grupu i međusobno se porede po numeričkoj vrednosti, a ne tako što je jedna klasa uvek veća od druge.

Važno je razlikovati redosled klasa pri sortiranju od poređenja sa `NULL`: `ORDER BY` može da postavi `NULL` pre brojeva, ali izrazi kao `NULL < 0`, `NULL = 0` i `NULL > 0` vraćaju `NULL`, a ne `1` ili `0`. Poređenje `NULL` vrednosti objašnjeno je u posebnom odeljku ispod.

Poređenja sa `NULL` obrađena su odvojeno u posebnom odeljku ispod. Kod ostalih direktnih poređenja SQLite ne pokušava da protumači tekst ili bajtove kao broj: `INTEGER` i `REAL` porede se numerički, dok se vrednosti iz različitih grupa porede prema redosledu klasa. Kod vrednosti iste tekstualne klase rezultat zavisi od teksta i kolacije, a kod dva `BLOB`-a od bajtova.

To **ne znači** da SQLite poredi slova `free` sa cifrom `0` po abecednom redu, niti da automatski pretvara tekst `free` u broj nula.

---

### Poređenje svih parova klasa

Sledeći primer koristi literale, a ne kolone, pa na njih ne utiče afinitet kolone. U upitu je prikazan svaki par klasa jednom; za obrnuti smer zameni mesta operandima — rezultat `<` i `>` će se obrnuti, a rezultat `=` ostaje isti.

```sql
SELECT 'NULL / NULL' AS pair,
       typeof(NULL) AS left_class,
       typeof(NULL) AS right_class,
       NULL < NULL AS less_than,
       NULL = NULL AS equal_to,
       NULL > NULL AS greater_than
UNION ALL
SELECT 'NULL / INTEGER', typeof(NULL), typeof(0), NULL < 0, NULL = 0, NULL > 0
UNION ALL
SELECT 'NULL / REAL', typeof(NULL), typeof(0.5), NULL < 0.5, NULL = 0.5, NULL > 0.5
UNION ALL
SELECT 'NULL / TEXT', typeof(NULL), typeof('0'), NULL < '0', NULL = '0', NULL > '0'
UNION ALL
SELECT 'NULL / BLOB', typeof(NULL), typeof(x'00'), NULL < x'00', NULL = x'00', NULL > x'00'
UNION ALL
SELECT 'INTEGER / REAL (1 vs 1.0)', typeof(1), typeof(1.0), 1 < 1.0, 1 = 1.0, 1 > 1.0
UNION ALL
SELECT 'INTEGER / REAL (2 vs 1.5)', typeof(2), typeof(1.5), 2 < 1.5, 2 = 1.5, 2 > 1.5
UNION ALL
SELECT 'INTEGER / TEXT', typeof(0), typeof('0'), 0 < '0', 0 = '0', 0 > '0'
UNION ALL
SELECT 'INTEGER / BLOB', typeof(0), typeof(x'00'), 0 < x'00', 0 = x'00', 0 > x'00'
UNION ALL
SELECT 'REAL / TEXT', typeof(0.5), typeof('0'), 0.5 < '0', 0.5 = '0', 0.5 > '0'
UNION ALL
SELECT 'REAL / BLOB', typeof(0.5), typeof(x'00'), 0.5 < x'00', 0.5 = x'00', 0.5 > x'00'
UNION ALL
SELECT 'TEXT / BLOB', typeof('0'), typeof(x'00'), '0' < x'00', '0' = x'00', '0' > x'00';
```

Svi izrazi u redovima `NULL / ...` vraćaju `NULL`, jer SQLite ne može da odredi da li je poređenje sa nepoznatom vrednošću tačno ili netačno. U ostalim redovima mešovitih klasa, prikazane vrednosti daju `1` za `<`, `0` za `=` i `0` za `>`; izuzetak je par `INTEGER / REAL (1 vs 1.0)`, koji daje `0`, `1`, `0`, jer su te dve numeričke vrednosti jednake. Par `2` i `1.5` pokazuje da `INTEGER` nije automatski manji od `REAL`: porede se stvarne numeričke vrednosti.

---

### Poređenja sa `NULL`

SQL logika za `NULL` je trovrednosna: poređenje `NULL` vrednosti ne daje `TRUE` ili `FALSE`, već `NULL` (nepoznato). To važi za `=`, `<>`, `<`, `<=`, `>` i `>=`, bilo da je `NULL` sa leve ili desne strane.

```sql
SELECT
    NULL = NULL AS null_equals_null,
    NULL <> NULL AS null_not_equals_null,
    NULL < 0 AS null_less_than_integer,
    0 < NULL AS integer_less_than_null,
    NULL = 'text' AS null_equals_text,
    x'00' > NULL AS blob_greater_than_null,
    typeof(NULL = 0) AS comparison_result_class;
```

Prvih šest kolona vraća `NULL`, a `comparison_result_class` vraća tekst `null`, jer je i sam rezultat poređenja vrednost klase `NULL`. Zbog toga se za proveru da li je vrednost nedostajuća ne piše `column = NULL`, već `column IS NULL`; za obrnutu proveru koristi se `column IS NOT NULL`.

Operatori `IS` i `IS NOT` daju određen rezultat i kada je operand `NULL`. U SQLite-u su korisni za poređenje koje tretira `NULL` kao uporedivu vrednost:

```sql
SELECT
    NULL IS NULL AS two_nulls_match,
    NULL IS NOT NULL AS null_is_not_null,
    0 IS NULL AS integer_is_null,
    NULL IS 0 AS null_matches_zero,
    1 IS 1.0 AS equal_numeric_values_match;
```

Rezultati su `1`, `0`, `0`, `0`, `1`. `IS` ne pretvara `NULL` u nulu; poslednji izraz je tačan zato što se numeričke vrednosti `1` i `1.0` smatraju jednakim.

`NULL` utiče i na `IN`/`NOT IN`: ako nema poklapanja, ali lista sadrži `NULL`, SQLite ne može da utvrdi da li vrednost pripada skupu.

```sql
SELECT
    1 IN (1, NULL) AS match_found,
    2 IN (1, NULL) AS no_match_with_null,
    2 NOT IN (1, NULL) AS not_in_with_null;
```

Rezultati su `1`, `NULL`, `NULL`. U `WHERE` uslovu redovi za koje izraz daje `NULL` ne prolaze filter, isto kao redovi za koje izraz daje `FALSE`.

Isto pravilo važi i za direktan `WHERE` uslov: sledeći upit vraća `0`, jer nijedan red ne zadovoljava uslov koji daje `NULL`.

```sql
SELECT COUNT(*) AS rows_kept
FROM (SELECT 1 AS value WHERE NULL = NULL);
```

Redosled `NULL` vrednosti u `ORDER BY` može se proveriti odvojeno od operatora poređenja. Podrazumevano SQLite sortira `NULL` ispred brojeva, zatim tekst i na kraju `BLOB` vrednosti:

```sql
SELECT value, typeof(value) AS storage_class
FROM (
    SELECT NULL AS value
    UNION ALL SELECT 0
    UNION ALL SELECT 0.5
    UNION ALL SELECT '0'
    UNION ALL SELECT x'00'
)
ORDER BY value;
```

Ovaj upit vraća redove redom: `NULL`, `INTEGER`, `REAL`, `TEXT`, `BLOB`. Za `ORDER BY` možeš izričito promeniti mesto `NULL` vrednosti pomoću `NULLS FIRST` ili `NULLS LAST`, ali to ne menja rezultat izraza kao što su `NULL = 0`.

---

### Rubni slučajevi za tekst i `BLOB`

Kada su obe vrednosti tekst, podrazumevana `BINARY` kolacija poredi tekstualne vrednosti leksikografski, pa tekst koji izgleda kao broj ne mora imati isti redosled kao taj broj. Dva `BLOB`-a porede se po bajtovima; ako je jedan niz bajtova prefiks drugog, kraći niz je manji. Tekst i `BLOB` sa istim bajtovima ipak nisu jednaki, jer pripadaju različitim klasama.

```sql
SELECT
    '10' COLLATE BINARY < '2' COLLATE BINARY AS text_compares_lexically,
    x'01' < x'0100' AS shorter_blob_prefix_is_smaller,
    x'31' = '1' AS blob_and_text_are_equal,
    x'31' > '1' AS blob_sorts_after_text;
```

Rezultati su `1`, `1`, `0`, `1`. `x'31'` je `BLOB` od jednog bajta, dok je `'1'` tekstualna vrednost; isti sadržaj bajtova ne uklanja razliku u klasi skladištenja.

---

### Proveri klase i rezultat

```sql
SELECT
    typeof('free') AS text_class,
    typeof(0) AS number_class,
    'free' > 0 AS text_greater_than_number,
    0 > 'free' AS number_greater_than_text,
    'free' = 0 AS values_are_equal;
```

Očekivani rezultat je `text`, `integer`, `1`, `0`, `0`. Pošto su klase različite, redosled klasa odlučuje poređenje; sadržaj tekstualne vrednosti ne pretvara se automatski u broj.

---

### Šta se menja ako eksplicitno pretvorimo tekst u broj?

```sql
SELECT
    CAST('free' AS NUMERIC) AS converted_value,
    typeof(CAST('free' AS NUMERIC)) AS converted_class,
    CAST('free' AS NUMERIC) > 0 AS converted_comparison;
```

U SQLite-u `CAST('free' AS NUMERIC)` daje celobrojnu vrednost `0`, pa je poređenje `0 > 0` netačno i CLI prikazuje `0`.

`CAST` je eksplicitna konverzija, a ne provera da li je tekst ispravan broj; zato nemoj koristiti ovaj rezultat kao pouzdanu validaciju numeričkog ulaza.

---

### Važna napomena: afinitet kolone može promeniti poređenje

Kada je operand kolona tabele, njen deklarisani afinitet može uticati na konverziju drugog operanda pre poređenja. Uporedi tekstualnu kolonu sa dva literala:

```sql
DROP TABLE IF EXISTS temp.text_affinity_demo;

CREATE TEMP TABLE text_affinity_demo (
    text_value TEXT
);

INSERT INTO temp.text_affinity_demo (text_value)
VALUES ('10');

SELECT
    text_value,
    typeof(text_value) AS storage_class,
    text_value > 2 AS comparison_with_text_column,
    '10' > 2 AS comparison_between_literals
FROM temp.text_affinity_demo;

DROP TABLE temp.text_affinity_demo;
```

Za red sa vrednošću `'10'`, poređenje preko `TEXT` kolone daje `0`, a poređenje dva literala daje `1`:

- `text_value > 2`: `TEXT` afinitet kolone primenjuje tekstualni afinitet na `2`. Porede se tekstovi `'10'` i `'2'`; po tekstualnom redosledu `'10'` dolazi pre `'2'`, pa rezultat nije tačan.

- `'10' > 2`: nijedna strana nije kolona koja bi nametnula afinitet. SQLite poredi klasu `TEXT` sa klasom `INTEGER`, pa je tekst veći od broja i rezultat je tačan.

**Zapamti:** Nemoj **nikada** pretpostaviti da `SQLite` uvek _automatski_ pretvara tekst koji izgleda kao broj u **numeričku vrednost** pri poređenju. Ishod zavisi od klasa skladištenja u `SQLite`-u (`TEXT`, `INTEGER`, `REAL`, `BLOB`), a afinitet kolone iz definicije tabele (`CREATE TABLE ...`) može uticati na konverziju.

Za ovu temu pogledaj i [lekciju o SQLite tipovima podataka](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

## Pitanje: Da li se `BINARY` poređenje razlikuje od poređenja po Unicode kodnim tačkama?

`BINARY` poredi bajtove tekstualne vrednosti u encoding-u baze i ne primenjuje pravila srpskog rečnika.

U radnoj `chinook_practice.db` bazi encoding je `UTF-8`. Kod ispravnog `UTF-8` teksta, **bajtovski leksikografski redosled prati redosled Unicode kodnih tačaka**, pa ti primeri ne daju različit rezultat između `COLLATE BINARY` i poređenja numeričkih kodnih tačaka u ovom kontekstu.

**Stvarnu razliku** možeš videti u posebnoj, **praznoj memorijskoj bazi** sa `UTF-16le` encoding-om.

Na primer, `Ā` ima kodnu tačku **256**, a `ÿ` ima kodnu tačku **255**, ali njihovi `UTF-16LE` bajtovi su `00 01` i `FF 00`; zato `BINARY` prvo poredi bajt `00` sa `FF`, dok numeričko poređenje kodnih tačaka poredi `256` sa `255`.

**NAPOMENA** Nemoj menjati **encoding postojeće Chinook baze**; potpuni provereni primer je u [odeljku o tekstualnom `BETWEEN` poređenju](../04_some_sqlite_operators/01_sqlite_BETWEEN_operator.md#tekst).

Za svakodnevno poređenje često je korisnije uporediti ugrađene kolacije:

```sql
SELECT
    'B' COLLATE BINARY BETWEEN 'a' AND 'z' AS binary_between,
    'B' COLLATE NOCASE BETWEEN 'a' AND 'z' AS nocase_between;
```

Rezultati su `0` i `1`: `BINARY` razlikuje velika i mala slova, dok `NOCASE` ignoriše razliku između ASCII `B` i `b`. Ugrađeni `NOCASE` nije puna Unicode ili lokalizovana kolacija. Detalji, uključujući `RTRIM` i položaj `COLLATE` uz `BETWEEN`, nalaze se u povezanoj lekciji.

---

## Pitanje: Zašto `COLLATE LTRIM` i `COLLATE TRIM` javljaju grešku?

`COLLATE` bira **kolaciju**, odnosno pravilo po kome se tekst poredi. SQLite ugrađuje `BINARY`, `NOCASE` i `RTRIM`, ali ne i kolacije `LTRIM` ili `TRIM`. Zato SQLite CLI javlja `no such collation sequence` kada se napiše `COLLATE LTRIM` ili `COLLATE TRIM` (osim ako aplikacija nije registrovala prilagođenu kolaciju).

`ltrim()`, `trim()` i `rtrim()` ipak postoje kao **skalarne funkcije**. One vraćaju tekst iz kog su uklonjeni znakovi; nisu kolacije i ne menjaju originalni podatak:

```sql
SELECT
    ltrim(char(9) || 'pear', char(9)) = 'pear' AS tab_removed_from_left,
    trim(char(10) || 'pear' || char(10), char(10)) = 'pear' AS newlines_removed;

╭──────────────────────┬──────────────────╮
│ tab_removed_from_... │ newlines_removed │
╞══════════════════════╪══════════════════╡
│                    1 │                1 │
╰──────────────────────┴──────────────────╯
```

Oba izraza vraćaju `1`. Podrazumevano uklanjaju obične razmake; drugi argument navodi skup znakova koji treba ukloniti. SQLite SQL literal `'\t'` ne predstavlja tab — koristi `char(9)` za tab i `char(10)` za novi red. Kolacija `RTRIM` je drugačija: ona ignoriše završne obične razmake samo pri poređenju. Primeri su u [odeljku o tekstualnom `BETWEEN` poređenju](../04_some_sqlite_operators/01_sqlite_BETWEEN_operator.md#tekst).

---

## Pitanje: Zašto `BETWEEN` može izostaviti vremenske oznake sa poslednjeg dana?

U ovom primeru datumi i vremenske oznake su tekst, pa se porede prema svom tekstualnom redosledu. Gornja granica `'2025-01-31'` uključuje taj tačan tekst, ali je kraća od vrednosti kao što je `'2025-01-31 14:30:00'`; zato vremenske oznake tog dana dolaze posle nje.

Granica `'2025-01-31 23:59:59'` uključuje vreme do te sekunde, ali može izostaviti vrednosti sa delićima sekunde, kao što je `'2025-01-31 23:59:59.500'`.

```sql
-- Primer koji ilustruje problem sa `BETWEEN` i vremenskim oznakama poslednjeg dana

SELECT '2025-01-31 14:30:00' BETWEEN '2025-01-01' AND '2025-01-31' AS date_only_bound,
       '2025-01-31 14:30:00' BETWEEN '2025-01-01 00:00:00' AND '2025-01-31 23:59:59' AS second_precision_bound,
       '2025-01-31 14:30:00' >= '2025-01-01' AND '2025-01-31 14:30:00' < '2025-02-01' AS half_open_range;

╭─────────────────┬──────────────────────┬─────────────────╮
│ date_only_bound │ second_precision_... │ half_open_range │
╞═════════════════╪══════════════════════╪═════════════════╡
│               0 │                    1 │               1 │
╰─────────────────┴──────────────────────┴─────────────────╯
```

U ovom primeru vidiš da `BETWEEN` sa datumom bez vremena (`'2025-01-31'`) izostavlja timestampove sa satima, minutima и sekundama poslednjeg dana, dok poluotvoreni opseg (`half_open_range`) pouzdano obuhvata sve vrednosti tokom januara. Ovo ilustruje zašto je preporučljivo koristiti poluotvorene opsege kada radiš sa vremenskim oznakama koje uključuju sate, minute, sekunde i delove sekunde, kako bi se izbeglo nenamerno izostavljanje krajnjih vrednosti.

**PREPORUKA:** Za ceo mesec koristi poluotvoreni opseg:

```sql
CREATE TABLE IF NOT EXISTS timestamps (
    timestamp_value TEXT
);

INSERT INTO timestamps (timestamp_value) VALUES
('2025-01-01 00:00:00'),
('2025-01-15 12:30:00'),
('2025-01-31 23:59:59'),
('2025-01-31 23:59:59.500');

-- Poluotvoreni opseg za ceo januar 2025. godine
SELECT *
FROM timestamps
WHERE timestamp_value >= '2025-01-01'
  AND timestamp_value < '2025-02-01';

-- Rezultat poluotvorenog opsega za ceo januar 2025. godine
-- Napomena: Poluotvoreni opseg obuhvata sve timestampove u januaru, uključujući delove sekunde.
╭─────────────────────────╮
│     timestamp_value     │
╞═════════════════════════╡
│ 2025-01-01 00:00:00     │
│ 2025-01-15 12:30:00     │
│ 2025-01-31 23:59:59     │
│ 2025-01-31 23:59:59.500 │
╰─────────────────────────╯
```

Tako je početak januara uključen, a početak februara isključen; time se obuhvataju i sve moguće sekunde i delovi sekunde tokom januara. Pretpostavka je da su tekstualne vrednosti sačuvane u doslednom, sortirljivom formatu i vremenskoj zoni.

Još primera sa rezultatima nalaze se u [lekciji o tekstualnim i vremenskim opsezima](../04_some_sqlite_operators/01_sqlite_BETWEEN_operator.md#datumi-i-vremena).

---

## Pitanje: Koliko je važno učiti indeksiranje u SQLite-u ako mi je cilj PostgreSQL?

Indeksiranje je važan, prenosiv koncept relacionih baza, a ne samo SQLite specifičnost. U SQLite-u treba praktično da razumeš šta indeks radi, kako može pomoći filtriranju, spajanju i opsezima, zašto planer ponekad ipak izabere `SCAN`, i kako indeksi povećavaju prostor i usporavaju upise. Nauči i osnove `CREATE INDEX`, `DROP INDEX`, `EXPLAIN QUERY PLAN`, kao i zašto su redosled kolona u složenom indeksu i funkcije nad kolonama bitni.

Ne moraš pamtiti SQLite-ove interne strukture, detalje implementacije B-tree-a ni svaki tekstualni oblik plana. Kada pređeš na PostgreSQL, iste osnovne ideje proveri njegovim alatima i pravilima: `EXPLAIN`, `EXPLAIN (ANALYZE, BUFFERS)`, statistike planera i indekse poput B-tree, GIN, GiST i BRIN. Detalji sintakse i ponašanja nisu uvek isti.

Pripremljena je posebna, kasnija lekcija [05 — Indeksi i `EXPLAIN QUERY PLAN`](../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md), koja uključuje i poređenje sa PostgreSQL-om. Plan učenja postavlja tu oblast nakon starog dela kursa, pa trenutna napomena u BETWEEN lekciji služi kao uvod, a ne kao razlog da sada prekidaš ponavljanje.

---

## Pitanje: Gde se nalazi baza `chinook_postgresql_practice`?

`chinook_postgresql_practice` nije SQLite-style fajl poput `chinook_practice.db` koji možeš da pronađeš u projektu ili otvoriš direktno iz file explorera. To je ime PostgreSQL baze kojom upravlja server. PostgreSQL klaster je pokrenuta instanca servera koja može da sadrži više baza; u ovom lokalnom okruženju baza Chinook postoji u klasteru PostgreSQL 19 koji sluša na portu `5433`.

Putanja za povezivanje razdvaja tri stvari: `-h /var/run/postgresql` navodi lokaciju lokalnog Unix socketa, `-p 5433` bira PostgreSQL instancu/klaster, a `-d chinook_postgresql_practice` bira bazu unutar tog klastera. `psql` je klijentski program koji se povezuje sa serverom; nije ni server ni baza.

```bash
psql -h /var/run/postgresql -p 5433 -d chinook_postgresql_practice
```

Kada se povežeš, ove komande proveravaju konekciju i objekte u bazi:

```sql
\conninfo
\dt
SELECT current_database(), current_setting('port');
```

U ovom okruženju postojanje baze provereno je i preko kataloga PostgreSQL servera:

```bash
psql -h /var/run/postgresql -p 5433 -d postgres \
  -c "SELECT datname FROM pg_database WHERE datname = 'chinook_postgresql_practice';"
```

Upit je vratio `chinook_postgresql_practice`, pa baza zaista postoji na serveru. Folderi u repozitorijumu imaju druge uloge: `fast-api-course-my-work/postgresql_for_beginners/chinook/` sadrži README, ERD, `schema.sql` i `import_data.py` za opis i pripremu baze; `sqlalchemy_postgresql_chinook/db/` sadrži Python kod za konekciju i sesije; `sqlalchemy_postgresql_chinook/playground/` sadrži izvršne primere. Detalji za Chinook bazu su u [README-ju PostgreSQL Chinook foldera](../../postgresql_for_beginners/chinook/README.md), a konekcija SQLAlchemy-ja u [database.py](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/db/database.py).

Fizičke fajlove PostgreSQL čuva i organizuje u svom direktorijumu podataka, a ne kao jedan `.db` fajl u repozitorijumu. Administrator ili nalog sa dozvolom `pg_read_all_settings` može da proveri putanju do direktorijuma celog klastera komandom `SHOW data_directory;`. U ovoj proveri server nije dozvolio trenutnom nalogu da pročita tu postavku. Za vežbanje ti fizička putanja nije potrebna; nemoj ručno menjati niti brisati PostgreSQL-ove interne fajlove.
