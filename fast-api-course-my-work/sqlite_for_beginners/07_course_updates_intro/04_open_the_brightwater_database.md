# 04 — Upoznavanje Brightwater baze

## Cilj lekcije

Pre nego što odgovaramo na poslovna pitanja, moramo razumeti **koji podaci postoje, šta predstavlja jedan red i kako su tabele povezane**. U ovoj lekciji istražujemo Brightwater pomoću SQLite CLI-ja u VS Code-u, umesto grafičkog DB Browser-a iz videa.

Na kraju povezujemo pregled baze sa novim [SQLAlchemy 2.0 paketom](../sqlalchemy_brightwater/README.md).

Prethodna lekcija: [Priprema SQLite alata](./03_set_up_sqlite.md).

Sledeća lekcija: [Pregled DB Browser-a](./05_tour_of_DB_browser_for_SQlite.md), čije ćemo postupke prilagoditi radu u VS Code-u.

---

## 1. Kontekst podataka

Brightwater Home je izmišljena kompanija koja prodaje proizvode za domaćinstvo kroz prodavnice, internet i telefon. U priloženim podacima datumi porudžbina idu od **2025-01-01** do **2026-10-31**, a cene su izražene u američkim dolarima.

Datumi su u ovoj bazi uglavnom tekst u obliku `YYYY-MM-DD`. To je dogovor o sadržaju ovih kolona, ne poseban SQLite storage class za datume. Ako datum prati drugi format ili uključi vreme i vremensku zonu, njegovo poređenje i obradu treba proveriti posebno.

[Vodič kroz skup podataka](<./SQLite_course_lesson_files/1 Guides/Brightwater_dataset_guide.pdf>) opisuje tabele i poslovna pravila. Ipak, pre oslanjanja na njih proveri šemu i podatke konkretne kopije: podaci se kasnije mogu promeniti.

---

## 2. Osam tabela i značenje jednog reda

| Tabela        | Jedan red predstavlja      | Broj u početnoj bazi |
| ------------- | -------------------------- | -------------------: |
| `stores`      | Jednu prodavnicu           |                    6 |
| `employees`   | Jednog zaposlenog          |                   41 |
| `categories`  | Jednu kategoriju proizvoda |                   14 |
| `suppliers`   | Jednog dobavljača          |                    6 |
| `products`    | Jedan proizvod u katalogu  |                   60 |
| `customers`   | Jednog registrovanog kupca |                  500 |
| `orders`      | Jednu porudžbinu           |                 3413 |
| `order_items` | Jednu stavku porudžbine    |                 6826 |

Ovi brojevi opisuju **početnu verziju**. Radna kopija može u budućnosti sadržati drugačiji broj redova; tada rezultat upita ima prednost nad ovom tabelom.

### Razlika između porudžbine i stavke

Red u `orders` predstavlja porudžbinu, dok `order_items` predstavlja njene pojedinačne stavke. Jedna porudžbina može imati više stavki i njihova `quantity` može biti veća od jedan. Zato:

- broj porudžbina nije isto što i broj stavki;
- broj stavki nije isto što i ukupan broj kupljenih jedinica;
- `COUNT(*)` posle spajanja porudžbina i stavki broji **redove spojenog rezultata**, ne automatski porudžbine.

Ove razlike važne su pri pravljenju izveštaja, pre nego što uopšte napišemo agregatni upit.

---

## 3. Kako su tabele povezane?

```text
customers ──< orders ──< order_items >── products >── categories
                 │                           └───────> suppliers
                 └──> stores <── employees

categories.parent_id ──> categories.category_id
employees.manager_id ──> employees.employee_id
```

Strelice prikazuju smer veze, a ne gotov SQL upit.

| Povezivanje                                     | Značenje i važan detalj                                                        |
| ----------------------------------------------- | ------------------------------------------------------------------------------ |
| `orders.customer_id → customers.customer_id`    | Kupac može imati više porudžbina; `customer_id` u porudžbini može biti `NULL`. |
| `orders.store_id → stores.store_id`             | Porudžbina može imati prodavnicu; `store_id` je opcion.                        |
| `order_items.order_id → orders.order_id`        | Jedna porudžbina može imati više stavki.                                       |
| `order_items.product_id → products.product_id`  | Svaka stavka pokazuje na proizvod; proizvod može učestvovati u više stavki.    |
| `products.category_id → categories.category_id` | Proizvod ima obaveznu kategoriju.                                              |
| `products.supplier_id → suppliers.supplier_id`  | Dobavljač je u šemi opcion.                                                    |
| `employees.store_id → stores.store_id`          | Zaposleni može biti povezan sa prodavnicom; vrednost je opciona.               |
| `employees.manager_id → employees.employee_id`  | Zaposleni može imati rukovodioca koji je takođe zaposleni.                     |
| `categories.parent_id → categories.category_id` | Kategorija može pripadati nadređenoj kategoriji.                               |

**Primarni ključ** razlikuje red u tabeli. **Strani ključ** opisuje vezu sa drugim redom, ali njegova provera u SQLite-u zavisi i od podešavanja `PRAGMA foreign_keys` na konekciji. Ako je strani ključ opcion, `NULL` ne pokazuje ni na jedan roditeljski red.

U `order_items` primarni ključ je **kombinacija** `(order_id, line_no)`: isti `order_id` može se ponoviti za više stavki, ali isti par u jednoj tabeli ne može identifikovati dve različite stavke.

---

## 4. Nedostajuće i raznolike vrednosti

Podaci su namerno pripremljeni tako da podsećaju na stvarne analitičke zadatke:

- Neki kupci nemaju email ili nivo lojalnosti; telefonski brojevi nisu svi u istom formatu.
- `orders.customer_id` je `NULL` za kupovine bez registrovanog naloga, prema vodiču. Time se **ne tvrdi da kupac fizički ne postoji**, već da nema povezani zapis o registrovanom kupcu.
- `orders.store_id` je `NULL` za internet porudžbine prema pravilima skupa podataka.
- Kvadratura prodavnice u Čikagu nije zabeležena: `sq_ft` je `NULL`.
- Dva proizvoda nemaju stavku prodaje u početnim podacima.
- Cena u katalogu može se razlikovati od cene u istorijskoj stavci porudžbine.

`NULL` nije isto što i nula, prazan string `''` ili tekst `'NULL'`. U pojedinim kolonama ima konkretnije poslovno značenje koje određuje šema i dokumentacija; za proveru koristimo `IS NULL`, ne `= NULL`.

Kolona `products.attributes` sadrži dodatne podatke, kao što su materijal i veličina, zapisane kao JSON **tekst**. JSON ćemo detaljno raditi kasnije; sama činjenica da je tekst u koloni ne znači da svaka proizvoljna vrednost mora biti ispravan JSON.

---

## 5. Otvori radnu bazu u VS Code terminalu

Iz korena repozitorijuma, u **Bash** promptu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U otvorenom **SQLite CLI** promptu:

```text
.databases
.tables
.mode table
.nullvalue [NULL]
```

- `.databases` pokazuje priključene baze i njihove putanje.
- `.tables` navodi tabele dostupne u trenutnoj konekciji.
- `.mode table` podešava tabelarni prikaz rezultata u CLI-ju.
- `.nullvalue [NULL]` podešava oznaku za prikaz `NULL`, tako da je ne pomešaš sa praznim tekstom.

Ove dot-komande pripadaju SQLite CLI-ju, nisu SQL i ne završavaju se tačka-zarezom. Podešavaju ili prikazuju stanje klijenta; ne menjaju podatke u bazi. Drugi alati mogu imati drugačiji prikaz i drugačije komande.

`-readonly` štiti otvorenu glavnu bazu ove konekcije. Ne štiti automatski druge programe ni zasebno priključene baze. Originalni materijali ostaju netaknuti; radnu bazu menjamo samo uz prethodni dogovor.

---

## 6. Pregled šeme i podataka

U istom SQLite CLI promptu:

```text
.schema stores
.schema customers
```

`.schema` prikazuje SQL definiciju objekata čije ime odgovara zadatom obrascu. Definicija `stores` pokazuje kolone i njihova pravila. Ako želiš strukturiran pregled kolona, koristi SQL:

```sql
PRAGMA table_info(stores);
```

`PRAGMA table_info` prikazuje, između ostalog, naziv, deklarisani tip, `NOT NULL`, podrazumevanu vrednost i mesto u primarnom ključu. Za strane ključeve koristi `PRAGMA foreign_key_list(orders);`; `.schema` može pokazati i druga ograničenja.

Pregled prodavnica:

```sql
SELECT store_id, store_name, city, state, sq_ft
FROM stores
ORDER BY store_id;
```

U početnoj kopiji prikazuje se šest redova; Chicago ima `sq_ft` kao `[NULL]` ako si podesio `.nullvalue`. `SELECT * FROM stores;` takođe prikazuje sve kolone, ali pri radu sa većim tabelama često je preglednije eksplicitno izabrati samo potrebne.

### Ista tabela kao roditelj i dete: kategorije

```sql
SELECT category_id, category_name, parent_id
FROM categories
WHERE category_id IN (1, 6)
ORDER BY category_id;
```

| category_id | category_name | parent_id |
| ----------: | ------------- | --------: |
|           1 | Kitchen       |    `NULL` |
|           6 | Cookware      |         1 |

`Kitchen` nema navedenu roditeljsku kategoriju, dok `Cookware` pokazuje na red sa ID-jem 1. Za prikaz naziva roditelja u istom rezultatu kasnije ćemo koristiti samospajanje (_self join_). Odsustvo roditelja u ovom primeru ne znači da `NULL` u svakoj tabeli ima isto značenje.

### Pregled dobavljača

```sql
SELECT supplier_name, country
FROM suppliers
ORDER BY supplier_id;
```

Početna baza navodi dobavljače iz **USA, Portugal, Mexico, Denmark, Indonesia i Vietnam**. Ako u drugom skupu podataka postoji više dobavljača iz iste države, ovakav upit može ponoviti državu; za jedinstvene države koristi `SELECT DISTINCT country FROM suppliers ORDER BY country;`.

---

## 7. Čitanje rezultata i česte greške

### Pogrešan naziv tabele

Ako napišeš `SELECT * FROM store;`, dobićeš grešku `no such table: store`: stvarni naziv je `stores`. Proveri ga pomoću `.tables` ili `.schema`, umesto da nagađaš.

Pri tome „tačan naziv“ ne znači da SQLite za uobičajene ASCII identifikatore razlikuje velika i mala slova: `stores` i `STORES` mogu se odnositi na istu tabelu. Jednina `store` i množina `stores` ipak nisu ista imena. Nemoj pretpostavljati isto ponašanje za sva Unicode slova ili druge DBMS-ove.

### Nedostaje tačka-zarez

Ako SQL naredbu uneseš bez `;` i pritisneš Enter, CLI može prikazati nastavak prompta i čekati ostatak naredbe. Dodaj `;` da je završiš. Ako su navodnici ili zagrade ostali otvoreni, samo tačka-zarez možda nije dovoljan: najpre ispravi ili prekini nepotpun unos.

### Prazan rezultat nije isto što i greška

Upit može biti ispravan, ali ne pronaći redove. Poruka `no such table` je greška; nula rezultata pri ispravnom uslovu nije sama po sebi greška. Isto tako, vizuelno prazna vrednost ne mora biti prazan string: pomoću `.nullvalue` i `IS NULL` proveri da li je u pitanju `NULL`.

Za izlaz iz CLI-ja koristi `.quit`.

---

## 8. Provera razumevanja

1. **Da li je `order_items` isto što i `orders`?** Ne. Jedan red je stavka, a drugi porudžbina; jedna porudžbina može imati više stavki.
2. **Šta radi `.schema customers`?** Prikazuje SQL definiciju objekata koji odgovaraju obrascu `customers`; nije SQL naredba.
3. **Šta znači `parent_id = 1` za `Cookware`?** Ta kategorija pokazuje na kategoriju čiji je `category_id` 1, u početnim podacima `Kitchen`.
4. **Zašto `COUNT(*)` nad spojenim redovima nije uvek broj porudžbina?** Spajanje sa više stavki može ponoviti jednu porudžbinu u rezultatu.
5. **Da li `NULL` u `customer_id` znači broj nula?** Ne. U ovim podacima označava da porudžbina nema povezan nalog registrovanog kupca.
6. **Da li `.mode table` menja bazu?** Ne. Menja samo prikaz rezultata u toj CLI sesiji.

---

## 9. Vežbe

Sve primere radi nad Brightwater radnom kopijom otvorenom **read-only**:

1. Prikaži tabele, zatim pogledaj `.schema customers` i `PRAGMA table_info(customers);`. Koje kolone nisu deklarisane kao obavezne?
2. Prikaži dobavljače i države. Pokušaj samostalno da napišeš poseban upit za jedinstvene države.
3. Prikaži kategorije sa `parent_id IS NULL`, a zatim kategorije sa `parent_id IS NOT NULL`. Šta nam te vrednosti govore o hijerarhiji?
4. Pronađi sve prodavnice čija je `sq_ft IS NULL`. Proveri zašto uslov `sq_ft = NULL` nije odgovarajući.
5. Prebroj redove u `orders` i `order_items`. Objasni zašto dobijeni brojevi mere različite stvari.
6. Prikaži dva proizvoda po `product_id`, uključujući `attributes`. Objasni razliku između JSON teksta i zasebne tabele.

Nemoj pokretati nastavne skripte za izmenu šeme ili podataka tokom ovih vežbi.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [04_open_the_brightwater_database.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/04_open_the_brightwater_database.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Izmeni upit tako da najpre prikaže prodavnice po državi i gradu, a zatim kategorije bez roditelja. Razlikuj ORM relaciju od stranog ključa.

Za Python vežbe kreiran je paket [sqlalchemy_brightwater](../sqlalchemy_brightwater/README.md), po uzoru na Chinook paket. On mapira osam postojećih tabela, njihove strane ključeve i veze; `SessionLocal` podrazumevano otvara Brightwater radnu kopiju read-only.

Iz korena repozitorijuma, u **Bash-u**:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U Python promptu prikaži prodavnice:

```python
from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Store

with SessionLocal() as session:
    statement = select(Store.store_name, Store.city, Store.state).order_by(Store.store_id)
    for store_name, city, state in session.execute(statement):
        print(store_name, city, state)
```

`Store` mapira tabelu `stores`; `Store.store_name` predstavlja njenu kolonu u SQLAlchemy izrazu. `select()` gradi upit, `SessionLocal()` otvara ORM sesiju, a `session.execute()` izvršava upit. Očekuje se šest prodavnica početne baze.

### Opciona samoreferencijalna veza

U istom Python promptu:

```python
from sqlalchemy_brightwater.models import Category

with SessionLocal() as session:
    category = session.scalars(
        select(Category).where(Category.category_name == "Cookware")
    ).one()
    print(category.category_name, category.parent.category_name if category.parent else None)
```

U početnoj bazi ispis je `Cookware Kitchen`. `category.parent` je ORM veza sa drugim objektom **iste** klase `Category`. Roditelj može biti `None`, pa to proveravamo. Pristup vezi može pokrenuti dodatni SQL upit; zato je koristimo dok je sesija otvorena. `one()` zahteva tačno jedan rezultat i prijaviće grešku ako ga nema ili ih ima više.

Modeli opisuju postojeću šemu; njihov import ne stvara bazu niti migrira tabele. Datumi i `attributes` mapirani su kao tekst, a cene kao `float` zato što su u izvornoj šemi `TEXT` i `REAL`; `REAL` ne garantuje tačne decimalne novčane proračune. Detalji, primeri i testovi nalaze se u [README-u paketa](../sqlalchemy_brightwater/README.md).

Na kraju izađi iz Python prompta sa `exit()`.
