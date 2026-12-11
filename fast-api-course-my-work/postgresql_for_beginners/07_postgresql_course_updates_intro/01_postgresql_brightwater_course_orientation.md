# 01. Orijentacija u ažuriranoj PostgreSQL stazi i Brightwater bazi

## Cilj lekcije

Ova lekcija otvara deo PostgreSQL kursa koji prati ažurirani SQLite kurs i uvodi Brightwater kao novi poslovni skup podataka. PostgreSQL ostaje sistem za upravljanje bazom podataka; menja se nastavni kontekst i baza nad kojom vežbamo, a ne SQL znanje koje smo već stekli. Cilj nije da ponavljamo uvodne lekcije o PostgreSQL serveru, konekciji ili `psql`-u, već da razumemo kako se ranije naučeni koncepti prenose na novu šemu i nova poslovna pitanja.

Po završetku lekcije moći ćeš da razlikuješ SQLite od PostgreSQL-a, bazu od sistema koji njome upravlja, Chinook od Brightwater poslovnog modela, kao i prenosivu SQL ideju od detalja konkretne šeme. Naučićeš i zašto pre pisanja upita treba proveriti tabelu, kolonu, značenje reda i poslovnu definiciju mere koju izračunavamo.

## 1. Šta se menja, a šta ostaje isto

U završenoj Chinook etapi koristili smo muzičku prodavnicu: izvođače, albume, numere, kupce, račune i stavke računa. Ažurirana staza uvodi izmišljenu kompaniju **Brightwater Home**, prodavca proizvoda za domaćinstvo sa šest prodavnica u SAD-u i prodajom preko prodavnica, interneta i telefona. Brightwater je novi skup podataka i poslovni scenario, a nije zamena za SQLite ili PostgreSQL kao sisteme za upravljanje bazama.

| Poslovna uloga               | Chinook primer  | Brightwater primer | Važno ograničenje                                                                 |
| ---------------------------- | --------------- | ------------------ | --------------------------------------------------------------------------------- |
| Stavka kataloga              | `tracks`        | `products`         | Numera i proizvod imaju sličnu ulogu u izveštaju, ali nisu isti poslovni objekat. |
| Kupac                        | `customers`     | `customers`        | Isto ime tabele ne garantuje iste kolone, ograničenja ili poslovno značenje.      |
| Poslovni dokument            | `invoices`      | `orders`           | Račun i porudžbina nisu zamenljivi pojmovi.                                       |
| Pojedinačna stavka dokumenta | `invoice_items` | `order_items`      | Veze, ključevi i definicije iznosa moraju se proveriti u stvarnoj šemi.           |

Ova tabela poredi **uloge u poslovnom modelu**, ne tabele koje su strukturno identične. Nemoj pisati upit tako što ćeš mehanički zameniti `tracks` rečju `products` ili `invoices` rečju `orders`; najpre utvrdi, na osnovu pitanja i šeme, koja tabela i kolona zaista čuvaju traženi podatak.

```mermaid
flowchart LR
    old["PostgreSQL + Chinook<br/>prethodna etapa"] --> concepts["Prenosivi SQL pojmovi<br/>SELECT, WHERE, JOIN, agregati"]
    sqlite["Ažurirani SQLite kurs<br/>Brightwater kao primarna baza"] --> compare["Poređenje podataka,<br/>šeme i ponašanja dijalekta"]
    concepts --> compare
    compare --> next["PostgreSQL + Brightwater<br/>oblast 07 i naredne oblasti"]
```

Prenose se načini razmišljanja o `SELECT`, filtriranju, sortiranju, spajanju i agregiranju, ali se ne prenose automatski nazivi kolona, tipovi, sadržaj redova ili poslovna pravila. SQLite materijali su izvor za temu i poslovni kontekst, dok je PostgreSQL šema merodavna za izvršavanje PostgreSQL upita.

## 2. Brightwater PostgreSQL baza i njena namena

Za ovu etapu postoji zasebna PostgreSQL baza `brightwater_postgresql_practice` u klasteru PostgreSQL 19 na portu `5433`. To je serverska baza unutar PostgreSQL klastera, a ne SQLite `.db` fajl. Pripremljena je kao PostgreSQL kopija Brightwater podataka i zadržava njihove nazive tabela i kolona u `snake_case` obliku; PostgreSQL tipovi su prilagođeni ciljnom sistemu.

Pripremljena šema sadrži osam glavnih tabela: `categories`, `customers`, `employees`, `order_items`, `orders`, `products`, `stores` i `suppliers`. U ovoj etapi pažnju ćemo pre svega usmeriti na `products`, `orders` i `order_items`, a ostale tabele ćemo uključivati onda kada poslovno pitanje zahteva njihove podatke. Spisak tabela nije zamena za proveru stvarne šeme: pred pisanjem upita proveri tačna imena kolona i ključeva u [README-u PostgreSQL Brightwater baze](../brightwater/README.md) i [vodiču kroz njene veze](../brightwater/brightwater_schema_relationships_and_table_creation_order.md).

Za razumevanje rezultata važno je šta predstavlja jedan red. Red u `orders` predstavlja porudžbinu, dok red u `order_items` predstavlja jednu stavku porudžbine; jedna porudžbina može zato imati više stavki. Posle spajanja tih tabela ista porudžbina može se pojaviti u više redova, pa `COUNT(*)` nad spojenim rezultatom broji redove spoja, a ne automatski različite porudžbine. Detaljno spajanje i računanje nad Brightwater podacima pripada kasnijim oblastima.

Neke vrednosti `NULL` imaju posebno značenje samo u ovom skupu podataka: prema Brightwater materijalima, `orders.customer_id IS NULL` označava kupovinu bez korisničkog naloga, a `orders.store_id IS NULL` označava porudžbinu preko interneta. To nisu opšta značenja SQL vrednosti `NULL`; za drugi skup podataka značenje određuju njegova šema i poslovna pravila.

Isto važi za poslovne iznose. Kada kurs definiše prihod preko stavki, polazna računica koristi količinu, cenu zabeleženu na stavci i popust, a porudžbine sa statusom `Cancelled` se isključuju. To je definicija iz Brightwater nastavnog konteksta, ne univerzalna računovodstvena definicija prihoda. Pre pravljenja izveštaja uvek proveri šta se računa, koji statusi ulaze i koju cenu treba koristiti; trenutna cena iz kataloga ne mora biti cena naplaćena prilikom porudžbine.

## 3. Izbor baze i bezbedan način rada

PostgreSQL klaster može sadržati više baza. Parametar `-p 5433` bira kursni PostgreSQL 19 klaster; zatim ime baze određuje nad kojim podacima radiš. Zato prvo pročitaj komandu i potvrdi bazu, pa tek onda izvrši upit.

| Baza                              | Namena u kursu                                           | Pravilo rada                                                                                                                                  |
| --------------------------------- | -------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `brightwater_postgresql_practice` | Nova Brightwater etapa i čitanje pripremljenih podataka. | Koristi za povezivanje i pregled; nemoj ponovo primenjivati šemu ili pokretati uvoznik nad već pripremljenom bazom.                           |
| `chinook_postgresql_practice`     | Prethodna Chinook etapa i njeni primeri.                 | Sačuvaj podatke i šemu; koristi je samo prema uputstvu konkretne lekcije.                                                                     |
| `sql_learning`                    | Samostalne i izolovane SQL vežbe.                        | Koristi je kada README lekcije kaže da su dozvoljene izmene; za kreiranje ili brisanje baze koristi samo namensku probnu bazu iz tog zadatka. |

`brightwater_postgresql_practice` je postojeća radna kopija, a ne prazno okruženje za vežbanje `CREATE TABLE`, ponovni uvoz ili `DROP DATABASE`. Nemoj ponovo pokretati `schema.sql` ili `import_data.py` nad njom: uvoznik je namenjen praznoj novoj bazi i odbija da upisuje u već popunjene tabele. Vežbe koje menjaju šemu ili podatke rade se samo nad jasno izdvojenom probnom bazom prema uputstvu lekcije; nikada ne usmeravaj takvu vežbu ka Brightwater, Chinook ili bazi aplikacije.

Originalna SQLite Brightwater baza iz kursnih resursa ostaje neizmenljiva referenca, a radna kopija SQLite-a i PostgreSQL Brightwater kopija su odvojena okruženja. Ne pretpostavljaj da izmena u jednom sistemu automatski menja drugi. Pravila za PostgreSQL vezu, šemu, tipove i uvoz detaljno su u [README-u baze](../brightwater/README.md); opšti PostgreSQL i `psql` pojmovi obrađeni su u [oblasti 00](../00_intro/README.md) i [oblasti 01](../01_some_basic_sql_commands/README.md).

## 4. Kako rešavamo Brightwater poslovno pitanje

Pre nego što napišeš SQL, pretvori poslovni zahtev u proverljivo pitanje. Prvo definiši šta treba da predstavlja jedan izlazni red, zatim pronađi izvor podataka, proveri veze i filtere, izračunaj traženu meru i tek onda protumači rezultat.

| Korak                  | Pitanje koje postavljaš                                                  | Primer razmišljanja                                                                       |
| ---------------------- | ------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------- |
| 1. Razumevanje zahteva | Šta se traži, za koji period i uz koje izuzetke?                         | Da li su otkazane porudžbine uključene u traženi pokazatelj?                              |
| 2. Značenje reda       | Da li jedan rezultat predstavlja proizvod, porudžbinu, stavku ili kupca? | Ako je rezultat na nivou stavke, isti `order_id` može biti prisutan više puta.            |
| 3. Izbor izvora        | Koja tabela sadrži meru, a koje tabele daju opisne podatke?              | Cena naplaćena na stavci može se razlikovati od cene u katalogu.                          |
| 4. Provera šeme        | Koji su stvarni nazivi kolona, tipovi i veze?                            | Proveri `products` i `order_items`, umesto da nagađaš nazive iz Chinook-a.                |
| 5. Pisanje i provera   | Da li upit vraća očekivan broj i vrstu redova?                           | Uporedi manji uzorak sa redovima u izvornim tabelama.                                     |
| 6. Tumačenje           | Da li rezultat zaista odgovara poslovnoj definiciji?                     | Ispravan SQL može i dalje dati pogrešan poslovni odgovor ako je mera pogrešno definisana. |

SQLite kursni materijali sadrže postupke kroz DB Browser i SQLite CLI, ali u PostgreSQL stazi koristimo PostgreSQL alate. `psql` meta-komande kao `\dt` obrađuje `psql`, dok se `SELECT` šalje PostgreSQL serveru; te razlike su već obrađene u oblasti 01 i ovde ih ne ponavljamo. SQL skripte iz kursa pregledaj pre izvršavanja i pokreći pojedinačan upit, a ne ceo fajl naslepo; neke kasnije vežbe namerno menjaju podatke ili šemu.

## 5. Bezbedan prvi pregled podataka

Nakon što se povežeš sa Brightwater bazom prema odgovarajućoj lekciji, ovaj read-only upit može poslužiti kao jednostavna provera da li je dostupna očekivana tabela:

```sql
SELECT COUNT(*) AS product_count
FROM public.products;
```

Pripremljena PostgreSQL kopija sadrži 60 redova u `products`, prema [README-u baze](../brightwater/README.md). Ako dobiješ drugi broj, prvo proveri `current_database()`, šemu i da li je radna kopija menjana; nemoj pokušavati da „popraviš“ rezultat ponovnim uvozom podataka. Ovaj upit čita redove i ne menja bazu.

Za nekoliko konkretnih redova možeš upotrebiti:

```sql
SELECT product_id, sku, unit_price
FROM public.products
ORDER BY product_id
LIMIT 5;
```

`ORDER BY product_id` čini uzorak ponovljivim, a `LIMIT 5` ograničava broj prikazanih redova. Kolone su iz PostgreSQL Brightwater šeme; ne menjaj `sku` u `product_name` samo zato što je takva kolona prikazana u nekom drugom nastavnom izvoru. U ovoj lekciji koristimo upite samo za čitanje; povezivanje, detaljan pregled šeme i rad sa zasebnom probnom bazom obrađuju se u narednim lekcijama oblasti 07.

## 6. Veza sa ranijim znanjem i narednim oblastima

Oblasti 02–06 dale su nam prenosive osnove za upite, filtre, tipove, operatore, spajanja i agregate. U Brightwater delu iste ideje rešavaće poslovna pitanja iz druge šeme. Najvažnije je sačuvati razliku između SQL pravila, PostgreSQL specifičnosti i pravila koja važe samo za Brightwater podatke.

PostgreSQL Brightwater šema koristi, između ostalog, `date` za datume, `numeric` za iznose, `boolean` za vrednosti istinitosti i `jsonb` za strukturisane atribute. To se razlikuje od načina na koji su neke vrednosti predstavljene u SQLite izvoru; `numeric` i `jsonb` nisu samo druga imena za neograničen tekst ili približan broj. Detalje tipova uvodićemo u lekciji u kojoj oni utiču na konkretan upit, a pregled šeme i veza nalazi se u [Brightwater vodiču](../brightwater/brightwater_schema_relationships_and_table_creation_order.md).

Ova oblast najpre povezuje novu bazu sa već obrađenim PostgreSQL uvodom, zatim prelazi na povezivanje, pregled šeme i bezbedno kreiranje izolovane probne baze. Posle nje slede upiti nad Brightwater podacima, spajanja i sumiranje, promene šeme i podataka, savremene PostgreSQL mogućnosti, administracija i završni projekat; celokupni redosled nalazi se u [mapi PostgreSQL kursa](../README.md).

## 7. Veza sa SQLAlchemy 2.0

Polazna [SQLite teorija](../../sqlite_for_beginners/07_course_updates_intro/01_welcome_to_updated_course.md) i [SQLite SQL vežbe oblasti 07](../../sqlite_for_beginners/playground/sql/07_course_updates_intro/) služe kao izvor teme i primera, ali pripadaju SQLite okruženju. SQLite primer [01_welcome_to_updated_course.py](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/07_course_updates_intro/01_welcome_to_updated_course.py) koristi `engine.connect()`, `text()` i `connection.scalar()` da izvrši `SELECT COUNT(*) FROM products`. To je read-only SQLAlchemy Core primer, a ne ORM upit: ne koristi mapirane modele, `Session` ili relacije objekata. Ime foldera `sqlalchemy_brightwater` zato ne znači da je svaka vežba u njemu ORM.

SQL izraz za brojanje proizvoda može biti prenosiv, ali `engine` iz tog Python paketa povezuje se sa SQLite bazom. Za PostgreSQL je potreban PostgreSQL dijalekat, odgovarajući driver i engine podešen na `brightwater_postgresql_practice`; postojeće SQLite engine ili modele ne treba kopirati kao da su već PostgreSQL konfiguracija. Upareni read-only Core primer nalazi se u [PostgreSQL Brightwater SQLAlchemy paketu](../sqlalchemy_postgresql_brightwater/README.md), gde je engine zasebno podešen na PostgreSQL 19, port `5433` i postojeću bazu.
