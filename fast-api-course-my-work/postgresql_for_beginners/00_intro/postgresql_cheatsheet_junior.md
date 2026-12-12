# PostgreSQL Cheatsheet — Junior

Ovaj vodič je praktičan, prošireni referentni pregled PostgreSQL-a: povezuje temelje kursa sa važnim svakodnevnim i projektantskim temama koje izlaze izvan lokalnih lekcija. Koristi ga kao glavni izvor za brzo pronalaženje obrazaca, a za odluke koje zavise od verzije servera, privilegija ili opterećenja proveri zvaničnu dokumentaciju i stvarno okruženje. Lokalni primeri odgovaraju PostgreSQL 19 klasteru na portu `5433`.

> **Obim:** Svi lokalni PostgreSQL kursni materijali su završeni, a ovaj cheatsheet namerno ide šire od njih. To što je tema ovde objašnjena ne znači da je već proučena ili praktično savladana; za napredovanje koristi lekcije i sopstvene vežbe. Za izbor baze, šeme i bezbednog načina rada prati [mapu kursa](../README.md), [mapu oblasti 07](../07_postgresql_course_updates_intro/README.md) i [README Brightwater baze](../brightwater/README.md); Chinook tabele i kolone nemoj prenositi napamet.

## 1. Gde uneti komandu

Postoje tri različita konteksta. Bash komande pokreću programe, `psql` meta-komande upravljaju PostgreSQL klijentom, a SQL naredbe se šalju serveru. SQLTools i slični VS Code editori izvršavaju SQL; `psql` meta-komande kao `\dt` ili `\conninfo` unose se u `psql` prompt, ne u SQL editor.

```text
Bash terminal:  psql --version
psql prompt:    \conninfo
SQL upit:       SELECT current_database();
```

Komande u ovom fajlu su uglavnom primenljive i u drugim verzijama PostgreSQL-a. Ipak, proveri verziju pre upotrebe funkcije ili sintakse koja zavisi od verzije.

## 2. Povezivanje i izlazak

U VS Code terminalu iz korena repozitorijuma proveri verziju klijenta, a zatim se poveži sa bezbednom bazom za samostalne primere:

```bash
psql --version
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

| Deo komande              | Značenje                                                                            |
| ------------------------ | ----------------------------------------------------------------------------------- |
| `-X`                     | Ne učitava lični `~/.psqlrc`, pa je pokretanje lakše ponoviti.                      |
| `-h /var/run/postgresql` | Koristi lokalni Unix socket direktorijum; to nije TCP adresa.                       |
| `-p 5433`                | Bira lokalni PostgreSQL 19 klaster. Port `5432` je druga instanca u ovom okruženju. |
| `-d sql_learning`        | Izabira bazu unutar tog klastera.                                                   |
| `-U rola`                | Opciono traži prijavu kao određena PostgreSQL rola.                                 |

U `psql` promptu:

```text
\conninfo
\q
```

`\conninfo` prikazuje aktivnu bazu, rolu i endpoint; `\q` zatvara klijent, ne zaustavlja server i ne briše bazu. Nemoj stavljati lozinku u komandnu liniju ili kursni fajl. Koristi bezbedan prompt ili upravljanje tajnama koje obezbeđuje tvoje okruženje.

## 3. Mentalni model: klaster, baza, šema, tabela i rola

**Klaster** je skup baza i objekata na nivou klastera kojim upravlja jedna PostgreSQL serverska instanca. **Baza** je izabrani prostor unutar klastera; ona sadrži **šeme**, a šeme sadrže tabele, poglede i druge objekte. **Rola** je identitet kome se dodeljuju vlasništvo i privilegije. Port bira instancu, `-d` bira bazu u toj instanci.

```mermaid
flowchart TD
  client["psql ili aplikacija"] --> server["PostgreSQL server / klaster"]
  server --> database["Baza: sql_learning"]
  database --> schema["Šema: public"]
  schema --> table["Tabela: artists"]
  role["Rola"] -. "pristup određuje privilegijama" .-> database
```

`public.artists` znači tabela `artists` u šemi `public` trenutno izabrane baze. To nije ime baze. Uobičajen PostgreSQL upit radi nad jednom izabranom bazom; za promenu koristi `psql` meta-komandu:

```text
\connect chinook_postgresql_practice
\conninfo
SELECT current_database();
\connect sql_learning
```

`\connect` ili `\c` menja bazu aktivne `psql` konekcije; ne dodaje bazu kao novu šemu. PostgreSQL nema SQLite-ov ugrađeni `ATTACH DATABASE` za pregled dve baze u istoj sesiji. U Chinook bazi koristi samo `SELECT`, osim ako lekcija izričito kaže drugačije. Njene kolone su u `snake_case`, na primer `artist_id`; PostgreSQL ne koristi izvorni SQLite naziv `ArtistId`.

## 4. Brzi pregled u `psql`-u

Ove meta-komande počinju znakom `\` i ne završavaju se tačka-zarezom:

| `psql` komanda           | Šta prikazuje                                              |
| ------------------------ | ---------------------------------------------------------- |
| `\?`                     | Pomoć za `psql` meta-komande.                              |
| `\h` ili `\h SELECT`     | Pomoć za SQL naredbe.                                      |
| `\conninfo`              | Aktivnu konekciju, bazu i rolu.                            |
| `\l`                     | Baze vidljive u klasteru.                                  |
| `\c ime_baze`            | Povezivanje sa drugom bazom.                               |
| `\dn`                    | Šeme u aktivnoj bazi.                                      |
| `\dt` ili `\dt public.*` | Tabele koje odgovaraju `search_path`-u ili izabranoj šemi. |
| `\d public.artists`      | Strukturu konkretne tabele.                                |
| `\du`                    | Role definisane u klasteru.                                |
| `\i putanja/fajl.sql`    | Učitavanje i izvršavanje SQL/psql skripte.                 |
| `\q`                     | Izlazak iz `psql`-a.                                       |

Ako `\dt` ne pronađe tabele, proveri bazu, šemu i obrazac. Poruka o tome da nema poklapanja ne dokazuje da konekcija nije uspela.

## 5. Proveri server, bazu i svoju sesiju

```sql
SELECT version() AS server_version,
       current_database() AS database_name,
       current_user AS role_name,
       current_schema() AS current_schema;

SHOW search_path;
SHOW server_version;
```

`psql --version` prikazuje verziju klijentskog programa. `SELECT version()` i `SHOW server_version` prikazuju PostgreSQL server sa kojim si povezan. `search_path` je redosled šema u kojima server traži nešifrovano ime objekta; za proveru ili pouzdan upit koristi eksplicitno `schema.table`.

## 6. Osnovni oblik `SELECT` upita

```sql
SELECT DISTINCT a.artist_id,
                a.name AS artist_name,
                al.title AS album_title
FROM public.artists AS a
LEFT JOIN public.albums AS al
       ON al.artist_id = a.artist_id
WHERE a.name IS NOT NULL
ORDER BY a.name, a.artist_id, al.title
LIMIT 20 OFFSET 0;
```

| Klauzula           | Svrha                                              |
| ------------------ | -------------------------------------------------- |
| `SELECT`           | Bira kolone ili izraze koji će se vratiti.         |
| `FROM`             | Određuje tabelu ili drugi izvor redova.            |
| `JOIN ... ON`      | Kombinuje redove po stvarnoj relaciji.             |
| `WHERE`            | Filtrira pojedinačne redove pre grupisanja.        |
| `GROUP BY`         | Formira grupe za agregatne funkcije.               |
| `HAVING`           | Filtrira grupe nakon agregacije.                   |
| `ORDER BY`         | Sortira izlaz; bez njega redosled nije garantovan. |
| `LIMIT` / `OFFSET` | Ograničava broj vraćenih redova i pomeraj.         |

Redosled napisanih klauzula nije isto što i logički redosled obrade. Za učenje je korisno razmišljati: izvor i spojevi → `WHERE` → grupisanje i agregati → `HAVING` → izlazne kolone → sortiranje → ograničavanje. Uvek dodaj stabilan tie-breaker, na primer primarni ključ, kada su `LIMIT` ili straničenje važni.

## 7. Filtriranje, operatori i `NULL`

```sql
WHERE amount >= 10
  AND status IN ('open', 'paid')
  AND created_at >= TIMESTAMP '2026-01-01 00:00:00'
  AND created_at < TIMESTAMP '2027-01-01 00:00:00'
  AND customer_id IS NOT NULL
```

- Poređenja: `=`, `<>`, `<`, `<=`, `>`, `>=`.
- Opsezi: `BETWEEN a AND b` uključuje obe granice.
- Skup vrednosti: `IN (...)`; za duže skupove može se koristiti podupit.
- Tekstualni obrazac: `LIKE 'A%'`; `%` označava nula ili više znakova, `_` jedan znak. `ILIKE` je PostgreSQL proširenje za poređenje bez razlikovanja velikih i malih slova.
- Logika: `AND`, `OR`, `NOT`; koristi zagrade da bi namera bila jasna.
- `CASE` izražava uslovnu vrednost, `COALESCE(a, b)` vraća prvu vrednost koja nije `NULL`, a `NULLIF(a, b)` vraća `NULL` kada su argumenti jednaki.

Za vremenski period nad `timestamp` kolonama koristi poluotvoreni opseg `>= početak AND < početak sledećeg perioda`. `BETWEEN` uključuje obe granice, pa završni `DATE` literal za timestamp obično obuhvata samo ponoć na početku tog dana; za `timestamptz` izaberi eksplicitnu vremensku zonu koja odgovara poslovnom periodu.

`NULL` znači nepoznatu ili odsutnu vrednost, a ne nulu ili prazan tekst. Poređenje `column = NULL` nije ispravno; koristi `IS NULL` ili `IS NOT NULL`. Logički izraz može imati vrednost `TRUE`, `FALSE` ili `UNKNOWN`; `WHERE` zadržava samo `TRUE`. `NOT IN` može dati `UNKNOWN` ako skup sadrži `NULL`; za isključivanje povezanih redova često je bezbedniji `NOT EXISTS`.

PostgreSQL po podrazumevanom ponašanju sortira `NULL` poslednje uz `ASC`, a prve uz `DESC`. Zadaj nameru izričito kada je bitno:

```sql
ORDER BY due_date ASC NULLS LAST, id;
```

## 8. Spajanja tabela

```sql
SELECT ar.artist_id, ar.name, al.album_id, al.title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
       ON al.artist_id = ar.artist_id
ORDER BY ar.artist_id, al.album_id;
```

- `INNER JOIN` vraća samo redove sa poklapanjem.
- `LEFT JOIN` čuva svaki red leve tabele; kolone desne strane postaju `NULL` kada poklapanja nema.
- `CROSS JOIN` pravi sve kombinacije redova; broj kombinacija može brzo porasti.
- `SELF JOIN` spaja tabelu sa samom sobom; aliasi su obavezni da bi se razlikovale njene dve uloge.
- `ON` definiše poklapanje. Kod `LEFT JOIN`-a filter desne tabele u `WHERE` može izbaciti NULL-proširene redove i time promeniti rezultat.

Povezuj stvarni strani ključ sa primarnim ili jedinstvenim ključem; jednako ime kolone samo po sebi nije dokaz veze.

## 9. Agregati, grupisanje i skupovne operacije

```sql
SELECT customer_id,
       COUNT(*) AS invoice_count,
       COUNT(total) AS known_totals,
       SUM(total) AS total_amount,
       AVG(total) AS average_amount,
       MIN(total) AS smallest_invoice,
       MAX(total) AS largest_invoice
FROM public.invoices
GROUP BY customer_id
HAVING COUNT(*) >= 2
ORDER BY total_amount DESC, customer_id;
```

`COUNT(*)` broji redove; `COUNT(column)` broji samo nenulte vrednosti; `COUNT(DISTINCT column)` broji jedinstvene nenulte vrednosti. Većina agregata ignoriše `NULL`, ali `COUNT(*)` broji redove bez obzira na vrednosti kolona. `WHERE` filtrira ulazne redove za sve agregate, `FILTER (WHERE ...)` ograničava ulaz samo jednog agregata, a `HAVING` filtrira već formirane grupe. Proveri šta jedan red predstavlja pre agregiranja posle `JOIN`-a, jer spajanje može umnožiti vrednosti.

Česte funkcije su `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` i `STRING_AGG(value, ', ' ORDER BY value)`. `FILTER (WHERE ...)` može ograničiti ulaz jedne agregatne funkcije:

```sql
SELECT COUNT(*) AS all_rows,
       COUNT(*) FILTER (WHERE total > 10) AS large_invoices
FROM public.invoices;
```

`GROUP BY a, b` grupiše kombinacije vrednosti, a isti `NULL` ključevi pripadaju istoj grupi. Bez `GROUP BY`, agregatni upit nad praznim ulazom vraća jedan red: `COUNT(*)` je `0`, dok su `SUM`, `AVG`, `MIN`, `MAX` i `STRING_AGG` `NULL`. Sa `GROUP BY`, prazan ulaz ne daje nijednu grupu; postojeća grupa u kojoj su sve agregirane vrednosti `NULL` ipak ostaje u rezultatu. U PostgreSQL-u neagregirane izabrane kolone uglavnom moraju biti grupisane ili prepoznate kao funkcionalno zavisne od grupnog ključa; ne oslanjaj se na labavo SQLite ponašanje sa „bare columns“.

`STRING_AGG` preskače ulazne vrednosti `NULL`, ali zadržava prazan tekst. Redosled elemenata zadaj unutar funkcije, na primer `STRING_AGG(status, ', ' ORDER BY status)`; spoljašnji `ORDER BY` sortira rezultatne redove, ne elemente unutar stringa. `COUNT` vraća `bigint`, `AVG` celobrojnih i `numeric` vrednosti vraća `numeric`, `SUM(integer)` vraća `bigint`, a `SUM(bigint)` vraća `numeric`. U SQLAlchemy kodu sačuvaj `Decimal` za `numeric` rezultate umesto da ih bez potrebe pretvaraš u `float`.

Za redosled lekcija, detaljne razlike i odgovarajuće SQLAlchemy primere pogledaj [mapu oblasti 06](../06_postgresql_aggregate_functions/README.md).

Skupovne operacije kombinuju rezultate kompatibilnih upita:

```sql
SELECT customer_id FROM public.invoices
UNION
SELECT customer_id FROM public.customers;
```

`UNION` uklanja duplikate, `UNION ALL` ih čuva, `INTERSECT` vraća zajedničke redove, a `EXCEPT` redove levog upita kojih nema u desnom. Odgovarajući upiti moraju vratiti isti broj kompatibilnih kolona.

## 10. CTE, podupiti i prozorske funkcije

CTE (`Common Table Expression`) je imenovan rezultat dostupan samo u okviru naredne SQL naredbe:

```sql
WITH invoice_totals AS (
    SELECT customer_id, SUM(total) AS total_amount
    FROM public.invoices
    GROUP BY customer_id
)
SELECT customer_id, total_amount
FROM invoice_totals
WHERE total_amount > 100
ORDER BY total_amount DESC;
```

Podupit se može koristiti kao izvor, uslov ili skalarna vrednost. Rekurzivni CTE koristi `WITH RECURSIVE` i zahteva jasan uslov zaustavljanja.

Prozorska funkcija računa vrednost nad povezanim redovima, ali ne sabija rezultat u jednu grupu:

```sql
SELECT artist_id,
       album_id,
       title,
       ROW_NUMBER() OVER (
           PARTITION BY artist_id
           ORDER BY title, album_id
       ) AS album_number
FROM public.albums;
```

Česte funkcije su `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LAG`, `LEAD`, kao i agregati sa `OVER (...)`. `PARTITION BY` deli redove u grupe, a `ORDER BY` u okviru `OVER` određuje redosled računanja.

## 11. Tipovi, tabele i ograničenja

| Potreba                  | Uobičajen PostgreSQL tip              |
| ------------------------ | ------------------------------------- |
| Ceo broj                 | `smallint`, `integer`, `bigint`       |
| Tačna decimalna vrednost | `numeric(precision, scale)`           |
| Približan decimalni broj | `real`, `double precision`            |
| Tekst                    | `text`, `varchar(n)`                  |
| Tačno/netačno            | `boolean`                             |
| Kalendar                 | `date`                                |
| Vreme                    | `time`, `timestamp`, `timestamptz`    |
| JSON podaci              | `json`, najčešće indeksabilni `jsonb` |
| Binarni podaci           | `bytea`                               |

PostgreSQL proverava tip kolone strože od uobičajene SQLite tabele. Za vremenske trenutke razmisli o `timestamptz`; za novac izbegavaj približne floating-point tipove. Izbor tipa zavisi od pravila i opsega podataka.

```sql
CREATE TABLE example_parent (
    id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE,
    created_at timestamptz NOT NULL DEFAULT now(),
    CHECK (length(trim(name)) > 0)
);

CREATE TABLE example_child (
    id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    parent_id integer NOT NULL
        REFERENCES example_parent(id) ON DELETE RESTRICT,
    note text
);
```

`PRIMARY KEY` jedinstveno identifikuje red i podrazumeva `NOT NULL`. `FOREIGN KEY` čuva referencijalni integritet. `NOT NULL`, `UNIQUE`, `CHECK` i `DEFAULT` izražavaju pravila podataka. `CHECK` koji daje `UNKNOWN` zbog `NULL` ne odbija red, zato dodaj `NOT NULL` kada je vrednost obavezna. Za novu numeričku PK kolonu prednost daj standardnom `GENERATED ... AS IDENTITY`; `SERIAL` je stariji PostgreSQL obrazac. Identity vrednosti dolaze iz sekvence i mogu imati praznine nakon rollback-a ili neuspelog pokušaja umetanja; ID nije brojač redova niti poslovni broj dokumenta.

## 12. Dodavanje, izmena i brisanje podataka

```sql
INSERT INTO example_parent (name)
VALUES ('Sample')
RETURNING id, name;

UPDATE example_parent
SET name = 'Renamed'
WHERE id = 1
RETURNING id, name;

DELETE FROM example_parent
WHERE id = 1
RETURNING id, name;
```

Kolone navodi eksplicitno u `INSERT`-u. Bez `WHERE`, `UPDATE` menja sve redove, a `DELETE` briše sve redove. Pre izmene proveri ciljne redove pomoću istog `WHERE` uslova. `RETURNING` vraća promenjene redove bez dodatnog `SELECT`-a.

Upsert umeće red ili obrađuje sukob sa `UNIQUE`/PK ograničenjem:

```sql
INSERT INTO feature_flags (flag_name, enabled)
VALUES ('dark_mode', true)
ON CONFLICT (flag_name)
DO UPDATE SET enabled = EXCLUDED.enabled
RETURNING flag_name, enabled;
```

`flag_name` mora imati odgovarajuće jedinstveno ograničenje ili indeks. `EXCLUDED` označava vrednost iz neuspelog pokušaja umetanja. PostgreSQL upsert sintaksa je `ON CONFLICT`; ne mešaj je sa starijim ili drugim DBMS oblicima.

## 13. Transakcije i bezbedan rad

Transakcija grupiše promene koje treba potvrditi ili poništiti zajedno:

```sql
BEGIN;

UPDATE example_parent
SET name = 'Check first'
WHERE id = 1
RETURNING id, name;

-- Posle provere izaberi tačno jedan završetak:
COMMIT;
-- ili: ROLLBACK;
```

U `psql`-u je autocommit podrazumevano uključen, pa se pojedinačna naredba van eksplicitne transakcije potvrđuje zasebno. `ROLLBACK` poništava nepotvrđene izmene, ne već potvrđen `COMMIT`. Koristi `SAVEPOINT` za kontrolisanu tačku unutar transakcije. Proveri bazu i uslov pre `UPDATE`, `DELETE`, `DROP` ili `TRUNCATE`.

## 14. Pogledi, indeksi i osnovna dijagnostika

```sql
CREATE VIEW customer_invoice_totals AS
SELECT customer_id, SUM(total) AS total_amount
FROM public.invoices
GROUP BY customer_id;

CREATE INDEX invoices_customer_id_idx
ON public.invoices (customer_id);

EXPLAIN
SELECT invoice_id, total
FROM public.invoices
WHERE customer_id = 1;
```

Pogled čuva upit, ne kopiju redova. Indeks može ubrzati neke upite, ali zauzima prostor i povećava trošak upisa; planer odlučuje da li će ga koristiti. `EXPLAIN` prikazuje procenjeni plan. `EXPLAIN ANALYZE` zaista izvršava upit — nemoj ga nepromišljeno koristiti nad naredbom koja menja podatke.

## 15. Brzi pregled JSON, tekstualne pretrage i uvoza

PostgreSQL `jsonb` je binarno strukturisan JSON tip koji podržava operatore i indeksiranje:

```sql
SELECT payload -> 'customer' AS customer_object,
       payload ->> 'status' AS status_text
FROM event_log
WHERE payload @> '{"status":"paid"}'::jsonb;
```

`->` vraća JSON vrednost, `->>` tekstualnu vrednost, a `@>` proverava sadržavanje. Čuvaj relacione podatke u kolonama kada nad njima treba da važe tipovi, ključevi i česti filteri.

Osnovni Full Text Search obrazac:

```sql
SELECT to_tsvector('english', body)
       @@ plainto_tsquery('english', 'database indexing') AS matches;
```

Za lokalni CSV koristi `psql` komandu `\copy`, koja čita ili piše fajl na računaru gde radi klijent. SQL naredba `COPY` radi u kontekstu PostgreSQL servera i zahteva server-side putanju i privilegije. Pre uvoza proveri kolone, zaglavlje, format i ciljnu tabelu.

## 16. Backup, restore i održavanje — prečica

- `pg_dump` izvozi jednu PostgreSQL bazu; `pg_restore` vraća prilagođeni archive format. Plain SQL dump se obično izvršava kroz `psql -f`.
- `pg_dump -Fc -f backup.dump ...` pravi custom-format backup. `pg_restore --list backup.dump` pregleda sadržaj bez vraćanja.
- Vraćanje radi u novu, praznu ciljnu bazu dok ne proveriš komandu i odredište. Ne koristi opcije koje brišu postojeće objekte nad bazom čije podatke želiš da sačuvaš.
- `ANALYZE` osvežava statistiku planera; `VACUUM` podržava ponovno korišćenje prostora i održavanje MVCC-a. Ne pokreći administrativne komande na nepoznatoj instanci bez plana.
- PostgreSQL server upravlja fizičkim fajlovima svoje baze; nemoj ih ručno kopirati ili menjati dok server radi.

```bash
pg_dump -Fc -h /var/run/postgresql -p 5433 -d sql_learning -f backup.dump
pg_restore --list backup.dump
```

Primer izvoza stvara fajl u trenutnom direktorijumu i zato nije izvršen kao deo ove dokumentacije. Proveri da odredište ne postoji ili izaberi novo ime pre pokretanja.

## 17. Najvažnije razlike u odnosu na SQLite

| Tema           | PostgreSQL                                                           | SQLite                                                                |
| -------------- | -------------------------------------------------------------------- | --------------------------------------------------------------------- |
| Arhitektura    | Zaseban server, klaster i mrežna ili socket konekcija.               | Ugrađena biblioteka i obično lokalni fajl.                            |
| Organizacija   | Klaster → baza → šema → tabela; role kontrolišu pristup.             | Fajl baze; u konekciji su `main`, `temp` i opcione `ATTACH` baze.     |
| Promena baze   | `psql \connect` prebacuje sesiju na drugu bazu.                      | `ATTACH DATABASE` dodaje drugu bazu istoj konekciji.                  |
| Tipovi         | Strogo tipizovane kolone, `boolean`, `date`, `timestamptz`, `jsonb`. | Tip afinitet je fleksibilan; nema zasebne Boolean/date storage klase. |
| Identifikatori | Nequoted imena se prevode u mala slova; koristi `snake_case`.        | Nazivi u Chinook izvoru često su `ArtistId`, `AlbumId`.               |
| Obrasci        | `ILIKE`, `ON CONFLICT`, `RETURNING`, `GENERATED ... AS IDENTITY`.    | `GLOB`, `INTEGER PRIMARY KEY`/`rowid`, `PRAGMA`, SQLite dot-komande.  |
| Foreign keys   | Server sprovodi ograničenja.                                         | Provera zavisi od `PRAGMA foreign_keys` na svakoj konekciji.          |

Prenosivi koncepti su `SELECT`, `WHERE`, `JOIN`, `GROUP BY`, `HAVING`, ključevi, ograničenja i transakcije. Proveri sintaksu, tipove, kolacije, funkcije, `NULL` i administrativne komande kada prelaziš između sistema.

## 18. SQLAlchemy 2.0 veza

SQLAlchemy `Engine` se povezuje sa izabranim PostgreSQL serverom, portom i bazom preko drajvera; `Session` koristi tu konekciju i upravlja ORM transakcijom. `psql \connect` nije SQL i ne može se poslati preko `Session.execute()`. U aplikaciji SQL vrednosti prosleđuj parametrima, ne sastavljaj ih konkatenacijom stringova, a tajne drži van izvornog koda.

## 19. Brza kontrolna lista

1. Da li je ovo Bash terminal, `psql` prompt ili SQL editor?
2. Da li sam izabrao pravi PostgreSQL klaster i port?
3. Šta prikazuju `\conninfo`, `current_database()` i `current_user`?
4. Da li koristim pravu bazu i šemu, i da li su imena kolona u `snake_case`?
5. Da li upit može vratiti više redova zbog `JOIN`-a ili `NULL` vrednosti?
6. Pre `UPDATE`/`DELETE`/DDL: da li sam pregledao cilj i imam li transakciju ili backup koji odgovara riziku?
7. Da li je verzija servera podržala funkciju ili sintaksu koju koristim?

## 20. Projektovanje šeme: entiteti, veze i integritet

Počni od poslovnih činjenica koje treba čuvati: svaku činjenicu drži na jednom mestu, odredi primarni ključ za svaki entitet i poveži tabele stranim ključevima. Veza `1:N` čuva strani ključ na strani `N`; veza `N:M` zahteva poveznu tabelu koja obično sadrži oba strana ključa i sopstvena svojstva veze. Normalizacija smanjuje nekonzistentno ponavljanje, ali istorijske činjenice — na primer cena proizvoda u trenutku kupovine — namerno se mogu sačuvati kao snapshot kada poslovna semantika to zahteva.

```sql
CREATE TABLE customers (
    customer_id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    email text NOT NULL UNIQUE
);

CREATE TABLE orders (
    order_id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    customer_id bigint NOT NULL
        REFERENCES customers(customer_id) ON DELETE RESTRICT,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE products (
    product_id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    product_name text NOT NULL
);

CREATE TABLE order_items (
    order_id bigint NOT NULL
        REFERENCES orders(order_id) ON DELETE CASCADE,
    line_number integer NOT NULL CHECK (line_number > 0),
    product_id bigint NOT NULL
        REFERENCES products(product_id) ON DELETE RESTRICT,
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(12, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, line_number)
);
```

Izaberi `ON DELETE` ponašanje prema vlasništvu i pravilima domena: `CASCADE` briše povezane redove i zato je prikladan samo kada oni ne smeju da postoje samostalno; `RESTRICT` sprečava brisanje roditelja sa zavisnim redovima; `SET NULL` zahteva nullable FK; `NO ACTION` je podrazumevano i može se odložiti kada je constraint definisan kao `DEFERRABLE`. Ne koristi kaskadno brisanje kao zamenu za razumevanje posledica poslovnog brisanja.

## 21. Privilegije: ko može da radi sa čime

PostgreSQL privilegije se dodeljuju na različitim nivoima. Uloga mora moći da se poveže sa bazom, da koristi šemu i da izvrši traženu radnju nad tabelom; `USAGE` nad šemom sam po sebi ne daje `SELECT` nad tabelom. Aplikaciona uloga ne treba da bude vlasnik baze ili superuser.

```sql
-- Pretpostavlja da report_reader već postoji; ne izvršavaj naslepo na kursnom klasteru.
GRANT CONNECT ON DATABASE reporting TO report_reader;
GRANT USAGE ON SCHEMA reports TO report_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA reports TO report_reader;
```

Ovaj primer važi za postojeće tabele. Privilegije nad budućim tabelama podešavaju se odvojeno pomoću `ALTER DEFAULT PRIVILEGES`, i to za ulogu koja će te objekte kreirati; promena ne popravlja retroaktivno postojeće dozvole. Row-Level Security (RLS) dodaje pravila vidljivosti po redovima povrh običnih privilegija i objašnjena je u [naprednom odeljku](./postgresql_cheatsheet_senior.md#18-row-level-security-rls).

## 22. PostgreSQL obrazac: `DISTINCT ON`

`DISTINCT ON` bira prvi red iz svake grupe prema `ORDER BY` redosledu. To je PostgreSQL proširenje, korisno za „najnoviji zapis po korisniku“:

```sql
SELECT DISTINCT ON (customer_id)
       customer_id, order_id, created_at, total
FROM invoices
ORDER BY customer_id, created_at DESC, order_id DESC;
```

Izrazi u `DISTINCT ON` moraju odgovarati krajnjim levim izrazima u `ORDER BY`. Dodaj deterministički tie-breaker, ovde `order_id`, jer bez potpunog sortiranja odabrani red može biti nepredvidljiv. Za prenosivo rešenje koristi `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)` u podupitu ili CTE-u.

## 23. Brza dijagnostika grešaka

| Simptom                           | Prva provera                                                                   |
| --------------------------------- | ------------------------------------------------------------------------------ |
| `relation ... does not exist`     | Aktivna baza, `search_path`, naziv šeme i velika/mala slova navodnika.         |
| `permission denied for schema`    | `USAGE` privilegija nad šemom; pristup tabeli je zasebna privilegija.          |
| `violates unique constraint`      | Koji postojeći red zauzima ključ i da li je konflikt očekivan poslovni slučaj. |
| `violates foreign key constraint` | Da li roditeljski red postoji i da li je dozvoljeno njegovo brisanje.          |
| `invalid input syntax for type`   | Tip kolone, oblik ulaza i potreba za eksplicitnim cast-om.                     |
| `current transaction is aborted`  | Ispravi prvu grešku, pa izvrši `ROLLBACK` pre nastavka rada u toj transakciji. |

U `psql`-u `\errverbose` prikazuje detaljnije polje greške i SQLSTATE. U aplikaciji zabeleži kod i kontekst greške, rollback-uj neuspelu transakciju i ne ponavljaj automatski svaki SQL izuzetak.

## Zvanična dokumentacija

- [PostgreSQL 19 dokumentacija](https://www.postgresql.org/docs/19/index.html)
- [`psql` — opcije i meta-komande](https://www.postgresql.org/docs/19/app-psql.html)
- [SQL naredbe](https://www.postgresql.org/docs/19/sql-commands.html)
- [Upiti, spajanja, grupisanje i CTE](https://www.postgresql.org/docs/19/queries.html)
- [Tipovi podataka](https://www.postgresql.org/docs/19/datatype.html)
- [Dizajn tabela, ključevi i ograničenja](https://www.postgresql.org/docs/19/ddl.html)
- [Identity kolone](https://www.postgresql.org/docs/19/ddl-identity-columns.html)
- [Sekvence i generisanje brojeva](https://www.postgresql.org/docs/19/sql-createsequence.html)
- [Indeksi](https://www.postgresql.org/docs/19/indexes.html)
- [Planiranje i `EXPLAIN`](https://www.postgresql.org/docs/19/performance-tips.html)
- [`DISTINCT ON` i `SELECT`](https://www.postgresql.org/docs/19/sql-select.html)
- [Privilegije i dodela pristupa](https://www.postgresql.org/docs/19/ddl-priv.html)
- [SQLSTATE kodovi grešaka](https://www.postgresql.org/docs/19/errcodes-appendix.html)
- [Row-Level Security](https://www.postgresql.org/docs/19/ddl-rowsecurity.html)
- [Transakcije i konkurentnost](https://www.postgresql.org/docs/19/mvcc.html)
- [JSON tipovi i funkcije](https://www.postgresql.org/docs/19/datatype-json.html)
- [Full Text Search](https://www.postgresql.org/docs/19/textsearch.html)
- [Backup i restore](https://www.postgresql.org/docs/19/backup.html)
- [SQL osnove: od SQLite-a do PostgreSQL-a](../../sql_fundamentals_sqlite_to_postgresql/README.md)
