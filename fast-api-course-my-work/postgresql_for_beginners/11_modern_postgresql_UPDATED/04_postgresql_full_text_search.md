# 04 — Full-text search u PostgreSQL-u

## Cilj lekcije

Pretraga proizvoda treba da pronađe relevantne nazive kada kupac unese jednu ili više reči, da podrži frazu i da najbolje rezultate prikaže prve. Običan `LIKE '%copper%'` traži tekstualni podniz, ali ne razume jezičke oblike reči i sam po sebi ne rangira rezultate. PostgreSQL full-text search pretvara tekst i upit u strukturisane vrednosti koje mogu da se porede operatorom `@@`, rangiraju i prikažu sa istaknutim pojmovima.

U ovoj lekciji upoznaćeš `tsvector` i `tsquery`, jezičku konfiguraciju, `to_tsvector()`, `plainto_tsquery()`, `websearch_to_tsquery()`, `phraseto_tsquery()` i `to_tsquery()`, operator poklapanja `@@`, rangiranje pomoću `ts_rank()` i prikaz pogotka pomoću `ts_headline()`. Lekcija je PostgreSQL par [SQLite FTS5 lekcije 04](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md), ali PostgreSQL koristi svoje ugrađene tipove i operatore, a ne FTS5 virtualnu tabelu.

Svi primeri pretražuju `products.product_name` u postojećoj bazi `brightwater_postgresql_practice` na portu `5433`. SQL i SQLAlchemy vežbe su read-only; ne kreiraju tabele, trigere ili indekse i ne menjaju nastavne podatke.

## Bezbedna priprema

Poveži se eksplicitno sa PostgreSQL klasterom i Brightwater bazom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Read-only skripta je [04_full_text_search.sql](../sql/11_modern_postgresql_UPDATED/04_full_text_search.sql), a SQLAlchemy 2.0 primer je [04_full_text_search.py](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/04_full_text_search.py). Pojedinačne blokove pokreći kroz **Run Selected Query** ili celu datoteku pomoću `psql -f` nakon provere baze i porta. Nije potreban poseban `.txt` CLI fajl jer se lekcija bavi SQL upitima, a ne `psql` meta-komandama.

## 1. Od teksta do `tsvector`

**Full-text search** (_pretraga celog teksta_) traži reči i njihove jezički obrađene oblike, umesto da traži samo niz znakova unutar kolone. PostgreSQL tekstualnu vrednost može da pretvori u `tsvector`, tip koji sadrži normalizovane reči — **lekseme** — i njihove pozicije u dokumentu.

```sql
SELECT
    to_tsvector('english', 'The lamps are running') AS english_vector,
    to_tsvector('simple', 'The lamps are running') AS simple_vector;
```

`english` konfiguracija prepoznaje engleske stop-reči i koristi engleske rečnike, pa primer normalizuje `lamps` u `lamp`, `running` u `run` i izostavlja reči `the` i `are`. `simple` konfiguracija ne primenjuje isto englesko uklanjanje stop-reči i stemming; zato u vektoru zadržava oblike `lamps`, `running`, `the` i `are`. Ovaj primer pokazuje zašto konfiguracija utiče na to koje će reči biti pronađene, a ne samo na prikaz.

**Stemming** je svođenje gramatičkih oblika reči na zajedničku osnovu. **Stop-reč** je reč koju određeni rečnik izostavlja iz pretrage, često zato što je veoma česta i slabo razlikuje dokumente. Za stvarne podatke izaberi konfiguraciju koja odgovara jeziku teksta; Brightwater nazivi su na engleskom, zato primeri eksplicitno navode `english`.

Uvek je korisno navesti konfiguraciju uz `to_tsvector` i funkciju koja pravi upit. Ako se oslanjaš na podrazumevanu konfiguraciju servera, isti SQL može imati drugačiji rezultat na drugom okruženju. Jezička konfiguracija određuje parsiranje, uklanjanje stop-reči, lematizaciju ili stemming; nije isto što i kolacija za sortiranje teksta.

```mermaid
flowchart LR
    A["product_name: tekst"] --> B["to_tsvector('english', ...)"]
    B --> C["tsvector: lekseme i pozicije"]
    D["unos korisnika"] --> E["websearch_to_tsquery('english', ...)"]
    E --> F["tsquery: reči i logički odnosi"]
    C --> G["@@ poklapanje"]
    F --> G
    G --> H["ts_rank: redosled"]
    G --> I["ts_headline: prikaz pogotka"]
```

## 2. Od korisničkog teksta do `tsquery`

**`tsquery`** je PostgreSQL tip za pretraživački izraz. Može da opiše jedan pojam, više pojmova sa logičkim operatorima ili frazu. Različite funkcije ga prave za različite vrste ulaza:

| Funkcija                             | Ulazna namena                                                           | Primer                                              |
| ------------------------------------ | ----------------------------------------------------------------------- | --------------------------------------------------- | ------- |
| `plainto_tsquery(config, text)`      | Običan tekst; nepovezane reči povezuje sa AND                           | `plainto_tsquery('english', 'copper pan')`          |
| `websearch_to_tsquery(config, text)` | Prirodniji unos za pretragu sa navodnicima, `OR` i isključivanjem pojma | `websearch_to_tsquery('english', 'copper OR teak')` |
| `phraseto_tsquery(config, text)`     | Reči koje treba da se pojave kao fraza, u istom redosledu               | `phraseto_tsquery('english', 'dinner set')`         |
| `to_tsquery(config, text)`           | Ulaz već zapisan sintaksom `tsquery`                                    | `to_tsquery('english', 'copper                      | teak')` |

`plainto_tsquery()` je pogodan za običan tekst kada želiš da svi uneti pojmovi budu pronađeni. On ne tumači tekst `OR` kao logički operator: za korisnički unos sa jednostavnom pretraživačkom sintaksom koristi `websearch_to_tsquery()`. Ta funkcija razume `OR`, navodnike za frazu i prefiks `-` za isključivanje pojma.

`to_tsquery()` prima eksplicitnu sintaksu: `&` znači AND, `|` znači OR, `!` znači NOT, a `<->` označava susednost reči. Prefiks se piše kao `:*` posle lexeme-a, na primer `copp:*`; to nije isti zapis kao FTS5 prefiks `copp*`. Pošto ulaz mora biti ispravno oblikovan `tsquery`, nemoj prosleđivati sirov tekst iz pretraživačkog polja u `to_tsquery()` bez odgovarajuće obrade. Za direktan unos korisnika obično je prikladniji `websearch_to_tsquery()`.

```sql
SELECT
    plainto_tsquery('english', 'copper pan') AS all_terms,
    websearch_to_tsquery('english', 'copper OR teak') AS either_term,
    phraseto_tsquery('english', 'dinner set') AS exact_phrase,
    to_tsquery('english', 'copp:*') AS prefix_query;
```

Stop-reči mogu biti uklonjene i iz `tsquery`. Ako unos sadrži samo stop-reči, rezultat može biti prazan upit bez leksema, pa neće odgovarati nijednom dokumentu; PostgreSQL može ispisati `NOTICE` da upit nema lekseme. Aplikacija zato treba razumno da obradi prazan unos i upite koji posle jezičke obrade nemaju pretražive reči.

## 3. Poklapanje pomoću `@@`

Operator `@@` proverava da li `tsvector` dokument zadovoljava `tsquery`. U ovom kursnom primeru dokument je tekst iz `products.product_name`, ali PostgreSQL može da pravi vektor iz više tekstualnih izraza kada aplikacija želi da pretražuje, na primer, i naziv i opis.

```sql
SELECT
    product_id,
    product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ websearch_to_tsquery('english', 'copper OR teak')
ORDER BY product_name;
```

U proverenoj bazi upit vraća pet naziva: tri sa pojmom `copper` i dva sa pojmom `teak`. Običan unos `copper pan` napravljen sa `plainto_tsquery()` zahteva oba pojma; zato odgovara nazivu `Copper Frying Pan 11in`, a ne svim proizvodima koji sadrže samo jednu od tih reči.

Full-text pretraga nije pretraga podstringa. `copper` traži leksemu reči `copper`, ali ne znači „pronađi taj niz znakova na bilo kom mestu u reči“. Pretraga ne ispravlja automatski slovne greške; za delimično podudaranje teksta ili približno poređenje postoje drugi pristupi, kao što su `ILIKE` i `pg_trgm`, ali nisu cilj ove lekcije.

## 4. Rangiranje rezultata pomoću `ts_rank()`

Poklapanje odgovara na pitanje da li dokument zadovoljava upit; rangiranje pokušava da proceni koliko je dokument relevantan za taj upit. `ts_rank(document, query)` vraća numerički skor. Veći skor se po pravilu sortira prvi, pa se u PostgreSQL-u koristi `ORDER BY score DESC`.

```sql
WITH search AS (
    SELECT websearch_to_tsquery('english', 'copper OR saucepan') AS query
),
documents AS (
    SELECT
        product_id,
        product_name,
        to_tsvector('english', product_name) AS document
    FROM products
)
SELECT
    d.product_id,
    d.product_name,
    ts_rank(d.document, s.query) AS relevance
FROM documents AS d
CROSS JOIN search AS s
WHERE d.document @@ s.query
ORDER BY relevance DESC, d.product_name, d.product_id;
```

U stvarnoj Brightwater kopiji `Copper Saucepan Set` odgovara i na `copper` i na `saucepan`, pa ima veći skor od proizvoda koji odgovaraju samo na jedan pojam. `ts_rank()` nije procenat verovatnoće da je rezultat tačan niti poslovna ocena; to je skor za poređenje i sortiranje rezultata. Više redova može imati isti skor, zato dodaj stabilan sekundarni redosled kao `product_name` i jedinstveni `product_id`.

SQLite FTS5 koristi svoju `rank` vrednost i primeri je sortiraju uzlazno. PostgreSQL `ts_rank()` se tipično sortira opadajuće. Skorovi ta dva sistema imaju različite definicije i ne treba ih numerički porediti.

## 5. Fraza i prefiks

Frazu praviš pomoću `phraseto_tsquery()`, a zatim je proveravaš istim operatorom `@@`:

```sql
SELECT
    product_name,
    phraseto_tsquery('english', 'dinner set') AS query
FROM products
WHERE to_tsvector('english', product_name)
      @@ phraseto_tsquery('english', 'dinner set')
ORDER BY product_name;
```

U Brightwater bazi rezultat je `Stoneware Dinner Set 16pc`. Fraza se poredi nad normalizovanim leksemama i pozicijama, ne nad doslovnim velikim i malim slovima u originalnom tekstu. Stop-reči i razmaci mogu uticati na pozicije, pa fraznu semantiku proveri nad konkretnom konfiguracijom.

Prefix upit se može napraviti pomoću `to_tsquery()`:

```sql
SELECT product_name
FROM products
WHERE to_tsvector('english', product_name)
      @@ to_tsquery('english', 'copp:*')
ORDER BY product_name;
```

Ovaj primer nalazi tri proizvoda čije indeksirane lekseme počinju prefiksom `copp`. PostgreSQL `to_tsquery` očekuje već oblikovan upit; `websearch_to_tsquery()` nije zamena za prefiks sintaksu `:*`.

## 6. Prikaz pogotka pomoću `ts_headline()`

`ts_headline(config, document, query, options)` vraća tekstualni prikaz dokumenta sa delovima koji odgovaraju upitu. Opcije `StartSel` i `StopSel` određuju oznake oko pronađenog pojma:

```sql
WITH search AS (
    SELECT websearch_to_tsquery('english', 'copper OR teak') AS query
)
SELECT
    p.product_name,
    ts_headline(
        'english',
        p.product_name,
        s.query,
        'StartSel=<mark>, StopSel=</mark>'
    ) AS headline
FROM products AS p
CROSS JOIN search AS s
WHERE to_tsvector('english', p.product_name) @@ s.query
ORDER BY p.product_name;
```

Za naziv `Copper Frying Pan 11in`, na primer, rezultat može da bude `<mark>Copper</mark> Frying Pan 11in`. `ts_headline()` koristi originalni tekst kolone i pokušava da napravi pregled pogotka; `tsvector` sam po sebi ne čuva originalni dokument. Oznake su samo tekst u rezultatu i nisu automatski bezbedan HTML. Ako se prikaz šalje u browser, escape-uj nepouzdani izvorni tekst i pažljivo odredi kako se markup prikazuje.

Funkcija odgovara ulozi isticanja ili izvlačenja isečka u SQLite FTS5, ali API i opcije nisu isti kao `highlight()` i `snippet()`.

## 7. `LIKE` i FTS nisu isto

| Svojstvo                      | `LIKE` / `ILIKE`                     | PostgreSQL full-text search                   |
| ----------------------------- | ------------------------------------ | --------------------------------------------- |
| Osnovni smisao                | Poredi tekstualni obrazac ili podniz | Poredi leksički obrađen dokument i upit       |
| Primer                        | `product_name ILIKE '%copper%'`      | `to_tsvector('english', product_name) @@ ...` |
| Jezički stemming i stop-reči  | Ne                                   | Da, zavisno od konfiguracije                  |
| AND/OR pretraživačkih pojmova | Ručno građenje uslova/patterna       | `tsquery` funkcije i operatori                |
| Rangiranje                    | Nema ugrađen full-text skor          | `ts_rank()`                                   |
| Istaknuti pogodak             | Nema ugrađen prikaz                  | `ts_headline()`                               |
| Indeksni pristup              | Zavisi od obrasca i indeksa          | Obično GIN indeks nad `tsvector` izrazom      |

`ILIKE '%copper%'` može pronaći tekstualni podniz bez obzira na velika i mala slova; za trenutno Brightwater ime proizvoda vraća tri reda. Full-text search obrađuje reči i može da pronađe leksičke oblike koji se svedu na istu leksemu. Izaberi alat prema ponašanju koje korisnik očekuje, a ne samo prema tome koji upit ima kraću sintaksu.

## 8. Kako se PostgreSQL model razlikuje od FTS5

SQLite FTS5 je modul koji obezbeđuje virtualnu tabelu sa svojim indeksom, `MATCH` sintaksom, `rank`, `highlight()` i `snippet()`. External-content FTS5 može da indeksira tekst iz obične tabele, ali indeks mora da se popuni pomoću `rebuild` i održava triggerima ili drugim pažljivo sinhronizovanim postupkom.

PostgreSQL full-text search je ugrađen u tipove `tsvector` i `tsquery`, funkcije i operator `@@`; ne zahteva FTS5-modul niti posebnu FTS virtualnu tabelu. Jednostavan upit može da izračuna `to_tsvector()` pri čitanju, kao što rade vežbe ove lekcije. Za veće skupove podataka PostgreSQL tipično koristi GIN indeks nad istim `to_tsvector()` izrazom ili nad sačuvanom `tsvector` vrednošću. PostgreSQL sam održava običan indeks kroz transakcije; ne dodaješ FTS5 sync trigere uz izrazni GIN indeks.

Ako aplikacija čuva `tsvector` u posebnoj koloni, ta vrednost mora da prati izvorni tekst; u zavisnosti od dizajna, to može da reši generisana kolona ili trigger. Ove opcije i odgovarajući indeksni planovi pripadaju planiranoj lekciji 05 oblasti 11. Ne kreiraj indeks niti menjaj Brightwater šemu u ovoj vežbi.

## 9. Vežbe i samoprovjera

SQL skripta prikazuje jezičku obradu, AND/OR upite, rangiranje, frazu, prefiks, stemming, obradu stop-reči i poređenje sa `ILIKE`. Pokreni je nad `brightwater_postgresql_practice` na portu `5433`; svi blokovi su read-only.

Odgovori bez gledanja rešenja:

1. Koja je razlika između `tsvector` i `tsquery`?
2. Kako `english` konfiguracija utiče na `lamps`, `running` i stop-reči?
3. Kada biraš `plainto_tsquery()`, a kada `websearch_to_tsquery()`?
4. Šta proverava operator `@@`?
5. Zašto se `ts_rank()` po pravilu sortira sa `DESC`, i da li je njegov skor procenat?
6. Kako se `phraseto_tsquery()` razlikuje od običnog `plainto_tsquery()` upita?
7. Kako PostgreSQL prefiks `copp:*` razlikuješ od FTS5 zapisa `copp*`?
8. Zašto PostgreSQL izrazni GIN indeks ne zahteva iste FTS5 rebuild trigere?
9. Zašto je rezultat `ts_headline()` potrebno pažljivo prikazati u browseru?
10. Kada je `ILIKE` prikladniji od full-text search-a?

## 10. SQLAlchemy 2.0

U postojećem ORM modelu `Product.product_name` je obična `Text` kolona; nije potrebna posebna ORM klasa za `tsvector` da bi se napravila read-only pretraga. SQLAlchemy Core može da pozove PostgreSQL funkcije preko `func`, a `bool_op("@@")` izražava operator poklapanja kao boolean uslov.

```python
search_text = "copper OR teak"
document = func.to_tsvector("english", Product.product_name)
query = func.websearch_to_tsquery("english", search_text)
score = func.ts_rank(document, query).label("score")

statement = (
    select(Product.product_name, score)
    .where(document.bool_op("@@")(query))
    .order_by(score.desc(), Product.product_name)
)
```

Python vrednost `search_text` prolazi kroz SQLAlchemy kao bind parametar; ne sastavljaj SQL f-stringom od korisničkog unosa. Ako želiš frazu, zameni konstruktor upita sa `func.phraseto_tsquery("english", phrase)`. Za prikaz pogotka možeš dodati `func.ts_headline(...)` u listu kolona, kao u izvršivom primeru.

Pokreni [04_full_text_search.py](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/04_full_text_search.py) iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
    .venv/bin/python \
    fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/04_full_text_search.py
```

Sesija koristi postojeći read-only engine i izvršava samo `SELECT`; ne poziva `create_all()`, `commit()` ni DDL/DML. Sledeća lekcija oblasti 11 bavi se indeksima i planovima izvršavanja.
