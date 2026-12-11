# 05 — `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT` u PostgreSQL-u

## Cilj lekcije

Menadžer prodaje želi da prikaže pet najskupljih Brightwater proizvoda, zatim sledećih pet, a potom spisak različitih država kupaca. Ova lekcija pokazuje kako se zadaje redosled rezultata, kako se čita stranica rezultata bez gubljenja determinističkog redosleda i kako se uklanjaju ponovljeni redovi iz projekcije.

Lekcija je PostgreSQL par SQLite [lekcije 05](../../sqlite_for_beginners/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md). Prenosivi koncepti su `ORDER BY`, `LIMIT`, `OFFSET` i `DISTINCT`; PostgreSQL specifične tačke su podrazumevani položaj `NULL` pri sortiranju i `DISTINCT ON`. Primeri koriste stvarnu Brightwater šemu i trenutno proverene vrednosti baze `brightwater_postgresql_practice`.

Prethodna PostgreSQL lekcija: [`NULL` kao nedostajuća vrednost](./04_postgresql_null_the_missing_value.md).

## 1. Bezbedno povezivanje

SQL vežbe su read-only i namenjene su bazi `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Iz korena repozitorijuma poveži se ovako:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Pre pokretanja primera potvrdi odredište:

```sql
SELECT current_database() AS database, current_setting('port') AS port;
```

U `psql` se `NULL` podrazumevano prikazuje prazno; radi lakšeg razlikovanja možeš podesiti `\pset null '[NULL]'`. To je `psql` meta-komanda koja utiče samo na prikaz. SQL skripta je podeljena komentarima `-- @block`; u SQLTools-u koristi **Run Selected Query**, a iz `psql`-a možeš učitati datoteku pomoću `\i`. Poseban CLI fajl nije potreban jer lekcija ne uvodi nove `psql` meta-komande ni administrativne programe.

## 2. `ORDER BY`: zadaj redosled

Relacione tabele same po sebi nemaju garantovan redosled redova. Bez `ORDER BY` baza može vratiti redove redosledom koji odgovara planu izvršavanja, indeksu ili drugim detaljima implementacije; isti upit kasnije može vratiti drugi redosled. Ako je redosled važan za korisnika, izveštaj ili straničenje, navedi ga eksplicitno.

```sql
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

`DESC` uređuje cenu opadajuće, od najveće ka najmanjoj; `ASC` uređuje ID rastuće i podrazumeva se ako se smer ne navede. Kriterijumi se razmatraju sleva nadesno: prvo se upoređuje cena, a `product_id` se koristi kada je cena jednaka.

U proveravanoj kopiji prvih pet rezultata su:

| `product_id` | `product_name`           | `unit_price` |
| -----------: | ------------------------ | -----------: |
|           36 | Teak Dining Table 6 Seat |       899.00 |
|           50 | Coffee Table Oak         |       399.00 |
|           35 | Teak Garden Bench        |       349.00 |
|            6 | Copper Saucepan Set      |       249.00 |
|           51 | Bedside Table Walnut     |       249.00 |

Dva proizvoda imaju istu cenu `249.00`. Samo `ORDER BY unit_price DESC` ne određuje njihov međusobni redosled; dodatni `product_id ASC` čini ga predvidljivim. Pošto je `product_id` jedinstven, kombinacija kriterijuma daje ukupni redosled proizvoda. Dodaj jedinstveni kriterijum kao poslednji kriterijum za razrešenje izjednačenja (tie-breaker) kada je važno da redovi sa jednakim vrednostima ne menjaju mesta.

Više sortiranih kolona omogućava leksikografsko uređivanje, gde se svaki sledeći kriterijum koristi samo kada su prethodni jednaki:

```sql
SELECT customer_id, state, city
FROM public.customers
ORDER BY state ASC, city ASC NULLS LAST, customer_id ASC
LIMIT 10;
```

Ovaj upit prvo uređuje po državi, zatim po gradu unutar države, a na kraju po jedinstvenom ID-u. Smer važi samo za kriterijum uz koji je naveden; na primer, `ORDER BY state ASC, city DESC` ne menja smer sortiranja države.

Sortiranje menja redosled rezultata upita, ne fizički raspored podataka u tabeli. Izraz bez `ORDER BY` ne garantuje prirodni redosled po primarnom ključu niti redosled kojim su redovi ubačeni.

## 3. `LIMIT`: ograniči broj rezultata

`LIMIT n` traži najviše `n` redova od rezultata koji je upit izgradio. Sam po sebi ne bira „najveće“, „najnovije“ ili „prve“ vrednosti; za to je potreban odgovarajući `ORDER BY`.

```sql
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

Ovo vraća pet najskupljih proizvoda, uz određen redosled jednakih cena. Ako filter ostavi samo tri reda, `LIMIT 5` vraća tri, ne dopunjava rezultat. `LIMIT` broji redove rezultata, ne numeričke vrednosti ID-a i ne sve redove koji dele cenu poslednjeg mesta.

PostgreSQL takođe podržava standardni SQL oblik `FETCH FIRST 5 ROWS ONLY` za ograničavanje rezultata. `LIMIT` je uobičajen PostgreSQL oblik i često se koristi u primerima i aplikacijama; oba oblika zahtevaju `ORDER BY` ako je potreban određen izbor redova.

## 4. `OFFSET`: preskoči redove pre stranice

Da bi se dobila sledeća stranica istog sortiranog skupa, kombinuj `LIMIT` i `OFFSET`:

```sql
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5 OFFSET 5;
```

`OFFSET 5` preskače prvih pet redova sortirane sekvence, a `LIMIT 5` uzima najviše narednih pet, odnosno pozicije 6–10. `OFFSET` ne preskače proizvode čiji je ID manji od pet niti menja podatke.

| Stranica | Veličina stranice (`LIMIT`) | `OFFSET` | Pozicije sortirane sekvence |
| -------: | --------------------------: | -------: | --------------------------- |
|        1 |                           5 |        0 | 1–5                         |
|        2 |                           5 |        5 | 6–10                        |
|        3 |                           5 |       10 | 11–15                       |

Za broj stranice koji počinje od 1, formula je `offset = (broj_stranice - 1) * velicina_stranice`. Aplikacija treba da proveri da je broj stranice i veličina stranice pozitivan ceo broj, a izračunati `OFFSET` nenegativan. PostgreSQL ne koristi negativan `LIMIT` kao neograničen rezultat, pa nemoj prenositi takvu SQLite specifičnost u aplikacioni kod.

### Stabilnost i granice stranica

Jedinstveno sortiranje određuje redosled za konkretno stanje podataka. Ako se drugi proces između zahteva doda, ukloni ili izmeni proizvod, njegovo mesto može se pomeriti i redovi mogu preći sa jedne OFFSET stranice na drugu. Ako se stranice čitaju unutar istog snapshot-a (doslednog prikaza podataka u transakciji), odgovarajući nivo izolacije može pomoći da upiti vide isto stanje; za obične nezavisne zahteve ne pretpostavljaj da skup ostaje nepromenjen.

Veliki `OFFSET` može biti skup: baza obično mora da pronađe i preskoči sve prethodne redove pre nego što vrati stranicu. Za duge liste koje se listaju unapred često je bolje nastaviti posle poslednjeg viđenog sort-ključa, što se zove **keyset pagination**. Za prethodno uređivanje po ceni opadajuće i ID-u rastuće, ako je poslednji red prve stranice `(unit_price = 249.00, product_id = 51)`, sledeća stranica može početi ovako:

```sql
SELECT product_id, product_name, unit_price
FROM public.products
WHERE unit_price < 249.00
   OR (unit_price = 249.00 AND product_id > 51)
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
```

U aplikaciji bi `249.00` i `51` dolazili iz poslednjeg reda prethodne stranice kao vezani parametri, ne kao tekst spojen u SQL. Smer poređenja prati svaki redosledni kriterijum: cena ide naniže (`<`), a jedinstveni ID naviše (`>`). Keyset pristup je dobar za sledeću/prethodnu stranicu, ali ne daje direktan skok na proizvoljan broj stranice.

## 5. `NULL` pri sortiranju: PostgreSQL i SQLite se razlikuju

PostgreSQL podrazumevano stavlja `NULL` **posle** poznatih vrednosti za `ASC`, a **pre** njih za `DESC`. SQLite podrazumevano tretira `NULL` kao manji od poznatih vrednosti, pa je u rastućem redosledu na početku, a u opadajućem na kraju. Ako je položaj nedostajućih vrednosti važan, zadaj ga eksplicitno:

```sql
SELECT customer_id, city
FROM public.customers
ORDER BY city ASC NULLS LAST, customer_id ASC
LIMIT 10;
```

Za obrnut redosled koristi `NULLS FIRST`. Ove oznake čine nameru jasnom i izbegavaju oslanjanje na različite podrazumevane vrednosti dijalekata. U Brightwater kopiji 12 kupaca nema unet grad; `NULL` nije prazan string i njegovo mesto u sortiranju ne govori ništa o alfabetnom poretku teksta.

## 6. `DISTINCT`: jedinstveni redovi rezultata

`DISTINCT` uklanja ponovljene **redove iz projekcije**, odnosno kombinacije vrednosti koje `SELECT` vraća; ne briše niti menja izvorne redove u tabeli. Kada se bira jedna kolona, porede se vrednosti te kolone:

```sql
SELECT DISTINCT state
FROM public.customers
ORDER BY state ASC;
```

U trenutnoj kopiji upit vraća 10 kodova države: `AZ`, `CO`, `FL`, `GA`, `IL`, `MA`, `NY`, `OR`, `TX` i `WA`. Bez `ORDER BY` vrednosti bi i dalje bile jedinstvene, ali redosled njihovog prikaza ne bi bio garantovan.

Kada se bira više kolona, `DISTINCT` uklanja ponovljene kombinacije svih izabranih vrednosti:

```sql
SELECT DISTINCT state, city
FROM public.customers
ORDER BY state ASC, city ASC NULLS LAST;
```

To vraća jedan red za svaki jedinstven par `(state, city)`, ne jedan red po državi. Dodavanje `customer_id`, koji je jedinstven, značilo bi da svaki kupac ostaje poseban rezultat.

`SELECT DISTINCT city` može prikazati jedan `NULL` red ako neki kupci nemaju unet grad. `COUNT(DISTINCT city)` računa samo različite vrednosti koje nisu `NULL`, zato se broj iz agregata može razlikovati od broja redova upita koji prikazuje `DISTINCT city`:

```sql
SELECT
    COUNT(DISTINCT city) AS known_distinct_cities,
    COUNT(*) FILTER (WHERE city IS NULL) AS customers_without_city,
    COUNT(*) AS all_customers
FROM public.customers;
```

U trenutnoj kopiji ima 16 različitih poznatih gradova, 12 kupaca bez grada i 500 kupaca ukupno; `SELECT DISTINCT city` zato prikazuje 17 vrednosti ako se računa i jedan `NULL`.

Kod `SELECT DISTINCT` PostgreSQL zahteva da se izrazi iz `ORDER BY` nalaze i u listi izabranih izraza. U prethodnom upitu možeš sortirati po `state` i `city`, jer su obe kolone izabrane. Ako se rezultat deduplikuje po jednoj koloni, ali želi sortirati po neizabranoj vrednosti iz više izvornih redova, najpre definiši koju vrednost treba zadržati ili agregirati; ne oslanjaj se na proizvoljan redosled izvornih duplikata.

### PostgreSQL proširenje: `DISTINCT ON`

PostgreSQL proširuje standardni `DISTINCT` izrazom `DISTINCT ON (kolona)`. On zadržava prvi red za svaku vrednost navedenog izraza, prema `ORDER BY` redosledu. Sledeći primer bira najskuplji proizvod u svakoj kategoriji, a ID određuje pobednika ako su cene jednake:

```sql
SELECT DISTINCT ON (category_id)
       category_id, product_id, product_name, unit_price
FROM public.products
ORDER BY category_id, unit_price DESC, product_id ASC;
```

Izrazi unutar `DISTINCT ON` moraju da odgovaraju vodećim izrazima `ORDER BY`; zato `category_id` stoji prvi. Bez ostatka sortiranja izbor reda iz grupe sa jednakim cenama nije određen. Ovo je PostgreSQL specifično i nije isto što i standardni `DISTINCT`, koji poredi sve izabrane kolone.

U trenutnoj Brightwater kopiji rezultat sadrži 13 kategorija koje imaju proizvode; kategorija bez proizvoda ne može dati red. Ovaj obrazac je koristan za „najnoviji red po korisniku“ ili „najskuplji proizvod po kategoriji“, ali pravilo za odabir pobedničkog reda mora biti jasno definisano.

## 7. Mentalni model upita

Za potrebe razumevanja, rezultat možeš zamisliti kao tok: izaberi izvor i filtriraj ga, projektuj kolone, po potrebi ukloni duplikate, zadaj redosled, a zatim preskoči i ograniči rezultate. Ovo je logički model, ne obećanje o fizičkom redosledu kojim će PostgreSQL izvršavati plan:

```mermaid
flowchart LR
    Source["FROM i JOIN"] --> Filter["WHERE"]
    Filter --> Projection["SELECT"]
    Projection --> Unique["DISTINCT po izabranim vrednostima"]
    Unique --> Sort["ORDER BY"]
    Sort --> Page["OFFSET pa LIMIT"]
    Page --> Result["Vraćeni redovi"]
```

## 8. Vežbe i provera razumevanja

Pokreni [SQL skriptu lekcije 05](../sql/08_querying_data_UPDATED/05_postgresql_order_by_limit_offset_and_distinct.sql) nad Brightwater bazom, a zatim uporedi je sa [SQLAlchemy 2.0 primerom](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/05_order_by_limit_offset_and_distinct.py). Sve naredbe su read-only.

1. Zašto `LIMIT 5` bez `ORDER BY` ne znači „pet najskupljih“?
2. Zašto `product_id` treba dodati u sortiranje po ceni pre nego što se pravi stranica?
3. Koje pozicije vraća `LIMIT 5 OFFSET 5` i zašto `OFFSET` nema veze sa vrednošću ID-a?
4. Kako se položaj `NULL` pri podrazumevanom sortiranju u PostgreSQL-u razlikuje od SQLite-a? Kako ga eksplicitno kontrolišeš?
5. Šta `DISTINCT state, city` smatra duplikatom? Šta se menja ako se doda `customer_id`?
6. Zašto `SELECT DISTINCT city` može prikazati `NULL`, dok ga `COUNT(DISTINCT city)` ne broji?
7. Kako `DISTINCT ON (category_id)` bira red i zašto su bitni vodeći `ORDER BY` kriterijumi?
8. Zašto čak ni jedinstven `ORDER BY` ne garantuje da će dve stranice ostati iste kada se podaci menjaju između zahteva?

Samostalno: prikaži treću stranicu od po pet proizvoda po ceni, zatim pronađi jedinstvene parove `state, city` samo za `CO`. Uporedi `COUNT(DISTINCT city)` sa rezultatom koji uključuje `NULL`.

## 9. Veza sa SQLAlchemy 2.0

Izvršivi primer [05_order_by_limit_offset_and_distinct.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/05_order_by_limit_offset_and_distinct.py) koristi postojeće PostgreSQL Brightwater modele i read-only `SessionLocal`. `Select.order_by()` gradi `ORDER BY`, `.limit()` i `.offset()` grade straničenje, a `.distinct()` uklanja duplikate iz svih izabranih izraza:

```python
products_by_price = (
    select(Product.product_id, Product.product_name, Product.unit_price)
    .order_by(Product.unit_price.desc(), Product.product_id.asc())
)
second_page = products_by_price.limit(5).offset(5)
```

Za jednostavan spisak različitih stanja:

```python
distinct_states = (
    select(Customer.state)
    .distinct()
    .order_by(Customer.state.asc().nulls_last())
)
```

SQLAlchemy podržava PostgreSQL `DISTINCT ON` preko izraza `.distinct(Product.category_id)` uz `ORDER BY` koji počinje istom kolonom. To je dijalekatsko proširenje; `.distinct()` bez argumenata ostaje uobičajeni oblik za standardni `DISTINCT`. U primeru lekcije prikazani su i jedinstveni gradovi, stranice proizvoda i izbor proizvoda po kategoriji.

Za `LIMIT` i `OFFSET` u aplikaciji prosleđuj validirane cele brojeve; SQLAlchemy ih šalje kao parametre umesto spajanja korisničkog unosa sa SQL tekstom. Smer sortiranja, tie-breaker i položaj `NULL` i dalje su odgovornost upita i moraju biti izričito definisani kada utiču na rezultat.
