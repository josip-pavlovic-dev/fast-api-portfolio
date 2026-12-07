# 04 — Spajanje tekstualnih vrednosti: `||`, `concat()` i `concat_ws()`

## Cilj lekcije

Spajanje tekstualnih vrednosti gradi novu vrednost od teksta, kolona i eventualnih
separatora. SQLite i PostgreSQL imaju zajednički operator `||`, kao i funkcije
`concat()` i `concat_ws()`, ali se razlikuju u verzijskoj podršci i u tome kako
operator radi kada operand nije tekst.

U ovoj etapi naučićeš:

- kada da koristiš operator `||`, a kada funkciju;
- šta se dešava ako je neki deo `NULL` ili prazan tekst;
- zašto je `concat_ws()` praktičan za puna imena i lokacije;
- kako se ponašanje SQLite-a i PostgreSQL-a razlikuje kod vrednosti koje nisu
  tekstualne;
- kako SQLAlchemy 2.0 sastavlja ove izraze, a šta i dalje određuje sama baza.

Primeri su provereni sa SQLite 3.54.1 i PostgreSQL 19.0, uključujući stvarne
Chinook baze.

## 1. Šta znači spajanje tekstualnih vrednosti?

Spajanje kombinuje delove u jednu tekstualnu vrednost. Ne spaja redove tabela
kao `JOIN`, niti stavlja rezultate upita jedan ispod drugog kao `UNION`.

```sql
SELECT 'SQL' || ' ' || 'osnove' AS naslov;
```

Rezultat je jedan red sa tekstom `SQL osnove`. Izraz se izračunava za svaki red
koji upit obrađuje, pa možeš spojiti i vrednosti iz kolona:

```sql
SELECT FirstName || ' ' || LastName AS full_name
FROM customers;
```

U SQLite Chinook šemi kolone su `FirstName` i `LastName`; PostgreSQL Chinook
šema koristi `first_name` i `last_name`. Pravila za pisanje imena kolona
objašnjena su u [PostgreSQL Chinook README-u](../postgresql_for_beginners/chinook/README.md).

## 2. Operator `||`

I SQLite i PostgreSQL koriste `||` za spajanje tekstualnih vrednosti:

```sql
SELECT 'Ana' || ' ' || 'Ilić' AS full_name;
```

Za tekstualne operande ovo je jednostavan i prenosiv oblik između ova dva
sistema. Možeš ga čitati sleva nadesno: spoji `Ana` sa razmakom, pa rezultat sa
`Ilić`.

Operator sam ne dodaje razmake, zareze ili druge razdelnike. Separator moraš
navesti kao zaseban tekstualni deo:

```sql
SELECT 'Ana' || 'Ilić' AS joined_without_separator,
       'Ana' || ' ' || 'Ilić' AS joined_with_space;
```

Prvi izraz daje `AnaIlić`, a drugi `Ana Ilić`.

### `NULL` u izrazu sa `||`

Ako je operand operatora `||` `NULL`, rezultat celog izraza je `NULL` u oba
sistema:

```sql
SELECT 'Ana' || NULL AS result;
```

To važi čak i kada su ostali delovi izraza poznate tekstualne vrednosti:

```sql
SELECT 'Ana' || ' ' || NULL || ' ' || 'Ilić' AS result;
```

Rezultat je `NULL`, ne delimično sastavljeno ime. `NULL` nije isto što i prazan
tekst `''`: prvi označava nedostajuću ili nepoznatu vrednost, a drugi postoji i
ima nula znakova.

Ako želiš da nedostajući deo zameniš unapred izabranom oznakom, upotrebi
`COALESCE`:

```sql
WITH people(first_name, middle_name) AS (
    VALUES ('Ana', NULL)
)
SELECT first_name || ' ' || COALESCE(middle_name, '[bez srednjeg imena]')
       AS display_name
FROM people;
```

Ovo **zamenjuje** `NULL` oznakom. Ne preskače ga kao `concat_ws()`.

## 3. Funkcija `concat()`

`concat()` spaja tekstualne prikaze argumenata redom kojim su navedeni. Funkcija
ne umeće separator između argumenata:

```sql
SELECT concat('Ana', ' ', 'Ilić') AS full_name,
       concat('Ana', 'Ilić') AS no_separator;
```

Rezultati su `Ana Ilić` i `AnaIlić`. Razmak u prvom rezultatu postoji zato što
je `' '` prosleđen kao poseban argument.

U SQLite-u i PostgreSQL-u `concat()` preskače argumente koji su `NULL`:

```sql
SELECT concat('Ana', NULL, 'Ilić') AS full_name;
```

Rezultat je `AnaIlić`; za razmak dodaj ga kao poseban argument:

```sql
SELECT concat('Ana', ' ', NULL, 'Ilić') AS full_name;
```

Rezultat je `Ana Ilić`. Ako su svi argumenti `NULL`, `concat()` vraća prazan
tekst, a ne `NULL`:

```sql
SELECT concat(NULL, NULL) AS result;
```

Ovo se razlikuje od operatora `||`, koji bi u uporedivom izrazu sa `NULL`
vratio `NULL`.

## 4. Funkcija `concat_ws()`

`concat_ws` znači _concatenate with separator_. Prvi argument je separator, a
ostali su vrednosti koje treba spojiti:

```sql
SELECT concat_ws(' ', 'Ana', 'Ilić') AS full_name,
       concat_ws(', ', 'Belgrade', 'Serbia') AS location;
```

Rezultati su `Ana Ilić` i `Belgrade, Serbia`. Funkcija preskače `NULL` vrednosti
posle separatora, pa razdelnik ne ostaje između nedostajućih delova:

```sql
SELECT concat_ws(' ', 'Ana', NULL, 'Ilić') AS full_name;
```

Rezultat je `Ana Ilić`. Ako su sve vrednosti posle separatora `NULL`, rezultat
je prazan tekst. Ako je sam separator `NULL`, rezultat je `NULL`.

Prazan tekst nije `NULL`, pa se ne preskače:

```sql
SELECT concat_ws('-', 'A', '', NULL, 'B') AS result;
```

Rezultat je `A--B`: prazan argument ostavlja dva susedna separatora. To može
biti željeno, ali ako prazno polje treba tretirati kao nedostajuće, pretvori ga
u `NULL` pomoću `NULLIF`.

## 5. SQLite i PostgreSQL u poređenju

| Oblik                                | SQLite                                                                            | PostgreSQL                                                                              |
| ------------------------------------ | --------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| Operator za spajanje teksta          | Spaja tekst; `NULL` operand daje `NULL`.                                          | Isto za tekstualne operande.                                                            |
| `concat(a, b, ...)`                  | Dostupno od SQLite 3.44.0; preskače `NULL`, a za sve-`NULL` argumente vraća `''`. | Preskače `NULL`, a za sve-`NULL` argumente vraća `''`.                                  |
| `concat_ws(separator, a, ...)`       | Dostupno od SQLite 3.44.0; preskače `NULL` vrednosti posle separatora.            | Isto; prvi argument je separator, a `NULL` separator daje `NULL`.                       |
| Spajanje brojeva operatorom za tekst | SQLite može pretvoriti brojeve u tekst.                                           | Potrebno je da bar jedan operand bude tekst; dva cela broja sama po sebi nisu podržana. |

SQLite je u verziji 3.44.0 dodao `concat()` i `concat_ws()`. Lokalni SQLite
CLI u ovom okruženju je verzije 3.54.1, pa su obe funkcije dostupne. Ako radiš
sa starijom SQLite bibliotekom, proveri njenu verziju pre nego što se osloniš
na ove funkcije; za tekstualne vrednosti možeš koristiti `||`, uz njegovo
ponašanje sa `NULL`.

## 6. Tipovi koji nisu tekst

SQLite dozvoljava više slobode pri radu sa tipovima. Na primer:

```sql
SELECT 1 || 2 AS result,
       typeof(1 || 2) AS result_type;
```

Lokalni SQLite vraća tekstualni rezultat `12`.

PostgreSQL ne zna da li `integer || integer` treba da znači spajanje teksta ili
neku drugu operaciju, pa izraz prijavljuje kao nevažeći:

```sql
-- U PostgreSQL-u ovo daje grešku:
SELECT 1 || 2;
```

Za prenosiv i jasan upit eksplicitno pretvori obe vrednosti u tekst:

```sql
SELECT CAST(1 AS TEXT) || CAST(2 AS TEXT) AS result;
```

Ovaj upit vraća tekst `12` u oba sistema. PostgreSQL prihvata i spajanje gde je
jedan operand tekst, ali eksplicitan `CAST` čini nameru jasnom i izbegava
oslanjanje na implicitnu konverziju.

`concat()` prima i vrednosti koje nisu tekstualne i spaja njihove tekstualne
prikaze:

```sql
SELECT concat(1, 2) AS result;
```

Ipak, ne pretpostavljaj da će datumi, decimalni brojevi ili druge složene
vrednosti uvek imati identičan tekstualni format u svakom DBMS-u. Ako je format
važan za prikaz ili izvoz, odvojeno definiši odgovarajuću konverziju i format.

Nemoj koristiti `+` kao SQL operator za spajanje u SQLite-u i PostgreSQL-u.
`+` je aritmetički operator; mogućnosti poput Python operatora `+` u
SQLAlchemy-ju objašnjene su u odeljku na kraju lekcije.

## 7. Puno ime i lokacija iz Chinook baze

`concat_ws()` je koristan kada su neka polja opcionalna. Sledeći primer koristi
ime kupca i sastavlja lokaciju tako da nedostajuća vrednost `State` ne ostavi
prazno mesto između zareza.

### SQLite Chinook

```sql
SELECT CustomerId AS customer_id,
       FirstName || ' ' || LastName AS full_name,
       concat_ws(', ', City, State, Country) AS location
FROM customers
ORDER BY CustomerId
LIMIT 5;
```

### PostgreSQL Chinook

```sql
SELECT customer_id,
       first_name || ' ' || last_name AS full_name,
       concat_ws(', ', city, state, country) AS location
FROM customers
ORDER BY customer_id
LIMIT 5;
```

Ovi upiti su provereni nad lokalnim Chinook bazama i vraćaju iste vrednosti.
Na primer, kupac čija je država navedena, ali `State` nedostaje, dobija lokaciju
`Stuttgart, Germany`, a ne `Stuttgart, , Germany`. Razlikuju se imena kolona
zbog šema: SQLite izvor koristi imena poput `FirstName`, a PostgreSQL kopija
`first_name`.

## 8. `NULL`, prazan tekst i čišćenje polja

Sledeći mali primer pokazuje tri različita ponašanja. Radi nepromenjeno i u
SQLite-u i u PostgreSQL-u:

```sql
WITH people(first_name, middle_name, last_name) AS (
    VALUES
        ('Ana', NULL, 'Ilić'),
        ('Mila', '', 'Jović'),
        (NULL, NULL, 'Simić')
)
SELECT first_name || ' ' || last_name AS using_operator,
       concat(first_name, ' ', last_name) AS using_concat,
       concat_ws(' ', first_name, middle_name, last_name) AS using_concat_ws
FROM people;
```

- Za `Ana`, sve tri kolone daju `Ana Ilić`.
- Prazno `middle_name` kod `Mila` nije `NULL`, pa `concat_ws()` zadržava
  prazan argument i rezultat sadrži dva razmaka: `Mila  Jović`.
- Kada nedostaje `first_name`, `||` daje `NULL`. `concat()` čuva prosleđeni
  razmak i daje tekst sa početnim razmakom pre `Simić`; `concat_ws()` preskače
  nedostajuće delove i daje `Simić`.

Ako su prazni ili razmacima ispunjeni tekstualni unosi isto što i nedostajuće
vrednosti, možeš ih normalizovati pre spajanja:

```sql
WITH people(first_name, middle_name, last_name) AS (
    VALUES
        ('Ana', NULL, 'Ilić'),
        ('Mila', '', 'Jović'),
        (NULL, NULL, 'Simić')
)
SELECT NULLIF(
           concat_ws(
               ' ',
               NULLIF(trim(first_name), ''),
               NULLIF(trim(middle_name), ''),
               NULLIF(trim(last_name), '')
           ),
           ''
       ) AS display_name
FROM people;
```

`trim()` uklanja vodeće i završne razmake, `NULLIF(value, '')` pretvara prazan
tekst u `NULL`, a `concat_ws()` zatim preskače te delove. Spoljašnji `NULLIF`
vraća `NULL` ako su sva polja nedostajuća. Koristi ovo samo ako je takva
normalizacija u skladu sa pravilima podataka; nekim aplikacijama je važno
sačuvati razliku između praznog teksta i `NULL`.

Ako umesto preskakanja želiš da pokažeš oznaku, koristi `COALESCE`:

```sql
WITH people(first_name, last_name) AS (
    VALUES
        ('Ana', 'Ilić'),
        (NULL, 'Simić')
)
SELECT concat_ws(
           ' ',
           COALESCE(first_name, '[ime nedostaje]'),
           COALESCE(last_name, '[prezime nedostaje]')
       ) AS display_name
FROM people;
```

## 9. Razlike i u drugim DBMS-ovima

Nemoj pretpostaviti da je jedan način spajanja tekstualnih vrednosti isti u
svim bazama. U SQLite-u i PostgreSQL-u `||` spaja tekst; drugi DBMS-ovi mogu
koristiti drugačiju sintaksu ili drugačija pravila za `NULL`. Na primer,
SQLAlchemy dokumentuje da se konkatenacija string-izraza operatorom `+` u
većini dijalekata prevodi u `||`, dok se za MySQL prevodi u `concat()`.

Za ovaj kurs savladaj prvo ponašanje SQLite-a i PostgreSQL-a. Kada kasnije
koristiš drugu bazu, proveri njen dijalekt umesto da kopiraš SQL iz drugog
sistema.

## 10. Veza sa SQLAlchemy 2.0

U SQLAlchemy Core-u Python operator `+` nad izrazima čiji tip je `String`
označava spajanje teksta. Dijalekt baze zatim generiše odgovarajući SQL. U
SQLite-u i PostgreSQL-u dobićeš operator `||`:

```python
from sqlalchemy import String, column, func, literal, select, table
from sqlalchemy.dialects import postgresql, sqlite

customers = table(
    "customers",
    column("first_name", String),
    column("last_name", String),
    column("city", String),
    column("state", String),
    column("country", String),
)

full_name = (
    customers.c.first_name
    + literal(" ")
    + customers.c.last_name
)
statement = select(full_name.label("full_name"))

print(statement.compile(dialect=sqlite.dialect()))
print(statement.compile(dialect=postgresql.dialect()))
```

`String` tipovi su bitni: ako SQLAlchemy vidi numeričke izraze, Python `+`
znači sabiranje. `literal(" ")` pravi SQL parametar za separator umesto da ga
ugradi kao SQL sintaksu.

Za `concat_ws()` možeš pozvati funkciju preko `func`:

```python
location = func.concat_ws(
    ", ",
    customers.c.city,
    customers.c.state,
    customers.c.country,
)
statement = select(location.label("location"))
```

SQLAlchemy emituje poziv `concat_ws(...)`; ne menja njegova pravila za
`NULL`, prazne vrednosti ili dostupnost funkcije u konkretnoj verziji baze.
Zato `concat_ws()` u SQLite-u zahteva SQLite 3.44.0 ili noviji i zato upit i
dalje treba testirati na ciljnoj bazi.

## 11. Šta savladati, a šta je dovoljno praktično razumeti

**Temeljno savladaj:**

- `||` spaja tekstualne vrednosti, ali `NULL` operand čini ceo rezultat `NULL`;
- `concat()` preskače `NULL`, ali sam ne umeće separatore;
- `concat_ws()` uzima separator kao prvi argument i preskače `NULL` vrednosti
  posle njega;
- prazan tekst `''` nije `NULL` i funkcije ga ne preskaču;
- `CAST` eksplicitno pretvara ne-tekstualnu vrednost u tekst i čini nameru
  prenosivijom;
- SQLAlchemy operator `+` znači spajanje kada su izrazi tipizirani kao tekst,
  ali ne menja semantiku baze.

**Dovoljno je praktično razumeti:**

- SQLite `concat()` i `concat_ws()` zahtevaju verziju 3.44.0 ili noviju;
- SQLite može slobodnije pretvarati vrednosti u tekst, dok PostgreSQL ima
  strožija pravila za tipove operatora;
- drugi DBMS-ovi mogu koristiti druge operatore ili funkcije; ne moraš sada
  pamtiti njihove detalje;
- ne treba proučavati interne implementacije funkcija. Važno je znati njihovo
  vidljivo ponašanje, verzijsku podršku i kako proveriti rezultat.

## Samostalna provera

1. Šta vraća `'Ana' || NULL`, a šta `concat('Ana', NULL)`?
2. Zašto `concat('Ana', NULL, 'Ilić')` nema razmak, a
   `concat_ws(' ', 'Ana', NULL, 'Ilić')` ga ima?
3. Da li `concat_ws('-', 'A', '', NULL, 'B')` preskače prazan tekst? Predvidi
   rezultat pa ga proveri.
4. Zašto `1 || 2` radi u SQLite-u, ali ne i u PostgreSQL-u? Kako `CAST` rešava
   razliku?
5. Šta se dešava ako je separator za `concat_ws()` `NULL`?
6. Koja je razlika između nedostajuće vrednosti `NULL` i praznog teksta kada
   sastavljaš prikaz imena?
7. Kada bi izabrao `COALESCE`, a kada `concat_ws()`?

## Povezani materijali i dokumentacija

- [Etapa 1 — struktura upita i prvi CTE](./01_query_structure_and_cte_basics.md)
- [Etapa 2 — CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md)
- [Etapa 3 — skupovne operacije](./03_set_operations.md)
- [Plan prioriteta: šta temeljno savladati, a šta razumeti praktično](../sqlite_for_beginners/plan_ucenja/sta_je_vazno.md)
- [SQLite dokumentacija: izrazi i operator `||`](https://www.sqlite.org/lang_expr.html#operators_and_parse_affecting_attributes)
- [SQLite dokumentacija: `concat()` i `concat_ws()`](https://www.sqlite.org/lang_corefunc.html#concat)
- [SQLite 3.44.0: dodavanje `concat()` i `concat_ws()`](https://www.sqlite.org/releaselog/3_44_0.html)
- [PostgreSQL 19 dokumentacija: string funkcije i operatori](https://www.postgresql.org/docs/19/functions-string.html)
- [SQLAlchemy 2.0 dokumentacija: operatori za stringove](https://docs.sqlalchemy.org/en/20/core/operators.html#string-alteration)

Sledeća je [Etapa 5 — prenosivost i praktičan prelazak](./README.md#etapa-5--prenosivost-i-praktičan-prelazak).
