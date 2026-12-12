# 10 — Projekat 2: analiza prodaje za rukovodioca maloprodaje

## Projektni zahtev

Daniel Reyes, rukovodilac maloprodaje Brightwater-a, priprema godišnji plan i traži mesečni prihod i broj porudžbina od januara 2025, prihod po kategoriji proizvoda, udeo svakog prodajnog kanala u broju porudžbina, kao i dodatni izveštaj o prihodu po prodavnici i godini. Završni zadatak je da se provereni rezultati sažmu u kratkoj poruci Danielu.

Ova lekcija zatvara oblast 09 i kombinuje `JOIN`, agregatne funkcije, `GROUP BY`, podupit i CTE. Polazni materijali su SQLite [projekat](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md), [transkript](../../sqlite_for_beginners/transcripts/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail_transcript.txt) i [projektni brief](<../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/3 Projects and capstone/Project_2_brief.txt>). PostgreSQL upiti su u [read-only SQL skripti](../sql/09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.sql), a izvršivi SQLAlchemy primer u [Python vežbi](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/10_project_2_sales_analysis_for_the_head_of_retail.py).

## 1. Definiši metrike pre pisanja upita

Izveštaj koristi četiri Brightwater tabele: `orders` ima po jedan red za porudžbinu, `order_items` ima redove za pojedinačne stavke, `products` povezuje stavku sa proizvodom, a `categories` grupiše proizvode. `stores` daje naziv prodavnice za dodatni godišnji izveštaj. Veza između porudžbine i stavki je jedan-prema-više, zato jedna porudžbina može da se pojavi više puta nakon spoja sa `order_items`.

Prihod jedne stavke definiše se kao `quantity × unit_price × (1 − discount)`. `discount` je decimalni deo, na primer `0.10` znači popust od 10%. Otkazane porudžbine (`Cancelled`) nisu prihod; vraćene porudžbine (`Returned`) ostaju uključene jer se povraćaj novca obrađuje odvojeno. Udeo kanala, međutim, računa se nad svim porudžbinama, uključujući otkazane.

| Izveštaj | Status porudžbine | Vremenski opseg | Jedinica brojanja |
| -------- | ----------------- | --------------- | ----------------- |
| Mesečni prihod | Bez `Cancelled`; `Returned` se uključuje | Od `2025-01-01` nadalje | Različite porudžbine |
| Prihod po kategoriji | Bez `Cancelled`; `Returned` se uključuje | Svi dostupni podaci | Stavke, sabrane u kategoriju |
| Udeo kanala | Svi statusi, uključujući `Cancelled` | Sve porudžbine | Redovi u `orders` |
| Prihod po prodavnici i godini | Bez `Cancelled`; `Returned` se uključuje | Svi dostupni podaci | Stavke, sabrane po prodavnici i godini |

Ova razlika je namerna: isti filter statusa ne pripada automatski svakom upitu. Prihod i udeo kanala odgovaraju na različita poslovna pitanja, pa statusni uslov postoji samo u izveštajima prihoda.

```mermaid
flowchart LR
    O["orders<br/>jedan red po porudžbini"] -->|"order_id: 1:N"| I["order_items<br/>prihod po stavci"]
    I -->|"product_id"| P["products"]
    P -->|"category_id"| C["categories"]
    O -->|"nullable store_id"| S["stores"]
    I --> R["SUM prihoda"]
    R --> M["mesec"]
    R --> K["kategorija"]
    R --> Y["prodavnica i godina"]
    O --> N["COUNT DISTINCT order_id"]
    O --> CH["broj porudžbina po kanalu"]
```

PostgreSQL Brightwater šema čuva `order_date` kao tip `date`, a `unit_price` i `discount` kao tačne `numeric` vrednosti. To utiče na prenos SQLite primera: datum se obrađuje PostgreSQL funkcijama nad tipizovanim datumom, a prihod ne koristi SQLite-ov binarni tip `REAL`.

## 2. Mesečni prihod i broj porudžbina

Upit izdvaja mesec pomoću `date_trunc`, formatira ga u `YYYY-MM` pomoću `to_char` i računa prihod svih stavki porudžbina koje nisu otkazane. `COUNT(DISTINCT o.order_id)` je neophodan zato što spoj sa stavkama ponavlja ID porudžbine za svaki njen proizvod.

```sql
SELECT
    to_char(date_trunc('month', o.order_date), 'YYYY-MM') AS month,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    count(DISTINCT o.order_id) AS order_count
FROM public.orders AS o
JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= DATE '2025-01-01'
GROUP BY date_trunc('month', o.order_date)
ORDER BY date_trunc('month', o.order_date);
```

`date_trunc('month', ...)` grupiše svaki datum prema početku njegovog meseca, dok `to_char(..., 'YYYY-MM')` daje čitljivu oznaku. Godina je deo ključa, pa se, na primer, januar 2025. ne spaja sa januarom 2026. Uslov `>= DATE '2025-01-01'` ograničava početak izveštaja, a ne pretpostavlja da će baza zauvek sadržati samo podatke koji počinju tog dana.

Agregacija prihoda se radi nad redovima stavki, ali se broj porudžbina računa nad jedinstvenim ID-jevima. Kada bi se posle `JOIN`-a koristio samo `count(*)`, porudžbina sa tri stavke doprinela bi broju `3`, iako je poslovna metrika broj porudžbina. U trenutnoj Brightwater kopiji svaka porudžbina ima stavke; ako se to promeni, običan unutrašnji `JOIN` neće uključiti porudžbine bez stavki, pa treba posebno odlučiti da li njihov broj pripada izveštaju.

Provera nad pripremljenom bazom vraća 22 meseca, od januara 2025. do oktobra 2026.:

| Mesec | Prihod | Porudžbine |
| ----- | -----: | ---------: |
| 2025-01 | 42859.72 | 135 |
| 2025-05 | 67876.03 | 181 |
| 2025-11 | 75111.06 | 229 |
| 2025-12 | 77564.27 | 228 |
| 2026-10 | 52411.70 | 125 |

Novembar i decembar 2025. su dva meseca sa najvećim prihodom u proveravanoj kopiji. Oktobar 2026. je poslednji mesec sa porudžbinama, ali iznos predstavlja samo podatke do 31. oktobra, ne punu godinu.

### Zašto se koristi `COUNT(DISTINCT ...)`?

`DISTINCT` uklanja ponovljene vrednosti unutar agregata, tako da se svaki `order_id` broji jednom. To ne menja `SUM(...)`: prihod se i dalje sabira za svaku stavku, jer svaka stavka predstavlja deo prodaje. Nemoj uklanjati ponovljene redove pre sabiranja prihoda — tada bi porudžbine sa više stavki bile pogrešno svedene na jednu stavku.

## 3. Godišnji sažetak za proveru poslovne poruke

Projektni brief traži mesečni izveštaj, ali primer poruke Danielu poredi 2025. sa podacima za 2026. godinu do sada. Sledeći agregat daje te iznose direktno i prikazuje raspon datuma, kako bi nepotpuna godina bila jasno označena.

```sql
SELECT
    extract(year FROM o.order_date)::integer AS year,
    min(o.order_date) AS first_order_date,
    max(o.order_date) AS last_order_date,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    count(DISTINCT o.order_id) AS order_count
FROM public.orders AS o
JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= DATE '2025-01-01'
GROUP BY extract(year FROM o.order_date)::integer
ORDER BY year;
```

`extract(year FROM ...)` izvlači godinu iz PostgreSQL datuma, a `::integer` pretvara rezultat u celobrojni ključ prikaza. U početnoj kopiji 2025. je puna godina, a 2026. završava se 31. oktobra:

| Godina | Početni datum | Poslednji datum | Prihod | Porudžbine |
| -----: | ------------- | --------------- | -----: | ---------: |
| 2025 | 2025-01-01 | 2025-12-31 | 626570.54 | 1854 |
| 2026 | 2026-01-01 | 2026-10-31 | 442467.68 | 1358 |

Ovaj upit sabira sve mesece u godini nakon isključenja otkazanih porudžbina. Brojevi porudžbina zato nisu jednaki broju svih redova u `orders`: u prihodu se ne računaju otkazane porudžbine.

## 4. Prihod po kategoriji proizvoda

Stavka se povezuje sa proizvodom i njegovom kategorijom, a zatim sa porudžbinom kako bi se isključio status `Cancelled`. Kategorije se grupišu po identifikatoru i nazivu, a ne samo po nazivu: `category_id` je ključ koji razlikuje kategorije čak i ako bi dve imale isto ime.

```sql
SELECT
    c.category_id,
    c.category_name,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue
FROM public.order_items AS oi
JOIN public.products AS p
    ON p.product_id = oi.product_id
JOIN public.categories AS c
    ON c.category_id = p.category_id
JOIN public.orders AS o
    ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY revenue DESC, c.category_id;
```

Zadatak za kategorije ne propisuje datum, zato upit ne dodaje `order_date` filter. U proveravanoj kopiji prva tri rezultata su:

| Kategorija | Prihod |
| ---------- | -----: |
| Bedding | 168266.20 |
| Garden Furniture | 114573.85 |
| Living Room | 114293.65 |

Upit vraća kategorije koje imaju kvalifikovane stavke prihoda; kategorija bez takvih stavki neće se pojaviti zato što su korišćeni unutrašnji spojevi. Ako menadžment zatraži i kategorije sa nultom prodajom, treba započeti upit od `categories`, koristiti `LEFT JOIN` i jasno definisati gde se primenjuje filter statusa.

## 5. Broj porudžbina i udeo po kanalu

Brojilac je broj porudžbina konkretnog kanala, a imenilac je ukupan broj redova u `orders`. Status se ne filtrira ni u jednom delu, zato se otkazane porudžbine uključuju kako zahtev nalaže.

```sql
SELECT
    o.channel,
    count(*) AS order_count,
    round(
        count(*)::numeric * 100
        / (SELECT count(*) FROM public.orders),
        1
    ) AS order_share_percent
FROM public.orders AS o
GROUP BY o.channel
ORDER BY order_count DESC, o.channel;
```

`count(*)` je dovoljan jer se ovaj upit ne spaja sa `order_items`; svaki ulazni red predstavlja jednu porudžbinu. `count(*)::numeric` je važno za deljenje: PostgreSQL bi pri celobrojnom deljenju odbacio decimalni deo, dok cast u `numeric` čuva razlomak do završnog `round(..., 1)`. Pošto brojilac i imenilac računaju iz iste neprazne tabele, svaki prikazani kanal ima validan ukupan broj porudžbina.

| Kanal | Porudžbine | Udeo |
| ----- | ---------: | ---: |
| Store | 1883 | 55.2% |
| Online | 1360 | 39.8% |
| Phone | 170 | 5.0% |
| **Ukupno** | **3413** | **100.0%** |

Ovih 3413 porudžbina uključuju 201 otkazanu porudžbinu. Ako se poslovno pitanje promeni u „udeo porudžbina koje nisu otkazane“, isti statusni uslov mora se primeniti i na grupisane brojeve i na podupit za imenilac; promena samo jednog dela dala bi procente koji ne predstavljaju traženi odnos.

## 6. Dodatna vežba: prihod po prodavnici i godini pomoću CTE-ja

**CTE** (*common table expression*) je imenovani rezultat upita koji se uvodi pomoću `WITH` i koristi kao izvor podataka u glavnom upitu. Ovde CTE prvo sabira prihod po prodavnici i godini; spoljašnji upit dodaje čitljiv naziv prodavnice.

```sql
WITH store_year_sales AS (
    SELECT
        o.store_id,
        extract(year FROM o.order_date)::integer AS year,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM public.orders AS o
    JOIN public.order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id, extract(year FROM o.order_date)::integer
)
SELECT
    s.store_name,
    store_year_sales.year,
    round(store_year_sales.revenue, 2) AS revenue
FROM store_year_sales
JOIN public.stores AS s
    ON s.store_id = store_year_sales.store_id
ORDER BY store_year_sales.year, s.store_id;
```

CTE zadržava `store_id` kao ključ grupisanja, a `year` odvaja istu prodavnicu u različitim godinama. Uslov `store_id IS NOT NULL` isključuje porudžbine koje nisu dodeljene konkretnoj prodavnici; u trenutnoj kopiji takvih porudžbina ima 1530, pa izveštaj o prodavnicama namerno ne predstavlja prihod celog lanca. Status `Cancelled` se uklanja iz prihoda, a `Returned` ostaje uključen.

Rezultat ima 12 redova — šest prodavnica u 2025. i šest u 2026. Vrednosti iz 2026. su za januar–oktobar i nisu uporedive sa punom 2025. godinom bez tog upozorenja.

| Prodavnica | Godina | Prihod |
| ---------- | -----: | -----: |
| Brightwater Austin | 2025 | 90347.07 |
| Brightwater Denver | 2025 | 58124.60 |
| Brightwater Boston | 2025 | 49481.05 |
| Brightwater Portland | 2025 | 42613.38 |
| Brightwater Atlanta | 2025 | 64211.88 |
| Brightwater Chicago | 2025 | 38990.15 |
| Brightwater Austin | 2026 | 44397.51 |
| Brightwater Denver | 2026 | 51577.01 |
| Brightwater Boston | 2026 | 38578.93 |
| Brightwater Portland | 2026 | 34460.88 |
| Brightwater Atlanta | 2026 | 50182.22 |
| Brightwater Chicago | 2026 | 28219.28 |

`ORDER BY year, store_id` daje stabilan redosled unutar svake godine. Naziv prodavnice se prikazuje, ali se ne koristi kao jedini ključ grupisanja; identifikator iz CTE-ja sprečava spajanje različitih prodavnica sa istim nazivom.

## 7. Kratka poruka Danielu

Na osnovu proverenih podataka možeš poslati kratak sažetak koji jasno razlikuje punu godinu od nepotpunog perioda:

> Zdravo Daniel,
>
> 1. Prihod je bio **$626,570.54 tokom 2025.** i **$442,467.68 od januara do oktobra 2026.**; 2026. je nepotpuna godina.
> 2. **Novembar i decembar 2025.** bili su dva najjača meseca, sa prihodima od **$75,111.06** i **$77,564.27**. Vredi planirati zalihe i osoblje za praznični period.
> 3. **Bedding** je najveća kategorija sa **$168,266.20**, ispred Garden Furniture i Living Room.
>
> Po broju svih porudžbina, kanali su Store **55.2%**, Online **39.8%** i Phone **5.0%**.
>
> Pozdrav,
>
> Sam

Poruka je primer sažetka, ne zamena za upite. U izveštaju za rukovodstvo uvek naznači period, statusna pravila i da li su procenti zasnovani na svim porudžbinama ili samo na određenom podskupu.

## 8. Česte greške i rubni slučajevi

- **Brojiš `COUNT(*)` posle spajanja sa stavkama:** time brojiš redove stavki, a ne porudžbine; koristi `COUNT(DISTINCT o.order_id)` kada je cilj broj porudžbina.
- **Izbacuješ `Returned` iz prihoda:** brief ih izričito uključuje, jer se povraćaj obrađuje odvojeno.
- **Zaboravljaš da isključiš `Cancelled` iz prihoda:** otkazane porudžbine nisu prihod po definiciji ovog projekta.
- **Izbacuješ otkazane iz udela kanala:** projekat traži udeo svih porudžbina, pa statusni filter ne pripada tom upitu.
- **Koristiš celobrojno deljenje za procenat:** kastuj brojilac u `numeric` pre množenja i deljenja.
- **Grupišeš samo po broju meseca:** koristi godinu i mesec zajedno da januari različitih godina ne postanu jedna grupa.
- **Porediš punu 2025. godinu sa celom 2026:** podaci za 2026. završavaju se 31. oktobra.
- **Grupišeš samo po nazivu kategorije ili prodavnice:** dodaj stabilni ključ (`category_id` ili `store_id`) u grupisanje.
- **Zaboravljaš nullable `store_id`:** bez `IS NOT NULL` grupisao bi se i prihod koji nije pripisan prodavnici.
- **Mešaš tekstualni datum sa PostgreSQL `date`:** koristi tipizovane granice i funkcije nad datumom, ne SQLite `strftime` format.
- **Pretpostavljaš redosled grupa:** dodaj završni `ORDER BY`; redosled redova nije garantovan samim `GROUP BY`.
- **Zaokružuješ svaku stavku pre sabiranja bez poslovnog pravila:** ovde se sabira `numeric` prihod, pa se konačan zbir za prikaz zaokružuje na dve decimale.

U ovoj šemi je `status` `NOT NULL`, pa `status <> 'Cancelled'` jasno zadržava sve statuse osim otkazanih. Ako bi druga baza dozvoljavala `NULL` status, poređenje `<>` bi za takve redove dalo `UNKNOWN`, pa oni ne bi prošli `WHERE`; tada treba izričito dogovoriti da li su nepoznati statusi prihod.

## 9. PostgreSQL razlike u odnosu na SQLite

SQLite izvor izdvaja mesec pomoću `strftime('%Y-%m', order_date)`, dok PostgreSQL projekat koristi `date_trunc('month', order_date)` za grupisanje po mesecu i `to_char(..., 'YYYY-MM')` za prikaz. `extract(year FROM order_date)` uz cast u `integer` izdvaja godinu za CTE. Pošto je PostgreSQL kolona stvarni tip `date`, granica se piše kao `DATE '2025-01-01'`, a ne kao tekstualni datum koji se obrađuje SQLite funkcijom.

SQLite primer računa nad tipom `REAL`, koji koristi binarnu pokretnu zareznu aritmetiku. Brightwater PostgreSQL šema koristi `numeric` za cenu i popust, pa se iznos prihoda računa decimalno i `round(numeric, 2)` vraća `numeric`. Ovo je pogodnije za finansijske iznose u nastavnoj bazi, ali ne zamenjuje eksplicitno poslovno pravilo o valuti i zaokruživanju u produkcionom knjigovodstvu.

Prenosivi koncepti koje treba dobro savladati su definisanje metrike, spajanje tabela, kontrola kardinalnosti, `COUNT(DISTINCT ...)`, grupisanje, agregiranje, podupit i CTE. SQLite specifične funkcije za datum dovoljno je prepoznati i praktično prevesti: u PostgreSQL-u izaberi funkciju prema tipu kolone i proveri da li rezultat treba da bude datumska vrednost ili samo tekstualna oznaka perioda.

## Pokretanje i provera

Upiti su provereni nad PostgreSQL 19 bazom `brightwater_postgresql_practice` na portu `5433`; SQL fajl sadrži samo `SELECT` upite i ne menja šemu ni podatke. Pokreni pojedinačni blok preko **Run Selected Query** ili ga učitaj u `psql`. Zaseban CLI `.txt` fajl nije potreban jer se koriste obični SQL upiti, bez novih `psql` meta-komandi.

## Veza sa SQLAlchemy 2.0

SQLAlchemy izrazi grade isti SQL plan: `func.date_trunc()` i `func.to_char()` oblikuju mesec, `func.sum()` računa prihod, `.join()` pravi veze, `.group_by()` definiše metrike po grupi, a `.cte()` imenuje međurezultat prodavnice i godine. U [izvršivoj Python vežbi](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/10_project_2_sales_analysis_for_the_head_of_retail.py) nalaze se sva četiri izveštaja i godišnji sažetak.

U Python izrazu za prihod se koristi `Decimal("1")`, a ne `1.0`, kako se ne bi uvela binarna `float` konstanta u izraz nad PostgreSQL `numeric` kolonama. Za procenat kanal se `COUNT` eksplicitno kastuje u `Numeric` pre deljenja, čime se čuva decimalni deo. Datumski filter se prosleđuje kao `datetime.date`; ne pretvara se ORM kolona u tekst.

Primer CTE obrasca:

```python
store_year_sales = (
    select(
        Order.store_id.label("store_id"),
        cast(extract("year", Order.order_date), Integer).label("year"),
        func.sum(line_revenue).label("revenue"),
    )
    .select_from(Order)
    .join(OrderItem, OrderItem.order_id == Order.order_id)
    .where(Order.store_id.is_not(None), Order.status != "Cancelled")
    .group_by(Order.store_id, extract("year", Order.order_date))
    .cte("store_year_sales")
)
```

CTE kolone se koriste preko `store_year_sales.c`, baš kao što se izvedena tabela koristi u SQL-u. Primer izvršava upite kroz postojeći read-only `SessionLocal`; ne kreira tabele i ne poziva `Base.metadata.create_all()` nad kursnom bazom.
