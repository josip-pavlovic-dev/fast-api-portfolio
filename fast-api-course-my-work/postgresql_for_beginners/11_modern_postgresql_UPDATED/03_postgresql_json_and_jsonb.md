# 03 — JSON i JSONB u PostgreSQL-u

## Cilj lekcije

Brightwater proizvodi nemaju svi iste tehničke osobine: jedan proizvod može imati materijal i dimenziju, drugi boju, a treći broj komada. JSON objekat može da sačuva takve promenljive atribute u jednoj koloni, ali sama činjenica da su podaci zapisani kao JSON ne govori kako ih PostgreSQL skladišti, koji tip vraća operator niti kako se vrednost može efikasno pretraživati.

U ovoj lekciji razlikujemo PostgreSQL tipove `json` i `jsonb`, čitamo vrednosti operatorima `->`, `->>`, `#>` i `#>>`, proveravamo JSON tip pomoću `jsonb_typeof()`, razdvajamo SQL `NULL` od JSON vrednosti `null`, filtriramo podatke operatorima `?` i `@>`, i pretvaramo JSON objekte u redove pomoću `jsonb_each()` i `jsonb_each_text()`.

Lekcija je PostgreSQL par [SQLite lekcije 03](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md). Svi primeri koriste postojeći Brightwater model i bazu `brightwater_postgresql_practice` na portu `5433`; ne menjaju šemu, indekse ni podatke.

## Bezbedna priprema

Poveži se sa PostgreSQL 19 klasterom eksplicitnim portom i bazom:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

SQL skripta je [03_json_jsonb.sql](../sql/11_modern_postgresql_UPDATED/03_json_jsonb.sql), a SQLAlchemy 2.0 primer je [03_json_jsonb.py](../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/03_json_jsonb.py). SQL skripta sadrži samo `SELECT` upite i može se pokretati blok po blok sa **Run Selected Query**. Ne postoji posebna `.txt` CLI vežba jer se u ovoj lekciji ne obrađuju `psql` meta-komande.

## 1. JSON je format, a `json` i `jsonb` su PostgreSQL tipovi

**JSON** (_JavaScript Object Notation_) je tekstualni format za objekte, nizove i jednostavne vrednosti. JSON objekat sastoji se od parova ključ–vrednost, pri čemu su ključevi tekst, a vrednosti mogu biti tekst, broj, logička vrednost, `null`, objekat ili niz.

```json
{
  "material": "copper",
  "size_in": 11,
  "available": true,
  "labels": ["kitchen", "cookware"]
}
```

U SQL šemi PostgreSQL nudi dva JSON tipa. `json` proverava da li je ulaz validan JSON i čuva njegov tekstualni zapis; `jsonb` takođe proverava validnost, ali dokument parsira i čuva u dekomponovanoj binarnoj reprezentaciji koja je pogodnija za ponovljeno pretraživanje i indeksiranje.

| Osobina                                        | `json`                            | `jsonb`                                             |
| ---------------------------------------------- | --------------------------------- | --------------------------------------------------- |
| Provera JSON sintakse pri upisu                | Da                                | Da                                                  |
| Oblik čuvanja                                  | Tekstualni zapis dokumenta        | Parsirana, dekomponovana reprezentacija             |
| Razmaci i redosled ključeva                    | Čuvaju se iz ulaznog teksta       | Ne čuvaju se kao tekstualni format                  |
| Duplirani ključevi objekta                     | Ulazni zapis ih zadržava          | Zadržava se poslednja vrednost za ključ             |
| JSONB operatori za sadržaj i postojanje ključa | Nisu dostupni kao JSONB operatori | Dostupni su                                         |
| GIN indeksiranje JSON sadržaja                 | Nije isto kao za `jsonb`          | Podržano za odgovarajuće operatore i operator klase |

`json` ima smisla kada je važno sačuvati tekstualni zapis koji je poslat, na primer zbog tačnog prikaza izvornog ulaza. `jsonb` je obično praktičniji za aplikacione podatke koji se često čitaju, filtriraju ili pretražuju. JSONB nije arhiva originalnih bajtova: ne treba se oslanjati na njega za očuvanje razmaka ili redosleda ključeva, niti pretpostavljati da je njegov ispis isti kao ulazni tekst.

Ovaj read-only upit pokazuje razliku bez kreiranja tabele:

```sql
SELECT
    '{ "b": 1, "a": 2 }'::json AS json_text,
    '{ "b": 1, "a": 2 }'::jsonb AS jsonb_value,
    '{"material":"steel","material":"copper"}'::jsonb ->> 'material'
        AS retained_duplicate_key;
```

Na proverenoj verziji PostgreSQL 19 `json` prikazuje ulazni razmak i redosled, `jsonb` prikazuje normalizovan objekat bez tog formatiranja, a izraz za duplirani ključ vraća `copper`, poslednju vrednost. JSONB ne garantuje redosled ključeva u objektu; redosled elemenata niza je, nasuprot tome, značajan.

SQLite lekcija koristi JSON tekst u `TEXT` koloni, pa proverava dokument pomoću `json_valid()`. PostgreSQL kolona tipa `json` ili `jsonb` ne može da primi nevažeći JSON; server ga odbija pri konverziji. Ako aplikacija čuva sirov ulaz kao običan `text`, to nije automatski validiran JSON dokument.

## 2. Brightwater atributi i oblik podataka

U PostgreSQL Brightwater ORM modelu `Product.attributes` je mapiran kao nullable `JSONB` polje. U trenutno proverenoj bazi postoji 60 proizvoda; nijedan nema SQL `NULL` u `attributes`, a svi sačuvani atributi su JSON objekti. Ipak, model dozvoljava `None`, pa primeri ne smeju da pretpostave da svaka druga baza ili budući red sadrži objekat.

```json
{"size_in": 10, "material": "cast iron"}
{"material": "steel", "capacity_qt": 2}
{"color": "red", "material": "enamel", "capacity_qt": 6}
```

Dokumenti dele neke ključeve, ali ne moraju svi da imaju iste. U proverenoj Brightwater kopiji 27 proizvoda sadrži ključ `material`, dok 25 sadrži `color`. Ovi brojevi opisuju trenutne nastavne podatke, a ne pravilo PostgreSQL-a; upiti su izvor istine ako se podaci kasnije promene.

```mermaid
flowchart LR
    A["products.attributes: JSONB objekat"] --> B["-> / #>: JSONB vrednost"]
    A --> C["->> / #>>: SQL tekst"]
    A --> D["?: postoji ključ"]
    A --> E["@>: sadrži JSON strukturu"]
    A --> F["jsonb_each: redovi key/value"]
```

JSON je koristan kada su atributi prirodno promenljivi ili kada aplikacija razmenjuje dokumente sa spoljnim servisom. Nije zamena za relacione kolone u svim situacijama: vrednosti koje su važne za ključeve, veze, obaveznu validaciju ili često filtriranje mogu biti jasnije kao tipizirane kolone. JSON ne treba koristiti samo da bi se izbeglo promišljanje šeme.

## 3. Čitanje JSON vrednosti operatorima

PostgreSQL JSON operatori prihvataju ime ključa kao tekst. Za razliku od SQLite izraza `attributes ->> '$.material'`, PostgreSQL koristi `attributes ->> 'material'`; znak `$` i JSON path izraz nisu potrebni za direktan pristup ključu objekta.

| Operator | Vraćeni tip za `jsonb` | Primer                                | Namena                              |
| -------- | ---------------------- | ------------------------------------- | ----------------------------------- |
| `->`     | `jsonb`                | `attributes -> 'material'`            | Zadrži JSON oblik vrednosti         |
| `->>`    | `text`                 | `attributes ->> 'material'`           | Prikaži ili uporedi SQL tekst       |
| `#>`     | `jsonb`                | `attributes #> '{dimensions,width}'`  | Pristupi ugnježdenoj putanji        |
| `#>>`    | `text`                 | `attributes #>> '{dimensions,width}'` | Ugnježdenu vrednost vrati kao tekst |

Upit ispod prikazuje isti ključ kao JSON vrednost i kao SQL tekst. Kod JSON stringa operator `->` zadržava JSON navodnike, dok `->>` vraća plain tekst bez njih.

```sql
SELECT
    product_id,
    product_name,
    attributes -> 'material' AS material_json,
    attributes ->> 'material' AS material_text,
    attributes -> 'size_in' AS size_in_json,
    jsonb_typeof(attributes -> 'size_in') AS size_in_json_type
FROM products
WHERE attributes ? 'material'
ORDER BY product_id
LIMIT 10;
```

Za filter po tekstualnoj vrednosti koristi `->>`:

```sql
SELECT product_name
FROM products
WHERE attributes ->> 'material' = 'copper'
ORDER BY product_name;
```

Proverena baza vraća tri proizvoda: `Bird Feeder Copper`, `Copper Frying Pan 11in` i `Copper Saucepan Set`. `->>` je ovde prikladan jer poredi SQL tekst sa tekstom `'copper'`. Kada bi se koristio `->`, rezultat bi bio JSON string, na primer `"copper"`, a ne plain tekst `copper`.

### 3.1 Ugnježdene vrednosti i nizovi

`#>` i `#>>` primaju putanju kao PostgreSQL `text[]`, često zapisanu kao literal `'{ključ1,ključ2}'`. Lančano korišćenje `->` i `->>` takođe je čitljivo kada se putanja kratko sastoji od objekata.

```sql
SELECT
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        -> 'dimensions' ->> 'width' AS chained_width,
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        #> '{dimensions,width}' AS width_json,
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        #>> '{dimensions,width}' AS width_text;
```

Za ključ koji sadrži razmak možeš ga direktno navesti kao tekst, na primer `attributes ->> 'size in'`; ne moraš da ga kodiraš u JSON path sintaksu. JSON nizovi koriste nulti početni indeks, pa izraz `document -> 'labels' ->> 0` čita prvi element niza. Za izdvajanje svih elemenata niza pogledaj funkciju `jsonb_array_elements()` ili njenu tekstualnu varijantu `jsonb_array_elements_text()`.

## 4. JSON tipovi i pretvaranje u SQL tip

`jsonb_typeof(jsonb_vrednost)` vraća tekstualni naziv JSON tipa: `object`, `array`, `string`, `number`, `boolean` ili `null`. Ako je argument SQL `NULL`, rezultat funkcije je SQL `NULL`, a ne tekst `'null'`.

```sql
SELECT
    jsonb_typeof('{"material":"copper","size_in":11,"available":true}'::jsonb
        -> 'material') AS material_type,
    jsonb_typeof('{"material":"copper","size_in":11,"available":true}'::jsonb
        -> 'size_in') AS size_type,
    jsonb_typeof('{"material":"copper","size_in":11,"available":true}'::jsonb
        -> 'available') AS available_type;
```

Vrednosti `material`, `size_in` i `available` vraćaju tipove `string`, `number` i `boolean`. Naziv tipa je koristan kada dokumenti imaju neujednačene vrednosti; samo postojanje ključa ne dokazuje da je njegova vrednost broj.

Operator `->>` uvek vraća `text`, čak i kada je JSON vrednost broj. Za aritmetiku ili numeričko poređenje tekst zato treba eksplicitno pretvoriti, a konverziju zaštititi ako dokument može sadržati različite JSON tipove:

```sql
SELECT
    product_name,
    CASE
        WHEN jsonb_typeof(attributes -> 'size_in') = 'number'
            THEN (attributes ->> 'size_in')::numeric
    END AS size_in_numeric
FROM products
WHERE attributes ? 'size_in'
ORDER BY product_id
LIMIT 10;
```

`CASE` vraća `NULL` za redove u kojima `size_in` nedostaje ili nije JSON broj, pa se tekst kao `"large"` ne pokušava nebezbedno pretvoriti u `numeric`. U jednostavnom ograničenom primeru u kome je tip već garantovan šemom ili validacijom, cast može biti kraći; kod promenljivih JSON dokumenata proveri tip pre konverzije.

## 5. SQL `NULL`, nedostajući ključ i JSON `null`

Tri slučaja naizgled mogu izgledati kao „nema vrednosti“, ali nisu isto:

1. SQL `NULL` znači da kolona nema SQL vrednost, odnosno nema JSON dokument koji bi se obradio.
2. Nedostajući ključ znači da JSON objekat postoji, ali u njemu nema traženog svojstva.
3. JSON `null` znači da objekat sadrži ključ čija je JSON vrednost eksplicitno `null`.

Ovaj upit pravi četiri privremene vrednosti samo u okviru `SELECT` izraza; ne kreira niti menja tabelu:

```sql
WITH samples(label, document) AS (
    VALUES
        ('SQL NULL'::text, NULL::jsonb),
        ('missing key', '{}'::jsonb),
        ('JSON null property', '{"material":null}'::jsonb),
        ('string property', '{"material":"copper"}'::jsonb)
)
SELECT
    label,
    document IS NULL AS document_is_sql_null,
    jsonb_typeof(document) AS document_type,
    document ? 'material' AS material_key_exists,
    jsonb_typeof(document -> 'material') AS material_json_type,
    document ->> 'material' AS material_text,
    (document ->> 'material') IS NULL AS material_text_is_sql_null
FROM samples
ORDER BY label;
```

Za `{"material":null}`, operator `?` vraća `true`, jer ključ postoji, a `jsonb_typeof(document -> 'material')` vraća tekst `'null'`. Za objekat `{}` operator `?` vraća `false`, a tip izdvojene nepostojeće vrednosti je SQL `NULL`. Ipak, `->>` vraća SQL `NULL` i za nedostajući ključ i za eksplicitni JSON `null`; zato se samo iz rezultata `->>` ne može saznati koji se od ta dva slučaja dogodio.

Proveri kolonu pomoću `IS NULL`, proveri postojanje ključa operatorom `?`, a JSON tip pomoću `jsonb_typeof()`. Nemoj pisati `= NULL`; za SQL `NULL` koristi `IS NULL` ili `IS NOT NULL`.

## 6. Filtriranje po postojanju i sadržaju

Operator `?` proverava da li na najvišem nivou JSON objekta postoji ključ zadat kao tekst. Kod JSON niza može proveriti i da li je tekst prisutan kao element niza; ne pretražuje rekurzivno sve ugnježdene nivoe. Za ugnježdeni objekat najpre izdvoji taj objekat, a zatim proveri njegov ključ.

```sql
SELECT product_name
FROM products
WHERE attributes ? 'color'
ORDER BY product_name;
```

Ovaj upit vraća proizvode koji imaju ključ `color`, bez obzira na konkretnu boju; u trenutno proverenoj Brightwater bazi to je 25 proizvoda. Ako je potrebno da vrednost bude tačno tekst `sand`, koristi `attributes ->> 'color' = 'sand'`; rezultat takvog upita su tri proizvoda.

Operator `@>` proverava **sadržavanje**: leva JSONB vrednost mora da sadrži strukturu navedenu desno. Vrednost desno najčešće zadaj kao JSONB literal:

```sql
SELECT product_name
FROM products
WHERE attributes @> '{"material":"copper"}'::jsonb
ORDER BY product_name;
```

Rezultat za proverenu kopiju su ista tri proizvoda sa materijalom `copper`. Sadržavanje je strukturno, a ne pretraga podstringa: JSON broj `11` i JSON tekst `"11"` nisu ista JSON vrednost, a ključ na pogrešnom nivou ne zadovoljava izraz za drugi nivo. Operator `@>` i operator `?` su korisni PostgreSQL JSONB operatori; nisu zamena za običan tekstualni `LIKE`.

PostgreSQL može da koristi odgovarajući GIN indeks za neke JSONB provere, ali indeks mora da odgovara operatoru, operator klasi i obliku upita. Ne zaključuj da će bilo koji indeks ubrzati svaki izraz sa `->>`; indeksiranje izraza i planovi upita obrađuju se u planiranoj lekciji 05 oblasti 11, pa se ovde ne kreiraju indeksi.

## 7. Pretvaranje JSON objekta u redove

`jsonb_each()` prima JSONB objekat i vraća po jedan red za svaki par: kolonu `key` tipa `text` i kolonu `value` tipa `jsonb`. `jsonb_each_text()` ima istu ideju, ali vraća vrednost kao `text`; time je lakše grupisati tekstualne vrednosti, ali se gubi razlika između originalnih JSON tipova.

Funkcija ispod je u `FROM` delu upita i obrađuje JSON za svaki proizvod. `LATERAL` jasno pokazuje da izraz može da koristi `p.attributes` iz reda sa leve strane:

```sql
SELECT
    p.product_name,
    j.key,
    j.value,
    jsonb_typeof(j.value) AS value_type
FROM products AS p
CROSS JOIN LATERAL jsonb_each(p.attributes) AS j(key, value)
WHERE p.product_id <= 4
ORDER BY p.product_id, j.key;
```

Za prva četiri proizvoda rezultat prikazuje parove kao što su `material | "cast iron" | string`, `size_in | 10 | number` i `capacity_qt | 2 | number`. `j.value` je JSONB, pa tekstualna vrednost u izlazu zadržava JSON navodnike; `jsonb_each_text()` bi tu vrednost prikazao kao plain tekst.

`jsonb_each()` zahteva objekat; nad JSON nizom ili skalarnom vrednošću prijavljuje grešku. Ako kolona može sadržati različite korenske JSON tipove, zaštiti argument pre poziva funkcije. U izrazu ispod se za vrednost koja nije objekat prosleđuje prazan objekat, koji ne proizvodi nijedan red:

```sql
CROSS JOIN LATERAL jsonb_each(
    CASE
        WHEN jsonb_typeof(p.attributes) = 'object' THEN p.attributes
        ELSE '{}'::jsonb
    END
) AS j(key, value)
```

Za brojanje proizvoda po materijalu koristi `jsonb_each_text()` i zadrži samo par čiji je ključ `material`:

```sql
SELECT
    j.value AS material,
    COUNT(*) AS products
FROM products AS p
CROSS JOIN LATERAL jsonb_each_text(
    CASE
        WHEN jsonb_typeof(p.attributes) = 'object' THEN p.attributes
        ELSE '{}'::jsonb
    END
) AS j(key, value)
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC, material;
```

Provereni podaci počinju sa `steel: 5`, `teak: 4`, `copper: 3`, a zatim `seagrass: 2` i `walnut: 2`. `COUNT(*)` broji redove koje je proizveo `jsonb_each_text()`, a ne JSON ključeve u apstraktnom smislu.

Za JSON niz PostgreSQL nudi druge funkcije, na primer `jsonb_array_elements()` za JSONB vrednosti i `jsonb_array_elements_text()` kada želiš tekst. Izbor funkcije zavisi od toga da li je dokument objekat ili niz; `jsonb_each()` nije univerzalni iterator za sve JSON strukture.

## 8. PostgreSQL i SQLite: šta se prenosi, a šta se menja

Opšta ideja — dokument ima ključeve i vrednosti, a upit izdvaja ili filtrira svojstvo — može se preneti. Konkretna putanja, tip rezultata i dostupne funkcije zavise od sistema.

| Tema                          | SQLite JSON funkcije                     | PostgreSQL                                                               |
| ----------------------------- | ---------------------------------------- | ------------------------------------------------------------------------ |
| Čuvanje u Brightwater primeru | JSON tekst u `TEXT` koloni               | Tip kolone `json` ili `jsonb`; Brightwater koristi `jsonb`               |
| Validnost                     | `json_valid()` proverava JSON tekst      | Tip `json`/`jsonb` odbija nevažeći JSON pri upisu                        |
| Direktno izdvajanje           | `json_extract(attributes, '$.material')` | `attributes ->> 'material'`                                              |
| Putanja                       | JSON path kao `$.dimensions.width`       | Ključevi sa `->`; niz ključeva sa `#>` ili `#>>`                         |
| JSON tip                      | `json_type()`                            | `json_typeof()` ili `jsonb_typeof()`                                     |
| Iteracija po objektu          | `json_each()`                            | `json_each()` za `json`; `jsonb_each()` i `jsonb_each_text()` za `jsonb` |
| JSONB postojanje/sadržavanje  | Nema isti PostgreSQL tip/operator        | `?` za postojanje, `@>` za sadržavanje na `jsonb`                        |
| Indeksiranje                  | Zavisno od JSON izraza i SQLite indeksa  | GIN može podržati odabrane JSONB upite                                   |

SQLite i PostgreSQL oba imaju operatore `->` i `->>`, ali sintaksa argumenta putanje se razlikuje: SQLite obično dobija `$` JSON path, a PostgreSQL direktno ime ključa ili niz ključeva. Takođe, PostgreSQL `->>` uvek proizvodi tekst, pa se za numeričko računanje eksplicitno koristi cast. Nemoj prenositi upit samo promenom imena funkcije; proveri tip kolone i tip svakog međurezultata.

## 9. Šta treba savladati

Temeljno savladaj čitanje jednostavnog i ugnježdenog ključa, razliku `->`/`->>`, razliku `jsonb` od tekstualnog SQLite JSON-a, eksplicitnu konverziju teksta u broj, i razliku SQL `NULL`/nedostajućeg ključa/JSON `null`. Praktično umeće treba da obuhvati filtriranje pomoću `?` i `@>`, kao i grupisanje rezultata iz `jsonb_each_text()`.

Za ovu lekciju nije potrebno učiti unutrašnji format JSONB-a, implementacione detalje parsera, sve JSONPath mogućnosti niti planiranje GIN indeksa. Dovoljno je razumeti posledicu normalizovanog skladištenja, znati da tipizirane JSONB vrednosti nisu izvorni tekst i prepoznati kada upit traži namensku indeksnu temu iz naredne lekcije.

## 10. SQLAlchemy 2.0

PostgreSQL model `Product.attributes` je mapiran kao `JSONB` i anotiran kao `Mapped[Any | None]`. Psycopg i SQLAlchemy uobičajeno pretvaraju JSONB objekat u Python `dict` kada se red pročita; vrednost zato nije nužno JSON string. U trenutno proverenoj bazi atributi proizvoda vraćaju Python rečnik, na primer `{"size_in": 10, "material": "cast iron"}`.

SQLAlchemy JSONB comparator omogućava izražavanje PostgreSQL operatora direktno u `select()` upitu:

```python
material_text = Product.attributes["material"].as_string()

copper_products = (
    select(Product.product_name, material_text.label("material"))
    .where(material_text == "copper")
    .order_by(Product.product_name)
)
```

`as_string()` traži tekstualno izdvajanje i odgovara nameni operatora `->>`. JSONB poređenje sadržaja i postojanje ključa mogu se izraziti metodama `contains()` i `has_key()`:

```python
contains_copper = select(Product.product_name).where(
    Product.attributes.contains({"material": "copper"})
)

has_color = select(Product.product_name).where(
    Product.attributes.has_key("color")
)
```

U PostgreSQL JSONB komparatoru `contains()` izražava `@>`, a `has_key()` operator `?`; to su SQLAlchemy metodi, ne Python provera da li je ključ u rečniku koji je već učitan u memoriju. `func.jsonb_typeof(...)` može pozvati PostgreSQL funkciju, dok `func.jsonb_each_text(...).table_valued(...).lateral()` modeluje tabelsku funkciju u `FROM` delu. Izvršivi primer pokazuje i `CROSS JOIN LATERAL` oblik i vrednost koja se vraća u Python-u.

Pokreni SQLAlchemy primer iz korena repozitorijuma uz kursni `PYTHONPATH`:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
    .venv/bin/python \
    fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/03_json_jsonb.py
```

Primer koristi postojeću read-only sesiju; ne poziva `create_all()`, `commit()` ni DML naredbe. Sledeća lekcija oblasti 11 obrađuje PostgreSQL full-text search.

## Samoprovjera

1. Koja je praktična razlika između PostgreSQL tipova `json` i `jsonb`?
2. Zašto `->>` vraća `text`, čak i kada JSON vrednost izgleda kao broj?
3. Kako se razlikuju `->` i `->>` od `#>` i `#>>`?
4. Kako razlikuješ SQL `NULL`, nepostojeći ključ i ključ sa JSON vrednošću `null`?
5. Šta proveravaju operatori `?` i `@>` i da li pretražuju isti tip stvari?
6. Koju razliku imaju `jsonb_each()` i `jsonb_each_text()`?
7. Zašto `jsonb_each()` mora da dobije objekat, a ne niz?
8. Kako SQLAlchemy 2.0 JSONB komparatori izražavaju `->>`, `@>` i `?`?
