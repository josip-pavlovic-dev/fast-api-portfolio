# 01 — Kako čitati SQL upit i šta radi `WITH`

## Cilj lekcije

Ova lekcija objašnjava kako se delovi SQL upita uklapaju u jednu naredbu i zašto se ponekad pre `SELECT` pojavljuje `WITH`. Primeri koriste osnovnu sintaksu koja važi i u SQLite-u i u PostgreSQL-u. Detalji rekurzije, skupovnih operacija i razlika u tipovima slede u narednim etapama.

Za ponavljanje samog `SELECT`-a pogledaj i [SQLite lekciju iz oblasti 02](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md).

---

## 1. Jedan upit može imati više imenovanih koraka (CTE-jevi)

Osnovni upit može početi sa `SELECT`:

```sql
SELECT kolone_ili_izrazi
FROM izvor_redova
WHERE uslov
ORDER BY kriterijum;
```

Klauzule `FROM`, `WHERE` i `ORDER BY` nisu obavezne u svakom upitu. Na primer, `SELECT 2 + 3;` može da izračuna izraz bez čitanja tabele i u SQLite-u i u PostgreSQL-u.

Ako želiš da imenuješ jedan ili više pomoćnih upita, napišeš ih u `WITH` delu **pre glavnog upita**:

```sql
WITH ime_koraka AS (
    SELECT ...
)
SELECT ...
FROM ime_koraka;
```

`WITH` i završni `SELECT` nisu dve odvojene naredbe. Zajedno čine jednu SQL naredbu; završni `;` obično je označava u SQL skripti ili komandnom alatu. Upit unutar zagrada je definicija pomoćnog koraka, a spoljašnji upit ga koristi kao izvor redova. Ovakvi imenovani koraci poznati su kao **CTE-jevi** (_Common Table Expressions_).

---

## 2. Redosled pisanja i redosled razmišljanja

Klauzule se pišu u propisanom sintaksnom redosledu. Uobičajen oblik za čitanje podataka je:

```sql
WITH pomocni_korak AS (
    SELECT ...
)
SELECT ...
FROM ...
JOIN ... ON ...
WHERE ...
GROUP BY ...
HAVING ...
ORDER BY ...
LIMIT ...;
```

U ovom pregledu `WITH` i `JOIN` su primeri, a ne obavezni delovi svakog upita. Uglaste zagrade se često koriste u dokumentaciji da označe opcioni deo; nemoj ih unositi doslovno u SQL.

Za razumevanje rezultata korisno je zamišljati pojednostavljen **logički** tok:

1. `FROM` i `JOIN` odrede ulazne redove.
2. `WHERE` ukloni redove koji ne ispunjavaju uslov.
3. `GROUP BY` napravi grupe, a agregatni izrazi ih izračunaju.
4. `HAVING` ukloni grupe koje ne ispunjavaju uslov.
5. `SELECT` odredi izraze i kolone rezultata.
6. `ORDER BY` uredi rezultat, a `LIMIT` ograniči koliko redova se vrati.

Ovo je **model za razumevanje**, a ne obećanje da će baza fizički izvršiti operacije baš tim redom. Optimizator može izabrati drugačiji plan koji daje isti propisani rezultat. Takođe, `WITH` imenuje pomoćni upit; ne treba pretpostaviti da je svaki CTE prvo izračunat i sačuvan u fizičkoj privremenoj tabeli. Pravila materijalizacije zavise od sistema, verzije i upita.

---

## 3. Primer `WITH` iz lekcije o `BETWEEN`

Ovaj upit koristi male vrednosti koje su navedene direktno u SQL-u, zato mu nije potrebna postojeća tabela:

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

Logički rezultat oba izraza je isti u oba sistema. Prikaz Boolean vrednosti zavisi od klijenta: SQLite CLI prikazuje `FALSE/TRUE` kao `0/1`, a `psql` kao `f/t`.

| `v` | Rezultat oba izraza | SQLite CLI | `psql` |
| --: | ------------------- | ---------: | -----: |
| -12 | `FALSE`             |          0 |      f |
|  -7 | `TRUE`              |          1 |      t |
|   5 | `TRUE`              |          1 |      t |
|  10 | `TRUE`              |          1 |      t |

`BETWEEN` uključuje obe granice. Zbog toga su apsolutne vrednosti `5`, `7` i `10` unutar opsega od 5 do 10, dok je `12` izvan njega.

---

### Čitanje `WITH` dela

- `WITH` najavljuje **pomoćni upit**, odnosno **CTE** (_Common Table Expression_).
- `CTE` omogućava da se **složeni upiti razlože na manje, imenovane korake, što olakšava čitanje, razumevanje i održavanje SQL koda.** Svaki `CTE` je definisan **unutar jedne `SQL` naredbe** i postoji samo tokom njenog izvršavanja, što ga **razlikuje od trajnih tabela.**

- U praksi, `CTE`-jevi se često koriste za **organizovanje složenih upita, kreiranje privremenih skupova podataka i implementaciju rekurzivnih upita bez potrebe za stvaranjem trajnih tabela.**

- `sample` je **ime** tog `CTE`-ja. Možeš ga zamisliti kao **izvor redova koji je dostupan glavnom upitu.** Ovo ime je **lokalno** za tu `SQL` naredbu i **ne postoji van nje.**

- `(v)` daje ime jedinoj izlaznoj koloni `CTE`-ja. Ovo ime se koristi u spoljašnjem `SELECT` delu za referenciranje te kolone.

- `AS (...)` sadrži **upit koji definiše redove `CTE`-ja.**
- `VALUES (-12), (-7), (5), (10)` pravi četiri reda sa po jednom vrednošću. Svaki par zagrada predstavlja jedan red.
- Spoljašnji `SELECT` čita CTE preko `FROM sample`, baš kao što bi čitao tabelu.
- `AS preko_between` i `AS preko_dva_poredjenja` daju **imena kolonama rezultata.** Ne menjaju nazive kolona u bazi.
- `ORDER BY v` izričito **određuje redosled prikazanih redova.** Bez njega, redosled može biti **proizvoljan i zavisi od implementacije baze podataka.**

Naziv `sample` nije Python promenljiva niti trajna tabela. Python analogija može pomoći: oba naziva olakšavaju pozivanje na međukorak. Ali CTE je definisan **unutar jedne SQL naredbe**, predstavlja skup redova, a ne Python objekat; nakon završetka naredbe njegovo ime više nije dostupno.

`VALUES` je zgodan za **kratke, samostalne primere i probne skupove podataka**.

U ovom primeru koristi se samo **jedna vrsta vrednosti** — celi brojevi (`INTEGER`) — pa ne ulazimo još u **razlike u tipizaciji između `SQLite`-a i `PostgreSQL`-a.** Naprednije primere sa različitim tipovima i konverzijama ostavljamo za kasnije etape.

---

## 4. Prvi pogled na `WITH RECURSIVE` i `UNION ALL`

**Rekurzivni `CTE` je pomoćni upit koji se poziva na sopstveni rezultat unutar iste `SQL` naredbe sa početnim (_anchor_) i rekurzivnim delom.** Početni deo definiše osnovni skup redova, dok rekurzivni deo generiše nove redove na osnovu prethodnih. Sledeći primer broji od 1 do 3:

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

Ovo je samo pregled. Početni i rekurzivni deo, uslov zaustavljanja i ciklusi detaljno su obrađeni u [Etapi 2 — CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md). Razlika između skupovnih operatora `UNION` i `UNION ALL` sledi u [Etapi 3](./README.md#etapa-3--skupovne-operacije).

---

## 5. SQLite i PostgreSQL: šta je isto, a šta se razlikuje?

| Tema                                              | SQLite                                                  | PostgreSQL                                                         |
| ------------------------------------------------- | ------------------------------------------------------- | ------------------------------------------------------------------ |
| Osnovni `SELECT` i `WITH ime AS (...) SELECT ...` | Uobičajena sintaksa                                     | Ista u uobičajenim upitima                                         |
| `VALUES` unutar primera sa CTE-jem                | Podržano                                                | Podržano                                                           |
| Rekurzivni CTE                                    | Podržan; `RECURSIVE` može da se izostavi                | Podržan; za rekurzivni CTE napiši `RECURSIVE`                      |
| Pojednostavljen primer brojeva iznad              | Radi                                                    | Radi                                                               |
| Tipovi i konverzije                               | Fleksibilnije ponašanje u običnim tabelama              | Strože određivanje tipova u mnogim izrazima                        |
| Okruženje                                         | Često se koristi kao ugrađena baza u fajlu ili memoriji | Uobičajeno se koristi kao serverska baza kojoj se klijent povezuje |

Za prenosive rekurzivne primere uvek koristi `WITH RECURSIVE`. Obrati pažnju i na tipove: upit sa celim brojevima kao iznad je jednostavan za oba sistema, ali mešanje tekstualnih i numeričkih vrednosti može zahtevati različite konverzije.

`SQL` naredbe su odvojene od komandnih alata. Na primer, `SELECT ...;` je `SQL` naredba, dok je `.tables` posebna komanda `SQLite CLI`-ja. U `psql`-u postoje **druge meta-komande**, koje nisu `SQL` naredbe i biće obrađene u `PostgreSQL` okruženje.

---

## 6. Šta zapamtiti sada

- `WITH` stavlja jedan ili više imenovanih pomoćnih upita ispred glavne naredbe.
- `CTE` ime važi u okviru jedne `SQL` naredbe; ono samo po sebi ne pravi trajnu tabelu.
- `FROM sample` čita redove koje je definisao `sample`.
- Sintaksni redosled klauzula i konceptualni tok obrade nisu isto što ni fizički plan izvršavanja `SQL` naredbe.
- Za prenosivost napiši `WITH RECURSIVE` za rekurzivne CTE-jeve, čak i kada SQLite prihvata kraći oblik.
- `UNION ALL` čuva ponovljene redove; njegovu ulogu u rekurziji razmatra [Etapa 2](./02_ctes_and_recursive_queries.md), a skupovne operacije detaljno obrađuje [Etapa 3](./README.md#etapa-3--skupovne-operacije).

---

### Kratka samostalna provera

1. U prvom primeru promeni vrednosti u `VALUES` i predvidi rezultate pre pokretanja.
2. Promeni opseg `5 AND 10` i proveri koje vrednosti prolaze.
3. U rekurzivnom primeru promeni gornju granicu `3` na `5`. Prvo predvidi rezultat, pa pokreni upit.
4. Objasni zašto prvi `SELECT` unutar rekurzivnog CTE-ja ne može sam da napravi sve brojeve od 1 do 5.

---

## Veza sa SQLAlchemy 2.0

`SQLAlchemy 2.0` gradi `SQL` upite pomoću `Python` izraza, omogućavajući programerima da pišu deklarativni kod koji se prevodi u odgovarajući `SQL` za ciljnu bazu podataka.

`select()` predstavlja upit, a `.cte("ime")` pretvara taj upit u imenovani CTE:

```python
from sqlalchemy import literal, select

sample = select(literal(5).label("v")).cte("sample")
statement = select(sample.c.v)
```

Ovde `sample` jeste `Python` ime koje drži `SQLAlchemy` objekat, dok `sample` u generisanom `SQL`-u predstavlja `CTE`. `SQLAlchemy` koristi dijalekt baze pri generisanju `SQL` naredbe, ali učenje samog `SQL` značenja ostaje važno — posebno kada se prelazi između `SQLite`-a i `PostgreSQL`-a.

---

## Zvanična dokumentacija i povezane lekcije

- [SQLite: WITH clause](https://www.sqlite.org/lang_with.html)
- [SQLite: SELECT statement](https://www.sqlite.org/lang_select.html)
- [PostgreSQL 19: WITH queries](https://www.postgresql.org/docs/19/queries-with.html)
- [PostgreSQL 19: SELECT](https://www.postgresql.org/docs/19/sql-select.html)
- [Postojeća SQLite lekcija o CTE-jevima](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md)

- [Postojeća SQLite lekcija o UNION, INTERSECT i EXCEPT](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md)

---
