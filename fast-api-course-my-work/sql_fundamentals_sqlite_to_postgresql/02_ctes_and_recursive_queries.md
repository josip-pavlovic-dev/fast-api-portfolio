# 02 — CTE-jevi i rekurzivni upiti

## Cilj lekcije

Prethodna lekcija je pokazala kako `WITH` uvodi imenovani međukorak i dala kratak rekurzivni primer. Ovde proširujemo tu osnovu: pravićemo više povezanih CTE-jeva, razložićemo rekurziju na početni i ponavljajući deo, zaustaviti je uslovom i pogledati kako se ciklusi i materijalizacija razlikuju između SQLite-a i PostgreSQL-a.

Primeri su usmereni na čitanje podataka. SQL izrazi za niz brojeva i graf rade u oba sistema; Chinook hijerarhija koristi isto značenje, ali različite nazive kolona u dve šeme. Primeri su provereni sa SQLite 3.54.1 i PostgreSQL 19.0.

## 1. Običan CTE: imenovan korak upita

Običan CTE je upit sa imenom koje važi unutar jedne SQL naredbe. Može da izdvoji deo dužeg upita kako bi glavni upit bio lakši za čitanje. CTE nije trajna tabela niti pogled i ne ostaje dostupan nakon završetka naredbe.

```sql
WITH sample_numbers(n) AS (
    VALUES (3), (1), (3), (2)
),
distinct_numbers AS (
    SELECT DISTINCT n
    FROM sample_numbers
),
summary AS (
    SELECT
        COUNT(*) AS distinct_count,
        MIN(n) AS minimum,
        MAX(n) AS maximum
    FROM distinct_numbers
)
SELECT distinct_count, minimum, maximum
FROM summary;
```

Ovaj upit radi i u SQLite-u i u PostgreSQL-u. `sample_numbers` sadrži četiri ulazna reda, uključujući duplikat broja 3. `distinct_numbers` uklanja duplikate, a `summary` izračunava tri vrednosti nad preostala tri reda.

| distinct_count | minimum | maximum |
| -------------: | ------: | ------: |
|              3 |       1 |       3 |

### Kako se čita više CTE-jeva

- Jedna naredba može da ima više CTE definicija iza jednog `WITH`.
- CTE-jevi se razdvajaju zarezima, a ne tačkom-zarezom.
- Kasniji CTE može da koristi ranije definisan CTE; završni upit može da koristi sve vidljive korake.
- Naziv kolone može se navesti u listi posle imena CTE-ja, kao `sample_numbers(n)`. To je posebno korisno u rekurzivnim upitima, jer je tada važno da uloge i redosled izlaznih kolona budu jasni.
- Završni `SELECT` čita CTE-jeve kao izvore redova. Ako rezultat treba da ima pouzdan redosled, dodaj `ORDER BY` u završni upit.

CTE je prvenstveno alat za organizovanje logike, ne obećanje ubrzanja. Upit često može da se napiše i kao podupit, a optimizator bira plan izvršavanja. Za performanse koristi `EXPLAIN` odgovarajućeg sistema umesto da pretpostaviš da je CTE brži.

## 2. Rekurzivni CTE: početni red i naredni koraci

Rekurzivni CTE je koristan kada se sledeći redovi pronalaze na osnovu redova koje je upit već pronašao — na primer kod hijerarhije zaposlenih ili kategorija. Njegova uobičajena struktura je:

```sql
WITH RECURSIVE ime(kolone) AS (
    pocetni_upit

    UNION ALL

    rekurzivni_upit
)
SELECT ...
FROM ime;
```

Ima dva glavna dela:

1. **Početni deo** (_anchor_) daje početni red ili redove. U hijerarhiji su to često koreni, odnosno redovi bez roditelja.
2. **Rekurzivni deo** čita CTE i traži sledeći nivo u odnosu na redove pronađene prethodnim korakom.

Broj i redosled kolona u oba dela moraju da se poklapaju. Tipovi izraza takođe moraju biti spojivi; PostgreSQL je stroži u određivanju tipa nego SQLite, pa kod složenijih izraza ponekad treba eksplicitni `CAST`.

### Niz brojeva od 1 do 5

```sql
WITH RECURSIVE numbers(n) AS (
    VALUES (1)

    UNION ALL

    SELECT n + 1
    FROM numbers
    WHERE n < 5
)
SELECT n
FROM numbers
ORDER BY n;
```

Kratak trag izvršavanja:

|   Korak | Redovi koje daje deo koji se izvršava                              |
| ------: | ------------------------------------------------------------------ |
| Početni | `1`                                                                |
|       1 | `1` daje `2`                                                       |
|       2 | `2` daje `3`                                                       |
|       3 | `3` daje `4`                                                       |
|       4 | `4` daje `5`                                                       |
|       5 | `5` ne daje novi red jer `5 < 5` nije tačno; rekurzija se završava |

Završni rezultat sadrži `1`, `2`, `3`, `4` i `5`. Uslov zaustavljanja nije ukras: bez uslova koji na kraju prestane da proizvodi redove, rekurzija može da traje predugo ili da se ne završi.

### Zašto je `RECURSIVE` napisan posle `WITH`?

PostgreSQL zahteva `WITH RECURSIVE` kada CTE poziva samog sebe. SQLite dopušta da se ta ključna reč izostavi u nekim rekurzivnim upitima, ali je uvek pišemo radi prenosivosti. Dodavanje `RECURSIVE` ne pretvara svaki CTE u rekurzivni: u istoj `WITH RECURSIVE` naredbi mogu stajati i obični CTE-jevi.

`UNION ALL` spaja početni i rekurzivni deo i zadržava ponovljene redove. **On sam ne ponavlja upit.** Rekurziju pravi to što rekurzivni deo čita CTE koji upravo definišemo.

## 3. Primer nad Chinook hijerarhijom zaposlenih

Tabela `employees` ima samo-referentnu vezu: zaposleni mogu imati nadređenog zaposlenog. Počinjemo od reda čiji je `ReportsTo` / `reports_to` `NULL`, zatim spajamo svakog pronađenog zaposlenog sa njegovim neposrednim podređenima.

### SQLite

```sql
WITH RECURSIVE employee_tree(employee_id, reports_to, full_name, depth) AS (
    SELECT
        EmployeeId,
        ReportsTo,
        FirstName || ' ' || LastName,
        0
    FROM employees
    WHERE ReportsTo IS NULL

    UNION ALL

    SELECT
        e.EmployeeId,
        e.ReportsTo,
        e.FirstName || ' ' || e.LastName,
        tree.depth + 1
    FROM employees AS e
    JOIN employee_tree AS tree
        ON e.ReportsTo = tree.employee_id
)
SELECT employee_id, reports_to, full_name, depth
FROM employee_tree
ORDER BY depth, employee_id;
```

### PostgreSQL

```sql
WITH RECURSIVE employee_tree(employee_id, reports_to, full_name, depth) AS (
    SELECT
        employee_id,
        reports_to,
        first_name || ' ' || last_name,
        0
    FROM employees
    WHERE reports_to IS NULL

    UNION ALL

    SELECT
        e.employee_id,
        e.reports_to,
        e.first_name || ' ' || e.last_name,
        tree.depth + 1
    FROM employees AS e
    JOIN employee_tree AS tree
        ON e.reports_to = tree.employee_id
)
SELECT employee_id, reports_to, full_name, depth
FROM employee_tree
ORDER BY depth, employee_id;
```

Oba upita vraćaju istih osam zaposlenih iz pripremljenih Chinook baza: 1 na nivou `0`, 2 na nivou `1` i 5 na nivou `2`.

| Deo upita                        | Šta radi                                                                                       |
| -------------------------------- | ---------------------------------------------------------------------------------------------- |
| Početni `SELECT`                 | Pronalazi koren hijerarhije i postavlja mu dubinu `0`.                                         |
| `JOIN employee_tree`             | Koristi već pronađenog zaposlenog kao roditelja sledećih redova.                               |
| `e.ReportsTo = tree.employee_id` | Povezuje strani ključ deteta sa ID-jem roditelja. Obrnut smer veze bi davao pogrešan obilazak. |
| `tree.depth + 1`                 | Uvećava dubinu pri svakom koraku.                                                              |
| Završni `ORDER BY`               | Uređuje prikazani rezultat; bez njega SQL ne garantuje redosled.                               |

Razlika u SQL-u iznad dolazi iz šeme, ne iz načina na koji radi `WITH`: SQLite Chinook zadržava nazive poput `EmployeeId`, dok PostgreSQL šema koristi `employee_id`. Nequoted nazivi kolona u PostgreSQL-u su mala slova; ovde zato koristimo stvarne nazive iz svake baze.

Ovaj primer polazi od toga da podaci čine acikličnu hijerarhiju. Sam strani ključ ne sprečava da zaposleni posredno ili neposredno postane sopstveni nadređeni. Za podatke koji mogu sadržati cikluse dodaj proveru posećenih čvorova, kao u sledećem primeru.

## 4. `UNION ALL`, ponovljeni redovi i zaustavljanje

Rekurzivni deo može da proizvede ponovljene redove, posebno kada se prolazi kroz graf sa više putanja do istog čvora.

- `UNION ALL` zadržava sve redove; često je najjednostavniji izbor za stablo čiji su čvorovi dosegljivi jednom.
- `UNION` uklanja duplikate celih redova. To može zaustaviti ponavljanje ako se isti red ponovi, ali ne proverava „da li je ID već viđen” odvojeno od ostalih kolona.
- Ako svaki obilazak ciklusa uvećava `depth` ili menja `path`, ceo red je svaki put drugačiji. Zato zamena `UNION ALL` sa `UNION` nije opšta zaštita od ciklusa.
- Prirodni uslov zaustavljanja može biti da više nema dece. Za podatke u kojima su ciklusi mogući, koristi i eksplicitnu proveru ciklusa. Ograničenje maksimalne dubine može biti dodatna zaštita, ali može odseći ispravne duboke grane i samo po sebi ne dokazuje da nema ciklusa.

Detalje o `UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT` obrađuje **Etapa 3**; ovde je važno razumeti samo njihovu ulogu u rekurzivnom obrascu.

### Primer ciklusa sa malim grafom

U sledećim primerima postoje veze `1 → 2`, `2 → 3`, `3 → 1` i `3 → 4`. Veza od `3` nazad do `1` pravi ciklus. Upiti prijavljuju da je čvor `1` ponovo dosegnut, a zatim prekidaju širenje tog cikličnog puta.

#### SQLite: praćenje putanje tekstom

```sql
WITH RECURSIVE
edges(parent_id, child_id) AS (
    VALUES (1, 2), (2, 3), (3, 1), (3, 4)
),
walk(node_id, path, is_cycle) AS (
    VALUES (1, '|1|', 0)

    UNION ALL

    SELECT
        e.child_id,
        walk.path || e.child_id || '|',
        instr(walk.path, '|' || e.child_id || '|') > 0
    FROM edges AS e
    JOIN walk
        ON e.parent_id = walk.node_id
    WHERE walk.is_cycle = 0
)
SELECT node_id, path, is_cycle
FROM walk
ORDER BY path;
```

Razdjelnici `|` oko celobrojnih ID-jeva sprečavaju da se ID `1` pogrešno prepozna kao deo ID-ja `11`. Ovaj primer je namerno ograničen na celobrojne ključeve; za proizvoljne tekstualne ključeve treba bezbedno kodirati vrednosti pre nego što ih stavljaš u putanju.

#### PostgreSQL: `CYCLE`

PostgreSQL podržava `CYCLE` klauzulu koja prati posećene ključeve i dodaje oznaku ciklusa i putanju rezultatu CTE-ja:

```sql
WITH RECURSIVE
edges(parent_id, child_id) AS (
    VALUES (1, 2), (2, 3), (3, 1), (3, 4)
),
walk(node_id) AS (
    VALUES (1)

    UNION ALL

    SELECT e.child_id
    FROM edges AS e
    JOIN walk
        ON e.parent_id = walk.node_id
)
CYCLE node_id SET is_cycle USING path
SELECT node_id, is_cycle, path
FROM walk
ORDER BY path;
```

`CYCLE` je praktična PostgreSQL mogućnost, ali nije SQLite sintaksa. Za upit koji mora raditi u oba sistema, logiku praćenja putanje moraš izraziti na način koji oba podržavaju i proveriti kako su ključevi predstavljeni. PostgreSQL `CYCLE` oznaku prikazuje kao Boolean (`true`/`false`); SQLite poređenje u primeru daje `1`/`0`.

## 5. Izvršavanje, redosled rezultata i materijalizacija

Korisno je rekurziju zamišljati kao iterativan proces: početni deo stvara prve redove, a rekurzivni deo iz njih izvodi sledeće redove dok ne prestane da proizvodi nove. To je model za razumevanje, ne obećanje o tačnom fizičkom planu. PostgreSQL opisuje radne i međutabele; SQLite koristi model reda čekanja. Ne treba oslanjati logiku aplikacije na njihov interni red obilaska.

Redosled fizičkog obilaska nije isto što i redosled konačnog rezultata. Koristi spoljašnji `ORDER BY`, kao `ORDER BY depth, employee_id` u Chinook primeru, kada je potreban predvidiv prikaz. PostgreSQL ima i `SEARCH DEPTH FIRST` / `SEARCH BREADTH FIRST`; SQLite nema istu sintaksu, pa je za prenosivost jednostavnije eksplicitno izračunati kolonu za dubinu ili putanju i urediti završni rezultat.

Ni običan CTE ne znači nužno da baza napravi privremenu tabelu. Pravila optimizacije se razlikuju:

| Sistem     | Šta je dovoljno da zapamtiš                                                                                                                                                                                                                                                            |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| SQLite     | Bez posebne napomene optimizator bira strategiju. Od SQLite 3.35.0 postoje `AS MATERIALIZED` i `AS NOT MATERIALIZED` naznake. `NOT MATERIALIZED` ne zabranjuje apsolutno materijalizaciju; `MATERIALIZED` može da spreči neke optimizacije.                                            |
| PostgreSQL | Običan, bezbočni CTE koji se koristi jednom može biti spojen sa glavnim upitom; CTE koji se koristi više puta se podrazumevano često materijalizuje. `MATERIALIZED` i `NOT MATERIALIZED` mogu da utiču na izbor, ali pogrešan izbor može povećati računanje ili sprečiti optimizacije. |

Za sada nauči praktično pravilo: CTE pre svega poboljšava organizaciju upita; nemoj dodavati materializacione naznake zbog pretpostavke da će upit biti brži. Koristi ih tek kada imaš konkretan razlog i proveri plan izvršavanja u ciljnoj bazi.

### Još jedna razlika: `WITH` uz promene podataka

Ova lekcija koristi `SELECT` CTE-jeve. PostgreSQL dodatno podržava `INSERT`, `UPDATE`, `DELETE` ili `MERGE` kao naredbe unutar `WITH` CTE-ja, obično uz `RETURNING`. SQLite dopušta da `WITH` prethodi naredbi `INSERT`, `UPDATE` ili `DELETE`, ali telo samog CTE-ja je upit, a ne PostgreSQL-style DML izraz. Ne pretpostavljaj da se data-modifying CTE iz PostgreSQL primera može preneti u SQLite. To ćemo povezati sa `RETURNING` i transakcijama u kasnijim oblastima.

## 6. Povezivanje sa SQLAlchemy 2.0

SQLAlchemy Core pravi CTE pomoću `.cte()`. Za rekurzivni CTE postavlja se `recursive=True`, a rekurzivni deo se dodaje sa `.union_all()`:

```python
from sqlalchemy import literal, select

numbers = select(literal(1).label("n")).cte(
    "numbers",
    recursive=True,
)

recursive_part = (
    select((numbers.c.n + 1).label("n"))
    .where(numbers.c.n < 5)
)
numbers = numbers.union_all(recursive_part)

statement = select(numbers.c.n).order_by(numbers.c.n)
```

SQLite i PostgreSQL dijalekti generišu odgovarajući SQL, uključujući `WITH RECURSIVE`. `numbers.c.n` označava kolonu CTE-ja; `recursive_part` koristi tu kolonu da bi proizveo sledeći red. SQLAlchemy ne bira uslov zaustavljanja umesto tebe, ne sprečava cikluse u podacima i ne čini upit automatski prenosivim. Prvo razumi SQL oblik, pa zatim proveri iskaz nad engine-om za svaku bazu.

## 7. Šta savladati, a šta razumeti praktično

**Temeljno savladaj:**

- razliku između običnog i rekurzivnog CTE-ja;
- ulogu početnog i rekurzivnog dela;
- smer spoja roditelj–dete i poklapanje izlaznih kolona;
- uslov zaustavljanja i razlog za `WITH RECURSIVE`;
- razliku između `UNION ALL` i `UNION` u ovom obrascu;
- zašto ciklus ne rešavaš samo nasumičnom zamenom `UNION ALL` sa `UNION`;
- da redosled rezultata zahteva završni `ORDER BY`.

**Dovoljno je praktično razumeti:**

- SQLite red čekanja naspram PostgreSQL radnih tabela — ne moraš pamtiti unutrašnji algoritam izvršavanja;
- `MATERIALIZED` / `NOT MATERIALIZED` i `SEARCH` / `CYCLE` — znaj da postoje, da nisu iste mogućnosti u oba sistema i kada bi imao razlog da ih istražiš;
- razlike u SQLAlchemy generisanju — proveri stvarno emitovan SQL umesto da pretpostaviš da ORM uklanja razlike dijalekata.

### Samostalna provera

1. U primeru `numbers` promeni granicu sa `5` na `8`. Predvidi rezultat pre izvršavanja i objasni kada se rekurzija zaustavlja.
2. U Chinook primeru napiši naglas koji redovi su početni, kako se pronalazi sledeći nivo i zašto je uslov spoja baš `e.ReportsTo = tree.employee_id` u SQLite-u, odnosno odgovarajući `reports_to` spoj u PostgreSQL-u.
3. U primeru grafa objasni zašto se ponovo dobijeni čvor `1` označava kao ciklus i zašto se ta grana više ne širi.
4. Objasni zašto završni `ORDER BY` i ciklusna zaštita rešavaju različite probleme.
5. U SQLAlchemy primeru pronađi deo koji odgovara početnom upitu, a zatim deo koji odgovara rekurzivnom upitu.

## Povezani materijali i dokumentacija

- [Etapa 1 — struktura upita i uvod u `WITH`](./01_query_structure_and_cte_basics.md)
- [SQLite lekcija o CTE-jevima i rekurzivnim CTE-jevima](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md)
- [SQLite transkript za tu lekciju](../sqlite_for_beginners/transcripts/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs_transcript.txt)
- [Kursni SQL primer za CTE-jeve](<../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/21_ctes.sql>)
- [SQLite dokumentacija: `WITH` klauzula](https://www.sqlite.org/lang_with.html)
- [PostgreSQL 19 dokumentacija: `WITH` upiti](https://www.postgresql.org/docs/19/queries-with.html)
- [SQLAlchemy 2.0 dokumentacija: `Select.cte()`](https://docs.sqlalchemy.org/en/20/core/selectable.html#sqlalchemy.sql.expression.HasCTE.cte)

Sledeća je [Etapa 3 — skupovne operacije](./README.md#etapa-3--skupovne-operacije), u kojoj ćemo detaljno razdvojiti `UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT`.
