# 03 — `LEFT`, `RIGHT` i `FULL OUTER JOIN` u PostgreSQL-u

## Cilj lekcije

`INNER JOIN` iz prethodne lekcije prikazuje samo redove koji imaju poklapanje. Poslovna pitanja, međutim, često traže i redove bez odgovarajućeg partnera: proizvode bez stavki porudžbine, kupce bez porudžbine u izabranom periodu ili porudžbine bez registrovanog kupca. Spoljašnji spoj (`OUTER JOIN`) omogućava da izabereš koju stranu želiš da sačuvaš čak i kada uslov spajanja ne pronađe poklapanje.

U ovoj lekciji obrađujemo `LEFT JOIN`, `RIGHT JOIN` i `FULL OUTER JOIN`, pronalaženje nepoklopljenih redova pomoću `IS NULL`, razliku između uslova u `ON` i `WHERE`, kao i posledice veza jedan-prema-više po broj redova. Primeri koriste Brightwater PostgreSQL bazu `brightwater_postgresql_practice` na portu `5433` i samo čitaju podatke.

Prethodna lekcija: [`INNER JOIN`](./02_postgresql_inner_join.md). Ova tema prati [SQLite lekciju 03](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md). Sledeća tema u PostgreSQL planu je `SELF JOIN` i `CROSS JOIN` ([plan oblasti 09](./README.md#plan-lekcija)), u paru sa [SQLite lekcijom 04](../../sqlite_for_beginners/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md).

## Priprema i pokretanje

SQL skripta sadrži samo `SELECT` upite i može se pokretati blok po blok pomoću **Run Selected Query**. Iz korena repozitorijuma može se pokrenuti i preko `psql`-a:

```bash
psql -X -P pager=off -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice \
  -f fast-api-course-my-work/postgresql_for_beginners/sql/09_joining_and_relationships_UPDATED/03_postgresql_left_right_and_full_outer_join.sql
```

Navedi port `5433`; port `5432` vodi ka odvojenom PostgreSQL 16 klasteru. Za ovu lekciju nije potreban zaseban CLI `.txt` fajl: ne uvodimo nove `psql` meta-komande, a SQL se pokreće kroz postojeći SQL editor ili standardni `psql` poziv.

## 1. Šta znači „spoljašnje spajanje“?

Spoljašnji spoj povezuje redove prema uslovu `ON`, ali za razliku od `INNER JOIN`-a zadržava i redove iz unapred određene strane kada nema odgovarajućeg reda na drugoj strani. Kolone koje bi došle iz nedostajućeg reda dobijaju `NULL` u rezultatu. Takav red se ponekad opisuje kao **NULL-dopunjen red**; `NULL` je ovde posledica sastavljanja rezultata upita, a ne vrednost koju je PostgreSQL upisao u izvornu tabelu.

| Vrsta spajanja    | Strana koja se čuva bez poklapanja     |
| ----------------- | -------------------------------------- |
| `LEFT JOIN`       | Svaki red iz izvora levo od `JOIN`-a.  |
| `RIGHT JOIN`      | Svaki red iz izvora desno od `JOIN`-a. |
| `FULL OUTER JOIN` | Svaki red sa obe strane.               |

Reč `OUTER` je opciona za `LEFT` i `RIGHT`: `LEFT JOIN` i `LEFT OUTER JOIN` imaju isto značenje, kao i `RIGHT JOIN` i `RIGHT OUTER JOIN`. Kod punog spoja pišemo `FULL OUTER JOIN`; PostgreSQL prihvata i kraći `FULL JOIN`.

Za svaki red koji se čuva, PostgreSQL traži sve redove druge tabele koji zadovoljavaju uslov `ON`. Jedno poklapanje daje jedan spojeni red, više poklapanja daju više spojenih redova, a nijedno poklapanje daje jedan red sa `NULL` vrednostima na strani koja nije pronađena. Zato JOIN ne znači da će svaki red roditeljske tabele u rezultatu postojati tačno jednom.

Uslov `ON` smatra se poklapanjem samo kada je izraz `TRUE`. Izraz koji je `FALSE` ili `NULL` ne spaja redove; naročito, `NULL = NULL` nije istinito. Ovo je važno za nullable strane ključeve kao što su `orders.customer_id` i `products.supplier_id`.

```mermaid
flowchart LR
    L["Leva tabela"] --> P{"Da li je ON TRUE?"}
    R["Desna tabela"] --> P
    P -->|"Postoji poklapanje"| M["Po jedan red za svaki par"]
    P -->|"Nema poklapanja; LEFT ili FULL"| LN["Sačuvan levi red; desne kolone su NULL"]
    P -->|"Nema poklapanja; RIGHT ili FULL"| RN["Sačuvan desni red; leve kolone su NULL"]
```

Korisno je da pre pisanja upita prvo odgovoriš na pitanje: „Čije redove moram da sačuvam čak i kada nema poklapanja?“ Ta odluka određuje koju tabelu staviš levo ili desno i koji tip spoja izabereš.

## 2. `LEFT JOIN`: zadrži sve redove sa leve strane

Tim za nabavku želi da pregleda proizvode i stavke porudžbina u kojima su se pojavili. `products` je leva tabela, jer želimo da svaki proizvod ostane u rezultatu:

```sql
SELECT
    p.product_id,
    p.product_name,
    oi.order_id,
    oi.line_no
FROM public.products AS p
LEFT JOIN public.order_items AS oi
    ON oi.product_id = p.product_id
ORDER BY p.product_id, oi.order_id, oi.line_no
LIMIT 15;
```

Kada proizvod ima stavke, pojaviće se po jedan red za svaku stavku koja ga koristi. Kada ih nema, proizvod se i dalje prikazuje, a `oi.order_id` i `oi.line_no` biće `NULL`. Ograničenje `LIMIT` služi samo da uzorak bude pregledan; ukloni ga ako želiš da vidiš ceo rezultat.

Da izdvojimo samo proizvode koji nemaju nijednu stavku porudžbine, dodajemo anti-join uslov:

```sql
SELECT
    p.product_id,
    p.product_name,
    oi.order_id
FROM public.products AS p
LEFT JOIN public.order_items AS oi
    ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL
ORDER BY p.product_id;
```

Ovaj obrazac se često naziva **anti-join**: koristi se za pronalaženje redova iz leve tabele za koje ne postoji odgovarajući red u desnoj. U proveravanoj PostgreSQL kopiji vraća proizvode `46` (`Picture Frame 8x10`) i `56` (`Soap Dispenser Stone`).

Zašto proveravamo `oi.order_id IS NULL`? Kolona `order_id` je deo primarnog ključa stavke i ne može biti `NULL` u stvarnom redu. Posle `LEFT JOIN`-a njena vrednost je `NULL` samo ako za proizvod nije pronađen red stavke. Ne proveravaj nasumično nullable kolonu: ako red postoji, ali je njegova opciona vrednost zaista `NULL`, upit bi ga pogrešno protumačio kao nepoklapanje.

Poslovno značenje ovog primera je precizno: proizvod nema red u `order_items`. To ne dokazuje da nikada nije prodat ako bi poslovno pravilo dodatno zahtevalo proveru statusa porudžbine, povraćaja ili drugih tabela. JOIN odgovara na pitanje koje mu zadaju tabele, uslovi i filteri; ne zaključuje poslovnu definiciju umesto nas.

## 3. `ON` naspram `WHERE` kod `LEFT JOIN`-a

Marketing želi listu svih kupaca i njihovih porudžbina iz oktobra 2026. U Brightwater PostgreSQL šemi `orders.order_date` je tipa `date`, a ne tekstualni datum kao u SQLite izvoru. Zato oktobar zadajemo tipizovanim poluotvorenim opsegom:

```sql
o.order_date >= DATE '2026-10-01'
AND o.order_date < DATE '2026-11-01'
```

Ovaj opseg uključuje početak 1. oktobra, a isključuje 1. novembar. Poluotvoreni opseg `[početak, kraj)` jasno obuhvata ceo mesec i može se koristiti i ako se tip kolone kasnije promeni iz `date` u vremenski tip; tada ne moraš nagađati poslednju sekundu poslednjeg dana.

### Uslov za desnu tabelu u `WHERE`-u

```sql
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
WHERE o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
ORDER BY c.customer_id, o.order_id;
```

Upit se izvršava, ali ne odgovara zahtevu „zadrži sve kupce“. Kupac bez odgovarajuće oktobarske porudžbine dobija `NULL` u `o.order_date`; poređenje sa tim `NULL`-om nije `TRUE`, pa ga `WHERE` odbacuje. U ovom slučaju uslov u `WHERE`-u uklanja redove koje bi `LEFT JOIN` inače sačuvao i rezultat sadrži samo 119 porudžbina koje se poklapaju, pripadajući 99 kupaca.

U ovoj kopiji ukupno je 135 porudžbina sa datumom u oktobru. Od njih 16 nemaju `customer_id`, pa ne mogu da se poklope sa kupcem; preostalih 119 redova pripadaju 99 kupaca. Zato je broj porudžbina u tabeli `orders` veći od broja porudžbina koje se mogu spojiti sa `customers`.

### Uslov za desnu tabelu u `ON`-u

```sql
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date >= DATE '2026-10-01'
   AND o.order_date < DATE '2026-11-01'
ORDER BY c.customer_id, o.order_id;
```

Sada datum određuje koje porudžbine smeju da se poklope sa kupcem, dok `LEFT JOIN` i dalje čuva sve kupce. Proveravani rezultat ima 520 redova: svih 500 kupaca, 119 poklopljenih oktobarskih porudžbina i 401 red kupca bez odgovarajuće oktobarske porudžbine. Broj je veći od 500 zato što kupac sa više oktobarskih porudžbina dobija po jedan red za svaku porudžbinu; 119 porudžbina raspoređeno je na 99 kupaca.

Ako želiš samo kupce bez porudžbine u tom periodu, zadrži datumski uslov u `ON`-u, a zatim proveri nenullabilni primarni ključ porudžbine:

```sql
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date >= DATE '2026-10-01'
   AND o.order_date < DATE '2026-11-01'
WHERE o.order_id IS NULL
ORDER BY c.customer_id;
```

Ovaj anti-join vraća 401 kupca. Uslov u `ON`-u ograničava koja porudžbina može biti poklapanje, a `WHERE` zatim zadržava samo redove za koje poklapanja nema.

**Pravilo nije „uvek stavi filter u `ON`“**. `ON` određuje poklapanja; `WHERE` filtrira rezultat spoja. Ako poslovni zahtev namerno traži samo kupce koji imaju oktobarsku porudžbinu, filter u `WHERE`-u je odgovarajući. Ako želiš da sačuvaš i kupce bez takve porudžbine, uslov koji ograničava porudžbine obično treba da bude u `ON`-u.

## 4. `RIGHT JOIN`: zadrži sve redove sa desne strane

`RIGHT JOIN` je ogledalo `LEFT JOIN`-a: čuva svaki red tabele koja se nalazi desno od `RIGHT JOIN`-a. Ovde je cilj da sačuvamo svaku porudžbinu čak i kada nema odgovarajućeg kupca:

```sql
SELECT
    o.order_id,
    o.customer_id AS order_customer_id,
    c.customer_id AS matched_customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
RIGHT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
ORDER BY o.order_id
LIMIT 10;
```

U proveravanoj kopiji spajanje čuva svih 3413 porudžbina: 2941 imaju odgovarajućeg kupca, dok 472 nemaju poklapanje. U tim redovima su `c.customer_id`, `c.first_name` i `c.last_name` `NULL`. U ovoj bazi svih 472 nepoklopljenih porudžbina imaju `orders.customer_id IS NULL`; validirani strani ključ sprečava da nepostojeći, ali neprazan ID kupca ostane u koloni.

Isti skup redova obično je lakše čitati tako što zameniš redosled tabela i napišeš `LEFT JOIN`:

```sql
SELECT
    o.order_id,
    o.customer_id AS order_customer_id,
    c.customer_id AS matched_customer_id,
    c.first_name,
    c.last_name
FROM public.orders AS o
LEFT JOIN public.customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;
```

Sada je sačuvana tabela vidljivo na levoj strani. U većim upitima ovakav oblik često olakšava praćenje toka podataka, ali razumevanje `RIGHT JOIN`-a je i dalje važno kada čitaš tuđi SQL ili biraš stranu koja mora ostati potpuna.

## 5. `FULL OUTER JOIN`: zadrži redove sa obe strane

`FULL OUTER JOIN` čuva poklopljene redove, nepoklopljene proizvode i nepoklopljene dobavljače. Za svaku nepoklopljenu stranu dopunjava kolone druge strane sa `NULL`:

```sql
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM public.products AS p
FULL OUTER JOIN public.suppliers AS s
    ON s.supplier_id = p.supplier_id
ORDER BY p.product_id, s.supplier_id;
```

Da prikažemo samo nepoklopljene redove sa bilo koje strane, proveravamo primarne ključeve:

```sql
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM public.products AS p
FULL OUTER JOIN public.suppliers AS s
    ON s.supplier_id = p.supplier_id
WHERE p.product_id IS NULL
   OR s.supplier_id IS NULL
ORDER BY p.product_id, s.supplier_id;
```

U proveravanoj kopiji rezultat sadrži proizvod `58`, `Bath Robe Waffle`, bez dobavljača. Svih šest dobavljača ima bar jedan povezani proizvod, pa nema reda koji bi predstavljao dobavljača bez proizvoda. `OR` je neophodan zato što tražimo nepoklapanje sa leve **ili** desne strane. Uslov sa `AND`-om tražio bi da istovremeno nedostaju oba primarna ključa, što nije slučaj koji ovaj spoj vraća.

`products.supplier_id` je nullable, pa proizvod bez dobavljača ne može da se poklopi preko `=`. `product_id` i `supplier_id` su primarni ključevi i ne mogu biti `NULL` u stvarnim redovima; zato njihova `NULL` vrednost u rezultatu pouzdano pokazuje koja strana nije pronađena.

## 6. Primer sa prodavnicama i zaposlenima

Ako želimo da prikažemo svaku prodavnicu i zaposlene povezane sa njom, prodavnice su sačuvana leva strana:

```sql
SELECT
    s.store_id,
    s.store_name,
    e.employee_id,
    e.first_name,
    e.last_name
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
ORDER BY s.store_id, e.employee_id;
```

Rezultat u ovoj kopiji ima 37 redova, jer prodavnice imaju više zaposlenih. Postoji šest prodavnica i svaka ima najmanje jednog zaposlenog. Da izdvojimo prodavnice bez zaposlenih, koristimo isti anti-join obrazac:

```sql
SELECT
    s.store_id,
    s.store_name
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
WHERE e.employee_id IS NULL
ORDER BY s.store_id;
```

Ovaj upit trenutno vraća nula redova. To je validan rezultat koji kaže da u proveravanoj kopiji svaka prodavnica ima bar jednog zaposlenog; nula redova sama po sebi ne znači da je SQL neispravan.

## 7. Česte greške i rubni slučajevi

- **Pogrešna strana se čuva.** Pre pisanja upita odredi da li zahtev traži sve redove iz leve, desne ili obe tabele; tek onda izaberi tip spoja i redosled tabela.
- **Filter u `WHERE`-u uklanja NULL-dopunjene redove.** Ako želiš da sačuvaš levu stranu, uslov za desnu tabelu proveri u `ON`-u, osim kada namerno želiš samo redove sa poklapanjem.
- **Proverava se kolona koja može legitimno biti `NULL`.** Za anti-join koristi primarni ključ ili kolonu za koju šema garantuje `NOT NULL`.
- **Ponovljeni ID se proglašava greškom.** Ako se jedan proizvod pojavljuje u više stavki, `LEFT JOIN` vraća po jedan red za svaku stavku; ponovljeni `product_id` opisuje više poklapanja.
- **`FULL OUTER JOIN` se sužava bez namere.** Uslov poput `WHERE p.product_id IS NULL OR s.supplier_id IS NULL` prikazuje samo nepoklopljene redove, ne ceo rezultat punog spoja.
- **Broj redova se meša sa brojem roditelja.** Kod spoja jedan-prema-više broj rezultujućih redova može biti veći od broja sačuvanih roditelja. Kasnije, pri agregiranju, `COUNT(*)` broji rezultujuće redove, a `COUNT(e.employee_id)` broji samo poklopljene zaposlene.
- **NULL iz spoja se meša sa NULL-om u tabeli.** `NULL` koji nastane zato što druga strana nema odgovarajući red postoji samo u rezultatu upita; izvorna tabela ostaje neizmenjena.

## 8. PostgreSQL i SQLite

PostgreSQL podržava `LEFT`, `RIGHT` i `FULL OUTER JOIN`. SQLite ih podržava počev od verzije 3.39.0; na starijem SQLite-u `RIGHT` i `FULL OUTER JOIN` nisu dostupni. Ako pokrećeš SQLite primer u različitim programima, proveri verziju baš onog SQLite runtime-a koji izvršava upit pomoću `SELECT sqlite_version()`.

Razlika u tipu datuma utiče na filter oktobra: u SQLite izvoru je `order_date` tekst oblika `YYYY-MM-DD`, dok je u PostgreSQL Brightwater šemi tip `date`. Zato PostgreSQL primer koristi `DATE` literale i poređenje opsega, a ne `LIKE '2026-10%'`. Koncept očuvanja redova, `ON`/`WHERE` ponašanje i anti-join obrazac prenose se između sistema.

## Vežbe

1. Prikaži proizvode i stavke porudžbina, a zatim izdvoji proizvode bez stavki. Zašto je `oi.order_id` pouzdan pokazatelj nepoklapanja?
2. Uporedi datumski uslov za oktobar u `WHERE`-u i u `ON`-u. Objasni zašto prvi oblik ne čuva svih 500 kupaca.
3. Izbroj oktobarske porudžbine sa i bez `customer_id`. Zašto ih ima 135 u tabeli `orders`, a samo 119 se poklapa sa kupcem?
4. Prepiši `customers RIGHT JOIN orders` kao `orders LEFT JOIN customers`. Koja tabela mora ostati sačuvana i gde se njene kolone nalaze?
5. Pokreni `FULL OUTER JOIN` nad proizvodima i dobavljačima, pa izdvoji nepoklopljene redove. Zašto uslov koristi `OR`?
6. Prikaži sve prodavnice i zaposlene, pa traži prodavnice bez zaposlenih. Kako tumačiš prazan rezultat anti-join upita?
7. Objasni zašto `COUNT(*)` i `COUNT(e.employee_id)` mogu dati različite odgovore posle `LEFT JOIN`-a.

Kompletni read-only SQL primeri nalaze se u [SQL vežbi](../sql/09_joining_and_relationships_UPDATED/03_postgresql_left_right_and_full_outer_join.sql).

## Veza sa SQLAlchemy 2.0

Izvršivi [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/09_joining_and_relationships_UPDATED/03_left_right_and_full_outer_join.py) koristi postojeće modele i `SessionLocal` iz [Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md). `Select.outerjoin()` gradi levi spoljni spoj, a `.join(..., full=True)` puni spoljni spoj. Desni spoj se može izraziti kao levi spoj sa obrnutim redosledom tabela; ne pozivamo `create_all()` i ne menjamo kursnu bazu.

Za kupce i porudžbine, `Customer.orders.and_(...)` dodaje dodatni kriterijum u SQL `ON` uslov mapirane relacije. Python vrednosti `date(2026, 10, 1)` i `date(2026, 11, 1)` vezuju se kao datumski parametri, umesto da se datum obrađuje kao tekstualni obrazac. Za anti-join koristi se `.is_(None)`, a za izdvajanje nepoklopljenih redova punog spoja kriterijumi se kombinuju sa `or_()`.

Primeri su read-only i koriste PostgreSQL sesiju podešenu sa `default_transaction_read_only=on`. Pokretanje je opisano u [README-u SQLAlchemy Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md).
