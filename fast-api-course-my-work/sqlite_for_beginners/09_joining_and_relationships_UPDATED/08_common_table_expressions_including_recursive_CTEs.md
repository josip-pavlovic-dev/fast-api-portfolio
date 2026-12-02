# 08 — Common Table Expressions (CTE), uključujući rekurzivne CTE-je

## Cilj lekcije

Common Table Expression (CTE), odnosno zajednički tabelarni izraz, jeste imenovani upit definisan na početku SQL naredbe pomoću `WITH`. Može da razloži duži upit na čitljive korake i da se koristi kao izvor redova u glavnom upitu. Rekurzivni CTE koristi početni skup redova, pa ponavlja deo upita nad već pronađenim redovima; time može da prolazi kroz hijerarhiju kao što su kategorije i organizaciona struktura.

U ovoj lekciji ćemo:

- izračunati prodaju po prodavnici u običnom CTE-ju;
- izgraditi putanju kroz hijerarhiju kategorija pomoću `WITH RECURSIVE`;
- izbrojati nivoe u lancu rukovodilaca i zaposlenih;
- preraditi upit za česte kupce kao CTE.

Primeri su provereni read-only nad `brightwater_practice.db`.

Prethodna lekcija: [podupiti](./07_subqueries.md).

Sledeća lekcija: [`UNION`, `INTERSECT` i `EXCEPT`](./09_UNION_INTERSECT_AND_EXCEPT.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/21_ctes.sql>). Rešeni upiti su u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql).

---

## 1. Običan CTE daje ime međukoraku

Osnovna sintaksa je:

```sql
WITH ime_cte AS (
    SELECT ...
)
SELECT ...
FROM ime_cte;
```

CTE se definiše pre glavnog upita i može se koristiti kao tabela u tom upitu. Njegove izabrane kolone dostupne su spoljašnjem upitu, a mogu se kvalifikovati imenom CTE-ja, na primer `sales.store_id`. CTE nije trajna tabela niti pogled: njegovo ime važi samo u jednoj SQL naredbi.

Moguće je definisati nekoliko CTE-jeva odvojenih zarezima; kasniji CTE i glavni upit mogu da koriste ranije definisane CTE-jeve. Koristi izražajna imena i alias-e kolona kako bi bilo jasno šta svaki korak proizvodi.

### Prodaja po prodavnici

CTE `sales` prvo sabira vrednost stavki porudžbina po `store_id`; glavni upit zatim dodaje naziv prodavnice:

```sql
WITH sales AS (
    SELECT
        o.store_id,
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id
)
SELECT
    s.store_name,
    ROUND(sales.revenue, 2) AS revenue
FROM sales
JOIN stores AS s
    ON s.store_id = sales.store_id
ORDER BY sales.revenue DESC, s.store_id;
```

CTE-ju pripadaju poslovi spajanja porudžbina sa stavkama i sabiranja iznosa po prodavnici. Glavni upit ne mora ponavljati tu logiku: povezuje već sažete rezultate sa `stores` da bi prikazao ime.

U proveravanoj kopiji rezultati su:

| store_name           |   revenue |
| -------------------- | --------: |
| Brightwater Austin   | 134744.59 |
| Brightwater Atlanta  | 114394.10 |
| Brightwater Denver   | 109701.61 |
| Brightwater Boston   |  88059.98 |
| Brightwater Portland |  77074.26 |
| Brightwater Chicago  |  67209.44 |

Transkript navodi oko `16200` za Chicago, dok ista logika nad trenutnom Brightwater radnom kopijom vraća `67209.44`. To je razlika u podacima, ne zaokruživanje; ovde su zabeleženi rezultati stvarno proverene kopije.

Izraz za prihod računa svaku stavku kao količina × jedinična cena × (1 − popust). Uslov `store_id IS NOT NULL` isključuje porudžbine koje nisu dodeljene konkretnoj prodavnici, a `status <> 'Cancelled'` isključuje otkazane porudžbine. U SQL-u poređenje sa `NULL` daje `NULL`, pa bi redovi sa nepoznatim statusom takođe bili izostavljeni; u ovoj radnoj kopiji statusi nisu `NULL`.

### CTE je alat za čitljivost, ne garancija ubrzanja

Običan CTE obično može da se napiše i kao podupit u `FROM`. CTE daje koraku ime i olakšava čitanje ili ponovno korišćenje u istoj naredbi, ali ne znači da SQLite mora da napravi fizičku privremenu tabelu. Optimizator može CTE da ugradi u glavni upit ili da izabere drugi plan. Zato nemoj pretpostaviti da je CTE sam po sebi brži; za performanse proveri plan izvršavanja i indekse.

---

## 2. Rekurzivni CTE: početni i rekurzivni deo

Rekurzivni CTE u SQLite-u koristi oblik:

```sql
WITH RECURSIVE ime_cte(kolona_1, kolona_2, ...) AS (
    -- početni (anchor) upit
    SELECT ...

    UNION ALL

    -- rekurzivni upit koji čita ime_cte
    SELECT ...
    FROM ime_cte
    JOIN ...
)
SELECT ...
FROM ime_cte;
```

Rekurzivni CTE ima dva konceptualna dela:

1. **Početni deo (anchor)** pronalazi početni red ili redove; u hijerarhiji su to najčešće koreni.
2. **Rekurzivni deo** spaja sledeće redove sa rezultatima već pronađenim u CTE-ju i pravi naredni nivo.

SQLite ponavlja rekurzivni korak dok rekurzivni deo više ne proizvodi sledeće redove. Završni upit čita skup koji je tako izgrađen. Broj kolona i njihov redosled u početnom i rekurzivnom `SELECT` delu moraju da se poklapaju.

---

## 3. Putanja kroz hijerarhiju kategorija

U `categories` svaka potkategorija čuva roditeljski `category_id` u `parent_id`. Početni deo pronalazi sve korene; rekurzivni deo pronalazi kategorije čiji je roditelj jedan od već pronađenih čvorova:

```sql
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT
        category_id,
        category_name,
        0
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM categories AS c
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

- Početni kategoriji imaju dubinu `0`.
- Njihova neposredna deca imaju dubinu `1`, a unuci dubinu `2`.
- `tree.path || ' > ' || c.category_name` dopisuje ime deteta na postojeću putanju. `||` je SQLite operator za konkatenaciju teksta.
- Usmerenje JOIN-a je važno: roditeljski ID **novog deteta** (`c.parent_id`) mora da bude jednak ID-ju roditelja koji je već u CTE-ju (`tree.category_id`).

U proveravanoj kopiji CTE vraća 14 kategorija i najdublji postojeći nivo je 2. Putanja `Kitchen > Cookware > Frying Pans` je na dubini 2. Da bi se prikazale samo kategorije na toj dubini:

```sql
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT category_id, category_name, 0
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT c.category_id, tree.path || ' > ' || c.category_name, tree.depth + 1
    FROM categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT category_id, path, depth
FROM category_tree
WHERE depth = 2
ORDER BY path;
```

Trenutno rezultat sadrži `Kitchen > Cookware > Frying Pans` i `Kitchen > Cookware > Saucepans`.

`ORDER BY path` sortira konačne rezultatne redove. Nemoj pretpostaviti da bez njega CTE vraća redove po nivou, po redu pronalaženja ili po redosledu kojim je SQLite interno obilazio stablo.

---

## 4. Rekurzivni CTE za organizacionu strukturu

Ista tehnika radi za zaposlene: početni deo pronalazi zaposlene bez rukovodioca, a rekurzivni deo dodaje njihove neposredne izveštaje:

```sql
WITH RECURSIVE employee_chain(employee_id, level) AS (
    SELECT
        employee_id,
        0
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT
        e.employee_id,
        chain.level + 1
    FROM employees AS e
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

U Brightwater kopiji broj zaposlenih po nivou je:

| level | employee_count |
| ----: | -------------: |
|     0 |              1 |
|     1 |              2 |
|     2 |              7 |
|     3 |             31 |

`level` ovde počinje od nule. Ako želiš da koren bude nivo 1, početni `SELECT` može da postavi `1` umesto `0`; tada se i svi ostali nivoi pomeraju za jedan.

Ovaj rezultat opisuje samo zaposlene dostupne od početnih redova `manager_id IS NULL`. Zaposleni sa nepostojećim roditeljem ili u zasebnom ciklusu ne bi bili dosegnuti od korena. Proveri integritet hijerarhije, umesto da pretpostaviš da rekurzivni CTE automatski pronalazi svaki red.

---

## 5. Rekurzija, `UNION ALL` i ciklusi

`UNION ALL` zadržava sve redove proizvedene u svakoj iteraciji i ne pokušava da ukloni duplikate. U stablu gde svaki čvor ima jednog roditelja to je uobičajen izbor. Zamena sa `UNION` uklanja ponovljene **cele redove**, što može povećati trošak. `UNION` nije opšta zaštita od ciklusa: ako rekurzivni red sadrži rastuću dubinu ili putanju, svaki obilazak ciklusa i dalje pravi različit red.

Rekurzija mora imati prirodan uslov zaustavljanja — na primer, čvorovi bez dece više ne stvaraju nove redove. Ako podaci mogu sadržati ciklus, dodaj eksplicitno otkrivanje već posećenih čvorova ili ograničenje dubine. Primer ispod prati ID-jeve duž putanje i ne obilazi isti ID ponovo:

```sql
WITH RECURSIVE category_tree(category_id, path, depth, visited_ids) AS (
    SELECT
        category_id,
        category_name,
        0,
        printf(',%d,', category_id)
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1,
        tree.visited_ids || c.category_id || ','
    FROM categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
    WHERE instr(tree.visited_ids, printf(',%d,', c.category_id)) = 0
)
SELECT category_id, path, depth
FROM category_tree
ORDER BY path;
```

Razdeljivači oko ID-ja (`,13,`) sprečavaju da, na primer, ID `3` bude pogrešno prepoznat kao već posećen zato što se u putanji nalazi ID `13`. U stvarnim hijerarhijama izaberi obilazak koji odgovara tipu ključa i načinu na koji su vrednosti kodirane.

Root-based obilazak ne prikazuje čvorove iz ciklusa koji nemaju putanju od korena. To nije dokaz da ciklus ne postoji; za proveru celovitosti podataka potrebna je posebna kontrola. Ograničenje maksimalne dubine može biti dodatna zaštita, ali može i tiho izostaviti ispravne duboke grane, zato ga ne koristi kao zamenu za razumevanje strukture.

---

## 6. Vežba: česti kupci kao CTE

Upit iz prethodne lekcije može prvo da izračuna broj porudžbina po kupcu u CTE-ju, a zatim da doda imena i primeni prag:

```sql
WITH frequent_customers AS (
    SELECT
        customer_id,
        COUNT(*) AS order_count
    FROM orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
    HAVING COUNT(*) >= 12
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    frequent_customers.order_count
FROM frequent_customers
JOIN customers AS c
    ON c.customer_id = frequent_customers.customer_id
ORDER BY frequent_customers.order_count DESC, c.customer_id;
```

Rezultat je istih 10 kupaca kao u prethodnoj lekciji. CTE izdvaja agregaciju u imenovani korak, a spoljni upit se bavi povezivanjem imena i sortiranjem. `customer_id IS NOT NULL` sprečava da se sve porudžbine bez poznatog kupca tretiraju kao jedan kupac.

---

## 7. Česte greške

- **Zaboraviš ključnu reč `RECURSIVE`:** rekurzivni CTE mora da se najavi sa `WITH RECURSIVE`.
- **Nedostaje početni deo:** bez korenskih/početnih redova nema odakle da počne obilazak.
- **Pogrešno povežeš roditelja i dete:** dete treba da se poveže preko svog `parent_id` sa već otkrivenim roditeljskim ID-jem.
- **Broj ili redosled kolona se ne podudara:** početni i rekurzivni `SELECT` moraju da daju istu strukturu.
- **Pretpostaviš da `UNION` rešava svaki ciklus:** ako se menja `depth` ili `path`, svaki prolaz može i dalje biti različit.
- **Ne postoji zaustavljanje u cikličnoj strukturi:** otkrij ponovljene ključeve ili uvedi opravdanu granicu dubine.
- **Izjednačiš CTE sa trajnom ili uvek materijalizovanom tabelom:** CTE važi samo za jednu naredbu; fizički plan određuje SQLite.
- **Očekuješ definisan redosled bez spoljnog `ORDER BY`:** dodaj eksplicitan redosled za konačne rezultate.
- **CTE polazi samo od korena, a neki podaci nisu povezani s korenom:** takvi redovi neće se pojaviti; proveri roditeljske ključeve i cikluse.

---

## Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [08_common_table_expressions_including_recursive_CTEs.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Izvrši CTE za prihod prodavnica i rekurzivni CTE za kategorije; proveri početni red i korak rekurzije.

SQLAlchemy 2.0 pravi običan CTE pomoću `.cte("ime")`. Rekurzivni CTE počinje sa `.cte("ime", recursive=True)`, a nastavak se dodaje preko `.union_all(...)`. Kolone CTE-ja pristupaju se preko `.c`, na primer `category_tree.c.category_id`.

```python
from sqlalchemy import func, literal, select
from sqlalchemy.orm import aliased

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Employee, Order, OrderItem, Store

store_sales = (
    select(
        Order.store_id.label("store_id"),
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        ).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.store_id.is_not(None), Order.status != "Cancelled")
    .group_by(Order.store_id)
    .cte("store_sales")
)
sales_by_store = (
    select(
        Store.store_name,
        func.round(store_sales.c.revenue, 2).label("revenue"),
    )
    .join(store_sales, store_sales.c.store_id == Store.store_id)
    .order_by(store_sales.c.revenue.desc(), Store.store_id)
)

category_tree = (
    select(
        Category.category_id.label("category_id"),
        Category.category_name.label("path"),
        literal(0).label("depth"),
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
    )
    .select_from(child)
    .join(category_tree, child.parent_id == category_tree.c.category_id)
)
category_paths = (
    select(category_tree.c.category_id, category_tree.c.path, category_tree.c.depth)
    .order_by(category_tree.c.path)
)

employee_chain = (
    select(
        Employee.employee_id.label("employee_id"),
        literal(0).label("level"),
    )
    .where(Employee.manager_id.is_(None))
    .cte("employee_chain", recursive=True)
)
report = aliased(Employee, name="report")
employee_chain = employee_chain.union_all(
    select(report.employee_id, employee_chain.c.level + 1)
    .select_from(report)
    .join(employee_chain, report.manager_id == employee_chain.c.employee_id)
)
employees_per_level = (
    select(employee_chain.c.level, func.count().label("employee_count"))
    .group_by(employee_chain.c.level)
    .order_by(employee_chain.c.level)
)

with SessionLocal() as session:
    print(session.execute(sales_by_store).all())
    print(session.execute(category_paths).all())
    print(session.execute(employees_per_level).all())
```

`.cte(..., recursive=True)` i `.union_all()` zadržavaju isti početni/rekurzivni obrazac kao u SQL-u; SQLAlchemy ne uklanja potrebu za pravilnim spojem ni za zaštitom od ciklusa u podacima. Primeri su upiti za čitanje, a `SessionLocal` koristi Brightwater radnu kopiju read-only.
