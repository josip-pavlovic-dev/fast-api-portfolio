# 01 — Tabele, ključevi i relacije u PostgreSQL-u

## Cilj lekcije

Menadžer pita: „Ko je postavio porudžbinu 10500 i gde taj kupac živi?“ Tabela `orders` čuva identifikator kupca, ali ne i njegovo ime i grad. Da bismo pronašli povezane podatke, pratimo ključ iz jednog reda do reda u drugoj tabeli. Ova lekcija objašnjava zašto su podaci raspoređeni u više tabela, kako primarni i strani ključevi opisuju tu strukturu i kako se iz tih pravila zaključuje kardinalnost relacija.

Prethodna oblast završila se [Projektom 1 — oktobarski izveštaj prodavnice](../08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.md). Ova lekcija prati [SQLite lekciju 01](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.md), ali PostgreSQL primeri koriste tipizovanu Brightwater šemu i PostgreSQL katalog. Sledeća tema je [INNER JOIN](./02_postgresql_inner_join.md), gde ćemo pročitati podatke iz više povezanih tabela jednim upitom.

Na kraju lekcije moći ćeš da prepoznaš primarni ključ i strani ključ, razlikuješ identitet reda od automatskog generisanja njegove vrednosti, protumačiš relaciju jedan-prema-više i više-prema-više, objasniš ulogu spojne tabele i ručno ispratiš vezu podupitom pre uvođenja `JOIN`-ova.

## Priprema i bezbedan pregled šeme

Primeri koriste postojeću PostgreSQL bazu `brightwater_postgresql_practice` na portu `5433`. SQL skripta je read-only: sadrži samo `SELECT` upite nad podacima i sistemskim katalozima, ne kreira objekte i ne menja redove. Ne pokreći `schema.sql`, importer ili `Base.metadata.create_all()` nad ovom bazom.

Iz korena repozitorijuma možeš pokrenuti celu skriptu pomoću `psql`-a:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/01_postgresql_tables_keys_and_relationships.sql
```

Ili otvori pojedinačne blokove i koristi **Run Selected Query**. U `psql`-u su `\d+ public.orders` i `\d+ public.order_items` korisne meta-komande za brz pregled šeme; one nisu SQL i zato nisu deo izvršive SQL skripte.

## Zašto se podaci čuvaju u više tabela?

U modelu koji bi za svaki red porudžbine ponavljao ime, email i grad kupca, iste činjenice bi se kopirale mnogo puta. Ako kupac ima deset porudžbina, promena email-a morala bi da se primeni u deset redova. Ako se jedan red propusti, podaci postaju nedosledni. To je **anomalija ažuriranja**. Slične probleme predstavljaju **anomalija umetanja** — teškoća da se sačuva kupac pre nego što ima porudžbinu — i **anomalija brisanja** — slučajan gubitak poslednje kopije podataka o kupcu kada se obriše njegova poslednja porudžbina.

Umesto ponavljanja, činjenice o kupcu nalaze se u `customers`, činjenice o porudžbini u `orders`, a `orders.customer_id` pokazuje na odgovarajući red kupca. Ovakvo razdvajanje je deo **normalizacije**: organizovanja podataka tako da se činjenice o različitim entitetima čuvaju na odgovarajućim mestima i da se smanji nepotrebno ponavljanje. Normalizacija nije zabrana svakog ponavljanja. Na primer, `order_items.unit_price` čuva cenu primenjenu na konkretnu stavku porudžbine; to je istorijska činjenica o kupovini i može se razlikovati od cene proizvoda u današnjem katalogu.

U nastavku „red roditelja“ znači red na koji se drugi red poziva, a „red deteta“ znači red koji sadrži referencu. Reči roditelj i dete opisuju zavisnost ključeva, ne nužno poslovnu ili vremensku hijerarhiju.

## Primarni ključ: identitet reda

**Primarni ključ** (primary key, PK) je kolona ili kombinacija kolona koja jednoznačno identifikuje svaki red tabele. Primarni ključ ne može imati duplikate ni `NULL` vrednost. Tabela ima najviše jedan primarni ključ, ali taj ključ može obuhvatiti više kolona. Druge kolone ili kombinacije kolona takođe mogu biti zaštićene `UNIQUE` ograničenjem i predstavljati alternativne jedinstvene ključeve.

U Brightwater šemi, `customers.customer_id` identifikuje kupca, `orders.order_id` porudžbinu, a `products.product_id` proizvod. Ime osobe nije pouzdan identifikator: dve osobe mogu imati isto ime, a istoj osobi ime može da se promeni. `customer_id` je **surogatni ključ** — tehnički identifikator bez poslovnog značenja. Nasuprot tome, `products.sku` je poslovna oznaka proizvoda i u ovoj šemi je zaštićena sa `UNIQUE`, iako nije primarni ključ.

### Kompozitni primarni ključ

Ključ može biti **kompozitan**, odnosno sastavljen od više kolona. U tabeli `order_items` primarni ključ je `(order_id, line_no)`. Broj reda `line_no` jedinstven je samo unutar jedne porudžbine: više porudžbina može imati stavku broj `1`, ali ista porudžbina ne može imati dve stavke sa istim brojem reda. Kombinacija porudžbine i broja reda identifikuje jednu konkretnu stavku.

Zato ne treba zaključiti da svaka tabela mora imati jednu kolonu `*_id`. U `order_items`, `order_id` ima dve uloge: deo je kompozitnog primarnog ključa i strani je ključ ka `orders.order_id`. `product_id` je strani ključ ka proizvodu, ali nije deo primarnog ključa; sam po sebi zato ne ograničava koliko puta se isti proizvod može pojaviti u jednoj porudžbini.

### Identitet nije isto što i primarni ključ

PostgreSQL kolona definisana kao `GENERATED BY DEFAULT AS IDENTITY` može automatski dobiti novu vrednost kada se red unosi. To je pravilo za **generisanje vrednosti**, a ne samo po sebi pravilo jedinstvenosti. Jedinstvenost i zabranu `NULL` vrednosti garantuje `PRIMARY KEY` ili odgovarajuće `UNIQUE` i `NOT NULL` ograničenje. U Brightwater šemi `orders.order_id` koristi identity i ujedno je primarni ključ. Reč `BY DEFAULT` znači da se eksplicitna vrednost ipak može uneti; primarno-key ograničenje i dalje proverava da nema konflikta.

To se razlikuje od posebnog pravila SQLite-a gde obična kolona deklarisana tačno kao `INTEGER PRIMARY KEY` služi i kao alias za `rowid`. U PostgreSQL-u proveri odvojeno identity status kolone i njena ograničenja; nemoj pretpostaviti da je svaka automatski generisana kolona samim tim i ključ.

## Strani ključ: referenca između redova

**Strani ključ** (foreign key, FK) je kolona ili grupa kolona u jednoj tabeli čija vrednost upućuje na primarni ili drugi jedinstveni ključ u drugoj tabeli. U tabeli sa stranim ključem kolona čuva identifikator roditeljskog reda; u roditeljskoj tabeli ne mora postojati lista svih redova dece.

| Tabela sa FK | Kolona FK | Referencirana tabela | Ciljna kolona |
| ------------ | -------- | -------------------- | ------------- |
| `orders` | `customer_id` | `customers` | `customer_id` |
| `orders` | `store_id` | `stores` | `store_id` |
| `order_items` | `order_id` | `orders` | `order_id` |
| `order_items` | `product_id` | `products` | `product_id` |

Slična imena kolona sama po sebi ne stvaraju relaciju. `orders.customer_id` bi i dalje bio običan broj da šema nije deklarisala `REFERENCES customers(customer_id)`. Strani ključ osigurava referencijalni integritet: ne-`NULL` vrednost koja krši provereni FK ne može se uneti ili ažurirati kao da roditeljski red postoji.

Strani ključ ne mora biti obavezan. U `orders`, `customer_id` i `store_id` mogu biti `NULL`; to znači da porudžbina može biti sačuvana bez poznatog ili dodeljenog kupca ili prodavnice. `NULL` ne predstavlja poseban roditeljski red čiji je identifikator nula ili `NULL`; on znači da konkretna veza nije navedena. Kolona koja je istovremeno `NOT NULL` i FK zahteva da svaki red deteta ima odgovarajući roditeljski red.

U PostgreSQL šemi Brightwater FK ograničenja koriste `ON DELETE NO ACTION` i `ON UPDATE NO ACTION`. To ne znači da će PostgreSQL automatski obrisati decu kada se obriše roditelj. Ako postoje povezani redovi, brisanje ili promena roditeljskog ključa može biti odbijena. Kaskadno ponašanje mora se posebno deklarisati i ne treba ga pretpostavljati.

### Kako se PostgreSQL razlikuje od SQLite-a pri proveri FK-a?

Oba sistema podržavaju primarne i strane ključeve, ali SQLite može zahtevati uključivanje `PRAGMA foreign_keys = ON` za svaku konekciju; sama pojava `REFERENCES` u SQLite DDL-u ne dokazuje da konekcija trenutno sprovodi ograničenje. PostgreSQL proverava normalno deklarisana FK ograničenja bez odgovarajućeg per-session prekidača. Ipak, migracija u PostgreSQL-u može izričito dodati ograničenje kao `NOT VALID`; novi i izmenjeni redovi i dalje se proveravaju, dok postojeći redovi još nisu potvrđeni. Kolona `convalidated` u `pg_catalog.pg_constraint` pokazuje da li su postojeći redovi validirani. U Brightwater kopiji pregledani FK-ovi su validirani.

PostgreSQL nema SQLite komandu `PRAGMA table_info` ili `PRAGMA foreign_key_list`. Za prenosiv pregled kolona može se koristiti `information_schema.columns`; za PostgreSQL detalje o definiciji ograničenja koristi se `pg_catalog.pg_constraint` i funkcija `pg_get_constraintdef()`. U `psql`-u je `\d+` praktičan pregled, ali to je klijentska meta-komanda, a ne SQL izraz.

## Jedan-prema-više: kardinalnost iz kolona i ograničenja

**Kardinalnost** opisuje koliko redova jedne tabele može biti povezano sa jednim redom druge. U `orders`, `customer_id` nije jedinstven, pa mnogo porudžbina može upućivati na istog kupca. Pošto je nullable, jedna porudžbina može biti povezana sa nula ili jednim kupcem; jedan kupac može imati nula ili više porudžbina. Isto pravilo važi za nullable `orders.store_id` i prodavnicu.

Brojevi na krajevima relacije zavise od **ograničenja**, a ne samo od toga kako su kolone imenovane. Jedan FK bez `UNIQUE` na detetu obično dopušta relaciju jedan-prema-više. Ako bi FK kolona na strani deteta dobila `UNIQUE`, svaki roditelj bi mogao biti povezan sa najviše jednim detetom i odnos bi imao osobine jedan-prema-jedan. `NOT NULL` određuje da li je veza obavezna za red deteta, a FK proverava da li navedeni roditelj postoji.

```mermaid
erDiagram
    CUSTOMERS o|--o{ ORDERS : "moze biti kupac"
    STORES o|--o{ ORDERS : "moze primiti"
    ORDERS ||--o{ ORDER_ITEMS : "sadrzi"
    PRODUCTS ||--o{ ORDER_ITEMS : "javlja se u"
```

U dijagramu, kraj `o|` označava nula ili jedan povezani roditeljski red, a `o{` nula ili više povezanih redova. Kod `ORDERS ||--o{ ORDER_ITEMS`, svaka stavka mora pripadati tačno jednoj porudžbini jer je `order_items.order_id` `NOT NULL` i FK; jedna porudžbina, međutim, može imati nula ili više stavki. Šema ne sadrži pravilo koje zahteva da svaka porudžbina već ima barem jednu stavku.

## Više-prema-više i spojna tabela

Jedna porudžbina može sadržati mnogo proizvoda, a isti proizvod može biti deo mnogo porudžbina. Takva relacija se zove **više-prema-više**. U relacionoj šemi se obično razlaže na dve veze jedan-prema-više pomoću **spojne tabele** (junction ili bridge table). Brightwater koristi `order_items`: svaki njen red povezuje jednu porudžbinu sa jednim proizvodom.

`order_items` nije samo lista parova ključeva. Kolone `quantity`, `unit_price` i `discount` opisuju konkretnu stavku kupovine. `unit_price` može sačuvati cenu primenjenu na računu u trenutku kupovine, čak i ako se trenutna kataloška cena u `products` kasnije promeni. To je namerna istorijska vrednost, a ne slučajna duplikacija.

Pošto tabela nosi podatke o relaciji, često se naziva **asocijacioni objekat**. U ORM-u je korisno mapirati je kao klasu `OrderItem`, umesto kao nevidljivu vezu bez polja. Kompozitni PK `(order_id, line_no)` daje stavci stabilan identitet unutar porudžbine; sama struktura ne zabranjuje da se isti `product_id` pojavi u dve različite stavke iste porudžbine.

## Pregled stvarne PostgreSQL šeme

Sledeći upit čita `information_schema.columns`, standardni katalog za metapodatke o dostupnim kolonama. `is_nullable` pokazuje da li kolona prihvata `NULL`, dok `is_identity` i `identity_generation` opisuju automatsko generisanje vrednosti. Pregledaj posebno `orders.customer_id`, `orders.store_id`, kao i `order_items.order_id`, `line_no` i `product_id`.

```sql
SELECT
    table_name,
    column_name,
    data_type,
    is_nullable,
    is_identity,
    identity_generation
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('customers', 'orders', 'order_items', 'products', 'stores')
ORDER BY table_name, ordinal_position;
```

Za primarne i jedinstvene ključeve grupiši kolone po ograničenju i čitaj ih po `ordinal_position`. Redosled kolona važan je kod kompozitnog ključa: očekivani primarni ključ za stavke je prvo `order_id`, zatim `line_no`.

```sql
SELECT
    table_name,
    constraint_name,
    constraint_type,
    array_agg(column_name ORDER BY ordinal_position) AS key_columns
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
USING (
    constraint_catalog,
    constraint_schema,
    constraint_name,
    table_catalog,
    table_schema,
    table_name
)
WHERE tc.table_schema = 'public'
  AND tc.table_name IN ('customers', 'orders', 'order_items', 'products')
  AND tc.constraint_type IN ('PRIMARY KEY', 'UNIQUE')
GROUP BY table_name, constraint_name, constraint_type
ORDER BY table_name, constraint_type, constraint_name;
```

Za FK definiciju i potvrdu da su postojeći redovi provereni koristi se PostgreSQL katalog. `pg_get_constraintdef()` prikazuje ciljnu tabelu i kolone, a `convalidated` je PostgreSQL specifičan katalogski podatak.

```sql
SELECT
    conrelid::regclass AS child_table,
    conname AS constraint_name,
    pg_get_constraintdef(oid) AS definition,
    convalidated AS existing_rows_validated
FROM pg_catalog.pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND contype = 'f'
  AND conrelid IN (
      'public.orders'::regclass,
      'public.order_items'::regclass,
      'public.products'::regclass
  )
ORDER BY conrelid::regclass::text, conname;
```

Ovi upiti pregledaju metapodatke, ne redove poslovnih podataka i ne menjaju šemu. `information_schema` je koristan za prenosive informacije; `pg_catalog` je prikladan kada treba PostgreSQL-specifična definicija ili stanje ograničenja.

## `NULL` u stranom ključu: šta govore stvarni podaci?

Broj `NULL` vrednosti možeš proveriti bez pretpostavke da svaki red ima oba roditelja:

```sql
SELECT
    COUNT(*) AS all_orders,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS without_customer,
    COUNT(*) FILTER (WHERE store_id IS NULL) AS without_store
FROM public.orders;
```

U proveravanoj PostgreSQL kopiji rezultat je **3413** porudžbina, **472** bez `customer_id` i **1530** bez `store_id`. Ovo su podaci konkretne lokalne kopije, ne pravilo šeme niti garantovani rezultat za buduću verziju skupa. `NULL` u FK koloni je dozvoljen jer kolona nije `NOT NULL`; red ne pokazuje na pogrešnog roditelja, već ne navodi tu vezu.

Ako se kasnije koriste `JOIN`-ovi, izbor spoja utiče na to da li će porudžbine sa `NULL` ključem ostati u rezultatu. Tu temu ćemo obraditi u odgovarajućim lekcijama o spojevima; za sada je dovoljno da pre upita znaš da takvi redovi postoje.

## Ručno praćenje veze bez `JOIN`-a

Prvi upit pronalazi ključ kupca u porudžbini `10500`:

```sql
SELECT order_id, customer_id, store_id, order_date
FROM public.orders
WHERE order_id = 10500;
```

U proveravanoj Brightwater kopiji porudžbina `10500` ima `customer_id = 93`, `store_id = 1` i datum `2025-04-18`. Zatim možeš ručno preneti ključ `93` u drugi upit ili prepustiti podupitu da ga pronađe:

```sql
SELECT customer_id, first_name, last_name, city
FROM public.customers
WHERE customer_id = (
    SELECT customer_id
    FROM public.orders
    WHERE order_id = 10500
);
```

Rezultat je kupac Chloe Allen iz Austina. Grad je vrednost iz `customers.city`; to nije nužno grad prodavnice navedene u `orders.store_id`. Bez `JOIN`-a još uvek možemo da pratimo vezu, ali ovaj obrazac vraća kolone samo iz spoljne tabele — `JOIN` će u sledećoj lekciji omogućiti projekciju iz više tabela u jednom rezultatu.

Sličan podupit može pronaći prodavnicu za porudžbinu `10004`:

```sql
SELECT store_id, store_name, city
FROM public.stores
WHERE store_id = (
    SELECT store_id
    FROM public.orders
    WHERE order_id = 10004
);
```

U proveravanoj kopiji ta porudžbina upućuje na `store_id = 2`, Brightwater Denver. ID-jeve i rezultate proveravaj u bazi koju stvarno koristiš; primeri iz transkripta ne moraju odgovarati svakoj verziji podataka.

Ovo su **skalarni podupiti** zato što se u uslovu koristi jedna vrednost iz unutrašnjeg upita. `order_id` je primarni ključ pa unutrašnji upit može vratiti najviše jedan red. Ako porudžbina ne postoji, ili je njen FK `NULL`, podupit vraća `NULL`; poređenje `customer_id = NULL` nije istinito, pa spoljašnji upit ne vraća kupca. Ako podupit u PostgreSQL-u vrati više od jednog reda u skalarnom kontekstu, baza prijavljuje grešku. SQLite u tom slučaju koristi prvu vrednost prvog reda, pri čemu bez `ORDER BY` izbor reda nije definisan. Ne oslanjaj se na tu razliku: koristi ključ ili uslov koji zaista garantuje najviše jedan red.

## Prenosivo znanje i PostgreSQL razlike

Temeljno usvoji prenosive pojmove: PK identifikuje red, FK povezuje redove, `UNIQUE` ograničava duplikate, `NOT NULL` određuje obaveznost, nullable FK predstavlja izostalu vezu, a kompozitni ključ može prirodno identifikovati stavku u okviru roditelja. Kardinalnost čitaj iz kombinacije stranog ključa, jedinstvenosti i nullable pravila, a ne samo iz imena kolona.

Praktično razlikuj detalje implementacije: SQLite `PRAGMA` i per-connection uključenje FK provere nisu PostgreSQL mehanizam; PostgreSQL nudi `information_schema`, `pg_catalog` i `psql` meta-komande. SQLite `INTEGER PRIMARY KEY` ima posebnu vezu sa `rowid`, dok PostgreSQL odvaja identity generisanje od ograničenja primarnog ključa. Skalarni podupit koji bi vratio više redova takođe se ponaša različito između ova dva sistema.

## Vežbe

1. U rezultatima za kolone pronađi `orders.customer_id` i `orders.store_id`. Koje su `NULL` dozvolе i šta to znači za svaku porudžbinu?
2. Pronađi PK `orders` i kompozitni PK `order_items`. Zašto `line_no` sam ne identifikuje stavku u celoj tabeli?
3. Prati porudžbinu `10500` do kupca najpre pomoću dva upita, a zatim podupitom. Uporedi rezultate.
4. Prati porudžbinu `10004` do prodavnice. Zašto ne treba poistovetiti grad kupca sa gradom prodavnice?
5. Objasni kako `order_items` povezuje porudžbine i proizvode i zašto su `quantity`, `unit_price` i `discount` osobine stavke.
6. Uporedi rezultat `convalidated` sa SQLite `PRAGMA foreign_keys`. Koje pitanje odgovara svaka provera i zašto nisu zamenljive?
7. Šta bi moralo da se promeni u šemi da bi svaka porudžbina morala imati tačno jednog kupca, a svaki kupac najviše jednu porudžbinu?

## Veza sa SQLAlchemy 2.0

U SQLAlchemy-ju razlikuj **ograničenje baze** od **ORM navigacije**. `ForeignKey("customers.customer_id")` opisuje vezu koja se može predstaviti kao SQL ograničenje; `relationship()` definiše kako ORM objekat dolazi do povezane Python instance ili kolekcije. `relationship()` ne dodaje FK ograničenje u postojeću bazu i ne zamenjuje proveru koju obavlja PostgreSQL.

Postojeći Brightwater model `Order` tipizuje `customer_id` i `store_id` kao `Mapped[int | None]`, a `customer` i `store` kao opcione ORM relacije. Nasuprot tome, `Customer.orders` je kolekcija `Mapped[list[Order]]`. `OrderItem.order_id` je deo kompozitnog PK-a i ujedno FK; `Order.items` i `OrderItem.order` predstavljaju dve strane iste ORM relacije. `back_populates` povezuje te ORM atribute, ne kreira dodatnu kolonu.

Kompletan primer [SQLAlchemy 2.0 vežbe](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/01_tables_keys_and_relationships.py) koristi `inspect(engine)` da pročita PK, FK i `UNIQUE` ograničenja, a zatim prati porudžbinu `10500` preko `order.customer` i `order.items`. Navigacija kroz ORM relacije može tokom aktivne sesije da izvrši dodatne `SELECT` upite; strategije učitavanja ćemo obrađivati kasnije. Primer koristi postojeće modele i read-only `SessionLocal`, ne kreira niti menja tabele.
