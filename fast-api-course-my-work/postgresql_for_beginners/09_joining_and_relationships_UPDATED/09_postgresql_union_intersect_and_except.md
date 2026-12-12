# 09 — `UNION`, `INTERSECT` i `EXCEPT` u PostgreSQL-u

## Cilj lekcije

**Skupovni operatori** kombinuju rezultatne redove dva ili više `SELECT` upita. Za razliku od `JOIN`-a, koji povezuje kolone iz redova različitih tabela, skupovni operatori porede ili slažu redove jedan ispod drugog. PostgreSQL podržava `UNION`, `INTERSECT` i `EXCEPT`, kao i njihove varijante `ALL`, pa je važno razlikovati uklanjanje duplikata od očuvanja broja pojavljivanja.

Lekcija koristi Brightwater PostgreSQL bazu `brightwater_postgresql_practice` i prati [SQLite lekciju 09](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md), njen [transkript](../../sqlite_for_beginners/transcripts/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT_transcript.txt), [SQL primer](../../sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql) i [SQLAlchemy primer](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.py). Za PostgreSQL sintaksu i pravila kombinovanja vidi [zvaničnu dokumentaciju za `UNION`, `INTERSECT` i `EXCEPT`](https://www.postgresql.org/docs/19/queries-union.html).

Prethodna PostgreSQL lekcija: [CTE-jevi i rekurzivni CTE-jevi](./08_postgresql_common_table_expressions_including_recursive_ctes.md). Sledeći izvorni SQLite materijal je [Projekat 2: analiza prodaje za rukovodioca maloprodaje](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md).

## Priprema i pokretanje

Kursna PostgreSQL baza koristi port `5433`; navedi ga da ne bi slučajno radio nad odvojenim PostgreSQL 16 klasterom na portu `5432`. Iz korena repozitorijuma možeš izvršiti read-only SQL vežbu ovako:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/09_postgresql_union_intersect_and_except.sql
```

Skripta sadrži samo `SELECT` upite, uključujući sintetičke `VALUES` skupove za demonstraciju duplikata i prioriteta operatora; ne menja kursnu bazu. U SQLTools-u izaberi upit i koristi **Run Selected Query**. Poseban `psql` CLI fajl nije potreban jer lekcija ne uvodi meta-komande.

## 1. Skupovni operatori kombinuju cele redove

Osnovni oblik je:

```sql
SELECT izraz_1, izraz_2
FROM izvor_1

UNION | UNION ALL | INTERSECT | INTERSECT ALL | EXCEPT | EXCEPT ALL

SELECT izraz_1, izraz_2
FROM izvor_2;
```

Oba ulazna upita moraju da vrate isti broj kolona, u istom redosledu, a odgovarajuće kolone moraju imati tipove koje PostgreSQL može da usaglasi. **Projekcija** je skup kolona i izraza koje `SELECT` vraća; operator ih uparuje po poziciji, ne po imenu: prva kolona levog upita poredi se sa prvom kolonom desnog upita. Nazive kolona izlaznog rezultata PostgreSQL preuzima iz prvog `SELECT` dela, pa alias u drugoj grani ne menja naziv rezultata. **Složeni (compound) upit** je upit sastavljen od više `SELECT` grana povezanih skupovnim operatorima.

Operatori porede ceo izabrani red. Ako kombinuješ `(city, state)`, onda su `(Austin, TX)` i `(Austin, GA)` različiti redovi. Proveri da kolone na istoj poziciji imaju isto poslovno značenje; kompatibilan tip sam po sebi ne garantuje smislen rezultat.

```mermaid
flowchart LR
    A["SELECT izvor A"] --> S["UNION / INTERSECT / EXCEPT"]
    B["SELECT izvor B"] --> S
    S --> R["Kombinovani redovi"]
    TA["Tabela A"] --> J["JOIN po uslovu"]
    TB["Tabela B"] --> J
    J --> C["Redovi sa kombinovanim kolonama"]
```

## 2. `UNION` pravi skup različitih redova

Sledeći upit nalazi jedinstvene parove grada i države koji se pojavljuju među prodavnicama ili kupcima:

```sql
SELECT city, state
FROM public.stores

UNION

SELECT city, state
FROM public.customers
ORDER BY state NULLS FIRST, city NULLS FIRST
LIMIT 15;
```

`UNION` uklanja duplirane cele redove iz kombinovanog rezultata; podrazumevana semantika je ista kao `UNION DISTINCT`. U aktuelnoj Brightwater kopiji postoji 21 različit par grada i države. `LIMIT 15` ograničava konačan kombinovani rezultat, a ne svaki `SELECT` zasebno. `ORDER BY` takođe sortira završni skup.

Primer namerno navodi `NULLS FIRST` za obe kolone. PostgreSQL u rastućem redosledu podrazumevano stavlja `NULL` vrednosti na kraj, dok ih SQLite stavlja na početak; eksplicitna pozicija `NULL` vrednosti olakšava poređenje prvih 15 redova između baza. Rezultat može i dalje zavisiti od **kolacije** — pravila poređenja i sortiranja tekstualnih vrednosti — zato za identične rezultate između različitih sistema proveri i ta pravila.

Duplikat znači da su sve izabrane kolone iste. Skupovna deduplikacija tretira `NULL` u istoj poziciji kao jednak drugom `NULL`-u za potrebe uklanjanja duplikata, iako izraz `NULL = NULL` i dalje ne daje `TRUE`:

```sql
SELECT NULL::text AS value
UNION
SELECT NULL::text;
```

Ovaj rezultat sadrži jedan red. Ako se uz `NULL` razlikuje druga kolona, na primer `(NULL, 'CO')` u odnosu na `(NULL, 'FL')`, to su različiti redovi i oba mogu ostati u rezultatu.

## 3. `UNION ALL` čuva svako pojavljivanje

`UNION ALL` spaja sve redove bez uklanjanja duplikata:

```sql
SELECT COUNT(*) AS all_location_rows
FROM (
    SELECT city, state
    FROM public.stores

    UNION ALL

    SELECT city, state
    FROM public.customers
) AS all_locations;
```

Rezultat je 506 redova: šest prodavnica i 500 kupaca. `UNION ALL` čuva i duplikate unutar jednog izvora i duplikate između dva izvora. Obično izbegava posao deduplikacije koji `UNION` mora da uradi, ali „uvek brži“ nije garancija; prvenstveno ga izaberi kada svaki red predstavlja zasebno pojavljivanje koje želiš da sačuvaš.

Zajednička lista ljudi je dobar slučaj za `UNION ALL`, jer svaki zaposleni i svaki kupac treba da ostane poseban red:

```sql
SELECT
    first_name,
    last_name,
    'employee'::text AS person_type
FROM public.employees

UNION ALL

SELECT
    first_name,
    last_name,
    'customer'::text AS person_type
FROM public.customers
ORDER BY last_name NULLS FIRST, first_name NULLS FIRST, person_type NULLS FIRST;
```

U aktuelnoj kopiji rezultat sadrži 541 red: 41 zaposlenog i 500 kupaca. `person_type` razlikuje osobu iz jednog izvora od osobe sa istim imenom iz drugog. Eksplicitni `::text` pokazuje da su obe grane usaglašene na tekstualni tip; u ovom primeru PostgreSQL bi mogao i sam da izvede tip, ali eksplicitan `CAST` postaje koristan kada su tipovi ili `NULL` konstante dvosmisleni.

## 4. `INTERSECT` zadržava zajedničke redove

Gradovi u kojima postoje i prodavnica i kupac:

```sql
SELECT city
FROM public.stores

INTERSECT

SELECT city
FROM public.customers
ORDER BY city;
```

U aktuelnoj kopiji rezultat sadrži šest gradova: `Atlanta`, `Austin`, `Boston`, `Chicago`, `Denver` i `Portland`. `INTERSECT` vraća zajedničke različite cele redove; više kupaca iz istog grada ne pravi više pojavljivanja tog grada.

Kada je država deo identiteta lokacije, uporedi oba polja:

```sql
SELECT city, state
FROM public.stores

INTERSECT

SELECT city, state
FROM public.customers
ORDER BY state NULLS FIRST, city NULLS FIRST;
```

U ovoj kopiji rezultat je šest parova grada i države. Poređenje samo `city` može pogrešno spojiti istoimene gradove iz različitih država.

### PostgreSQL `INTERSECT ALL`

PostgreSQL podržava `INTERSECT ALL`, koji čuva broj ponavljanja zajedničkog reda. Ako se red pojavi `m` puta levo i `n` puta desno, `INTERSECT ALL` vraća `min(m, n)` njegovih pojavljivanja; običan `INTERSECT` ga vraća najviše jednom:

```sql
SELECT value FROM (VALUES (1), (1), (1), (2)) AS left_set(value)
INTERSECT ALL
SELECT value FROM (VALUES (1), (1), (3)) AS right_set(value)
ORDER BY value;
```

Rezultat sadrži dve pojave vrednosti `1`. SQLite podržava `INTERSECT`, ali ne i `INTERSECT ALL`; ako isti upit treba da radi u oba sistema, koristi osnovni operator ili napiši prenosivu zamenu uz pažljivo obrađivanje duplikata.

## 5. `EXCEPT` oduzima desni skup od levog

Proizvodi koji se ne pojavljuju ni u jednoj stavci porudžbine:

```sql
SELECT product_id
FROM public.products

EXCEPT

SELECT product_id
FROM public.order_items
ORDER BY product_id;
```

Rezultat su ID-jevi proizvoda `46` i `56`. `EXCEPT` vraća različite cele redove koji postoje u levom upitu, a ne postoje u desnom; zato je redosled grana važan. Obrnut upit znači „ID-jevi stavki koji ne postoje među proizvodima“, što je drugo pitanje. Duplikati u ulaznim skupovima ne prave duplikate u običnom `EXCEPT` rezultatu.

### PostgreSQL `EXCEPT ALL`

`EXCEPT ALL` čuva višak ponavljanja iz levog skupa. Ako se red pojavi `m` puta levo i `n` puta desno, rezultat zadržava `max(m - n, 0)` pojavljivanja:

```sql
SELECT value FROM (VALUES (1), (1), (1), (2)) AS left_set(value)
EXCEPT ALL
SELECT value FROM (VALUES (1), (1), (3)) AS right_set(value)
ORDER BY value;
```

Rezultat sadrži jednu pojavu `1` i jednu pojavu `2`. SQLite podržava `EXCEPT`, ali ne i `EXCEPT ALL`; ta razlika je važna kada brojevi ponavljanja nose značenje.

`EXCEPT` se može koristiti za poređenje projekcija redova, dok `NOT EXISTS` izražava uslov da za konkretan spoljašnji red ne postoji povezani red. Rezultat može biti isti u nekim upitima, ali način na koji se definišu redovi, duplikati i `NULL` vrednosti treba da odgovara konkretnom poslovnom pitanju.

## 6. Broj, redosled i tipovi kolona

### Kolone se uparuju po poziciji

Leva i desna strana moraju da vrate isti broj izraza. Ovaj primer je neispravan jer prva strana vraća dve kolone, a druga jednu:

```sql
-- Neispravno: broj rezultatnih kolona nije isti.
SELECT city, state
FROM public.stores
UNION
SELECT city
FROM public.customers;
```

Uskladi projekcije tako da oba `SELECT` dela vrate, na primer, `city, state` tim redosledom. Nemoj se oslanjati na alias u drugoj grani da preusmeri uparivanje: operator i dalje poredi prvu kolonu sa prvom, drugu sa drugom.

### PostgreSQL usaglašava tip svake izlazne kolone

Odgovarajuće kolone moraju imati kompatibilne tipove i PostgreSQL za svaku poziciju određuje zajednički rezultatni tip. Ako se tipovi ne mogu implicitno usaglasiti, eksplicitno ih pretvori pomoću `CAST` ili skraćenog `::` zapisa, na primer `product_id::text`. `NULL` i string literal bez eksplicitnog tipa mogu u nekim kombinacijama otežati određivanje tipa; `NULL::text` i `'unknown'::text` jasno zadaju nameru.

Nazive kolona rezultata uglavnom preuzima od prvog `SELECT` dela. Zato postavi razumljive aliase u prvoj grani i koristi ih za završni `ORDER BY`. Ako su tekstualne kolone različitih ili nedovoljno određenih kolacija, PostgreSQL može zahtevati eksplicitan `COLLATE`; tip `text` sam po sebi ne garantuje identično sortiranje na različitim serverima.

## 7. Prioritet operatora i zagrade

U PostgreSQL-u `INTERSECT` ima viši prioritet od `UNION` i `EXCEPT`; `UNION` i `EXCEPT` imaju jednak prioritet i grupišu se sleva nadesno. SQLite compound operatori grupišu se sleva nadesno, pa isti zapis bez zagrada može dati drugačiji rezultat:

```sql
SELECT 1 AS value
UNION
SELECT 2
INTERSECT
SELECT 2
ORDER BY value;
```

PostgreSQL ovo tumači kao `1 UNION (2 INTERSECT 2)` i vraća `1` i `2`; SQLite prvo računa `1 UNION 2`, a zatim taj rezultat preseca sa `2`, pa vraća samo `2`. Kada je redosled važan, koristi zagrade ili podupit da grupisanje bude vidljivo:

```sql
SELECT value
FROM (
    (SELECT 1 AS value UNION SELECT 2)
    INTERSECT
    SELECT 2
) AS grouped_result
ORDER BY value;
```

Zagrade nisu samo stilski detalj: one dokumentuju matematičko značenje izraza i uklanjaju zavisnost od različitog prioriteta dijalekata.

## 8. `ORDER BY`, `LIMIT` i grane compound upita

`ORDER BY` i `LIMIT` na kraju compound upita važe za ceo kombinovani rezultat:

```sql
SELECT city, state FROM public.stores
UNION
SELECT city, state FROM public.customers
ORDER BY state NULLS FIRST, city NULLS FIRST
LIMIT 15;
```

PostgreSQL ne garantuje redosled rezultata bez završnog `ORDER BY`. U compound upitu `ORDER BY` se obično poziva na izlazni alias ili redni broj kolone, a ne na proizvoljan izraz koji nije u projekciji. Ako želiš da sortiraš po dodatnom izrazu kao `lower(city)`, obavij compound upit u podupit, pa sortiraj spolja:

```sql
SELECT city, state
FROM (
    SELECT city, state FROM public.stores
    UNION
    SELECT city, state FROM public.customers
) AS locations
ORDER BY lower(city), state;
```

Ako svaka grana treba svoj `ORDER BY` ili `LIMIT`, stavi tu granu u zagrade ili je obavij u zaseban CTE/podupit. U suprotnom `LIMIT` na kraju ograničava ceo compound rezultat, ne samo poslednji `SELECT`.

## 9. `UNION` i `JOIN` odgovaraju na različita pitanja

- **Skupovni operator** kombinuje rezultatne redove vertikalno; projekcije moraju imati usklađen broj, redosled i tipove kolona.
- **`JOIN`** kombinuje kolone vodoravno na osnovu uslova povezivanja; jedno poklapanje može dati više redova ako postoji više povezanih zapisa.
- `UNION` uklanja duplirane cele redove, dok `JOIN` ne uklanja duplikate automatski.
- `UNION ALL` čuva svako pojavljivanje, `INTERSECT` poredi zajedničke projekcije, a `EXCEPT` računa razliku levog i desnog skupa.

Kada želiš samo da proveriš postojanje povezanog reda, razmotri `EXISTS` ili `NOT EXISTS`; kada treba da vratiš i porediš projekciju redova, skupovni operator je često direktniji.

## 10. Česte greške

- **Različit broj kolona:** svaka grana mora vratiti isti broj izraza.
- **Pogrešan redosled kolona:** uparivanje je po poziciji, a ne po imenu ili aliasu.
- **Tipovi nisu kompatibilni:** eksplicitno kastuj obe grane u zajednički smislen tip.
- **Očekuješ da `UNION ALL` uklanja duplikate:** on namerno čuva sva pojavljivanja.
- **Pretpostaviš da SQLite podržava `INTERSECT ALL` ili `EXCEPT ALL`:** te varijante su dostupne u PostgreSQL-u, ali ne i u SQLite-u.
- **Obrneš redosled uz `EXCEPT`:** levi skup je kandidat, desni skup oduzima redove.
- **Mešaš PostgreSQL i SQLite prioritet:** u PostgreSQL-u `INTERSECT` ima viši prioritet; SQLite obrađuje compound operatore sleva nadesno.
- **Očekuješ da `LIMIT` važi samo za poslednju granu:** nezagradjeni završni `LIMIT` ograničava ceo compound rezultat.
- **Oslanjaš se na podrazumevani redosled `NULL` vrednosti:** PostgreSQL i SQLite imaju različita podrazumevana pravila za rastuće sortiranje.
- **Pretpostaviš da će operator sortirati rezultat:** dodaj završni `ORDER BY` ako je redosled deo zahteva.

## Veza sa SQLAlchemy 2.0

Potpun izvršivi primer nalazi se u [09_union_intersect_and_except.py](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/09_union_intersect_and_except.py), a pokretanje u [README-u PostgreSQL Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md#bezbedna-konekcija). SQLAlchemy Core kombinuje `Select` izraze metodama `.union()`, `.union_all()`, `.intersect()`, `.intersect_all()`, `.except_()` i `.except_all()`. Rezultat je `CompoundSelect`; obavij ga u `.subquery("ime")` kada želiš spoljašnji `ORDER BY`, `LIMIT`, projekciju ili sledeći skupovni operator.

Primer za lokacije koristi `NULLS FIRST` eksplicitno, a sintetički skupovi pokazuju broj ponavljanja za `INTERSECT ALL` i `EXCEPT ALL`:

```python
from sqlalchemy import literal, select, union_all

left_values = union_all(
    select(literal(1).label("value")),
    select(literal(1)),
    select(literal(1)),
    select(literal(2)),
).subquery("left_values")
right_values = union_all(
    select(literal(1).label("value")),
    select(literal(1)),
    select(literal(3)),
).subquery("right_values")

intersection = select(left_values.c.value).intersect_all(
    select(right_values.c.value)
)
difference = select(left_values.c.value).except_all(
    select(right_values.c.value)
)
```

Ovaj oblik prvo imenuje dva skupa koji čuvaju ponavljanja, pa pokreće `INTERSECT ALL` ili `EXCEPT ALL` nad njihovim vrednostima; time se čuva nameravani broj ponavljanja i eksplicitno prikazuje uparivanje kolona. SQLAlchemy samo gradi SQL izraz: PostgreSQL i dalje određuje tipove, deduplikaciju, `NULL` ponašanje, prioritete i završni redosled. Svi primeri u [Python vežbi](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/09_union_intersect_and_except.py) koriste read-only `SessionLocal`.
