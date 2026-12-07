# 03 — Skupovne operacije: `UNION`, `INTERSECT` i `EXCEPT`

## Cilj lekcije

Skupovne operacije kombinuju rezultatne redove dva ili više `SELECT` upita. One ih slažu **vertikalno**: svaki upit daje redove istog oblika, a operacija određuje koji redovi ostaju. To se razlikuje od `JOIN`-a, koji povezuje kolone na osnovu odnosa između redova.

U ovoj etapi naučićeš:

- šta rade `UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT`;
- kako se duplikati određuju nad celim redom;
- zašto rezultat mora imati usklađene kolone;
- koje razlike postoje između SQLite-a i PostgreSQL-a u podržanim varijantama, redosledu operatora i tipovima;
- kako iste operacije izgledaju u SQLAlchemy 2.0.

Primeri nad Chinook bazom provereni su u SQLite-u 3.54.1 i PostgreSQL-u 19.0. Za trenutnu lokalnu kopiju upita nad `customers` i `employees`, broj redova je bio 24 za `UNION`, 67 za `UNION ALL`, 1 za `INTERSECT` i 23 za `EXCEPT`.

## 1. Mentalni model: usklađeni rezultati jedan ispod drugog

Osnovni oblik je:

```sql
SELECT izraz_1, izraz_2
FROM izvor_1

UNION | UNION ALL | INTERSECT | EXCEPT

SELECT izraz_1, izraz_2
FROM izvor_2;
```

Operator se primenjuje na **cele rezultatne redove**, a ne samo na prvu kolonu. Ako upit vraća `(country, city)`, redovi se porede po obe vrednosti. Isti grad u različitim državama zato može predstavljati dva različita reda.

| Operator    | Značenje                                           | Podrazumevano ponašanje prema duplikatima |
| ----------- | -------------------------------------------------- | ----------------------------------------- |
| `UNION`     | Redovi koji se pojave u levom ili desnom rezultatu | Uklanja duple cele redove                 |
| `UNION ALL` | Svi redovi iz oba rezultata                        | Čuva sva pojavljivanja                    |
| `INTERSECT` | Redovi koji se pojave u oba rezultata              | Vraća različite cele redove               |
| `EXCEPT`    | Redovi iz levog rezultata koji nisu u desnom       | Vraća različite cele redove               |

`UNION ALL` je izuzetak po tome što namerno čuva multiplicitet redova. Druga tri operatora bez `ALL` uklanjaju ponovljene cele redove u rezultatu.

## 2. Kolone moraju biti usklađene

Svaki `SELECT` sa obe strane operatora mora da vrati isti broj kolona, istim redosledom. Poređenje se radi **po poziciji**, ne po nazivu ili aliasu. Kolone treba da imaju isto značenje; u PostgreSQL-u njihovi tipovi moraju biti kompatibilni ili moći da se prevedu u zajednički tip.

```sql
-- Ispravno: obe strane vraćaju po jednu kolonu istog značenja.
SELECT Country AS country
FROM customers

UNION

SELECT Country
FROM employees
ORDER BY country;
```

U ovom primeru `Country` je naziv kolone u SQLite Chinook šemi. PostgreSQL Chinook šema koristi `country`; zato ne stavljamo navodnike oko `Country` — PostgreSQL nequoted identifikator pretvara u mala slova, dok SQLite prepoznaje ime kolone bez obzira na veličinu slova. U oba sistema prva izlazna kolona se u rezultatu zove `country`, prema aliasu u prvom `SELECT`-u.

Ovaj upit nije ispravan jer vraća različit broj kolona:

```sql
SELECT Country, City
FROM customers

UNION

SELECT Country
FROM employees;
```

Dodavanje ili uklanjanje kolone nije samo sintaksna popravka: proveri da li kolone na istim pozicijama i dalje predstavljaju istu vrstu podatka. Nazivi `Country` i `City` nisu važni za uparivanje; važna je njihova pozicija i značenje.

## 3. `UNION` i `UNION ALL`

### `UNION` uklanja ponovljene cele redove

Koje se različite države pojavljuju među kupcima ili zaposlenima?

```sql
SELECT Country AS country
FROM customers

UNION

SELECT Country
FROM employees
ORDER BY country;
```

Ako se `USA` pojavi u obe tabele, u rezultatu `UNION` postoji samo jedan red `USA`. Isto važi za duplikate unutar jedne tabele.

### `UNION ALL` čuva svako pojavljivanje

```sql
SELECT Country AS country
FROM customers

UNION ALL

SELECT Country
FROM employees
ORDER BY country;
```

Ovde se čuva svako pojavljivanje države iz obe tabele. U lokalnoj Chinook kopiji prethodni upit vraća 67 redova, a `UNION` vraća 24 različite vrednosti. `UNION ALL` često izbegava dodatni posao uklanjanja duplikata, ali nije korisno tvrditi da je u svakom upitu bezuslovno brži: prvo izaberi operator koji odgovara značenju podataka.

### Duplikat znači isti ceo red

Ako uključiš i oznaku izvora, redovi iz različitih izvora više nisu isti:

```sql
SELECT 'customer' AS source, Country AS country
FROM customers

UNION

SELECT 'employee', Country
FROM employees
ORDER BY source, country;
```

Red `('customer', 'USA')` razlikuje se od `('employee', 'USA')`, pa `UNION` ne uklanja jedan zbog drugog. I dalje uklanja ponovljeni par `(source, country)` ako se isti par više puta pojavi u istom izvoru. Uvek proveri sve izabrane kolone kada odlučuješ da li će dva reda biti duplikati.

## 4. `INTERSECT` i `EXCEPT`

### `INTERSECT`: redovi prisutni u oba rezultata

Koje se države pojavljuju i među kupcima i među zaposlenima?

```sql
SELECT Country AS country
FROM customers

INTERSECT

SELECT Country
FROM employees
ORDER BY country;
```

U lokalnoj Chinook kopiji zajednička je jedna država: `USA`. `INTERSECT` podrazumevano vraća različite cele redove, pa više kupaca iz iste države ne pravi ponovljene redove u rezultatu.

### `EXCEPT`: redovi iz levog rezultata, osim onih iz desnog

Koje se države pojavljuju među kupcima, ali ne i među zaposlenima?

```sql
SELECT Country AS country
FROM customers

EXCEPT

SELECT Country
FROM employees
ORDER BY country;
```

U lokalnoj Chinook kopiji rezultat sadrži 23 različite države. Smer je važan:

```sql
SELECT Country FROM customers
EXCEPT
SELECT Country FROM employees;
```

nije isto što i:

```sql
SELECT Country FROM employees
EXCEPT
SELECT Country FROM customers;
```

Prvi upit kreće od država kupaca i oduzima države zaposlenih; drugi kreće od država zaposlenih i oduzima države kupaca.

> **Važno:** ovi primeri porede različite vrednosti kolone `Country`, a ne pojedinačne kupce ili zaposlene. Ako treba da pronađeš konkretne kupce za koje ne postoji povezani red, koristi obrazac `NOT EXISTS` ili odgovarajući anti-join. `EXCEPT` nad imenima ili državama nije zamena za proveru postojanja reda po ključu.

## 5. Duplikati, `ALL` i razlike u podršci

Kada se isti red ponovi više puta, varijante sa `ALL` obrađuju broj pojavljivanja:

| Isti red se pojavljuje | Levo | Desno | Bez `ALL` | Sa `ALL` u PostgreSQL-u |
| ---------------------- | ---: | ----: | --------: | ----------------------: |
| `UNION`                |    3 |     2 |     1 red |   `UNION ALL`: 5 redova |
| `INTERSECT`            |    3 |     2 |     1 red | `INTERSECT ALL`: 2 reda |
| `EXCEPT`               |    3 |     2 |  0 redova |     `EXCEPT ALL`: 1 red |

Za jedan konkretan red, `INTERSECT ALL` zadržava manji broj njegovih pojavljivanja sa obe strane, a `EXCEPT ALL` oduzima broj desnih pojavljivanja od levih, ali ne ispod nule.

| Sistem     | Podržane varijante                                                         |
| ---------- | -------------------------------------------------------------------------- |
| SQLite     | `UNION`, `UNION ALL`, `INTERSECT`, `EXCEPT`                                |
| PostgreSQL | `UNION`, `UNION ALL`, `INTERSECT`, `INTERSECT ALL`, `EXCEPT`, `EXCEPT ALL` |

Dakle, `INTERSECT ALL` i `EXCEPT ALL` nisu prenosivi na SQLite. U SQLite-u `INTERSECT` i `EXCEPT` uvek vraćaju različite cele redove. Za zajednički SQL koristi samo varijante koje podržavaju oba sistema.

### `NULL` u skupovnim operacijama

Pri uklanjanju duplikata u rezultatima `UNION`, `INTERSECT` i `EXCEPT`, dva `NULL`-a tretiraju se kao iste vrednosti za potrebe ove operacije. To **ne** znači da običan izraz `NULL = NULL` postaje tačan; pravila poređenja u `WHERE` uslovima ostaju drugačija.

```sql
SELECT NULL AS value
UNION
SELECT NULL;
```

Ovaj upit vraća jedan red u oba sistema. Kada je tip kolone bitan — naročito u PostgreSQL-u — možeš tipizirati `NULL` eksplicitnim `CAST(NULL AS INTEGER)` ili drugim željenim tipom.

## 6. Redosled operatora može promeniti rezultat

U SQLite-u se višedelni compound `SELECT` grupiše sleva nadesno: svi operatori imaju isti prioritet. U PostgreSQL-u se `INTERSECT` izvršava pre `UNION` i `EXCEPT`; `UNION` i `EXCEPT` se zatim grupišu sleva nadesno.

Sledeći upit je namerno izabran zato što sistemi mogu vratiti različite rezultate:

```sql
SELECT 1 AS value

UNION

SELECT 2

INTERSECT

SELECT 2
ORDER BY value;
```

- **SQLite:** čita se kao `(1 UNION 2) INTERSECT 2`, pa rezultat sadrži samo `2`.
- **PostgreSQL:** čita se kao `1 UNION (2 INTERSECT 2)`, pa rezultat sadrži `1` i `2`.

Nemoj se oslanjati na implicitni prioritet kada kombinuješ različite set operatore. Izdvoji međurezultat u CTE ili podupit, kao u primeru koji u oba sistema prvo napravi uniju, a zatim presek:

```sql
WITH union_step(value) AS (
    SELECT 1
    UNION
    SELECT 2
)
SELECT value
FROM union_step
INTERSECT
SELECT 2
ORDER BY value;
```

Tako je nameravano grupisanje vidljivo u samom upitu. CTE je posebno koristan kada logika ima više koraka ili treba da je objasniš drugoj osobi.

## 7. Tipovi rezultata nisu jednaki u SQLite-u i PostgreSQL-u

Broj kolona mora da se poklopi u oba sistema, ali se pravila za tipove razlikuju. SQLite prihvata vrednosti različitih skladišnih klasa u istoj izlaznoj koloni i pri poređenju redova u compound `SELECT`-u ne primenjuje transformacije afiniteta.

```sql
SELECT value, typeof(value) AS storage_class
FROM (
    SELECT 1 AS value
    UNION
    SELECT '1'
)
ORDER BY storage_class;
```

U SQLite-u ovaj primer vraća dva reda: integer `1` i tekst `'1'`.

PostgreSQL za svaku izlaznu kolonu razrešava zajednički tip:

```sql
SELECT value, pg_typeof(value) AS resolved_type
FROM (
    SELECT 1 AS value
    UNION
    SELECT '1'
) AS combined;
```

Ovde se PostgreSQL-ov literal `'1'`, koji još nema određen tip pre konteksta upita, može pretvoriti u `integer`. Rezultat je zato jedan red sa vrednošću `1` tipa `integer`.

Nemoj iz ovog primera zaključiti da PostgreSQL automatski pretvara bilo koju `text` kolonu u broj. Ako su tipovi stvarnih kolona različiti i ne postoji odgovarajući zajednički tip, PostgreSQL će prijaviti grešku. Kada je tip važan, napiši nameru eksplicitno:

```sql
SELECT CAST(1 AS TEXT) AS value
UNION
SELECT CAST('1' AS TEXT)
ORDER BY value;
```

Ova verzija vraća tekstualnu vrednost u oba sistema. Praktično pravilo je: **uskladi značenje i tipove izlaznih kolona, a za nejasne literale ili `NULL` koristi eksplicitan `CAST`**.

## 8. `ORDER BY`, `LIMIT` i redosled rezultata

Bez završnog `ORDER BY`, nijedan set operator ne garantuje redosled redova. Ako želiš uređeni spojeni rezultat, stavi `ORDER BY` posle poslednjeg `SELECT`-a:

```sql
SELECT Country AS country FROM customers
UNION
SELECT Country FROM employees
ORDER BY country
LIMIT 10;
```

`ORDER BY` i `LIMIT` na ovom mestu važe za ceo kombinovani rezultat, a ne samo za poslednji `SELECT`. U SQLite-u pojedinačni `SELECT` delovi compound upita ne smeju da imaju sopstveni `ORDER BY` ili `LIMIT`. PostgreSQL može prihvatiti takav deo u zagradama, ali za prenosiv upit izdvoji svaki izvor u CTE ili podupit, pa tek onda kombinuju rezultate.

## 9. Skupovne operacije nisu `JOIN`

- `UNION` i ostale skupovne operacije stavljaju usklađene rezultatne redove jedan ispod drugog.
- `JOIN` povezuje kolone redova koji ispunjavaju uslov spajanja.
- `UNION` može ukloniti duplikate celih redova; `JOIN` ih ne uklanja automatski.
- `INTERSECT` može da vrati zajedničke projekcije redova, dok `EXISTS` proverava da li odgovarajući red postoji.
- `EXCEPT` poredi projektovane cele redove; `NOT EXISTS` je često jasniji kada tražiš redove po ključu ili vezi.

Izaberi operaciju prema pitanju koje postavljaš. Za „prikaži vrednosti iz ova dva izvora“ razmotri `UNION` ili `UNION ALL`; za „pronađi redove prisutne u oba rezultata“ razmotri `INTERSECT`; za „iz levog rezultata izbaci redove koji su i u desnom“ razmotri `EXCEPT`.

## 10. Veza sa CTE-jem i rekurzivnim upitom

U prethodnoj etapi `UNION ALL` je spajao početni red sa redovima koje proizvodi rekurzivni deo. Ovde vidiš šta taj operator znači sam po sebi: spaja rezultate i čuva ponovljene redove. On **ne** pokreće rekurziju — nju pravi rekurzivni CTE koji čita svoj prethodni rezultat.

Obični CTE-jevi su takođe koristan način da jasno izraziš željeno grupisanje više set operatora, umesto da zavisiš od različitog prioriteta SQLite-a i PostgreSQL-a.

## 11. Veza sa SQLAlchemy 2.0

SQLAlchemy Core nudi `union()`, `union_all()`, `intersect()` i `except_()` za kombinovanje `Select` iskaza. U sledećem primeru `table()` i `column()` služe kao lagani opisi tabela samo za prikaz načina sastavljanja upita; u projektu koristi stvarne `Table` objekte ili ORM modele.

```python
from sqlalchemy import column, except_, intersect, select, table, union, union_all
from sqlalchemy.dialects import postgresql, sqlite

customers = table("customers", column("country"))
employees = table("employees", column("country"))

customer_countries = select(customers.c.country.label("country"))
employee_countries = select(employees.c.country.label("country"))

unique_countries = union(
    customer_countries,
    employee_countries,
).order_by("country")

all_country_rows = union_all(
    customer_countries,
    employee_countries,
)

countries_in_both = intersect(
    customer_countries,
    employee_countries,
)

customer_only_countries = except_(
    customer_countries,
    employee_countries,
)

print(unique_countries.compile(dialect=sqlite.dialect()))
print(unique_countries.compile(dialect=postgresql.dialect()))
```

Pokreni upit preko konekcije ili sesije koja koristi odgovarajući engine. SQLAlchemy sastavlja SQL, ali baza i dalje određuje tipove, podržane varijante, uklanjanje duplikata i redosled operatora. SQLAlchemy ima i izraze za `INTERSECT ALL` i `EXCEPT ALL`, ali oni ne čine te PostgreSQL mogućnosti dostupnim u SQLite-u.

## 12. Šta savladati, a šta je dovoljno praktično razumeti

**Temeljno savladaj:**

- `UNION` uklanja duplikate, a `UNION ALL` ih čuva;
- `INTERSECT` bira zajedničke cele redove, a `EXCEPT` redove samo sa leve strane;
- uparivanje se radi po poziciji i nad celim redom;
- završni `ORDER BY` određuje redosled celog rezultata;
- SQLite i PostgreSQL različito grupišu pomešane set operatore;
- tipove treba uskladiti, a po potrebi eksplicitno pretvoriti pomoću `CAST`.

**Dovoljno je praktično razumeti:**

- PostgreSQL nudi `INTERSECT ALL` i `EXCEPT ALL`, dok ih SQLite ne podržava;
- SQLite ne primenjuje afinitet tipova tokom poređenja redova u compound `SELECT`-u;
- interni algoritmi za sortiranje, hashiranje ili uklanjanje duplikata zavise od sistema i plana izvršavanja — nije potrebno da ih sada pamtiš.

## Samostalna provera

1. Za Chinook upite iz primera predvidi broj redova za `UNION` i `UNION ALL`, a zatim proveri rezultat. Zašto se brojevi razlikuju?
2. Ako dodaš kolonu `source` sa vrednostima `'customer'` i `'employee'`, da li će `UNION` i dalje ukloniti ponovljenu državu preko izvora? Zašto?
3. Koji redovi ostaju posle `customers EXCEPT employees`, a zašto je obrtanje strana drugo pitanje?
4. Predvidi rezultat upita sa `UNION` pa `INTERSECT` u SQLite-u i PostgreSQL-u pre nego što ga pokreneš.
5. Zašto upit `SELECT 1 UNION SELECT '1'` daje različit rezultat u SQLite-u i PostgreSQL-u? Kako `CAST` čini nameru jasnijom?
6. Koje varijante iz ove lekcije možeš bez izmene da koristiš i u SQLite-u i u PostgreSQL-u?

## Povezani materijali i dokumentacija

- [Etapa 2 — CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md)
- [SQLite lekcija o `UNION`, `INTERSECT` i `EXCEPT`](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md)
- [SQLite transkript za ovu lekciju](../sqlite_for_beginners/transcripts/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT_transcript.txt)
- [Kursni SQL primer za skupovne operacije](<../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/22_set_operators.sql>)
- [SQLite dokumentacija: compound `SELECT`](https://www.sqlite.org/lang_select.html#compound_select_statements)
- [PostgreSQL 19 dokumentacija: kombinovanje upita](https://www.postgresql.org/docs/19/queries-union.html)
- [PostgreSQL 19 dokumentacija: razrešavanje tipova za `UNION`](https://www.postgresql.org/docs/19/typeconv-union-case.html)
- [SQLAlchemy 2.0 dokumentacija: set-operation izrazi](https://docs.sqlalchemy.org/en/20/core/selectable.html#selectable-foundational-constructors)

Sledeća je [Etapa 4 — spajanje tekstualnih vrednosti](./README.md#etapa-4--spajanje-tekstualnih-vrednosti), u kojoj ćemo uporediti `||`, `concat()` i `concat_ws()` i njihovo ponašanje sa `NULL` vrednostima.
