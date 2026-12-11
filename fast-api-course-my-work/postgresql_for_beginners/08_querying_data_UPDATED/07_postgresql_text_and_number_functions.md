# 07 — Tekstualne i numeričke funkcije u PostgreSQL-u

## Cilj lekcije

Marketing želi puna imena kupaca i domene email adresa, dok prodajni tim želi da ukloni prikazne znakove iz telefonskih brojeva i uporedi trošak proizvoda sa njegovom prodajnom cenom. Ova lekcija pokazuje kako PostgreSQL izrazi obrađuju tekst i brojeve, kako se rezultati razlikuju od SQLite-a i zašto tip podatka, `NULL` i pravilo zaokruživanja menjaju odgovor.

Lekcija je PostgreSQL par SQLite [lekcije 07](../../sqlite_for_beginners/08_querying_data_UPDATED/07_text_and_number_functions.md). SQL primeri rade nad Brightwater PostgreSQL bazom, gde su email i telefon tekst, a `unit_cost` i `unit_price` tipa `numeric(10,2)`. Zato je važno da ne preneseš SQLite primer koji koristi `REAL` i `CAST(... AS INTEGER)` kao da će imati isto značenje u PostgreSQL-u.

Prethodna lekcija: [`CASE` — uslovna logika](./06_postgresql_case_if_then_logic_in_a_query.md). Sledeća tema u SQLite planu: [Datumi i vreme u SQLite-u](../../sqlite_for_beginners/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md); PostgreSQL par obrađivaće se zasebno.

## 1. Bezbedno povezivanje

Primeri su samo za čitanje i ciljaju bazu `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. Iz korena repozitorijuma poveži se ovako:

```bash
psql -X -h /var/run/postgresql -p 5433 -d brightwater_postgresql_practice
```

Pre izvršavanja potvrdi odredište:

```sql
SELECT current_database() AS database, current_setting('port') AS port;
```

SQL skripta je podeljena komentarima `-- @block`; u SQLTools-u koristi **Run Selected Query**, a iz `psql`-a možeš učitati datoteku pomoću `\i`. Poseban CLI fajl nije potreban jer lekcija ne uvodi nove `psql` meta-komande ni administrativne programe. Postavka read-only važi za SQLAlchemy `SessionLocal`, dok je SQL skripta sastavljena samo od `SELECT` upita.

## 2. Funkcije vraćaju vrednost za svaki red

**Skalarna funkcija** je SQL funkcija koja za svoje argumente vraća jednu vrednost; kada se pozove nad kolonom u `SELECT` upitu, izračunava se zaseban rezultat za svaki red. `UPPER(first_name)`, `LENGTH(first_name)` i `ROUND(unit_price)` primeri su takvih izraza. Oni menjaju samo vrednost prikazanu u rezultatu upita, ne vrednost sačuvanu u tabeli.

Tekstualne funkcije mogu da spoje, pretraže, izdvoje, zamene ili preoblikuju tekst. Numeričke funkcije mogu da izračunaju apsolutnu vrednost ili zaokruže broj. U oba slučaja ulazni tip određuje koje se pravilo primenjuje; izraz koji izgleda slično u SQLite-u i PostgreSQL-u zato ne mora dati isti rezultat.

## 3. Spajanje teksta pomoću `||`

Operator `||` nad tekstualnim vrednostima spaja ih redom. U sledećem upitu razmak je zasebna tekstualna vrednost, a `AS full_name` daje ime izračunatoj koloni rezultata:

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name AS full_name
FROM public.customers
ORDER BY customer_id
LIMIT 10;
```

Operator ne upisuje puno ime nazad u tabelu. `first_name` i `last_name` su u Brightwater šemi obavezni tekst, ali ako bi bilo koji operand bio `NULL`, PostgreSQL izraz `||` vratio bi `NULL` za ceo spojeni rezultat:

```sql
SELECT
    'Ana'::text || ' ' || NULL::text AS operator_result,
    concat('Ana', NULL::text) AS concat_result,
    concat_ws(' ', 'Ana', NULL::text) AS concat_ws_result;
```

Prvi izraz je `NULL`. PostgreSQL `concat()` zanemaruje `NULL` argumente, a `concat_ws(separator, ...)` spaja nenull argumente koristeći zadati separator, pa druga i treća kolona ovde daju `Ana`. `concat_ws` može biti praktičan za prikaz imena sa opcionim delovima, ali odluka da li nedostajuće prezime treba potpuno preskočiti ili prikazati kao oznaku zavisi od poslovnog pravila; funkcija ne utvrđuje šta nedostajuća vrednost znači.

## 4. Velika i mala slova

`UPPER(tekst)` vraća tekst sa velikim slovima, a `LOWER(tekst)` sa malim slovima. U PostgreSQL-u se preslikavanje slova oslanja na lokalna pravila, naročito `LC_CTYPE`, kategoriju locale podešavanja za klasifikaciju i konverziju slova. **Kolacija** je srodno, ali zasebno pravilo koje utiče na poređenje i sortiranje teksta. U proveravanoj bazi lokalna podešavanja su `en_US.UTF-8`, pa ovaj upit daje `ČAJ` i `čaj`:

```sql
SELECT
    upper('čaj') AS uppercase_text,
    lower('ČAJ') AS lowercase_text;
```

To se razlikuje od podrazumevanih ugrađenih SQLite funkcija: u proveravanom SQLite okruženju `UPPER('čaj')` daje `čAJ`, a `LOWER('ČAJ')` daje `Čaj`, jer te funkcije bez dodatnog proširenja obrađuju ASCII slova, ali ne vrše potpunu Unicode konverziju. ASCII je osnovni skup engleskih latiničnih slova, cifara i kontrolnih znakova; srpska slova `č`, `ć`, `š`, `ž` i `đ` nisu ASCII.

Konverzija velikih i malih slova nije isto što i uklanjanje dijakritika, **Unicode normalizacija** ili validacija imena. Normalizacija preoblikuje tekstualne zapise koji predstavljaju isti tekst u dogovoreni Unicode oblik; `UPPER` samo menja veličinu slova i ne garantuje takvu normalizaciju. Rezultat može zavisiti od konfiguracije servera, pa proveri ponašanje u ciljnom okruženju ako su internacionalna imena bitna. Nemoj zaključiti da funkcija `UPPER` sama rešava pretragu koja ignoriše akcente ili različite Unicode zapise istog vizuelnog znaka.

## 5. Dužina teksta: znakovi nisu bajtovi

`LENGTH(tekst)` i `CHAR_LENGTH(tekst)` vraćaju broj tekstualnih znakova, dok `OCTET_LENGTH(tekst)` vraća broj bajtova u njegovom kodiranju. UTF-8 je promenljivo dužinsko kodiranje Unicode teksta: jedan znak može zauzeti jedan ili više bajtova. Unicode kodna tačka je numerička vrednost koja identifikuje element u Unicode skupu; tekst `čaj` ovde sadrži tri kodne tačke, ali četiri UTF-8 bajta jer `č` zauzima dva bajta:

```sql
SELECT
    length('čaj') AS characters,
    char_length('čaj') AS char_length_result,
    octet_length('čaj') AS utf8_bytes;
```

`CHAR_LENGTH` je opisniji sinonim za `LENGTH` kada želiš naglasiti da meriš tekstualne znakove. Ako proveravaš veličinu prenetog teksta ili bajtova u UTF-8, koristi `OCTET_LENGTH`; nemoj koristiti `LENGTH` kao procenu veličine u bajtovima.

Ni broj kodnih tačaka nije uvek broj znakova koje čovek doživljava vizuelno. Jedno slovo može biti predstavljeno kao jedna unapred sastavljena kodna tačka ili kao osnovno slovo plus kombinovani akcenat. Prefiks SQL stringa `U&` uvodi Unicode escape zapis; `\0301` označava kombinovani akutni akcenat. Zato `U&'e\0301'` sadrži `e` i akcenat kao dve kodne tačke i tri UTF-8 bajta, iako se prikazuje kao jedan naglašeni grafički znak:

```sql
SELECT
    char_length(U&'e\0301') AS code_points,
    octet_length(U&'e\0301') AS utf8_bytes;
```

`LENGTH(NULL::text)`, `UPPER(NULL::text)` i slične tekstualne funkcije vraćaju `NULL`, a ne nulu ili praznu vrednost. Za tekstualne kolone u ovoj lekciji koristi se `LENGTH`; za binarne podatke tipa `bytea` PostgreSQL `LENGTH` meri broj bajtova, što je drugačiji tip ulaza.

## 6. Pronalaženje i izdvajanje dela teksta

SQLite `INSTR(tekst, traženo)` u PostgreSQL-u nema isto ime. PostgreSQL funkcija `STRPOS(tekst, traženo)` vraća poziciju prvog pojavljivanja traženog teksta; SQL-standardni oblik `POSITION(traženo IN tekst)` daje isti tip rezultata. Pozicija počinje od **1**, a rezultat `0` znači da traženi tekst nije pronađen; ako je neki argument `NULL`, rezultat je `NULL`.

```sql
SELECT
    strpos('ana@example.test', '@') AS strpos_at,
    position('@' IN 'ana@example.test') AS position_at,
    strpos('nema-at', '@') AS missing_position;
```

Rezultati su `4`, `4` i `0`. Pozicije u ovim funkcijama nisu Python indeksi: u Python-u prvi znak stringa ima indeks `0`, dok PostgreSQL funkcije za tekst koriste pozicije koje počinju od `1`.

`SUBSTRING(tekst FROM početak [FOR broj_znakova])` izdvaja deo teksta, a PostgreSQL podržava i funkcionalni oblik `SUBSTR(tekst, početak [, broj_znakova])`. Ako se dužina izostavi, rezultat ide od početne pozicije do kraja teksta:

```sql
SELECT
    substring('Brightwater' FROM 1 FOR 6) AS first_six,
    substr('Brightwater', 7) AS rest;
```

Rezultat je `Bright` i `water`. Ovo su direktne PostgreSQL zamene za osnovne SQLite primere sa `SUBSTR`, ali pravila za početne pozicije nisu svuda ista. Na primer, `substr('Brightwater', -2, 4)` u proveravanom SQLite-u vraća `er`, dok `substring('Brightwater' FROM -2 FOR 4)` u PostgreSQL-u vraća `B`. Koristi pozitivne pozicije ako želiš čitljiv i prenosiv upit; ne prenosi negativni početak bez provere semantike ciljnog sistema.

### Izdvajanje domena email adrese

Za email adresu `ana@example.test`, prvo se nalazi `@`, zatim se početak pomeri za jedan znak i izdvaja se ostatak:

```sql
SELECT
    customer_id,
    email,
    strpos(email, '@') AS at_position,
    CASE
        WHEN strpos(email, '@') > 0
        THEN substring(email FROM strpos(email, '@') + 1)
        ELSE NULL
    END AS email_domain
FROM public.customers
ORDER BY customer_id
LIMIT 10;
```

U proveravanoj kopiji 473 kupca imaju nenull email, svih 473 sadrže znak `@`, a 27 email vrednosti su `NULL`. To opisuje konkretan skup podataka, ne pravilo validnosti email adresa. Samo nalaženje `@` ne dokazuje da je adresa ispravna, da domen postoji ili da adresa može primati poštu.

Provera `CASE` je važna zato što `STRPOS('nema-at', '@')` vraća `0`; kada bi se bez uslova računalo `SUBSTRING(... FROM 0 + 1)`, rezultat bi bio ceo tekst `nema-at`, a ne oznaka „nema domena“. Sledeći mali skup pokazuje i ostale ulaze:

```mermaid
flowchart TD
    Email["Email tekst"] --> Position["STRPOS(email, '@')"]
    Position --> Found{"Pozicija je veća od 0?"}
    Found -->|Da| Domain["SUBSTRING od pozicije + 1"]
    Found -->|Ne| NoDomain["Vrati NULL"]
    Position -->|Email je NULL: pozicija je NULL| Unknown["WHEN nije TRUE"]
    Unknown --> NoDomain
```

```sql
WITH email_examples(email) AS (
    VALUES ('ana@example.test'), ('nema-at'), ('ime@'), (NULL::text)
)
SELECT
    email,
    CASE
        WHEN strpos(email, '@') > 0
        THEN substring(email FROM strpos(email, '@') + 1)
        ELSE NULL
    END AS email_domain
FROM email_examples;
```

Rezultati domena su `example.test`, `NULL`, prazan tekst i `NULL`. Vrednost `ime@` ima znak `@`, ali nema ništa iza njega; više znakova `@` takođe zahteva dodatno pravilo ako želiš da ih odbiješ. `CASE` ovde obrađuje samo odsustvo separatora, ne vrši potpunu validaciju.

## 7. Zamena i uklanjanje znakova

`REPLACE(tekst, traženi_deo, zamena)` zamenjuje sva pojavljivanja navedenog teksta u rezultatu izraza. Zamena praznim tekstom `''` uklanja pronađeni deo, ali ne menja originalnu kolonu i nije regularni izraz:

```sql
SELECT
    replace('a-b-a', '-', '') AS without_hyphens,
    replace('Brightwater', 'water', 'Home') AS replaced_word;
```

Za prikaz telefona bez očekivanih znakova možeš ulančati nekoliko poziva `REPLACE`:

```sql
SELECT
    customer_id,
    phone,
    replace(
        replace(
            replace(
                replace(phone, '(', ''),
                ')', ''
            ),
            ' ', ''
        ),
        '-', ''
    ) AS digits
FROM public.customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;
```

Svaki unutrašnji poziv uklanja jedan znak i predaje svoj rezultat sledećem pozivu. U proveravanoj Brightwater kopiji 401 telefon nije `NULL`, a svih 401 vrednosti nakon ovih zamena sadrži deset cifara. To nije garancija za druge baze, buduće podatke ili telefone sa `+`, tačkom, kosom crtom, slovima, lokalom ili pozivnim brojem. Telefon je identifikacioni tekst, ne količina za aritmetiku: čuvanje kao tekst važno je zbog `+`, razmaka i mogućih vodećih nula.

`TRIM` uklanja odabrane znakove sa početka, kraja ili obe strane teksta. Podrazumevano uklanja običan razmak sa oba kraja; unutrašnji razmaci ostaju. PostgreSQL oblik `TRIM(BOTH znakovi FROM tekst)` i funkcija `BTRIM(tekst [, skup_znakova])` daju kontrolu nad skupom znakova:

```sql
SELECT
    trim('  SQL  Lite  ') AS spaces_at_edges,
    btrim('xxBrightwaterxxx', 'x') AS trim_character_set,
    trim(BOTH '.' FROM '...report...') AS trim_periods;
```

Rezultati su `SQL  Lite`, `Brightwater` i `report`. Drugi argument `BTRIM` nije doslovna fraza koju treba ukloniti kao celinu; on je skup pojedinačnih znakova koji mogu biti uklonjeni sa oba kraja. Podrazumevani `TRIM` ne uklanja unutrašnje razmake, crtice, tabulatore i sve moguće Unicode razmake. Ako želiš da ukloniš neki znak, navedi ga; ako želiš da normalizuješ telefonski format, definiši podržane formate pre nego što izabereš zamene.

## 8. `NULL` i tekstualni izrazi

Većina tekstualnih funkcija vraća `NULL` ako je ulazni tekst `NULL`; to znači „nema izračunate vrednosti“, a ne prazan string. Kod operatora `||` dovoljan je jedan `NULL` operand da se rezultat spoja izgubi. `CONCAT` i `CONCAT_WS` imaju drugačije pravilo jer preskaču `NULL` argumente, pa njihov izbor utiče na to kako se nepotpuni podaci prikazuju.

Pre nego što zameniš `NULL`, odluči šta on znači u konkretnom prikazu. `COALESCE(last_name, '')` eksplicitno bira praznu zamenu, a `COALESCE(last_name, '(nepoznato)')` bira vidljivu oznaku. Ni `COALESCE` ni tekstualne funkcije ne ažuriraju originalnu kolonu; ako se izrazi koriste u `WHERE`, proveri i kako obrada utiče na poređenje i upotrebu indeksa.

## 9. PostgreSQL numerički tipovi su bitni

U PostgreSQL Brightwater šemi `unit_price` i `unit_cost` su `NUMERIC(10,2)`. `NUMERIC` čuva decimalnu vrednost tačno u okviru svoje deklarisane preciznosti; u `NUMERIC(10,2)` ukupna preciznost je deset cifara, od kojih su dve iza decimalne tačke. SQLite izvor za ovu oblast koristi `REAL`, binarni tip pokretnog zareza čija većina decimalnih razlomaka ne može biti predstavljena potpuno tačno u binarnom obliku.

Ta razlika je posebno važna za cenu i trošak. PostgreSQL izrazi nad kolonama `NUMERIC` ostaju decimalni izrazi; rezultat kao `0.422105...` može imati više decimala od sačuvanih ulaznih vrednosti. Ako iznos treba prikazati sa dve decimale, izračunaj odnos ili procenat prvo, pa rezultat zaokruži na kraju. Za Python konstante koje učestvuju u ovim izrazima SQLAlchemy primer koristi `Decimal`, ne `float`.

## 10. Celobrojno deljenje nije decimalno deljenje

U PostgreSQL-u operator `/` nad dva celobrojna operanda vraća celobrojni rezultat; decimalni deo se odbacuje prema nuli. Na primer, `16 / 39` je `0`, a `-7 / 2` je `-3`. Zapis `vrednost::tip` je PostgreSQL skraćenica za `CAST(vrednost AS tip)`. Za decimalnu računicu najmanje jedan operand mora biti decimalnog tipa, na primer `16::numeric / 39::numeric`:

```sql
SELECT
    16 / 39 AS integer_division,
    -7 / 2 AS negative_integer_division,
    16::numeric / 39::numeric AS decimal_division;
```

Nemoj mešati celobrojno deljenje sa pretvaranjem decimalne vrednosti u ceo broj. U SQLite-u `CAST(16.88 AS INTEGER)` daje `16` jer odbacuje decimalni deo. PostgreSQL cast `16.88::numeric::integer` daje `17` jer konverzija `NUMERIC` u `INTEGER` zaokružuje na najbliži ceo broj; polovine se zaokružuju od nule, pa se `2.5::numeric::integer` pretvara u `3`, a `(-2.5)::numeric::integer` u `-3`.

```sql
SELECT
    16.88::numeric::integer AS numeric_cast,
    trunc(16.88::numeric) AS numeric_truncation,
    (-7.9)::numeric::integer AS negative_numeric_cast,
    trunc((-7.9)::numeric) AS negative_truncation;
```

Rezultati su `17`, `16`, `-8` i `-7`. `TRUNC(NUMERIC)` odbacuje decimalni deo prema nuli; cast i `TRUNC` zato nisu zamenljivi. SQLite lekcija namerno prikazuje `CAST(unit_cost AS INTEGER) / CAST(unit_price AS INTEGER)` kao pogrešan pokušaj računanja odnosa. U PostgreSQL-u takvi castovi bi cenu `16.88` i `39.99` pretvorili u `17` i `40`, pa bi celobrojno deljenje opet dalo `0`, ali je put do rezultata drugačiji i oba sistema su izgubila decimalne informacije.

## 11. `ROUND`, `ABS` i odnos troška i cene

`ROUND(NUMERIC)` zaokružuje na ceo broj, a `ROUND(NUMERIC, skala)` zaokružuje na zadati broj decimalnih mesta. Za PostgreSQL `NUMERIC` polovine se zaokružuju dalje od nule: `2.5` postaje `3`, a `-2.5` postaje `-3`. PostgreSQL prihvata i negativnu skalu, na primer `ROUND(1234.5::numeric, -2)` daje `1200`, odnosno zaokružuje na stotine.

```sql
SELECT
    round(1.235::numeric, 2) AS positive_half,
    round((-1.235)::numeric, 2) AS negative_half,
    round(2.5::numeric) AS positive_integer_half,
    round((-2.5)::numeric) AS negative_integer_half,
    round(1234.5::numeric, -2) AS nearest_hundred,
    abs((-12.50)::numeric) AS absolute_value;
```

U PostgreSQL-u `ROUND(DOUBLE PRECISION)` ima jednoparametarski oblik i zaokružuje na ceo broj; dvoparametarski oblik koji prima broj decimalnih mesta postoji za `NUMERIC`, ne za `DOUBLE PRECISION`. **Overload** je varijanta funkcije koja koristi drugi potpis argumenata; ovde PostgreSQL bira raspoloživu varijantu `ROUND` prema tipu ulaza. Za precizno pravilo decimalnog zaokruživanja koristi `NUMERIC` od početka. Cast binarnog `REAL` ili `DOUBLE PRECISION` podatka u `NUMERIC` ne može vratiti decimalne informacije koje su već izgubljene pri prethodnom računanju.

Za bezbedan odnos troška i prodajne cene koristi decimalni izraz i, kada delilac može biti nula, `NULLIF`:

```mermaid
flowchart LR
    Cost["unit_cost: NUMERIC"] --> Divide["Deljenje"]
    Price["unit_price: NUMERIC"] --> Guard["NULLIF(unit_price, 0)"]
    Guard --> Divide
    Divide --> Rounded["ROUND(..., 2)"]
    Rounded --> Result["Izveštajni rezultat"]
```

```sql
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    round(unit_cost / nullif(unit_price, 0), 2) AS cost_ratio,
    round(
        100.00 * unit_cost / nullif(unit_price, 0),
        2
    ) AS cost_percent
FROM public.products
ORDER BY product_id
LIMIT 8;
```

Za prvi proizvod odnos zaokružen na dve decimale je `0.42`, a procenat `42.21`. Procenat se računa iz punog odnosa pa tek onda zaokružuje; ako prvo zaokružiš odnos na `0.42` i tek onda ga pomnožiš sa 100, izgubićeš informacije i dobiti `42.00`. U Brightwater šemi `unit_price` je obavezan i ograničenje zahteva cenu veću od nule, ali upit koristi `NULLIF` da jasno pokaže kako zaštititi izraz koji može dobiti nulu iz nekog drugog izvora.

U PostgreSQL-u direktno `10::numeric / 0::numeric` izaziva grešku „division by zero“ i prekida upit. `NULLIF(unit_price, 0)` vraća `NULL` kada je cena nula, pa količnik postaje `NULL` umesto da izazove grešku; ako je cena već `NULL`, rezultat je takođe `NULL`. U SQLite-u deljenje nulom vraća `NULL`, ali eksplicitni `NULLIF` i dalje jasno dokumentuje nameru i čini izraz lakšim za prenos na sisteme koji prijavljuju grešku.

`ROUND` menja numeričku vrednost rezultata upita, ne podatak u tabeli. Ne garantuje samo po sebi da će korisnički interfejs prikazati tačno dve cifre posle decimalne tačke; brojčano zaokruživanje i tekstualno formatiranje su odvojeni poslovi.

## 12. Brzo poređenje sa SQLite-om

| Zadatak                       | SQLite primer                      | PostgreSQL primer                                                               | Razlika koju treba zapamtiti                                                                                        |
| ----------------------------- | ---------------------------------- | ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- | --- | --- | --- | ---------------------------------------------------------------------------------------------------------------------- |
| Spoj teksta                   | `a                                 |                                                                                 | b`                                                                                                                  | `a  |     | b`  | Oba daju `NULL` kada je operand `NULL`; PostgreSQL dodatno nudi `concat` i `concat_ws` koji preskaču `NULL` argumente. |
| Nađi podstring                | `instr(tekst, traženo)`            | `strpos(tekst, traženo)` ili `position(traženo IN tekst)`                       | Rezultat počinje od 1, a 0 znači da nema pogotka.                                                                   |
| Izdvoji podstring             | `substr(tekst, početak, dužina)`   | `substr(tekst, početak, dužina)` ili `substring(tekst FROM početak FOR dužina)` | Negativan početak nema isto ponašanje u oba sistema.                                                                |
| Velika/mala slova             | `upper`, `lower`                   | `upper`, `lower`                                                                | Podrazumevani SQLite obrađuje ASCII; PostgreSQL koristi lokalno/kolaciono okruženje i može obraditi `č`.            |
| Dužina                        | `length(tekst)`                    | `length(tekst)` ili `char_length(tekst)`                                        | Za bajtove koristi `octet_length` u PostgreSQL-u; broj kodnih tačaka nije uvek broj vizuelnih znakova.              |
| Decimalna cena                | često `REAL`                       | `NUMERIC(p,s)` u Brightwater-u                                                  | `NUMERIC` čuva decimalne vrednosti tačno u deklarisanoj skali; `REAL` je binarni pokretni zarez.                    |
| Cast u ceo broj               | `CAST(16.88 AS INTEGER)` daje `16` | `16.88::numeric::integer` daje `17`                                             | SQLite odbacuje decimalni deo; PostgreSQL `NUMERIC` cast zaokružuje na najbliži ceo broj.                           |
| Deljenje nulom                | vraća `NULL`                       | izaziva grešku                                                                  | `numerator / NULLIF(denominator, 0)` bezbedno pretvara nulti delilac u `NULL`.                                      |
| Zaokruživanje na dve decimale | `round(vrednost, 2)`               | `round(numeric_vrednost, 2)`                                                    | U PostgreSQL-u dvoparametarski overload je za `NUMERIC`; pravila i rubni slučajevi nisu univerzalni među sistemima. |

Prenosivi koncepti koje treba dobro razumeti su: funkcija obrađuje vrednost bez menjanja reda, `NULL` nije isto što i prazan tekst ili nula, pozicije u SQL funkcijama počinju od 1, a tipovi operanada određuju deljenje i preciznost. SQLite specifičnosti kao `INSTR` naziv, ograničenje ASCII konverzije, negativan `SUBSTR` početak i ponašanje deljenja nulom treba praktično prepoznati, ne pamtiti kao univerzalna SQL pravila.

## 13. Uobičajene greške i bezbedan izbor izraza

- Kopiranje `INSTR` u PostgreSQL upit: koristi `STRPOS` ili `POSITION`.
- Pretpostavka da nedostajući separator vraća `NULL`: `STRPOS` vraća `0`, pa izdvajanje bez `CASE` može vratiti originalni tekst.
- Pretpostavka da broj koji vrati `LENGTH` znači broj bajtova ili uvek broj vidljivih grafičkih znakova: koristi odgovarajuću meru za tekst ili bajtove.
- Korišćenje `UPPER` kao pune Unicode normalizacije ili validacije: konverzija slova ne uklanja akcente i ne proverava sadržaj.
- Cast cene u `INTEGER` pre deljenja: SQLite i PostgreSQL cast imaju različite posledice i oba bacaju decimalne informacije.
- Računanje procenta posle zaokruživanja odnosa: zaokruži konačan rezultat, ne međurezultat koji je potreban za precizniji iznos.
- Pretpostavka da se PostgreSQL ponaša kao SQLite pri deljenju nulom: koristi `NULLIF` ako nula može biti delilac.
- Korišćenje `REPLACE` nad telefonom kao da je validacija: uklanjanje četiri znaka ne dokazuje da broj prati poslovna ili međunarodna pravila.

Kada se funkcija primeni na kolonu u `WHERE`, običan indeks nad sirovom kolonom ne mora biti dovoljan za ubrzanje izraza kao `WHERE lower(email) = ...`; PostgreSQL može zahtevati drugačiju strategiju, na primer indeks nad izrazom, ako se takva pretraga često koristi. Ovo je napomena za buduće učenje indeksa, ne razlog da se u ovoj lekciji kreira indeks ili menja šema. Proveri `EXPLAIN` tek kada postoji konkretan problem performansi.

## 14. Provera razumevanja

1. Koja je PostgreSQL zamena za SQLite `INSTR`, i šta znači rezultat `0`?
2. Zašto `substring(email FROM strpos(email, '@') + 1)` bez `CASE` može vratiti ceo tekst kada `@` nedostaje?
3. Koja je razlika između `length('čaj')` i `octet_length('čaj')` u UTF-8?
4. Zašto PostgreSQL `upper('čaj')` može dati drugačiji rezultat od podrazumevanog SQLite `UPPER('čaj')`?
5. Zašto `16 / 39` nije decimalni odnos u PostgreSQL-u?
6. Zašto `16.88::numeric::integer` daje `17`, dok SQLite `CAST(16.88 AS INTEGER)` daje `16`?
7. Šta vraća `numerator / NULLIF(denominator, 0)` kada je delilac nula?
8. Zašto procenat treba izračunati iz nezaokruženog odnosa?
9. Da li `REPLACE` ili `ROUND` u `SELECT` upitu trajno menja podatke?

Samostalno: prikaži prva tri znaka svakog SKU-a pomoću `SUBSTR`, zatim za proizvode izračunaj odnos troška i cene i procenat koristeći `NUMERIC`, `NULLIF` i konačno zaokruživanje na dve decimale. Uporedi rezultat sa izrazom koji oba operanda prvo castuje u `INTEGER` i objasni zašto se dobijene vrednosti razlikuju.

## 15. Veza sa SQLAlchemy 2.0

Izvršivi primer [07_text_and_number_functions.py](../sqlalchemy_postgresql_brightwater/playground/08_querying_data_UPDATED/07_text_and_number_functions.py) koristi postojeće PostgreSQL Brightwater modele i read-only `SessionLocal`. SQLAlchemy gradi SQL izraz; funkcije se izvršavaju u PostgreSQL-u, a ne nad učitanim Python stringovima. `func` služi za SQL funkcije kao `strpos`, `substr`, `replace`, `round` i `nullif`, dok `case()` izražava uslovno izdvajanje domena.

```python
from decimal import Decimal

from sqlalchemy import case, func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Product

email_domain = case(
    (
        func.strpos(Customer.email, "@") > 0,
        func.substr(
            Customer.email,
            func.strpos(Customer.email, "@") + 1,
        ),
    ),
    else_=None,
).label("email_domain")

full_name = (Customer.first_name + " " + Customer.last_name).label("full_name")
customers_statement = (
    select(
        Customer.customer_id,
        full_name,
        func.upper(Customer.last_name).label("last_upper"),
        func.length(Customer.first_name).label("name_length"),
        email_domain,
    )
    .order_by(Customer.customer_id)
    .limit(10)
)

zero_price = Decimal("0.00")
cost_ratio = func.round(
    Product.unit_cost / func.nullif(Product.unit_price, zero_price),
    2,
).label("cost_ratio")
```

Za tekstualne kolone SQLAlchemy prevodi `Customer.first_name + " " + Customer.last_name` u PostgreSQL konkatenaciju pomoću `||`; to nije Python sabiranje vrednosti koje su prethodno preuzete iz baze. `case()` čuva proveru `STRPOS > 0`, a `func.substr()` izdvaja domen samo kada separator postoji. `Product.unit_cost` i `Product.unit_price` mapirani su kao `Decimal`, zato u poređenjima i numeričkim literalima koristi `Decimal`, a ne `float`.

Primer ne poziva `Base.metadata.create_all()`, ne ažurira podatke i ne menja šemu. Kao i kod ostalih vežbi, izvršavaj ga iz korena repozitorijuma uz kursni `PYTHONPATH` i `.venv` Python interpreter; pokretanje je opisano u [README-u SQLAlchemy Brightwater paketa](../sqlalchemy_postgresql_brightwater/README.md).
