# 09. PostgreSQL klauzula `HAVING`

`HAVING` filtrira grupe nakon što ih `GROUP BY` formira i nakon što su agregati izračunati. Koristi se za pitanja kao što su „koji albumi imaju najmanje 18 numera?“ ili „koje države imaju zbir računa veći od 150?“. Ova lekcija se nastavlja na [PostgreSQL `GROUP BY`](./08_postgresql_GROUP_BY_clause.md) i poredi se sa [SQLite lekcijom o `HAVING`](../../sqlite_for_beginners/06_sqlite_aggregate_functions/09_sqlite_HAVING_clause.md).

Primeri su provereni nad bazom `chinook_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. SQL blokovi su read-only; oni čitaju Chinook podatke ili koriste CTE-jeve sa privremenim vrednostima i ne menjaju šemu ni podatke.

## Ciljevi lekcije

- Razlikovati `WHERE`, koje bira ulazne redove, od `HAVING`, koje zadržava ili odbacuje formirane grupe.
- Koristiti agregatni izraz u uslovu čak i kada taj agregat nije prikazan u `SELECT` listi.
- Kombinovati više grupnih uslova, uključujući agregate, `BETWEEN`, `AND` i `OR`.
- Razlikovati `HAVING` od `FILTER` dela agregata: jedno uklanja grupu iz rezultata, a drugo ograničava ulaz samo jednog agregata.
- Razumeti `HAVING` bez eksplicitnog `GROUP BY`, tri-vrednosnu logiku sa `NULL` i ponašanje praznog ulaza.
- Pravilno filtrirati grupe nastale posle `LEFT JOIN`-a i odabrati odgovarajući izraz za `COUNT()`.
- Prepoznati da izlazni alias iz `SELECT` liste nije dostupan u PostgreSQL `HAVING` uslovu.
- Sastaviti grupni uslov pomoću SQLAlchemy 2.0 metode `.having()`.

## 1. Gde se `HAVING` uklapa?

`GROUP BY` pravi grupe, a `HAVING` zatim proverava uslov za svaku od tih grupa. Grupa se zadržava samo kada je uslov `TRUE`; ako je uslov `FALSE` ili `NULL` (nepoznat), grupa se izostavlja. `HAVING` ne filtrira pojedinačne redove pre izračunavanja agregata.

```text
SELECT grupni_izraz, agregat(izraz)
FROM tabela
[JOIN ...]
[WHERE uslov_za_ulazne_redove]
[GROUP BY grupni_izraz]
[HAVING uslov_za_grupe]
[ORDER BY izlazni_izraz];
```

Uobičajeni logički tok je `FROM` i `JOIN`, zatim `WHERE`, grupisanje i agregati, pa `HAVING`; tek nakon toga se bira i uređuje izlaz. Ovo je model za razumevanje značenja upita, a ne nužno fizički plan izvršavanja koji bira PostgreSQL.

```mermaid
flowchart LR
    A["FROM i JOIN: ulazni redovi"] --> B["WHERE: filtriraj pojedinačne redove"]
    B --> C["GROUP BY: formiraj grupe"]
    C --> D["Agregati: izračunaj vrednosti grupa"]
    D --> E["HAVING: zadrži grupe koje prolaze uslov"]
    E --> F["SELECT: prikaži grupne izraze i agregate"]
    F --> G["ORDER BY: uredi izlazne redove"]
```

`WHERE` i `HAVING` zato rešavaju različita pitanja. `WHERE total >= 10` odlučuje da li pojedinačni račun ulazi u grupu; `HAVING COUNT(*) >= 10` odlučuje da li cela grupa nakon brojanja ostaje u rezultatu. PostgreSQL ne dozvoljava agregatni poziv kao što je `COUNT(*)` u `WHERE`, jer se agregat definiše nad grupom koja još nije formirana u toj fazi.

## 2. Primer iz SQLite transkripta: albumi sa 18 do 20 numera

Transkript SQLite lekcije traži albume čiji je broj numera između 18 i 20. Isti zadatak u PostgreSQL-u glasi:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id
HAVING COUNT(*) BETWEEN 18 AND 20
ORDER BY album_id;
```

U trenutnoj kopiji upit vraća 16 albuma. Prvih pet su album `21` sa 18 numera, albumi `37`, `54` i `55` sa po 20 i album `72` sa 18 numera. `BETWEEN 18 AND 20` uključuje obe granice, pa prihvata grupe sa 18, 19 ili 20 numera.

Uslov ponavlja izraz `COUNT(*)`, umesto da napiše `HAVING track_count BETWEEN 18 AND 20`. U PostgreSQL-u izlazni alias `track_count` iz `SELECT` liste nije vidljiv u `HAVING`; server bi prijavio da takva kolona ne postoji. Ponovi agregatni izraz ili izračunaj grupne rezultate u podupitu/CTE-u, a zatim ih filtriraj kao obične kolone.

SQLite transkript koristi `COUNT(TrackId)`. Pošto je `track_id` primarni ključ i ne može biti `NULL`, `COUNT(track_id)` i `COUNT(*)` daju isti rezultat u ovom primeru. Ako je pitanje broj svih redova, `COUNT(*)` to direktno izražava; `COUNT(izraz)` broji samo redove gde izraz nije `NULL`.

## 3. Uslov može koristiti agregat koji nije prikazan

Agregat upotrebljen u `HAVING` ne mora da se nalazi u `SELECT` listi. Sledeći upit prikazuje identifikator i broj numera svakog albuma, ali zadržava samo albume koji imaju bar jednu numeru dužu od 300000 milisekundi; najveće trajanje se koristi za filtriranje i sortiranje, ali se ne prikazuje:

```sql
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id
HAVING MAX(milliseconds) > 300000
ORDER BY MAX(milliseconds) DESC, album_id
LIMIT 5;
```

`MAX(milliseconds)` se računa za svaku grupu albuma. Uslov proverava da li je maksimum veći od izabrane granice; `ORDER BY MAX(milliseconds) DESC` prikazuje grupe sa najvećim takvim maksimumom prve. Ovo je korisno kada agregat služi kao kriterijum, ali ne pripada u izlazni izveštaj.

Možeš kombinovati više agregatnih uslova. Na primer, države sa najmanje 20 računa i ukupnim iznosom većim od 150 ispunjavaju oba kriterijuma:

```sql
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY billing_country
HAVING COUNT(*) >= 20
   AND SUM(total) > 150
ORDER BY SUM(total) DESC, billing_country;
```

`AND` zahteva da oba uslova budu tačna; `OR` zadržava grupu kada je tačan bar jedan uslov. Koristi zagrade kada kombinuješ `AND` i `OR`, kako bi nameravani redosled logičkog računanja bio jasan. Grupni uslovi mogu koristiti `COUNT()`, `SUM()`, `AVG()`, `MIN()`, `MAX()` i druge agregate čiji rezultat ima smisla za svaku grupu.

## 4. `WHERE` prvo sužava redove, `HAVING` zatim grupe

Ovaj upit prvo izostavlja numere kraće od tri minuta. Tek nad preostalim numerama broji članove po albumu i odbacuje grupe sa manje od tri odgovarajuće numere:

```sql
SELECT
    album_id,
    COUNT(*) AS qualifying_track_count
FROM public.tracks
WHERE milliseconds >= 180000
GROUP BY album_id
HAVING COUNT(*) >= 3
ORDER BY qualifying_track_count DESC, album_id
LIMIT 5;
```

Prvih pet rezultata trenutne baze počinju albumom `141` sa 57 numera od najmanje tri minuta, albumom `73` sa 30 i albumom `229` sa 26. Broj u `COUNT(*)` odnosi se samo na redove koji su prošli `WHERE`, a ne na sve numere albuma.

Da je uslov `milliseconds >= 180000` stavljen u `HAVING`, ne bi značio „zadrži samo duge numere“: on ne može odbaciti pojedine numere iz već izračunatog `COUNT(*)`. `WHERE` odgovara na pitanje koje ulazne redove uzeti u obzir; `HAVING` odgovara na pitanje koje grupne rezultate vratiti.

Ako je uslov samo nad grupnim ključem, na primer `billing_country = 'USA'`, uobičajeno je da ga staviš u `WHERE`. Time se redovi koji ne mogu pripadati željenoj grupi izostavljaju pre agregacije. `HAVING` je namenjen prvenstveno uslovima nad grupnim rezultatom; sledeći oblik ima smisla kada uslov zavisi od agregata:

```sql
SELECT
    billing_country,
    COUNT(*) AS invoice_count
FROM public.invoices
WHERE total >= 10
GROUP BY billing_country
HAVING COUNT(*) >= 5
ORDER BY invoice_count DESC, billing_country;
```

Ovde `WHERE` bira račune od najmanje 10, a `HAVING` zadržava samo države koje imaju najmanje pet takvih računa. Ako bi `total >= 10` bio postavljen samo u `HAVING`, pojedinačni računi ispod 10 i dalje bi učestvovali u `COUNT(*)`.

## 5. `FILTER` ograničava jedan agregat, `HAVING` celu grupu

`FILTER (WHERE ...)` bira redove samo za agregat uz koji stoji. Nasuprot tome, `HAVING` uklanja ceo grupni red iz izlaza. Upit može da koristi oba mehanizma:

```sql
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    COUNT(*) FILTER (WHERE total >= 10) AS invoices_at_least_10,
    SUM(total) FILTER (WHERE total >= 10) AS subtotal_at_least_10
FROM public.invoices
GROUP BY billing_country
HAVING COUNT(*) >= 20
ORDER BY invoice_count DESC, billing_country
LIMIT 5;
```

U trenutnoj bazi USA ima 91 račun, od kojih je 15 najmanje 10, a zbir tih 15 iznosa je `220.03`. `FILTER` ne uklanja USA grupu niti menja `invoice_count`; ograničava samo dva agregata uz koje je naveden. `HAVING COUNT(*) >= 20` zatim uklanja države sa manje od 20 ukupnih računa.

Ako isti uslov `total >= 10` postaviš u `WHERE`, svi agregati u upitu rade samo nad računima od najmanje 10: tada bi i `invoice_count` bio 15 za USA, a ne 91. Izaberi `WHERE`, `FILTER` ili `HAVING` prema nivou na kom želiš da se uslov primeni.

## 6. `HAVING` bez eksplicitnog `GROUP BY`

Kada agregatni upit nema `GROUP BY`, svi ulazni redovi čine jednu implicitnu grupu. `HAVING` može da zadrži ili odbaci tu jedinu grupu:

```sql
SELECT
    COUNT(*) AS invoice_count,
    SUM(total) AS total_amount
FROM public.invoices
HAVING COUNT(*) >= 400;
```

Trenutna baza sadrži 412 računa, pa se vraća jedan red sa brojem `412` i zbirom `2328.60`. Ako uslov promeniš u `HAVING COUNT(*) >= 500`, jedina grupa se odbacuje i upit vraća nula redova.

To nije isto što i `WHERE`: `WHERE` uklanja pojedinačne račune pre agregacije, dok `HAVING` odlučuje da li već izračunati zbirni rezultat postoji u izlazu. Nemoj preneti tvrdnju da se `HAVING` bez `GROUP BY` pretvara u `WHERE`; u agregatnom upitu bez grupnog ključa i dalje se proverava jedna implicitna grupa.

## 7. `NULL` u `HAVING` uslovu

Agregat kao što je `SUM()` vraća `NULL` kada su sve njegove ulazne vrednosti `NULL`. Poređenje `NULL > 0` nije ni tačno ni netačno, već nepoznato; `HAVING` zadržava samo grupe čiji uslov je `TRUE`.

```sql
WITH sample(group_id, value) AS (
    VALUES
        (1, NULL::numeric),
        (1, NULL::numeric),
        (2, 5::numeric),
        (2, 0::numeric)
)
SELECT
    group_id,
    COUNT(*) AS row_count,
    SUM(value) AS total
FROM sample
GROUP BY group_id
HAVING SUM(value) > 0
ORDER BY group_id;
```

Vraća se samo grupa `2`, sa dva reda i zbirom `5`. Za grupu `1`, `SUM(value)` je `NULL`, zato `SUM(value) > 0` nije `TRUE` i grupa se odbacuje. Ako poslovno pravilo nalaže da se nedostajući zbir računa kao nula, to moraš eksplicitno napisati, na primer `COALESCE(SUM(value), 0::numeric) = 0`; nemoj automatski izjednačavati „nema poznatih vrednosti“ sa nulom.

## 8. Prazan ulaz sa i bez `GROUP BY`

Bez eksplicitnog `GROUP BY`, agregatni upit nad praznim ulazom i dalje ima jednu implicitnu grupu. Zato ovaj `HAVING` može da zadrži rezultatni red sa brojem nula:

```sql
SELECT COUNT(*) AS input_rows
FROM public.invoices
WHERE FALSE
HAVING COUNT(*) = 0;
```

U grupisanom upitu prazan ulaz ne formira nijednu grupu, pa nema grupnog rezultata na kom bi `HAVING` mogao da se proveri:

```sql
SELECT
    billing_country,
    COUNT(*) AS invoice_count
FROM public.invoices
WHERE FALSE
GROUP BY billing_country
HAVING COUNT(*) = 0;
```

Drugi upit vraća nula redova, ne jednu grupu sa brojem nula. `HAVING COUNT(*) = 0` ne može da stvori grupu koja ne postoji. Takođe, u prvom upitu bi uslov `HAVING SUM(total) > 0` odbacio rezultat jer je `SUM(total)` nad praznim ulazom `NULL`, a poređenje sa `NULL` nije tačno.

## 9. `HAVING` posle `LEFT JOIN`-a

`HAVING` može da bira grupe nastale spajanjem tabela. Sledeći upit pronalazi izvođače bez albuma:

```sql
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.name
HAVING COUNT(al.album_id) = 0
ORDER BY ar.artist_id
LIMIT 5;
```

U trenutnoj bazi ukupno 71 izvođač nema album. Kod izvođača bez poklapanja `LEFT JOIN` i dalje proizvede jedan NULL-prošireni red: zato je `COUNT(*)` jednak `1`, a `COUNT(al.album_id)` jednak `0`. Uslov `HAVING COUNT(*) = 0` ne bi pronašao nijednog takvog izvođača; treba brojati ključ iz desne tabele koji je `NULL` kada poklapanja nema.

Ovaj obrazac je koristan za pronalaženje roditelja bez dece. Ako je cilj suprotno — roditelji sa bar jednim povezanim albumom — koristi `HAVING COUNT(al.album_id) > 0`. Za brojanje više povezanih tabela proveri da li dodatni `JOIN` umnožava redove pre nego što izabereš agregat.

## 10. Česte greške

- **Pišeš agregat u `WHERE`:** upotrebi `HAVING` za uslov nad već izračunatom grupom.
- **Koristiš izlazni alias u `HAVING`:** PostgreSQL ne vidi alias iz `SELECT` liste u toj klauzuli; ponovi agregat ili grupiši rezultat u podupitu/CTE-u.
- **Stavljaš uslov nad pojedinačnim redom u `HAVING`:** takav uslov obično treba da bude u `WHERE`, pre grupisanja.
- **Mešaš `FILTER` i `HAVING`:** `FILTER` menja ulaz jednog agregata, `HAVING` uklanja ceo grupni red.
- **Zaboravljaš da je `BETWEEN` uključiv:** obe krajnje vrednosti opsega se prihvataju.
- **Pretpostavljaš da `NULL` uslov zadržava grupu:** nepoznat uslov nije `TRUE`, pa `HAVING` odbacuje tu grupu.
- **Tretiraš `HAVING` bez `GROUP BY` kao `WHERE`:** agregatni upit i dalje proverava jednu implicitnu grupu.
- **Očekuješ da prazan grupisani ulaz napravi grupu sa nulom:** nema redova, nema grupa i nema rezultata.
- **Koristiš `COUNT(*) = 0` da pronađeš roditelja bez dece posle `LEFT JOIN`-a:** broji NULL-prošireni red; broji nenulti ključ deteta.
- **Očekuješ da `HAVING` sortira rezultate:** redosled određuje `ORDER BY`.

## Vežbe za proveru

1. Pronađi albume koji imaju od 18 do 20 numera i proveri da li su granice uključene.
2. Prikaži broj numera po albumu, ali koristi `MAX(milliseconds)` samo u `HAVING` uslovu.
3. Prvo u `WHERE` zadrži numere od najmanje tri minuta, zatim u `HAVING` zadrži albume sa najmanje tri takve numere.
4. Pronađi države sa najmanje 10 računa; zatim dodaj uslov za minimalni zbir iznosa.
5. Napravi grupisani izveštaj sa `FILTER` agregatom i `HAVING`; objasni zašto ne prikazuju isti skup redova.
6. Koristi `HAVING` bez `GROUP BY` da zadržiš ili odbaciš jednu implicitnu grupu.
7. Napravi dve grupe od kojih jedna ima `SUM(value) = NULL`; proveri uslov `HAVING SUM(value) > 0`.
8. Uporedi prazan ulaz u agregatnom upitu bez `GROUP BY` i u upitu sa `GROUP BY`.
9. Pronađi izvođače bez albuma uz `LEFT JOIN`; uporedi `COUNT(*)` i `COUNT(album_id)`.
10. Pokušaj da upotrebiš alias iz `SELECT` liste u `HAVING`, pa napiši ispravan oblik sa ponovljenim agregatom.

## Izvori

- [PostgreSQL 19: `SELECT` — `GROUP BY` i `HAVING`](https://www.postgresql.org/docs/19/queries-table-expressions.html#QUERIES-GROUP)
- [PostgreSQL 19: agregatni izrazi i `FILTER`](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-AGGREGATES)
- [SQLite: `SELECT` — `GROUP BY`, `HAVING` i obrada upita](https://www.sqlite.org/lang_select.html)

## Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 dodaje grupni uslov metodom `.having(...)`, dok `.where(...)` filtrira ulazne redove. Uslov treba da koristi isti agregatni izraz koji bi napisao u SQL-u; ne koristi tekstualni alias iz `SELECT` liste u `.having()`:

```python
from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.models import Track

albums_with_18_to_20_tracks = (
    select(
        Track.album_id,
        func.count(Track.track_id).label("track_count"),
    )
    .group_by(Track.album_id)
    .having(func.count(Track.track_id).between(18, 20))
    .order_by(Track.album_id)
)
```

Ako želiš i filtriranje ulaznih numera, dodaj `.where(Track.milliseconds >= 180_000)` pre `.group_by(...)`, a zatim `.having(func.count(Track.track_id) >= 3)` za minimalan broj takvih numera. `Function.filter(...)` u SQLAlchemy izražava `FILTER (WHERE ...)` na jednom agregatu i nije zamena za `.having(...)`.

Pokretljivi primeri nalaze se u [SQLAlchemy playground skripti](../sqlalchemy_postgresql_chinook/playground/06_postgresql_aggregate_functions/09_having_clause.py), a read-only upiti u [SQL vežbama](../sql/06_postgresql_aggregate_functions/09_postgresql_HAVING_clause.sql). Oba primera koriste `SessionLocal`; ne pozivaju `Base.metadata.create_all()` i ne menjaju kursnu bazu.
