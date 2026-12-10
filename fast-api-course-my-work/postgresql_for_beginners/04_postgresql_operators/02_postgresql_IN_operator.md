# 02 — `IN` i `NOT IN` u PostgreSQL-u

## Cilj lekcije

`IN` je SQL uslov za proveru članstva: proverava da li je leva vrednost jednaka nekom članu zagrađene liste ili vrednosti koju vrati **podupit** — `SELECT` ugnježden unutar drugog upita. `NOT IN` negira konačan rezultat, ali zbog trovalentne logike negacija ne znači uvek „vrednost nije pronađena“. `NULL` je oznaka da vrednost nedostaje ili nije poznata, a ne obična vrednost koja se može porediti operatorom `=`. U ovoj lekciji radićemo sa PostgreSQL Chinook bazom i razjasniti:

- kako se `IN` koristi u `WHERE`, klauzuli koja filtrira redove;
- kako se lista razlikuje od podupita;
- šta se dešava kada se pojavi `NULL`;
- zašto PostgreSQL odbija praznu listu `IN ()`;
- kada je `NOT EXISTS` — provera da li odgovarajući red ne postoji — praktičniji od `NOT IN`, i kako PostgreSQL-ov niz (uređena kolekcija elemenata istog tipa) može da se proveri pomoću `= ANY(array)`, uslova koji poredi vrednost sa svakim elementom;

- kako se ponašanje povezuje sa SQLite-om i SQLAlchemy-jem 2.0, Python alatom za sastavljanje SQL upita i mapiranje klasa na tabele.

Za zajedničku polaznu tačku pogledaj SQLite lekciju [`IN` operator](../../sqlite_for_beginners/04_some_sqlite_operators/02_sqlite_IN_operator.md) i PostgreSQL lekciju o [`WHERE`](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md). Lekcija koja prethodi ovoj obrađuje [`BETWEEN`](./01_postgresql_BETWEEN_operator.md).

---

## Šta znači `IN`

Opšti oblik sa listom vrednosti je:

```sql
izraz IN (vrednost_1, vrednost_2, ...)
```

U `WHERE` uslovu, na primer:

```sql
SELECT kolone
FROM tabela
WHERE izraz IN (vrednost_1, vrednost_2, ...);
```

Za svaki red PostgreSQL poredi levu vrednost sa vrednostima u listi operatorom jednakosti. Ako bar jedno poređenje vrati `TRUE`, ceo `IN` je `TRUE`; ako nijedno poređenje nije `TRUE`, rezultat je `FALSE` samo kada su sva poređenja poznata, a u prisustvu nerešenog poređenja sa `NULL` može biti `UNKNOWN` (prikazan kao `NULL`). `WHERE` zadržava samo redove čiji uslov je `TRUE`, pa se i `FALSE` i `UNKNOWN` redovi izostavljaju, iako su to različiti logički rezultati.

Za listu bez `NULL`, uslov:

```sql
media_type_id IN (1, 2)
```

ima isto logičko značenje kao:

```sql
media_type_id = 1 OR media_type_id = 2
```

`IN` je obično pregledniji kada porediš jednu kolonu sa više mogućih vrednosti. To samo po sebi ne garantuje brže izvršavanje: PostgreSQL **planer upita** je komponenta koja procenjuje alternative i bira redosled i način čitanja podataka; može različite oblike uslova obraditi slično, a izbor plana zavisi od upita i statistika — sažetih podataka o veličini tabele i raspodeli vrednosti.

---

## Primer sa Chinook podacima

U PostgreSQL šemi kolona je `media_type_id` u `snake_case` obliku — malim slovima, sa donjim crtama između reči — a ne SQLite naziv `MediaTypeId`:

```sql
SELECT track_id, name, media_type_id
FROM tracks
WHERE media_type_id IN (1, 2)
ORDER BY name, track_id
LIMIT 5;
```

U lokalnoj `chinook_postgresql_practice` bazi ovaj upit vraća prvih pet rezultata:

| `track_id` | `name`                      | `media_type_id` |
| ---------: | --------------------------- | --------------: |
|       1268 | `01 - Prowler`              |               1 |
|       1269 | `02 - Sanctuary`            |               1 |
|       1270 | `03 - Remember Tomorrow`    |               1 |
|       1271 | `04 - Running Free`         |               1 |
|       1272 | `05 - Phantom of the Opera` |               1 |

U toj radnoj kopiji uslov odgovara ukupno 3.271 numeri:

```sql
SELECT count(*) AS matching_tracks
FROM tracks
WHERE media_type_id IN (1, 2);
```

`LIMIT 5` ograničava broj vraćenih redova; ne menja `IN` uslov. Lista `(1, 2)` takođe **ne određuje redosled izlaza**. Za predvidiv redosled koristi `ORDER BY`; ovde `track_id` služi kao dodatni kriterijum ako se nazivi ponavljaju.

Lista može sadržati tekstualne vrednosti:

```sql
SELECT customer_id, first_name, last_name, country
FROM customers
WHERE country IN ('Brazil', 'Canada')
ORDER BY country, last_name, customer_id;
```

Tekstualni literali pišu se u jednostrukim navodnicima. PostgreSQL svakoj koloni dodeljuje deklarisan tip i za poređenje pronalazi odgovarajući operator jednakosti; neke kompatibilne tipove može implicitno da uskladi, ali ne može proizvoljno da poredi, na primer, celobrojni `media_type_id` sa tekstualnim `'one'`. **Vezani parametar** (_bind parameter_) je vrednost koju aplikacija šalje odvojeno od SQL teksta, umesto da je konkatenira u SQL; drajver baze podataka — biblioteka koja prosleđuje upite i vrednosti između aplikacije i servera — prenosi vrednost sa njenim tipom, a PostgreSQL je proverava prema izrazu. U aplikaciji zato koristi tipizirane parametre umesto umetanja korisničkog teksta u upit.

Tekstualni `IN` koristi pravila jednakosti za tekst, a ta pravila mogu zavisiti od **kolacije** — pravila za poređenje i sortiranje teksta. Uz eksplicitnu kolaciju `"C"`, velika i mala slova su različite vrednosti:

```sql
SELECT
    ('Brazil'::text COLLATE "C") IN (
        'Brazil'::text COLLATE "C",
        'Canada'::text COLLATE "C"
    ) AS exact_match,
    ('brazil'::text COLLATE "C") IN (
        'Brazil'::text COLLATE "C",
        'Canada'::text COLLATE "C"
    ) AS case_mismatch;
```

Prvi izraz vraća `TRUE`, a drugi `FALSE`. `IN` nije pretraga obrasca: `LIKE` proverava tekstualni obrazac, a PostgreSQL-ov `ILIKE` je varijanta `LIKE` koja ne razlikuje velika i mala slova; za proveru da li tekst počinje određenim nizom koristi odgovarajući obrazac umesto `IN`.

---

## `IN` sa podupitom

Umesto ručno upisane liste, `IN` može da proveri vrednost prema jednoj koloni koju vraća podupit:

```sql
SELECT t.track_id, t.name
FROM tracks AS t
WHERE t.track_id IN (
    SELECT ii.track_id
    FROM invoice_items AS ii
    WHERE ii.invoice_id = 1
)
ORDER BY t.track_id;
```

Unutrašnji upit vraća `track_id` vrednosti koje se pojavljuju na računu 1, a spoljašnji upit bira odgovarajuće numere iz `tracks`. U lokalnoj bazi rezultat su numere sa ID-jevima 2 i 4.

Leva strana je jedan izraz, pa podupit u ovom obliku mora vratiti **jednu kolonu**; može vratiti nula, jedan ili više redova. To nije „skalarni podupit“ u SQL terminologiji, jer skalarni podupit vraća najviše jedan red, dok ovaj podupit sme vratiti više redova. PostgreSQL podržava i poređenja redova, gde se uparuje više vrednosti sa više kolona, ali to je izvan obima ove lekcije.

Duplikati u listi ili podupitu ne dupliraju redove spoljnog upita: `IN` samo proverava da li postoji bar jedno poklapanje. `JOIN` spaja redove dve ulazne relacije na osnovu uslova; ako za jedan spoljašnji red postoji više poklapanja, `JOIN` može proizvesti više rezultujućih redova.

---

## `NULL` i trovalentna logika

SQL boolean (_logički_) izraz ima tri moguća ishoda: `TRUE`, `FALSE` ili `UNKNOWN`. `NULL` označava nepoznatu ili nedostajuću vrednost, pa poređenje sa njom — čak i `NULL = NULL` — ne daje `TRUE`, već `UNKNOWN`, prikazan kao `NULL`. Za proveru da li je vrednost nedostajuća koristi `IS NULL`, jer `= NULL` takođe daje `UNKNOWN`. U `IN` listi važe sledeća pravila:

| Izraz                     | Rezultat | Razlog                                                        |
| ------------------------- | -------- | ------------------------------------------------------------- |
| `2 IN (1, 2, NULL)`       | `TRUE`   | Postoji poznato poklapanje sa `2`.                            |
| `1 IN (1, NULL)`          | `TRUE`   | Poznato poklapanje je dovoljno čak i uz drugi `NULL`.         |
| `3 IN (1, 2)`             | `FALSE`  | Nijedno poređenje nije tačno niti nepoznato.                  |
| `3 IN (1, 2, NULL)`       | `NULL`   | Nema poznatog poklapanja, a poređenje sa `NULL` je nepoznato. |
| `3 NOT IN (1, 2, NULL)`   | `NULL`   | `NOT` ne pretvara nepoznato u tačno.                          |
| `3 NOT IN (1, 2)`         | `TRUE`   | Nema poklapanja i lista ne sadrži `NULL`.                     |
| `NULL::integer IN (1, 2)` | `NULL`   | Nije poznato da li nepoznata vrednost pripada listi.          |

Ovo možeš proveriti u `psql`-u, PostgreSQL-ovom interaktivnom komandno-linijskom klijentu:

```text
\pset null '[NULL]'
```

```sql
SELECT
    2 IN (1, 2, NULL::integer) AS match_with_null,
    3 IN (1, 2, NULL::integer) AS miss_with_null,
    3 NOT IN (1, 2, NULL::integer) AS not_in_with_null,
    3 NOT IN (1, 2) AS not_in_without_null,
    NULL::integer IN (1, 2) AS null_left_operand;
```

U PostgreSQL-u su rezultati tipa `boolean`; `psql` ih obično prikazuje kao `t` i `f`. `\pset null '[NULL]'` menja samo tekstualni prikaz vrednosti `NULL` u `psql`-u. To je `psql` meta-komanda, nije SQL i ne menja podatke.

Tok odlučivanja za `IN` može se sažeti ovako:

```mermaid
flowchart TD
    start["Uporedi vrednost reda sa članovima liste"] --> match{"Da li je neko poređenje TRUE?"}
    match -->|Da| yes["IN vraća TRUE"]
    match -->|Ne| unknown{"Da li je neko poređenje UNKNOWN zbog NULL?"}
    unknown -->|Da| null_result["IN vraća UNKNOWN / NULL"]
    unknown -->|Ne| no["IN vraća FALSE"]
    yes --> where_yes["WHERE zadržava red"]
    null_result --> where_no["WHERE ne zadržava red"]
    no --> where_no
```

`NOT IN` negira **ceo** rezultat `IN`: `NOT TRUE` je `FALSE`, `NOT FALSE` je `TRUE`, a `NOT UNKNOWN` ostaje `UNKNOWN`. Zato `NOT IN` nije bezbedan način za pronalaženje „vrednosti koje se ne pojavljuju“ ako lista ili podupit može da vrati `NULL`.

```mermaid
flowchart LR
    in_true["IN = TRUE"] --> not_false["NOT IN = FALSE"]
    in_false["IN = FALSE"] --> not_true["NOT IN = TRUE"]
    in_unknown["IN = UNKNOWN"] --> not_unknown["NOT IN = UNKNOWN"]
```

Primer koji pokazuje zamku podupita koristi **CTE** (_Common Table Expression_): imenovani privremeni rezultat definisan klauzulom `WITH`, dostupan samo tokom jedne naredbe. Ovde CTE pravi nekoliko test-vrednosti bez menjanja Chinook tabela:

```sql
WITH candidates(value) AS (
    VALUES (1::integer), (2::integer), (NULL::integer)
)
SELECT
    3 NOT IN (SELECT value FROM candidates) AS not_in_with_null,
    3 NOT IN (
        SELECT value
        FROM candidates
        WHERE value IS NOT NULL
    ) AS not_in_after_removing_null;
```

Prvi rezultat je `NULL`, a drugi `TRUE`. Ako koristiš `NOT IN` nad podupitom, proveri da li rezultat može sadržati `NULL`; po potrebi ga ukloni uslovom `IS NOT NULL`.

---

## Kada razmotriti `NOT EXISTS`

`EXISTS` je predikat koji vraća `TRUE` ako njegov podupit vrati bar jedan red; vrednosti iz `SELECT` liste podupita nisu bitne, pa se često piše `SELECT 1`. `NOT EXISTS` je tačan kada podupit ne vrati nijedan red. Kada poslovno pitanje glasi „prikaži redove za koje ne postoji odgovarajući povezani red“, `NOT EXISTS` često jasnije izražava nameru i izbegava zamku `NULL` vrednosti u nepoklopljenom rezultatu `NOT IN`.

```sql
SELECT t.track_id, t.name
FROM tracks AS t
WHERE NOT EXISTS (
    SELECT 1
    FROM invoice_items AS ii
    WHERE ii.track_id = t.track_id
)
ORDER BY t.track_id
LIMIT 5;
```

Podupit je **korelisan** zato što koristi `t.track_id` iz spoljašnjeg upita; logički uslov se proverava u odnosu na vrednost iz svakog spoljašnjeg reda, iako planer može optimizovati fizičko izvršavanje. Uslov traži povezani red sa istim `track_id`, a `NOT EXISTS` zadržava numeru kada takav red ne postoji. `NULL` vrednost u nekom nepovezanom redu ne može sama po sebi da učini rezultat `NOT EXISTS` nepoznatim.

Ako i spoljašnji ključ i vrednosti u podupitu garantovano nisu `NULL`, `NOT IN` i odgovarajući `NOT EXISTS` često izaberu iste redove. Ne pretpostavljaj da su uvek zamenljivi: `NOT IN` može postati `UNKNOWN` zbog `NULL` iz rezultata podupita, dok će `NOT EXISTS` za spoljašnju `NULL` vrednost vratiti `TRUE` ako nijedno poređenje ne pronađe red. Poslovno pravilo treba da odredi da li takve spoljašnje redove treba zadržati.

Ovaj CTE primer upoređuje rezultate kada desni skup sadrži `NULL` i kada je leva vrednost `NULL`:

```sql
WITH outer_values(value) AS (
    VALUES (1::integer), (NULL::integer)
),
candidates(value) AS (
    VALUES (2::integer), (NULL::integer)
)
SELECT
    o.value,
    o.value NOT IN (SELECT c.value FROM candidates AS c) AS not_in_result,
    NOT EXISTS (
        SELECT 1
        FROM candidates AS c
        WHERE c.value = o.value
    ) AS not_exists_result
FROM outer_values AS o
ORDER BY o.value;
```

Oba `not_in_result` ishoda su `NULL`, dok je `not_exists_result` za oba reda `TRUE`: `NOT IN` postaje `UNKNOWN` zbog kandidatskog `NULL`, a obična jednakost `NULL = NULL` nije `TRUE`, pa korelisani podupit ne nađe poklapanje. Ako `NULL` ne treba da bude uključen, dodaj `o.value IS NOT NULL` u spoljašnji `WHERE`; ako poslovna logika zahteva da se dve `NULL` vrednosti smatraju jednakim, PostgreSQL-ov `IS NOT DISTINCT FROM` poredi ih kao jednake čak i kada su obe `NULL`.

---

## Prazna lista i PostgreSQL nizovi

PostgreSQL sintaksa za listu zahteva najmanje jedan izraz, pa je `IN ()` sintaksna greška. SQLite prihvata ovu konstrukciju, ali njeno korišćenje nije prenosivo. Aplikacija koja dinamički pravi listu zato mora unapred da definiše šta prazan ulaz znači: „ne vrati nijedan red“ i „ne primenjuj filter“ različita su ponašanja.

Prazan rezultat podupita nije isto što i prazna lista literala. `IN (SELECT ...)` je validan i kada podupit vrati nula redova; tada nema poklapanja, pa `IN` je `FALSE`, a `NOT IN` je `TRUE`, čak i ako je leva vrednost `NULL`:

```sql
SELECT
    3 IN (SELECT 1 WHERE FALSE) AS in_empty_subquery,
    3 NOT IN (SELECT 1 WHERE FALSE) AS not_in_empty_subquery,
    NULL::integer IN (SELECT 1 WHERE FALSE) AS null_in_empty_subquery,
    NULL::integer NOT IN (SELECT 1 WHERE FALSE) AS null_not_in_empty_subquery;
```

PostgreSQL takođe ima tip **niz** (_array_), uređenu kolekciju elemenata istog tipa. `ARRAY[1, 2]::integer[]` je niz celih brojeva, a `ARRAY[]::integer[]` je prazan niz čiji je tip eksplicitno zadat. Izraz `vrednost = ANY(niz)` poredi levu vrednost sa elementima niza i vraća `TRUE` ako je bar jedno poređenje tačno; `ALL` vraća `TRUE` samo ako su sva poređenja tačna:

```sql
SELECT
    1 = ANY (ARRAY[1, 2]::integer[]) AS match_in_array,
    3 = ANY (ARRAY[1, 2]::integer[]) AS no_match_in_array,
    1 = ANY (ARRAY[]::integer[]) AS no_match_in_empty_array;
```

Rezultati su `TRUE`, `FALSE` i `FALSE`. Prazan niz ne sadrži nijedan element za poređenje, pa `= ANY(empty_array)` vraća `FALSE`; to važi i kada je leva vrednost `NULL`. Nasuprot tome, niz koji je sam `NULL`, leva vrednost `NULL` uz neprazan niz ili `NULL` element bez poznatog poklapanja mogu proizvesti `UNKNOWN`. `= ANY(array)` je PostgreSQL poređenje nad nizom, a ne samo drugi zapis za listu literala.

`ANY` traži bar jedno tačno poređenje, a `ALL` zahteva da svako poređenje bude tačno; oba operatora mogu proizvesti `UNKNOWN` kada rezultat zavisi od `NULL`. Sledeći primer obuhvata poklapanje uz `NULL`, nepoklapanje uz `NULL` i prazne nizove:

```sql
SELECT
    1 = ANY (ARRAY[1, NULL]::integer[]) AS match_despite_null,
    3 = ANY (ARRAY[1, NULL]::integer[]) AS no_match_with_null,
    3 = ANY (ARRAY[]::integer[]) AS empty_array,
    NULL::integer = ANY (ARRAY[]::integer[]) AS null_left_empty_array,
    3 <> ALL (ARRAY[]::integer[]) AS all_over_empty_array,
    3 = ANY (NULL::integer[]) AS null_array;
```

Rezultati su `TRUE`, `NULL`, `FALSE`, `FALSE`, `TRUE` i `NULL`. `ANY` znači „bar jedno poređenje“, dok `ALL` znači „sva poređenja“; zato je `<> ALL(empty_array)` tačno, jer prazan niz nema nijedan element koji bi prekršio uslov. `NOT IN` je logički ekvivalentan negaciji celog `IN` izraza, odnosno izrazu `<> ALL` nad istim skupom, pa nasleđuje ista pravila za `NULL`.

Za listu koju aplikacija prosleđuje u upit:

- SQLAlchemy `.in_(values)` proširuje listu u vezane parametre i prazan Python spisak predstavlja uslovom koji ne bira nijedan red; `.not_in([])` odgovara uslovu koji ne isključuje nijedan red;

- pri slanju jednog PostgreSQL niza kao jednog bind parametra koristi se `= ANY(array_parameter)`;
- nemoj samostalno konkatenirati korisničke vrednosti u SQL tekst.

`ANY` nad PostgreSQL nizom je specifičan za PostgreSQL; `IN` lista i podupit su prenosiviji oblici. Tačno značenje prazne liste definiši u aplikaciji i nemoj automatski uklanjati `WHERE` filter ako bi to nenamerno prikazalo sve redove.

---

## `IN` u `CHECK` ograničenju

**Ograničenje** (_constraint_) je pravilo definisano u šemi koje baza proverava pri upisu ili izmeni reda. `CHECK` ograničenje prihvata red kada izraz vrati `TRUE` ili `UNKNOWN`, a odbija ga kada vrati `FALSE`; zato `IN` može da ograniči dozvoljene vrednosti kolone:

```sql
status text NOT NULL
    CHECK (status IN ('open', 'in_progress', 'done'))
```

`NOT NULL` je zasebno ograničenje koje odbija svaki red sa nedostajućom vrednošću; potrebno je zato što bi `status IN (...)` za `status = NULL` vratio `UNKNOWN`, a samo `CHECK` bi takav red prihvatio. Primer je deo definicije kolone, ne samostalna naredba i ne treba ga pokretati nad postojećom Chinook bazom.

---

## Poređenje sa SQLite-om

| Tema                                      | PostgreSQL                                                                    | SQLite                                                    |
| ----------------------------------------- | ----------------------------------------------------------------------------- | --------------------------------------------------------- |
| Uobičajen `IN` i `NOT IN`                 | Provera članstva u listi ili podupitu                                         | Ista osnovna namena                                       |
| `NULL` u nepoklopljenoj listi za `NOT IN` | Može dati `NULL` (`UNKNOWN`)                                                  | Takođe može dati `NULL` (`UNKNOWN`)                       |
| Prazan `IN ()`                            | Sintaksna greška                                                              | SQLite ga prihvata; to ponašanje nije prenosivo           |
| Tipovi                                    | Kolone imaju definisane tipove; nekompatibilna poređenja mogu izazvati grešku | Dinamičko tipiziranje i afinitet mogu promeniti poređenje |
| Boolean prikaz u CLI-ju                   | `t` / `f`                                                                     | Uobičajeno `1` / `0`                                      |
| Poređenje sa jednom listom iz aplikacije  | `ANY` može primiti PostgreSQL niz; SQLAlchemy proširuje `.in_(...)`           | SQLAlchemy takođe pravi odgovarajući SQL za SQLite        |

Prenosivi koncepti su članstvo u listi ili podupitu i uticaj `NULL` na logički rezultat. Prazna `IN ()` sintaksa, nizovi, razrešavanje tipova i način vezivanja aplikacionih vrednosti zavise od sistema za upravljanje bazom podataka (DBMS) i drajvera, pa ih proveri na konkretnoj bazi čak i kada SQLite primer radi. U SQLAlchemy-ju **dijalekt** je komponenta koja prilagođava generisani SQL pravilima izabranog DBMS-a; zato isti `.in_(...)` izraz može biti predstavljen drugačije za SQLite i PostgreSQL.

---

## Veza sa SQLAlchemy 2.0

SQLAlchemy je Python alat za sastavljanje SQL izraza i povezivanje Python modela sa tabelama baze. `Track` je ORM (_Object-Relational Mapping_) model — Python klasa mapirana na tabelu `tracks` — a `select()` gradi upitni izraz; metoda `.in_()` dodaje uslov članstva:

```python
from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track

media_type_ids = [1, 2]
statement = (
    select(Track.track_id, Track.name, Track.media_type_id)
    .where(Track.media_type_id.in_(media_type_ids))
    .order_by(Track.name, Track.track_id)
    .limit(5)
)

with SessionLocal() as session:
    rows = session.execute(statement).all()
```

SQLAlchemy prosleđuje vrednosti kao vezane parametre, a ne kao spojen SQL tekst. `SessionLocal()` otvara SQLAlchemy sesiju, objekat preko kog se izvršavaju upiti i upravlja radom sa bazom; `session.execute(statement)` šalje sastavljeni upit. Ako je lista prazna, SQLAlchemy generiše uslov koji odgovara praznom skupu umesto nevažećeg `IN ()`. Ako lista dolazi iz API zahteva, validiraj njene vrednosti i definiši šta prazan spisak treba da znači.

Podupit možeš proslediti u `.in_()`:

```python
from sqlalchemy import select

from sqlalchemy_postgresql_chinook.models import InvoiceItem, Track

track_ids_for_invoice = select(InvoiceItem.track_id).where(
    InvoiceItem.invoice_id == 1
)
statement = (
    select(Track.track_id, Track.name)
    .where(Track.track_id.in_(track_ids_for_invoice))
    .order_by(Track.track_id)
)
```

SQLAlchemy sastavlja podupit kao deo PostgreSQL naredbe. Za negativan uslov koristi `.not_in(...)`, a pre toga primeni ista pravila o `NULL` kao za SQL `NOT IN`.

---

## Česte greške

- **Očekuješ da lista odredi redosled rezultata:** koristi `ORDER BY`.
- **Očekuješ da duplikat u listi duplira red:** `IN` proverava postojanje poklapanja, ne pravi jedan rezultat po članu liste.

- **Koristiš `NOT IN` sa podupitom koji može da vrati `NULL`:** nepoklopljeni redovi mogu dobiti rezultat `UNKNOWN` i izostati.
- **Pišeš prazno `IN ()`:** PostgreSQL to odbija; definiši praznu listu ili koristi tipiziran niz sa `ANY` kada odgovara aplikacionoj logici.

- **Pretpostavljaš da je `'1'` isto što i ceo broj `1`:** koristi vrednosti i parametre odgovarajućeg PostgreSQL tipa.
- **Uklanjaš filter kada je lista prazna bez provere namere:** time aplikacioni upit može vratiti sve redove.
- **Pretpostavljaš da je `IN` automatski brži od `OR` ili `EXISTS`:** najpre izaberi oblik koji tačno izražava uslov; performanse proveravaj nad stvarnim upitom i podacima.

---

## Provera razumevanja

1. Šta proverava `media_type_id IN (1, 2)`?
2. Kako se ovaj uslov može zapisati pomoću `OR`?
3. Koliko kolona treba da vrati podupit u skalarnom izrazu `track_id IN (SELECT ...)`?
4. Da li ponovljena vrednost u listi duplira red spoljnog upita?
5. Šta vraća `3 NOT IN (1, 2, NULL::integer)` i zašto?
6. Zašto `NOT EXISTS` ne postaje `UNKNOWN` zbog nepovezanog `NULL` u podupitu, i kako se ponaša kada je leva vrednost `NULL`?

7. Zašto je `IN ()` greška u PostgreSQL-u, a prazan podupit uz `IN` ipak važeći?
8. Šta vraća `NULL::integer = ANY (ARRAY[]::integer[])` i zašto je rezultat drugačiji od poređenja sa nepraznim nizom koji sadrži `NULL`?

9. Zašto PostgreSQL može odbiti poređenje vrednosti različitih, nekompatibilnih tipova?
10. Da li `IN (2, 1)` garantuje da će se rezultat prvo sortirati po `2`, pa po `1`?
11. Kako kolacija utiče na tekstualno poređenje u `IN`, i zašto `IN` nije zamena za `LIKE`?

---

## Vežbe

### Vežba 1 — Filtriraj po više tipova medija

1. Prikaži `track_id`, `name` i `media_type_id` za tipove medija `1` i `2`.
2. Sortiraj po `name`, pa po `track_id`.
3. Izbroj sve redove koji zadovoljavaju `IN`, a zatim dodaj `LIMIT 5`.
4. Ponovi upit sa `media_type_id = 1 OR media_type_id = 2` i uporedi rezultate.

---

### Vežba 2 — Tekstualna lista

Prikaži kupce iz Brazila ili Kanade sa identifikatorom, imenom, prezimenom i državom. Dodaj `ORDER BY` koji određuje stabilan redosled.

---

### Vežba 3 — Podupit

Prikaži numere na računu `1` tako što ćeš napraviti podupit nad `invoice_items`. Zatim objasni zašto duplikat `track_id` vrednosti u podupitu ne duplira rezultat spoljnog upita.

---

### Vežba 4 — `NOT IN`, `NULL` i `NOT EXISTS`

Uporedi `3 NOT IN (1, 2, NULL::integer)` i `3 NOT IN (1, 2)`. Zatim napiši upit sa `NOT EXISTS` koji traži numere koje se ne pojavljuju u `invoice_items`. Uporedi i slučaj spoljašnje `NULL` vrednosti; objasni da li poslovno pravilo treba takav red da uključi ili isključi.

---

### Vežba 5 — Prazna lista

Objasni zašto PostgreSQL ne prihvata `IN ()`, a prihvata podupit koji vrati nula redova. Uporedi ih sa `= ANY (ARRAY[]::integer[])` i odredi da li prazna lista u tvom zamišljenom filteru treba da vrati nula redova ili da izostavi filter.

---

### SQLAlchemy vežba

Pokreni upareni primer [`06_where.py`](../sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/06_where.py) kao polaznu tačku. Napravi SQLAlchemy `select()` nad `Track`, primeni `.in_([1, 2])`, a zatim uporedi rezultat sa SQL upitom iz Vežbe 1. Na kraju probaj praznu listu i objasni koji je rezultat nameran za tvoju aplikaciju.

---
