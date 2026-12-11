# 06 — `GROUP BY`, `HAVING` i `STRING_AGG()` u PostgreSQL-u

## Cilj lekcije

`GROUP BY` deli ulazne redove u grupe na osnovu jedne ili više vrednosti, a agregatne funkcije računaju sažetak unutar svake grupe. `HAVING` zatim zadržava ili odbacuje cele grupe prema njihovim agregatnim rezultatima. PostgreSQL `STRING_AGG()` spaja tekstualne vrednosti iz redova iste grupe u jednu uređenu tekstualnu listu.

Ova lekcija je PostgreSQL par [SQLite lekcije 06](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md). Primeri koriste Brightwater i provereni su nad bazom `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Prethodna lekcija u oblasti 09 obrađuje [agregatne funkcije](./05_postgresql_aggregate_functions_count_sum_avg_min_and_max.md); detaljnije objašnjenje opštih rubnih slučajeva grupisanja, `HAVING` i `STRING_AGG()` postoji i u [oblasti 06](../06_postgresql_aggregate_functions/08_postgresql_GROUP_BY_clause.md), [njenoj lekciji o `HAVING`](../06_postgresql_aggregate_functions/09_postgresql_HAVING_clause.md) i [lekciji o `STRING_AGG()`](../06_postgresql_aggregate_functions/07_postgresql_STRING_AGG_function.md).

## Priprema i pokretanje

Svi primeri su samo za čitanje. SQL vežba je u [06_postgresql_group_by_having_and_string_agg.sql](../sql/09_joining_and_relationships_UPDATED/06_postgresql_group_by_having_and_string_agg.sql), a izvršivi ORM primer u [06_group_by_having_and_string_agg.py](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/06_group_by_having_and_string_agg.py). Iz korena repozitorijuma možeš pokrenuti SQL skriptu ovako:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/06_postgresql_group_by_having_and_string_agg.sql
```

Port `5433` je važan: port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Zaseban CLI `.txt` fajl nije potreban jer lekcija ne uvodi posebne `psql` meta-komande; koristi **Run Selected Query** ili standardni `psql` poziv iz primera.

## 1. Kako `GROUP BY` pravi grupe?

**Grupa** je skup ulaznih redova koji imaju istu kombinaciju vrednosti za izabrane grupne izraze. `GROUP BY` zato menja nivo detalja rezultata: umesto jednog reda po porudžbini, upit može vratiti jedan red po kanalu, jedan po statusu ili jedan po kombinaciji kanala i statusa.

```sql
SELECT
    grupni_izraz,
    agregatna_funkcija(vrednost) AS rezultat
FROM tabela
WHERE uslov_za_ulazne_redove
GROUP BY grupni_izraz
HAVING uslov_za_grupe
ORDER BY rezultat;
```

Za čitanje ovakvog upita koristan je sledeći logički model: `FROM` i `JOIN` određuju ulazne redove; `WHERE` odbacuje pojedinačne redove; `GROUP BY` formira grupe; agregati izračunavaju rezultate po grupi; `HAVING` odbacuje cele grupe; `SELECT` oblikuje izlaz; a `ORDER BY` uređuje već izračunate izlazne redove. To je model značenja upita, a ne obećanje o fizičkom redosledu kojim će PostgreSQL izvršiti svaku operaciju.

```mermaid
flowchart LR
    A["FROM i JOIN: ulazni redovi"] --> B["WHERE: filtriranje redova"]
    B --> C["GROUP BY: formiranje grupa"]
    C --> D["Agregati: rezultat po grupi"]
    D --> E["HAVING: filtriranje grupa"]
    E --> F["SELECT: izlazne kolone"]
    F --> G["ORDER BY: redosled izlaza"]
```

### Jedna kolona: broj porudžbina po kanalu

Jedan red tabele `orders` predstavlja jednu porudžbinu. Grupisanje samo po `channel` pravi po jednu grupu za svaki kanal, a `COUNT(*)` broji redove unutar svake grupe:

```sql
SELECT
    channel,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY channel
ORDER BY order_count DESC, channel;
```

U proveravanoj Brightwater kopiji rezultat je:

| channel | order_count |
| ------- | ----------: |
| Store   |        1883 |
| Online  |        1360 |
| Phone   |         170 |

Brojevi zajedno daju 3413 porudžbina, što odgovara broju svih redova u `orders`. Grupisanje samo po sebi ne garantuje redosled grupa; zato upit koristi `ORDER BY`. Drugi kriterijum `channel` daje stabilno razrešenje ako dve grupe imaju isti broj.

### Više grupnih izraza: kombinacija definiše grupu

Kada navedeš više izraza, ključ grupe je njihova kombinacija. Sledeći upit pravi zasebnu grupu za svaki par `(channel, status)`, a ne jednu grupu za kanal i drugu, nezavisnu grupu za status:

```sql
SELECT
    channel,
    status,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY channel, status
ORDER BY channel, status;
```

U aktuelnoj kopiji postoji 13 kombinacija. Na primer, `Online` ima 1219 isporučenih porudžbina, dok `Store` ima 1726; kombinacije koje nemaju porudžbine ne pojavljuju se kao redovi sa nulom. `GROUP BY` sažima samo redove koji zaista postoje. Ako izveštaj mora prikazati i dozvoljene kombinacije bez podataka, napravi skup svih kombinacija, pa ga spoji sa agregatnim rezultatom i zameni nedostajuće brojeve nulom pomoću `COALESCE`.

### `NULL` vrednosti u grupnom ključu

`GROUP BY` ne odbacuje redove u kojima je grupni izraz `NULL`; svi takvi redovi čine jednu grupu. U ovoj bazi 472 porudžbine nemaju povezanog kupca, pa grupisanje po `customer_id` sadrži i grupu čiji je ključ `NULL`:

```sql
SELECT
    customer_id,
    COUNT(*) AS order_count
FROM public.orders
GROUP BY customer_id
ORDER BY customer_id NULLS FIRST
LIMIT 5;
```

`NULL` vrednosti se tako grupišu zajedno iako poređenje `NULL = NULL` u običnom SQL uslovu ne daje `TRUE`. Ovo je važno za zadatke o kupcima: grupa bez kupca nije stvarni kupac i mora se izostaviti eksplicitno ako se izveštaj odnosi samo na kupce.

Ako ulazni skup ne sadrži redove, grupisani upit ne stvara zamišljene grupe: vraća nula redova. Agregatni upit bez `GROUP BY` ima jednu implicitnu grupu i zato može vratiti jedan rezultatni red čak i kada je ulaz prazan; tada je `COUNT(*)` nula, dok su `SUM`, `AVG`, `MIN` i `MAX` uglavnom `NULL`.

### Kolone u `SELECT` moraju imati smisla za svaku grupu

U PostgreSQL-u izabrana kolona treba da bude grupni izraz ili argument agregatne funkcije. Na primer, kada se grupiše po `channel`, smislen izlaz su `channel` i `COUNT(*)`; proizvoljni `order_id` ne predstavlja jednu vrednost koja bi važila za ceo kanal. PostgreSQL prepoznaje i određene funkcionalne zavisnosti, na primer kolonu određenu grupisanim primarnim ključem, ali je u nastavnim i prenosivim upitima jasnije navesti sve potrebne grupne kolone.

SQLite može prihvatiti negrupisanu „bare“ kolonu i uzeti njenu vrednost iz nekog reda grupe; u opštem slučaju ta vrednost ne predstavlja definisan rezultat za celu grupu. Nemoj se oslanjati na ovo SQLite proširenje. Umesto toga grupiši sve izabrane opisne kolone, agregiraj ih ili izdvoji željeni red posebnim podupitom.

## 2. `WHERE` filtrira redove, `HAVING` filtrira grupe

`WHERE` se primenjuje pre grupisanja i određuje koji ulazni redovi ulaze u agregate. `HAVING` se primenjuje na već formirane grupe i zadržava ih samo kada uslov nad grupom ili agregatom bude tačan. Agregat kao `COUNT(*)` zato ne pripada u `WHERE`: u toj fazi pojedinačni redovi još nisu sabrani u grupe.

### Kupci sa najmanje 12 porudžbina

```sql
SELECT
    o.customer_id,
    c.first_name,
    c.last_name,
    COUNT(*) AS order_count
FROM public.orders AS o
JOIN public.customers AS c
    ON c.customer_id = o.customer_id
WHERE o.customer_id IS NOT NULL
GROUP BY o.customer_id, c.first_name, c.last_name
HAVING COUNT(*) >= 12
ORDER BY order_count DESC, o.customer_id;
```

Ovde `WHERE` izbacuje redove bez kupca pre brojanja, `GROUP BY` formira grupu za svakog kupca, a `HAVING COUNT(*) >= 12` zadržava grupe koje imaju najmanje 12 porudžbina. Uslov za `customer_id` je ovde eksplicitan da bi jasno pokazao nameru; unutrašnji spoj sa `customers` sam po sebi takođe ne bi pronašao kupca za `NULL` ključ.

Upit vraća deset kupaca u proveravanoj kopiji:

| customer_id | first_name | last_name | order_count |
| ----------: | ---------- | --------- | ----------: |
|         157 | Emma       | Martinez  |          14 |
|         334 | Chloe      | Hill      |          14 |
|         496 | James      | Wilson    |          14 |
|          43 | Evelyn     | Hall      |          13 |
|         358 | Leo        | Garcia    |          13 |
|         472 | Henry      | Thomas    |          13 |
|         149 | Carlos     | Rivera    |          12 |
|         190 | Wei        | Turner    |          12 |
|         215 | Samuel     | Thomas    |          12 |
|         443 | Priya      | Moore     |          12 |

Ne piši `WHERE COUNT(*) >= 12`: agregatni rezultat ne postoji dok se ulazni redovi ne grupišu. Takođe, PostgreSQL ne dozvoljava korišćenje aliasa `order_count` iz `SELECT` liste u `HAVING`; ponovi agregatni izraz, kao u primeru, ili ga najpre izračunaj u CTE-u/podupitu, a zatim filtriraj spoljašnji upit.

### Koristi oba filtera kada pitanje traži oba nivoa

Sledeći upit prvo uzima samo isporučene porudžbine, zatim broji te redove po kanalu i na kraju odbacuje kanale sa manje od 100 isporuka:

```sql
SELECT
    channel,
    COUNT(*) AS delivered_order_count
FROM public.orders
WHERE status = 'Delivered'
GROUP BY channel
HAVING COUNT(*) >= 100
ORDER BY delivered_order_count DESC, channel;
```

Rezultat je `Store` sa 1726, `Online` sa 1219 i `Phone` sa 152 isporučene porudžbine. Promena `>= 100` u `> 100` ovde slučajno ne bi menjala rezultat, jer nijedna grupa nema tačno 100; u opštem slučaju `>=` uključuje graničnu vrednost, a `>` je strogo veće poređenje.

Filter nad samim grupnim ključem, na primer `channel = 'Store'`, obično pripada u `WHERE`, jer tako uklanja nepotrebne ulazne redove pre grupisanja. `HAVING` koristi kada uslov zavisi od rezultata grupe, na primer `HAVING COUNT(*) >= 100`. Za uslov koji treba da utiče samo na jedan od više agregata postoji i `FILTER (WHERE ...)`; ta sintaksa je detaljnije obrađena u ranijem materijalu o PostgreSQL agregatima.

### `HAVING` bez eksplicitnog `GROUP BY`

Agregatni upit bez `GROUP BY` obrađuje ceo ulaz kao jednu implicitnu grupu. `HAVING` može da zadrži ili odbaci tu grupu:

```sql
SELECT COUNT(*) AS total_orders
FROM public.orders
HAVING COUNT(*) > 3000;
```

Ovaj upit vraća jedan red sa `3413`. Ako bi uslov bio netačan, grupa bi bila odbačena i rezultat ne bi imao nijedan red. Ovo ne pretvara `HAVING` u zamenu za `WHERE`: kada filtriraš pojedinačne porudžbine, koristi `WHERE`.

## 3. `STRING_AGG()` spaja vrednosti unutar grupe

`STRING_AGG(value, delimiter)` je PostgreSQL agregat koji spaja ulazne tekstualne vrednosti u jedan `text` rezultat, stavljajući zadati delimiter između susednih vrednosti. Za razliku od SQLite `GROUP_CONCAT()`, PostgreSQL oblik zahteva delimiter; ako želiš zarez, navedi ga eksplicitno.

```sql
STRING_AGG(vrednost, delimiter ORDER BY kriterijum_1, kriterijum_2)
```

Unutrašnji `ORDER BY` određuje redosled elemenata unutar stringa. Spoljašnji `ORDER BY` uređuje rezultatne redove, na primer prodavnice, ali ne uređuje imena unutar svakog stringa. Ako ti je redosled važan, dodaj jedinstveni tie-breaker kao `employee_id`, jer sortiranje samo po prezimenu i imenu ne razrešava moguće podudarnosti.

### Zaposleni po prodavnici

Sledeći upit pravi po jedan red za svaku prodavnicu i spaja imena zaposlenih u redosledu prezimena, imena i ID-ja:

```sql
SELECT
    s.store_id,
    s.store_name,
    COUNT(e.employee_id) AS employee_count,
    STRING_AGG(
        e.first_name,
        ', ' ORDER BY e.last_name, e.first_name, e.employee_id
    ) AS team
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
GROUP BY s.store_id, s.store_name
ORDER BY s.store_id;
```

`LEFT JOIN` čuva prodavnicu čak i ako još nema zaposlenih. `COUNT(e.employee_id)` broji samo stvarno spojene zaposlene, jer je primarni ključ zaposlenog `NULL` u veštački dodatom redu koji predstavlja nedostajuće poklapanje. U istoj situaciji `COUNT(*)` bi vratio `1`, pošto broji i taj red; zato je bitno izabrati izraz za `COUNT` prema pitanju koje postavljaš.

U proveravanoj kopiji svih šest prodavnica ima zaposlenih, a četiri zapisa zaposlenih imaju `store_id IS NULL` i ne pripadaju timu konkretne prodavnice:

| store_name           | employee_count | team                                                     |
| -------------------- | -------------: | -------------------------------------------------------- |
| Brightwater Austin   |              7 | Sophia, Daniel, Harper, Alexander, Noah, Maria, Benjamin |
| Brightwater Denver   |              6 | Wei, Elijah, Noah, Aisha, Leo, Carlos                    |
| Brightwater Boston   |              7 | Abigail, Daniel, Maria, James, Liam, Alexander, Elijah   |
| Brightwater Portland |              5 | Ava, Mia, Hannah, Aisha, Benjamin                        |
| Brightwater Atlanta  |              5 | Sophia, Carlos, Emma, Ethan, Lily                        |
| Brightwater Chicago  |              7 | Elijah, Amelia, James, Jose, Ava, Ryan, Sophia           |

Ako prodavnica nema zaposlenog, `LEFT JOIN` joj i dalje daje jednu grupu: `COUNT(e.employee_id)` je `0`, a `STRING_AGG(e.first_name, ...)` je `NULL`, jer nema nijedne nenulte vrednosti za spajanje. Ako prikazni interfejs zahteva prazan string umesto `NULL`, možeš napisati `COALESCE(STRING_AGG(...), '')`, ali time gubiš razliku između „nema vrednosti“ i „postoji prazna tekstualna vrednost“.

### `NULL`, prazni stringovi, duplikati i tipovi

`STRING_AGG()` preskače ulazne vrednosti `NULL`; ako grupa nema nijednu nenultu vrednost, rezultat agregata je `NULL`. Prazan string `''` nije `NULL`, pa se zadržava kao stavka, iako između dva delimitera možda neće biti vidljiv. Duplikati se zadržavaju po podrazumevanom ponašanju; dodaj `DISTINCT` samo ako su jedinstvene vrednosti zaista deo zahteva, a ne da bi sakrio neočekivano umnožavanje redova posle `JOIN`-a.

Tekstualna varijanta `STRING_AGG()` očekuje tekstualne vrednosti. Ako želiš spojiti ID-jeve ili druge brojeve, kastuj ih eksplicitno, na primer `STRING_AGG(employee_id::text, ', ' ORDER BY employee_id)`. PostgreSQL takođe podržava `DISTINCT`, ali kada je `DISTINCT` prisutan, izrazi u agregatnom `ORDER BY` moraju biti među argumentima agregata; za složenije kriterijume prvo izdvoji jedinstvene redove u podupitu ili CTE-u.

String je formatiran tekst, ne strukturisana kolekcija. Ako vrednosti same sadrže delimiter, ponovno parsiranje liste može biti dvosmisleno; za prenos strukturisanih podataka razmotri `ARRAY_AGG()` ili JSON agregat. Za prikaz u izveštaju `STRING_AGG()` je koristan, ali ne zamenjuje normalizovane redove u bazi.

### PostgreSQL `STRING_AGG()` i SQLite `GROUP_CONCAT()`

| Tema                   | PostgreSQL                                                                  | SQLite                                                                    |
| ---------------------- | --------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| Ime agregata           | `STRING_AGG(value, delimiter)`                                              | `GROUP_CONCAT(value [, separator])`                                       |
| Separator              | Mora da se navede; nema podrazumevani zarez.                                | Ako se izostavi, koristi se zarez.                                        |
| Uređeni elementi       | `ORDER BY` se piše unutar poziva, posle separatora.                         | SQLite 3.44.0+ podržava unutrašnji agregatni `ORDER BY`; proveri verziju. |
| `NULL` elementi        | Preskaču se; bez nenultih elemenata rezultat je `NULL`.                     | Preskaču se; bez nenultih elemenata rezultat je `NULL`.                   |
| `DISTINCT` i separator | Mogu zajedno; uz `DISTINCT`, sortiranje mora odgovarati argumentu agregata. | `GROUP_CONCAT(DISTINCT value, separator)` nije podržan; koristi podupit.  |
| Numerički ulaz         | Kastuj vrednost u `text` kada želiš tekstualni prikaz.                      | SQLite može konkatenirati vrednosti različitih storage klasa kao tekst.   |

Prenosivi deo znanja je grupisanje po poslovno smislenom ključu, izbor ispravnog ulaznog reda, razlika između filtriranja redova i grupa, i potreba za eksplicitnim redosledom u konkateniranom rezultatu. Naziv agregata, pozicija separatora, podrška za `DISTINCT`, tipovi i minimalna verzija za uređeni `GROUP_CONCAT()` zavise od dijalekta. Za nastavak pogledaj i [zvaničnu dokumentaciju PostgreSQL agregata](https://www.postgresql.org/docs/19/functions-aggregate.html), [PostgreSQL sintaksu agregatnih izraza](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES), [SQLite agregatne funkcije](https://www.sqlite.org/lang_aggfunc.html#group_concat) i [SQLAlchemy `aggregate_order_by`](https://docs.sqlalchemy.org/en/20/dialects/postgresql.html#sqlalchemy.dialects.postgresql.aggregate_order_by).

## 4. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 koristi `.group_by()` za SQL klauzulu `GROUP BY` i `.having()` za `HAVING`; `.where()` filtrira ulazne redove pre grupisanja. `func.string_agg()` poziva PostgreSQL agregat, ali SQLAlchemy ne pretvara automatski SQLite `group_concat` u PostgreSQL funkciju. Za PostgreSQL uređeni agregat, `aggregate_order_by` iz `sqlalchemy.dialects.postgresql` stavlja sortiranje unutar poziva `STRING_AGG()`:

```python
from sqlalchemy import func, literal, select
from sqlalchemy.dialects.postgresql import aggregate_order_by

from sqlalchemy_postgresql_brightwater.models import Employee, Order, Store

orders_by_channel = (
    select(Order.channel, func.count().label("order_count"))
    .group_by(Order.channel)
    .order_by(func.count().desc(), Order.channel)
)

frequent_customers = (
    select(Order.customer_id, func.count().label("order_count"))
    .where(Order.customer_id.is_not(None))
    .group_by(Order.customer_id)
    .having(func.count() >= 12)
)

teams_by_store = (
    select(
        Store.store_id,
        Store.store_name,
        func.count(Employee.employee_id).label("employee_count"),
        func.string_agg(
            Employee.first_name,
            aggregate_order_by(
                literal(", "),
                Employee.last_name,
                Employee.first_name,
                Employee.employee_id,
            ),
        ).label("team"),
    )
    .select_from(Store)
    .outerjoin(Store.employees)
    .group_by(Store.store_id, Store.store_name)
    .order_by(Store.store_id)
)
```

Pokreni ceo, provereni primer iz [SQLAlchemy Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md); koristi njegov postojeći read-only `SessionLocal`. Nemoj pozivati `Base.metadata.create_all()` niti menjati kursnu bazu.
