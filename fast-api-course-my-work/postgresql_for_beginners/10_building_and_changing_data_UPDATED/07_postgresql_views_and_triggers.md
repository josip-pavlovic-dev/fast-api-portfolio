# 07 — Pogledi i okidači u PostgreSQL-u

## Cilj lekcije

Izveštajni tim često ponavlja složen upit koji računa ukupnu vrednost porudžbine, dok drugi deo sistema mora da zabeleži svaku stvarnu promenu cene proizvoda. **Pogled** (`view`) daje upitu ime pod kojim se može ponovo koristiti, a **okidač** (`trigger`) pokreće funkciju baze kada se dogodi određena promena podataka.

U ovoj lekciji naučićeš kako PostgreSQL čuva i izvršava pogled, zašto običan pogled nije kopija podataka, kada pogled može da prima `INSERT`/`UPDATE`/`DELETE`, šta radi `WITH CHECK OPTION`, kako PostgreSQL okidač poziva trigger funkciju, koje su razlike između `OLD` i `NEW` i kako ove objekte bezbedno koristiti kroz SQLAlchemy 2.0.

SQLite polazna tačka je [lekcija 07](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/07_views_and_triggers.md), njen [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/07_views_and_triggers_transcript.txt), [SQL vežba](../../sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/07_views_and_triggers.sql) i [SQLAlchemy primer](../../sqlite_for_beginners/sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py). PostgreSQL koristi iste opšte namene pogleda i okidača, ali ima drugačiji model za materijalizovane poglede i trigger funkcije.

Prethodna lekcija: [06 — Transakcije, `BEGIN`, `COMMIT`, `ROLLBACK` i `SAVEPOINT`](./06_postgresql_transactions_begin_commit_rollback_and_savepoint.md). Pogled i trigger su objekti šeme, a promene koje trigger napravi deo su transakcije koja je pokrenula okidač.

## 1. Dva ponavljajuća problema

Pretpostavimo da izveštaj treba da prikaže ukupnu vrednost svake porudžbine. Za to se spajaju porudžbine i stavke, množe se količina i cena, primenjuje se popust, a zatim se stavke sumiraju po porudžbini. Ako više upita nezavisno kopira ovu logiku, lako se desi da svaki tim računa ukupnu vrednost na malo drugačiji način.

Pogled omogućava da se složeni `SELECT` sačuva u šemi pod prepoznatljivim imenom, na primer `lesson07_order_totals`, a da ga drugi upiti zatim koriste kao izvor podataka. Drugi problem je evidencija promene cene: aplikacija može slučajno da zaboravi da upiše log posle `UPDATE`-a. Okidač vezan za tabelu može da obavi evidenciju u istoj transakciji u kojoj se cena menja.

```mermaid
flowchart LR
    A["Upit izveštaja"] --> B["Pogled lesson07_order_totals"]
    B --> C["SELECT nad osnovnim tabelama"]
    C --> D["Porudžbine i stavke"]
```

```mermaid
flowchart TD
    A["UPDATE cene"] --> B["PostgreSQL menja ciljni red"]
    B --> C{"AFTER row trigger"}
    C --> D["Trigger funkcija čita OLD i NEW"]
    D --> E["Upis u tabelu dnevnika"]
    E --> F["COMMIT ili ROLLBACK cele transakcije"]
```

## 2. Mentalni model pogleda

**Pogled** (`view`) je imenovan `SELECT` upit sačuvan u šemi baze. Kada se pogled upotrebi u drugom upitu, PostgreSQL obrađuje njegovu definiciju kao deo tog upita i vraća redove koji odgovaraju podacima vidljivim u trenutnoj transakciji.

```sql
CREATE TEMP VIEW lesson07_order_totals AS
SELECT
    order_id,
    SUM(quantity * unit_price) AS total
FROM lesson07_order_items
GROUP BY order_id;

SELECT order_id, total
FROM lesson07_order_totals
ORDER BY order_id;
```

`TEMP` ovde znači da je pogled privremen: pripada PostgreSQL sesiji, a ne trajnoj šemi kursne baze. Ako pogled koristi privremene tabele, eksplicitno pisanje `TEMP` i dalje jasno pokazuje nameru; PostgreSQL bi ga u tom slučaju svakako smestio u privremenu šemu.

Običan pogled ne čuva sopstvenu kopiju redova. Njegova definicija je upit, pa izmena osnovne tabele utiče na rezultat sledećeg `SELECT`-a nad pogledom. To ne znači da pogled ubrzava spor upit: pregled može da sačuva logiku i da olakša održavanje, ali ne dodaje automatski indeks ili keširani rezultat. Optimizator može da preuredi ili spoji definiciju pogleda sa spoljnim upitom, pa nije potrebno zamišljati da se svaki pogled prvo fizički izračuna u zasebnom koraku.

### 2.1 Običan i materijalizovan pogled

**Običan pogled** čuva definiciju upita, a ne izračunate redove. **Materijalizovan pogled** (`materialized view`) čuva rezultat upita kao podatke na disku. U PostgreSQL-u se sadržaj materijalizovanog pogleda ažurira eksplicitnom naredbom `REFRESH MATERIALIZED VIEW`; izmena osnovne tabele sama po sebi ne osvežava sačuvani rezultat.

SQLite nema PostgreSQL-ov model materijalizovanog pogleda. PostgreSQL 19 pritom ne podržava privremene materijalizovane poglede, pa `CREATE TEMP MATERIALIZED VIEW` nije bezbedna alternativa za ovu izolovanu vežbu. Materijalizovani pogled nije napravljen u ovoj lekciji: sve izvršive vežbe koriste samo privremene tabele, obične privremene poglede i privremenu funkciju okidača.

### 2.2 Pogled i tabela

| Svojstvo                                              | Tabela                  | Običan pogled                    | Materijalizovan pogled                    |
| ----------------------------------------------------- | ----------------------- | -------------------------------- | ----------------------------------------- |
| Čuva redove kao podatke                               | Da                      | Ne                               | Da                                        |
| Čuva definiciju `SELECT` upita                        | Ne                      | Da                               | Da                                        |
| Odražava promene osnovnih tabela pri sledećem čitanju | Direktno sadrži podatke | Da                               | Tek nakon osvežavanja                     |
| Može imati indekse nad svojim redovima                | Da                      | Ne kao zasebna fizička struktura | Da, kao objekat sa uskladištenim redovima |
| Može biti privremen u PostgreSQL-u 19                 | Da                      | Da                               | Ne                                        |

Ove razlike su važne za tačnost izveštaja i administraciju. Ako korisniku treba rezultat koji se ažurira zajedno sa osnovnim tabelama, običan pogled je prirodan izbor. Ako je potreban sačuvan rezultat za skupe analize, materijalizovani pogled može biti prikladan, ali moraš planirati kada i kako će se osvežavati i kako će se menjati njegova šema.

## 3. Pogled za ukupne vrednosti porudžbina

U probnim tabelama lekcije svaka porudžbina može imati više stavki. Sledeći privremeni pogled računa cenu svake stavke nakon popusta, sabira stavke po porudžbini i izlaže rezultat kao `total`.

```sql
CREATE TEMP VIEW lesson07_order_totals AS
SELECT
    o.order_id,
    o.order_date,
    o.channel,
    o.status,
    ROUND(
        SUM(
            oi.quantity::numeric
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS total
FROM lesson07_orders AS o
JOIN lesson07_order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY
    o.order_id,
    o.order_date,
    o.channel,
    o.status;
```

`JOIN` povezuje svaku porudžbinu sa njenim stavkama. Izraz `quantity::numeric * unit_price * (1 - discount)` računa neto vrednost stavke, `SUM()` sabira stavke, a `ROUND(..., 2)` zaokružuje ukupan iznos na dve decimale. `GROUP BY` proizvodi jedan red po kombinaciji kolona koja opisuje porudžbinu.

U PostgreSQL-u `quantity` je celobrojni tip, dok su cena i popust `numeric`; eksplicitno kastovanje količine čini nameru jasnom i zadržava decimalnu aritmetiku. Za finansijske vrednosti `numeric` je obično prikladniji od približnog tipa `real`/`double precision`, jer ne predstavlja iznos kao binarni broj sa približnom decimalnom vrednošću.

Pogled se koristi kao izvor u uobičajenom upitu:

```sql
SELECT
    channel,
    COUNT(*) AS order_count,
    ROUND(AVG(total), 2) AS average_order
FROM lesson07_order_totals
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY channel;
```

U izolovanim primerima ove lekcije ukupni iznosi su sintetički. Ako se prva stavka porudžbine `1001` promeni sa količine `2` na `3`, sledeće čitanje pogleda izračunaće novi zbir. Vraćanje količine na `2` vraća i prethodni zbir, jer pogled nije sačuvao nezavisan rezultat.

Pogled treba da sadrži poslovno pravilo koje je jasno imenovano i dosledno korišćeno. Ako definicija izostavi porez, dostavu ili određeni status porudžbine, zbir neće sadržati te vrednosti samo zato što je nazvan `total`.

## 4. Pogled kupaca i broja porudžbina

Pogled kupaca može izložiti broj povezanih porudžbina bez ponavljanja `JOIN`-a u svakom izveštaju.

```sql
CREATE TEMP VIEW lesson07_customer_orders AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) AS order_count
FROM lesson07_customers AS c
LEFT JOIN lesson07_orders AS o
    ON o.customer_id = c.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name;
```

Ovde je `LEFT JOIN` nameran: kupac bez porudžbina i dalje se pojavljuje u rezultatu. Kada za kupca ne postoji odgovarajući red u `orders`, kolone `o.*` u spojenom rezultatu su `NULL`. `COUNT(o.order_id)` zanemaruje `NULL`, pa kupac bez porudžbina dobija broj `0`; `COUNT(*)` bi u toj grupi brojao i red koji je nastao zbog spoljnog spajanja i dao pogrešan broj `1`.

```sql
SELECT
    customer_id,
    first_name,
    last_name,
    order_count
FROM lesson07_customer_orders
WHERE order_count >= 1
ORDER BY order_count DESC, customer_id;
```

Pogled ne određuje sam po sebi koje statuse porudžbina treba uključiti. To je odluka u definiciji upita: ako treba brojati samo isporučene porudžbine, uslov mora biti pažljivo postavljen tako da se ne uklone kupci bez rezultata koje želimo zadržati.

## 5. Pogled nije kopija podataka

Pogled čuva definiciju, pa čitanje prikazuje vrednosti iz osnovnih tabela koje su vidljive transakciji. U toku lekcije osnovna tabela se menja, a pogled se čita pre i posle izmene:

```sql
UPDATE lesson07_order_items
SET quantity = 3
WHERE item_id = 1;

SELECT order_id, total
FROM lesson07_order_totals
WHERE order_id = 1001;
```

Ako stavka `item_id = 1` pripada porudžbini `1001`, novi `SELECT` vidi novo izračunati zbir. Pogled zato može biti aktuelan bez dodatnog zadatka osvežavanja, ali rezultat i dalje zavisi od transakcijskog nivoa izolacije i snapshot-a koji ta transakcija koristi.

Osnovni upit može biti spor, a pogled neće automatski rešiti problem performansi. Za dijagnostiku koristi `EXPLAIN` nad stvarnim upitom; indeksi se obično dodaju osnovnim tabelama, ne običnom pogledu.

## 6. Automatski updatable pogledi

Pogled je **updatable** ako baza može da prevede `INSERT`, `UPDATE` ili `DELETE` nad pogledom u nedvosmislenu izmenu osnovne tabele. PostgreSQL automatski podržava izmene jednostavnog pogleda koji direktno mapira jednu osnovnu tabelu. Pogled sa jednim izvorom može biti updatable ako nema konstrukcije koje uklanjaju ili sabiraju redove, kao što su `GROUP BY`, agregatne funkcije, `DISTINCT`, `HAVING`, `LIMIT`, `OFFSET` ili skupovne operacije.

Pogled ukupnih vrednosti porudžbina iz prethodnog odeljka nije automatski updatable: `JOIN`, `SUM()` i `GROUP BY` ne daju jednoznačno pravilo po kome bi promena `total` bila raspoređena na jednu ili više stavki. PostgreSQL ga zato podrazumevano tretira kao read-only pogled. Jednostavan pogled nad jednom tabelom može, nasuprot tome, da preusmeri izmenu na osnovnu tabelu.

```sql
CREATE TEMP VIEW lesson07_active_products AS
SELECT
    product_id,
    product_name,
    unit_price,
    active
FROM lesson07_products
WHERE active IS TRUE
WITH LOCAL CHECK OPTION;
```

Ovaj pogled direktno izlaže kolone jedne tabele, pa se cena proizvoda može izmeniti preko pogleda:

```sql
UPDATE lesson07_active_products
SET unit_price = 42.99
WHERE product_id = 1;
```

PostgreSQL primenjuje tu naredbu na osnovnu tabelu `lesson07_products`. `WITH LOCAL CHECK OPTION` dodatno zahteva da red nakon izmene i dalje zadovoljava uslov pogleda. Pokušaj da se `active` promeni u `FALSE` kroz ovaj pogled odbija se, jer bi red prestao da bude vidljiv kroz pogled.

`LOCAL` proverava uslov definisan u tom pogledu; `CASCADED` proverava i uslove updatable pogleda ispod njega. Ako izostaviš izbor, PostgreSQL podrazumeva `CASCADED`. `CHECK OPTION` važi za automatski updatable pogled; ne može se kombinovati sa `INSTEAD OF` triggerom ili `INSTEAD` pravilom na istom pogledu.

## 7. Mentalni model PostgreSQL okidača

**Okidač** (`trigger`) je objekat baze koji poziva funkciju kada se na povezanoj tabeli ili pogledu desi određena DML operacija. U PostgreSQL-u `CREATE TRIGGER` ne sadrži telo SQL-a kao u SQLite-u: okidač poziva funkciju napisanu tako da vraća tip `trigger`. U ovoj lekciji telo funkcije je napisano u `PL/pgSQL`, proceduralnom jeziku PostgreSQL-a.

Primer toka za audit promene cene:

```text
UPDATE products
    -> PostgreSQL pronađe pogođene redove
    -> za svaki red proveri WHEN
    -> pozove trigger funkciju
    -> funkcija upiše OLD i NEW cenu u price log
    -> ceo UPDATE i log ostaju u istoj transakciji
```

Okidač nije ručni Python poziv i nije dodatni upit koji aplikacija mora da zapamti. Kada se promena napravi preko SQLAlchemy-a, `psql`-a ili drugog klijenta, okidač na tabeli i dalje se izvršava, pod uslovom da je ta DML operacija obuhvaćena njegovim događajem.

### 7.1 Događaj i trenutak izvršavanja

PostgreSQL podržava okidače za `INSERT`, `UPDATE`, `DELETE` i `TRUNCATE`. `BEFORE` funkcija izvršava se pre izmene reda i može promeniti `NEW`; `AFTER` funkcija se izvršava nakon operacije nad redom; `INSTEAD OF` zamenjuje `INSERT`, `UPDATE` ili `DELETE` nad pogledom. PostgreSQL nema `SELECT` trigger.

Okidač može biti **row-level** (`FOR EACH ROW`) ili **statement-level** (`FOR EACH STATEMENT`). Row-level funkcija se poziva jednom za svaki pogođeni red; statement-level funkcija se poziva jednom za celu naredbu, čak i kada naredba ne pogodi nijedan red. PostgreSQL podrazumeva `FOR EACH STATEMENT` ako klauzula izostane. Primer dnevnika cena je row-level zato što svaki proizvod treba da dobije svoj audit red.

`INSTEAD OF` okidači u PostgreSQL-u su uvek row-level i mogu se kreirati samo na pogledima. `BEFORE` i `AFTER` okidači na pogledu moraju biti statement-level. Okidač za `TRUNCATE` može biti samo statement-level, jer ova naredba ne izlaže pojedinačne redove kroz `OLD` i `NEW`.

### 7.2 `OLD` i `NEW`

U row-level trigger funkciji PostgreSQL daje pseudo-zapise `OLD` i `NEW`. Oni nisu obične tabele niti Python objekti; to su vrednosti reda koje pripadaju događaju koji je pokrenuo funkciju.

| Događaj  | Dostupan red pre operacije | Dostupan red posle operacije |
| -------- | -------------------------- | ---------------------------- |
| `INSERT` | Nema `OLD` reda            | `NEW` sadrži umetnuti red    |
| `UPDATE` | `OLD` sadrži prethodni red | `NEW` sadrži izmenjeni red   |
| `DELETE` | `OLD` sadrži obrisani red  | Nema `NEW` reda              |

U statement-level triggeru `OLD` i `NEW` nisu pojedinačni redovi i imaju vrednost `NULL`. PostgreSQL može za određene `AFTER` okidače da izloži skupove redova preko transition relations, ali to je naprednija mogućnost i nije potrebna za ovaj audit primer.

Ponašanje povratne vrednosti zavisi od vrste okidača. Row-level `BEFORE` okidač vraća `NEW` da bi dozvolio izmenu ili može vratiti `NULL` da preskoči operaciju nad tim redom. Povratna vrednost row-level `AFTER` okidača se ignoriše. Row-level `INSTEAD OF` okidač vraća `NEW` ili `OLD` kada je obradio operaciju, a `NULL` kada nije obradio red.

## 8. Funkcija i `CREATE TRIGGER`

Minimalni oblik PostgreSQL trigger funkcije je:

```sql
CREATE FUNCTION pg_temp.lesson07_log_price_change()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
    INSERT INTO pg_temp.lesson07_price_log (
        product_id,
        old_price,
        new_price,
        changed_at
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price,
        statement_timestamp()
    );

    RETURN NULL;
END;
$function$;
```

Trigger funkcija se deklariše bez običnih parametara i vraća `trigger`. Dodatne argumente koje se napišu u `CREATE TRIGGER` funkcija čita kroz posebne promenljive kao `TG_ARGV`; ova vežba ih ne koristi. `statement_timestamp()` daje vreme početka trenutne naredbe. Vrednost `NULL` na kraju ove funkcije ne poništava `UPDATE`: rezultat `AFTER` row triggera se ignoriše.

PostgreSQL nema oblik `CREATE TEMP TRIGGER`. Okidač pripada tabeli, pa se okidač nad privremenom tabelom uklanja zajedno sa njom. Funkcija okidača je zaseban objekat, zato je u ovom sandbox primeru kreiramo u posebnoj šemi sesije kao `pg_temp.lesson07_log_price_change()`. Funkcija i privremene tabele nestaju kada se sesija zatvori; nijedna funkcija ne ostaje u trajnoj šemi.

Funkcija se povezuje sa promenom cene ovako:

```sql
CREATE TRIGGER lesson07_price_change_audit
AFTER UPDATE OF unit_price ON pg_temp.lesson07_products
FOR EACH ROW
WHEN (OLD.unit_price IS DISTINCT FROM NEW.unit_price)
EXECUTE FUNCTION pg_temp.lesson07_log_price_change();
```

`CREATE TRIGGER` navodi trenutak, operaciju, ciljnu relaciju, učestalost i funkciju. `EXECUTE FUNCTION` je savremeni oblik sintakse; stariji primeri mogu koristiti `EXECUTE PROCEDURE`, iako okidač i dalje poziva funkciju, a ne PostgreSQL proceduru.

### 8.1 `UPDATE OF` nije isto što i promena vrednosti

`UPDATE OF unit_price` znači da se okidač razmatra kada se `unit_price` pojavi u ciljnoj listi `SET` naredbe. To samo po sebi ne dokazuje da je nova vrednost različita. Na primer, `UPDATE products SET unit_price = unit_price` i dalje pominje kolonu, pa se trigger događaj pokreće.

`WHEN (OLD.unit_price IS DISTINCT FROM NEW.unit_price)` proverava stvarnu razliku između stare i nove vrednosti. `IS DISTINCT FROM` je null-safe poređenje: dve vrednosti `NULL` nisu različite, a `NULL` i nenulta vrednost jesu. To je pouzdanije za audit od `OLD.unit_price <> NEW.unit_price`, jer običan operator poređenja vraća `NULL` kada jedna strana nedostaje.

`WHEN` omogućava PostgreSQL-u da ne pozove funkciju kada nema stvarne promene. Bez njega bi funkcija i dalje mogla da proveri vrednosti, ali bi se pozivala i za nepotrebne no-op izmene.

### 8.2 Efekat okidača na transakciju

DML koji pokrene trigger i DML koji trigger funkcija izvrši pripadaju istoj transakciji. Ako upis u audit tabelu ne uspe, PostgreSQL odbija i početni `UPDATE`; ne ostavlja novu cenu bez loga kao da je cela poslovna promena uspela. Isto tako, `ROLLBACK` transakcije poništava i novu cenu i audit red.

Greška trigger funkcije nije tiha greška. U PostgreSQL-u ona prekida naredbu, a transakcija ostaje u aborted stanju dok se ne uradi `ROLLBACK` ili povratak do odgovarajućeg `SAVEPOINT`-a. Ograničenja, transakcije i savepoint-i iz [lekcije 06](./06_postgresql_transactions_begin_commit_rollback_and_savepoint.md) i dalje važe.

## 9. `INSTEAD OF` okidač za složen pogled

Ako pogled sadrži agregaciju ili spajanje koje nije automatski updatable, PostgreSQL ne može sam da zaključi kako izmenu jednog reda pogleda treba raspodeliti na osnovne tabele. Row-level `INSTEAD OF` trigger može tu mapu definisati, ali sama sintaksa ne rešava poslovnu neodređenost: autor funkcije mora odrediti koje redove menja, kako obrađuje nepostojeće ili višestruke osnovne redove i šta se vraća kroz `RETURNING`.

Tipičan oblik je:

```sql
CREATE TRIGGER lesson07_update_reporting_view
INSTEAD OF UPDATE ON pg_temp.lesson07_reporting_view
FOR EACH ROW
EXECUTE FUNCTION pg_temp.lesson07_apply_reporting_change();
```

Funkcija `lesson07_apply_reporting_change()` mora da pronađe odgovarajuće bazne redove i da ih izmeni. Ako uspešno obradi `UPDATE`, vraća `NEW`; ako odluči da za dati red nije izvršila izmenu, može vratiti `NULL`. Za `DELETE` bi vraćala obrađeni `OLD` red. `INSTEAD OF` trigger je izbor za namerno updatable složen pogled, ne prečica koja svaki agregatni pogled automatski čini bezbednim za izmenu.

Za jednostavan pogled nad jednom tabelom koristi automatsku updatable podršku PostgreSQL-a kada ona zadovoljava zahtev. Tako je pravilo izmene vidljivo u upitu i ne uvodi se dodatna funkcija bez potrebe.

## 10. PostgreSQL i SQLite: važne razlike

| Tema                               | SQLite                                                          | PostgreSQL                                                                                    |
| ---------------------------------- | --------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| Običan pogled                      | Čuva `SELECT`, bez zasebne kopije redova                        | Čuva `SELECT`, nije fizički materijalizovan                                                   |
| Materijalizovan pogled             | Nema isti ugrađeni objekat                                      | Čuva izračunate redove i osvežava se sa `REFRESH MATERIALIZED VIEW`                           |
| Privremeni materijalizovani pogled | Nije primenljivo                                                | PostgreSQL 19 ne podržava privremene materijalizovane poglede                                 |
| Složeni view i izmena              | Često zahteva `INSTEAD OF` trigger                              | Jednostavan view može biti automatski updatable; složenom se može dodati `INSTEAD OF` trigger |
| Telo triggera                      | SQL naredbe nalaze se u `BEGIN ... END` unutar `CREATE TRIGGER` | `CREATE TRIGGER` poziva zasebnu funkciju koja vraća `trigger`                                 |
| Redovi `OLD` i `NEW`               | Pseudo-imena u telu triggera                                    | Zapisi dostupni trigger funkciji, uz različitu dostupnost za `INSERT`/`UPDATE`/`DELETE`       |
| Granularnost                       | Row-level okidači                                               | Row-level i statement-level okidači                                                           |
| Provera razlike                    | SQLite primer može koristiti `IS NOT`                           | `IS DISTINCT FROM` daje eksplicitno null-safe poređenje                                       |

Prenosivo znanje je da pogled imenuje upit, a okidač automatizuje reakciju baze na DML promenu. PostgreSQL specifičnosti koje treba naučiti praktično su trigger funkcije, granularnost row/statement, uslovi updatable pogleda, `CHECK OPTION`, sesijska šema `pg_temp` i činjenica da njegov materijalizovani pogled nije privremen.

## 11. Vežba i očekivani rezultati

Vežba koristi samo sintetičke podatke i privremene objekte u bazi `sql_learning` na portu `5433`. SQL skripta pravi dva izveštajna pogleda, jedan jednostavan updatable pogled sa `WITH LOCAL CHECK OPTION`, privremeni proizvod i tabelu dnevnika, kao i funkciju i okidač smeštene u sesijsku šemu. Ne čita niti menja Brightwater, Chinook ili bazu aplikacije.

Redosled rada je:

1. Proveri da preflight prikazuje `sql_learning` i port `5433`.
2. Kreiraj privremene osnovne tabele i sintetičke porudžbine, stavke i kupce.
3. Kreiraj `lesson07_order_totals` i `lesson07_customer_orders`, pa pročitaj rezultate.
4. Promeni osnovnu stavku porudžbine i ponovo pročitaj `lesson07_order_totals`; pogled treba da prikazuje novi izračun.
5. Napravi jednostavan updatable pogled proizvoda sa `WITH LOCAL CHECK OPTION`, pa promeni dozvoljenu cenu preko pogleda.
6. Potvrdi da pokušaj da se aktivni proizvod deaktivira kroz taj pogled bude odbijen kodom SQLSTATE `44000`.
7. Potvrdi da je promena cene napravila jedan audit red, dok ponovno postavljanje iste cene nije napravilo drugi.
8. Ukloni sve privremene objekte; ako skripta stane pre čišćenja, zatvaranje konekcije uklanja sesijske objekte.

Očekivani izveštajni rezultat iz sintetičkih podataka je ukupno `120.00` za porudžbinu `1001`, `20.00` za `1002` i `27.00` za `1003`. Pogled kupaca prikazuje tri kupca sa brojem porudžbina `2`, `1` i `0`. Posle promene količine prve stavke porudžbine `1001`, njen zbir privremeno postaje `165.00`, a nakon vraćanja količine vraća se na `120.00`. Promena cene proizvoda sa `39.99` na `42.99` daje tačno jedan audit red.

## 12. Samoprovera

Odgovori bez gledanja prethodnih odeljaka:

1. Šta PostgreSQL čuva u običnom pogledu, a šta u materijalizovanom pogledu?
2. Zašto se izmena osnovne tabele vidi u sledećem upitu nad običnim pogledom?
3. Koje osobine jednostavnog pogleda omogućavaju PostgreSQL-u da automatski usmeri `UPDATE` na osnovnu tabelu?
4. Šta `WITH LOCAL CHECK OPTION` sprečava?
5. Zašto agregatni pogled nad porudžbinama nije automatski updatable?
6. Zašto PostgreSQL `CREATE TRIGGER` poziva funkciju, dok SQLite primer sadrži SQL telo direktno u definiciji triggera?
7. Kada row-level trigger ima dostupne `OLD` i `NEW` vrednosti?
8. Koja je razlika između `UPDATE OF unit_price` i `WHEN (OLD.unit_price IS DISTINCT FROM NEW.unit_price)`?
9. Zašto vraćanje `NULL` iz ove `AFTER` funkcije ne poništava cenu?
10. Zašto su funkcija i tabele u primeru u `pg_temp`, a ne u trajnoj šemi?
11. Šta se dešava sa audit redom ako se cela transakcija koja je pokrenula trigger poništi?
12. Zašto PostgreSQL 19 materijalizovani pogled nije deo izvršive izolovane vežbe?

## 13. SQLAlchemy 2.0

SQLAlchemy 2.0 mapira osnovne tabele i izvršava upite, ali pogled i trigger ostaju objekti PostgreSQL šeme. Za pravljenje specifičnog PostgreSQL DDL-a možeš koristiti `Connection.exec_driver_sql()` ili `text()` u transakciji. Za čitanje pogleda možeš koristiti `text()` sa vezanim parametrima; ako želiš da view mapiraš kao ORM entitet, potrebno je da ORM-u obezbediš stabilan primarni ključ i da ga tretiraš kao read-only izvor.

```python
with engine.connect() as connection:
    with connection.begin():
        connection.exec_driver_sql(
            """
            CREATE TEMP VIEW lesson07_active_products AS
            SELECT product_id, product_name, unit_price, active
            FROM lesson07_products
            WHERE active IS TRUE
            WITH LOCAL CHECK OPTION
            """
        )

    with Session(bind=connection) as session:
        rows = session.execute(
            text("""
                SELECT product_id, product_name, unit_price
                FROM pg_temp.lesson07_active_products
                ORDER BY product_id
            """)
        ).all()
```

`Session(bind=connection)` koristi istu PostgreSQL konekciju koja je napravila privremene tabele i pogled. To je neophodno, jer druga konekcija ima drugu `pg_temp` šemu i ne vidi te objekte. U primeru lekcije koristi se `NullPool` i zatvara se spoljašnji `Connection` na kraju, pa sesijski objekti ne ostaju dostupni u pool-u.

SQLAlchemy ORM izmena `Product.unit_price` flush-uje običan `UPDATE` nad osnovnom tabelom; PostgreSQL zatim poziva trigger bez obzira na to da li je izmena došla iz ORM-a, SQLAlchemy Core-a ili `psql`-a. Za test ponovnog postavljanja iste cene vežba šalje eksplicitan Core `UPDATE`, jer ORM može da preskoči SQL naredbu kada ne vidi stvarnu promenu atributa. Trigger i dalje dobija SQL događaj, ali njegov `WHEN` uslov sprečava drugi audit red.

Trigger funkcija je SQL/PL/pgSQL kod, ne Python callback. SQLAlchemy-jeva DDL podrška može da poveže prilagođene DDL objekte sa događajima kreiranja tabele, ali za ovaj kurs je direktan `exec_driver_sql()` čitljiviji: vidi se tačan PostgreSQL kod, njegovo izvršavanje ostaje u kontrolisanoj konekciji, a nema lažne pretpostavke da SQLAlchemy ORM sam upravlja trigger logikom.

Za proveru pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/07_postgresql_views_and_triggers.sql) i [SQLAlchemy primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py). Zvanična dokumentacija: [PostgreSQL `CREATE VIEW`](https://www.postgresql.org/docs/19/sql-createview.html), [`CREATE MATERIALIZED VIEW`](https://www.postgresql.org/docs/19/sql-creatematerializedview.html), [`CREATE TRIGGER`](https://www.postgresql.org/docs/19/sql-createtrigger.html), [PL/pgSQL trigger funkcije](https://www.postgresql.org/docs/19/plpgsql-trigger.html) i [SQLAlchemy 2.0 prilagođeni DDL](https://docs.sqlalchemy.org/en/20/core/ddl.html).
