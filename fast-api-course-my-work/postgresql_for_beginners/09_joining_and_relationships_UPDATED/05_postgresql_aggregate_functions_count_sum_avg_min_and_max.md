# 05 — Agregatne funkcije `COUNT`, `SUM`, `AVG`, `MIN` i `MAX` u PostgreSQL-u

## Cilj lekcije

Dosadašnji upiti uglavnom su vraćali redove tabela ili njihove kombinacije. **Agregatna funkcija** obrađuje vrednosti iz više ulaznih redova i sažima ih u rezultat, na primer broj stavki, ukupan broj prodatih jedinica, prosečnu cenu ili najveću cenu. U ovoj lekciji koristimo `COUNT`, `SUM`, `AVG`, `MIN` i `MAX`, a zatim proveravamo kako `NULL`, tipovi podataka, ponderisanje i prazni skupovi menjaju tumačenje rezultata.

Primeri su prilagođeni Brightwater PostgreSQL šemi i provereni nad bazom `brightwater_postgresql_practice` na portu `5433`. PostgreSQL kopija koristi `numeric` za cene i popuste, `integer` za količine, a datumi i drugi tipovi su prilagođeni uvozu iz SQLite-a.

Prethodna lekcija: [`SELF JOIN` i `CROSS JOIN`](./04_postgresql_self_joins_and_cross_joins.md). Ova tema prati [SQLite lekciju 05](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md). Sledeća PostgreSQL lekcija obrađuje [`GROUP BY`, `HAVING` i `STRING_AGG()`](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md) u paru sa SQLite kursom.

## Priprema i pokretanje

SQL skripta sadrži samo `SELECT` upite i može se pokretati blok po blok pomoću **Run Selected Query**. Iz korena repozitorijuma može se pokrenuti i preko `psql`-a:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/05_postgresql_aggregate_functions_count_sum_avg_min_and_max.sql
```

Navedi port `5433`; port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Zaseban CLI `.txt` fajl nije potreban jer lekcija ne uvodi posebne `psql` meta-komande; koristi postojeći SQL editor ili standardni `psql` poziv.

## 1. Kako rade agregatne funkcije?

Agregat prima vrednosti iz skupa ulaznih redova i izračunava sažetak. U upitu bez `GROUP BY`, svi redovi koji prođu `WHERE` pripadaju jednoj grupi, pa PostgreSQL vraća jedan rezultatni red sa agregatima. `WHERE` zato utiče na vrednosti koje ulaze u izračunavanje; `ORDER BY` određuje redosled izlaznih redova, ali ne menja zbir ili prosek.

```sql
SELECT
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units,
    AVG(oi.unit_price) AS average_line_price
FROM public.order_items AS oi;
```

Upit ne vraća jedan red za svaku stavku. Vraća jedan red sa brojem ulaznih stavki, zbirom količina i prosečnom jediničnom cenom po redu stavke. U narednoj lekciji `GROUP BY` će podeliti ulaz u više grupa, pa će se agregatni rezultat izračunati posebno za svaku grupu.

| Izraz                                 | Šta računa                                                              |
| ------------------------------------- | ----------------------------------------------------------------------- |
| `COUNT(*)`                            | Sve ulazne redove, uključujući redove sa `NULL` vrednostima u kolonama. |
| `COUNT(expression)`                   | Broj ulaznih redova u kojima izraz nije `NULL`.                         |
| `COUNT(DISTINCT expression)`          | Broj različitih nenultih vrednosti izraza.                              |
| `SUM(expression)`                     | Zbir nenultih vrednosti izraza.                                         |
| `AVG(expression)`                     | Aritmetičku sredinu nenultih vrednosti izraza.                          |
| `MIN(expression)` / `MAX(expression)` | Najmanju / najveću nenultu vrednost prema tipu i pravilima poređenja.   |

`NULL` nije nula niti prazna vrednost koju agregat može da tumači po želji. `COUNT(*)` broji red bez obzira na vrednosti kolona, dok `COUNT(expression)`, `SUM`, `AVG`, `MIN` i `MAX` ne koriste argumente koji su `NULL`.

```mermaid
flowchart LR
    Rows["Redovi iz FROM/JOIN"] --> Filter["WHERE uklanja redove"]
    Filter --> Values["Agregat obrađuje preostale vrednosti"]
    Values --> Result["Jedan sažet rezultatni red bez GROUP BY"]
```

## 2. Broj stavki, jedinice, prodaja i cene

Tabela `order_items` sadrži po jedan red za svaku stavku porudžbine. Zbog toga `COUNT(*)` broji **linije stavki**, a `SUM(quantity)` sabira fizičke jedinice proizvoda. Prodaja posle popusta računa se za svaku stavku kao količina puta jedinična cena puta procenat cene koji ostaje nakon popusta:

```sql
SELECT
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS sales_after_discount,
    ROUND(AVG(oi.unit_price), 2) AS average_line_price,
    MIN(oi.unit_price) AS minimum_line_price,
    MAX(oi.unit_price) AS maximum_line_price
FROM public.order_items AS oi;
```

Rezultat proveravane kopije je 6826 linija, 17067 jedinica, prodaja `1135477.02`, prosečna cena po redu `67.33`, najniža jedinična cena `12.00` i najviša `899.00`.

- `COUNT(*)` broji redove u `order_items`, a ne broj porudžbina.
- `SUM(quantity)` sabira količine, zato je 17067 veće od 6826 linija.
- `SUM(quantity * unit_price * (1 - discount))` računa iznos nakon popusta; popust `0.10` predstavlja 10%, pa se plaća `1 - 0.10`, odnosno 90% cene.
- `AVG(unit_price)` računa prosek jedinične cene po redu stavke. Svaki red ima jednaku težinu; količina i popust ne menjaju taj prosek.
- `MIN` i `MAX` nalaze granice jediničnih cena; ne sabiraju ih sa količinom.

U Brightwater PostgreSQL šemi `unit_price` je `numeric(10,2)`, a `discount` je `numeric(5,2)`. Zato se izračunati iznosi obrađuju decimalnom `numeric` aritmetikom, umesto približnim `REAL` vrednostima koje koristi SQLite radna kopija. PostgreSQL `ROUND(numeric, 2)` zaokružuje numerički rezultat na dve decimale; formatiranje broja za prikaz valute i dalje je zaseban zadatak klijenta.

### Prosek po redu naspram ponderisanog iznosa po jedinici

`AVG(unit_price)` daje prosečnu cenu reda stavke: red sa količinom 1 i red sa količinom 10 dobijaju istu težinu. Ako je pitanje prosečan plaćeni iznos **po jedinici**, svaku cenu treba ponderisati količinom:

```sql
SELECT
    AVG(oi.unit_price) AS average_line_price,
    SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
        / SUM(oi.quantity) AS weighted_paid_per_unit
FROM public.order_items AS oi;
```

U proveravanoj kopiji prosek po redu je približno `67.32935`, dok je ponderisani plaćeni iznos po jedinici približno `66.53056`. To su različiti pokazatelji, ne različita zaokruživanja istog izračuna. Ponderisani rezultat računa ukupan iznos posle popusta podeljen ukupnim brojem jedinica.

## 3. `NULL`, proseci i nedostajuća veličina prodavnice

U tabeli `stores`, veličina jedne prodavnice nije zabeležena:

```sql
SELECT
    COUNT(*) AS store_rows,
    COUNT(s.sq_ft) AS sizes_present,
    SUM(s.sq_ft) AS known_square_feet,
    AVG(s.sq_ft) AS average_known_size,
    SUM(s.sq_ft) / 6::numeric AS total_divided_by_six
FROM public.stores AS s;
```

Rezultat je šest redova prodavnica, pet poznatih veličina, zbir `57000`, prosek poznatih veličina `11400` i zbir podeljen sa šest `9500`. Prodavnica bez površine je Brightwater Chicago.

- `COUNT(*) = 6` broji sve prodavnice.
- `COUNT(sq_ft) = 5` broji samo redove sa poznatom površinom.
- `AVG(sq_ft) = 11400` deli zbir pet poznatih veličina sa pet, jer `AVG` ignoriše `NULL`.
- `SUM(sq_ft) / 6::numeric = 9500` ručno deli zbir sa brojem svih prodavnica. Takav prosek ima smisla samo ako je poslovna pretpostavka da se nedostajuća površina računa kao nula.

`NULL` površina ne dokazuje da prodavnica ima nula kvadratnih stopa. `AVG(sq_ft)` odgovara na pitanje „kolika je prosečna veličina tamo gde je veličina poznata?“. Deljenje sa šest odgovara na drugo pitanje i matematički tretira nedostajući podatak kao nulu, pa to ne treba raditi bez odgovarajućeg poslovnog pravila.

### Brojilac i imenilac proseka

Aritmetički prosek je zbir vrednosti podeljen brojem vrednosti koje su ušle u zbir. Za `AVG(sq_ft)` imenilac je pet, ne šest, jer jedan red ima `NULL`. Koristi `AVG(expression)` kada želiš ovo standardno ponašanje. Ručni `SUM(expression) / count` može promeniti značenje, naročito ako se ručno izabrani `count` razlikuje od broja nenultih vrednosti.

PostgreSQL dodatno razlikuje celobrojno i decimalno deljenje. `SUM(quantity)` i `COUNT(*)` su `bigint`; deljenje jednog `bigint` rezultata drugim daje celobrojni količnik, pa se decimalni deo odbacuje. `AVG(quantity)` nad `integer` vrednostima, naprotiv, vraća `numeric`:

```sql
SELECT
    SUM(oi.quantity) / COUNT(*) AS integer_quotient,
    AVG(oi.quantity) AS numeric_average,
    pg_typeof(SUM(oi.quantity) / COUNT(*)) AS quotient_type,
    pg_typeof(AVG(oi.quantity)) AS average_type
FROM public.order_items AS oi;
```

U proveravanoj kopiji količnik `SUM(quantity) / COUNT(*)` je `2` tipa `bigint`, a `AVG(quantity)` je približno `2.500293` tipa `numeric`. Ako ručno deliš celobrojne agregate i želiš decimalni rezultat, kastuj jednu stranu na `numeric`, na primer `SUM(quantity)::numeric / COUNT(*)`. Kod `AVG(integer)` kast nije potreban da bi se sačuvao decimalni deo.

## 4. `COUNT(*)`, `COUNT(kolona)` i `COUNT(DISTINCT ...)`

Kolona `orders.customer_id` može biti `NULL`. Ovim upitom možemo razlikovati ukupan broj porudžbina, broj porudžbina sa navedenim kupcem i broj različitih kupaca koji se pojavljuju u porudžbinama:

```sql
SELECT
    COUNT(*) AS all_orders,
    COUNT(o.customer_id) AS orders_with_customer,
    COUNT(DISTINCT o.customer_id) AS unique_customers_in_orders
FROM public.orders AS o;
```

U proveravanoj kopiji rezultat je 3413 ukupnih porudžbina, 2941 sa kupcem i 496 različitih nenultih ID-jeva kupaca.

`COUNT(*)` broji svih 3413 redova. `COUNT(customer_id)` preskače 472 vrednosti koje su `NULL`. `COUNT(DISTINCT customer_id)` zatim broji različite nenulte ID-jeve; ponovljene porudžbine istog kupca ne povećavaju rezultat. Ovaj broj nije nužno ukupan broj redova tabele `customers`: broje se samo kupci koji se pojavljuju u skupu porudžbina koji je prošao filtere.

`DISTINCT` unutar agregata uklanja ponovljene **vrednosti argumenta**, a ne redove ili poslovne događaje. `SUM(DISTINCT quantity)` zato sabira svaku različitu količinu jednom; to obično nije ukupno prodatih jedinica. Ako se broj redova neočekivano uvećao posle `JOIN`-a, nemoj to automatski „popravljati“ pomoću `DISTINCT`; prvo utvrdi šta jedan rezultatni red predstavlja.

## 5. Agregati nad redovima za konkretan proizvod

Proizvod `7`, `Dutch Oven 6qt`, pojavljuje se u više stavki porudžbina. Agregatni upit može izračunati broj linija, ukupne jedinice, prosečan popust po liniji i ponderisani popust po jedinici:

```sql
SELECT
    p.product_id,
    p.product_name,
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units_sold,
    AVG(oi.discount) AS average_discount_fraction,
    ROUND(AVG(oi.discount) * 100, 2) AS average_discount_percent,
    SUM(oi.quantity * oi.discount) / SUM(oi.quantity)
        AS weighted_discount_fraction
FROM public.order_items AS oi
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
WHERE p.product_id = 7
GROUP BY p.product_id, p.product_name;
```

U proveravanoj kopiji proizvod 7 ima 89 linija i 199 prodatih jedinica. Prosečan popust po liniji je približno `2.08%`, dok je ponderisani popust po jedinici približno `1.6583%` odnosno `1.66%`. `AVG(discount)` daje svakom redu stavke jednaku težinu, dok ponderisani izraz uzima u obzir količinu u svakom redu.

Primer koristi `GROUP BY` zato što uz agregate vraća i ID i naziv proizvoda. Detaljno grupisanje obrađuje sledeća lekcija; ovde je dovoljno primetiti da `WHERE` prvo ograničava ulaz na proizvod 7, a agregati zatim sažimaju te redove.

## 6. Prazan skup naspram redova sa svim vrednostima `NULL`

Agregatni upit bez `GROUP BY` vraća jedan rezultatni red i kada `WHERE` ukloni sve ulazne redove:

```sql
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input;
```

Za prazan ulaz `COUNT(*)` i `COUNT(value)` su `0`, a `SUM`, `AVG`, `MIN` i `MAX` su `NULL`. Ako redovi postoje, ali su svi argumenti `NULL`, `COUNT(*)` broji te redove, dok je `COUNT(value)` nula, a ostali agregati nad `value` su `NULL`:

```sql
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null_input(value);
```

Oba primera vraćaju po jedan sažeti rezultatni red, ali se razlikuju u `COUNT(*)`: prazan skup ima nula ulaznih redova, a drugi skup ima dva. Ako je `NULL` za konkretan poslovni izveštaj zaista jednak nuli, rezultat možeš eksplicitno prilagoditi pomoću `COALESCE(SUM(value), 0::numeric)`. Nemoj menjati nedostajuću vrednost u nulu automatski: „nepoznato“ i „poznata nula“ nisu ista informacija.

SQLite ima posebnu agregatnu funkciju `TOTAL()`, koja nad praznim ulazom vraća `0.0`; PostgreSQL nema `TOTAL()`. Prenosivi obrazac za namerno pretvaranje praznog zbira u nulu je `COALESCE(SUM(expression), 0)`, uz odgovarajući tip konstante kada je potrebna precizna `numeric` vrednost.

## 7. PostgreSQL tipovi rezultata i preciznost

Agregatni rezultat ima tip određen PostgreSQL pravilima za funkciju i ulazni tip. Za kolone ove lekcije najvažnije je:

| Izraz u Brightwater šemi                     | Tip rezultata | Značenje                                                   |
| -------------------------------------------- | ------------- | ---------------------------------------------------------- |
| `COUNT(*)`, `COUNT(expression)`              | `bigint`      | Broj redova ili nenultih vrednosti.                        |
| `SUM(integer_column)`                        | `bigint`      | Zbir celobrojnih količina ili površina.                    |
| `AVG(integer_column)`                        | `numeric`     | Prosek celobrojnih vrednosti može imati decimalni deo.     |
| `SUM(numeric_column)`, `AVG(numeric_column)` | `numeric`     | Zbir i prosek cena/popusta ostaju decimalni.               |
| `MIN(expression)`, `MAX(expression)`         | Tip izraza    | Vraća se najmanja ili najveća vrednost odgovarajućeg tipa. |

U Brightwater bazi `quantity` i `sq_ft` su `integer`, dok su `unit_price` i `discount` tipa `numeric`. PostgreSQL zato vraća `SUM(quantity)` kao `bigint`, ali `AVG(quantity)` kao `numeric`. Sa SQLAlchemy/`psycopg`, `numeric` rezultat stiže u Python kao `Decimal`, dok su `COUNT` i celobrojni zbirovi Python `int`.

Izbegavaj Python `float` kada obrađuješ novčane `Decimal` rezultate. Ako je u SQLAlchemy izrazu potreban delilac za decimalni prosek, tip delioca eksplicitno postavi pomoću `cast(..., Numeric)` umesto da proslediš decimalni Python `float`; time se čuva nameravana SQL aritmetika i `Decimal` rezultat.

SQLite drugačije određuje tipove agregatnih rezultata zbog fleksibilnog tipiziranja: `AVG()` vraća floating-point vrednost, a ponašanje `SUM()` zavisi od ulaznih storage klasa. PostgreSQL zahteva tipizovan numerički izraz, pa poziv `AVG()` nad `text` kolonom neće tiho pretvoriti neispravan tekst u nulu. Ako su brojevi sačuvani kao tekst, konverzija u `numeric` mora biti eksplicitna i nevalidan zapis će prijaviti grešku.

## 8. `JOIN` i agregiranje

Agregati obrađuju rezultat celog `FROM`/`JOIN` dela, ne samo redove jedne izvorne tabele. Ako se `order_items` spoji sa drugom tabelom tako da jedna stavka dobije više poklapanja, njena količina ili cena može se pojaviti više puta u skupu koji `SUM` ili `AVG` obrađuje. Pre izračunavanja zato utvrdi šta predstavlja jedan ulazni red i proveri kardinalnost spoja.

`DISTINCT` unutar agregata nije univerzalno rešenje za umnožavanje izazvano pogrešnim spojem. Na primer, `SUM(DISTINCT quantity)` uklanja ponovljene brojčane količine čak i kada su te količine iz različitih legitimnih stavki. Ispravi uslov ili nivo agregiranja, a ne samo simptom u rezultatu.

## Česte greške

- **Mešaš broj linija i broj jedinica:** `COUNT(*)` broji redove stavki, dok `SUM(quantity)` broji količinu proizvoda.
- **Koristiš `COUNT(kolona)` kada želiš sve redove:** redovi u kojima je ta kolona `NULL` neće biti uračunati.
- **Tumačiš `COUNT(DISTINCT foreign_key)` kao ukupan broj roditelja:** broje se samo jedinstveni nenulti ID-jevi prisutni u filtriranom skupu.
- **Pretpostaviš da je `AVG(unit_price)` ponderisan količinom:** svaki red ulazi jednom; prosek po jedinici zahteva eksplicitne težine kao što je `quantity`.
- **Računaš celobrojne agregate deljenjem bez kastovanja:** deljenje `bigint` sa `bigint` daje celobrojni količnik; koristi `AVG(integer)` ili kastuj stranu na `numeric`.
- **Zameniš `NULL` nulom bez poslovnog razloga:** nula učestvuje u proseku, dok se `NULL` ignoriše.
- **Pokušavaš `TOTAL()` u PostgreSQL-u:** to je SQLite specifičan agregat; u PostgreSQL-u koristi `COALESCE(SUM(...), 0)` samo kada je nula željeno značenje.
- **Dodaš `DISTINCT` da sakriješ pogrešan JOIN:** agregat tada uklanja ponovljene vrednosti, ne nužno duplirane poslovne događaje.
- **Zaboraviš da `WHERE` ograničava ulaz agregata:** promena filtera menja sve izračunate rezultate.
- **Pomešaš zaokruživanje sa tipom ili prikazom:** `ROUND` obrađuje numeričku vrednost; formatiranje valute i fiksnih završnih nula pripada prikazu.

## Sažetak

- Bez `GROUP BY`, agregatni upit sažima sve redove koji prođu `WHERE` u jedan rezultatni red.
- `COUNT(*)` broji redove; `COUNT(expression)` i `COUNT(DISTINCT expression)` preskaču `NULL`.
- `SUM`, `AVG`, `MIN` i `MAX` ignorišu argumente `NULL`; na praznom ulazu vraćaju `NULL`.
- `AVG` koristi samo nenulte vrednosti kao imenilac; poznata nula učestvuje u proseku.
- Prosek po redu nije nužno ponderisani prosek po jedinici.
- PostgreSQL `AVG(integer)` vraća `numeric`; `SUM(integer)` vraća `bigint`, pa `bigint / bigint` može odbaciti decimalni deo.
- PostgreSQL Brightwater cene su `numeric`, pa SQLAlchemy/`psycopg` rezultate vraćaju kao `Decimal`.
- Pre agregiranja posle `JOIN`-a proveri kardinalnost i šta jedan ulazni red predstavlja.

## Vežbe

1. Izračunaj broj linija, količinu jedinica, prodaju nakon popusta, prosečnu jediničnu cenu i granice cene nad `order_items`.
2. Uporedi `AVG(unit_price)` i ponderisani plaćeni iznos po jedinici. Koji izračun daje istu težinu svakom redu, a koji svakoj jedinici?
3. Uporedi `COUNT(*)`, `COUNT(sq_ft)` i `AVG(sq_ft)` nad `stores`. Koja veličina nedostaje i koju pretpostavku podrazumeva deljenje sa šest?
4. Uporedi `SUM(quantity) / COUNT(*)` i `AVG(quantity)`. Koji tip vraća svaki izraz i zašto se rezultat razlikuje?
5. Uporedi ukupan broj porudžbina, porudžbine sa `customer_id` i različite ID-jeve kupaca u `orders`.
6. Za proizvod 7 izračunaj broj linija, prodate jedinice, prosek popusta po liniji i ponderisani popust po jedinici.
7. Uporedi agregate nad praznim ulazom sa agregatima nad redovima čije su vrednosti `NULL`.
8. Objasni zašto `COUNT(DISTINCT quantity)` i `SUM(DISTINCT quantity)` ne popravljaju automatski pogrešnu kardinalnost spoja.

Provereni SQL primeri nalaze se u [read-only SQL vežbi](../sql/09_joining_and_relationships_UPDATED/05_postgresql_aggregate_functions_count_sum_avg_min_and_max.sql).

## Veza sa SQLAlchemy 2.0

Izvršivi [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/05_aggregate_functions_count_sum_avg_min_and_max.py) koristi `func.count()`, `func.sum()`, `func.avg()`, `func.min()` i `func.max()` nad postojećim Brightwater modelima. Agregatna semantika ostaje PostgreSQL semantika: `NULL`, `DISTINCT`, prazni skup i tip rezultata ne menjaju značenje zato što se upit sastavlja u Pythonu.

`SUM(integer)` daje `bigint`, `AVG(integer)` daje `numeric`, a agregati nad Brightwater `numeric` cenama vraćaju `numeric`, koji se kroz `psycopg` predstavlja kao Python `Decimal`. Za ručno deljenje celobrojnih agregata kastuj delilac ili brojilac pomoću `cast(..., Numeric)`; nemoj prosleđivati Python `float` kao prečicu za decimalnu preciznost. `SessionLocal` koristi read-only transakcije; ne pozivaj `Base.metadata.create_all()` nad kursnom bazom.

SQLAlchemy operator `/` podrazumevano predstavlja matematičko deljenje i može dodati `CAST` da bi celobrojne izraze pretvorio u decimalni rezultat. Ako namerno želiš da pokažeš sirovo PostgreSQL celobrojno deljenje, `expression.op("/")(other_expression)` emituje operator bez takve automatske konverzije; izvršivi primer poredi taj rezultat sa `AVG(quantity)`.

```python
from sqlalchemy import Numeric, cast, func, select

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import OrderItem

statement = select(
    func.count().label("order_lines"),
    func.sum(OrderItem.quantity).label("units"),
    func.round(
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        ),
        2,
    ).label("sales_after_discount"),
    func.avg(OrderItem.unit_price).label("average_line_price"),
    (
        func.sum(
            OrderItem.quantity
            * OrderItem.unit_price
            * (1 - OrderItem.discount)
        )
        / func.sum(OrderItem.quantity)
    ).label("weighted_paid_per_unit"),
    (
        func.sum(OrderItem.quantity)
        / cast(func.count(), Numeric)
    ).label("decimal_average_units_per_line"),
)

with SessionLocal() as session:
    summary = session.execute(statement).one()
    print(summary)
    print(type(summary.sales_after_discount).__name__)
```

`cast(func.count(), Numeric)` pravi decimalni imenilac za ručni prosek jedinica po liniji, dok `AVG(OrderItem.quantity)` već vraća `numeric`. SQLAlchemy primeri za ukupan sažetak, nedostajuću veličinu prodavnice, kupce, proizvod 7 i prazan ulaz nalaze se u Python fajlu lekcije.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Built-in Aggregate Functions](https://www.sqlite.org/lang_aggfunc.html)
- [SQLAlchemy 2.0: SQL and Generic Functions](https://docs.sqlalchemy.org/en/20/core/functions.html)
