# Brightwater Home: odnosi tabela i redosled kreiranja

## Svrha vodiča

Ovaj vodič objašnjava kako se osam Brightwater tabela povezuje, šta poslovno
predstavlja svaki red i kojim redosledom je praktično napraviti PostgreSQL
šemu. Namenjen je učenju relacionih baza na juniorskom nivou; možeš ga pratiti
i bez gledanja video-kursa.

Vodič koristi lokalnu PostgreSQL kopiju i njenu
[šemu](./schema.sql) i [uređivi ER dijagram](./ERD.drawio). Izvor podataka je
SQLite radna kopija
[`brightwater_practice.db`](../../sqlite_for_beginners/playground/databases/brightwater_practice.db).
SQLite fajl se čita samo kao izvor i ne menja se.

Brightwater Home je izmišljena prodavnica opreme za domaćinstvo. Opis poslovnih
pravila i početnih podataka nalazi se u
[kursnom vodiču za Brightwater](<../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/1 Guides/Brightwater_dataset_guide.pdf>)
i
[uvodnoj SQLite lekciji](../../sqlite_for_beginners/07_course_updates_intro/04_open_the_brightwater_database.md).
Za stvarni rad sa PostgreSQL-om koristi
[Brightwater README](./README.md) i bazu `brightwater_postgresql_practice`
na portu `5433`.

**Referentne baze su za čitanje.** Ako želiš da eksperimentišeš sa drugačijim
modelom ili da pokrećeš `CREATE TABLE`, koristi praznu test bazu i nikada ne
menjaj SQLite izvor kursa.

---

## 1. Prvo razumi osnovne pojmove

### Tabela, red i primarni ključ

Tabela čuva zapise o jednoj vrsti stvari: na primer, `products` čuva proizvode,
a `orders` porudžbine. Jedan red predstavlja jedan zapis. Primarni ključ
(`PRIMARY KEY`, PK) daje tom redu stabilan i jedinstven identifikator:

- `products.product_id` identifikuje proizvod;
- `orders.order_id` identifikuje porudžbinu;
- `order_items` koristi kombinovani ključ `(order_id, line_no)`.

ID je bolja veza od naziva proizvoda, email adrese ili imena osobe: ti podaci
mogu da se promene ili ponove, dok ključ upućuje na tačno određeni red.

### Strani ključ i roditeljska tabela

Strani ključ (`FOREIGN KEY`, FK) je kolona koja pokazuje na primarni ili drugi
jedinstveni ključ u drugoj tabeli. Tabela koja sadrži FK je dete; tabela na
koju se FK poziva je roditelj.

U vezi `categories` → `products`:

- `categories` je roditelj i ima PK `category_id`;
- `products` je dete i ima FK `category_id`;
- svaki proizvod mora imati kategoriju jer je FK u `products` označen
  `NOT NULL`;
- kategorija može postojati i pre nego što joj se dodeli ijedan proizvod.

Ime kolone samo po sebi ne stvara vezu. Vezu uspostavlja deklarisani strani
ključ. FK takođe ne kopira sve podatke roditelja u dete; on čuva referencu.

### Obavezna i opciona veza

`FOREIGN KEY NOT NULL` znači da svaki red deteta mora da navede postojećeg
roditelja. Ako FK dozvoljava `NULL`, dete može biti bez te veze; kada ima
vrednost, ona i dalje mora da odgovara postojećem roditeljskom redu.

FK ograničenje čuva pravilo sa strane deteta. Samo po sebi ne zahteva da
roditelj ima dete. Zato prodavnica može da postoji bez zaposlenih, a proizvod
može da postoji i pre prve prodaje.

### Kardinalnost veze

- **1:N (jedan-prema-više):** jedan roditelj može da se poveže sa mnogo redova
  deteta; FK se nalazi u tabeli deteta.
- **1:1 (jedan-prema-jedan):** FK u tabeli deteta mora biti i `UNIQUE` da bi
  najviše jedan red deteta mogao da pokazuje na roditelja.
- **M:N (više-prema-više):** više redova sa obe strane mogu biti povezani.
  Obično se modeluje spojnom tabelom koja nosi FK-jeve ka obe strane.
- **Samospajanje / self-reference:** tabela ima FK koji pokazuje nazad na istu
  tabelu; u Brightwater-u to rade `categories.parent_id` i
  `employees.manager_id`.

Opcionost (`NULL` ili `NOT NULL`) je posebno pravilo i ne menja vrstu veze.
`employees.store_id` je FK, ali je opcion, pa zaposleni može da postoji bez
rasporeda u prodavnici.

---

## 2. Osam tabela i šta predstavlja jedan red

Brojevi u tabeli opisuju početnu `brightwater_practice.db` kopiju i lokalno
uvoženu PostgreSQL bazu. Ako radnu kopiju kasnije izmeniš, njeni novi brojevi
imaju prednost.

| Tabela        | Jedan red predstavlja           | Početnih redova |
| ------------- | ------------------------------- | --------------: |
| `categories`  | Kategoriju proizvoda            |              14 |
| `stores`      | Prodavnicu                      |               6 |
| `suppliers`   | Dobavljača                      |               6 |
| `customers`   | Registrovanog kupca             |             500 |
| `employees`   | Zaposlenog                      |              41 |
| `products`    | Proizvod iz kataloga            |              60 |
| `orders`      | Porudžbinu ili prodajni događaj |            3413 |
| `order_items` | Jednu liniju porudžbine         |            6826 |

### Uloga tabela

| Tabela        | Glavne kolone                                                                                | Veza ili važno pravilo                                                                              |
| ------------- | -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| `categories`  | `category_id`, `category_name`, `parent_id`                                                  | Kategorije mogu biti hijerarhijske; `parent_id` je opcioni FK ka istoj tabeli. Naziv je jedinstven. |
| `stores`      | `store_id`, `store_name`, `city`, `state`, `opened_on`, `sq_ft`                              | Jedan red je fizička prodavnica. `sq_ft` može biti `NULL` kada kvadratura nije zabeležena.          |
| `suppliers`   | `supplier_id`, `supplier_name`, `country`                                                    | Jedan dobavljač može dostavljati više proizvoda.                                                    |
| `customers`   | `customer_id`, ime, prezime, kontakt, `joined_on`, `loyalty_tier`                            | Predstavlja registrovane kupce. Email, telefon, lokacija i nivo lojalnosti mogu nedostajati.        |
| `employees`   | `employee_id`, ime, prezime, `job_title`, `store_id`, `manager_id`, `hire_date`, `salary`    | Zaposleni može biti dodeljen prodavnici i imati rukovodioca; obe veze su opcione.                   |
| `products`    | `product_id`, `sku`, naziv, `category_id`, `supplier_id`, cene, `discontinued`, `attributes` | `sku` je jedinstven; kategorija je obavezna, dobavljač opcion. `attributes` sadrži JSON podatke.    |
| `orders`      | `order_id`, `customer_id`, `store_id`, `channel`, datumi, `status`                           | Kupac i prodavnica su opcioni: `NULL` označava walk-in odnosno online porudžbinu u ovom skupu.      |
| `order_items` | `order_id`, `line_no`, `product_id`, količina, cena, popust                                  | Stavka povezuje porudžbinu i proizvod i čuva uslove prodaje u trenutku kupovine.                    |

### Porudžbina nije isto što i stavka porudžbine

Red u `orders` predstavlja jednu porudžbinu; red u `order_items` predstavlja
jednu stavku te porudžbine. Jedna porudžbina može imati više proizvoda, a
`quantity` u stavci može biti veći od jedan. Zato:

- 3413 redova u `orders` znači 3413 porudžbina;
- 6826 redova u `order_items` znači 6826 linija porudžbine;
- to nije nužno isto što i ukupan broj prodatih jedinica, koji se dobija
  sabiranjem `quantity`.

Ako spojiš `orders` sa `order_items`, jedna porudžbina se ponavlja za svaku
svoju stavku. `COUNT(*)` posle takvog spoja zato broji redove spoja, ne
automatski jedinstvene porudžbine.

---

## 3. Kako čitati ER dijagram

U [ERD.drawio](./ERD.drawio) pronađi oznake `[PK]` i `[FK]`:

- `[PK, IDENTITY]` je primarni ključ koji PostgreSQL može generisati ako ga ne
  navedeš pri unosu;
- `[PK]` bez `IDENTITY` je deo složenog ključa stavke;
- `[FK, NOT NULL]` je obavezna veza;
- `[FK, NULL]` je opciona veza;
- `[UNIQUE]` i `[CHECK]` označavaju dodatna pravila koja se ne svode na FK.

Veza se čita kroz FK u tabeli deteta. Na primer, `order_items.order_id`
pokazuje na `orders.order_id`. To znači da svaka stavka pripada tačno jednoj
porudžbini; jedna porudžbina može imati nula ili više stavki.

### Sažetak veza

| Roditelj → dete             | FK u detetu   | Opcionost i smisao                                                                                                 |
| --------------------------- | ------------- | ------------------------------------------------------------------------------------------------------------------ |
| `categories` → `categories` | `parent_id`   | Kategorija može imati 0 ili 1 roditelja; roditelj može imati više podkategorija. `NULL` označava vršnu kategoriju. |
| `categories` → `products`   | `category_id` | Svaki proizvod mora imati jednu kategoriju; kategorija može imati 0 ili više proizvoda.                            |
| `suppliers` → `products`    | `supplier_id` | Proizvod može imati 0 ili 1 dobavljača; dobavljač može biti povezan sa više proizvoda.                             |
| `stores` → `employees`      | `store_id`    | Zaposleni može imati 0 ili 1 prodavnicu; prodavnica može imati više zaposlenih.                                    |
| `employees` → `employees`   | `manager_id`  | Zaposleni može imati 0 ili 1 rukovodioca; rukovodilac može imati više direktno podređenih.                         |
| `customers` → `orders`      | `customer_id` | Porudžbina može imati 0 ili 1 registrovanog kupca; kupac može imati više porudžbina.                               |
| `stores` → `orders`         | `store_id`    | Porudžbina može imati 0 ili 1 prodavnicu; prodavnica može imati više porudžbina.                                   |
| `orders` → `order_items`    | `order_id`    | Stavka mora pripadati jednoj porudžbini; porudžbina može imati više stavki.                                        |
| `products` → `order_items`  | `product_id`  | Stavka mora navesti jedan proizvod; proizvod može biti u više stavki.                                              |

Brightwater nema posebnu spojnu tabelu koja modeluje M:N vezu između dve
entitetske tabele bez dodatnog značenja. `order_items` jeste između
`orders` i `products`, ali nije samo „link”: sadrži količinu, cenu i popust,
pa predstavlja poslovnu stavku prodaje.

---

## 4. Veze u poslovnom kontekstu

### Hijerarhija kategorija

`categories.parent_id` pokazuje na `categories.category_id`. Korenski čvorovi
imaju `parent_id = NULL`, a na primer `Cookware` može imati roditeljsku
kategoriju `Kitchen`. Ovo je uobičajen način da se stablo kategorija sačuva u
jednoj tabeli.

Sam FK sprečava vezu ka nepostojećem roditelju, ali ne sprečava da se podaci
namerno ili slučajno organizuju u ciklus. Za jednostavnu hijerarhiju obično se
oslanja na poslovna pravila i proveru aplikacije; ciklične strukture se mogu
proveravati rekurzivnim CTE-jem.

### Zaposleni, prodavnica i rukovodilac

`employees.store_id` je opcioni FK ka `stores`. U početnim podacima deo
zaposlenih nema dodeljenu fizičku prodavnicu. FK ne znači da svi zaposleni
moraju biti u prodavnici; to bi zahtevalo `NOT NULL` ili dodatno poslovno
pravilo.

`employees.manager_id` je self-FK. Rukovodilac je takođe red iz `employees`,
a `NULL` obično označava najviši nivo hijerarhije. Kolona ne skladišti ime
rukovodioca, već ID; njegovo ime dobijaš spajanjem tabele sa samom sobom.

### Kupci, prodavnice i porudžbine

`orders.customer_id` može biti `NULL`. Prema Brightwater vodiču, to su
walk-in kupovine bez registrovanog naloga. To ne znači da je `customer_id`
nula: nula bi bila obična vrednost, dok `NULL` znači da veza nije navedena.

`orders.store_id` takođe može biti `NULL`; u ovom skupu to označava online
porudžbinu. `channel` sadrži vrednosti poput `Store`, `Online` i `Phone`.
Postojeća SQLite šema ne nameće CHECK pravilo koje povezuje `channel` sa
`store_id`, pa podatke i poslovni opis treba posmatrati zajedno.

`status` sadrži vrednosti poput `Delivered`, `Shipped`, `Processing`,
`Returned` i `Cancelled`. Samo FK ograničenje ne određuje koje vrednosti statusa
su dozvoljene. U kursnom poslovnom pravilu otkazane porudžbine izostavljaju se
iz izveštaja o stvarnoj prodaji.

### Kategorije, dobavljači i proizvodi

`products.category_id` je obavezan FK, pa svaki proizvod mora biti svrstan u
kategoriju. `products.supplier_id` je opcion: šema dozvoljava proizvod bez
dodeljenog dobavljača. `sku` je jedinstven, tako da dve različite stavke
kataloga ne mogu imati isti SKU.

`products.attributes` sadrži JSON tekst sa osobinama proizvoda, na primer
materijalom, dimenzijama ili kapacitetom. PostgreSQL kopija ga čuva kao
`jsonb`, što omogućava PostgreSQL JSON upite. `jsonb` čuva JSON strukturu, ali
ne obećava da će vratiti identičan tekstualni zapis, razmake ili redosled
ključeva.

### Porudžbina i linije prodaje

`order_items` povezuje porudžbinu i proizvod, ali uz to čuva:

- `quantity` — broj jedinica u liniji;
- `unit_price` — cenu po jedinici koja je važila za tu stavku;
- `discount` — deo cene koji se umanjuje; `0.10` znači 10%.

Kursni vodič računa prihod po pravilu:

```text
quantity × unit_price × (1 - discount)
```

`products.unit_price` je trenutna kataloška cena. `order_items.unit_price` je
cena zabeležena u istorijskoj prodaji. Ako se kasnije promeni cena proizvoda,
ne želiš da se stara porudžbina preračuna po novoj kataloškoj ceni. To je razlog
što se cena kupovine čuva u stavci, iako postoji cena na proizvodu.

Složeni PK `(order_id, line_no)` jedinstveno označava liniju unutar porudžbine.
Isti proizvod može se pojaviti u više redova porudžbine ako svaki ima
drugačiji `line_no`; šema ne zahteva da se iste stavke automatski spoje.

---

## 5. `NULL`, obavezna polja i ograničenja

`NULL` nije nula, prazan string ni tekst `'NULL'`. U ovoj bazi nekoliko
nullable kolona ima posebno značenje:

| Kolona                                                | Značenje `NULL` u početnom skupu                      |
| ----------------------------------------------------- | ----------------------------------------------------- |
| `categories.parent_id`                                | Kategorija je na vrhu hijerarhije.                    |
| `stores.sq_ft`                                        | Kvadratura nije zabeležena.                           |
| `employees.store_id`                                  | Zaposlenom nije dodeljena prodavnica.                 |
| `employees.manager_id`                                | Nema navedenog rukovodioca, na primer najviši nivo.   |
| `customers.email`, `phone`, lokacija i `loyalty_tier` | Vrednost nedostaje ili nije zabeležena.               |
| `products.supplier_id`, `attributes`                  | Nema dodeljenog dobavljača ili dodatnih osobina.      |
| `orders.customer_id`                                  | Kupovina nema registrovanog kupca.                    |
| `orders.store_id`                                     | Porudžbina nema fizičku prodavnicu, na primer online. |
| `orders.shipped_date`                                 | Porudžbina nije poslata ili datum nije zabeležen.     |

Izvorna šema definiše i ova pravila:

- `categories.category_name` je `UNIQUE` i `NOT NULL`;
- `products.sku` je `UNIQUE` i `NOT NULL`;
- `products.unit_price` mora biti veći od nule;
- `order_items.quantity` mora biti veći od nule;
- `order_items` koristi PK `(order_id, line_no)`.

SQLite dozvoljava fleksibilnije skladištenje tipova od PostgreSQL-a. PostgreSQL
kopija koristi tipove koji izražavaju nameravano značenje; zato vrednost koja
je slučajno prolazila kao tekst ili broj u SQLite-u može zahtevati eksplicitnu
konverziju u PostgreSQL-u.

Svi FK-jevi u `schema.sql` koriste `ON DELETE NO ACTION` i `ON UPDATE NO
ACTION`. To sprečava brisanje roditelja dok ga i dalje referenciraju zavisni
redovi. Cascade brisanje bi olakšalo neke operacije, ali bi moglo ukloniti
istoriju porudžbina ili stavki; zato ga ne treba dodavati bez jasne poslovne
odluke.

---

## 6. PostgreSQL tipovi i njihova veza sa SQLite izvorom

| SQLite izvor                    | PostgreSQL kopija                                      | Zašto                                                                                                |
| ------------------------------- | ------------------------------------------------------ | ---------------------------------------------------------------------------------------------------- |
| `INTEGER PRIMARY KEY`           | `integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY` | Čuva eksplicitne postojeće ID-jeve i omogućava PostgreSQL-u da generiše nove kada ID nije prosleđen. |
| `TEXT` datumi u `YYYY-MM-DD`    | `date`                                                 | Podaci su validni ISO datumi; `date` omogućava datumske operacije i proveru vrednosti.               |
| `REAL` cene i troškovi          | `numeric(10,2)`                                        | Tačna decimalna aritmetika je bolji izbor za novčane iznose od binarnog `REAL` tipa.                 |
| `REAL` popust                   | `numeric(5,2)`                                         | Čuva razlomak poput `0.10` kao decimalnu vrednost.                                                   |
| `INTEGER` `discontinued` sa 0/1 | `boolean`                                              | Vrednost predstavlja stanje uključeno/isključeno, ne opšti broj.                                     |
| JSON sadržaj u `TEXT` koloni    | `jsonb`                                                | PostgreSQL može validirati i efikasno pretraživati JSON strukturu.                                   |
| ostali `TEXT`                   | `text`                                                 | Nema zadate maksimalne dužine koju bi bilo potrebno nametnuti.                                       |

PostgreSQL `numeric` je tačan decimalni tip, dok `REAL` čuva približne binarne
vrednosti. Iz tog razloga su cene pretvorene u `numeric(10,2)`. Trenutni podaci
imaju najviše dve decimale za cene i popuste; uvoznik ih pretvara iz Python
`float` u `Decimal` preko tekstualnog prikaza, izbegavajući neposrednu
konverziju binarnog približenja u decimalni broj.

`GENERATED BY DEFAULT AS IDENTITY` je važno za uvoz: postojeći ID-jevi se
upisuju eksplicitno, a identitetske sekvence se nakon uvoza pomeraju na
najveće postojeće vrednosti. Sledeći unos bez ID-ja zato može da dobije nov,
neiskorišćen ID.

---

## 7. Jedan praktičan redosled kreiranja tabela

Pravilo pri dodavanju FK-ja u PostgreSQL-u je: **roditeljska tabela mora
postojati kada se kreira ograničenje koje je referencira**. Jedan ispravan
redosled, isti kao u `schema.sql`, jeste:

| Korak | Tabele                                           | Zašto sada?                                                                                       |
| ----: | ------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
|     1 | `categories`, `stores`, `suppliers`, `customers` | Ne zavise od drugih tabela. `categories` ima self-FK koji može da se definiše unutar iste tabele. |
|     2 | `employees`                                      | `store_id` referencira `stores`; `manager_id` je self-FK.                                         |
|     3 | `products`                                       | `category_id` i `supplier_id` zahtevaju postojeće `categories` i `suppliers`.                     |
|     4 | `orders`                                         | `customer_id` i `store_id` zahtevaju postojeće `customers` i `stores`.                            |
|     5 | `order_items`                                    | Obe roditeljske tabele, `orders` i `products`, moraju već postojati.                              |
|     6 | Indeksi na FK kolonama                           | Tabele i FK-jevi već postoje; indeksi mogu pomoći spajanjima i filtriranju.                       |

Zavisnosti se mogu čitati ovako:

```text
categories ──> products <── suppliers
      ↕
categories.parent_id

stores ──> employees
  │           ↕
  │       employees.manager_id
  └──────> orders <── customers
              │
              v
          order_items <── products
```

Ovo je jedan topološki redosled, ne jedini. `categories`, `stores`,
`suppliers` i `customers` mogu se međusobno kreirati bilo kojim redom.
Posle njih su `employees`, `products` i `orders` uglavnom nezavisne grane:
zaposleni zavise od prodavnica, proizvodi od kategorija i dobavljača, a
porudžbine od kupaca i prodavnica. `order_items` dolazi nakon `orders` i
`products`.

Self-FK ne sprečava kreiranje tabele: kada se pravi `categories`, ona već može
da referencira svoj `category_id`. Isto važi za `employees.manager_id`.

### Kreiranje šeme nije isto što i unos redova

`CREATE TABLE` pravi praznu strukturu; `INSERT` unosi podatke. I pri unosu
redova obično treba roditelj-prvo:

1. kategorije pre proizvoda koji ih koriste;
2. dobavljači pre proizvoda koji ih navode;
3. prodavnice pre zaposlenih i porudžbina;
4. kupci pre registrovanih kupovnih porudžbina;
5. proizvodi i porudžbine pre njihovih stavki;
6. roditeljske kategorije i rukovodioci pre redova koji ih referenciraju.

U Brightwater-u su ID-jevi roditeljskih kategorija i rukovodilaca manji od
ID-jeva njihovih potomaka. Uvoznik redove čita sortirane po primarnom ključu,
pa se ovi self-FK-jevi unose redom. To je svojstvo trenutnih podataka, ne
opšte pravilo za svaki skup.

Za postojeću bazu druga mogućnost je prvo napraviti tabele bez FK-ja, a zatim
dodati ograničenja pomoću `ALTER TABLE`. To je korisno u migracijama ili kada
se podaci unose posebnim redosledom, ali za početno učenje je jasnije napraviti
roditeljske tabele prvo i deklarisati FK odmah.

### Zašto postoje FK indeksi?

PostgreSQL indeksira primarni i jedinstveni ključ automatski, ali automatski
ne pravi indeks na svakoj FK koloni deteta. U `schema.sql` su zato dodati
indeksi za FK-jeve koji se često koriste pri spajanju ili proveri zavisnosti.
`order_items.order_id` već je prva kolona složenog PK-ja, pa taj ključ pruža
indeks koji počinje sa `order_id`; poseban duplikatni indeks nije potreban.

Indeks može ubrzati upit, ali zauzima prostor i povećava cenu izmena. Nije
garancija da će svaki upit biti brži; stvarnu korist proverava se na
reprezentativnim upitima i planu izvršavanja.

---

## 8. Druge varijante modela i šta se menja u praksi

### Walk-in kupac: opcioni FK ili poseban zapis

Trenutni model ostavlja `orders.customer_id` kao `NULL` za kupovinu bez
registrovanog naloga. Prednost je što ne izmišlja lažnu osobu; nedostatak je
što takav red nema ime ni istoriju kupca.

Druga mogućnost je poseban „walk-in“ zapis u `customers` tabeli. Tada svaki
order može da ima obavezan FK, ali svi anonimni kupci izgledaju kao jedna
izmišljena osoba, osim ako se prave posebni placeholder redovi. Izbor zavisi
od izveštavanja: anonimnu prodaju treba razlikovati od stvarnog kupca, a ne
samo ukloniti `NULL`.

### Jedan store po zaposlenom ili više prodavnica

`employees.store_id` omogućava najviše jednu trenutnu prodavnicu po zaposlenom.
Ako zaposleni radi u više prodavnica ili se raspored menja kroz vreme, uvedi
spojnu tabelu, na primer `employee_store_assignments(employee_id, store_id,
valid_from, valid_to)`. Tada ista osoba može imati više rasporeda i njihova
istorija se čuva eksplicitno. Cena je dodatni JOIN i potreba za pravilima koja
sprečavaju preklapanje važećih rasporeda.

### Jedan dobavljač po proizvodu ili više izvora nabavke

`products.supplier_id` beleži najviše jednog dobavljača za proizvod. Ako isti
proizvod može nabaviti od više dobavljača, izdvoji vezu u
`product_suppliers(product_id, supplier_id, supplier_sku, cost, lead_time)`.
To podržava više dobavljača i njihove različite cene, ali zahteva novu tabelu
i odluku o njenom primarnom ključu.

### Linija porudžbine: složeni PK ili surogat ID

Trenutna tabela koristi `(order_id, line_no)` kao PK. To prirodno kaže da je
broj linije jedinstven unutar porudžbine i omogućava isti proizvod na više
linija.

Alternativa je dodati `order_item_id` kao samostalni identity PK. Ako poslovno
pravilo i dalje zahteva jedinstvenu poziciju, dodaj i `UNIQUE(order_id,
line_no)`. Surogat ID olakšava reference iz drugih tabela ka jednoj liniji,
ali ne uklanja potrebu da se definiše šta čini liniju jedinstvenom.

### Tekstualni status, `CHECK`, enum ili lookup tabela

`status`, `channel` i `loyalty_tier` su tekstualne kolone bez `CHECK`
ograničenja u početnoj SQLite šemi. Ovo je fleksibilno, ali omogućava tipfeler
poput `Delivred`, koji SQL baza neće odbiti.

Moguće je dodati:

- `CHECK`, jednostavno za mali stabilan skup dozvoljenih vrednosti;
- PostgreSQL `ENUM`, koji tipizira vrednosti, ali izmene skupa zahtevaju
  pažljivo upravljanje šemom;
- lookup tabelu, korisnu kada vrednosti imaju opis, redosled ili druge
  metapodatke.

Pre dodavanja ograničenja prvo prebroj i proveri postojeće vrednosti. Pravilo
za `channel` i `store_id` može, na primer, izraziti da online porudžbina nema
fizičku prodavnicu, ali bi trebalo obuhvatiti samo slučajeve koje potvrđuje
poslovno pravilo, ne nagađanje na osnovu par redova.

### `attributes` kao JSONB ili normalizovane tabele

`jsonb` je zgodan kada se skup osobina razlikuje među proizvodima i kada
potrebno je dodavati nova polja bez menjanja svih redova. To je fleksibilno,
ali baza ne proverava sama da li svaki proizvod mora imati određeni ključ ili
da li je njegova vrednost u dozvoljenom opsegu.

Ako svi proizvodi imaju stabilne atribute, kao što su `material` i
`size_in`, mogu se čuvati u zasebnim kolonama uz odgovarajuće tipove i
ograničenja. Ako svaki proizvod ima promenljiv skup osobina koje se često
filtriraju ili uređuju, mogu se modelovati dodatnom tabelom. Ta normalizacija
uvodi više redova i JOIN-ova, ali omogućava FK-jeve i jača ograničenja.

### Brisanje roditelja

Sadašnja šema koristi `NO ACTION`: ne možeš obrisati proizvod koji je već u
stavci porudžbine niti porudžbinu koja ima stavke. To štiti istoriju prodaje.
`ON DELETE CASCADE` na `orders` → `order_items` može biti koristan u zasebnom
testnom sistemu, ali bi automatskim brisanjem uklonio stavke i njihove prodajne
vrednosti. Ne menjaj ponašanje brisanja bez poslovnog razloga i testa na kopiji.

---

## 9. Bezbedan plan vežbanja

1. Otvori [ERD.drawio](./ERD.drawio) i pronađi `products`, `categories` i
   `suppliers`.
2. Za svaku FK vezu reci koja je roditeljska tabela, koja je dete i da li FK
   može biti `NULL`.
3. Pogledaj definicije bez izmene podataka:

   ```sql
   \d categories
   \d products
   \d orders
   \d order_items
   ```

4. Prebroj redove u svim tabelama i uporedi ih sa
   [README-om baze](./README.md).
5. Pronađi sve online porudžbine sa `store_id IS NULL` i objasni razliku
   između toga i `store_id = 0`.
6. Uporedi `products.unit_price` sa `order_items.unit_price`. Zašto
   istorijska stavka ne treba automatski da koristi današnju cenu kataloga?
7. Pronađi kategorije bez roditelja, a zatim prikaži roditelja i dete pomoću
   self-JOIN-a.
8. Pronađi proizvode bez dobavljača i objasni zašto ih nullable FK ipak ne
   dozvoljava da referenciraju nepostojećeg dobavljača.

Za `INSERT`, `UPDATE`, `DELETE` ili eksperimente sa ograničenjima koristi samo
zasebnu testnu bazu. Ne pokreći izmene nad read-only SQLite izvorom ili
PostgreSQL kopijom koju želiš da sačuvaš.

---

## Najvažnije za sada

- FK je u tabeli deteta; `NOT NULL` uz FK znači da je roditelj obavezan.
- `orders` i `order_items` opisuju različite nivoe prodaje.
- `(order_id, line_no)` zajedno čini primarni ključ stavke.
- `NULL` u `customer_id` i `store_id` ima poslovno značenje za walk-in i
  online porudžbine u ovom skupu.
- `order_items.unit_price` je istorijska cena; `products.unit_price` je cena
  kataloga.
- Samo `CREATE TABLE` redosled prati FK zavisnosti; unos redova je poseban
  problem, naročito za self-reference.
- PostgreSQL `numeric`, `date`, `boolean` i `jsonb` su namerne tipizovane
  odluke; SQLite izvor ostaje neizmenjen.
- Postoji više valjanih modela; biraj ih prema pravilima poslovnog domena i
  proveri posledice za upise, izveštaje i održavanje.

## Veza sa SQLAlchemy 2.0

U SQLAlchemy modelu `ForeignKey` mapira ograničenje baze, dok `relationship()`
olakšava navigaciju između Python objekata. Relacija u ORM-u sama po sebi ne
zamenjuje strani ključ u PostgreSQL-u. Za Brightwater model obrati pažnju na:

- `Mapped[date]` i `Date` za ISO datume;
- `Numeric(10, 2)` za cene umesto `float`;
- PostgreSQL `JSONB` za `attributes`;
- `Mapped[bool]` za `discontinued`;
- dva `primary_key=True` polja za `order_items`;
- `remote_side` pri mapiranju `categories.parent_id` ili
  `employees.manager_id`, jer su to self-reference veze.

`relationship()` može učitati povezani objekat, ali stvarna kardinalnost,
nullable pravilo i `ON DELETE` ponašanje određuju model i ograničenja u bazi.
Postojeće mapiranje je u
[PostgreSQL Brightwater SQLAlchemy paketu](../sqlalchemy_postgresql_brightwater/README.md);
pre nego što ga menjaš, proveri ove relacije u čistom SQL-u i ER dijagramu.
