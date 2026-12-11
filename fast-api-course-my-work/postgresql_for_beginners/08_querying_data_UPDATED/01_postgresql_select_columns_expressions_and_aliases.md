# 01 — `SELECT`: kolone, izrazi i aliasi u PostgreSQL-u

## Cilj lekcije

U Brightwater katalogu želimo da prikažemo cenu i trošak proizvoda, izračunamo njihovu razliku i jasno imenujemo vrednosti u rezultatu. Oslanjamo se na ranije obrađene osnove `SELECT`-a, izbor kolona i aliase iz [oblasti 02](../02_retriving_data_and_manipulating_data/README.md), ali ih sada primenjujemo na PostgreSQL Brightwater šemu i dodatno obrađujemo izraze, `numeric` aritmetiku, `ROUND()` i vidljivost aliasa u upitu.

Ova lekcija je PostgreSQL par SQLite [lekcije o kolonama, izrazima i aliasima](../../sqlite_for_beginners/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md). SQLite primeri su izvor poslovnog konteksta; nazive, tipove i ponašanje proveravamo prema stvarnoj PostgreSQL bazi `brightwater_postgresql_practice`.

Posle lekcije moći ćeš da izabereš samo potrebne kolone, dodaš izračunatu kolonu bez izmene tabele, imenuješ rezultat aliasom, napraviš zaokruženi izveštaj i objasniš zašto `WHERE` ne može da koristi alias iz iste `SELECT` liste.

## 1. Bezbedno okruženje i Brightwater podaci

Primeri ciljaju postojeću bazu `brightwater_postgresql_practice` na PostgreSQL 19 klasteru, portu `5433`. Pre pokretanja potvrdi odredište pomoću `\conninfo` ili upita `SELECT current_database(), current_setting('port');`; očekuju se Brightwater baza i port `5433`. Svi upiti u lekciji su `SELECT` naredbe i ne menjaju šemu ni podatke.

U ovoj bazi `public.products` sadrži 60 proizvoda. `unit_price` je trenutna kataloška cena tipa `numeric(10,2)`, a `unit_cost` je trošak po jedinici istog tipa. Šema zahteva da je `unit_price` pozitivan. Za poslovno tumačenje ipak proveri šta vrednosti znače: razlika trenutne kataloške cene i troška nije automatski neto profit, jer sama ne uključuje popuste, porez, dostavu niti druge troškove.

PostgreSQL `psql` nema SQLite-ov `-readonly` argument. Zato prvo proveri bazu i port, a zatim izvršavaj samo ove read-only upite; SQL fajl možeš pokrenuti preko **Run Selected Query** ili ga učitati u `psql`-u pomoću `\i`.

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

```text
\conninfo
\i fast-api-course-my-work/postgresql_for_beginners/sql/08_querying_data_UPDATED/01_postgresql_select_columns_expressions_and_aliases.sql
```

## 2. Izaberi sve ili samo potrebne kolone

`SELECT` lista određuje koje će kolone ili izrazi biti prikazani i kojim redosledom. `FROM` određuje izvor redova. `SELECT *` traži sve kolone iz izvora:

```sql
SELECT *
FROM public.products
ORDER BY product_id
LIMIT 5;
```

`*` ne obećava redosled; `ORDER BY product_id` ga određuje, a `LIMIT 5` ograničava broj vraćenih redova. Za pregled nepoznate tabele `SELECT *` može biti praktičan, ali izveštajima i aplikacionim upitima obično više odgovara eksplicitna lista kolona:

```sql
SELECT product_id, product_name, unit_price, unit_cost
FROM public.products
ORDER BY product_id
LIMIT 5;
```

Redosled kolona u rezultatu prati `SELECT` listu. `ORDER BY` može koristiti i kolonu koja nije izabrana u rezultatu; ipak, uključivanje `product_id` u ovaj primer čini svaki prikazani red lakšim za proveru. Eksplicitan izbor smanjuje nepotrebne podatke, olakšava razumevanje rezultata i sprečava da dodavanje neke nove kolone tiho promeni oblik izlaza.

## 3. Izrazi stvaraju vrednosti samo u rezultatu

Između izabranih kolona možeš navesti izraz. PostgreSQL ga izračunava za svaki ulazni red i vraća kao dodatnu kolonu rezultata:

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    unit_price - unit_cost AS price_cost_difference
FROM public.products
ORDER BY product_id
LIMIT 5;
```

| product_id | product_name             | unit_price | unit_cost | price_cost_difference |
| ---------: | ------------------------ | ---------: | --------: | --------------------: |
|          1 | Cast Iron Skillet 10in   |      39.99 |     16.88 |                 23.11 |
|          2 | Nonstick Frying Pan 12in |      34.50 |     15.22 |                 19.28 |
|          3 | Copper Frying Pan 11in   |      89.00 |     40.59 |                 48.41 |
|          4 | Stainless Saucepan 2qt   |      29.99 |     14.81 |                 15.18 |
|          5 | Stainless Saucepan 4qt   |      44.99 |     18.65 |                 26.34 |

Izraz `unit_price - unit_cost` ne dodaje trajnu kolonu u `products`; on postoji samo dok se izvršava upit i u rezultatu koji upit vrati. Isti izraz može biti zbir, razlika, množenje, deljenje, tekstualni izraz ili poziv funkcije. Ako želiš da sačuvaš izračunatu vrednost u tabeli, potreban je poseban upis — ovaj primer ga ne izvršava.

**Alias** je ime izlazne kolone za ovaj rezultat. Ovde je `price_cost_difference` alias izraza `unit_price - unit_cost`, a `AS` jasno pokazuje gde se izraz završava i počinje njegovo ime. Alias ne preimenuje kolonu u bazi i ne menja njene podatke.

## 4. PostgreSQL `numeric` i novčani izrazi

U Brightwater PostgreSQL šemi `unit_price` i `unit_cost` su `numeric(10,2)`, odnosno decimalne vrednosti sa deklarisanom preciznošću i dve decimale. PostgreSQL ih čuva kao decimalne vrednosti, a ne kao približne binarne brojeve poput SQLite `REAL`; zato se u prethodnom upitu razlika između `39.99` i `16.88` vraća kao `23.11`, bez tipične binarne artefakt-vrednosti kao `23.110000000000003`.

To ne znači da svaki mogući decimalni rezultat ima beskonačnu preciznost. Deljenje koje daje ponavljajući decimalni razlomak mora dobiti konačan prikaz, a poslovno pravilo i dalje mora da odredi broj decimala i način zaokruživanja. Za novčane proračune ovde koristimo PostgreSQL `numeric`, ne `double precision` i ne Python `float`.

`ROUND(numeric_izraz, broj_decimala)` zaokružuje decimalni izraz i vraća `numeric` rezultat:

```sql
SELECT
    product_name,
    unit_price,
    unit_cost,
    ROUND(unit_price - unit_cost, 2) AS price_cost_difference,
    ROUND((unit_price - unit_cost) * 100.0 / unit_price, 1) AS difference_pct
FROM public.products
ORDER BY product_id
LIMIT 5;
```

Procenat u primeru računa se formulom `(cena - trošak) / cena × 100`. Za prvi proizvod razlika je `23.11`, a procenat je približno `57.8`. To je procenat razlike u odnosu na prodajnu cenu; **markup** bi istu razliku delio troškom, pa bi dao drugi rezultat. Alias `difference_pct` je samo naziv prikazanog izračunatog rezultata, ne poslovna definicija koja važi za svaki izveštaj.

`ROUND()` menja rezultat koji upit prikazuje, a ne originalne vrednosti u tabeli. PostgreSQL `numeric` može prikazati završne nule, na primer `34.50`; oblik prikaza rezultata ipak zavisi i od klijenta. `ROUND()` nije tip podataka i ne pretvara približnu vrednost u tačan decimalni tip.

## 5. Celobrojno i decimalno deljenje

PostgreSQL, kao i mnoge SQL baze, koristi celobrojno deljenje kada su oba operanda celobrojna:

```sql
SELECT
    1 / 3 AS integer_division,
    1.0 / 3 AS numeric_division,
    ROUND(100.0 / 3, 2) AS rounded_numeric_division,
    pg_typeof(1 / 3) AS integer_result_type,
    pg_typeof(1.0 / 3) AS numeric_result_type;
```

`1 / 3` daje `0`, jer se razlomljeni deo odbacuje pri celobrojnom deljenju. `1.0` je decimalni numerički literal u PostgreSQL-u, pa `1.0 / 3` daje približno `0.33333333333333333333`; `ROUND(..., 2)` daje `33.33` za procenat `100 / 3`. `pg_typeof()` u ovom primeru potvrđuje tip izraza; to je PostgreSQL funkcija za ispitivanje tipa, nije prenosiva SQL funkcija.

U Brightwater procentu `unit_price` i `unit_cost` su već `numeric`, tako da je izraz decimalan i bez dodatnog kastovanja. Ako računaš samo iz celobrojnih kolona, moraš pre deljenja uključiti `numeric` operand, na primer `amount::numeric / divisor`. Kastovanje posle celobrojnog deljenja ne može vratiti odbačeni razlomljeni deo.

Uopšteno, deljenje nulom treba rešiti kao poslovni slučaj. `NULLIF(denominator, 0)` vraća `NULL` kada je imenilac nula, pa izraz poput `amount::numeric / NULLIF(denominator, 0)` ne pokušava da deli nulom. Ovde je `unit_price` u šemi obavezan i ograničenje `CHECK (unit_price > 0)` isključuje nulu, ali isti uslov ne mora važiti za druge tabele ili buduće izvedene izraze. `NULL` u aritmetičkom izrazu obično dovodi do `NULL` rezultata.

## 6. Aliasi i citiranje imena

Za kratak, programima pogodan naziv koristi mala slova i donje crte:

```sql
SELECT
    product_name AS product,
    unit_price - unit_cost AS price_cost_difference
FROM public.products
ORDER BY product_id
LIMIT 3;
```

PostgreSQL nequoted identifikatore pretvara u mala slova. Zbog toga će nequoted alias `PriceCostDifference` u rezultatu biti `pricecostdifference`, a ne `PriceCostDifference`. Dvostruki navodnici čuvaju velika slova i razmake:

```sql
SELECT product_name AS "Product name"
FROM public.products
ORDER BY product_id
LIMIT 3;
```

Rezultat se sada zove tačno `"Product name"`; ako taj alias koristiš u drugom delu SQL-a, moraš ga navesti sa istim navodnicima i istim velikim/malim slovima. Jednostruki navodnici su za tekstualne vrednosti, na primer `'TX'`, a dvostruki navodnici su za identifikatore. U vežbama je zato najjednostavnije koristiti `snake_case` aliase koji ne zahtevaju navodnike.

Alias kolone može se koristiti u `ORDER BY`:

```sql
SELECT
    product_id,
    product_name,
    unit_price - unit_cost AS price_cost_difference
FROM public.products
ORDER BY price_cost_difference DESC, product_id
LIMIT 5;
```

Prvi kriterijum sortira po izračunatoj razlici opadajuće, a `product_id` razrešava izjednačene vrednosti na predvidljiv način. Ovaj rezultat i dalje ne menja podatke; `ORDER BY` samo određuje redosled prikaza.

## 7. Zašto alias nije dostupan u `WHERE`?

`WHERE` uslov filtrira ulazne redove, dok se alias iz izlazne `SELECT` liste imenuje kasnije u logičkom toku upita. Zato PostgreSQL ne prihvata sledeći oblik:

```sql
-- Namerno pogrešan primer; nemoj ga pokretati kao aktivan upit.
SELECT product_name, unit_price - unit_cost AS price_cost_difference
FROM public.products
WHERE price_cost_difference > 50;
```

PostgreSQL bi prijavio da kolona `price_cost_difference` ne postoji u kontekstu `WHERE`: alias nije izvorna kolona tabele. Za prenosivo rešenje ponovi izvorni izraz u uslovu:

```sql
SELECT
    product_id,
    product_name,
    ROUND(unit_price - unit_cost, 2) AS price_cost_difference
FROM public.products
WHERE unit_price - unit_cost > 50
ORDER BY product_id;
```

U početnoj Brightwater kopiji ovaj filter vraća **18 proizvoda**. Uslov poredi nezaokruženi izraz sa `50`; prikazana vrednost se zaokružuje tek u listi rezultata. Ako bi poslovno pravilo tražilo poređenje zaokruženih iznosa, i `WHERE` izraz bi morao da koristi `ROUND(...)`.

Ako želiš da izračunatom aliasu daš ime u unutrašnjem upitu, spoljašnji upit može ga tretirati kao kolonu izvedene tabele:

```sql
SELECT product_id, product_name, price_cost_difference
FROM (
    SELECT
        product_id,
        product_name,
        unit_price - unit_cost AS price_cost_difference
    FROM public.products
) AS calculated_products
WHERE price_cost_difference > 50
ORDER BY product_id;
```

Unutrašnji upit definiše kolonu rezultata `price_cost_difference`, a spoljašnji upit može da je filtrira. Izvedena tabela je ovde način da izraziš strukturu upita; nemoj zaključiti da PostgreSQL fizički izračunava izraz samo jednom — optimizator bira plan izvršavanja.

```mermaid
flowchart LR
    source["FROM public.products"] --> filter["WHERE: izvorne kolone i izrazi"]
    filter --> projection["SELECT: kolone i izračunati izrazi"]
    projection --> alias["AS: ime kolone rezultata"]
    alias --> sort["ORDER BY: može koristiti alias"]
    sort --> result["Rezultat upita"]
```

Ovo je logički model koji pomaže da razumeš vidljivost imena u upitu, a ne obećanje o tačnom fizičkom redosledu operacija koje izabere PostgreSQL optimizator. Osnovno pravilo za ovu lekciju je: koristi izvorni izraz u `WHERE`, a alias za čitljiv rezultat ili sortiranje.

## 8. Vežba: pretpostavljena stopa od osam procenata

Zadatak je da za prva tri proizvoda prikažeš trenutnu cenu i izračunaš vrednost uvećanu za nastavnu pretpostavku od `8%`:

```sql
SELECT
    product_name,
    unit_price,
    ROUND(unit_price * 1.08, 2) AS price_with_tax
FROM public.products
ORDER BY product_id
LIMIT 3;
```

`1.08` predstavlja početnih `100%` plus dodatnih `8%`. Ovo je vežba aritmetike i aliasa; nije tvrdnja da su svi Brightwater proizvodi ili stvarne poreske jurisdikcije oporezovani istom stopom. Dobijena vrednost je samo deo rezultata upita, a kataloška cena ostaje neizmenjena.

## 9. Provera razumevanja

1. Da li `SELECT *` garantuje redosled redova? Ne; za predvidljiv redosled koristi `ORDER BY`.
2. Da li `AS price_cost_difference` dodaje kolonu u `public.products`? Ne; alias važi samo u rezultatu tog upita.
3. Zašto je `unit_price - unit_cost` precizan decimalni izraz u Brightwater PostgreSQL bazi? Zato što su oba operanda tipa `numeric(10,2)`, a ne približni `double precision`.
4. Zašto `1 / 3` vraća `0`, a `1.0 / 3` decimalni rezultat? Prvi izraz koristi dva celobrojna operanda, a drugi `numeric` literal.
5. Može li PostgreSQL koristiti `price_cost_difference` alias u `WHERE` istog nivoa upita? Ne; ponovi izraz ili ga izloži kroz podupit/CTE.
6. Može li alias da se koristi u `ORDER BY`? Da, ali jedinstveni `product_id` kao dodatni kriterijum pomaže da redosled bude stabilan.
7. Da li `ROUND()` menja `unit_price` ili garantuje ispravno poslovno zaokruživanje? Ne; izračunava zaokruženu vrednost u rezultatu, a poslovno pravilo za novac mora biti definisano zasebno.

Za samostalnu proveru prikaži `product_id`, `product_name`, `unit_cost` i `unit_price - unit_cost` za proizvode sa razlikom većom od `50`; zatim dodaj alias, sortiranje i procenat. Uporedi pet prvih redova sa SQLAlchemy rezultatom iz narednog odeljka.

## 10. Veza sa SQLAlchemy 2.0

Upareni primer [01_select_columns_expressions_and_aliases.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/01_select_columns_expressions_and_aliases.py) koristi postojeće PostgreSQL Brightwater modele i read-only `SessionLocal`. SQLAlchemy izraz `Product.unit_price - Product.unit_cost` je Python objekat koji predstavlja SQL izraz; vrednost se računa na PostgreSQL serveru kada se upit izvrši, a ne odmah u Python-u.

`.label("price_cost_difference")` imenuje izračunatu izlaznu kolonu, kao `AS` u SQL-u, dok `func.round(...)` izgrađuje poziv PostgreSQL `ROUND()` funkciji. Pošto Brightwater kolone su `Numeric`, izraz ostaje decimalan, a `psycopg` vraća `numeric` rezultate kao `Decimal`. Za vrednost kao `1.08` prosledi `Decimal("1.08")`, ne Python `float`, kako bi SQLAlchemy zadržao decimalni tip i izbegao približnu binarnu vrednost.

Primer koristi `session.execute()` zato što bira više kolona i izraza. Vratiće redove sa imenima iz `SELECT` liste, a ne kompletne `Product` objekte. Sesija je read-only; ovaj primer ne poziva `create_all()` i ne menja kursnu bazu.
