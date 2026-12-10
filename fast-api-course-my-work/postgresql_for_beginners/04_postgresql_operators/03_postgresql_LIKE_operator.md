# 03 — `LIKE` i `ILIKE` u PostgreSQL-u

## Cilj lekcije

`LIKE` proverava da li tekst odgovara obrascu, a `ILIKE` je PostgreSQL proširenje koje obrazac poredi bez razlikovanja velikih i malih slova prema aktivnom jezičkom okruženju. U ovoj lekciji razjasnićemo šta znače džokeri `%` i `_`, zašto obrazac mora da odgovara celom tekstu, kako se doslovno traže džokeri pomoću `ESCAPE`, po čemu se PostgreSQL razlikuje od SQLite-a i kako se ova provera izražava u SQLAlchemy-ju 2.0.

Prethodna lekcija u oblasti 04 obrađuje [`IN` i `NOT IN`](./02_postgresql_IN_operator.md), a osnovni oblik `LIKE` uslova već je prikazan u lekciji o [`WHERE`](../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md). Ovaj materijal produbljuje obrazac i PostgreSQL razlike bez ponavljanja celog gradiva o `WHERE` i `NULL`. Kao prenosivu polaznu tačku koristi SQLite lekciju [`LIKE`](../../sqlite_for_beginners/04_some_sqlite_operators/03_sqlite_LIKE_operator.md).

## Šta znači `LIKE`

`LIKE` je predikat — SQL izraz koji vraća logički rezultat — za poređenje teksta sa tekstualnim obrascem. Znakovi `%` i `_`, kada imaju posebno značenje u obrascu, nazivaju se džokerima. Osnovni oblik je:

```sql
tekstualni_izraz LIKE 'obrazac'
```

PostgreSQL vraća tip `boolean`: `TRUE`, `FALSE` ili `NULL` kada rezultat nije poznat zbog `NULL` operanda. Za obične tekstualne vrednosti, `NOT LIKE` negira konačan rezultat `LIKE`.

U obrascu dva znaka imaju posebno značenje:

| Džoker | Značenje              | Primer                                                       |
| ------ | --------------------- | ------------------------------------------------------------ |
| `%`    | Nula ili više znakova | `'A%'` odgovara tekstu `'A'`, `'Apple'` ili `'A long title'` |
| `_`    | Tačno jedan znak      | `'A_'` odgovara `'AB'` i `'A7'`, ali ne `'A'` ni `'ABC'`     |

Ostali znakovi u obrascu porede se kao tekst, uz pravila kolacije koja važe za izraz. **Kolacija** je skup pravila po kojima se tekst poredi i sortira; detalji kolacija zavise od podešavanja baze i obrađuju se u odgovarajućem kontekstu, pa ovde nećemo ponavljati celu teoriju.

## Obrazac se poredi sa celim tekstom

`LIKE` ne traži automatski podniz bilo gde u vrednosti: obrazac mora da opiše celu vrednost. Zbog toga položaj `%` menja kriterijum, a za „sadrži ovaj tekst“ obično se stavlja `%` sa obe strane traženog niza.

```mermaid
flowchart LR
    value["The Wild One"] --> pattern["LIKE '%Wild%'"]
    pattern --> prefix["Početni % dopušta 'The '"]
    pattern --> fixed["Wild se poredi kao običan tekst"]
    pattern --> suffix["Završni % dopušta ' One'"]
    prefix --> result["Ceo tekst odgovara obrascu"]
    fixed --> result
    suffix --> result
```

| Obrazac    | Šta traži                                                                        |
| ---------- | -------------------------------------------------------------------------------- |
| `'Wild'`   | Tačno tekst `'Wild'`                                                             |
| `'Wild%'`  | Tekst koji počinje sa `'Wild'`                                                   |
| `'%Love'`  | Tekst koji se završava sa `'Love'`                                               |
| `'%Love%'` | Tekst koji sadrži `'Love'` bilo gde                                              |
| `'_r%'`    | Tekst čiji je drugi znak `r`                                                     |
| `'A_%'`    | Tekst koji počinje sa `A` i ima bar još jedan znak                               |
| `'A%o'`    | Tekst koji počinje sa `A` i završava se sa `o`                                   |
| `'A%o%'`   | Tekst koji počinje sa `A` i kasnije sadrži `o`, bez zahteva da se njime završava |

`%` može da odgovara i praznom nizu, dok `_` zahteva jedan znak. Zato `'A%'` odgovara i tekstu `'A'`, ali `'A_%'` ne odgovara tekstu `'A'`; podvlaka zahteva još jedan znak iza slova `A`.

Pokreni izraze na nekoliko konkretnih vrednosti:

```sql
SELECT
    'Wild Flower' LIKE 'Wild%' AS starts_with_wild,
    'The Wild One' LIKE '%Wild%' AS contains_wild,
    'Lost in Love' LIKE '%Love' AS ends_with_love,
    'Bach' LIKE '_ach' AS one_character_before_ach,
    '' LIKE '%' AS percent_matches_empty_text,
    '' LIKE '_' AS underscore_needs_a_character;
```

Prva četiri rezultata su `TRUE`; poslednja dva su `TRUE` i `FALSE`. `''` je prazan tekst, a ne `NULL`: `%` može da odgovara nula znakova, dok `_` zahteva jedan znak.

## Primer sa Chinook podacima

U PostgreSQL šemi naziv kolone je `name`, napisan malim slovima, a ne SQLite naziv `Name`. Ovaj upit bira numere čiji naziv počinje sa `Wild`:

```sql
SELECT track_id, name
FROM tracks
WHERE name LIKE 'Wild%'
ORDER BY name, track_id;
```

U lokalnoj bazi `chinook_postgresql_practice` upit vraća pet redova:

| `track_id` | `name`             |
| ---------: | ------------------ |
|       1245 | `Wildest Dreams`   |
|       2633 | `Wild Flower`      |
|       2627 | `Wild Hearted Son` |
|       2944 | `Wild Honey`       |
|       1973 | `Wild Side`        |

`ORDER BY name, track_id` određuje predvidiv redosled, a `track_id` razrešava slučaj kada se nazivi ponavljaju. Obrazac `'Wild%'` traži prefiks; za naziv koji sadrži niz `Wild` bilo gde upiši obrazac `'%Wild%'`.

```sql
SELECT track_id, name
FROM tracks
WHERE name LIKE '%Wild%'
ORDER BY name, track_id
LIMIT 10;
```

Operator `||` u prvom objašnjenju predstavlja spajanje tekstualnih vrednosti u PostgreSQL-u, ali za početne primere čitljivije je direktno napisati ceo obrazac `'%Wild%'`. `LIMIT 10` ograničava broj vraćenih redova, ne menja značenje `LIKE` uslova.

## `LIKE` i `ILIKE`: velika i mala slova

U uobičajenoj kolaciji koja razlikuje velika i mala slova, `LIKE` ih takođe razlikuje: obrazac `'wild%'` neće odgovarati tekstu `'Wild Flower'`. Pošto rezultat tekstualnog poređenja zavisi od kolacije, primer izričito koristi PostgreSQL-ovu kolaciju `"C"` da bi poređenje ASCII teksta bilo predvidivo; detalje drugih kolacija ostavljamo za njihov zaseban kontekst.

```sql
SELECT
    ('Wild Flower' COLLATE "C") LIKE ('wild%' COLLATE "C") AS like_case_sensitive,
    ('Wild Flower' COLLATE "C") ILIKE ('wild%' COLLATE "C") AS ilike_case_insensitive;
```

Rezultati su `FALSE` i `TRUE`. `ILIKE` je PostgreSQL proširenje, nije standardni SQL operator; ono radi poređenje obrasca bez razlikovanja velikih i malih slova prema aktivnom lokalitetu (_locale_), odnosno jezičkom skupu pravila servera. `ILIKE` ne znači automatsko uklanjanje akcenata ili normalizovanje teksta, a precizno ponašanje slova zavisi od lokalnih pravila i kolacije.

```mermaid
flowchart TD
    need["Koju tekstualnu proveru želiš?"] --> exact{"Tačno jednaka vrednost?"}
    exact -->|Da| equals["Koristi ="]
    exact -->|Ne| case{"Da li poređenje treba da razlikuje velika i mala slova?"}
    case -->|Da| like["Koristi LIKE"]
    case -->|Ne, u PostgreSQL-u| ilike["Koristi ILIKE"]
    like --> pattern["Izaberi prefiks, sufiks ili podniz pomoću % i _"]
    ilike --> pattern
```

Za isti Chinook filter možeš da upotrebiš `ILIKE`:

```sql
SELECT track_id, name
FROM tracks
WHERE name ILIKE 'wild%'
ORDER BY name, track_id;
```

Na lokalnoj bazi ovaj upit pronalazi istih pet `Wild...` naziva kao prethodni `LIKE 'Wild%'` primer, iako obrazac počinje malim slovom. Nasuprot tome, `name LIKE 'wild%'` u toj bazi ne nalazi nijedan od tih redova.

SQLite se u ovom pogledu ponaša drugačije: ugrađeni SQLite `LIKE` podrazumevano ignoriše razliku velikih i malih ASCII slova, dok PostgreSQL `LIKE` u uobičajenoj kolaciji koja razlikuje velika i mala slova tu razliku zadržava. SQLite nema ugrađeni PostgreSQL `ILIKE` operator. Zbog toga prenosi se osnovna sintaksa `LIKE` i džokeri, ali ne pretpostavljaj isto ponašanje kada prenosiš filter između baza.

## Doslovni znakovi `%` i `_` pomoću `ESCAPE`

Pošto `%` i `_` imaju posebno značenje, za traženje baš tih znakova moraš označiti da ih obrazac tretira doslovno. Klauzula `ESCAPE` određuje jedan znak koji u obrascu označava da sledeći znak treba čitati doslovno:

```sql
SELECT
    '100% organic' LIKE '100!% organic' ESCAPE '!' AS literal_percent,
    'SKU_A' LIKE 'SKU!_A' ESCAPE '!' AS literal_underscore,
    'wow!' LIKE 'wow!!' ESCAPE '!' AS literal_escape_character;
```

Sva tri izraza vraćaju `TRUE`: `!%` znači doslovni znak `%`, `!_` znači doslovnu podvlaku, a `!!` znači sam znak `!`. Izraz posle `ESCAPE` mora da bude tačno jedan znak. Isti postupak možeš koristiti i uz `ILIKE`, jer se `ESCAPE` odnosi na tumačenje obrasca, ne na razlikovanje velikih i malih slova.

PostgreSQL po podrazumevanom ponašanju koristi obrnutu kosu crtu `\` kao escape znak u `LIKE` obrascu; SQLite je bez eksplicitne `ESCAPE` klauzule tretira kao običan znak. Da bi upit bio jasniji i ponašao se jednako u oba sistema, u primerima je korisno izabrati vidljiv escape znak kao `!` i navesti ga eksplicitno. Podešavanje sesije `standard_conforming_strings` određuje kako se obrnuta kosa crta tumači unutar običnih SQL tekstualnih literala; za ovu lekciju je dovoljno da znaš da eksplicitni `ESCAPE '!'` izbegava tu dodatnu zabunu.

## Vezani parametri i doslovna pretraga korisničkog unosa

**Vezani parametar** (_bind parameter_) je vrednost koju aplikacija prosleđuje odvojeno od SQL teksta. Parametar čuva strukturu SQL upita, ali ne menja značenje `%` i `_` unutar `LIKE` obrasca: ako korisnički unos sadrži te znakove, oni i dalje rade kao džokeri. To su dve odvojene stvari — parametrizacija štiti strukturu upita, a escapovanje obrasca određuje da li se `%` i `_` tumače doslovno.

Ako korisnik želi doslovno da pretražuje tekst `100%_ready!`, prvo escape-uj sam escape znak, a zatim džokere:

```sql
SELECT '100%_ready!' LIKE '%100!%!_ready!!%' ESCAPE '!' AS literal_search;
```

Rezultat je `TRUE`. U obrascu su početni i završni `%` namerni džokeri za „sadrži“, dok `!%`, `!_` i `!!` označavaju doslovne znakove iz unosa. Escape znak se obrađuje prvi zato što i on sam može da se pojavi u korisničkom tekstu.

Kada se obrazac sastavlja u aplikaciji, escape-uj vrednost u Python-u i prosledi je kroz `.like()` ili `.ilike()` sa istim `escape` znakom; ne konkateniraj tu vrednost u SQL naredbu. U odeljku o SQLAlchemy-ju prikazan je ceo primer.

## `NULL` i `NOT LIKE`

Ako je tekst ili obrazac `NULL`, rezultat `LIKE`/`ILIKE` je `UNKNOWN`, prikazan kao `NULL`; negacija `NOT LIKE` ili `NOT ILIKE` ne pretvara nepoznato u `TRUE`. `WHERE` vraća samo redove čiji uslov je `TRUE`, pa redovi sa nepoznatim rezultatom ne prolaze filter. Za pronalaženje nedostajućih vrednosti koristi `IS NULL`, što je detaljno objašnjeno u lekciji o [`NULL` vrednostima](../02_retriving_data_and_manipulating_data/07_identifying_null_values.md).

```sql
SELECT
    NULL::text LIKE 'Wild%' AS null_like,
    NULL::text NOT LIKE 'Wild%' AS null_not_like,
    'Wild Flower' LIKE NULL::text AS null_pattern;
```

Sva tri rezultata su `NULL`, ne `TRUE` ili `FALSE`. Ovo je isti SQL princip koji si već video kod `IN` i `BETWEEN`; `LIKE` ne pravi izuzetak za nedostajuće vrednosti.

## `LIKE` nije `GLOB`, `SIMILAR TO` niti regularni izraz

SQLite `GLOB` je drugi operator i koristi džokere `*` i `?`; PostgreSQL ne podržava SQLite-ov `GLOB` operator. Nemoj zameniti `*` za `%` ili `?` za `_` i očekivati isti rezultat. Sledeća lekcija u ovoj oblasti uporediće SQLite `GLOB` sa PostgreSQL načinima za složenije obrasce, uključujući `SIMILAR TO` — SQL operator za obrasce sa dodatnim pravilima — i POSIX regularne izraze, odnosno bogatiji jezik za opis obrazaca; njihove sintakse i mogućnosti ne obrađujemo detaljno ovde.

## Kratka napomena o indeksima i performansama

**Indeks** je dodatna struktura podataka koja može da ubrza pronalaženje redova, ali nije tema ove lekcije i neće uvek biti korišćen. Obrazac sa fiksnim prefiksom, kao `LIKE 'Wild%'`, ponekad može da se iskoristi uz odgovarajući indeks, kolaciju i plan upita; obrazac koji počinje sa `%`, kao `LIKE '%Wild%'`, nema fiksni početak za običnu B-tree pretragu prefiksa. Za sada zapamti samo razliku između pretrage prefiksa i pretrage podniza, a detalje indeksa i plana uči u okviru teme optimizacije upita.

## Poređenje sa SQLite-om

| Tema                                               | PostgreSQL                                            | SQLite                                                     |
| -------------------------------------------------- | ----------------------------------------------------- | ---------------------------------------------------------- |
| Džoker za nula ili više znakova                    | `%`                                                   | `%`                                                        |
| Džoker za tačno jedan znak                         | `_`                                                   | `_`                                                        |
| Poklapanje                                         | Obrazac pokriva ceo tekst                             | Obrazac pokriva ceo tekst                                  |
| Uobičajeno ponašanje `LIKE` za velika/mala slova   | Obično ih razlikuje uz kolaciju koja pravi tu razliku | Podrazumevano ignoriše ASCII razliku velikih i malih slova |
| Operator koji ignoriše razliku velikih/malih slova | PostgreSQL `ILIKE`; nije standardni SQL               | Nema ugrađenog `ILIKE` operatora                           |
| Podrazumevani escape znak u obrascu                | `\`                                                   | Nema podrazumevanog escape znaka; navedi `ESCAPE`          |
| `NULL`                                             | `LIKE` i `NOT LIKE` mogu dati `UNKNOWN`/`NULL`        | Isto osnovno SQL ponašanje                                 |
| `GLOB`                                             | Nije podržan kao SQLite operator                      | Podržan sa džokerima `*` i `?`                             |

Prenosivi deo su osnovni `LIKE` operator, džokeri `%` i `_`, pravilo da obrazac opisuje ceo tekst i `ESCAPE` klauzula. Osetljivost na velika i mala slova, podrazumevani escape znak i podrška za `ILIKE`/`GLOB` zavise od sistema baze i kolacije. Pri prelasku sa SQLite-a na PostgreSQL proveri konkretne obrasce na ciljnoj bazi umesto da pretpostaviš iste rezultate.

## Veza sa SQLAlchemy 2.0

SQLAlchemy koristi `.like()` i `.ilike()` da napravi uslov nad atributom modela. **Dijalekt** je SQLAlchemy komponenta koja prilagođava generisani SQL izabranom DBMS-u. PostgreSQL dijalekt koristi operator `ILIKE`, dok generički dijalekti mogu isto ponašanje izraziti pomoću `lower(kolona) LIKE lower(parametar)`; zato generisani SQL zavisi od ciljne baze. `Track` je Python model mapiran na PostgreSQL tabelu `tracks`, a SQLAlchemy prosleđuje obrazac kao vezani parametar:

```python
from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track

prefix_pattern = "Wild%"
case_insensitive_pattern = "wild%"

like_statement = (
    select(Track.track_id, Track.name)
    .where(Track.name.like(prefix_pattern))
    .order_by(Track.name, Track.track_id)
)
ilike_statement = (
    select(Track.track_id, Track.name)
    .where(Track.name.ilike(case_insensitive_pattern))
    .order_by(Track.name, Track.track_id)
)

with SessionLocal() as session:
    like_rows = session.execute(like_statement).all()
    ilike_rows = session.execute(ilike_statement).all()
```

Ako želiš da pretražuješ korisnički unos doslovno, escape-uj escape znak pre džokera i koristi isti escape znak u `.like()`:

```python
search_term = "100%_ready!"
escape_character = "!"
escaped_term = (
    search_term.replace(escape_character, escape_character * 2)
    .replace("%", escape_character + "%")
    .replace("_", escape_character + "_")
)
pattern = f"%{escaped_term}%"

literal_search = (
    select(Track.track_id, Track.name)
    .where(Track.name.like(pattern, escape=escape_character))
    .order_by(Track.name, Track.track_id)
)
```

F-string ovde sastavlja samo vrednost obrasca u Python-u, a SQLAlchemy je i dalje šalje kao vezani parametar. Escapovanje `%` i `_` je dodatno potrebno zato što parametrizacija ne pretvara džokere u doslovne znakove. Ako želiš pretragu bez razlikovanja velikih i malih slova, zameni `.like(...)` sa `.ilike(...)`; ostale provere i dalje važe.

## Česte greške

- **Očekuješ da `LIKE 'Wild'` pronađe podniz:** obrazac pokriva celu vrednost; za pretragu bilo gde koristi `'%Wild%'`.
- **Mešaš `%` i `_`:** `%` odgovara nula ili više znakova, a `_` tačno jednom znaku.
- **Staviš `%` na pogrešno mesto:** `'Wild%'` traži prefiks, `'%Wild'` sufiks, a `'%Wild%'` podniz.
- **Pretpostaviš da PostgreSQL `LIKE` radi kao SQLite `LIKE`:** SQLite po podrazumevanom ponašanju ignoriše ASCII razliku velikih i malih slova, dok PostgreSQL `LIKE` u uobičajenoj kolaciji koja razlikuje velika i mala slova tu razliku zadržava.
- **Pretpostaviš da je `ILIKE` prenosiv SQL:** to je PostgreSQL proširenje; drugi DBMS-i mogu zahtevati drugi operator ili izraz.
- **Tražiš doslovni `%` ili `_` bez `ESCAPE`:** koristi eksplicitnu klauzulu poput `ESCAPE '!'` i escapuj džoker u obrascu.
- **Misliš da vezani parametar automatski escapuje džokere:** parametar štiti SQL strukturu, ali `%` i `_` u njegovoj vrednosti i dalje imaju značenje obrasca.
- **Očekuješ da `NOT LIKE` uključi `NULL`:** `NOT UNKNOWN` ostaje `UNKNOWN`; za nedostajuće vrednosti koristi `IS NULL`.
- **Prenosiš `GLOB` džokere u PostgreSQL:** SQLite `GLOB` koristi `*` i `?`, a PostgreSQL nema taj operator.
- **Pretpostaviš da je svaki `LIKE` brz ili da koristi indeks:** plan zavisi od obrasca, indeksa, kolacije, podataka i PostgreSQL planera.

## Provera razumevanja

1. Koja je razlika između `%` i `_`?
2. Zašto `LIKE 'Wild'` nije pretraga podniza, a koji obrazac traži `Wild` bilo gde?
3. Koja je razlika između obrazaca `'A%o'` i `'A%o%'`?
4. Kako u PostgreSQL-u tražiš doslovne znakove `%`, `_` i sam `ESCAPE` znak?
5. Koja je razlika u podrazumevanoj osetljivosti na velika i mala slova kod SQLite `LIKE` i PostgreSQL `LIKE`?
6. Da li je `ILIKE` standardni SQL operator i na šta treba obratiti pažnju pri prenosu upita?
7. Zašto `NOT LIKE` ne vraća redove čija je tekstualna vrednost `NULL`?
8. Zašto vezani parametar koji sadrži `%` i dalje može da bude obrazac?
9. Zašto se PostgreSQL `GLOB` primer ne može pokrenuti bez izmene?
10. Zašto obrazac koji počinje sa `%` može imati drugačiji učinak na običnu pretragu indeksom od obrasca sa fiksnim prefiksom?

## Vežbe

### Vežba 1 — Prefiks, sufiks i podniz

Napiši tri upita nad `tracks.name` koji pronalaze nazive koji počinju sa `Love`, završavaju se sa `Love` i sadrže `Love` bilo gde. Za svaki obrazac objasni šta početni i završni `%` dozvoljavaju.

### Vežba 2 — Tačan broj znakova

Uporedi `'AB' LIKE 'A_'`, `'A' LIKE 'A_'` i `'ABC' LIKE 'A_'`. Zatim objasni zašto obrazac `'A_%'` ima drugačiji uslov od `'A%'`.

### Vežba 3 — `LIKE` naspram `ILIKE`

Pokreni isti Chinook upit sa `name LIKE 'Wild%'` i `name LIKE 'wild%'`, pa uporedi rezultate sa `name ILIKE 'wild%'`. Zapiši zašto PostgreSQL rezultat nije isti kao podrazumevano SQLite ponašanje.

### Vežba 4 — Doslovni džokeri

Pokreni `ESCAPE '!'` primer za doslovni `%`, `_` i `!`. Izmeni obrazac tako da ukloniš po jedan escape znak i predvidi koji deo će PostgreSQL protumačiti kao džoker pre pokretanja upita.

### Vežba 5 — `NULL` i negacija

Uporedi `NULL::text LIKE 'A%'`, `NULL::text NOT LIKE 'A%'` i `NULL::text IS NULL`. Objasni zašto prva dva izraza nisu način da proveriš nedostajuću vrednost.

### Vežba 6 — Pretraga iz aplikacije

Za pojam koji sadrži `%`, `_` i izabrani `ESCAPE` znak napiši Python escapovanje, sastavi obrazac za pretragu podniza i prosledi ga SQLAlchemy `.like(..., escape="!")`. Objasni razliku između vezanog parametra i escapovanja obrasca.
