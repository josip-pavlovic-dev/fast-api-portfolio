# 06 — `GROUP BY`, `HAVING` i `GROUP_CONCAT()`

## Cilj lekcije

`GROUP BY` deli ulazne redove u grupe, a agregatne funkcije računaju po jedan rezultat za svaku grupu. `HAVING` zatim može da odbaci grupe na osnovu izračunatih agregata. SQLite funkcija `GROUP_CONCAT()` dodatno može da spoji tekstualne vrednosti iz redova jedne grupe u jednu listu.

Koristićemo Brightwater radnu bazu za brojanje porudžbina po kanalu, pronalaženje kupaca sa najmanje 12 porudžbina, prikaz zaposlenih po prodavnici i brojanje porudžbina po statusu. Baza je proveravana isključivo read-only.

Prethodna lekcija: [agregatne funkcije `COUNT`, `SUM`, `AVG`, `MIN` i `MAX`](./05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md).

Materijal je pripremljen prema [transkriptu](../transcripts/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat_transcript.txt) i [kursnom SQL primeru](<../07_course_updates_intro/SQLite_course_lesson_files/2 SQL from each lesson/2 Joining and summarizing/19_group_by.sql>). Za detaljnije objašnjenje opštih rubnih slučajeva pogledaj [`GROUP BY`](../06_sqlite_aggregate_functions/08_sqlite_GROUP_BY_clause.md), [`HAVING`](../06_sqlite_aggregate_functions/09_sqlite_HAVING_clause.md) i [`GROUP_CONCAT()`](../06_sqlite_aggregate_functions/07_sqlite_GROUP_CONCAT_function.md) iz oblasti 06. Rešeni primeri ove lekcije su u [playground SQL skripti](../playground/sql/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.sql).

---

## 1. Kako `GROUP BY` pravi grupe

Uobičajeni oblik upita sa grupisanjem je:

```sql
SELECT
    grupni_izraz,
    agregatna_funkcija(vrednost) AS rezultat
FROM tabela
WHERE uslov_za_ulazne_redove
GROUP BY grupni_izraz
HAVING uslov_za_grupe
ORDER BY rezultat;
```

Za razumevanje upita koristi ovaj logički redosled:

1. `FROM` i `JOIN` odrede ulazne redove.
2. `WHERE` odbaci ulazne redove koji ne ispunjavaju uslov.
3. `GROUP BY` podeli preostale redove prema vrednostima grupnih izraza.
4. Agregatne funkcije izračunaju rezultate unutar svake grupe.
5. `HAVING` odbaci cele grupe.
6. `SELECT` odredi izlazne vrednosti, a `ORDER BY` sortira rezultatne redove.

Ovo je logički model za razumevanje, a ne obećanje o redosledu kojim će SQLite fizički izvršiti svaki korak; optimizator može izabrati drugačiji plan.

### Broj porudžbina po kanalu

Jedan red u `orders` predstavlja jednu porudžbinu. Ovaj upit pravi grupu za svaki kanal i broji porudžbine unutar grupe:

```sql
SELECT
    channel,
    COUNT(*) AS order_count
FROM orders
GROUP BY channel
ORDER BY order_count DESC, channel;
```

U `brightwater_practice.db` rezultat je:

| channel | order_count |
| ------- | ----------: |
| Store   |        1883 |
| Online  |        1360 |
| Phone   |         170 |

Zbir je 3413 porudžbina. Transkript navodi 1083 porudžbine za `Store`, što bi zajedno sa brojevima za `Online` i `Phone` dalo ukupno 2613. To se ne slaže sa proveravanom radnom kopijom, pa ovde prikazujemo rezultat dobijen iz stvarne baze. Agregatni rezultati zavise od verzije podataka; ako koristiš drugu kopiju, pokreni isti upit nad njom.

`GROUP BY channel` sam po sebi ne obećava redosled grupa. `ORDER BY order_count DESC, channel` sortira ih po broju, a naziv kanala razrešava izjednačenja.

### Grupisanje po više vrednosti

Kada navedeš više grupnih izraza, grupa je određena njihovom kombinacijom:

```sql
SELECT
    channel,
    status,
    COUNT(*) AS order_count
FROM orders
GROUP BY channel, status
ORDER BY channel, status;
```

Ovaj upit daje jedan red po paru `(channel, status)`, ne zasebne rezultate za kanal i status nezavisno. Grupni izrazi mogu biti kolone ili izrazi nad kolonama. U izveštajima je obično jasnije navesti pun izraz u `GROUP BY` nego se oslanjati na poziciju poput `GROUP BY 1`.

### `NULL` i prazne grupe

`GROUP BY` ne uklanja redove čiji je grupni izraz `NULL`. Svi redovi sa `NULL` u istom grupnom izrazu pripadaju jednoj grupi. Ako želiš da ih izostaviš, filtriraj ih pre grupisanja pomoću `WHERE kolona IS NOT NULL`.

Grupisani upit vraća samo grupe koje zaista imaju ulazne redove. Ne vraća automatski nulti broj za svaku moguću kategoriju. Ako `WHERE` ukloni sve redove, rezultat sa `GROUP BY` nema nijedan red.

Tekstualne grupne vrednosti porede se prema pravilima poređenja i kolaciji izraza. Ako je namera da se, na primer, `Store` i `store` tretiraju isto, navedi odgovarajuću kolaciju ili normalizuj vrednosti eksplicitno; nemoj pretpostaviti da sva pisanja velikih i malih slova čine istu grupu.

---

## 2. Kolone u `SELECT` i SQLite-ove negrupisane vrednosti

U prenosivom SQL-u svaka izabrana vrednost u agregatnom upitu treba da bude ili:

- grupni izraz iz `GROUP BY`; ili
- rezultat agregatne funkcije.

Na primer, u upitu koji grupiše po `channel`, možeš prikazati `channel` i `COUNT(*)`, ali ne i proizvoljni `order_id`:

```sql
SELECT channel, order_id, COUNT(*)
FROM orders
GROUP BY channel;
```

SQLite prihvata ovakav upit kao proširenje, ali `order_id` tada dolazi iz nekog reda unutar grupe i nije definisan kao vrednost koja bi predstavljala ceo kanal. Nemoj se oslanjati na taj rezultat. Napiši upit tako da `SELECT` sadrži samo grupne izraze i agregate.

SQLite ima posebno ponašanje za upit sa tačno jednim ugrađenim `MIN()` ili `MAX()`: neagregatne kolone se obično uzimaju iz reda koji sadrži ekstremnu vrednost. Ipak, ako više redova deli isti minimum ili maksimum, izabrani red nije pouzdan, a više `MIN()`/`MAX()` izraza dodatno komplikuje izbor. Za stabilan rezultat koristi eksplicitan JOIN/podupit i tie-breaker, ili agregiraj kolonu čije značenje je jasno.

---

## 3. `WHERE` filtrira redove, `HAVING` filtrira grupe

`WHERE` se primenjuje pre grupisanja, pa određuje koje će ulazne redove agregat brojati. `HAVING` se primenjuje posle grupisanja i može da koristi agregatne rezultate.

### Kupci sa najmanje 12 porudžbina

```sql
SELECT
    o.customer_id,
    c.first_name,
    c.last_name,
    COUNT(*) AS order_count
FROM orders AS o
JOIN customers AS c
    ON c.customer_id = o.customer_id
WHERE o.customer_id IS NOT NULL
GROUP BY o.customer_id, c.first_name, c.last_name
HAVING COUNT(*) >= 12
ORDER BY order_count DESC, o.customer_id;
```

- `WHERE` bira ulazne porudžbine pre brojanja.
- `GROUP BY` formira po jednu grupu za svakog kupca.
- `COUNT(*)` broji porudžbine u grupi.
- `HAVING COUNT(*) >= 12` zadržava samo grupe sa najmanje 12 porudžbina.
- `ORDER BY` sortira kupce po broju porudžbina, a zatim po ID-ju.

U proveravanoj kopiji upit vraća 10 kupaca: tri imaju po 14 porudžbina, tri po 13, a četiri po 12. Imena su grupisana zajedno sa ID-jem; pošto se grupe za različite kupce ne smeju spojiti čak ni kada imaju isto ime, `customer_id` ostaje deo ključa.

U upitu koji direktno grupiše samo tabelu `orders`, izostavljanje `WHERE customer_id IS NOT NULL` bi napravilo i jednu zajedničku grupu za sve porudžbine bez kupca. Ta grupa bi mogla da zadovolji prag, ali ne bi predstavljala stvarnog kupca. Eksplicitan filter uklanja taj slučaj pre agregiranja.

Nemoj pisati:

```sql
-- Neispravno: agregat se ne može koristiti u WHERE-u.
WHERE COUNT(*) >= 12
```

U tom trenutku SQLite još filtrira pojedinačne redove, a broj grupa još nije izračunat. Uslov koji zavisi od `COUNT`, `SUM`, `AVG` ili drugog agregata pripada u `HAVING`.

### Koristi oba filtera kada je potrebno

`WHERE` i `HAVING` nisu zamene jedan za drugog. Prvi može da smanji ulazne podatke, a drugi da zadrži samo grupe koje ispunjavaju uslov:

```sql
SELECT
    channel,
    COUNT(*) AS order_count
FROM orders
WHERE status = 'Delivered'
GROUP BY channel
HAVING COUNT(*) >= 100
ORDER BY order_count DESC, channel;
```

Ovaj primer prvo broji samo isporučene porudžbine, pa zatim izbacuje kanale sa manje od 100 takvih porudžbina.

### `HAVING` bez eksplicitnog `GROUP BY`

U agregatnom upitu bez `GROUP BY`, svi ulazni redovi čine jednu implicitnu grupu. `HAVING` može da zadrži ili odbaci tu grupu:

```sql
SELECT COUNT(*) AS total_orders
FROM orders
HAVING COUNT(*) > 3000;
```

Ovo nije isto što i `WHERE` i ne znači da se `HAVING` može koristiti kao običan redni filter. Ako se ukloni `GROUP BY` i nema agregatne funkcije, koristi `WHERE` za filtriranje redova.

---

## 4. `GROUP_CONCAT()` pravi listu vrednosti

`GROUP_CONCAT(X)` konkatenira nenulte vrednosti `X`; podrazumevani separator je zarez bez razmaka. `GROUP_CONCAT(X, separator)` koristi zadati separator. Duplikati se zadržavaju, a `NULL` vrednosti se preskaču. Ako nema nijedne nenulte vrednosti, rezultat je `NULL`. Prazan string nije `NULL` i učestvuje kao prazna stavka.

Bez `GROUP BY`, funkcija može da spoji sve vrednosti iz jednog skupa u jedan string. Sa `GROUP BY`, pravi zasebnu listu za svaku grupu.

### Zaposleni po prodavnici

```sql
SELECT
    s.store_id,
    s.store_name,
    COUNT(e.employee_id) AS assigned_employee_count,
    GROUP_CONCAT(
        e.first_name,
        ', ' ORDER BY e.last_name, e.first_name, e.employee_id
    ) AS team
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
GROUP BY s.store_id, s.store_name
ORDER BY s.store_id;
```

- `LEFT JOIN` zadržava sve prodavnice, čak i prodavnicu bez zaposlenih.
- `COUNT(e.employee_id)` broji stvarno pronađene zaposlene; `COUNT(*)` bi u grupi bez zaposlenih ipak izbrojao red koji je napravio `LEFT JOIN`.
- `GROUP_CONCAT()` pravi tekstualni spisak imena za svaki `store_id`.
- Grupisanje uključuje ID i naziv, jer je ID ključ prodavnice i nazivi ne treba unapred da se pretpostave jedinstvenim.
- `ORDER BY` unutar `GROUP_CONCAT()` određuje redosled elemenata u svakom spisku. `ORDER BY` na kraju upita sortira prodavnice, ne imena u samom stringu.

U proveravanoj bazi postoji šest prodavnica i svih šest imaju dodeljene zaposlene. Četiri zapisa zaposlenih imaju `store_id IS NULL`, pa nisu članovi tima nijedne konkretne prodavnice. Ako bi prodavnica imala nula zaposlenih, `LEFT JOIN` bi je sačuvao, broj bi bio `0`, a `team` bi bio `NULL`.

SQLite ne garantuje redosled ulaza u agregat ako agregat nema svoj `ORDER BY`. Spoljašnji `ORDER BY s.store_id` ne sortira elemente unutar `team`. Sintaksa za `ORDER BY` unutar agregata dostupna je od SQLite 3.44.0. Proveravani CLI koristi SQLite 3.54.1, a Python `sqlite3` — SQLite 3.45.1; oba podržavaju ovaj primer. Proveri verziju svog klijenta sa:

```sql
SELECT sqlite_version();
```

### Česte zamke kod `GROUP_CONCAT()`

- **Pretpostaviš redosled bez unutrašnjeg `ORDER BY`:** redosled vrednosti nije garantovan.
- **Koristiš `DISTINCT` i prilagođeni separator direktno:** SQLite zahteva da `DISTINCT` agregat ima jedan argument, pa je oblik `GROUP_CONCAT(DISTINCT value, ' | ')` neispravan. Ako su potrebni jedinstveni elementi i separator, izdvoji jedinstvene vrednosti u podupitu pa ih konkateniraj. Detalji i primer su u [lekciji o `GROUP_CONCAT()`](../06_sqlite_aggregate_functions/07_sqlite_GROUP_CONCAT_function.md).
- **Spajaš više tabelarnih veza pre agregiranja:** ako JOIN umnoži redove, imena se mogu ponoviti u listi. Proveri granularnost ulaznih redova pre nego što posegneš za `DISTINCT`.
- **Očekuješ da string može biti proizvoljno dug:** rezultat podleže ograničenju dužine SQLite-a; veoma veliki string može izazvati grešku.

---

## 5. Zadatak iz transkripta: broj porudžbina po statusu

Prvo izračunaj broj za svaki status:

```sql
SELECT
    status,
    COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY order_count DESC, status;
```

U proveravanoj kopiji postoje:

| status     | order_count |
| ---------- | ----------: |
| Delivered  |        3097 |
| Cancelled  |         201 |
| Returned   |          96 |
| Processing |          13 |
| Shipped    |           6 |

Zatim zadrži samo statuse sa **više od** 100 porudžbina:

```sql
SELECT
    status,
    COUNT(*) AS order_count
FROM orders
GROUP BY status
HAVING COUNT(*) > 100
ORDER BY order_count DESC, status;
```

Rezultat su `Delivered` sa 3097 i `Cancelled` sa 201 porudžbinom. `> 100` je strogo poređenje, pa grupa sa tačno 100 ne bi bila uključena; za najmanje 100 koristi `>= 100`.

---

## 6. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [06_GROUP_BY_HAVING_and_group_concat.py](../sqlalchemy_brightwater/playground/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Grupiši porudžbine po kanalu, dodaj `HAVING` uslov za broj i uporedi ga sa `WHERE`. Da li `group_concat` garantuje redosled bez izričitog uređivanja?

U SQLAlchemy 2.0, `Select.group_by()` gradi `GROUP BY`, `Select.having()` gradi `HAVING`, a `func` poziva SQL agregatne funkcije. Primeri pretpostavljaju da modeli iz `sqlalchemy_brightwater` i `SessionLocal` postoje:

```python
from sqlalchemy import func, select

from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee, Order, Store

orders_by_channel = (
    select(Order.channel, func.count().label("order_count"))
    .group_by(Order.channel)
    .order_by(func.count().desc(), Order.channel)
)

frequent_customers = (
    select(Order.customer_id, func.count().label("order_count"))
    .where(Order.customer_id.is_not(None))
    .group_by(Order.customer_id)
    .having(func.count() >= 12)
    .order_by(func.count().desc(), Order.customer_id)
)

teams_by_store = (
    select(
        Store.store_id,
        Store.store_name,
        func.count(Employee.employee_id).label("employee_count"),
        func.group_concat(Employee.first_name, ", ").label("team"),
    )
    .select_from(Store)
    .outerjoin(Store.employees)
    .group_by(Store.store_id, Store.store_name)
    .order_by(Store.store_id)
)

with SessionLocal() as session:
    print(session.execute(orders_by_channel).all())
    print(session.execute(frequent_customers).all())
    print(session.execute(teams_by_store).all())
```

SQLAlchemy izrazi odgovaraju istim pravilima kao SQL: `.where()` filtrira ulazne redove, `.group_by()` formira grupe, a `.having()` filtrira agregatne rezultate. `func.group_concat()` poziva SQLite funkciju. Ovaj ORM primer ne navodi `ORDER BY` unutar `group_concat`, zato redosled imena u `team` stringu nije garantovan; za deterministički spisak koristi SQL sintaksu prikazanu iznad ili odgovarajući SQLAlchemy izraz za agregatni redosled u verziji/dijalektu koji to podržava. Svi upiti su samo za čitanje, a podrazumevana `SessionLocal` konekcija je read-only.
