# 03 — `IN`, `BETWEEN`, `LIKE` i SQLite `GLOB` u PostgreSQL-u

## Cilj lekcije

U prethodnoj lekciji povezivali smo uslove pomoću `WHERE`, `AND`, `OR` i zagrada. Sada učimo kako `IN` proverava pripadnost skupu, kako `BETWEEN` bira opseg sa uključenim granicama i kako `LIKE` i PostgreSQL obrasci pretražuju tekst. Posebno ćemo razdvojiti SQLite `GLOB` od PostgreSQL sintakse: PostgreSQL nema `GLOB` operator, pa ćemo pokazati odgovarajuće alternative.

Ova lekcija prati SQLite [lekciju o `IN`, `BETWEEN`, `LIKE` i `GLOB`](../../sqlite_for_beginners/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.md), ali koristi PostgreSQL šemu i vrednosti u bazi `brightwater_postgresql_practice`. Osnovne rezultate proverio sam nad trenutnom Brightwater kopijom na portu `5433`; ako se radna kopija kasnije izmeni, kontrolni brojevi mogu da se promene.

Prethodna PostgreSQL lekcija: [filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada](./02_postgresql_filtering_with_where_and_or_and_brackets.md).

Sledeća PostgreSQL lekcija: [`NULL` kao nedostajuća vrednost](./04_postgresql_null_the_missing_value.md).

## 1. Bezbedno povezivanje i provera ciljne baze

SQL vežbe su samo za čitanje. Iz korena repozitorijuma poveži se sa bazom Brightwater u PostgreSQL 19 klasteru na portu `5433`:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Pre izvršavanja možeš proveriti odredište:

```sql
SELECT current_database() AS database, current_setting('port') AS port;
```

U skriptama koristimo `public.` ispred imena tabela da bi bila jasna šema u kojoj se nalaze. U VS Code SQLTools-u izaberi upit i koristi **Run Selected Query**; u `psql` možeš učitati kompletnu skriptu pomoću `\i`. Poseban CLI fajl nije potreban jer lekcija ne zavisi od PostgreSQL meta-komandi niti administrativnih alata.

## 2. `IN` — provera pripadnosti skupu

`IN` proverava da li vrednost u jednom redu odgovara bilo kojoj vrednosti sa liste. Poslovni zahtev je da pronađemo kupce iz Teksasa, Kolorada ili Džordžije:

```sql
SELECT customer_id, first_name, last_name, state
FROM public.customers
WHERE state IN ('TX', 'CO', 'GA')
ORDER BY customer_id
LIMIT 10;
```

U trenutnoj kopiji upit odgovara **225 kupaca**. Provera po državama daje CO: 67, GA: 55 i TX: 103:

```sql
SELECT state, COUNT(*) AS customer_count
FROM public.customers
WHERE state IN ('TX', 'CO', 'GA')
GROUP BY state
ORDER BY state;
```

Isti uslov možemo zapisati sa više poređenja povezanim pomoću `OR`:

```sql
SELECT COUNT(*) AS customer_count
FROM public.customers
WHERE state = 'TX'
   OR state = 'CO'
   OR state = 'GA';
```

`IN` je pregledniji kada više vrednosti proveravaš nad istom kolonom. Duplikat u listi, na primer `IN ('TX', 'TX')`, ne prikazuje isti red dva puta: `IN` je uslov nad svakim izvornim redom, a ne spajanje sa listom koje bi umnožilo redove.

### `NOT IN` i `NULL`

`NOT IN` bira redove čija vrednost nije jednaka nijednoj vrednosti na listi:

```sql
SELECT COUNT(*) AS customers_outside_selected_states
FROM public.customers
WHERE state NOT IN ('TX', 'CO', 'GA');
```

U trenutnoj kopiji rezultat je **275**. Iako je `customers.state` nullable u šemi, svih 500 kupaca u ovoj kopiji imaju popunjenu vrednost za `state`. U opštijem slučaju red sa `state IS NULL` ne prolazi ni `IN`, ni `NOT IN`: poređenje sa `NULL` daje `UNKNOWN`, a `WHERE` zadržava samo redove za koje je uslov `TRUE`. Ako poslovno pitanje traži i redove bez vrednosti, dodaj posebnu proveru:

```sql
SELECT COUNT(*) AS outside_selected_states_or_missing
FROM public.customers
WHERE state NOT IN ('TX', 'CO', 'GA')
   OR state IS NULL;
```

`NULL` u samoj listi `NOT IN` takođe menja rezultat. Ako nema poklapanja, poređenje sa elementom `NULL` ostaje `UNKNOWN`, pa red ne prolazi:

```sql
SELECT
    (3 IN (1, 2, NULL)) IS UNKNOWN AS in_without_match_is_unknown,
    (3 NOT IN (1, 2, NULL)) IS UNKNOWN AS not_in_without_match_is_unknown,
    1 IN (1, 2, NULL) AS in_with_match;
```

Sva tri rezultata su `TRUE`: prva dva izraza su `UNKNOWN`, a poslednji je `TRUE` zato što je pronađeno poklapanje sa `1`. PostgreSQL predstavlja nepoznat logički rezultat kao `NULL`; izraz `IS UNKNOWN` omogućava da ga proverimo eksplicitno.

Prazan skup je još jedna razlika između sistema: SQLite prihvata `IN ()`, dok PostgreSQL tu sintaksu odbija. Zato pre sastavljanja upita definiši šta prazan spisak znači u aplikaciji. Ako znači „ne izaberi nijedan red“, možeš u SQL-u koristiti uslov `FALSE`; SQLAlchemy 2.0 za `.in_([])` napravi odgovarajući prazan skup za dijalekat, ali ne može sam da odluči da li prazan spisak poslovno znači „bez filtera“.

## 3. `BETWEEN` — opseg koji uključuje obe granice

`BETWEEN donja_granica AND gornja_granica` bira vrednosti od donje do gornje granice **uključujući obe**. U PostgreSQL Brightwater šemi je `orders.order_date` tipa `date`, a ne `TEXT`, pa koristimo tipizovane datumske literale:

```sql
SELECT COUNT(*) AS january_orders
FROM public.orders
WHERE order_date BETWEEN DATE '2026-01-01' AND DATE '2026-01-31';
```

Trenutni rezultat je **148** porudžbina. Obe granice su uključene; `BETWEEN` je za ovu kolonu ekvivalentan sledećem izrazu:

```sql
SELECT COUNT(*) AS january_orders
FROM public.orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date <= DATE '2026-01-31';
```

Ključna reč `AND` unutar `BETWEEN` razdvaja granice, a ne dodatni uslov upita. Dodatne provere stavljaju se izvan izraza, na primer `AND status = 'Delivered'`. Ako su donja i gornja granica obrnute, `BETWEEN` ih ne sortira niti zamenjuje.

Drugi primer bira porudžbine od 1. do 7. marta, uključujući oba datuma:

```sql
SELECT order_id, order_date
FROM public.orders
WHERE order_date BETWEEN DATE '2026-03-01' AND DATE '2026-03-07'
ORDER BY order_date, order_id
LIMIT 10;
```

U trenutnoj kopiji postoji **34** takvih porudžbina. Pošto je tip kolone `date`, svaka vrednost predstavlja kalendarski dan i nema deo sa vremenom koji bi granica mogla da izostavi.

### Ako se pretražuje vremenska oznaka

Kod kolone tipa `timestamp` ili `timestamptz` ne treba pretpostaviti da je gornja granica datuma uključila ceo taj dan. Na primer, `TIMESTAMP '2026-01-31'` znači ponoć na početku 31. januara. Za ceo mesec je zato praktičan **poluotvoren opseg**: donja granica je uključena, a početak sledećeg meseca isključen:

```sql
SELECT
    TIMESTAMP '2026-01-31 13:30:00' >= TIMESTAMP '2026-01-01 00:00:00'
    AND TIMESTAMP '2026-01-31 13:30:00' < TIMESTAMP '2026-02-01 00:00:00'
    AS timestamp_is_inside_january;
```

Ovaj samostalan izraz vraća `TRUE`; pri upotrebi nad tabelom zameni timestamp literal vrednošću odgovarajuće kolone. Kod `timestamptz` granice treba izraziti u vremenskoj zoni koju zahteva poslovno pravilo, na primer sa eksplicitnim UTC pomakom, i ne mešati vrednosti različitih zona bez odluke o nameravanoj zoni izveštavanja.

### `BETWEEN` i nepoznate vrednosti

`BETWEEN` logički proverava da li je vrednost veća ili jednaka donjoj i manja ili jednaka gornjoj granici. Ako je neka vrednost `NULL`, deo poređenja može biti `UNKNOWN`; konačni rezultat zavisi i od druge strane uslova:

```sql
SELECT
    5 BETWEEN 10 AND NULL AS false_and_unknown,
    5 BETWEEN 1 AND NULL AS true_and_unknown,
    NULL::integer BETWEEN 1 AND 10 AS null_value;
```

Rezultati su `FALSE`, `NULL` i `NULL`. Prvi izraz je `FALSE AND UNKNOWN`, što daje `FALSE`; drugi je `TRUE AND UNKNOWN`, što daje `UNKNOWN`. Zato nemoj zaključiti da svako pojavljivanje `NULL` u izrazu automatski znači isti konačni rezultat.

## 4. `LIKE` — obrasci sa `%` i `_`

PostgreSQL `LIKE` proverava da li se **ceo tekst** podudara sa obrascem. Znak `%` označava nula ili više znakova, a `_` tačno jedan znak. Da bi tekst pronašao bilo gde unutar vrednosti, obrazac zato obično počinje i završava se sa `%`:

```sql
SELECT product_id, product_name
FROM public.products
WHERE product_name LIKE '%pan%'
ORDER BY product_id;
```

U PostgreSQL Brightwater kopiji ovaj obrazac vraća **3** proizvoda: tri naziva `Saucepan`. Važna razlika u odnosu na izvornu SQLite vežbu jeste podrazumevano poređenje veličine slova: u ovoj PostgreSQL bazi `LIKE` razlikuje velika i mala slova, pa ne pronalazi `Pan` u nazivima dve `Frying Pan` stavke.

PostgreSQL nudi `ILIKE`, proširenje PostgreSQL-a za pretragu koja ne razlikuje velika i mala slova prema aktivnoj lokalizaciji:

```sql
SELECT product_id, product_name
FROM public.products
WHERE product_name ILIKE '%pan%'
ORDER BY product_id;
```

`ILIKE` vraća **5** proizvoda, uključujući i dve `Frying Pan` stavke. Rezultat zavisi od vrednosti i pravila kolacije/locale baze; ovde ga proveravamo nad ASCII nazivima iz ove kopije. SQLite `LIKE` podrazumevano zanemaruje veličinu običnih ASCII slova, pa isti tekstualni upit ne mora da vrati isti broj redova u SQLite-u i PostgreSQL-u.

| Znak u obrascu | Značenje              | Primer                                        |
| -------------- | --------------------- | --------------------------------------------- |
| `%`            | Nula ili više znakova | `'%pan%'` — `pan` se može nalaziti bilo gde.  |
| `_`            | Tačno jedan znak      | `'BW-07_'` odgovara vrednosti poput `BW-07A`. |

`%` i `_` su džokeri, odnosno posebni znaci obrasca. Ako treba da pronađeš te znakove doslovno, izaberi escape znak i navedi ga u `ESCAPE` klauzuli:

```sql
SELECT
    'popust 100%' LIKE '%!%%' ESCAPE '!' AS literal_percent,
    'item_1' LIKE 'item!_1' ESCAPE '!' AS literal_underscore;
```

Oba rezultata su `TRUE`. U prvom obrascu `!%` označava doslovni znak `%`, dok preostali `%` zadržava značenje džokera; u drugom `!_` označava doslovnu donju crtu. Parametrizacija i escape rešavaju različite probleme: SQL parametri odvajaju vrednosti od SQL strukture, ali `%` i `_` unutar parametra i dalje imaju značenje obrasca ako ih posebno ne escapuješ.

## 5. SQLite `GLOB` i PostgreSQL alternative

`GLOB` je SQLite operator i PostgreSQL ga ne podržava. SQLite obrazac `*[Pp]an*` ne treba kopirati u PostgreSQL kao `product_name GLOB ...`; taj upit bi koristio operator koji PostgreSQL ne poznaje. Izaberi PostgreSQL obrazac prema tome šta SQLite upit treba da znači:

| Značenje u SQLite `GLOB`               | Najbliži obrazac u PostgreSQL-u                         | Napomena                                                                       |
| -------------------------------------- | ------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `*` — nula ili više znakova            | `%` u `LIKE`, `ILIKE` ili `SIMILAR TO`                  | `SIMILAR TO` zahteva ceo tekst, zato se za podniz stavljaju `%` sa obe strane. |
| `?` — tačno jedan znak                 | `_` u `LIKE`, `ILIKE` ili `SIMILAR TO`                  | Uslov odgovara jednom znaku, ne proizvoljnom nizu.                             |
| `[Pp]` — jedan znak iz skupa           | Klasa `[Pp]` u `SIMILAR TO` ili POSIX regularnom izrazu | Klase znakova nisu `LIKE` džokeri.                                             |
| Podrazumevano razlikuje veličinu slova | `LIKE` ili `SIMILAR TO` uz proveru kolacije             | Za jednostavnu pretragu koja ignoriše veličinu slova koristi `ILIKE`.          |

SQLite obrazac `*[Pp]an*` možemo za ovaj slučaj izraziti pomoću `SIMILAR TO`:

```sql
SELECT product_id, product_name
FROM public.products
WHERE product_name SIMILAR TO '%[Pp]an%'
ORDER BY product_id;
```

Rezultat ima **5** proizvoda. `SIMILAR TO` koristi SQL regularni obrazac i, poput `LIKE`, poredi ceo tekst; `%` na početku i kraju dopušta dodatne znakove oko traženog niza. Klasa `[Pp]` dopušta veliko ili malo slovo `P`. Druga alternativa za ovu konkretnu pretragu je `ILIKE '%pan%'`, ali `ILIKE` nije u svakom složenom obrascu zamena za klase znakova ili regularni izraz.

Za složenije pretrage PostgreSQL podržava i POSIX regularne izraze. Operator `~*` traži poklapanje koje ne razlikuje velika i mala slova, a za razliku od `SIMILAR TO` ne moraš da obuhvatiš ceo tekst pomoću `%`:

```sql
SELECT product_id, product_name
FROM public.products
WHERE product_name ~* 'pan'
ORDER BY product_id;
```

Za početne lekcije koristi `LIKE` ili `ILIKE`; `SIMILAR TO` i regularne izraze uvodi kada su potrebne klase znakova, alternative ili napredniji obrasci. Nemoj pretpostaviti da je svaki SQLite `GLOB` izraz moguće mehanički zameniti jednim `LIKE` obrascem.

### Brz pregled prenosivosti

| Osobina                                                | SQLite                                 | PostgreSQL                                                                                        |
| ------------------------------------------------------ | -------------------------------------- | ------------------------------------------------------------------------------------------------- |
| Lista dozvoljenih vrednosti                            | `IN (...)`                             | `IN (...)`                                                                                        |
| Opseg sa uključenim granicama                          | `BETWEEN`                              | `BETWEEN`; datumske vrednosti su tipa `date`, ne teksta                                           |
| Više znakova u `LIKE`                                  | `%`                                    | `%`                                                                                               |
| Jedan znak u `LIKE`                                    | `_`                                    | `_`                                                                                               |
| Podrazumevano ponašanje `LIKE` za ASCII veličinu slova | Ugrađeni `LIKE` je uglavnom neosetljiv | U ovoj Brightwater bazi `LIKE` razlikuje veličinu slova; `ILIKE` je PostgreSQL proširenje         |
| `GLOB` operator                                        | Podržan sa `*`, `?` i klasama znakova  | Nije podržan; koristi `LIKE`, `ILIKE`, `SIMILAR TO` ili POSIX regularne izraze                    |
| Prazna `IN` lista                                      | SQLite prihvata `IN ()`                | PostgreSQL odbija `IN ()`; definiši značenje praznog skupa ili prepusti generisanje SQLAlchemy-ju |

Obrasci koji počinju sa `%`, kao `'%pan%'`, obično ne mogu da koriste običan B-tree indeks kao jednostavnu pretragu prefiksa. Za veću tabelu proveri stvarni plan upita i tek zatim razmatraj odgovarajuću strategiju indeksiranja; trenutna nastavna tabela `products` ima samo 60 redova.

## 6. Vežbe

Primeri u [SQL skripti lekcije 03](../sql/08_querying_data_UPDATED/03_postgresql_in_between_like_and_glob.sql) i [SQLAlchemy skripti](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/03_in_between_like_and_glob.py) rade samo `SELECT` upite nad Brightwater kopijom.

1. Prebroj kupce iz TX, CO i GA. Zatim proveri da li rezultat ostaje isti kada `IN` zameniš sa tri uslova `OR`.
2. Uporedi `state NOT IN ('TX', 'CO', 'GA')` sa istim uslovom dopunjenim sa `OR state IS NULL`. Zašto je broj u trenutnoj kopiji isti, a upit ipak izražava šire pravilo?
3. Pronađi sve porudžbine iz januara koristeći `BETWEEN`, pa proveri iste granice pomoću `>=` i `<=`.
4. Uporedi `LIKE '%pan%'` sa `ILIKE '%pan%'`. Koje razlike u velikim i malim slovima objašnjavaju rezultate 3 i 5?
5. Prevedi SQLite obrazac `*[Pp]an*` na `SIMILAR TO`. Zatim uporedi `SIMILAR TO` sa PostgreSQL operatorom `~*`.
6. Objasni zašto vezani parametar koji sadrži `%` i dalje može biti obrazac, a ne doslovni tekst.
7. Zašto PostgreSQL odbija `IN ()`, i kako možeš izraziti značenje „ne izaberi nijedan red“ bez prazne liste?

## 7. Veza sa SQLAlchemy 2.0

Izvršivi primer [03_in_between_like_and_glob.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/03_in_between_like_and_glob.py) koristi postojeće PostgreSQL Brightwater modele i read-only sesiju. SQLAlchemy izrazi se šalju serveru kao upit; ne računaju poređenja između ORM objekata u Python-u:

```python
from datetime import date
from sqlalchemy import select

state_filter = Customer.state.in_(("TX", "CO", "GA"))
january_filter = Order.order_date.between(
    date(2026, 1, 1),
    date(2026, 1, 31),
)
sku_prefix = Product.sku.like("BW-07%")
case_insensitive_name = Product.product_name.ilike("%pan%")
glob_character_class = Product.product_name.bool_op("SIMILAR TO")(
    "%[Pp]an%"
)

statement = select(Product.product_id, Product.product_name).where(
    glob_character_class
)
```

`.in_(...)` i `.not_in(...)` grade članstvo i isključivanje; `.between(...)` uključuje obe granice; `.like(...)` i `.ilike(...)` grade tekstualne obrasce. Za `date` kolone prosledi Python `date` vrednosti, kao u primeru, umesto da se oslanjaš na implicitno poređenje tekstualnih datuma.

`bool_op("SIMILAR TO")` izražava PostgreSQL operator koji nema namensku prenosivu SQLAlchemy metodu. U PostgreSQL kodu nemoj koristiti `.op("GLOB")`: to bi tražilo operator `GLOB` od servera, a PostgreSQL ga ne podržava. Ako je kolekcija za `.in_([])` prazna, SQLAlchemy generiše prazan skup prilagođen dijalektu i uslov bira nula redova; odluka da li prazan filter treba da znači „nula redova“ ili „zanemari filter“ i dalje pripada aplikaciji.

Vrednosti u SQLAlchemy uslovima se vezuju kao parametri, ali `%` i `_` u obrascu i dalje imaju značenje džokera. Kada korisnički tekst treba tretirati kao doslovni podniz, operator `.contains(text, autoescape=True)` može da escapuje džokere; za složenije zahteve izaberi i eksplicitno navedi obrazac i escape znak. Primer u skripti proverava `LIKE`, `ILIKE`, `SIMILAR TO`, praznu `IN` listu i doslovne džokere.
