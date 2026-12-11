# 04 — `NULL`: nedostajuća vrednost u PostgreSQL-u

## Cilj lekcije

Marketing želi da sazna koji kupci nemaju unetu email adresu, koliko kupaca ima unet nivo lojalnosti i kako bezbedno da prikaže zamensku vrednost. Na tim primerima učimo šta `NULL` predstavlja, zašto `= NULL` ne pronalazi nedostajuće vrednosti, kako rade `IS NULL` i `IS NOT NULL`, kako `COUNT` i agregatne funkcije obrađuju `NULL` i kako se nedostajuće vrednosti mogu obraditi pomoću `COALESCE` i `NULLIF`.

Ova lekcija prati SQLite [lekciju o `NULL`](../../sqlite_for_beginners/08_querying_data_UPDATED/04_NULL_the_missing_value.md), ali je prilagođena PostgreSQL šemi i stvarnim vrednostima u `brightwater_postgresql_practice`. Posebno ćemo primetiti da su PostgreSQL datumi i brojevi tipizovani, da PostgreSQL koristi `COALESCE` umesto SQLite `IFNULL` i da nudi null-bezbedne operatore `IS DISTINCT FROM` i `IS NOT DISTINCT FROM`.

Prethodna PostgreSQL lekcija: [`IN`, `BETWEEN`, `LIKE` i SQLite `GLOB`](./03_postgresql_in_between_like_and_glob.md).

## 1. Bezbedno povezivanje

SQL vežbe su samo za čitanje i ciljaju bazu `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Iz korena repozitorijuma poveži se sa bazom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Potvrdi odredište pre pokretanja primera:

```sql
SELECT current_database() AS database, current_setting('port') AS port;
```

U `psql` se `NULL` podrazumevano prikazuje kao prazan prostor, što može ličiti na praznu tekstualnu vrednost. Radi preglednijeg izlaza možeš podesiti prikaz:

```text
\pset null '[NULL]'
```

Ova `psql` meta-komanda menja samo prikaz rezultata, ne bazu ni njene podatke. SQL skripta je označena komentarima `-- @block`; u SQLTools-u koristi **Run Selected Query**, a iz `psql`-a možeš učitati celu datoteku pomoću `\i`. Poseban CLI fajl nije potreban.

## 2. Šta znači `NULL`?

`NULL` označava da vrednost u koloni nedostaje ili nije poznata. Sam `NULL` ne objašnjava zašto: podatak možda još nije prikupljen, nije primenljiv ili trenutno nije dostupan. Ako je razlog važan za aplikaciju, sačuvaj ga zasebno umesto da pokušavaš da ga zaključuješ iz same vrednosti `NULL`.

Na primer, `customers.email IS NULL` znači da u toj koloni nije upisana email vrednost. To ne dokazuje da kupac nema email adresu u stvarnom životu.

| Zapis | Značenje |
| --- | --- |
| `NULL` | Nedostajuća ili nepoznata vrednost. |
| `0` | Poznata numerička vrednost nula. |
| `''` | Poznat tekst dužine nula. |
| `'NULL'` | Običan tekst koji sadrži slova `NULL`. |
| `' '` | Tekst koji sadrži razmak. |

Ove razlike važe i u PostgreSQL-u. Prazan string nije automatski `NULL`, a prostor nije prazan string. U trenutnoj Brightwater kopiji nijedan email nije prazan string, ali `email = ''` i `email IS NULL` i dalje izražavaju različite provere.

U PostgreSQL-u je `NULL` posebna oznaka koja u nekim izrazima zahteva tip iz konteksta. Kada tip nije očigledan, možeš ga navesti eksplicitno, na primer `NULL::text`, `NULL::integer` ili `NULL::numeric`. U nastavku koristimo tipizovane `NULL` literale da bi namera bila jasna.

## 3. Zašto `= NULL` ne radi?

Ovaj upit je sintaksno dozvoljen, ali ne pronalazi nedostajuće emailove:

```sql
SELECT COUNT(*) AS matches
FROM public.customers
WHERE email = NULL;
```

Rezultat je **0**, iako 27 redova imaju `email IS NULL`. Poređenje `email = NULL` ne daje `TRUE`; rezultat je nepoznat. Isti problem važi za `email <> NULL` i `email != NULL`. Uslov `email = 'NULL'` poredi email sa doslovnim tekstom `NULL`, a ne sa oznakom nedostajuće vrednosti.

### Tro-vrednosna logika

SQL uslovi mogu da imaju tri logičke vrednosti: `TRUE`, `FALSE` i `UNKNOWN` (nepoznato). U PostgreSQL-u je nepoznat rezultat logičkog tipa predstavljen kao `NULL`. `WHERE` zadržava samo redove za koje je uslov `TRUE`; redovi za koje je uslov `FALSE` ili `UNKNOWN` se izostavljaju.

```sql
SELECT
    NULL::text = NULL::text AS equal_nulls,
    NULL::text <> NULL::text AS unequal_nulls,
    NULL::text IS NULL AS is_missing,
    NULL::text IS NOT NULL AS is_present;
```

Rezultati su `NULL`, `NULL`, `TRUE` i `FALSE`. Operator `=` ne može da potvrdi da su dve nepoznate vrednosti jednake; za proveru prisustva koristi posebne predikate `IS NULL` i `IS NOT NULL`.

| Izraz | Rezultat |
| --- | --- |
| `TRUE AND UNKNOWN` | `UNKNOWN` |
| `FALSE AND UNKNOWN` | `FALSE` |
| `TRUE OR UNKNOWN` | `TRUE` |
| `FALSE OR UNKNOWN` | `UNKNOWN` |
| `NOT UNKNOWN` | `UNKNOWN` |

Dijagram pokazuje zašto red čije poređenje daje `UNKNOWN` ne prolazi kroz `WHERE`:

```mermaid
flowchart LR
    Value["Kolona sadrži NULL"] --> Compare["Poređenje sa običnom vrednošću"]
    Compare --> Unknown["Rezultat je UNKNOWN"]
    Unknown --> Where{"WHERE zadržava samo TRUE"}
    Where -->|UNKNOWN nije TRUE| Excluded["Red se izostavlja"]
    Value --> IsNull{"IS NULL?"}
    IsNull -->|da| True["TRUE"]
    IsNull -->|ne| False["FALSE"]
```

## 4. Pronalaženje `NULL` i vrednosti koje nisu `NULL`

Za kupce bez upisane email adrese koristi `IS NULL`:

```sql
SELECT customer_id, first_name, last_name, email
FROM public.customers
WHERE email IS NULL
ORDER BY customer_id
LIMIT 10;
```

U trenutnoj kopiji upit ukupno nalazi **27** kupaca. Da pronađeš redove u kojima vrednost postoji, koristi `IS NOT NULL`:

```sql
SELECT COUNT(*) AS customers_with_email
FROM public.customers
WHERE email IS NOT NULL;
```

Rezultat je **473** od ukupno 500 kupaca. `IS NOT NULL` ne potvrđuje da je email ispravan niti da nije prazan; proverava samo da vrednost nije `NULL`. Ako poslovno pravilo smatra i prazan tekst nedostajućim, definiši to posebno:

```sql
SELECT customer_id, email
FROM public.customers
WHERE email IS NULL
   OR email = ''
ORDER BY customer_id;
```

U trenutnoj kopiji nema emaila jednakih `''`, ali kod drugih podataka mogu postojati. Za vrednost koja sadrži samo razmake potrebno je zasebno pravilo, na primer poređenje sa `BTRIM(email) = ''`; trimovanje i validacija su poslovne odluke i nisu isto što i `IS NULL`.

## 5. Null-bezbedno poređenje: `IS DISTINCT FROM`

PostgreSQL podržava `IS DISTINCT FROM` i `IS NOT DISTINCT FROM`, koji porede dve vrednosti tako da je `NULL` obrađen kao uporediva kategorija, a ne kao nepoznat rezultat:

```sql
SELECT
    NULL::text IS DISTINCT FROM NULL::text AS two_nulls_are_distinct,
    NULL::text IS DISTINCT FROM ''::text AS null_differs_from_empty,
    NULL::text IS NOT DISTINCT FROM NULL::text AS two_nulls_are_not_distinct;
```

Rezultati su `FALSE`, `TRUE` i `TRUE`. Ako su obe strane `NULL`, `IS DISTINCT FROM` vraća `FALSE`; ako je samo jedna strana `NULL`, vraća `TRUE`. `IS NOT DISTINCT FROM` daje suprotne rezultate, ali nikada `UNKNOWN`.

Za jednu kolonu, `email IS DISTINCT FROM NULL` je ekvivalentan `email IS NOT NULL`, a `email IS NOT DISTINCT FROM NULL` je ekvivalentan `email IS NULL`. Null-bezbedni operatori su naročito korisni kada upoređuješ dve nullable kolone ili vrednost sa parametrom koji može biti `NULL`.

## 6. `COUNT` i nedostajuće vrednosti

```sql
SELECT
    COUNT(*) AS all_rows,
    COUNT(email) AS rows_with_email,
    COUNT(loyalty_tier) AS rows_with_tier,
    COUNT(DISTINCT email) AS distinct_non_null_emails
FROM public.customers;
```

U trenutnoj kopiji `COUNT(*)` je **500**, `COUNT(email)` je **473**, a `COUNT(loyalty_tier)` je **215**. `COUNT(*)` broji redove; `COUNT(kolona)` broji samo redove u kojima ta kolona nije `NULL`. `COUNT(DISTINCT email)` takođe ignoriše `NULL`, a zatim broji različite email vrednosti.

Broj nedostajućih vrednosti po koloni može se dobiti oduzimanjem:

```sql
SELECT
    COUNT(*) - COUNT(email) AS missing_email,
    COUNT(*) - COUNT(loyalty_tier) AS missing_tier
FROM public.customers;
```

Rezultati su **27** i **285**. Ako upitu dodaš `WHERE`, obe strane izraza računaju samo redove koji prođu taj filter.

Kada tražimo kupce kojima nedostaje bar jedno od dva polja, koristimo `OR`:

```sql
SELECT COUNT(*) AS missing_either
FROM public.customers
WHERE email IS NULL
   OR loyalty_tier IS NULL;
```

Rezultat je **294**, a ne `27 + 285 = 312`, jer se 18 kupaca nalazi u obe grupe. `OR` vraća svaki izvorni red najviše jednom, čak i kada su oba uslova tačna:

```sql
SELECT COUNT(*) AS missing_both
FROM public.customers
WHERE email IS NULL
  AND loyalty_tier IS NULL;
```

Ovaj upit vraća **18**. Provera računice je `27 + 285 - 18 = 294`.

## 7. `COALESCE` i `NULLIF`

`COALESCE(vrednost1, vrednost2, ..., zamena)` vraća prvi argument koji nije `NULL`, sleva nadesno:

```sql
SELECT
    customer_id,
    first_name,
    COALESCE(loyalty_tier, 'None yet') AS tier_for_display,
    COALESCE(email, '(no email)') AS email_for_display
FROM public.customers
WHERE loyalty_tier IS NULL
   OR email IS NULL
ORDER BY customer_id
LIMIT 10;
```

Ovo menja samo vrednosti u rezultatu `SELECT` upita; ne ažurira tabelu. Zamena je oznaka za prikaz i može se poklopiti sa stvarnim tekstom. Ako je važno razlikovati izvornu vrednost od zamene, prikaži i originalnu kolonu ili eksplicitni indikator da je vrednost nedostajala.

PostgreSQL nema SQLite `IFNULL()` funkciju; za taj obrazac koristi `COALESCE(value, replacement)`. `COALESCE` prima dva ili više argumenata i u PostgreSQL-u argumenti moraju imati tipove koji mogu da se usklade sa jednim rezultujućim tipom. `COALESCE('', 'fallback')` vraća prazan string jer `''` nije `NULL`.

`NULLIF(vrednost1, vrednost2)` vraća `NULL` kada su argumenti jednaki; inače vraća prvi argument. Može sprečiti grešku deljenja nulom kada je to odgovarajuće poslovno ponašanje:

```sql
SELECT
    10::numeric / NULLIF(0::numeric, 0::numeric) AS ratio_when_denominator_is_zero;
```

Rezultat je `NULL`, a ne greška deljenja nulom. `NULLIF` ne uklanja potrebu za odlukom šta rezultat treba da znači; ovde izraz izričito kaže da je količnik nedefinisan kada je imenilac nula.

## 8. `NULL` u računanju i agregatima

Većina običnih aritmetičkih operacija nad `NULL` daje `NULL`, zato što rezultat ne može pouzdano da se odredi:

```sql
SELECT
    NULL::numeric * 2 AS unknown_product,
    COALESCE(NULL::numeric, 0) * 2 AS product_after_replacement,
    0::numeric * 2 AS product_of_actual_zero;
```

Rezultati su `NULL`, `0` i `0`. `COALESCE` je uneo pretpostavku da nepoznata vrednost treba da se računa kao nula; to može biti ispravno za određeni izveštaj, ali ne čini izvorni podatak poznatim.

Agregati kao `SUM` i `AVG` uobičajeno ignorišu `NULL` ulaze. U Brightwater tabeli `stores` ima šest redova, ali je `sq_ft` popunjen za samo pet:

```sql
SELECT
    COUNT(*) AS stores,
    COUNT(sq_ft) AS stores_with_known_area,
    AVG(sq_ft) AS average_known_area,
    AVG(COALESCE(sq_ft, 0)) AS average_if_missing_area_is_zero
FROM public.stores;
```

Trenutni rezultati su 6 prodavnica, 5 poznatih površina, prosek poznatih površina `11400` kvadratnih stopa i prosek `9500` ako se nepoznata površina izričito uračuna kao nula. Drugi prosek odgovara drugom poslovnom pravilu; nije automatski „ispravniji“. U PostgreSQL-u `AVG(integer)` vraća numerički rezultat, dok `COUNT` uvek vraća `0` kada nema redova za brojanje; `SUM` i `AVG` vraćaju `NULL` ako nema nenull ulaza.

## 9. `NULL` u spajanjima i ograničenjima

`LEFT JOIN` popunjava kolonama desne tabele vrednost `NULL` kada odgovarajući red ne postoji. Ako želiš da sačuvaš svaki red leve tabele, uslov koji ograničava desnu tabelu često treba postaviti u `ON`:

```sql
SELECT c.customer_id, o.order_id
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.status = 'Cancelled'
WHERE c.customer_id BETWEEN 1 AND 5
ORDER BY c.customer_id, o.order_id;
```

Ako umesto toga napišeš `WHERE o.status = 'Cancelled'`, redovi bez odgovarajuće porudžbine imaju `o.status IS NULL` i bivaju uklonjeni. To može poništiti svrhu `LEFT JOIN`-a; odluči da li uslov određuje koje redove spajaš (`ON`) ili koje rezultate zadržavaš (`WHERE`).

`NOT NULL` ograničenje zabranjuje `NULL` u koloni. Sam `CHECK` uslov u PostgreSQL-u ne zamenjuje `NOT NULL`: red je prihvatljiv ako je provera `TRUE` ili `NULL`, pa je za obaveznu vrednost potrebno izričito ograničenje `NOT NULL`. Ova lekcija ne menja šemu; primer služi samo da poveže `NULL` logiku sa pravilima podataka.

## 10. Vežbe i provera razumevanja

Izvršivi upiti nalaze se u [SQL skripti lekcije 04](../sql/08_querying_data_UPDATED/04_postgresql_null_the_missing_value.sql); pokreći ih isključivo nad postojećom read-only Brightwater bazom.

1. Zašto `email = NULL` ne pronađe ni jedan od 27 kupaca bez emaila? Napiši ispravan uslov.
2. Uporedi `COUNT(*)`, `COUNT(email)` i `COUNT(DISTINCT email)`. Koji od njih preskaču `NULL`?
3. Izračunaj kupce bez nivoa lojalnosti, bez emaila, bez oba polja i bez bar jednog polja. Proveri zašto unija nije zbir dve pojedinačne grupe.
4. Prebroj redove sa `email IS NULL`, `email = ''` i `BTRIM(email) = ''`. Objasni zašto su to tri različita stanja.
5. Uporedi `AVG(sq_ft)` sa `AVG(COALESCE(sq_ft, 0))`. Koje pretpostavke kodiraju oba izračunavanja?
6. Prepravi primer sa `LEFT JOIN`: prvo stavi filter za desnu tabelu u `ON`, a zatim u `WHERE`. Koje leve redove druga verzija uklanja?
7. Pokaži da `IS DISTINCT FROM` vraća određen logički rezultat čak i kada je jedna ili obe strane `NULL`.
8. Zašto `CHECK (sq_ft > 0)` nije zamena za `NOT NULL` ako površina mora biti poznata?

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer [04_null_the_missing_value.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/04_null_the_missing_value.py) koristi PostgreSQL Brightwater modele i read-only `SessionLocal`. U modelu `Customer.email` ima tip `Mapped[str | None]`, a `Store.sq_ft` tip `Mapped[int | None]`; `None` je Python reprezentacija nedostajuće SQL vrednosti u rezultatima.

Za SQL uslov koristi SQLAlchemy operatore `.is_(None)` i `.is_not(None)`:

```python
missing_email = select(Customer.customer_id, Customer.email).where(
    Customer.email.is_(None)
)
present_email = select(Customer.customer_id, Customer.email).where(
    Customer.email.is_not(None)
)
```

Nemoj koristiti Python `Customer.email is None` za izgradnju SQL uslova: `is` odmah proverava identitet Python objekta i ne gradi SQL izraz. SQLAlchemy prevodi `Customer.email == None` u `IS NULL`, ali eksplicitni `.is_(None)` jasnije izražava nameru i izbegava upozorenja pojedinih Python lintera.

Null-bezbedni operatori dostupni su kao `.is_distinct_from(value)` i `.is_not_distinct_from(value)`. Za zamenu u rezultatu koristi `func.coalesce(Customer.email, "(no email)")`; za `NULLIF` koristi `func.nullif(...)`. Nemoj pisati `func.ifnull(...)` u PostgreSQL primeru, jer PostgreSQL nema SQLite funkciju `IFNULL`.

`func.count()` broji sve redove, dok `func.count(Customer.email)` preskače `NULL`; više uslova u `.where(or_(...))` ponaša se kao SQL `OR`. ORM anotacije `str | None` i `int | None` opisuju koje vrednosti aplikacija može dobiti, ali ne menjaju šemu. Svi primeri u Python skripti izvršavaju samo `SELECT` upite i koriste tipizovane Python `date` vrednosti kada rade sa datumima.
