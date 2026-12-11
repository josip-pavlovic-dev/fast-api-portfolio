# 02 — Filtriranje pomoću `WHERE`, `AND`, `OR` i zagrada

## Cilj lekcije

Tim za podršku želi da pronađe vraćene porudžbine, izdvoji one koje su kupljene online i proveri vraćene ili otkazane porudžbine prodavnice u Austinu. Osnovni `WHERE` već smo upoznali u [oblasti 02](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md); ovde ga primenjujemo na Brightwater podatke i usredsređujemo se na kombinovanje uslova, prioritet operatora i ponašanje `NULL`.

Ova lekcija je PostgreSQL par SQLite [lekcije o `WHERE`, `AND`, `OR` i zagradama](../../sqlite_for_beginners/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.md). Osnovna logika je ista, ali sve kolone, podaci i očekivani rezultati provereni su u PostgreSQL bazi `brightwater_postgresql_practice`.

Prethodna lekcija: [`SELECT`, kolone, izrazi i aliasi](./01_postgresql_select_columns_expressions_and_aliases.md).

Sledeća lekcija: [`IN`, `BETWEEN`, `LIKE` i SQLite `GLOB` u PostgreSQL-u](./03_postgresql_in_between_like_and_glob.md).

## 1. Bezbedno okruženje i `WHERE`

Primeri ciljaju `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Pre pokretanja potvrdi odredište pomoću `\conninfo` ili upita `SELECT current_database(), current_setting('port');`. SQL fajl sadrži samo `SELECT` upite; nijedan primer ne menja redove ili šemu.

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

`WHERE` uslov bira ulazne redove koje `SELECT` vrati. Na primer:

```sql
SELECT order_id, channel, order_date, status
FROM public.orders
WHERE status = 'Returned'
ORDER BY order_id
LIMIT 10;
```

`'Returned'` je tekstualna vrednost, zato se piše u jednostrukim navodnicima; `status` je ime kolone. U trenutnoj Brightwater kopiji ima **96** porudžbina sa tim statusom:

```sql
SELECT COUNT(*) AS returned_orders
FROM public.orders
WHERE status = 'Returned';
```

Uslov ne briše niti menja redove. `WHERE` samo izostavlja iz rezultata redove za koje uslov nije istinit. `COUNT(*)` broji redove nakon filtriranja i može se koristiti kao provera ukupnog broja bez ispisivanja svakog reda.

## 2. `AND`: svi povezani uslovi moraju važiti

Vraćene online porudžbine moraju ispuniti oba uslova:

```sql
SELECT order_id, channel, order_date, status
FROM public.orders
WHERE status = 'Returned'
  AND channel = 'Online'
ORDER BY order_id;
```

Porudžbina koja je vraćena, ali ima drugi kanal, ne prolazi; online porudžbina sa statusom koji nije `Returned` takođe ne prolazi. U početnoj Brightwater kopiji ova kombinacija vraća **42** reda:

```sql
SELECT COUNT(*) AS returned_online_orders
FROM public.orders
WHERE status = 'Returned'
  AND channel = 'Online';
```

Možeš navesti više uslova kao zasebne argumente metode `.where(...)` u SQLAlchemy-ju; oni se kombinuju sa SQL operatorom `AND`. U čistom SQL-u koristiš `AND` između uslova.

## 3. `OR`: dovoljno je da važi jedan uslov

Da bismo pronašli porudžbine koje su vraćene ili otkazane, povezujemo statusne uslove pomoću `OR`:

```sql
SELECT order_id, channel, store_id, status
FROM public.orders
WHERE status = 'Returned'
   OR status = 'Cancelled'
ORDER BY order_id
LIMIT 20;
```

`OR` vraća red ako je makar jedan uslov istinit. Red koji bi ispunio oba uslova i dalje se prikazuje jednom; `OR` ne duplira redove.

## 4. Prioritet operatora i zagrade

Zahtev glasi: „Prikaži vraćene ili otkazane porudžbine prodavnice 1.“ U Brightwater podacima prodavnica 1 je `Brightwater Austin`, što možeš proveriti preko `public.stores`.

Ovaj upit je sintaksno ispravan, ali ne odgovara zahtevu:

```sql
SELECT order_id, store_id, status
FROM public.orders
WHERE status = 'Returned'
   OR status = 'Cancelled' AND store_id = 1
ORDER BY order_id;
```

`AND` ima veći prioritet od `OR`, pa se uslov grupiše ovako:

```text
status = 'Returned'
OR (status = 'Cancelled' AND store_id = 1)
```

Zato prolaze sve vraćene porudžbine bez obzira na prodavnicu, uz otkazane porudžbine prodavnice 1. U PostgreSQL Brightwater kopiji upit vraća **117** redova.

Stablo izraza prikazuje kako PostgreSQL grupiše neograničen uslov, a kako ga treba grupisati za poslovni zahtev:

```mermaid
flowchart LR
    subgraph Wrong["Bez zagrada: A OR (B AND C)"]
        A["status = 'Returned'"] --> OR1{OR}
        B["status = 'Cancelled'"] --> AND1{AND}
        C["store_id = 1"] --> AND1
        AND1 --> OR1
    end
    subgraph Correct["Sa zagradama: (A OR B) AND C"]
        A2["status = 'Returned'"] --> OR2{OR}
        B2["status = 'Cancelled'"] --> OR2
        OR2 --> AND2{AND}
        C2["store_id = 1"] --> AND2
    end
```

Da bi se uslov za prodavnicu primenio na oba statusa, grupiši `OR` uslov zagradama:

```sql
SELECT order_id, store_id, status
FROM public.orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1
ORDER BY order_id;
```

Sada upit vraća **32** porudžbine; svaka ima `store_id = 1`, a status joj je `Returned` ili `Cancelled`. Proveru broja možeš izdvojiti:

```sql
SELECT COUNT(*) AS austin_returned_or_cancelled
FROM public.orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1;
```

Kada mešaš `AND` i `OR`, napiši zagrade prema poslovnom značenju čak i kada bi prioritet operatora dao željeni rezultat. Tako je logika vidljiva drugom čitaocu i otpornija na kasnije izmene.

## 5. `NULL`, `UNKNOWN` i `WHERE`

U Brightwater šemi je `orders.store_id` nullable. Prema značenju ove baze, `NULL` u toj koloni označava online porudžbinu; to je pravilo konkretnog skupa podataka, ne opšte značenje SQL vrednosti `NULL`.

U početnoj kopiji sledeći upit nalazi **1475** porudžbina koje imaju prodavnicu različitu od 1:

```sql
SELECT COUNT(*) AS another_store
FROM public.orders
WHERE store_id <> 1;
```

Rezultat ne uključuje redove kod kojih je `store_id` `NULL`. Poređenje `NULL <> 1` ne daje `TRUE` niti `FALSE`; njegov rezultat je `UNKNOWN` — nepoznato. `WHERE` zadržava samo redove za koje je uslov `TRUE`, pa i `FALSE` i `UNKNOWN` redovi izostaju iz rezultata.

Da bi uključio i porudžbine bez prodavnice, uslov mora izričito da obradi `NULL`:

```sql
SELECT COUNT(*) AS another_store_or_no_store
FROM public.orders
WHERE store_id <> 1
   OR store_id IS NULL;
```

Ovaj upit vraća **3005** redova: 1475 sa drugom prodavnicom i 1530 sa `store_id IS NULL`. Za proveru nedostajuće vrednosti koristi `IS NULL` ili `IS NOT NULL`, nikada `= NULL` ili `<> NULL`.

### Tri-vrednosna logika

SQL logički uslovi mogu imati tri vrednosti: `TRUE`, `FALSE` i `UNKNOWN`. Osnovni slučajevi koji su najvažniji pri filtriranju su:

| Uslov               | Rezultat  |
| ------------------- | --------- |
| `TRUE AND UNKNOWN`  | `UNKNOWN` |
| `FALSE AND UNKNOWN` | `FALSE`   |
| `TRUE OR UNKNOWN`   | `TRUE`    |
| `FALSE OR UNKNOWN`  | `UNKNOWN` |
| `NOT UNKNOWN`       | `UNKNOWN` |

`UNKNOWN` obično nastaje kada porediš `NULL` sa običnom vrednošću. Zato ni `NOT (store_id = 1)` ne uključuje redove bez prodavnice: negacija `UNKNOWN` ostaje `UNKNOWN`, a `WHERE` taj red odbacuje. `store_id <> 1` i `NOT (store_id = 1)` oba izostavljaju `NULL`; za drugačiju nameru dodaj `OR store_id IS NULL`.

## 6. Kombinuj grupisanje sa poslovnim uslovom

Zadatak: prikaži otkazane ili vraćene porudžbine koje su napravljene telefonom. Statusi se grupišu sa `OR`, a uslov za kanal mora važiti za oba:

```sql
SELECT order_id, channel, status
FROM public.orders
WHERE channel = 'Phone'
  AND (status = 'Cancelled' OR status = 'Returned')
ORDER BY order_id;
```

U početnoj kopiji rezultat sadrži **18** porudžbina: 15 otkazanih i 3 vraćene. Ako izostaviš zagrade, `AND` će se grupisati samo uz jedan od statusa i mogu proći i vraćene porudžbine drugih kanala. Za isto poređenje nad jednom kolonom sledeća lekcija obrađuje [`IN`](./03_postgresql_in_between_like_and_glob.md); ovde su zagrade ostavljene da bi grupisanje `AND`/`OR` bilo vidljivo.

## 7. Sažetak i vežbe

- `AND` zahteva da svi njegovi uslovi budu `TRUE`; `OR` zahteva da barem jedan bude `TRUE`.
- `AND` se grupiše pre `OR`, ali eksplicitne zagrade najbolje pokazuju nameru.
- `WHERE` zadržava samo `TRUE`; redovi sa `FALSE` i `UNKNOWN` ne prolaze.
- `NULL` proveravaj pomoću `IS NULL` i `IS NOT NULL`; obična poređenja sa `NULL` daju `UNKNOWN`.
- Poslovno značenje `NULL` proveri prema šemi i dokumentaciji Brightwater baze.

Vežbaj samo nad read-only Brightwater konekcijom:

1. Prebroj vraćene porudžbine, a zatim vraćene online porudžbine. Objasni zašto drugi broj ne može biti veći od prvog.
2. Napiši pogrešno grupisan i pravilno grupisan uslov za vraćene ili otkazane porudžbine prodavnice 1. Uporedi rezultate 117 i 32.
3. Uporedi `store_id <> 1` sa `store_id <> 1 OR store_id IS NULL`. Objasni razliku od 1530 redova.
4. Prikaži telefonske otkazane ili vraćene porudžbine i proveri da svaka ispunjava oba dela zahteva.
5. Zašto `NOT (store_id = 1)` ne uključuje redove čiji je `store_id` `NULL`?

## 8. Veza sa SQLAlchemy 2.0

Izvršivi primer [02_filtering_with_where_and_or_and_brackets.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/02_filtering_with_where_and_or_and_brackets.py) izražava iste uslove preko PostgreSQL Brightwater ORM modela i read-only sesije. Više uslova prosleđenih u `.where(condition_a, condition_b)` kombinuju se sa `AND`; `or_(...)` eksplicitno grupiše alternative:

```python
conditions = (
    or_(Order.status == "Returned", Order.status == "Cancelled"),
    Order.store_id == 1,
)
statement = select(Order.order_id, Order.store_id, Order.status).where(*conditions)
```

`or_()` gradi SQL logički izraz, a zvezdica u `.where(*conditions)` raspakuje Python tuple uslova — ona nije SQL `SELECT *`. Možeš koristiti i SQLAlchemy-jeve preopterećene `|` i `&`, ali svako poređenje stavi u zagrade zbog Python prioriteta operatora. Nemoj koristiti Python `and`, `or` ili `not` za sastavljanje SQLAlchemy izraza.

Za `NULL` koristi ORM metode `.is_(None)` i `.is_not(None)`, koje generišu SQL `IS NULL` i `IS NOT NULL`. Nemoj pisati Python `is None` kao uslov SQL upita. SQLAlchemy ne menja tro-vrednosnu logiku PostgreSQL-a; uslov i dalje obrađuje server, a sesija samo vraća odgovarajuće redove.
