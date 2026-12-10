# 04 — PostgreSQL alternative za SQLite `GLOB`

## Cilj lekcije

SQLite `GLOB` koristi džokere `*` i `?` i skupove znakova poput `[a-z]`, ali PostgreSQL nema operator `GLOB` niti istu sintaksu. U ovoj lekciji naučićeš kako da jednostavne `GLOB` obrasce preneseš na `LIKE`, kada je korisniji `SIMILAR TO`, kada treba POSIX regularni izraz i zašto se njihovi znakovi ne prevode jedan-na-jedan.

Prethodna lekcija u oblasti obrađuje [`LIKE` i `ILIKE`](./03_postgresql_LIKE_operator.md), pa ovde ne ponavljamo detaljno `%`, `_` i `ESCAPE`; te pojmove ćemo koristiti za poređenje. Kao polaznu tačku koristićemo SQLite lekciju [`GLOB`](../../sqlite_for_beginners/04_some_sqlite_operators/04_sqlite_GLOB_operator.md).

## Zašto PostgreSQL nema direktan `GLOB`

`GLOB` u SQLite-u poredi tekstualnu vrednost sa obrascem u kojem `*` znači nula ili više znakova, `?` znači tačno jedan znak, a uglaste zagrade opisuju skup ili opseg za jedan znak. PostgreSQL ima više načina za poređenje obrazaca, ali nijedan se ne zove `GLOB` niti podrazumevano koristi potpuno ista pravila.

Zato ne treba samo prepisati SQLite obrazac u PostgreSQL upit: isti znak može biti običan tekst u jednom operatoru, a metaznak sa sasvim drugim značenjem u drugom.

| SQLite `GLOB` potreba                                          | Najjednostavniji PostgreSQL pristup    | Kada ga izabrati                                             |
| -------------------------------------------------------------- | -------------------------------------- | ------------------------------------------------------------ |
| Prefiks, sufiks, podniz ili tačno jedan znak                   | `LIKE` ili `ILIKE`                     | Kada su dovoljni džokeri `%` i `_`                           |
| Skupovi znakova, alternative i pravilo punog poklapanja        | `SIMILAR TO`                           | Kada želiš obrazac sličan SQL-u sa dodatnim metaznakovima    |
| Regularni izraz, pretraga podniza ili sidrenje početka i kraja | POSIX operatori `~`, `~*`, `!~`, `!~*` | Kada ti treba izražajniji obrazac i jasno određeno ponašanje |

```mermaid
flowchart TD
    need["Koji obrazac želiš da prevedeš iz GLOB-a?"] --> simple{"Dovoljan je prefiks, sufiks, podniz ili jedan znak?"}
    simple -->|Da| like["Koristi LIKE ili ILIKE sa % i _"]
    simple -->|Ne| classes{"Treba li ti skup znakova ili alternativa uz celo poklapanje?"}
    classes -->|Da| similar["Razmotri SIMILAR TO"]
    classes -->|Ne| regex["Razmotri POSIX regex sa ~ ili ~*"]
    like --> test["Proveri rezultat na ciljnoj PostgreSQL bazi"]
    similar --> test
    regex --> test
```

## Brzo mapiranje SQLite `GLOB` obrazaca

Kod jednostavnih obrazaca prevod je najčešće direktan, ali se menjaju džokeri: SQLite `*` postaje PostgreSQL `%`, a SQLite `?` postaje PostgreSQL `_` u `LIKE` ili `SIMILAR TO` obrascu.

| SQLite `GLOB` obrazac | PostgreSQL `LIKE` obrazac                | PostgreSQL `SIMILAR TO` obrazac | POSIX regex obrazac |
| --------------------- | ---------------------------------------- | ------------------------------- | ------------------- |
| `'Man*'`              | `'Man%'`                                 | `'Man%'`                        | `'^Man.*$'`         |
| `'*Man'`              | `'%Man'`                                 | `'%Man'`                        | `'^.*Man$'`         |
| `'*Man*'`             | `'%Man%'`                                | `'%Man%'`                       | `'Man'`             |
| `'track?'`            | `'track_'`                               | `'track_'`                      | `'^track.$'`        |
| `'[Mm]an*'`           | `name LIKE 'Man%' OR name LIKE 'man%'`   | `'[Mm]an%'`                     | `'^[Mm]an.*$'`      |
| `'[a-z]*'`            | Nema jedne `LIKE` klase koja to izražava | `'[a-z]%'`                      | `'^[a-z].*$'`       |
| `'[^a-z]*'`           | Nema jedne `LIKE` klase koja to izražava | `'[^a-z]%'`                     | `'^[^a-z].*$'`      |

U poslednja tri reda, `[Mm]`, `[a-z]` i `[^a-z]` opisuju jedan znak; zvezdica u SQLite-u zatim dopušta proizvoljan nastavak. PostgreSQL `LIKE` nema ugrađenu sintaksu skupova znakova, pa za takve uslove koristi `SIMILAR TO` ili regularni izraz.

Primer `'[Mm]an*'` u `LIKE` obliku prikazan je kao logički uslov sa dva obrasca, a ne kao jedan `LIKE` obrazac; to važi za ASCII `M` i `m` kada kolacija razlikuje ta slova. Za obrasce sa mnogo dozvoljenih početnih znakova to brzo postaje nezgodno, pa je prikladnije koristiti skup znakova u `SIMILAR TO` ili regex obrascu.

## `SIMILAR TO`: SQL obrazac sa dodatnim metaznakovima

`SIMILAR TO` je SQL operator za poređenje tekstualne vrednosti sa obrascem; podržan je standardnom SQL sintaksom od SQL:1999, a PostgreSQL ga implementira kao jedan od svojih načina za podudaranje teksta. Njegova sintaksa je `izraz SIMILAR TO 'obrazac'`, a rezultat je logička vrednost.

Kao i `LIKE`, `SIMILAR TO` zahteva da obrazac odgovara **celoj** tekstualnoj vrednosti. Znak `%` odgovara nula ili više znakova, a `_` odgovara tačno jednom znaku, pa `SIMILAR TO 'Man%'` odgovara istoj vrsti prefiksa kao `LIKE 'Man%'`.

Pored `%` i `_`, `SIMILAR TO` koristi metaznakove preuzete iz regularnih izraza. **Metaznak** je znak koji u obrascu ima posebno pravilo umesto da se poredi kao običan tekst; **kvantifikator** određuje koliko puta se neposredno prethodni element može ponoviti.

| Metaznak u `SIMILAR TO` | Značenje                                          |
| ----------------------- | ------------------------------------------------- | ------------------------------------------------- |
| `%`                     | Nula ili više bilo kojih znakova, kao u `LIKE`    |
| `_`                     | Tačno jedan bilo koji znak, kao u `LIKE`          |
| `*`                     | Nula ili više ponavljanja prethodnog elementa     |
| `+`                     | Jedno ili više ponavljanja prethodnog elementa    |
| `?`                     | Nula ili jedno ponavljanje prethodnog elementa    |
| `{m,n}`                 | Od `m` do `n` ponavljanja prethodnog elementa     |
| `[abc]`                 | Jedan znak iz navedenog skupa                     |
| `[a-z]`                 | Jedan znak iz navedenog opsega                    |
| `[^a-z]`                | Jedan znak koji nije u navedenom skupu ili opsegu |
| `(obrazac)`             | Grupiše više elemenata kao jednu celinu           |
| `a                      | b`                                                | Alternativa: odgovara obrascu `a` ili obrascu `b` |

Period (`.`) nije metaznak u `SIMILAR TO`; u tom operatoru se poredi kao doslovna tačka. To je važna razlika u odnosu na POSIX regularne izraze, gde `.` obično odgovara jednom znaku.

Pogledaj zašto SQLite obrazac `Man*` ne treba prepisati kao `SIMILAR TO 'Man*'`:

```sql
SELECT
    'Man In The Box' SIMILAR TO 'Man%' AS glob_star_translation,
    'Ma' SIMILAR TO 'Man*' AS star_repeats_previous_character,
    'Man In The Box' SIMILAR TO 'Man*' AS star_is_not_glob_wildcard,
    'track1' SIMILAR TO 'track_' AS underscore_matches_one_character,
    'track10' SIMILAR TO 'track_' AS underscore_does_not_match_two_characters;
```

Rezultati su redom `TRUE`, `TRUE`, `FALSE`, `TRUE` i `FALSE`. U `SIMILAR TO 'Man*'`, zvezdica ponavlja samo prethodno slovo `n`, pa obrazac znači `Ma` iza kojeg može da sledi nula ili više slova `n`; ne znači „`Man` pa proizvoljan nastavak“.

Ako je namera SQLite `GLOB 'Man*'`, odgovarajući PostgreSQL obrazac je `LIKE 'Man%'` ili `SIMILAR TO 'Man%'`. U jednostavnom slučaju `LIKE` je jasniji izbor, a `SIMILAR TO` čuvamo za skupove znakova, alternative i slične obrasce.

### Skupovi znakova i opsezi u `SIMILAR TO`

**Skup znakova** (_character class_) je zapis u uglastim zagradama koji bira jedan znak iz navedenog skupa. U obrascu `[Mm]an%`, prvi znak može biti veliko `M` ili malo `m`, slede `an`, a `%` dozvoljava bilo kakav nastavak.

```sql
SELECT
    ('Man In The Box' COLLATE "C") SIMILAR TO '[Mm]an%' AS uppercase_m_matches,
    ('man in the box' COLLATE "C") SIMILAR TO '[Mm]an%' AS lowercase_m_matches,
    ('apple' COLLATE "C") SIMILAR TO '[a-z]%' AS lowercase_ascii_range_matches,
    ('Apple' COLLATE "C") SIMILAR TO '[a-z]%' AS uppercase_not_in_lowercase_range,
    ('Apple' COLLATE "C") SIMILAR TO '[^a-z]%' AS negated_range_matches;
```

Rezultati su redom `TRUE`, `TRUE`, `TRUE`, `FALSE` i `TRUE`. Opsezi poput `[a-z]` mogu zavisiti od kolacije; `COLLATE "C"` koristimo u ovim primerima da bi poređenje ASCII opsega bilo predvidivo. To nije pravilo za sva slova Unicode-a, pa `[a-z]` ne treba tumačiti kao „svako malo slovo, uključujući sva srpska slova“.

PostgreSQL `SIMILAR TO` i POSIX regex ne rade sa nedeterminističkim kolacijama. Za potrebe ove lekcije dovoljno je da prepoznaš da kolacija utiče na tekstualna poređenja i da za jednostavne ASCII demonstracije možemo izričito da napišemo `COLLATE "C"`; detaljno gradivo o kolacijama ostaje za odgovarajuću oblast.

U primerima sa `COLLATE "C"` poređenje razlikuje velika i mala slova, kao SQLite `GLOB`. Za jednostavan obrazac bez skupova koristi `ILIKE` kada želiš zanemarivanje veličine slova; za regex koristi `~*`, a za izričito nabrajanje samo `M` i `m` koristi `[Mm]`.

Isti skup znakova možeš primeniti na kolonu u Chinook bazi:

```sql
SELECT track_id, name
FROM tracks
WHERE name COLLATE "C" SIMILAR TO '[Mm]an%'
ORDER BY name, track_id
LIMIT 5;
```

U lokalnoj bazi `chinook_postgresql_practice` ovaj obrazac odgovara 11 numerama; prvih pet po sortiranom redosledu su `Mangueira`, `Manguetown`, `Manguetown`, `Manic Depression` i `Manifest Destiny`. Rezultati zavise od podataka u ciljnoj kopiji Chinook baze.

### Alternative i doslovni metaznakovi u `SIMILAR TO`

Znak `|` izražava alternativu, a zagrade grupišu njene mogućnosti. Na primer, `'%(Man|Woman)%'` odgovara tekstu koji bilo gde sadrži `Man` ili `Woman`, jer `%` dozvoljava tekst pre i posle grupe.

```sql
SELECT
    'The Man In The Box' SIMILAR TO '%(Man|Woman)%' AS one_alternative_matches,
    'The Child In The Box' SIMILAR TO '%(Man|Woman)%' AS no_alternative_matches;
```

Rezultati su `TRUE` i `FALSE`. Ovaj primer pokazuje grupisanje i alternativu, ali za običan prefiks ili podniz i dalje je jednostavnije koristiti `LIKE`.

U `SIMILAR TO`, `*` i `?` su metaznakovi, pa se za doslovno traženje mogu staviti u skup od jednog znaka. Zapis `[*]` znači doslovnu zvezdicu, a `[?]` doslovni upitnik.

```sql
SELECT
    'file*name' SIMILAR TO 'file[*]name' AS literal_asterisk,
    'file?name' SIMILAR TO 'file[?]name' AS literal_question_mark,
    '100%_ready' SIMILAR TO '100!%!_ready' ESCAPE '!' AS literal_percent_and_underscore;
```

Sva tri rezultata su `TRUE`. Prva dva obrasca koriste skup od jednog znaka, a poslednji koristi eksplicitnu klauzulu `ESCAPE '!'` da bi `%` i `_` bili doslovni umesto džokera.

## POSIX regularni izrazi: `~`, `~*`, `!~` i `!~*`

**Regularni izraz** (_regular expression_, često skraćeno regex) je obrazac koji opisuje skup tekstualnih nizova pomoću običnih znakova i pravila za ponavljanje, skupove, alternative i položaj. PostgreSQL podržava POSIX stil regularnih izraza, koji je izražajniji od `LIKE` i `SIMILAR TO`, ali koristi drugačije značenje za neke iste znakove.

PostgreSQL koristi sledeće operatore za POSIX regularne izraze:

| Operator            | Značenje                                                                                  |
| ------------------- | ----------------------------------------------------------------------------------------- |
| `tekst ~ obrazac`   | Tekst odgovara obrascu, uz razlikovanje velikih i malih slova                             |
| `tekst ~* obrazac`  | Tekst odgovara obrascu bez razlikovanja velikih i malih slova prema aktivnim pravilima    |
| `tekst !~ obrazac`  | Tekst ne odgovara obrascu, uz razlikovanje velikih i malih slova                          |
| `tekst !~* obrazac` | Tekst ne odgovara obrascu bez razlikovanja velikih i malih slova prema aktivnim pravilima |

Za razliku od `LIKE` i `SIMILAR TO`, POSIX regex podrazumevano može da pronađe poklapanje bilo gde unutar teksta. **Sidro** (_anchor_) je deo obrasca koji ograničava položaj poklapanja; `^` sidri obrazac na početak, a `$` na kraj teksta.

| POSIX regex znak | Značenje                          | Poređenje sa SQLite `GLOB`                                   |
| ---------------- | --------------------------------- | ------------------------------------------------------------ |
| `.`              | Tačno jedan znak                  | Odgovara nameni `?` u `GLOB`-u                               |
| `.*`             | Nula ili više znakova             | Odgovara nameni `*` u `GLOB`-u                               |
| `[Mm]`           | Jedan znak iz skupa `M` ili `m`   | Isto načelo kao `GLOB '[Mm]'`                                |
| `[^a-z]`         | Jedan znak izvan navedenog opsega | Isto načelo kao `GLOB '[^a-z]'`                              |
| `^`              | Početak teksta                    | Korisno uz GLOB obrazac koji mora početi određenim tekstom   |
| `$`              | Kraj teksta                       | Korisno uz GLOB obrazac koji mora završiti određenim tekstom |

```mermaid
flowchart LR
    text["Man In The Box"] --> regex["^Man.*$"]
    regex --> start["^ zahteva početak sa Man"]
    regex --> rest[".* dopušta bilo koji nastavak"]
    regex --> end["$ zahteva kraj teksta"]
    start --> result["Ceo tekst zadovoljava regex"]
    rest --> result
    end --> result
```

Uporedi neusidrenu pretragu podniza sa obrascem koji proverava početak i kraj teksta:

```sql
SELECT
    'The Man In The Box' ~ 'Man' AS finds_substring,
    'Man In The Box' ~ '^Man.*$' AS anchored_full_text_match,
    'The Man In The Box' ~ '^Man.*$' AS anchored_pattern_rejects_prefix,
    'track1' ~ '^track.$' AS one_character_after_track,
    'track10' ~ '^track.$' AS rejects_two_characters_after_track;
```

Rezultati su redom `TRUE`, `TRUE`, `FALSE`, `TRUE` i `FALSE`. `~ 'Man'` može da pronađe `Man` unutar dužeg teksta, dok `^Man.*$` zahteva da tekst počne sa `Man` i da se ceo preostali deo uklopi u `.*`.

Za primer SQLite obrasca `[Mm]an*`, POSIX regex zapis je `^[Mm]an.*$`. Ako želiš da prihvatiš i druga velika i mala slova bez nabrajanja slova u uglastim zagradama, možeš koristiti `~*`, na primer `name ~* '^man.*$'`; za jednostavan prefiks i dalje razmotri čitljiviji `ILIKE 'man%'`.

## `LIKE`, `SIMILAR TO` i POSIX regex nisu zamenljivi

| Osobina                                | PostgreSQL `LIKE`                      | PostgreSQL `SIMILAR TO`                             | PostgreSQL POSIX regex                                 |
| -------------------------------------- | -------------------------------------- | --------------------------------------------------- | ------------------------------------------------------ | --- | --- | ------- | --- |
| Poklapanje celog teksta                | Da                                     | Da                                                  | Ne podrazumevano; koristi `^` i `$` kada je potrebno   |
| Bilo koji niz znakova                  | `%`                                    | `%`                                                 | `.*`                                                   |
| Tačno jedan znak                       | `_`                                    | `_`                                                 | `.`                                                    |
| Skupovi znakova                        | Nema iste sintakse                     | `[abc]`, `[a-z]`, `[^a-z]`                          | `[abc]`, `[a-z]`, `[^a-z]`                             |
| Alternativa i grupisanje               | Ne                                     | `a                                                  | b`, `(a                                                | b)` | `a  | b`, `(a | b)` |
| Jednostavno ignorisanje veličine slova | `ILIKE`                                | Nema zasebnog `ISIMILAR TO` operatora               | `~*`                                                   |
| Prenosivost                            | Široko podržan, uz razlike među bazama | SQL obrazac standardizovan, ali proveri ciljnu bazu | PostgreSQL POSIX operatori su specifični za PostgreSQL |

Tabela je pomoć za izbor, a ne dokaz da se obrasci mogu proizvoljno prepisivati. Isti znak može imati različito značenje: `*` je niz znakova u SQLite `GLOB`, kvantifikator prethodnog znaka u `SIMILAR TO` i POSIX regex-u, a običan znak u PostgreSQL `LIKE`.

Za SQLite obrazac `'*Man*'`, `LIKE '%Man%'` i `SIMILAR TO '%Man%'` proveravaju da se `Man` nalazi unutar cele vrednosti. Regex obrazac `'Man'` takođe nalazi podniz bez dodatnih `.*`, jer operator `~` traži poklapanje bilo gde kada obrazac nije sidren.

## `NULL` i negacija

Ako je tekst ili obrazac `NULL`, `SIMILAR TO` i regex operatori vraćaju `NULL`, a ne `TRUE` ili `FALSE`. Negacija `NOT SIMILAR TO`, `!~` ili `!~*` ne pretvara nepoznat rezultat u `TRUE`; `WHERE` zadržava samo redove čiji uslov je `TRUE`.

```sql
SELECT
    NULL::text SIMILAR TO 'Man%' AS null_similar_to,
    NULL::text ~ 'Man' AS null_regex,
    NULL::text !~ 'Man' AS null_negated_regex;
```

Sva tri rezultata su `NULL`. Za traženje nedostajućih vrednosti koristi `IS NULL`, a ne negaciju operatora za obrazac; detaljnije objašnjenje tro-vrednosne logike nalazi se u ranijoj lekciji o [`NULL` vrednostima](../02_retriving_data_and_manipulating_data/07_identifying_null_values.md).

## Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 nema prenosivu `.glob()` metodu zato što PostgreSQL nema SQLite operator `GLOB`. Za `SIMILAR TO` možeš koristiti `.bool_op("SIMILAR TO")`, koji pravi izraz sa logičkim rezultatom, a za POSIX regex SQLAlchemy nudi `.regexp_match()`, koji PostgreSQL dijalekt prevodi u operator `~`; zastavica `i` prevodi se u `~*`.

```python
from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track

similar_statement = (
    select(Track.track_id, Track.name)
    .where(Track.name.bool_op("SIMILAR TO")("[Mm]an%"))
    .order_by(Track.name, Track.track_id)
)
regex_statement = (
    select(Track.track_id, Track.name)
    .where(Track.name.regexp_match(r"^[Mm]an.*$"))
    .order_by(Track.name, Track.track_id)
)
case_insensitive_regex_statement = (
    select(Track.track_id, Track.name)
    .where(Track.name.regexp_match(r"^man.*$", flags="i"))
    .order_by(Track.name, Track.track_id)
)

with SessionLocal() as session:
    similar_rows = session.execute(similar_statement).all()
    regex_rows = session.execute(regex_statement).all()
    case_insensitive_regex_rows = session.execute(case_insensitive_regex_statement).all()

print(len(similar_rows), similar_rows[:5])
print(len(regex_rows), regex_rows[:5])
print(len(case_insensitive_regex_rows), case_insensitive_regex_rows[:5])
```

Obrasci se prosleđuju kao vezani parametri, pa se vrednosti ne konkateniraju u SQL tekst. Vezivanje parametra štiti strukturu SQL naredbe, ali ne menja značenje džokera niti ograničava koliko složen obrazac korisnik može da prosledi.

Ne mešaj SQLAlchemy `.regexp_match()` sa SQLAlchemy `.match()`: u PostgreSQL dijalektu `.match()` obično gradi uslov za pretragu punog teksta, a ne POSIX regularni izraz. Za regex koristi `.regexp_match()`; kada nisi siguran u prevod, možeš proveriti generisani SQL pomoću `statement.compile(dialect=postgresql.dialect())`.

PostgreSQL takođe ima SQL funkciju `regexp_match(tekst, obrazac)` koja vraća izdvojene delove poklapanja kao niz tekstualnih vrednosti; to nije isto što i SQLAlchemy metoda `.regexp_match()` koja se koristi iznad kao logički uslov u `WHERE` klauzuli.

## Obrasci koje dostavlja korisnik i složenost

Ako aplikacija prihvata obrazac od korisnika, parametrizuj upit kao i svaki drugi SQLAlchemy izraz, ali imaj na umu da parametrizacija ne ograničava cenu samog obrasca. PostgreSQL dokumentacija upozorava da posebno složeni `SIMILAR TO` i POSIX regex obrasci mogu potrošiti nepredvidivo mnogo vremena ili memorije; za jednostavnu pretragu prednost daj `LIKE`, a za obrasce koje korisnik kontroliše ograniči dozvoljenu sintaksu i trajanje upita.

Za ovu lekciju dovoljno je da razlikuješ funkcionalnost operatora; procenu indeksa i plana izvršavanja radićemo u odgovarajućoj kasnijoj oblasti, na konkretnim upitima i podacima.

## Česte greške

- **Prepisuješ SQLite `Man*` kao `SIMILAR TO 'Man*'`:** u PostgreSQL-u `*` ponavlja prethodni element; za GLOB-ov niz znakova koristi `%`.
- **Koristiš `LIKE` za skup `[a-z]`:** `LIKE` nema isti oblik skupova znakova; izaberi `SIMILAR TO` ili POSIX regex.
- **Zaboravljaš da `LIKE` i `SIMILAR TO` pokrivaju ceo tekst:** dodaj `%` na odgovarajuća mesta ili pređi na regex sa pravilno izabranim sidrima.
- **Pretpostavljaš da regex `~` automatski proverava ceo tekst:** bez `^` i `$` može biti dovoljno da se poklopi samo podniz.
- **Mešaš `.` između operatora:** u `SIMILAR TO` je doslovna tačka, a u POSIX regex-u odgovara jednom znaku.
- **Tretiraš `?` kao džoker u svakom PostgreSQL operatoru:** u `LIKE` je običan znak, u `SIMILAR TO` je kvantifikator prethodnog elementa, a u POSIX regex-u je kvantifikator; doslovno ga možeš izraziti skupom `[?]`.
- **Pretpostavljaš da `[a-z]` uključuje sva mala slova Unicode-a:** to je opseg znakova čije ponašanje može zavisiti od kolacije; koristi ga samo kada odgovara konkretnom zahtevu.
- **Pretpostavljaš da parametrizacija čini proizvoljan regex jeftinim:** vezani parametar čuva strukturu SQL-a, ali složen obrazac i dalje može zahtevati mnogo računanja.
- **Koristiš SQLAlchemy `.match()` za regex:** za PostgreSQL regex koristi `.regexp_match()`, jer `.match()` služi drugoj vrsti pretrage.

## Provera razumevanja

1. Zašto se SQLite `GLOB 'Man*'` u PostgreSQL-u najčešće prevodi u `LIKE 'Man%'`, a ne u `SIMILAR TO 'Man*'`?
2. Koji PostgreSQL obrazac predstavlja tačno jedan znak u `LIKE` i `SIMILAR TO`, a koji u POSIX regex-u?
3. Koja je razlika između `[Mm]an%` i `ILIKE 'man%'` kada želiš izričito da dozvoliš samo ASCII `M` ili `m`?
4. Zašto `SIMILAR TO` zahteva da obrazac odgovara celoj vrednosti, dok regex `~ 'Man'` može da nađe podniz?
5. Šta rade sidra `^` i `$` u POSIX regex-u?
6. Zašto `.` ima različito značenje u `SIMILAR TO` i POSIX regex-u?
7. Kako bi doslovno potražio `*` u `SIMILAR TO` ili POSIX regex obrascu?
8. Zašto parametrizacija obrasca ne štiti aplikaciju od preskupog regex-a?
9. Koja je razlika između SQLAlchemy `.regexp_match()` metode i PostgreSQL funkcije `regexp_match()`?
10. Zašto se SQLite `GLOB` ne može pozvati kao PostgreSQL operator kroz prenosivi SQLAlchemy `.glob()` metod?

## Vežbe

### Vežba 1 — Prevedi jednostavne `GLOB` obrasce

Prevedi obrasce `'Man*'`, `'*Man'`, `'*Man*'` i `'track?'` u PostgreSQL `LIKE` i `SIMILAR TO` oblike, pa proveri rezultate nad literalnim tekstualnim vrednostima.

### Vežba 2 — Objasni kvantifikator `*`

Pokreni `'Ma' SIMILAR TO 'Man*'`, `'Man' SIMILAR TO 'Man*'` i `'Man In The Box' SIMILAR TO 'Man%'`; objasni zašto zvezdica u prva dva izraza nije ekvivalentna SQLite `GLOB` zvezdici.

### Vežba 3 — Skupovi, opsezi i kolacija

Uporedi `SIMILAR TO '[Mm]an%'`, `SIMILAR TO '[a-z]%'` i `SIMILAR TO '[^a-z]%'` na malim i velikim početnim slovima; ponovi proveru sa `COLLATE "C"` i objasni šta time činiš predvidljivijim.

### Vežba 4 — Podniz naspram sidrenog poklapanja

Uporedi `'The Man In The Box' ~ 'Man'`, `'The Man In The Box' ~ '^Man.*$'` i `'Man In The Box' ~ '^Man.*$'`; za svaki rezultat objasni da li regex traži podniz ili početak i kraj cele vrednosti.

### Vežba 5 — Regex kroz SQLAlchemy

U SQLAlchemy upitu nad `Track.name` prvo koristi `.bool_op("SIMILAR TO")("[Mm]an%")`, a zatim `.regexp_match(r"^[Mm]an.*$")`; uporedi redove i ispiši ili kompajliraj SQL da proveriš kako PostgreSQL dijalekt predstavlja oba uslova.

## Zvanična dokumentacija

- [PostgreSQL 19 — Pattern Matching](https://www.postgresql.org/docs/19/functions-matching.html): objašnjava `LIKE`, `SIMILAR TO`, POSIX regex operatore i bezbednosne napomene za složene obrasce.
