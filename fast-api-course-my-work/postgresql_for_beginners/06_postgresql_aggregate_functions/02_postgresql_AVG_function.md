# 02. PostgreSQL funkcija `AVG()`

`AVG()` računa aritmetičku sredinu numeričkih vrednosti. Ova lekcija se nadovezuje na [uvod u PostgreSQL agregatne funkcije](./01_introduction_to_postgresql_aggregate_functions.md) i detaljnije obrađuje tip rezultata, `NULL`, `DISTINCT`, grupne proseke, deljenje celih brojeva i uslovne proseke. Primeri su provereni nad `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`.

## Ciljevi lekcije

- Objasniti koje vrednosti ulaze u `AVG()` i kako se određuje imenilac proseka.
- Proveriti zašto se PostgreSQL rezultat razlikuje za `integer`, `numeric` i tipove sa pokretnim zarezom.
- Bez gubitka preciznosti pretvoriti trajanje iz milisekundi u minute.
- Razlikovati ukupni prosek, prosek po grupi, prosek grupnih proseka i ponderisani prosek.
- Razumeti `NULL`, nulu, prazan skup, `DISTINCT` i uslovno računanje proseka.
- Povezati PostgreSQL `AVG()` sa SQLAlchemy 2.0 izrazom `func.avg()`.

## 1. Sintaksa i značenje proseka

Osnovna sintaksa PostgreSQL agregata je `AVG([ALL | DISTINCT] izraz)`. `ALL` znači da se svaka ulazna vrednost uzima u obzir i podrazumevano je ponašanje, pa se obično izostavlja; `DISTINCT` prvo uklanja ponovljene vrednosti argumenta, a zatim računa prosek različitih nenultih vrednosti.

Matematički, prosek se dobija deljenjem zbira vrednosti koje nisu `NULL` njihovim brojem. Zbog toga je imenilac ekvivalentan `COUNT(izraz)`, a ne nužno `COUNT(*)`; `NULL` ne doprinosi ni zbiru ni broju vrednosti, dok poznata nula učestvuje u oba:

```text
AVG(x) = zbir nenultih vrednosti x / broj nenultih vrednosti x
```

Sledeći dijagram prikazuje konceptualni tok računanja; ne opisuje unutrašnji algoritam ili redosled fizičkog izvršavanja PostgreSQL servera:

```mermaid
flowchart LR
    Input["Ulazni redovi"] --> Where["WHERE filtrira redove"]
    Where --> NonNull["AVG obrađuje vrednosti različite od NULL"]
    NonNull --> Sum["Zbir vrednosti"]
    NonNull --> Count["Broj vrednosti"]
    Sum --> Divide["Zbir / broj"]
    Count --> Divide
    Divide --> Result["Prosečna vrednost"]
```

## 2. Prosek trajanja numera

Kolona `public.tracks.milliseconds` je PostgreSQL `integer`. U trenutnoj Chinook kopiji sadrži 3503 nenulte vrednosti; upit računa prosečno trajanje u milisekundama i kao dodatnu kolonu ga preračunava u minute:

```sql
SELECT
    COUNT(milliseconds) AS durations_counted,
    AVG(milliseconds) AS average_milliseconds,
    ROUND(AVG(milliseconds), 2) AS rounded_average_milliseconds,
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_minutes,
    pg_typeof(AVG(milliseconds)) AS average_type
FROM public.tracks;
```

Prosek je `393599.212103910933` milisekundi, odnosno približno `393599.21` milisekundi kada se zaokruži na dve decimale; rezultat `AVG(milliseconds)` je tipa `numeric`. Prosek može imati beskonačno mnogo decimalnih cifara u matematičkom smislu, zato konačan prikazani decimalni zapis nije dokaz da je razlomak matematički konačan.

`ROUND(..., 2)` zaokružuje izračunati rezultat na dve decimale. Za `numeric` argument PostgreSQL `ROUND` vraća `numeric`; to je i dalje numerička vrednost, a ne formatirani tekst. Ako je važan prikaz fiksnog broja završnih nula, formatiranje je poseban zadatak klijenta ili aplikacije.

## 3. Tip rezultata i preciznost u PostgreSQL-u

PostgreSQL rezultat `AVG()` bira prema tipu ulaznog izraza. U ovom kursu najvažniji slučajevi su:

| Tip ulaza | Tip rezultata `AVG()` | Primer i značenje |
| --- | --- | --- |
| `smallint`, `integer`, `bigint` | `numeric` | Prosek celih brojeva može imati decimalni deo, pa se ne vraća kao celobrojni rezultat. |
| `numeric` | `numeric` | Koristi se za decimalne vrednosti kojima je bitna tačna decimalna aritmetika, kao što su novčani iznosi. |
| `real`, `double precision` | `double precision` | Rezultat koristi približnu binarnu aritmetiku sa pokretnim zarezom. |
| `interval` | `interval` | Prosek vremenskih trajanja ostaje vremenski interval. |

Tipove možeš proveriti direktno na PostgreSQL serveru:

```sql
SELECT
    pg_typeof(AVG(1::smallint)) AS smallint_average,
    pg_typeof(AVG(1::integer)) AS integer_average,
    pg_typeof(AVG(1::bigint)) AS bigint_average,
    pg_typeof(AVG(1::numeric)) AS numeric_average,
    pg_typeof(AVG(1::real)) AS real_average,
    pg_typeof(AVG(1::double precision)) AS double_average;
```

`numeric` računa decimalne vrednosti bez uobičajene binarne greške zaokruživanja, ali prosek razlomka koji se periodično nastavlja i dalje mora biti predstavljen konačnim rezultatom. `real` i `double precision` su približni tipovi; decimalna vrednost koja nema tačan binarni prikaz može se čuvati i računati kao bliska aproksimacija.

Kolona `public.invoices.total` je `numeric(10, 2)`, a ORM model je mapira na Python `Decimal`. `AVG(total)` zato vraća `numeric` na PostgreSQL strani i `Decimal` kroz postojeći `psycopg`/SQLAlchemy sloj. Nemoj bez potrebe pretvoriti novčani `Decimal` u Python `float`, jer bi time promenio preciznosnu semantiku koju tip `numeric` pruža.

## 4. Deljenje celih brojeva pre i posle `AVG()`

Prilikom pretvaranja trajanja u minute važno je da li se deljenje izvrši pre ili posle proseka. U PostgreSQL-u deljenje dve celobrojne vrednosti daje celobrojni rezultat i odbacuje decimalni deo svakog količnika. Prosek nad tim već skraćenim vrednostima ne može vratiti izgubljene delove:

```sql
SELECT
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_after_averaging,
    ROUND(AVG(milliseconds / 60000), 2) AS average_after_integer_division
FROM public.tracks
WHERE album_id = 1;
```

Za album `1` prvi izraz vraća `4.00` minuta, a drugi `3.50`. U `AVG(milliseconds) / 60000.0` prosek celobrojnih milisekundi najpre postaje `numeric`, pa se taj prosek deli decimalnim literalom `60000.0`. U `AVG(milliseconds / 60000)` svako trajanje se prvo podeli celobrojnim deliocem i skrati, pa tek onda `AVG()` računa prosek tih celih količnika.

Ako je cilj prosek u minutima, koristi `AVG(milliseconds) / 60000.0` ili drugi izraz koji obezbeđuje necelobrojno deljenje pre agregiranja. Ako je, naprotiv, pravilo da se svaka numera najpre zaokruži ili skrati na ceo broj minuta, tada je deljenje po redu namerno i predstavlja drugačije pitanje.

## 5. Prosek po albumu i ponderisanje

`GROUP BY` izračunava zaseban `AVG()` za svaku grupu. U ovom primeru svaki album dobija broj redova, broj trajanja koja ulaze u prosek, prosek u milisekundama i prosek zaokružen na dve decimale u minutima:

```sql
SELECT
    album_id,
    COUNT(*) AS track_rows,
    COUNT(milliseconds) AS durations_counted,
    AVG(milliseconds) AS average_milliseconds,
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_minutes
FROM public.tracks
GROUP BY album_id
ORDER BY album_id
LIMIT 10;
```

`COUNT(*)` broji sve numere u grupi, a `COUNT(milliseconds)` broji samo trajanja koja učestvuju u `AVG(milliseconds)`. U trenutnoj kopiji nema razlike između ta dva broja, jer su sva trajanja popunjena; ako `milliseconds` može biti `NULL`, imenilac proseka odgovara `COUNT(milliseconds)`.

Prosek proseka grupa nije uopšteno isti kao ukupni prosek. **Neponderisani prosek** proseka grupa daje svakoj grupi jednaku težinu; **ponderisani prosek** množi prosek svake grupe brojem ulaznih vrednosti koje su u njemu učestvovale. Primer sa jednom vrednošću `10` u grupi `A` i tri nule u grupi `B` pokazuje razliku:

```sql
WITH sample(group_id, value) AS (
    VALUES ('A', 10::numeric), ('B', 0::numeric), ('B', 0::numeric), ('B', 0::numeric)
),
group_averages AS (
    SELECT
        group_id,
        AVG(value) AS group_average,
        COUNT(value) AS value_count
    FROM sample
    GROUP BY group_id
)
SELECT
    (SELECT AVG(value) FROM sample) AS overall_average,
    (SELECT AVG(group_average) FROM group_averages) AS unweighted_group_average,
    (
        SELECT SUM(group_average * value_count) / SUM(value_count)
        FROM group_averages
    ) AS weighted_group_average;
```

Rezultati su `2.5`, `5.0` i `2.5`. Ukupni prosek broji sve četiri vrednosti jednom; neponderisani prosek računa `(10 + 0) / 2`, kao da grupe sadrže isti broj vrednosti; ponderisani prosek vraća težinu svakoj pojedinačnoj vrednosti. Koristi `COUNT(value)`, a ne `COUNT(*)`, kao težinu ako `value` može biti `NULL`.

## 6. `NULL`, nula i prazan skup

`AVG()` ignoriše vrednosti `NULL`, dok je `0` poznata numerička vrednost i učestvuje u proseku:

```sql
WITH sample(value) AS (
    VALUES (0::numeric), (10::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS values_counted,
    AVG(value) AS average_value
FROM sample;
```

Rezultat je `3` ulazna reda, `2` vrednosti u proseku i prosek `5`. Brojilac koristi zbir `0 + 10`, a imenilac dve nenulte vrednosti; `NULL` nije zamenjen nulom.

`AVG()` vraća `NULL` i za prazan ulazni skup i kada postoje redovi, ali su sve vrednosti proseka `NULL`. Razlika je u broju redova: prazan negrupisani ulaz i dalje daje jedan agregatni rezultatni red sa `COUNT(*) = 0`, dok dva reda sa `NULL` daju `COUNT(*) = 2` i `COUNT(value) = 0`. Za grupisani upit sa praznim ulazom ne postoji nijedna grupa, pa nema ni izlaznih redova.

Ako je `NULL` u konkretnom poslovnom pitanju zaista jednak nuli, podrazumevani rezultat može se eksplicitno zadati izrazom `COALESCE(AVG(value), 0::numeric)`. Nemoj menjati `NULL` u nulu automatski: „nema vrednosti“ i „izmerena vrednost je nula“ često predstavljaju različite činjenice.

## 7. `AVG(DISTINCT ...)` i ponovljene vrednosti

Običan `AVG(value)` računa svaku pojavu vrednosti. `AVG(DISTINCT value)` uklanja duplikate argumenta pre računanja, ali ne proverava da li su redovi duplikati niti da li različite vrednosti pripadaju različitim entitetima:

```sql
WITH sample(value) AS (
    VALUES (60000::integer), (60000), (120000), (NULL::integer)
)
SELECT
    AVG(value) AS average_all_values,
    AVG(DISTINCT value) AS average_distinct_values
FROM sample;
```

Rezultat je `80000` za sva tri nenulta reda i `90000` za dve različite vrednosti. U stvarnoj Chinook tabeli `AVG(total)` nad 412 računima iznosi približno `5.65194`, a `AVG(DISTINCT total)` nad 23 različita iznosa približno `11.18130`; drugi upit odgovara na pitanje o proseku jedinstvenih iznosa, ne o prosečnom računu.

Koristi `DISTINCT` samo kada je upravo prosek različitih vrednosti željeni statistički rezultat. Uklanjanje ponavljanja može odbaciti stvarne događaje: dva računa sa jednakim iznosom i dalje su dva računa.

## 8. Uslovni prosek

Ako prosek treba da obuhvati samo redove koji zadovoljavaju uslov, izraz `CASE` može vratiti vrednost za odgovarajuće redove, a `NULL` za ostale. PostgreSQL takođe podržava `FILTER (WHERE ...)` neposredno uz agregat; ovaj oblik je praktičan kada upit računa više različitih uslovnih agregata:

```sql
WITH sample(category, value) AS (
    VALUES ('paid', 100::numeric), ('paid', 200::numeric), ('free', 0::numeric)
)
SELECT
    AVG(CASE WHEN category = 'paid' THEN value END) AS average_paid_case,
    AVG(CASE WHEN category = 'paid' THEN value ELSE 0 END) AS average_with_zeroes,
    AVG(value) FILTER (WHERE category = 'paid') AS average_paid_filter
FROM sample;
```

Rezultati su `150`, `100` i `150`. Prvi izraz i `FILTER` uključuju samo vrednosti `100` i `200`; izraz sa `ELSE 0` dodaje i nulu u imenilac, pa računa `(100 + 200 + 0) / 3`. `ELSE 0` je zato promena poslovnog značenja, a ne samo sintaksna skraćenica.

## 9. PostgreSQL tipovi naspram SQLite-a

SQLite `AVG()` nad vrednostima iz obične fleksibilno tipizirane tabele uvek vraća floating-point rezultat. Numerički tekst može se pretvoriti u broj, a tekst koji ne može da se protumači kao broj može doprineti kao nula i ipak biti uračunat kao nenulta vrednost. PostgreSQL `AVG()` zahteva podržani numerički tip ili `interval`; poziv nad kolonom tipa `text` nema odgovarajuću funkciju i nije tiha konverzija u nulu.

Ako tekstualni podaci sadrže brojeve, PostgreSQL zahteva eksplicitnu konverziju:

```sql
WITH numeric_text(value) AS (
    VALUES ('10'::text), ('20'::text)
)
SELECT AVG(value::numeric) AS average_value
FROM numeric_text;
```

Rezultat je `15`. Ako bilo koji neprazan tekst nije validan zapis za `numeric`, `value::numeric` prijavljuje grešku konverzije; to je korisno upozorenje da se podaci moraju proveriti, umesto da se pogrešna vrednost neprimetno tretira kao nula.

Najvažnije prenosivo znanje je značenje proseka, uticaj `NULL` vrednosti i imenilac koji se sastoji od vrednosti uključenih u agregat. Za PostgreSQL posebno zapamti da tip rezultata zavisi od ulaznog tipa, da prosek celih brojeva vraća `numeric` i da deljenje pre agregiranja može promeniti svaku vrednost. Za detaljnije poređenje sa SQLite pravilima pogledaj [SQLite `AVG()` lekciju](../../sqlite_for_beginners/06_sqlite_aggregate_functions/02_sqlite_AVG_function.md).

## 10. `AVG()` posle `JOIN`-a

Prosek se računa nad redovima koje proizvodi ceo upit, uključujući redove nastale spajanjem. Ako `JOIN` ponovi red sa istom numeričkom vrednošću, ponovljena vrednost dobija dodatnu težinu u proseku; prosek iznosa računa nakon spajanja računa sa više stavki, na primer, može računati isti račun više puta.

Pre agregiranja proveri šta predstavlja jedan red nakon spajanja i da li svaki red treba da ima jednaku težinu. Ako se računa prosek po albumima, numeričke vrednosti numera pripadaju grupi albuma; ako se prvo izračunaju albumskih proseci pa se ti proseci dalje agregiraju, treba odlučiti da li je cilj jednaka težina albuma ili jednaka težina numera. Uvodna lekcija objašnjava zašto agregati posle `JOIN`-a zahtevaju proveru kardinalnosti.

## 11. Povezivanje sa SQLAlchemy 2.0

SQLAlchemy izraz `func.avg()` sastavlja SQL poziv `AVG()` kroz dijalekt aktivnog engine-a. Pošto PostgreSQL `AVG(integer)` vraća `numeric`, rezultat sa `psycopg` drajverom može biti Python `Decimal`; za konverziju trajanja u minute u ORM izrazu eksplicitno kastuj delilac na `Numeric`, umesto da proslediš Python `float` i slučajno promeniš tip deljenja:

```python
from sqlalchemy import Numeric, cast, func, select

from sqlalchemy_postgresql_chinook.models import Invoice, Track

average_minutes = func.avg(Track.milliseconds) / cast(60_000, Numeric)

overall_average = (
    select(
        func.count(Track.milliseconds).label("durations_counted"),
        func.avg(Track.milliseconds).label("average_milliseconds"),
        average_minutes.label("average_minutes"),
    )
    .select_from(Track)
)

album_averages = (
    select(
        Track.album_id,
        func.count(Track.milliseconds).label("durations_counted"),
        func.round(
            func.avg(Track.milliseconds) / cast(60_000, Numeric),
            2,
        ).label("average_minutes"),
    )
    .group_by(Track.album_id)
    .order_by(Track.album_id)
    .limit(10)
)

invoice_averages = select(
    func.avg(Invoice.total).label("average_invoice"),
    func.avg(Invoice.total.distinct()).label("average_distinct_amount"),
    func.avg(Invoice.total)
    .filter(Invoice.billing_country == "USA")
    .label("average_usa_invoice"),
)
```

`.group_by()` sastavlja PostgreSQL grupisanje, `.filter()` na agregatnom izrazu generiše `FILTER (WHERE ...)`, a `cast(..., Numeric)` određuje tip delioca u SQL-u. Pokretljivi primer za celu tabelu, albume, celobrojno deljenje i proseke računa nalazi se u [SQLAlchemy AVG vežbi](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/02_avg_function.py).

Vežba koristi postojeći `SessionLocal`, čije su transakcije podešene kao read-only. Ne pozivaj `Base.metadata.create_all()` nad Chinook bazom; ovaj primer samo čita postojeću šemu i podatke.

## Česte greške

- **Deliš `SUM(x)` sa `COUNT(*)` kada `x` može biti `NULL`:** `AVG(x)` koristi samo nenulte vrednosti, zato je odgovarajući brojilac `COUNT(x)`.
- **Računaš `AVG(milliseconds / 60000)`:** PostgreSQL prvo obavlja celobrojno deljenje po redu; koristi `AVG(milliseconds) / 60000.0` kada želiš prosek u minutima.
- **Pretpostaviš da prosek integer kolone mora biti integer:** PostgreSQL za `AVG(integer)` vraća `numeric`.
- **Zaokružiš ulazne redove pre izračunavanja proseka:** to može promeniti rezultat; zaokruži tek konačni agregat kada je zaokruživanje potrebno.
- **Pomešaš prosek grupnih proseka sa ukupnim prosekom:** kada grupe imaju različit broj vrednosti, izračunaj ukupni prosek nad izvornim redovima ili koristi ponderisanje brojem nenultih vrednosti.
- **Koristiš `AVG(DISTINCT x)` kao automatsko uklanjanje dupliranih redova:** uklanjaju se samo ponovljene vrednosti izraza `x`.
- **Zameniš `NULL` nulom bez poslovnog razloga:** nula učestvuje u imeniocu, a `NULL` se ignoriše.
- **Pretpostaviš da PostgreSQL automatski agregira tekst:** tekst mora biti eksplicitno i bezbedno konvertovan u numerički tip.
- **Ne proveriš kardinalnost `JOIN`-a:** ponovljene vrednosti utiču na težinu u proseku.

## Vežbe

1. Izračunaj `AVG(milliseconds)` za sve numere i prikaži `pg_typeof()` rezultata.
2. Izračunaj prosek numera za svaki album, broj redova grupe i broj vrednosti koje učestvuju u proseku.
3. Uporedi `AVG(milliseconds) / 60000.0` sa `AVG(milliseconds / 60000)` za album `1` i objasni razliku.
4. Uporedi `AVG(total)` i `AVG(DISTINCT total)` u `public.invoices`; objasni na koje pitanje odgovara svaki rezultat.
5. Napravi prazan CTE i grupu sa dva reda čije su vrednosti `NULL`; uporedi `COUNT(*)`, `COUNT(value)` i `AVG(value)`.
6. Izračunaj ukupni prosek i prosek proseka grupa kada grupe imaju različit broj nenultih vrednosti; dodaj ponderisani prosek.
7. Uporedi uslovni prosek preko `AVG(CASE WHEN ... THEN value END)`, `AVG(... FILTER (WHERE ...))` i `ELSE 0`.
8. Pretvori validan tekstualni broj u `numeric` i objasni šta se dešava ako se tekst ne može konvertovati.
9. Objasni kako `JOIN` koji ponavlja redove utiče na `AVG()` i šta treba da predstavlja jedan ulazni red.

## Izvori za dalje čitanje

- [PostgreSQL 19: Aggregate Functions](https://www.postgresql.org/docs/19/functions-aggregate.html)
- [PostgreSQL 19: Aggregate Expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: Built-in Aggregate Functions — `avg(X)`](https://www.sqlite.org/lang_aggfunc.html#avgunc)
- [SQLAlchemy 2.0: SQL and Generic Functions](https://docs.sqlalchemy.org/en/20/core/functions.html)
- [Read-only SQL vežbe za `AVG()`](../sql/06_postgresql_aggregate_functions/02_postgresql_AVG_function.sql)
