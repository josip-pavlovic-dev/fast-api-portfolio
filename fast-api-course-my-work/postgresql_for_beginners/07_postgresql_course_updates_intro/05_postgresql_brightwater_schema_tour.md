# 05. Pregled Brightwater šeme u PostgreSQL-u

## Cilj lekcije

U ovoj lekciji upoznajemo strukturu Brightwater PostgreSQL baze pomoću `psql`-a i SQL upita nad metapodacima. **Šema** opisuje objekte baze, njihove kolone, tipove i ograničenja; **podaci** su konkretni redovi koji su trenutno sačuvani u tabelama. Pregled šeme pomaže da ne nagađamo nazive i veze pre nego što napišemo poslovni upit.

SQLite izvorna lekcija [Pregled DB Browser-a](../../sqlite_for_beginners/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md) pokazuje grafički alat, ali u PostgreSQL stazi iste zadatke radimo preko `psql` meta-komandi i običnog SQL-a. Pre rada proveri da si povezan na `brightwater_postgresql_practice` na portu `5433`, kako je opisano u [prethodnoj lekciji](./04_connecting_to_brightwater_postgresql_database.md).

## 1. DB Browser u SQLite-u i alati za PostgreSQL

| Zadatak u grafičkom alatu | PostgreSQL način rada                      | Šta dobijaš                                                                |
| ------------------------- | ------------------------------------------ | -------------------------------------------------------------------------- |
| Pregled liste tabela      | `\dt public.*` u `psql`-u                  | Tabele u izabranoj bazi i šemi `public`.                                   |
| Pregled jedne tabele      | `\d public.orders` ili `\d+ public.orders` | Kolone, tipove, ključeve, indekse i dodatne detalje koje `psql` prikazuje. |
| Pregled kolona kroz SQL   | `information_schema.columns`               | Strukturisane metapodatke koje možeš filtrirati i sortirati SQL-om.        |
| Pregled redova            | `SELECT` upit u `psql`-u ili SQLTools-u    | Stvarne vrednosti iz izabranih kolona.                                     |
| Izmena ćelije             | Nije deo ove lekcije                       | Ovde koristimo samo pregled i `SELECT`; ne menjamo bazu.                   |
| Grafikoni rezultata       | Poseban alat ili aplikacija                | `psql` prikazuje tekstualne rezultate, ne grafikon iz DB Browser-a.        |

`psql` meta-komande počinju obrnutom kosom crtom i obrađuje ih klijent; `\dt` i `\d` nisu SQL naredbe i ne pokreću se u običnom SQL editoru. SQL upiti nad `information_schema` i tabelama šalju se PostgreSQL serveru i mogu se izvršiti u `psql`-u ili SQL editoru koji je povezan na odgovarajuću bazu.

Ovo su funkcionalne paralele, ne identične komande. SQLite `.tables`, `.schema` i `PRAGMA table_info(...)` nemaju doslovne PostgreSQL zamene. U PostgreSQL-u za brzi pregled koristimo `psql` komande, a za pregled koji treba dalje filtrirati koristimo `information_schema` ili, kada je potreban PostgreSQL-specifičan detalj, kataloge u `pg_catalog`.

## 2. Brightwater tabele i značenje redova

Pripremljena PostgreSQL šema u `public` sadrži osam glavnih tabela:

| Tabela        | Šta predstavlja jedan red                                                     |
| ------------- | ----------------------------------------------------------------------------- |
| `categories`  | Jednu kategoriju proizvoda; `parent_id` može da pokazuje na drugu kategoriju. |
| `customers`   | Jednog registrovanog kupca.                                                   |
| `employees`   | Jednog zaposlenog; prodavnica i rukovodilac su opcione veze.                  |
| `order_items` | Jednu liniju porudžbine, uključujući proizvod, količinu, cenu i popust.       |
| `orders`      | Jednu porudžbinu ili prodajni događaj.                                        |
| `products`    | Jedan proizvod iz kataloga.                                                   |
| `stores`      | Jednu prodavnicu.                                                             |
| `suppliers`   | Jednog dobavljača.                                                            |

Osnovni tok prodaje prolazi kroz `orders` i `order_items`; stavka takođe pokazuje na proizvod. Roditeljska tabela čuva identitet jednog objekta, a strani ključ u tabeli deteta povezuje ga sa tim roditeljem:

```mermaid
flowchart LR
    customers["customers"] -->|"customer_id"| orders["orders"]
    stores["stores"] -->|"store_id"| orders
    orders -->|"order_id"| items["order_items"]
    products["products"] -->|"product_id"| items
    categories["categories"] -->|"category_id"| products
    suppliers["suppliers"] -->|"supplier_id, opciono"| products
```

`orders.order_id` je primarni ključ porudžbine. `order_items` ima **složeni primarni ključ** `(order_id, line_no)`: `order_id` može da se ponovi jer jedna porudžbina sadrži više stavki, dok kombinacija ta dva polja razlikuje svaku liniju. `products.category_id` je obavezni strani ključ, a `products.supplier_id` je opcioni strani ključ. Tabela `categories` se povezuje sama sa sobom kroz opcioni `parent_id`.

Ove veze su definisane u PostgreSQL šemi, ne zaključuju se samo na osnovu sličnih naziva kolona. Detalji odnosa i značenje jednog reda opisani su u [vodiču za Brightwater šemu](../brightwater/brightwater_schema_relationships_and_table_creation_order.md); ovaj pregled služi kao orijentacija pre narednih upita.

## 3. Pregled šeme pomoću `psql`-a

U [CLI vežbi 08](../playground/cli/08_brightwater_schema_tour.txt) koristićemo `\dt public.*` da prikažemo Brightwater tabele, zatim `\d public.orders`, `\d public.order_items` i `\d public.products` da vidimo njihove kolone i ograničenja. `\d+` daje prošireni prikaz izabranog objekta. Sve ove komande rade nad trenutno aktivnom bazom; `\dt` ne pretražuje druge baze u klasteru.

Kvalifikovano ime kao `public.orders` navodi i šemu i tabelu. Time izbegavamo oslanjanje na `search_path` kada želimo da budemo precizni. Za čitanje rezultata obrati pažnju na:

- kolone koje su `NOT NULL` i kolone koje dopuštaju `NULL`;
- deklarisani PostgreSQL tip, na primer `date`, `numeric`, `boolean` ili `jsonb`;
- primarni i strani ključ, uključujući složeni ključ stavki;
- jedinstvena ograničenja i `CHECK` pravila;
- podrazumevanu vrednost, kao što je `FALSE` za `products.discontinued`.

`psql`-ov `\d` je brz pregled, ne zamena za migracioni fajl ili kompletnu dokumentaciju šeme. Za istoriju izmena, kreiranje i izmene objekata koristi se odgovarajući DDL materijal; u ovoj lekciji postojeću šemu samo čitamo.

## 4. Pregled metapodataka pomoću SQL-a

PostgreSQL `information_schema` je skup sistemskih pogleda koji izlažu strukturisane informacije o bazama i objektima. U [SQL vežbi 05](../sql/07_postgresql_course_updates_intro/05_brightwater_schema_tour.sql) videćeš tri korisna tipa pregleda:

1. Lista tabela i njihovih tipova potvrđuje koji objekti postoje u `public`.
2. `information_schema.columns` prikazuje redosled, ime, tip, nullable status i podrazumevanu vrednost kolona tabele `orders`.
3. `information_schema.table_constraints` zajedno sa `key_column_usage` i `constraint_column_usage` prikazuje primarne i strane ključeve, kao i tabele i kolone na koje strane ključeve upućuju.

`information_schema` koristi SQL i može se filtrirati kao drugi izvor podataka. Za osnovno učenje prednost ima nad ručnim nagađanjem naziva sistemskih tabela. PostgreSQL-specifični pogledi u `pg_catalog` daju dodatne detalje, ali ne moramo da učimo njihove interne kolone da bismo pregledali Brightwater šemu.

SQLite `PRAGMA table_info(...)` nije prenosiva SQL sintaksa. U PostgreSQL-u kolone proveri sa `\d public.orders` ili pregledom `information_schema.columns`; za strane ključeve pregledaj `\d public.order_items` ili odgovarajuće constraint metapodatke. PostgreSQL proverava deklarisana ograničenja na serveru, dok je SQLite ponašanje stranih ključeva dodatno zavisno od podešavanja konekcije.

## 5. Pregled stvarnih redova

Pregled šeme odgovara na pitanje „kakva je struktura?“, a `SELECT` odgovara na pitanje „koji podaci trenutno postoje?“. SQL vežba završava read-only pregledom prvih pet proizvoda, sortiranih po `product_id`, sa `sku`, nazivom, cenom i `discontinued` statusom. `ORDER BY` čini uzorak ponovljivim, a `LIMIT 5` ograničava rezultat; ne menja niti skriva redove u bazi.

U PostgreSQL kopiji `unit_price` je `numeric(10,2)`, `discontinued` je `boolean`, a `attributes` je `jsonb`. To nisu samo promenjena imena SQLite kolona: PostgreSQL šema koristi odgovarajuće tipove, a prikaz `TRUE`/`FALSE`, decimalnih vrednosti i JSON-a zavisi od klijenta. Za potpuni opis tipova pogledaj [README PostgreSQL Brightwater baze](../brightwater/README.md).

Prazan rezultat upita nije isto što i greška: upit može biti sintaksno ispravan, ali da ne pronađe redove. Ne pretpostavljaj ni da grafički filter, `psql` tekstualni prikaz i `WHERE` uslov imaju ista podešavanja ili istu semantiku; ako je rezultat važan, napiši i proveri eksplicitan SQL uslov.

## 6. Granice ove vežbe i bezbedan rad

Skripte ove lekcije su samo za čitanje. Nemoj koristiti GUI dugme za upis, pokretati `INSERT`/`UPDATE`/`DELETE`, menjati `PRAGMA` ekvivalent ili izvršavati `schema.sql` i importer. PostgreSQL `psql` nema SQLite-ov `-readonly` argument; zato potvrdi bazu iz prethodne lekcije i pokreći samo navedene upite. Za izmene će kasnija lekcija imenovati zasebnu probnu bazu.

Izvorna SQLite lekcija pominje grafikon i uređivanje ćelija jer ih nudi DB Browser. Te funkcije nisu deo PostgreSQL `psql` meta-komandi: `psql` prikazuje tekstualni rezultat, a promenu podataka treba raditi kao svesno izabran SQL upit u bezbednom okruženju. Ova lekcija se zaustavlja na pregledu objekata i malom uzorku redova; filtriranje, straničenje, spajanja i agregacije obrađivaćemo u odgovarajućim PostgreSQL oblastima.

## 7. Veza sa SQLAlchemy 2.0

SQLite primer [05_tour_of_DB_browser_for_SQlite.py](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.py) koristi SQLite `SessionLocal` i ORM modele da izvrši čitanja nad `customers` i `orders`. Ti modeli su deo SQLite paketa i nisu automatski PostgreSQL modeli. PostgreSQL pregled u ovoj lekciji ostaje u `psql`-u i SQL-u nad `information_schema`; time razlikujemo direktnu inspekciju šeme od ORM mapiranja.

SQLAlchemy 2.0 može pregledati strukturu preko svog Inspector API-ja, ali on zahteva engine povezan sa ispravnim PostgreSQL driverom i Brightwater bazom. Upareni [SQLAlchemy primer za pregled šeme](../sqlalchemy_postgresql_brightwater/playground/07_course_updates_intro/05_postgresql_brightwater_schema_tour.py) koristi Inspector za tabele i kolone, zatim ORM sesiju za read-only pregled proizvoda, kupaca i porudžbina.
