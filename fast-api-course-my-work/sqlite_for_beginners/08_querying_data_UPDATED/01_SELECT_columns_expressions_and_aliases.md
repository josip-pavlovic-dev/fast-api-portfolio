# 01 — `SELECT`: kolone, izrazi i aliasi

## Cilj lekcije

Tim za nabavku želi da za svaki proizvod vidi prodajnu cenu, nabavnu cenu i njihovu razliku. Na tom zadatku ponavljamo `SELECT`, a zatim učimo kako da:

- izaberemo sve ili samo potrebne kolone;
- izračunamo novu vrednost u rezultatu;
- imenujemo tu vrednost pomoću aliasa;
- razumemo `ROUND`, deljenje i ograničenja novčanih proračuna;
- prepoznamo grešku u nazivu i povežemo SQL upit sa SQLAlchemy-jem 2.0.

Prethodno smo osnove čitanja podataka radili nad Chinook bazom u [lekciji o SELECT-u](../02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md). Ovde iste ideje primenjujemo na **Brightwater**.

Prethodna lekcija: [Kreiranje i brisanje baze](../07_course_updates_intro/06_create_and_delete_database.md).

Sledeća lekcija: [Filtriranje pomoću WHERE](./02_filtering_with_WHERE_AND_OR_and_brackets.md).

---

## 1. Priprema: radna baza samo za čitanje

U integrisanom WSL terminalu VS Code-a, iz korena repozitorijuma, u **Bash** promptu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U otvorenom SQLite CLI promptu:

```text
.databases
.mode table
.nullvalue [NULL]
```

Proveri da je otvorena Brightwater radna kopija. SQL naredbe u nastavku unose se u SQLite prompt i završavaju sa `;`. Dot-komande pripadaju CLI-ju i ne završavaju se tačka-zarezom.

Svi primeri u ovoj lekciji čitaju podatke. `-readonly` štiti glavnu bazu te konekcije od upisa; ne štiti druge programe ni zasebno priključene baze. Rezultati se odnose na **početnu radnu kopiju** i mogu se razlikovati ako je kopija kasnije namerno izmenjena.

---

## 2. `SELECT *`: sve kolone

```sql
SELECT *
FROM products;
```

`FROM products` bira izvor podataka, a `*` traži sve njegove kolone. U početnoj bazi tabela `products` ima **60 redova**. Ovaj upit sam po sebi ne menja ni tabelu ni njene podatke.

`SELECT *` je koristan za brz pregled nepoznate tabele, ali za konkretan zadatak je često bolje navesti potrebne kolone:

- rezultat je čitljiviji i ne prenose se nepotrebni podaci;
- ne zavisiš od neočekivanog dodavanja nove kolone pri obradi rezultata;
- smanjuješ mogućnost da prikažeš osetljive ili nepotrebne podatke.

Zvezdica znači **sve kolone**, ne „sve redove u tačno određenom redosledu“. Bez `ORDER BY` redosled nije garantovan. Kada spajaš tabele, `*` može uključiti kolone iz više izvora i ponovljena imena kolona.

---

## 3. Izaberi samo ono što je potrebno

```sql
SELECT product_name, unit_price, unit_cost
FROM products
ORDER BY product_id
LIMIT 5;
```

| product_name             | unit_price | unit_cost |
| ------------------------ | ---------: | --------: |
| Cast Iron Skillet 10in   |      39.99 |     16.88 |
| Nonstick Frying Pan 12in |       34.5 |     15.22 |
| Copper Frying Pan 11in   |       89.0 |     40.59 |
| Stainless Saucepan 2qt   |      29.99 |     14.81 |
| Stainless Saucepan 4qt   |      44.99 |     18.65 |

Kolone razdvajamo zarezima. Izabrane kolone pojavljuju se u navedenom redosledu; tabela u bazi nije promenjena. `ORDER BY product_id` ovde određuje redosled, a `LIMIT 5` ograničava prikaz. `product_id` može služiti za sortiranje iako ga nismo izabrali u rezultatu ovog jednostavnog upita.

Video ne dodaje `ORDER BY` i `LIMIT` u ovom koraku. Ovde ih koristimo da primer bude kratak i proverljiv; uklanjanjem `LIMIT`-a dobijaš sve odgovarajuće redove, ali redosled i dalje zahteva `ORDER BY` ako je bitan.

---

## 4. Izraz u listi `SELECT`

SQL može da izračuna vrednost za svaki red:

```sql
SELECT
    product_name,
    unit_price,
    unit_cost,
    unit_price - unit_cost AS margin
FROM products
ORDER BY product_id
LIMIT 5;
```

`unit_price - unit_cost` je **izraz**: SQLite uzima dve vrednosti iz istog reda i izračunava razliku. `AS margin` imenuje nastalu kolonu u rezultatu; ne dodaje kolonu u tabelu `products` i ne menja postojeću šemu.

Na primer, za prvi proizvod cena je `39.99`, a trošak `16.88`. Matematički je razlika `23.11`. Ipak, pošto su ove kolone `REAL`, neobrađeni rezultat u SQLite-u može biti prikazan kao `23.110000000000003`. To je posledica približne binarne reprezentacije, ne dodatnog prodatog iznosa.

### Šta ta razlika znači?

U ovom nastavnom primeru to je **razlika kataloške cene i navedenog troška po jedinici**, pre eventualnih popusta, poreza, dostave i drugih troškova. Sama po sebi nije nužno stvarni neto profit kompanije.

Podaci o stvarnoj porudžbini nalaze se u `orders` i `order_items`; cena i popust na stavci mogu se razlikovati od sadašnje kataloške cene. Pre poslovnog zaključka utvrdi koje cene i troškove zadatak stvarno zahteva.

---

## 5. Alias — ime kolone rezultata

```sql
SELECT
    product_name AS naziv,
    unit_price - unit_cost AS margin
FROM products
ORDER BY product_id
LIMIT 5;
```

`naziv` i `margin` su **aliasi**: imena u rezultatu tog upita. Ne preimenuju originalne kolone u šemi. `AS` se u SQLite-u često može izostaviti, ali ga je dobro pisati radi čitljivosti.

Za naziv sa razmakom koristi dvostruke navodnike:

```sql
SELECT product_name AS "Naziv proizvoda"
FROM products
ORDER BY product_id
LIMIT 3;
```

Jednostruki navodnici kao `'Denver'` koriste se za tekstualne vrednosti; dvostruki su standardni način citiranja identifikatora. Jednostavan naziv poput `margin_pct` ne zahteva navodnike.

**Alias nije nova promenljiva koja je svuda u upitu dostupna.** Njegova dostupnost zavisi od klauzule i DBMS-a; ne pretpostavljaj da ga možeš odmah koristiti u drugom izrazu iste `SELECT` liste.

---

## 6. Procenat marže i `ROUND`

```sql
SELECT
    product_name,
    unit_price,
    unit_cost,
    ROUND(unit_price - unit_cost, 2) AS margin,
    ROUND((unit_price - unit_cost) * 100.0 / unit_price, 1) AS margin_pct
FROM products
ORDER BY product_id
LIMIT 5;
```

| product_name             | unit_price | unit_cost | margin | margin_pct |
| ------------------------ | ---------: | --------: | -----: | ---------: |
| Cast Iron Skillet 10in   |      39.99 |     16.88 |  23.11 |       57.8 |
| Nonstick Frying Pan 12in |       34.5 |     15.22 |  19.28 |       55.9 |
| Copper Frying Pan 11in   |       89.0 |     40.59 |  48.41 |       54.4 |
| Stainless Saucepan 2qt   |      29.99 |     14.81 |  15.18 |       50.6 |
| Stainless Saucepan 4qt   |      44.99 |     18.65 |  26.34 |       58.5 |

Formula u ovom primeru je:

```text
marža po jedinici = prodajna cena − trošak
marža u procentima = (prodajna cena − trošak) / prodajna cena × 100
```

Za prvi proizvod: `23.11 / 39.99 × 100` je približno `57.8%` nakon zaokruživanja. Ovo nije isto što i **markup**, gde se razlika deli troškom; različiti imenioci daju različite procente.

`ROUND(izraz, 2)` ovde zaokružuje prikazanu brojčanu vrednost na dve decimale, a `ROUND(izraz, 1)` na jednu. `ROUND` ne menja podatke u tabeli, ne pretvara SQLite `REAL` u tačan decimalni tip i ne garantuje ispis završnih nula: `34.5` ne mora biti prikazano kao `34.50`.

Za tačne novčane proračune ne oslanjaj se samo na `ROUND` ili `REAL`. Razmotri najmanje novčane jedinice kao cele brojeve ili pažljivo izabran decimalni pristup, uz pravila zaokruživanja i opseg vrednosti. Više u [lekciji o SQLite tipovima](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

## 7. Zašto `100.0`, a ne `100`?

SQLite kod deljenja dva celobrojna operanda koristi celobrojno deljenje. Uporedi:

```sql
SELECT
    1 * 100 / 3 AS celobrojno,
    ROUND(1 * 100.0 / 3, 2) AS decimalno;
```

Rezultati su `33` i `33.33`: u drugom izrazu `100.0` uvodi `REAL` vrednost pre deljenja. Zagrade i redosled operacija su važni; ako se celobrojno deljenje već dogodilo, kasnije množenje sa `100.0` ne vraća izgubljeni razlomljeni deo.

**Važna nijansa za ovaj konkretan skup:** `unit_price` i `unit_cost` su deklarisani kao `REAL`, a proverene vrednosti su numeričke, pa i izraz sa `100` ovde već koristi realnu aritmetiku. Zato nemoj zaključiti da bi baš zamena `100.0` sa `100` automatski pokvarila rezultat za ove podatke. `100.0` je koristan način da jasno izraziš nameru i kod izraza sa celobrojnim operandima.

### Nula i `NULL`

U SQLite-u deljenje nulom vraća `NULL`, ne matematičku vrednost beskonačnosti. Ako je operand `NULL`, aritmetički rezultat je obično `NULL`. Opšti obrazac za eksplicitno označavanje nenavedenog procenta kada je imenilac nula:

```sql
SELECT 10.0 / NULLIF(0, 0) AS rezultat;
```

`NULLIF(0, 0)` vraća `NULL`; ovaj izraz vraća `NULL`. To ne znači da je svaka baza obavezna da se isto ponaša pri deljenju nulom.

Početna Brightwater šema ima `unit_price NOT NULL` i `CHECK (unit_price > 0)`, a proverene cene su pozitivne. U drugačijoj tabeli ili pri upotrebi računatog imenioca nulu i `NULL` svakako treba razmotriti.

---

## 8. Filtriranje i greška u imenu

Tim želi proizvode čija je razlika cena–trošak veća od 50. Naredni primer je **namerno pogrešan**; u kursnoj skripti alias je `margin`, a u filteru je pogrešno napisano `margn`:

```sql
SELECT product_name, unit_price - unit_cost AS margin
FROM products
WHERE margn > 50;
```

SQLite prijavljuje `no such column: margn`: ne nalazi taj naziv u dostupnom kontekstu. Proveri nazive kolona, alias i tabele; za pregled šeme možeš koristiti `PRAGMA table_info(products);`.

Prenosivija verzija ponavlja izraz u `WHERE` uslovu:

```sql
SELECT
    product_name,
    ROUND(unit_price - unit_cost, 2) AS margin
FROM products
WHERE unit_price - unit_cost > 50
ORDER BY product_id;
```

U početnoj kopiji upit vraća **18 proizvoda**. Prvi po `product_id` je `Copper Saucepan Set`, sa prikazanom razlikom `129.64`. Uslov koristi **nezaokružen** izraz; red blizu granice može biti različito klasifikovan ako umesto toga filtriraš `ROUND(..., 2)`. Najpre odluči koje je poslovno pravilo potrebno.

### Može li `WHERE margin > 50`?

SQLite dopušta upotrebu aliasa u `WHERE` u nekim slučajevima kao svoju nestandardnu pogodnost. Mnogi drugi DBMS-ovi je ne podržavaju, pa za prenosiv kod koristi izraz u `WHERE` ili podupit.

Postoji i zamka pri sudaru naziva: ako alias ima isto ime kao postojeća kolona izvora, u SQLite-u se takva referenca može odnositi na **izvornu kolonu**, ne na računati alias. Zato ne oslanjaj filter na alias istog imena kao kolona.

Ako želiš da izraz imenuješ u unutrašnjem upitu, spolja ga koristi kao kolonu podupita:

```sql
SELECT product_name, margin
FROM (
    SELECT product_id, product_name, unit_price - unit_cost AS margin
    FROM products
) AS izracunato
WHERE margin > 50
ORDER BY product_id;
```

Ovo je primer strukture upita, ne obećanje da će DBMS fizički izračunati izraz tačno jednom. Optimizator bira plan izvršavanja.

---

## 9. Vežba iz kursa — cena sa porezom

Zadatak: prikaži naziv i cenu svakog proizvoda, pa izračunaj cenu uvećanu za **8%** i zaokruži je na dve decimale. Prvo pokušaj samostalno.

Jedno rešenje:

```sql
SELECT
    product_name,
    unit_price,
    ROUND(unit_price * 1.08, 2) AS price_with_tax
FROM products
ORDER BY product_id
LIMIT 3;
```

| product_name             | unit_price | price_with_tax |
| ------------------------ | ---------: | -------------: |
| Cast Iron Skillet 10in   |      39.99 |          43.19 |
| Nonstick Frying Pan 12in |       34.5 |          37.26 |
| Copper Frying Pan 11in   |       89.0 |          96.12 |

`1.08` predstavlja početnih `100%` plus `8%`. Ovde je stopa nastavna pretpostavka, ne tvrdnja da su svi Brightwater proizvodi ili sve jurisdikcije oporezovani istom stopom.

---

## 10. Provera razumevanja i dodatne vežbe

1. **Da li `SELECT *` garantuje redosled?** Ne. Za redosled koristi `ORDER BY`.
2. **Da li `AS margin` stvara kolonu u tabeli?** Ne. Imenuje kolonu rezultata.
3. **Da li je `unit_price - unit_cost` automatski neto profit?** Ne. To je razlika dve navedene vrednosti, bez nužnog uključivanja drugih troškova i popusta.
4. **Zašto `1 * 100 / 3` daje `33`?** Svi operandi su celobrojni, pa SQLite koristi celobrojno deljenje.
5. **Da li `ROUND(..., 2)` garantuje tačnu decimalnu aritmetiku?** Ne. Može zaokružiti rezultat, ali `REAL` je i dalje približna binarna vrednost.
6. **Zašto je `WHERE margn > 50` pogrešan?** `margn` nije dostupan naziv kolone niti ispravno napisani alias `margin`.
7. **Zašto je podupit koristan za alias?** U spoljašnjem upitu rezultat unutrašnjeg izraza ima ime kolone, koje se može koristiti u `WHERE`.

Dodatno, u read-only konekciji:

1. Prikaži `product_id`, `product_name` i `unit_cost` za prvih deset proizvoda po ID-ju.
2. Izračunaj cenu uvećanu za 8%, a zatim uporedi sa originalnom cenom. Da li se tabela promenila?
3. Izračunaj razliku cene i troška i prikaži samo proizvode kod kojih je veća od 50; zasebno prebroj te redove.
4. Uporedi `1 / 3 * 100.0` i `1 * 100.0 / 3`. Objasni gde dolazi do celobrojnog deljenja.
5. Razmisli šta bi se dogodilo sa procentom ako je `unit_price` nula ili `NULL` u nekoj drugoj tabeli.

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [01_SELECT_columns_expressions_and_aliases.py](../sqlalchemy_brightwater/playground/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Prikaži naziv i cenu proizvoda uz izraz za razliku cene i troška. Uporedi pet redova sa SQL primerom i objasni ulogu `label()`.

Koristimo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju samo za čitanje. Iz korena repozitorijuma u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U Python promptu:

```python
from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Product

margin = Product.unit_price - Product.unit_cost
statement = (
    select(
        Product.product_name,
        Product.unit_price,
        Product.unit_cost,
        func.round(margin, 2).label("margin"),
        func.round(margin * 100.0 / Product.unit_price, 1).label("margin_pct"),
    )
    .order_by(Product.product_id)
    .limit(5)
)

with SessionLocal() as session:
    for row in session.execute(statement):
        print(row)
```

Očekuju se isti proizvodi i zaokružene vrednosti kao u odeljku 6. `Product.unit_price` i `Product.unit_cost` predstavljaju mapirane kolone, a `margin` je **Python promenljiva koja sadrži SQL izraz**, ne izračunata vrednost iz jednog reda. `func.round(...)` gradi poziv SQL funkcije; `.label("margin")` daje alias koloni rezultata. SQL se izvršava tek kada ga sesija pošalje bazi.

`session.execute(statement)` vraća redove sa više izabranih vrednosti. Nasuprot tome, `session.scalars(select(Product))` služi za dobijanje ORM `Product` objekata; `scalars()` nad višekolonskim upitom vraća samo njegovu prvu kolonu, ne sve izabrane vrednosti.

### Filtriranje istim izrazom

U istom Python promptu:

```python
statement = (
    select(Product.product_name, func.round(margin, 2).label("margin"))
    .where(margin > 50)
    .order_by(Product.product_id)
)

with SessionLocal() as session:
    rows = session.execute(statement).all()
    print("Broj proizvoda:", len(rows))
    for row in rows[:3]:
        print(row)
```

U početnoj kopiji broj je `18`. Uslov koristi SQL izraz, ne Python filtriranje već učitanih objekata; `rows[:3]` samo ograničava **ispis** nakon što je `.all()` već učitao odgovarajuće redove. Ako želiš da SQLite vrati samo tri reda, koristi `.limit(3)` u samom upitu.

`label()` daje ime rezultatu, ali ga ne dodaje u šemu. `REAL` preciznost i poslovna značenja ne nestaju upotrebom ORM-a. Kada završiš, izađi iz Python prompta sa `exit()`.
