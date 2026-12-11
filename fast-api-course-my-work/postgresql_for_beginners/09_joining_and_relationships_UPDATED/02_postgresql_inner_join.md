# 02 — `INNER JOIN`: spajanje povezanih redova u PostgreSQL-u

## Cilj lekcije

U prethodnoj lekciji pratili smo vezu između porudžbine i kupca u dva upita. Sada ćemo ih povezati u jednom rezultatu, a zatim povezati porudžbinu, njene stavke i proizvode. `INNER JOIN` je upit koji formira kombinacije redova iz tabela i vraća samo one kombinacije za koje je uslov spajanja tačan.

U ovoj lekciji učimo šta `INNER JOIN` vraća i koje redove izostavlja, kako `ON` definiše poklapanje, kako aliasi i kvalifikovana imena kolona sprečavaju dvosmislenost, kako povezati tri tabele u lancu i kako protumačiti ponovljene ključeve u rezultatu. U završnom delu istu logiku izražavamo SQLAlchemy 2.0 API-jem.

Prethodna lekcija: [Tabele, ključevi i relacije](./01_postgresql_tables_keys_and_relationships.md). Ova tema prati [SQLite lekciju 02](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/02_INNER_JOIN.md); PostgreSQL varijanta koristi Brightwater bazu `brightwater_postgresql_practice` na portu `5433`.

## Priprema i pokretanje

SQL skripta sadrži samo `SELECT` upite, ne menja podatke ni šemu i može se pokretati blok po blok pomoću **Run Selected Query**. Iz korena repozitorijuma može se pokrenuti i preko `psql`-a:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/02_postgresql_inner_join.sql
```

Uvek izričito navedi kursni port `5433`; port `5432` je drugi PostgreSQL klaster. Za ovu lekciju nije potreban zaseban CLI `.txt` fajl: ne uvodimo nove `psql` meta-komande, a jedina terminalska komanda je standardno izvršavanje SQL datoteke. Pregled objekata pomoću `\d` i `\d+` već je obuhvaćen u [postojećem Brightwater CLI pregledu šeme](../playground/cli/08_brightwater_schema_tour.txt).

## 1. Šta radi `INNER JOIN`?

`JOIN` povezuje redove iz dve ili više tabela u rezultatu jednog upita. Ne spaja trajno tabele i ne menja bazu. Za svaki red jedne tabele sistem proverava redove druge tabele i formira rezultujuću kombinaciju kada uslov spajanja važi.

Osnovni oblik je:

```sql
SELECT kolone
FROM prva_tabela
INNER JOIN druga_tabela
    ON uslov_poklapanja;
```

`INNER JOIN` vraća samo parove redova koji zadovoljavaju uslov `ON`. Red bez odgovarajućeg partnera ne pojavljuje se u rezultatu. Uobičajeno je napisati `INNER JOIN` radi jasnoće; u PostgreSQL-u je `JOIN` bez reči `INNER` takođe unutrašnje spajanje:

```sql
FROM public.orders AS o
JOIN public.customers AS c
    ON c.customer_id = o.customer_id
```

`ON` nije ukras: on navodi koje vrednosti povezuju redove. U PostgreSQL-u običan `JOIN` mora imati uslov `ON` ili `USING`; ako namerno želiš sve moguće kombinacije redova, napiši `CROSS JOIN`. Ovo se razlikuje od SQLite-a, koji može dozvoliti `JOIN` bez uslova i tada proizvesti kartezijanski proizvod. U obe baze izostavljanje nameravanog uslova je opasna greška, jer broj rezultujućih redova može naglo porasti.

### Uslov mora biti istinit

Izraz u `ON` proverava se za kandidat-par redova. Par ulazi u rezultat samo kada je izraz `TRUE`; `FALSE` i `NULL` ga ne uključuju. Na primer, ako je `orders.customer_id` `NULL`, uslov `c.customer_id = o.customer_id` nije istinit jer poređenje sa `NULL` daje nepoznatu vrednost.

Strani ključ u šemi opisuje vezu i može ograničiti vrednosti, ali ne izvršava `JOIN` umesto tebe. SQL upit mora i dalje navesti željene tabele i uslov koji povezuje njihove redove. Samo slični nazivi kolona nisu dokaz da kolone predstavljaju istu vezu.

```mermaid
flowchart LR
    O["orders (PK order_id)"] -->|"o.order_id = oi.order_id"| I["order_items (PK order_id, line_no)"]
    I -->|"oi.product_id = p.product_id"| P["products (PK product_id)"]
```

## 2. Poveži porudžbine sa kupcima

Tabela `orders` sadrži `customer_id`, dok se imena čuvaju u `customers`. Ove tabele povežemo preko odgovarajućeg primarnog i stranog ključa:

```sql
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM public.orders AS o
INNER JOIN public.customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;
```

Prvih pet redova sortirane Brightwater kopije izgledaju ovako:

| `order_id` | `order_date` | `first_name` | `last_name` |
| ---------- | ------------ | ------------ | ----------- |
| 10001      | 2025-01-01   | Mia          | Rivera      |
| 10002      | 2025-01-01   | Daniel       | Hall        |
| 10003      | 2025-01-01   | Hiroshi      | Turner      |
| 10004      | 2025-01-01   | Jacob        | Hall        |
| 10005      | 2025-01-02   | Hiroshi      | Patel       |

`FROM public.orders AS o` bira polaznu tabelu i daje joj kratak alias `o`; `INNER JOIN public.customers AS c` dodaje drugu tabelu pod aliasom `c`; `ON c.customer_id = o.customer_id` određuje poklapanje; a `SELECT` bira kolone iz obe tabele. Prefiks `o.` ili `c.` čitaocu pokazuje odakle svaka vrednost dolazi.

`ORDER BY` daje ponovljiv redosled prikaza, a `LIMIT` ograničava broj vraćenih redova. Bez `ORDER BY`, baza ne garantuje koji će redovi biti prvi, čak i ako se rezultat jednom prikaže očekivanim redom. Alias može da se napiše i bez `AS`, ali nakon dodele aliasa koristi se alias umesto izvornog imena tabele u tom upitu.

### Zašto je rezultat manji od tabele `orders`?

U proveravanoj PostgreSQL Brightwater kopiji tabela `orders` ima **3413** redova, a unutrašnji spoj sa `customers` vraća **2941** red. Preostalih **472** porudžbina imaju `customer_id IS NULL`, pa za njih nema reda kupca koji bi zadovoljio uslov `ON`.

Ovi brojevi opisuju konkretnu kopiju i mogu se razlikovati u drugoj verziji podataka. U ovoj bazi FK ka kupcu je validiran, zato se svaki ne-`NULL` `customer_id` poklapa sa postojećim kupcem. Ipak, `INNER JOIN` kao operator ne proverava ograničenja niti ih stvara: u tabeli bez FK-a, ili sa podacima koji ne zadovoljavaju ograničenje, ne-`NULL` vrednost bez poklapanja bi takođe bila izostavljena.

Ako je poslovno pitanje „prikaži svaku porudžbinu, i onu bez dodeljenog kupca“, `INNER JOIN` nije odgovarajući izbor. U sledećoj lekciji obrađujemo spoljašnja spajanja koja mogu sačuvati nepoklopljene redove.

## 3. Razlika između `ON` i `WHERE`

`ON` navodi kako se redovi dve tabele uparuju. `WHERE` filtrira rezultat nakon što se parovi formiraju. Na primer, naredni upit koristi `ON` za vezu kupca i porudžbine, a `WHERE` za izbor konkretne porudžbine:

```sql
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM public.orders AS o
INNER JOIN public.customers AS c
    ON c.customer_id = o.customer_id
WHERE o.order_id = 10500;
```

Rezultat prikazuje porudžbinu `10500` i njenu kupkinju Chloe Allen. U ovoj upotrebi `ON` odgovara na pitanje „koji redovi su međusobno povezani?“, a `WHERE` na pitanje „koje povezane rezultate zadržati?“.

Kod jednostavnog `INNER JOIN`-a filter nad jednom tabelom često može dati isti skup rezultata ako se premesti između `ON` i `WHERE`; ipak, jasno razdvajanje uloga čini upit lakšim za čitanje. Kod `OUTER JOIN`-a premeštanje uslova može promeniti da li se nepoklopljeni redovi zadržavaju, pa će to biti posebno važno u sledećoj lekciji.

## 4. Poveži tri tabele u lancu

`orders` nema `product_id`, pa ne možemo direktno da povežemo porudžbinu sa proizvodom. Putanja prolazi kroz `order_items`: `orders.order_id` vodi do stavki preko `order_items.order_id`, a svaka stavka vodi do proizvoda preko `order_items.product_id`.

```sql
SELECT
    o.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM public.orders AS o
INNER JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10500
ORDER BY oi.line_no;
```

U proveravanoj kopiji porudžbina `10500` ima jednu stavku: proizvod `Linen Napkins Set of 4`, količina `2`, a cena stavke je `24.00` po jedinici. Svaki `JOIN` u lancu ima zaseban uslov: prvi povezuje stavku sa porudžbinom, drugi stavku sa proizvodom. Ne treba izostaviti `order_items`, jer se u njoj čuva veza između porudžbine i njenih proizvoda.

`oi.unit_price` je cena naplaćena za stavku, dok bi `p.unit_price` bila trenutna kataloška cena. Imena su ista, ali poslovno značenje nije. U izveštaju o završenoj kupovini obično je važno prikazati istorijsku cenu iz `order_items`, a ne pretpostaviti da je trenutna kataloška cena ostala nepromenjena.

## 5. Aliasima i kvalifikovanim kolonama ukloni dvosmislenost

I `order_items` i `products` imaju kolonu `unit_price`. Zato je ovaj upit neispravan:

```sql
SELECT unit_price
FROM public.order_items AS oi
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id;
```

PostgreSQL prijavljuje `column reference "unit_price" is ambiguous`: obe tabele koje su dostupne upitu imaju kolonu tog imena, pa nije jasno koju vrednost treba prikazati. Rešenje je da kolonu kvalifikuješ aliasom:

```sql
SELECT
    oi.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM public.order_items AS oi
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
ORDER BY oi.order_id, oi.line_no
LIMIT 10;
```

`oi.unit_price` izričito bira cenu stavke; `p.unit_price` bi birao cenu kataloga. Izbor kvalifikovane kolone zato nije samo način da se popravi sintaksa, već i odluka o tome koju poslovnu činjenicu upit treba da predstavi.

Neke kolone iz upita postoje samo u jednoj tabeli i PostgreSQL može da ih razreši bez prefiksa. Ipak, kvalifikovanje svih kolona u upitu sa više tabela je dobra navika: uklanja nejasnoće čitaocu i čini promene upita bezbednijim ako se kasnije doda tabela sa istoimenom kolonom.

## 6. Poveži proizvode i kategorije

Svaki proizvod u Brightwater kopiji ima `category_id`, pa možemo prikazati naziv proizvoda zajedno sa nazivom kategorije:

```sql
SELECT
    p.product_name,
    c.category_name
FROM public.products AS p
INNER JOIN public.categories AS c
    ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;
```

U trenutnoj kopiji upit vraća **60** redova. Možeš proveriti broj poklapanja bez prikaza svih proizvoda:

```sql
SELECT COUNT(*) AS matched_product_rows
FROM public.products AS p
INNER JOIN public.categories AS c
    ON c.category_id = p.category_id;
```

Ako bi `category_id` bio `NULL` ili ne bi imao odgovarajući red u `categories`, unutrašnji spoj bi izostavio taj proizvod. Da li je to poželjno zavisi od pitanja. Ako izveštaj mora da zadrži i proizvode bez kategorije, koristi se druga vrsta spoja, koja sledi u narednoj lekciji.

## 7. Jedan red porudžbine može proizvesti više redova

Jedna porudžbina može imati više stavki. Kada se `orders` poveže sa `order_items`, isti `order_id` zato se pojavljuje jednom za svaku odgovarajuću stavku. U proveravanoj kopiji porudžbina `10001` ima dve stavke: `Bath Robe Waffle` i `Laundry Hamper`.

To nije dupliranje greškom; jedan red rezultata predstavlja kombinaciju porudžbine i konkretne stavke. Zato `COUNT(*)` nad spojenim rezultatom broji kombinacije, a ne nužno jedinstvene porudžbine. Pre brojanja uvek utvrdi šta jedan rezultatni red predstavlja. Nemoj automatski dodati `DISTINCT` samo da bi uklonio ponovljene identifikatore: time možeš odbaciti legitimne stavke ili druge važne razlike između redova.

JOIN takođe može umnožiti redove ako se poveže preko kolone koja nije jedinstvena. Kada se strani ključ poredi sa roditeljskim primarnim ključem, svaki strani ključ može da nađe najviše jednog roditelja; relacija jedan-prema-više i dalje znači da jedna porudžbina može odgovarati većem broju stavki.

## 8. `NULL` i uslov spajanja

Uslov `c.customer_id = o.customer_id` ne poklapa dve `NULL` vrednosti. U SQL-u je `NULL` nepoznato ili nedostajuće, a ne obična vrednost koja bi se podudarila sa drugim `NULL`. Zato je rezultat izraza `NULL = NULL` takođe `NULL`, a ne `TRUE`; `ON` zadržava samo parove za koje je uslov istinit.

Za nullable strani ključ kao `orders.customer_id`, `INNER JOIN` izostavlja porudžbinu bez navedenog kupca. Dodavanje `WHERE o.customer_id IS NOT NULL` ne bi samo po sebi dokazalo da roditeljski red postoji; ono potvrđuje samo da kolona sadrži neku vrednost. U Brightwater PostgreSQL šemi validirani strani ključ dodatno garantuje da ne-`NULL` vrednost upućuje na postojećeg kupca.

## 9. PostgreSQL i SQLite: šta preneti, a šta je specifično?

Prenosivi koncepti su: JOIN formira rezultat iz odgovarajućih redova, `ON` definiše uslov poklapanja, `WHERE` filtrira rezultat, kvalifikovani nazivi razrešavaju duplikate kolona, a relacija jedan-prema-više može ponoviti roditeljski ključ u rezultatu. I u SQLite-u i u PostgreSQL-u običan `=` ne poklapa `NULL` sa `NULL`.

Dijalektna razlika koja je ovde bitna: PostgreSQL odbija običan `JOIN` bez `ON` ili `USING` uslova; nameran kartezijanski proizvod napiši kao `CROSS JOIN`. SQLite može prihvatiti `JOIN` bez uslova i tretirati ga kao kartezijanski proizvod. Takođe, PostgreSQL poruku za dvosmislen `unit_price` formuliše kao `column reference "unit_price" is ambiguous`, dok se tekst greške drugog sistema razlikuje. Oba sistema zahtevaju da autor razreši izbor kolone.

U proveravanoj bazi podaci su zaštićeni validiranim FK ograničenjima, ali JOIN i dalje mora eksplicitno da se napiše. Ograničenja štite integritet redova; JOIN definiše kako će se redovi prikazati u konkretnom upitu. Nemoj mešati te dve uloge.

## Vežbe

1. Prikaži `order_id`, datum porudžbine, ime i prezime kupca. Spoji `orders` i `customers`, kvalifikuj sve kolone aliasima i sortiraj po `order_id`.
2. Uporedi ukupan broj redova u `orders`, broj redova iz `INNER JOIN customers` i broj porudžbina bez `customer_id`. Objasni razliku na osnovu nullable FK-a.
3. Prati porudžbinu `10500` kroz `orders`, `order_items` i `products`. Prikaži ID, naziv proizvoda, količinu i cenu stavke.
4. Pokreni namerno dvosmislen primer iz odeljka 5. Koja kolona izaziva grešku? Ispravi upit kvalifikovanjem kolone aliasom.
5. Prikaži proizvode sa imenima kategorija i proveri broj redova koji se poklapaju. Nemoj pretpostaviti da svi proizvodi imaju kategoriju bez provere.
6. Objasni zašto se porudžbina bez `customer_id` ne pojavljuje u `INNER JOIN` rezultatu. Zašto `IS NOT NULL` samo po sebi ne dokazuje da roditeljski red postoji?
7. Prikaži stavke porudžbine `10001`. Zašto se `order_id` ponavlja i šta predstavlja jedan rezultatni red?
8. U PostgreSQL-u pokušaj običan `JOIN` bez uslova. Koja greška se prijavljuje i kojim operatorom bi se namerno dobio kartezijanski proizvod?

Kompletni SQL primeri nalaze se u [read-only skripti](../sql/09_joining_and_relationships_UPDATED/02_postgresql_inner_join.sql).

## Veza sa SQLAlchemy 2.0

SQLAlchemy gradi SQL JOIN izraz pomoću `Select.join()`. Uslov može biti naveden eksplicitno ili preuzet iz već mapirane `relationship()` veze. U oba slučaja PostgreSQL izvršava SQL upit, a `INNER JOIN` i dalje izostavlja redove koji nemaju poklapanje.

Primer sa eksplicitnim uslovom odgovara SQL obliku `ON c.customer_id = o.customer_id`:

```python
statement = (
    select(
        Order.order_id,
        Order.order_date,
        Customer.first_name,
        Customer.last_name,
    )
    .join(Customer, Customer.customer_id == Order.customer_id)
    .order_by(Order.order_id)
    .limit(10)
)
```

Pošto postojeće Brightwater ORM mapiranje sadrži `Order.customer`, isti put se može navesti preko relacije:

```python
statement = (
    select(Order.order_id, Customer.first_name, Customer.last_name)
    .join(Order.customer)
    .order_by(Order.order_id)
    .limit(10)
)
```

Za tri tabele SQLAlchemy može pratiti dve mapirane relacije u nizu:

```python
statement = (
    select(
        Order.order_id,
        Product.product_name,
        OrderItem.quantity,
        OrderItem.unit_price,
    )
    .join(Order.items)
    .join(OrderItem.product)
    .where(Order.order_id == 10500)
    .order_by(OrderItem.line_no)
)
```

Izvršivi [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/02_inner_join.py) prikazuje oba načina spajanja i upit za stavke porudžbine. Pokreni ga iz korena repozitorijuma sa `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners` i `.venv/bin/python`. Koristi `SessionLocal` koji je podešen za read-only transakcije; ne pozivaj `Base.metadata.create_all()` nad kursnom bazom.
