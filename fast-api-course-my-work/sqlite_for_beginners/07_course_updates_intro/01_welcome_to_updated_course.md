# 01 — Dobrodošlica u ažurirani SQLite kurs

## Cilj lekcije

Ova lekcija predstavlja ažurirani deo istog kursa: upoznajemo novu nastavnu bazu, način na koji će biti organizovani zadaci i oblasti koje nas očekuju. Već poznate SQL pojmove ponovićemo na novim primerima, a zatim ih postepeno proširivati.

Ne moraš ponovo učiti sve od početka: znanje stečeno na **Chinook** bazi ostaje primenljivo. Menjaju se podaci i poslovni kontekst, dok osnovne ideje o tabelama, kolonama, ključevima, upitima i vezama ostaju iste.

Sledeća lekcija: [Šta je SQLite i gde se koristi](./02_what_sqlite_is_and_where_it_is_used.md).

---

## 1. Nova priča: Brightwater Home

U ažuriranom kursu radiš sa izmišljenom kompanijom **Brightwater Home**, prodavcem proizvoda za domaćinstvo. Kompanija ima šest prodavnica u SAD-u i prodaje i preko interneta i telefona. Posmatraj sebe kao člana tima koji iz baze priprema odgovore na poslovna pitanja.

Na primer:

- rukovodilac prodavnice želi pregled prodaje;
- tim želi da uporedi prodajne kanale;
- marketing želi podatke koji pomažu pri planiranju programa lojalnosti.

Ovo nisu samo vežbe sintakse. Važan je ceo tok razmišljanja:

1. **Razumi pitanje:** šta zaista treba prikazati i za koji period?
2. **Pronađi podatke:** koje tabele i kolone sadrže potrebne informacije?
3. **Proveri veze i pravila:** šta predstavlja jedan red i koje zapise treba uključiti?
4. **Napiši upit** i proveri rezultat na manjem, razumljivom primeru.
5. **Protumači rezultat:** odgovara li stvarno na postavljeno pitanje?

U videima članovi izmišljenog tima daju zahteve i objašnjavaju postupak. Materijali navode da su kompanija, ljudi i kontakt podaci izmišljeni.

---

### Chinook i Brightwater: isti SQL, drugačiji kontekst

| Koncept                      | Chinook                        | Brightwater                         |
| ---------------------------- | ------------------------------ | ----------------------------------- |
| Proizvod ili stavka kataloga | Numera u `tracks`              | Proizvod u `products`               |
| Kupac                        | Red u `customers`              | Red u `customers`                   |
| Poslovni dokument            | Faktura u `invoices`           | Porudžbina u `orders`               |
| Pojedinačna stavka           | Red u `invoice_items`          | Red u `order_items`                 |
| Povezivanje podataka         | Na primer, `tracks` i `albums` | Na primer, `orders` i `order_items` |

Ovo je poređenje **uloga u modelu**, ne tvrdnja da su tabele i kolone u dve baze identične. Pre pisanja upita uvek proveri šemu konkretne baze.

---

## 2. Sa čime ćemo raditi

| Pojam                 | Uloga                                                                                     |
| --------------------- | ----------------------------------------------------------------------------------------- |
| SQLite                | Biblioteka koja izvršava SQL i upravlja SQLite bazom.                                     |
| `brightwater.db`      | Fajl sa podacima i šemom nastavne baze.                                                   |
| `sqlite3`             | SQLite komandni alat kojim otvaramo bazu, izvršavamo SQL i koristimo dot-komande.         |
| VS Code               | Editor za lekcije i `.sql` fajlove; njegov integrisani terminal može pokrenuti `sqlite3`. |
| DB Browser for SQLite | Grafički alat koji predavač koristi za pregled baze i upite.                              |

**Naš dogovor:** radimo u VS Code-u i njegovom terminalu, kao i do sada. DB Browser nije neophodan za naše beleške i vežbe: kada video pokaže grafički postupak, prevešćemo ga u odgovarajući rad sa SQL-om i SQLite CLI-jem. Neke radnje grafičkog alata nemaju doslovno istu komandu; važno je razumeti šta se postiže, ne samo koji je taster pritisnut.

U editoru možeš pripremiti upit, a u terminalu otvoriti odgovarajuću bazu i izvršiti ga. `.tables` i `.schema` su komande **SQLite CLI-ja**, dok su `SELECT` i `PRAGMA` SQL naredbe koje obrađuje SQLite.

---

## 3. Pregled priloženog materijala

Materijal se nalazi u folderu [SQLite_course_lesson_files](./SQLite_course_lesson_files/). Ne moraš ga ponovo preuzimati ili premeštati samo zato što video koristi drugačiju organizaciju foldera.

| Materijal                                                                            | Namena                                                            |
| ------------------------------------------------------------------------------------ | ----------------------------------------------------------------- |
| [`READ ME FIRST.txt`](<./SQLite_course_lesson_files/READ ME FIRST.txt>)              | Autorovo uputstvo o fajlovima i organizaciji kursa.               |
| [`1 Guides`](<./SQLite_course_lesson_files/1 Guides/>)                               | Vodič kroz Brightwater podatke i dodatna uputstva za okruženja.   |
| [`2 SQL from each lesson`](<./SQLite_course_lesson_files/2 SQL from each lesson/>)   | Upiti i komande grupisani po lekcijama i oblastima.               |
| [`3 Projects and capstone`](<./SQLite_course_lesson_files/3 Projects and capstone/>) | Opisi projekata, završnog zadatka i predložak za predaju.         |
| [`4 Exercise answers`](<./SQLite_course_lesson_files/4 Exercise answers/>)           | Rešenja vežbi; pogledaj ih nakon samostalnog pokušaja.            |
| [`brightwater.db`](./SQLite_course_lesson_files/brightwater.db)                      | Osnovna nastavna baza za većinu lekcija.                          |
| [`archive.db`](./SQLite_course_lesson_files/archive.db)                              | Arhivski podaci za kasniji rad sa više baza.                      |
| [`brightwater_load_test.db`](./SQLite_course_lesson_files/brightwater_load_test.db)  | Baza sa namerno narušenim vezama, za kasniju proveru integriteta. |
| [`brightwater_damaged.db`](./SQLite_course_lesson_files/brightwater_damaged.db)      | Namerno oštećena baza za lekciju o oporavku.                      |
| CSV i dodatni SQL fajlovi                                                            | Ulazni podaci, izveštaji, okidači i migracije za kasnije lekcije. |

[Vodič kroz skup podataka](<./SQLite_course_lesson_files/1 Guides/Brightwater_dataset_guide.pdf>) opisuje tabele, veze i poslovna pravila. To je dobar početni orijentir, ali za stvarni upit proveri i šemu baze.

Autorovo uputstvo koristi Windows putanje, Command Prompt i DB Browser. Kod nas putanje polaze od korena repozitorijuma, a koristimo Linux/WSL terminal u VS Code-u. Zato komande iz videa ne treba slepo prepisivati ako se razlikuju putanje, operativni sistem ili alat.

**Važno:** pojedini nastavni `.sql` fajlovi sadrže namerne greške, a neki menjaju ili brišu podatke i strukturu. Pregledaj sadržaj i svrhu skripte pre izvršavanja; ne pokreći celu skriptu nad nastavnom bazom samo zato što ima ekstenziju `.sql`.

---

## 4. Bezbedan rad sa bazama

Originalne nastavne fajlove, uključujući **Chinook** i **Brightwater**, čuvamo kao referencu. Za čitanje postojeće baze koristimo read-only konekciju; vežbe koje menjaju podatke ili šemu radićemo kasnije u zasebnoj probnoj bazi, uz prethodni dogovor i odgovarajuću rezervnu kopiju.

Iz korena repozitorijuma možeš otvoriti Brightwater radnu kopiju samo za čitanje:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

`-readonly` onemogućava izmene te baze kroz otvorenu CLI konekciju. Koristi stvarnu postojeću putanju i proveri poruke o grešci; ne pretpostavljaj da je otvorena prava baza ako se upit ne izvršava.

U SQLite promptu:

```sql
.tables
.schema products
PRAGMA table_info(products);
```

Prve dve komande pripadaju CLI-ju; treća prikazuje informacije o kolonama. Izlaz iz CLI-ja je `.quit`.

**Napomena o kopijama:** običan rad sa bazom može uključivati prateće WAL/journal fajlove i aktivne konekcije. Ne treba nasumično kopirati, prepisivati ili resetovati bazu koja se koristi; način bezbednog pravljenja radne kopije i vraćanja podataka obradićemo u odgovarajućoj lekciji. SQLite ekstenzija u VS Code-u nije automatski read-only samo zato što je otvorena u editoru: proveri način povezivanja ili koristi navedeni CLI.

---

## 5. Kratak pregled Brightwater baze

Priložena baza ima osam glavnih tabela:

| Tabela        | Šta predstavlja jedan red   |
| ------------- | --------------------------- |
| `stores`      | Jednu prodavnicu.           |
| `employees`   | Jednog zaposlenog.          |
| `categories`  | Jednu kategoriju proizvoda. |
| `suppliers`   | Jednog dobavljača.          |
| `products`    | Jedan proizvod.             |
| `customers`   | Jednog registrovanog kupca. |
| `orders`      | Jednu porudžbinu.           |
| `order_items` | Jednu stavku porudžbine.    |

U priloženom vodiču opisane su, između ostalog, veze kupca i porudžbina, porudžbine i njenih stavki, kao i proizvoda i stavki. Na primer:

```text
customers  1 ─── N  orders  1 ─── N  order_items  N ─── 1  products
```

Jedna porudžbina može imati više stavki; svaka stavka pokazuje na proizvod. U `order_items` kombinacija `order_id` i `line_no` čini **složeni primarni ključ**: zajedno identifikuju stavku. Ne očekujemo da samo `order_id` bude jedinstven u toj tabeli.

---

### Zašto je važno znati šta predstavlja red?

Ako spojiš `orders` sa `order_items`, jedna porudžbina može se pojaviti u više redova rezultata — po jednom za svaku njenu stavku. Zato `COUNT(*)` posle takvog spajanja broji redove rezultata, a ne nužno različite porudžbine. Zavisno od pitanja može biti potrebno brojanje različitih ID-jeva ili drugačiji upit. Ovu razliku detaljnije ćemo vežbati kada dođemo do spajanja i agregacija.

---

### Nedostajući podaci i poslovno značenje

Vodič navodi da `orders.customer_id IS NULL` označava kupovinu bez naloga, a `orders.store_id IS NULL` porudžbinu preko interneta. To su **pravila ovog skupa podataka**, ne opšta značenja `NULL` u svim bazama. `NULL` nije tekst `'NULL'` niti broj nula; za njegovu proveru koristimo `IS NULL`, ne `= NULL`.

Vodič prihode za kurs definiše preko stavki:

```text
quantity × unit_price × (1 − discount)
```

Pritom se isključuju porudžbine sa statusom `Cancelled`. Cena u `order_items` je cena plaćena u trenutku kupovine, dok je `products.unit_price` cena u katalogu: te dve kolone ne treba automatski zamenjivati. Ovo je **definicija u materijalu**, a ne univerzalna računovodstvena definicija prihoda; za druge izveštaje prvo razjasni tretman povrata, poreza i ostalih poslovnih pravila.

---

## 6. Prvi poznati upiti na novoj bazi

U prethodno otvorenoj read-only Brightwater konekciji pokreni:

```sql
SELECT product_id, product_name, unit_price
FROM products
ORDER BY product_id
LIMIT 5;
```

`SELECT` bira kolone, `FROM` određuje tabelu, `ORDER BY` daje redosled, a `LIMIT` ograničava broj vraćenih redova. U priloženoj bazi ovaj upit prikazuje prvih pet proizvoda po ID-ju, počevši od proizvoda `Cast Iron Skillet 10in`. Bez `ORDER BY` ne treba se oslanjati na određeni redosled.

Zatim proveri broj redova:

```sql
SELECT COUNT(*) AS broj_proizvoda
FROM products;
```

U priloženom originalu rezultat je `60`. `COUNT(*)` broji **redove** i ne isključuje red samo zato što neka kolona sadrži `NULL`. Nasuprot tome, `COUNT(ime_kolone)` broji vrednosti te kolone koje nisu `NULL`.

Uporedi tri mere nad porudžbinama:

```sql
SELECT
    COUNT(*) AS sve_porudzbine,
    COUNT(customer_id) AS sa_kupcem,
    COUNT(*) - COUNT(customer_id) AS bez_naloga
FROM orders;
```

Na priloženom originalu rezultati su `3413`, `2941` i `472`. Poslednji broj meri redove sa `NULL` u `customer_id`, koje vodič opisuje kao kupovine bez naloga. Rezultati se mogu razlikovati ako kasnije radiš na izmenjenoj kopiji. Upiti čitaju podatke; ne menjaju bazu.

---

## 7. Šta nas čeka u ažuriranom kursu

| Deo                        | Teme i veza sa dosadašnjim učenjem                                                                                       |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Postavljanje i upoznavanje | SQLite, alati, otvaranje i pregled nove baze.                                                                            |
| Čitanje podataka           | `SELECT`, filtriranje, sortiranje, tekst, brojevi i datumi — ponavljanje i produbljivanje oblasti 02.                    |
| Spajanje i sažimanje       | Ključevi, `JOIN`, agregacije, grupisanje, podupiti, CTE i skupovne operacije — nastavak znanja iz oblasti 05 i 06.       |
| Kreiranje i promene        | Tipovi, ograničenja, tabele, `INSERT`, `UPDATE`, `DELETE`, transakcije i izmene šeme — praktična nadogradnja oblasti 03. |
| Savremene mogućnosti       | Prozorske funkcije, JSON, full-text pretraga i indeksi.                                                                  |
| Održavanje baze            | Uvoz i izvoz, automatizacija, rezervne kopije, provere, migracije, zaključavanje i čišćenje podataka.                    |
| Završni rad                | Projekti i završni zadatak u dva dela, uz proveru znanja.                                                                |

Ovo je **mapa puta**, ne zahtev da već sada znaš napredne teme. Dostupnost nekih mogućnosti može zavisiti od verzije SQLite-a i načina na koji je izgrađen; proveravaćemo je u lekciji u kojoj nam zatreba. U kursu su najavljena i dva testa za samoprocenu.

SQLAlchemy 2.0 može pomoći da iste SQL ideje kasnije primeniš kroz Python modele i upite. Ipak, prvo treba razumeti SQL i šemu konkretne baze: Chinook modeli nisu automatski modeli za Brightwater, a ORM ne uklanja razlike između DBMS-ova.

---

## 8. Kako pratiti lekcije i učiti iz grešaka

Predavač najavljuje prikaz postupka, objašnjenje rezultata, namernu početničku grešku i kratku vežbu. Mi ćemo to koristiti ovako:

1. Pročitaj zadatak i pokušaj samostalno da opišeš očekivani rezultat.
2. Proveri tabelu i kolone, pa napiši upit u VS Code-u.
3. Izvršavaj primerene upite pojedinačno nad ispravnom bazom.
4. Ako dobiješ grešku, pročitaj poruku i uporedi nazive, sintaksu i kontekst izvršavanja.
5. Tek posle pokušaja pogledaj dato rešenje i objasni **zašto** radi.

Greška u nastavnom primeru može biti namerna. Nije svaki problem sintaksna greška: upit može uspešno da se izvrši, ali da broji stavke umesto porudžbina ili koristi pogrešnu cenu. Zato pored poruke o grešci proveravamo i **značenje rezultata**.

---

## 9. Provera razumevanja

1. **Da li je Brightwater zamena za SQLite ili za Chinook?**

   Brightwater je nova nastavna baza i poslovni scenario; SQLite ostaje DBMS. Chinook ostaje odvojena referentna baza za ranije vežbe.

2. **Da li moram da koristim DB Browser?**

   Ne. Video ga koristi, ali ovde radimo u VS Code-u i SQLite CLI-ju; grafičke postupke prilagođavamo.

3. **Da li `COUNT(*)` posle spajanja porudžbina i stavki uvek broji porudžbine?**

   Ne. Broji redove rezultata; porudžbina sa više stavki može se pojaviti više puta.

4. **Zašto je važno sačuvati originalnu bazu?**

   Da imamo pouzdan početni primer i mogućnost oporavka. Čitanje radimo read-only, a izmene na zasebnoj probnoj bazi.

5. **Da li `NULL` svuda znači kupovinu bez naloga?**

   Ne. To je značenje `NULL` u konkretnoj koloni `orders.customer_id` prema vodiču ovog skupa podataka.

6. **Zašto `NUMERIC` ili `REAL` i poslovna pravila nisu isto?**

   Tip ili klasa govore kako se vrednost obrađuje i čuva; poslovno pravilo određuje šta iznos znači i kako se računa. Posebno, `REAL` nije garancija tačne decimalne aritmetike. Pogledaj [lekciju o tipovima](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

## 10. Vežbe za uvod

Sve sledeće vežbe su za **čitanje**; koristi prethodno navedenu read-only konekciju.

**1. Otvori Brightwater i komandom `.tables` pronađi svih osam tabela. Koje se odnose na prodaju, a koje na katalog proizvoda?**

- Prodaja: `orders`, `order_items`
- Katalog proizvoda: `products`, `categories`, `suppliers`
- Ostale tabele: `customers`, `employees`, `shippers`
- Napomena: Tabele `customers` i `employees` se odnose na učesnike u poslovnom procesu, dok `shippers` sadrži informacije o dostavljačima.

**2. Pregledaj `.schema order_items` ili `PRAGMA table_info(order_items);`. Koje kolone zajedno čine primarni ključ?**

- `order_id` i `item_id` zajedno čine primarni ključ tabele `order_items`.

**3. Prikaži `product_name` i `unit_price` iz `products`, sortirano po nazivu, uz `LIMIT 10`. Šta bi se promenilo kada bi izostavio `ORDER BY`?**

```sql
SELECT product_name, unit_price
FROM products
ORDER BY product_name
LIMIT 10;
```

Bez `ORDER BY`, redosled rezultata nije garantovan i može se razlikovati između izvršavanja. U praksi, uvek je bolje eksplicitno navesti redosled kada je važan.

**4. Prikaži ukupan broj porudžbina i broj onih koje imaju `customer_id`. Objasni razliku bez pretpostavke da `COUNT(*)` preskače `NULL`.**

```sql
SELECT COUNT(*) AS total_orders,
       COUNT(customer_id) AS orders_with_customer
FROM orders;
```

Razlika je u tome što `COUNT(*)` broji sve redove, dok `COUNT(customer_id)` broji samo redove gde `customer_id` nije `NULL`. Na taj način možemo videti koliko porudžbina ima vezanog kupca, a koliko je bez naloga.

**5. U vodiču pronađi definiciju prihoda i objasni zašto cena sa stavke porudžbine može biti primerenija od trenutne cene iz kataloga.**

- Prihod se definiše kao proizvod količine i cene po stavci porudžbine, što odražava stvarnu transakciju u trenutku kupovine, dok trenutna cena iz kataloga može biti različita od one koja je važila u trenutku porudžbine. Na taj način se osigurava da se prihod pravilno evidentira prema stvarnim uslovima transakcije, a ne prema trenutnim cenama proizvoda.

- Ovo je posebno važno u analizi istorijskih podataka i finansijskom izveštavanju, gde je tačnost prihoda ključna za donošenje poslovnih odluka.

- Korišćenje cene sa stavke porudžbine omogućava precizno praćenje prihoda po transakcijama, bez obzira na promene cena u katalogu nakon što je porudžbina kreirana.

- Na taj način se obezbeđuje konzistentnost finansijskih izveštaja i smanjuje rizik od pogrešnog prikazivanja prihoda u analizi poslovnih performansi.

- Ova praksa takođe omogućava precizno praćenje profitabilnosti proizvoda i kampanja, jer se prihod vezuje za stvarne transakcije, a ne za trenutne cene u katalogu.

- Na taj način se smanjuje rizik od donošenja pogrešnih poslovnih odluka zasnovanih na netačnim ili zastarelim informacijama o prihodima.

**Za sada nije potrebno kreirati tabelu, menjati podatke ili izvršavati migracije. Pitanja i postupke za izmene obrađivaćemo kada stignemo do odgovarajuće lekcije.**

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [01_welcome_to_updated_course.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/01_welcome_to_updated_course.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pomoću `select()` i `func.count()` prebroj proizvode. Uporedi rezultat sa Core primerom koji koristi `text()`.

Isto poslovno pitanje iz uvodne lekcije možeš postaviti iz Python-a. Za početak koristimo **SQLAlchemy Core** i SQL tekst; pored toga postoje odvojeni [Brightwater](../sqlalchemy_brightwater/README.md) i [Chinook](../sqlalchemy_chinook/README.md) ORM modeli.

Najpre u Python promptu pripremi read-only `engine` prema [primeru iz lekcije 03](./03_set_up_sqlite.md#10-veza-sa-sqlalchemy-20). Zatim, dok si u istom Python promptu:

```python
from sqlalchemy import text

with engine.connect() as connection:
    count = connection.scalar(text("SELECT COUNT(*) FROM products"))
    print(count)
```

Na početnoj Brightwater kopiji rezultat je `60`, kao i u SQL primeru iz ove lekcije. `text()` predstavlja SQL naredbu, `connection.scalar()` vraća prvu kolonu prvog reda, a `with` po završetku vraća konekciju u pool. SQLAlchemy ovde ne menja značenje `COUNT(*)`: SQLite i dalje broji redove.

Kada završiš, pozovi `engine.dispose()` i izađi sa `exit()`. Povezivanje i ovaj `SELECT` ne kreiraju modele niti menjaju šemu ili podatke. Nastavićemo povezivanje poslovnih zahteva sa SQLAlchemy upitima u odgovarajućim lekcijama.

---
