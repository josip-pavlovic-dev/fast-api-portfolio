# 05 — SQLite `LIMIT` klauzula

## Cilj lekcije

U ovoj lekciji naučićeš kako da pomoću `LIMIT` ograničiš broj redova koje `SELECT` upit vraća, a pomoću `OFFSET` preskočiš početni deo rezultata. Obratićemo pažnju na to zašto je `ORDER BY` neophodan za predvidiv rezultat i kako `LIMIT` i `OFFSET` odgovaraju straničenju u aplikaciji.

Prethodna lekcija: [`GLOB` operator](./04_sqlite_GLOB_operator.md).

## Čemu služi `LIMIT`

`LIMIT` ograničava broj redova u rezultatu upita. Ne menja podatke u tabeli i ne ograničava broj kolona:

```sql
SELECT kolone
FROM tabela
LIMIT broj_redova;
```

Na primer, tabela `tracks` u kursnoj Chinook bazi sadrži 3.503 reda. Ovaj upit vraća najviše pet numera:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 5;
```

Očekivani rezultat:

| TrackId | Name                                    |
| ------: | --------------------------------------- |
|       1 | For Those About To Rock (We Salute You) |
|       2 | Balls to the Wall                       |
|       3 | Fast As a Shark                         |
|       4 | Restless and Wild                       |
|       5 | Princess of the Dawn                    |

`LIMIT 5` ograničava broj vraćenih redova na najviše pet. Ne znači da tabela sadrži samo pet redova niti da je upit pročitao samo pet redova iz svih mogućih planova izvršavanja.

---

## Zašto je `ORDER BY` važan

Relacione tabele ne garantuju redosled redova. Bez `ORDER BY`, `LIMIT 5` vraća pet redova, ali SQL ne garantuje da će to biti isti redovi pri svakom izvršavanju.

```sql
SELECT TrackId, Name
FROM tracks
LIMIT 5;
```

Ovaj upit ograničava broj redova, ali ne definiše šta znači „prvih pet“. Za predvidiv izbor navedi kriterijum sortiranja:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 5;
```

Ako vrednosti po kojima sortiraš nisu jedinstvene, dodaj jedinstvenu kolonu kao dodatni kriterijum. Na primer:

```sql
SELECT TrackId, Name, Milliseconds
FROM tracks
ORDER BY Milliseconds DESC, TrackId ASC
LIMIT 10;
```

Upit bira deset najdužih numera. Ako dve numere imaju isto trajanje, manji `TrackId` određuje koja ide prva. Ovo je posebno važno za straničenje, jer izjednačeni redovi bez dodatnog kriterijuma mogu menjati međusobni redosled.

---

## `OFFSET`: preskakanje redova

`OFFSET` određuje koliko redova treba preskočiti pre nego što se vrate redovi ograničeni pomoću `LIMIT`:

```sql
SELECT kolone
FROM tabela
ORDER BY kolona
LIMIT broj_redova OFFSET broj_za_preskakanje;
```

Sa `ORDER BY TrackId`, sledeći upit preskače prvih pet numera i vraća narednih pet:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 5 OFFSET 5;
```

Očekivani rezultat:

| TrackId | Name                  |
| ------: | --------------------- |
|       6 | Put The Finger On You |
|       7 | Let's Get It Up       |
|       8 | Inject The Venom      |
|       9 | Snowballed            |
|      10 | Evil Walks            |

`OFFSET` broji broj **preskočenih** redova i počinje od nule:

- `OFFSET 0` ne preskače nijedan red; prvi rezultat je prvi red sortiranog niza.
- `OFFSET 5` preskače prvih pet redova; sledeći rezultat je šesti red.
- `OFFSET 12` preskače prvih 12 redova; sledeći rezultat je 13. red.

Zato upit:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 12 OFFSET 12;
```

vraća 12 numera počevši od `TrackId` 13, a ne od 12. reda. Ovo precizira primer iz transkripta: `OFFSET 12` ne znači „počni od 12. reda“, već „preskoči 12 redova“.

---

## Straničenje rezultata

Straničenje deli sortirani rezultat na manje grupe, odnosno stranice. Za stranicu veličine pet, uz redosled po jedinstvenom `TrackId`:

| Stranica | `LIMIT` | `OFFSET` | Očekivani `TrackId` |
| -------: | ------: | -------: | ------------------- |
|        1 |       5 |        0 | 1–5                 |
|        2 |       5 |        5 | 6–10                |
|        3 |       5 |       10 | 11–15               |

Opšti obračun za stranicu `p` koja počinje od 1 i veličinu stranice `s` je:

```text
OFFSET = (p - 1) * s
LIMIT = s
```

Na primer, stranica 3 sa po pet redova koristi `LIMIT 5 OFFSET 10`. Broj stranice `p` počinje od 1, dok `OFFSET` broji preskočene redove od 0; zato se za nevažeći broj stranice ili veličinu stranice prvo proveravaju ulazne vrednosti, a tek onda računa pomeraj.

Za stabilno straničenje koristi jedinstven `ORDER BY`. Ipak, ako se između učitavanja stranica redovi dodaju ili brišu, položaji se mogu pomeriti: korisnik može videti ponovljen red ili propustiti red na sledećoj stranici. Veliki `OFFSET` može biti skup zato što baza mora da izračuna redove koje će preskočiti; stvarni trošak zavisi od indeksa i plana upita.

**Straničenje po ključu** (_keyset pagination_) nastavlja posle vrednosti poslednjeg reda prethodne stranice, umesto da računa broj redova koje treba preskočiti. Pogodno je za uzastopno učitavanje sledeće stranice nad velikim rezultatima, ali samo po sebi ne omogućava direktan skok na proizvoljan broj stranice.

```mermaid
flowchart TD
    need["Koju vrstu navigacije traži aplikacija?"] --> direct{"Skok na proizvoljnu stranicu?"}
    direct -->|Da| offset["LIMIT i OFFSET"]
    direct -->|Ne, sledeća stranica| keyset["Keyset: nastavi posle poslednjeg ključa"]
    offset --> cost["Veliki OFFSET može zahtevati računanje preskočenih redova"]
    keyset --> cursor["Kursor mora sadržati kriterijume ORDER BY i jedinstveni tie-breaker"]
```

Osnovni oblik straničenja po ključu može izgledati ovako:

```sql
SELECT TrackId, Name
FROM tracks
WHERE TrackId > :last_seen_track_id
ORDER BY TrackId
LIMIT :page_size;
```

Ovo je samo obrazac za nastavak posle poslednjeg prikazanog identifikatora; aplikacija mora sačuvati i proslediti taj identifikator između zahteva.

Ovaj jednostavan obrazac radi zato što je `TrackId` jedinstven i sortira se rastuće. Ako sortiraš po vrednosti koja se ponavlja, kursor mora da zapamti i tu vrednost i jedinstveni dodatni kriterijum; uslov za sledeću stranicu zatim mora da prati isti redosled kao `ORDER BY`.

```sql
SELECT TrackId, Name, Milliseconds
FROM tracks
WHERE Milliseconds < :last_milliseconds
   OR (Milliseconds = :last_milliseconds AND TrackId > :last_track_id)
ORDER BY Milliseconds DESC, TrackId ASC
LIMIT :page_size;
```

U ovom primeru se prethodna stranica završila na paru `(:last_milliseconds, :last_track_id)`: slede redovi sa kraćim trajanjem, a kod jednakog trajanja redovi sa većim `TrackId`. `Milliseconds` je u Chinook šemi obavezna vrednost, pa primer ne mora posebno da rešava `NULL` vrednosti u kriterijumu sortiranja.

Keyset straničenje ne zamrzava podatke: promena vrednosti za sortiranje ili brisanje redova može promeniti ono što se vidi u narednom zahtevu. Za stabilan izvoz velikog skupa razmisli i o konzistentnom snapshot-u podataka; taj nivo rada sa transakcijama obrađuje se kasnije.

---

## SQLite granični slučajevi

### `LIMIT 0`

`LIMIT 0` vraća nula redova:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 0;
```

Ovo može biti korisno kada ti treba oblik ili metapodatak rezultata bez redova, ali ne koristi ga ako očekuješ podatke.

---

### Negativan `LIMIT`

SQLite tretira negativan `LIMIT` kao da ne postoji gornje ograničenje broja redova:

```sql
SELECT TrackId
FROM tracks
LIMIT -1;
```

Ovaj upit može vratiti sve redove. Zato u aplikaciji proveri da je veličina stranice pozitivna i postavi razumnu gornju granicu. Nemoj dozvoliti da slučajna negativna vrednost ukloni ograničenje.

---

### Vrednosti `LIMIT` i `OFFSET` izraza

SQLite prihvata izraz u `LIMIT` i `OFFSET` klauzuli, ali izraz mora da se izračuna kao ceo broj ili da može bez gubitka da se pretvori u ceo broj. `NULL` ili vrednost kao `1.5` izaziva grešku, zato aplikacija treba da proveri da su parametri celi brojevi pre izvršavanja upita.

---

### Negativan `OFFSET`

U SQLite-u se negativan `OFFSET` tretira kao nula:

```sql
SELECT TrackId
FROM tracks
ORDER BY TrackId
LIMIT 3 OFFSET -5;
```

Ovaj upit počinje od prvog reda. Ipak, aplikacija treba da validira `OFFSET` kao vrednost veću ili jednaku nuli, umesto da se oslanja na SQLite specifično ponašanje.

Ove granične vrednosti su SQLite specifične. PostgreSQL odbija negativan `LIMIT` ili `OFFSET`, a `NULL` u `LIMIT`-u znači da nema gornje granice dok `NULL` u `OFFSET`-u znači da se ne preskače nijedan red; zato je najbezbedniji prenosivi ugovor da `page_size` bude pozitivan ceo broj, a `offset` nenegativan ceo broj.

---

### `OFFSET` veći od rezultata

Ako se preskoči više redova nego što ih rezultat sadrži, upit vraća nula redova. `LIMIT` i `OFFSET` ne izazivaju grešku samo zato što je tražena stranica van dostupnog raspona.

---

## SQLite sintaksa sa zarezom

SQLite prihvata i kraći oblik:

```sql
LIMIT pomeraj, broj_redova
```

Na primer:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY TrackId
LIMIT 5, 5;  -- preskače prvih 5 redova i vraća narednih 5
```

Ovo je ekvivalentno obliku:

```sql
LIMIT 5 OFFSET 5
```

U zapisu sa zarezom, **prvi broj je `OFFSET`**, a drugi je broj redova — redosled je drugačiji od jasnijeg `LIMIT broj_redova OFFSET pomeraj`. Da izbegneš zabunu i olakšaš čitanje, u ovom kursu koristi oblik sa ključnom reči `OFFSET`.

---

## Redosled klauzula

Kada koristiš filtriranje, sortiranje i ograničavanje, klauzule pišeš ovim redosledom:

```sql
SELECT kolone
FROM tabela
WHERE uslov
ORDER BY kolona
LIMIT broj_redova OFFSET broj_za_preskakanje;
```

`WHERE` bira redove, `ORDER BY` određuje njihov redosled, a `LIMIT` i `OFFSET` određuju koji deo sortiranog rezultata se vraća. Ovo je konceptualno objašnjenje rezultata, a ne tvrdnja o tačnom internom planu koji SQLite bira.

```mermaid
flowchart LR
    candidate["Rezultat posle ostalih klauzula upita"] --> order["ORDER BY određuje redosled"]
    order --> offset["OFFSET preskače početnih M redova"]
    offset --> limit["LIMIT vraća najviše N redova"]
    limit --> page["Stranica rezultata"]
```

Dijagram opisuje kako treba da razumeš rezultat upita, a ne obavezni fizički redosled koraka SQLite mehanizma za izvršavanje. Optimizator može izabrati drugačiji plan ako dobije isti dozvoljeni rezultat.

Za ukupan broj redova koji ispunjavaju filter koristi `COUNT(*)`, ne `LIMIT`:

```sql
SELECT COUNT(*) AS broj_numera
FROM tracks
WHERE AlbumId = 1;
```

Upit sa `LIMIT` vraća najviše deo odgovarajućih redova; `COUNT(*)` računa koliko ih ukupno ispunjava uslov.

---

## Veza sa SQLAlchemy 2.0 i FastAPI-jem

U SQLAlchemy 2.0 koristi `.limit()` i `.offset()`:

```python
from sqlalchemy import select

page_size = 20
page_number = 3
offset = (page_number - 1) * page_size

statement = (
    select(Track.track_id, Track.name)
    .order_by(Track.track_id)
    .limit(page_size)
    .offset(offset)
)
```

Primer pretpostavlja da model `Track` ima navedene atribute. `ORDER BY` je nameran: bez sortiranja API ne može pouzdano definisati šta je prva ili sledeća stranica.

U FastAPI-ju validiraj veličinu stranice i pomeraj pre nego što ih proslediš upitu. Na primer, `page_size` može imati minimum 1 i razuman maksimum, a `offset` minimum 0. SQLAlchemy vrednosti prosleđuje kroz parametre; i dalje treba ograničiti koliko podataka jedan zahtev može zatražiti.

---

## Česte greške

- **Očekuješ stabilan „prvi red“ bez `ORDER BY`:** SQL ne garantuje redosled bez sortiranja.
- **Sortiraš po vrednosti koja nije jedinstvena:** dodaj jedinstven kriterijum, često primarni ključ.
- **Tumačiš `LIMIT` kao broj kolona:** ograničava broj redova.
- **Tumačiš `OFFSET 12` kao početak od 12. reda:** preskače 12 redova, pa prvi vraćeni red je 13. u sortiranom nizu.
- **Zameniš redosled u sintaksi sa zarezom:** `LIMIT offset, count` nije isto napisan redosledom kao `LIMIT count OFFSET offset`.

- **Proslediš negativnu veličinu stranice:** u SQLite-u negativan `LIMIT` može ukloniti gornju granicu.
- **Koristiš veliki `OFFSET` bez razmišljanja o trošku:** baza može morati da pređe i preskoči mnogo prethodnih redova.
- **Misliš da `LIMIT` računa ukupan broj pogodaka:** koristi `COUNT(*)` za broj svih odgovarajućih redova.
- **Zaboraviš da promene podataka pomeraju stranice:** `OFFSET` straničenje može prikazati pomerene rezultate ako se podaci menjaju između zahteva.

---

## Provera razumevanja

**1. Na šta `LIMIT 5` utiče — broj kolona ili broj redova?**

- Odgovor: `LIMIT 5` ograničava broj vraćenih redova na najviše pet; ako upit pronađe manje od pet redova, vratiće ih manje. Ne ograničava broj kolona — oblik kolona određuje `SELECT` lista.

**2. Zašto upit sa `LIMIT` treba obično da ima `ORDER BY`?**

- Odgovor: Bez `ORDER BY` SQL ne garantuje redosled redova, pa `LIMIT` ne određuje koji će redovi biti izabrani. `ORDER BY` određuje redosled prema navedenim kriterijumima, ali redosled redova koji su izjednačeni po svim tim kriterijumima i dalje nije definisan. Za ponovljiv izbor dodaj jedinstveni tie-breaker, na primer primarni ključ; to daje deterministički redosled za nepromenjen skup podataka.

**3. Šta vraća `LIMIT 5 OFFSET 5` ako je rezultat stabilno sortiran?**

- Odgovor: `OFFSET 5` preskače prvih pet redova, a `LIMIT 5` vraća najviše narednih pet. Ako `ORDER BY` određuje jedinstven redosled i podaci se ne promene, to su pozicije od 6. do 10. u sortiranom rezultatu; ako je preostalo manje od pet redova, vratiće se samo oni.

**4. Koliko redova preskače `OFFSET 12`, i od kog reda počinje sledeći rezultat?**

- Odgovor: `OFFSET 12` preskače prvih 12 redova, tako da sledeći rezultat počinje od 13. reda u sortiranom nizu.

**5. Zašto je `LIMIT 5, 12` lako pogrešno pročitati?**

- Odgovor: U SQLite sintaksi `LIMIT offset, count` prvi broj je pomeraj, a drugi broj je najveći broj vraćenih redova. Zato `LIMIT 5, 12` preskače pet redova i vraća najviše narednih 12; lako je pogrešno protumačiti prvi broj kao veličinu rezultata. Čitljiviji ekvivalent je `LIMIT 12 OFFSET 5`.

**6. Šta SQLite radi sa negativnim `LIMIT`-om, a šta sa negativnim `OFFSET`-om?**

- Odgovor: Negativan `LIMIT` znači da nema gornje granice broja redova; uz `OFFSET` se vraćaju svi redovi od tog pomeraja nadalje. Negativan `OFFSET` SQLite tretira kao `0`, pa se ne preskače nijedan red — ne izaziva grešku. To je SQLite specifično ponašanje; aplikacija ipak treba da validira `LIMIT` kao pozitivan broj i `OFFSET` kao nenegativan broj, umesto da se oslanja na njega.

**7. Kako dobijaš ukupan broj pogodaka, a ne samo prvih nekoliko?**

- Odgovor: Koristi `COUNT(*)` sa istim izvorom i filterima kao u upitu za rezultate, ali bez `LIMIT`-a i `OFFSET`-a. Na primer, ako tražiš numere čiji naziv počinje slovom `A`, ukupan broj pogodaka dobijaš ovako:

  ```sql
  SELECT COUNT(*) AS total_matches
  FROM tracks
  WHERE Name LIKE 'A%';
  ```

  Bez `WHERE` uslova `COUNT(*)` bi prebrojao sve redove tabele, a ne samo pogotke konkretnog filtera.

**8. Zašto jedinstveni kriterijum u `ORDER BY` pomaže pri straničenju?**

- Odgovor: Ako poslednji kriterijum sortiranja jedinstveno razlikuje svaki red, kao primarni ključ, svaki red ima jednoznačnu poziciju u rezultatu za nepromenjen skup podataka. Bez takvog kriterijuma, redovi jednaki po svim izrazima iz `ORDER BY` mogu se pojaviti bilo kojim međusobnim redosledom, pa granica stranice može pasti na različito mesto pri ponovnom izvršavanju. Jedinstveno sortiranje ne sprečava pomeranje stranica ako se podaci između zahteva promene.

**9. Zašto običan `OFFSET` može biti nepouzdan ako se podaci menjaju između zahteva?**

- Odgovor: `OFFSET` bira redove prema njihovim trenutnim pozicijama u sortiranom rezultatu. Ako se pre sledeće stranice ubaci ili obriše red pre granice `OFFSET`-a, pozicije se pomere: korisnik može ponovo dobiti već viđen red ili preskočiti red koji još nije video. `ORDER BY` sa jedinstvenim kriterijumom uklanja neodređenost redosleda za isti skup podataka, ali ne sprečava ovo pomeranje kada se skup promeni.

**10. Koja je razlika između offset i keyset straničenja?**

- Odgovor: Offset straničenje koristi `LIMIT` i `OFFSET` da preskoči određeni broj pozicija; jednostavno je za prikaz ili direktan skok na broj stranice, ali dubok `OFFSET` može biti skup, a umetanje ili brisanje redova pre granice može pomeriti naredne stranice. Keyset straničenje pamti vrednosti kriterijuma sortiranja poslednjeg reda prethodne stranice i traži redove koji dolaze posle tog kursora. Za to `ORDER BY` mora dati jednoznačan redosled, obično uz jedinstveni tie-breaker. Keyset je često pogodniji za uzastopno učitavanje velikih rezultata i manje je osetljiv na promene pre kursora, ali ne zamrzava skup podataka: brisanje redova, promena vrednosti za sortiranje ili novi redovi posle kursora mogu promeniti narednu stranicu.

**Napomena:** Keyset straničenje je često koristan izbor za sekvencijalno učitavanje velikih ili često menjanih rezultata: ne mora da preskače sve prethodne redove i smanjuje pomeranje stranica izazvano izmenama pre kursora. Ipak, ono samo po sebi ne garantuje da će sve stranice prikazivati isti snimak podataka; za takvu konzistentnost potreban je odgovarajući dogovor o snapshot-u ili transakciji. Offset straničenje je jednostavnije kada je važan direktan skok na broj stranice, ali veliki pomeraji mogu biti skupi, a promene pre pomeraja mogu izazvati ponavljanje ili preskakanje redova.

---

## Vežbe

Ove vežbe su osmišljene da proveriš svoje razumevanje `LIMIT` i `OFFSET` klauzula u SQLite-u. Pokušaj da primeniš naučene koncepte i obrati pažnju na potencijalne greške i specifičnosti koje smo ranije opisali. Zapiši svoja zapažanja i razmišljanja, jer će ti pomoći da bolje razumeš straničenje i njegovo ponašanje u različitim scenarijima.

### Vežba 1 — Prikaži ograničen broj numera

1. Prikaži `TrackId` i `Name` za prvih pet numera sortirano po `TrackId`.
2. Pokreni upit bez `LIMIT` i uporedi broj vraćenih redova.
3. Objasni zašto `LIMIT 5` ne znači da tabela ima pet redova.

---

### Vežba 2 — Sledeća stranica

1. Koristi `LIMIT 5 OFFSET 5` da prikažeš drugu stranicu od po pet numera.
2. Proveri da li su identifikatori od 6 do 10.
3. Ponovi za treću stranicu i objasni kako si izračunao `OFFSET`.

---

### Vežba 3 — Oponašaj primer iz transkripta

Napiši upit koji sortira numere po `TrackId`, preskače 12 redova i vraća narednih 12. Zapiši `TrackId` prvog i poslednjeg vraćenog reda. Objasni zašto prvi nije broj 12.

---

### Vežba 4 — Sortiranje sa ponovljenim vrednostima

Prikaži deset najdužih numera sortirano po `Milliseconds` opadajuće. Kao dodatni kriterijum koristi `TrackId` rastuće i objasni zašto je koristan.

---

### Vežba 5 — Granični slučajevi

Pokreni upite sa `LIMIT 0`, negativnim `LIMIT`, negativnim `OFFSET` i `OFFSET` većim od broja redova. Zapiši rezultat svakog od njih i objasni zašto aplikacija ipak treba da validira ulazne vrednosti.

---

### Vežba 6 — Izbroj pogodke odvojeno od prikaza

Nad tabelom `tracks` izračunaj koliko redova ispunjava `AlbumId = 1`. Zatim prikaži samo četiri reda istog skupa, sortirana po `TrackId`. Uporedi broj iz `COUNT(*)` sa brojem prikazanih redova.

---

### SQLAlchemy vežbe

Uporedi [SQL skriptu](../playground/sql/04_some_sqlite_operators/05_sqlite_LIMIT_clause.sql) sa [Python primerom](../sqlalchemy_chinook/playground/04_some_sqlite_operators/05_limit.py).

1. Prikaži prvu i treću stranicu od po pet redova; objasni kako računaš `.offset()` i zašto je `ORDER BY` važan.
2. Promeni ID albuma i uporedi ukupan `COUNT(*)` sa brojem prikazanih redova. Ispitaj i `.limit(0)`.

---

## Zvanična dokumentacija

- [SQLite — SELECT, LIMIT klauzula](https://www.sqlite.org/lang_select.html#the_limit_clause): sintaksa, dozvoljene vrednosti, negativni `LIMIT`/`OFFSET` i redosled brojeva u sintaksi sa zarezom.

- [PostgreSQL 19 — LIMIT i OFFSET](https://www.postgresql.org/docs/19/queries-limit.html): ponašanje `NULL` parametara, jedinstveni redosled i trošak preskočenih redova.

---
