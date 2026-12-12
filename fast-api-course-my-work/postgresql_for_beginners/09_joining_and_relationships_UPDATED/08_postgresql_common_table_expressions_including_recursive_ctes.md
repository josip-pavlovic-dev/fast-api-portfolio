# 08 — Common Table Expressions (CTE), uključujući rekurzivne CTE-jeve u PostgreSQL-u

## Cilj lekcije

**Common Table Expression (CTE)**, odnosno zajednički tabelarni izraz, imenovani je upit definisan na početku jedne SQL naredbe pomoću `WITH`. Glavni upit može da koristi njegove kolone kao izvor redova, pa duži SQL možemo podeliti na imenovane korake umesto da ponavljamo podupite. **Rekurzivni CTE** je CTE koji u svom ponavljanom delu referencira sopstveni rezultat i tako obrađuje hijerarhiju, graf ili niz čija dubina unapred nije poznata.

Lekcija koristi Brightwater PostgreSQL bazu `brightwater_postgresql_practice` i prati [SQLite lekciju 08](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md), njen [transkript](../../sqlite_for_beginners/transcripts/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs_transcript.txt), [SQL primer](../../sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql) i [SQLAlchemy primer](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.py). Za PostgreSQL poređenja i primere vidi [zvaničnu dokumentaciju za `WITH` upite](https://www.postgresql.org/docs/19/queries-with.html).

U ovoj lekciji ćemo izdvojiti prihod prodavnica u običan CTE, preraditi upit za česte kupce, izgraditi putanju kroz kategorije i organizacionu strukturu rekurzivnim CTE-jem i zaštititi obilazak od ciklusa. Svi primeri u [SQL vežbi](../sql/09_joining_and_relationships_UPDATED/08_postgresql_common_table_expressions_including_recursive_ctes.sql) i [SQLAlchemy vežbi](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_ctes.py) namenjeni su čitanju.

## Priprema i pokretanje

Kursna baza radi na PostgreSQL 19, portu `5433`; navedi port da ne bi slučajno koristio odvojeni PostgreSQL 16 klaster na portu `5432`. Iz korena repozitorijuma možeš izvršiti celu SQL datoteku ovako:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/08_postgresql_common_table_expressions_including_recursive_ctes.sql
```

Skripta sadrži samo `SELECT` upite, uključujući sintetički primer koji definiše ivice grafa u CTE-ju; ne menja kursnu bazu. U SQLTools-u izaberi upit i koristi **Run Selected Query**. Poseban `psql` CLI fajl nije potreban jer lekcija ne uvodi meta-komande.

## 1. Običan CTE imenuje međukorak upita

Osnovni oblik jednog CTE-ja je:

```sql
WITH ime_cte AS (
    SELECT ...
)
SELECT ...
FROM ime_cte;
```

CTE se definiše pre glavnog upita, a njegove izabrane kolone dostupne su narednim CTE-jevima i završnom upitu. Možeš navesti i imena kolona u zaglavlju, na primer `WITH totals(store_id, revenue) AS (...)`, mada su aliasi u `SELECT` listi često pregledniji. Ako upit koristi više CTE-jeva, razdvoji ih zarezima; kasniji CTE može da koristi raniji, ali ne može da referencira CTE koji tek sledi.

CTE nije trajna tabela niti pogled i ne ostaje dostupan nakon završetka SQL naredbe. On je imenovani deo jedne naredbe; samo ime ne obećava da će PostgreSQL fizički napraviti privremenu tabelu niti da će upit biti brži.

### Prihod po prodavnici

Prvi CTE sabira stavke porudžbina po prodavnici, a glavni upit dodaje naziv prodavnice i sortira obračunate rezultate:

```sql
WITH store_sales AS (
    SELECT
        o.store_id,
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount)
        ) AS revenue
    FROM public.orders AS o
    JOIN public.order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id
)
SELECT
    s.store_name,
    ROUND(store_sales.revenue, 2) AS revenue
FROM store_sales
JOIN public.stores AS s
    ON s.store_id = store_sales.store_id
ORDER BY store_sales.revenue DESC, s.store_id;
```

U proveravanoj PostgreSQL kopiji upit vraća šest prodavnica:

| Prodavnica           | Prihod u PostgreSQL-u |
| -------------------- | --------------------: |
| Brightwater Austin   |             134744.59 |
| Brightwater Atlanta  |             114394.11 |
| Brightwater Denver   |             109701.61 |
| Brightwater Boston   |              88059.98 |
| Brightwater Portland |              77074.26 |
| Brightwater Chicago  |              67209.44 |

SQLite radna kopija za isti obračun prikazuje `114394.10` za Atlantu, dok PostgreSQL prikazuje `114394.11`. U tim kopijama su `unit_price` i `discount` u SQLite-u tipa `REAL`, a u PostgreSQL-u tipa `numeric`; zato se međurezultati i zaokruživanje na graničnoj vrednosti od pola centa mogu razlikovati. Ovo je razlika numeričkog predstavljanja i zaokruživanja, a ne razlika u CTE logici. Transkript SQLite lekcije navodi oko `16200` za Chicago, ali aktuelna SQLite i PostgreSQL radna kopija daju `67209.44`; zato ove vrednosti predstavljaju proverene rezultate trenutnih baza, ne univerzalne konstante.

CTE obavlja spajanje porudžbina sa stavkama i sabiranje po `store_id`; spoljašnji upit ne mora da ponavlja tu agregaciju. Uslov `store_id IS NOT NULL` izostavlja porudžbine koje nisu dodeljene prodavnici. Uslov `status <> 'Cancelled'` takođe izostavlja redove sa `NULL` statusom, jer SQL poređenje sa `NULL` ne daje `TRUE`; proveri da li je to željeno pravilo za stvarne podatke.

### CTE u odnosu na podupit

Ista logika se često može napisati kao podupit u `FROM`. CTE joj daje ime i pomaže čitaocu da vidi redosled koraka, što je korisno kada upit kombinuje filtriranje, spajanje i agregaciju ili kada isti međurezultat treba više puta. CTE nije po definiciji čistiji ili brži: izaberi oblik koji najjasnije prikazuje poslovni postupak, a plan izvršavanja proveri kada je performansa bitna.

## 2. Više CTE koraka i česti kupci

Upit iz prethodne lekcije može prvo da sabere broj porudžbina po kupcu, a zatim da odabere kupce koji imaju najmanje 12 porudžbina:

```sql
WITH frequent_customers AS (
    SELECT
        o.customer_id,
        COUNT(*) AS order_count
    FROM public.orders AS o
    WHERE o.customer_id IS NOT NULL
    GROUP BY o.customer_id
    HAVING COUNT(*) >= 12
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    frequent_customers.order_count
FROM frequent_customers
JOIN public.customers AS c
    ON c.customer_id = frequent_customers.customer_id
ORDER BY frequent_customers.order_count DESC, c.customer_id;
```

CTE prvo proizvodi po jedan red za svakog kupca sa poznatim ID-jem i izračunatim brojem porudžbina. `HAVING` odbacuje grupe ispod praga nakon agregiranja; glavni upit zatim dodaje imena kupaca i sortira konačan rezultat. U aktuelnoj kopiji upit vraća 10 kupaca. Uslov `customer_id IS NOT NULL` je nameran: bez njega bi porudžbine bez poznatog kupca bile grupisane zajedno kao jedna `NULL` grupa.

Moguće je definisati nekoliko CTE koraka u istom `WITH` delu, na primer prvo `orders_per_customer`, zatim `frequent_customers` koji čita prvi CTE, pa završni upit. Svaki korak treba da ima jasan izlaz i stabilno ime; nemoj praviti niz CTE-jeva ako oni samo skrivaju jednostavan izraz.

## 3. Materijalizacija i plan izvršavanja u PostgreSQL-u

**Materijalizacija** znači da se rezultat CTE-ja izračuna kao zaseban međurezultat koji glavni upit zatim čita. U PostgreSQL-u 12 i novijim, običan CTE koji je čisti `SELECT`, nema volatile funkcije i koristi se jednom može se podrazumevano spojiti sa glavnim upitom (**inlining**), što planeru omogućava zajedničku optimizaciju. CTE koji se koristi više puta se podrazumevano obično materijalizuje kako se njegov rezultat ne bi ponovo računao za svako korišćenje.

PostgreSQL podržava oznake `AS MATERIALIZED (...)` i `AS NOT MATERIALIZED (...)` za kontrolu tog izbora kod primenljivih običnih CTE-jeva. `MATERIALIZED` traži zaseban međurezultat i može sprečiti optimizaciju kroz granicu CTE-ja; `NOT MATERIALIZED` dopušta spajanje u glavni upit, ali može ponoviti računanje ako se CTE koristi više puta. Oznake zato nisu opšta preporuka za ubrzanje: proveri plan pomoću `EXPLAIN` i uzmi u obzir broj referenci, količinu redova i cenu izraza. Rekurzivni CTE ima drugačiji iterativni posao i ne treba primenjivati pravila za običan CTE na njega.

Ova pravila su PostgreSQL ponašanje, ne prenosiva pretpostavka za svaki SQL dijalekt ili verziju. Za detalje i ograničenja proveri [PostgreSQL dokumentaciju za materijalizaciju CTE-ja](https://www.postgresql.org/docs/19/queries-with.html#QUERIES-WITH-CTE-MATERIALIZATION).

## 4. Rekurzivni CTE ima početni i ponavljani deo

Rekurzivni CTE sastoji se od **početnog dela** (anchor ili non-recursive term), koji pronalazi početne redove, i **rekurzivnog dela** (recursive term), koji čita CTE i traži sledeći skup redova. U PostgreSQL-u se rekurzivni oblik najavljuje pomoću `WITH RECURSIVE`:

```sql
WITH RECURSIVE ime_cte(kolona_1, kolona_2, ...) AS (
    -- početni deo
    SELECT ...

    UNION ALL

    -- rekurzivni deo: referencira ime_cte
    SELECT ...
    FROM ime_cte
    JOIN ...
)
SELECT ...
FROM ime_cte;
```

Početni i rekurzivni `SELECT` moraju da vrate isti broj kolona, u istom redosledu, sa kompatibilnim tipovima. PostgreSQL izvršava početni deo, zatim rekurzivni deo nad trenutnim skupom novootkrivenih redova i ponavlja postupak dok nova iteracija ne vrati nijedan red. SQL sintaksa je rekurzivna, ali je model izvršavanja iterativan; zato je važno razumeti koji redovi čine trenutnu „frontu“ obilaska.

```mermaid
flowchart TD
    A["Anchor: početni redovi"] --> W["Radni skup: trenutni nivo"]
    W --> R["Rekurzivni SELECT pronalazi sledeće redove"]
    R --> N["Novi radni skup"]
    N -->|ima redova| W
    N -->|prazan skup| F["Zaustavljanje; CTE sadrži akumulirane rezultate"]
```

`UNION ALL` zadržava sve redove iz svih iteracija i najčešći je izbor kada svaki put pronađeni čvor predstavlja validan deo putanje. `UNION` uklanja duplikate celih redova, ali nije univerzalna zaštita od ciklusa: ako rekurzivni red sadrži `depth` ili rastuću `path` kolonu, svaki obilazak istog čvora može i dalje dati različit red. CTE mora da ima prirodan uslov zaustavljanja ili eksplicitnu zaštitu od ciklusa.

## 5. Putanja kroz kategorije

Tabela `categories` sadrži samoreferentni odnos: `parent_id` pokazuje na `category_id` roditeljske kategorije. Početni deo nalazi korene (`parent_id IS NULL`), a rekurzivni deo pronalazi kategorije čiji je roditelj već otkriven čvor:

```sql
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT
        c.category_id,
        c.category_name,
        0
    FROM public.categories AS c
    WHERE c.parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM public.categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT
    category_id,
    path,
    depth
FROM category_tree
ORDER BY path;
```

Početna kategorija dobija dubinu `0`, njena deca `1`, a unuci `2`. Izraz `tree.path || ' > ' || c.category_name` dodaje ime novog deteta na postojeću putanju; PostgreSQL koristi `||` za spajanje tekstualnih vrednosti, kao i SQLite. Presudan je smer spoja: `c.parent_id` novog deteta poredi se sa `tree.category_id` roditelja koji je već u CTE-ju.

U proveravanoj PostgreSQL kopiji rezultat sadrži 14 kategorija i najdublji postojeći nivo je 2; putanja `Kitchen > Cookware > Frying Pans` ima dubinu `2`. Da prikažeš samo taj nivo, dodaj `WHERE depth = 2` u završni upit pre `ORDER BY`. `ORDER BY path` definiše leksikografski red konačnih redova; bez spoljnog `ORDER BY` nemoj pretpostavljati da PostgreSQL vraća redove po dubini ili redosledu obilaska.

## 6. Zaštita od ciklusa: PostgreSQL `CYCLE` i putanja ID-jeva

Običan CTE iz prethodnog primera se zaustavlja kada čvor više nema decu, ali bi se beskonačno širio ako bi podaci imali ciklus. PostgreSQL podržava klauzulu `CYCLE`, koja prati izabrane identifikatore na svakoj putanji, označava red koji zatvara ciklus i sprečava da se njegovo širenje nastavi:

```sql
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT c.category_id, c.category_name, 0
    FROM public.categories AS c
    WHERE c.parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM public.categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
CYCLE category_id SET is_cycle USING visited_category_ids
SELECT
    category_id,
    path,
    depth
FROM category_tree
WHERE NOT is_cycle
ORDER BY path;
```

`CYCLE category_id` bira ključ koji se prati; PostgreSQL doda logičku kolonu `is_cycle` i putanju `visited_category_ids`. Ako se isti `category_id` ponovo pojavi na istoj putanji, red se označi kao cikličan i ne širi se dalje. Uslov `WHERE NOT is_cycle` izbacuje taj završni red iz prikazanih rezultata. U trenutnoj Brightwater kopiji nema ciklusa, pa ova verzija vraća istih 14 kategorija kao osnovni upit.

`CYCLE` ne rešava problem nepovezanih čvorova koje početni deo ne može da dosegne. Ako ciklus nema putanju od kategorije sa `parent_id IS NULL`, obilazak iz korena ga neće prikazati; proveri integritet hijerarhije zasebno. Samoreferentni strani ključ može da potvrdi da roditeljski ID postoji, ali sam po sebi ne zabranjuje cikluse.

Kada želiš ručno da kontrolišeš posećene čvorove ili ti treba obrazac koji može da se izrazi kroz SQLAlchemy Core, čuvaj ID-jeve putanje u PostgreSQL nizu:

```sql
ARRAY[c.category_id] AS visited_ids
```

U rekurzivnom delu dodaj nov ID pomoću `array_append(tree.visited_ids, c.category_id)`, a nastavak dozvoli samo kada važi `NOT (c.category_id = ANY(tree.visited_ids))`. `ANY` proverava da li se ID pojavljuje među elementima niza, a `NOT` zaustavlja ponovno posećivanje ID-ja na istoj putanji. Za pokazni ciklični graf, SQL vežba uključuje tri ivice `1 → 2 → 3 → 1`; ručni niz ID-jeva vrati tri čvora i zaustavi obilazak pre nego što se čvor `1` doda drugi put.

## 7. Rekurzivni CTE za organizacionu strukturu

Tabela `employees` koristi `manager_id` kao samoreferentni strani ključ. Početni deo nalazi zaposlene bez rukovodioca, a rekurzivni deo pronalazi njihove neposredne izveštaje i povećava nivo:

```sql
WITH RECURSIVE employee_chain(employee_id, level) AS (
    SELECT
        e.employee_id,
        0
    FROM public.employees AS e
    WHERE e.manager_id IS NULL

    UNION ALL

    SELECT
        e.employee_id,
        chain.level + 1
    FROM public.employees AS e
    JOIN employee_chain AS chain
        ON e.manager_id = chain.employee_id
)
SELECT
    level,
    COUNT(*) AS employee_count
FROM employee_chain
GROUP BY level
ORDER BY level;
```

U aktuelnoj kopiji broj zaposlenih po nultom nivou i narednim nivoima je `1`, `2`, `7` i `31`, ukupno 41 zaposlen. Početni nivo je `0`; ako za prikaz želiš da glavni rukovodilac bude na nivou `1`, postavi `1` u anchor upitu. Rezultat opisuje samo zaposlene dostupne od početnih redova `manager_id IS NULL`; redovi u posebnoj komponenti bez korena neće biti pronađeni.

## 8. Česte greške

- **Izostaviš `RECURSIVE`:** rekurzivni CTE mora biti najavljen sa `WITH RECURSIVE`.
- **Nema početnog dela:** bez početnih redova nema odakle da počne obilazak.
- **Spoj roditelja i deteta je obrnut:** dete se povezuje tako što se njegov `parent_id` poklapa sa ID-jem roditelja koji je već pronađen.
- **Kolone nisu usklađene:** anchor i rekurzivni `SELECT` moraju da daju isti broj, redosled i kompatibilne tipove kolona.
- **Očekuješ da `UNION` uvek prekine ciklus:** ako se `depth` ili `path` menja pri svakom obilasku, ceo red je nov i duplikat se ne uklanja.
- **Nema uslova za zaustavljanje ili zaštite od ciklusa:** koristi prirodno iscrpljivanje dece, PostgreSQL `CYCLE` ili pouzdanu putanju posećenih ključeva.
- **Polaziš samo od korena, a pretpostavljaš da ćeš videti svaki red:** ciklusi i redovi bez putanje od korena zahtevaju zasebnu proveru integriteta.
- **Pretpostaviš redosled bez završnog `ORDER BY`:** radni redosled rekurzije nije ugovor o redosledu konačnog rezultata.
- **CTE smatraš trajnom ili uvek materijalizovanom tabelom:** njegovo ime važi za jednu naredbu, a običan CTE PostgreSQL može da optimizuje zajedno sa glavnim upitom.

## Šta treba temeljno usvojiti

Temeljno nauči prenosivi obrazac `WITH`, svrhu imenovanog međurezultata, podelu rekurzije na anchor i rekurzivni deo, način na koji veza pronalazi sledeći nivo i uslove koji garantuju završetak. Za svaki hijerarhijski upit proveri polazne čvorove, smer veze roditelj–dete, tipove izlaznih kolona, sortiranje i mogućnost ciklusa.

Kao PostgreSQL specifičnosti prepoznaj ponašanje materijalizacije običnih CTE-jeva, oznake `MATERIALIZED`/`NOT MATERIALIZED`, klauzulu `CYCLE` i nizove koji se koriste za ručnu zaštitu putanje. Za SQLite je dovoljno da razumeš praktičan ekvivalent preko `printf()`/`instr()` ili druge bezbedne putanje ID-jeva; ne moraš da pamtiš PostgreSQL interne planove izvršavanja.

## Veza sa SQLAlchemy 2.0

Potpun izvršivi primer nalazi se u [08_common_table_expressions_including_recursive_ctes.py](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_ctes.py), a pokretanje u [README-u PostgreSQL Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md#bezbedna-konekcija). SQLAlchemy Core pravi običan CTE pomoću `.cte("ime")`, a rekurzivni CTE pomoću `.cte("ime", recursive=True)`; `union_all()` dodaje rekurzivni deo, dok `.c` pristupa kolonama CTE-ja. `aliased()` daje poseban identitet modelu deteta ili izveštaja koji se ponavlja u samospoju.

SQLAlchemy Core ne menja semantiku PostgreSQL-a: anchor i rekurzivni izraz i dalje moraju imati usklađene kolone i tipove, a putanja mora zaustaviti cikličnu ekspanziju. Primer zato gradi PostgreSQL `ARRAY` posećenih ID-jeva i eksplicitno odbacuje dete koje je već u trenutnoj putanji:

```python
from sqlalchemy import Integer, any_, func, literal, select
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.orm import aliased

category_tree = (
    select(
        Category.category_id.label("category_id"),
        Category.category_name.label("path"),
        literal(0).label("depth"),
        func.array_append(
            literal([], type_=ARRAY(Integer)),
            Category.category_id,
        ).label("visited_ids"),
    )
    .where(Category.parent_id.is_(None))
    .cte("category_tree", recursive=True)
)
child = aliased(Category, name="child")
category_tree = category_tree.union_all(
    select(
        child.category_id,
        category_tree.c.path + " > " + child.category_name,
        category_tree.c.depth + 1,
        func.array_append(category_tree.c.visited_ids, child.category_id),
    )
    .select_from(child)
    .join(category_tree, child.parent_id == category_tree.c.category_id)
    .where(~(child.category_id == any_(category_tree.c.visited_ids)))
)
```

Negacija izraza `child.category_id == any_(...)` znači da se rekurzija nastavlja samo ako ID deteta nije već u nizu posećenih ID-jeva. Kompletna vežba demonstrira i prodaju po prodavnici, nivoe zaposlenih i česte kupce, a koristi `SessionLocal` koji je podešen za read-only pristup postojećoj Brightwater PostgreSQL bazi.
