# 04 - Health checks i popravka baze

> U ovoj lekciji fokus je na proveri zdravlja SQLite baze i postupcima popravke u slučaju oštećenja ili narušene referentne integriteta.
> Napomena: Ova lekcija se fokusira na SQLite specifične alate i procedure, i ne pokriva sve moguće scenarije oštećenja baze u drugim DBMS-ovima.

## Cilj lekcije

Laptop može da se sruši dok je Brightwater baza otvorena.

Posle velikog uvoza strani ključevi mogu biti isključeni, pa tabela može da ostane sa redovima koji upućuju na nepostojeće roditeljske redove.

U ovoj lekciji učiš:

- razliku između `PRAGMA quick_check` i `PRAGMA integrity_check`;
- kako `PRAGMA foreign_key_check` pronalazi slomljene veze;
- zašto `PRAGMA foreign_keys = ON` ne popravi postojeće rupe;
- kako kopirati oštećen fajl pre pokušaja popravke;
- kako `.recover` napravi SQL pokušaj obnove oštećene baze;
- kako se nova recovered baza proverava posle `.recover`;
- razliku između fizičke integriteta i referentnog integriteta;
- kako popraviti load-test redove u probnoj kopiji;
- kada je `.recover` pogrešna zamena za backup;
- kako isti health check i repair raditi u SQLAlchemy 2.0;
- razliku prema PostgreSQL health i repair alatima.

Prethodna lekcija: [03 - Backup i restore baze](./03_back_up_and_restore.md).

Sledeća lekcija: [05 - Maintenance i održavanje baze](./05_maintenance.md).

Materijal je napravljen prema [transkriptu](../transcripts/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair_transcript.txt) i kursnom [SQL primeru](../07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/5%20Looking%20after%20a%20database/39_health_checks_terminal.sql).

---

## 1. Šta znači „healthy database”

Zdrava baza nije samo baza koja se može otvoriti.

Za SQLite postoje najmanje tri nivoa provere:

1. fizička integritet `.db` strukture;
2. referentni integritet stranih ključeva;
3. poslovna validnost podataka.

`PRAGMA integrity_check` i `PRAGMA quick_check` pokrivaju prvi nivo.

`PRAGMA foreign_key_check` pokriva drugi nivo.

Poslovna provera zavisi od pravila tabele i primenjene aplikacije.

Primeri poslovnih pravila:

```text
unit_price mora biti veći od nule;
order_items mora imati produkt;
porudžbine moraju biti povezane sa kupcem;
discontinued proizvod ne mora biti u novim porudžbinama;
datum porudžbine mora biti unutar dozvoljenog opsega.
```

SQLite constraint-i mogu sprečiti višegrešku pri budućim INSERT/UPDATE operacijama.

Ne mogu sami dokazati da su ranije učitani podaci ispravni.

Zato se oba nivoa moraju proveravati.

---

## 2. `PRAGMA integrity_check`

`PRAGMA integrity_check` je pun health check SQLite strukture.

Pokreće se:

```sql
PRAGMA integrity_check;
```

Ako nema pronađenih problema, rezultat je:

```text
ok
```

Provera čita page strukturu i proverava konzistentnost baza.

Može da otkrije:

- corrupt ili nečitljive page;
- redove koji izlaze van dostupnog page prostora;
- redosled rowid vrednosti koji nije ispravan;
- index i table razlike koje proverava;
- druge interne strukturne greške.

Ako ima problema, rezultat može biti više redova sa opisima greške.

Ne treba smatrati prvi rezultat jedinom istinom.

Ako postoje deseci redova problema, fokusiraj se na prvi, ali čuvaj ceo izlaz za incident report.

U Brightwater referentnoj i radnoj bazi:

```text
PRAGMA integrity_check -> ok
PRAGMA quick_check -> ok
```

To potvrđuje da su te kopije fizički čitljive u ovom SQLite CLI testu.

---

## 3. `PRAGMA quick_check`

`PRAGMA quick_check` je brža i lakša provera. Pokriva osnovnu celovitost stranica i struktura baze, ali ne proverava sve detalje kao `integrity_check`.

```sql
PRAGMA quick_check;
```

Može se pokrenuti češće, na primer pre reporta ili nakon normalnog radnog procesa.

Glavna razlika:

| Provera           | Brzina  | Obim                                                                                                                 |
| ----------------- | ------- | -------------------------------------------------------------------------------------------------------------------- |
| `quick_check`     | brža    | proverava osnovnu celovitost stranica i struktura, ali ne proverava sve index/table podudarnosti kao integrity check |
| `integrity_check` | sporija | potpuniji nivo skeniranja, uključujući proveru index/table podudarnosti                                              |

Praktična pravila:

- koristi `quick_check` često;
- koristi `integrity_check` periodično;
- koristi `integrity_check` posle srušavanja ili pogrešne bajtne kopije;
- koristi oba posle restore-a.

`quick_check = ok` ne znači da su strani ključevi validni.

`integrity_check = ok` ne znači da su strani ključevi validni.

Ova dva pojma se moraju razdvojiti od foreign key provere.

---

## 4. `PRAGMA foreign_key_check`

> `PRAGMA foreign_key_check` proverava integritet stranih ključeva u bazi. Vraća redove koji krše pravila definisana `FOREIGN KEY` ograničenjima.

Strani ključevi definišu pravilo:

```text
order_items.product_id mora postojati u products.product_id
```

`foreign_key_check` razbija taj odnos i vraća redove koji nemaju roditeljsku vrednost.

```sql
PRAGMA foreign_key_check;
```

Očekivani format je:

```text
table | rowid | parent | fkid
```

Na primer load-test baza vraća:

```text
order_items|6827|products|0
order_items|6828|products|0
order_items|6829|products|0
```

To znači:

- tabela je `order_items` u kojoj je pronađen problem sa stranim ključem
- rowid/red je 6827, 6828 i 6829 u kojima je pronađen problem sa stranim ključem
- roditelj je `products` u kojem se očekuje postojanje odgovarajućeg reda za strani ključ
- `fkid=0` označava prvi foreign-key odnos u toj tabeli koji je definisan u `CREATE TABLE` izjavi i interno indeksiran od strane SQLite-a

Za složeni ili više-FK model prikaz može imati drugi indeks. Svaki indeks odgovara redosledu definisanih foreign-key ograničenja u `CREATE TABLE` izjavi, a ne redosledu redova u tabeli.

`fkid=0` ne znači red broj 0 u tabeli.

To je identifikator foreign-key constraint-a u internom poretku.

---

### 4.1 Tabelarno korišćenje

Upit:

```sql
SELECT * FROM pragma_foreign_key_check;
```

vraća redove umesto samo CLI prikaza.

Za broj grešaka:

```sql
SELECT COUNT(*) AS foreign_key_errors
FROM pragma_foreign_key_check;
```

Za filter po tabeli:

```sql
SELECT *
FROM pragma_foreign_key_check
WHERE "table" = 'order_items';
```

Za filtriranje po roditelju:

```sql
SELECT *
FROM pragma_foreign_key_check
WHERE "parent" = 'products';
```

Ovo je posebno korisno u reportu i SQLAlchemy skripti.

---

### 4.2 Specific table pragma

Foreign key check može da se ograniči na jednu tabelu ako je sintaksa podržana:

```sql
PRAGMA foreign_key_check(order_items);
```

Najsigurnija provera je `PRAGMA foreign_key_check` bez naziva ako treba provjeriti celu bazu.

---

## 5. Zašto `foreign_keys=ON` ne popravlja postojeće podatke

---

SQLite mora da zna da li se FK pravilo primenjuje na novu DML operaciju.

Iz tog razloga postoji:

```sql
PRAGMA foreign_keys = ON;
```

To uključa enforcement:

- za buduće INSERT;
- za buduće UPDATE;
- za DELETE operacije koje narušavaju roditeljske veze.

Ne pokreće automatski retroaktivnu proveru svih postojećih redova.

Ako baza ima tri orphans u load-test-u:

```text
order_items 6827 -> product 61 missing
order_items 6828 -> product 61 missing
order_items 6829 -> product 61 missing
```

onda:

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_key_check;
```

zaista vraća iste tri greške.

Uključivanje FK pravila ne briše redove.

Ne dodaje missing product.

Ne pretvara staru pogrešnu vrednost u validnu.

Pravi fix mora da bude jedan od sledećih:

1. Dodati missing product ako 61 zaista treba da postoji u bazi i ako je poznato koja je njegova ispravna vrednost.
2. Ispraviti `product_id` na validan produkt koji zaista postoji u bazi i koji je poslovno ispravan u kontekstu tog order_item reda.

3. Ukloniti ili arhivirati **bad/missing** `order_item` red koji narušava `foreign key` pravilo ako nije moguće dodati odgovarajući roditeljski red ili ispraviti `product_id`.

4. Vratiti originalnu validnu backup bazu ako je load bio pogrešan i ako nije moguće ispraviti postojeće redove na poslovno ispravan način.

Koja odluka je poslovna odluka zavisi i od konteksta. Na primer, u nekim slučajevima može biti prihvatljivo ukloniti redove sa missing FK, dok u drugim slučajevima to može biti neprihvatljivo i potrebno je dodati odgovarajuće roditeljske redove ili ispraviti `product_id`.

`SQLite` ne može sam da zna koji proizvod je bio isti niti koja je ispravna vrednost za taj proizvod. Zato je neophodno da korisnik ili aplikacija donese poslovnu odluku o tome kako će se rešiti problematični redovi.

U lekciji se koristi prečica:

```sql
DELETE FROM order_items
WHERE product_id = 61
  AND NOT EXISTS (
      SELECT 1
      FROM products
      WHERE product_id = 61
  );
```

To je prva vežba. U realnom scenariju, pre nego što se odluči na brisanje redova, potrebno je analizirati poreklo podataka i poslovni kontekst kako bi se donela ispravna odluka.

U produkciji se prvo određuje da li su redovi izvezeni iz pogrešnog source-a. Tek nakon što se utvrdi poreklo i validnost podataka, donosi se odluka da li će se redovi sa missing FK ukloniti, ispraviti ili će se dodati odgovarajući roditeljski redovi.

---

## 6. Load-test primer

---

Kursna baza:

```text
07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db
```

Sadrži namerno slomljene strane ključeve kako bi se demonstrirale tehnike provere integriteta i popravke podataka.

Otvorite je u SQLite3 konzoli koristeći readonly režim:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db
```

Zatim:

```sql
PRAGMA integrity_check;
PRAGMA quick_check;
PRAGMA foreign_key_check;
```

Verifikovani rezultati:

```text
integrity_check -> ok
quick_check     -> ok
foreign errors  -> 3
order_items     -> 6829 redova
product 61      -> 0 redova u products
```

Tri problematična reda su:

```text
6827
6828
6829
```

Sa rednim podacima:

```sql
SELECT
    oi.order_id,
    oi.line_no,
    oi.product_id,
    oi.quantity
FROM order_items AS oi
WHERE oi.product_id = 61
ORDER BY oi.order_id, oi.line_no;
```

Rezultat je:

```text
13405 | 9 | 61 | 1
13409 | 9 | 61 | 1
13411 | 9 | 61 | 1
```

Ovo je `foreign_key_check` problem, a ne **corrupted** (oštećena) `.db` fizička greška.

Uključivanje `foreign_keys` pomoću `PRAGMA foreign_keys = ON` ne menja činjenicu da problematični redovi i dalje postoje u tabeli `order_items`.

---

## 7. Popravka u probnoj kopiji

---

Ne menjaj kursni `brightwater_load_test.db`.

Napravi probnu kopiju:

```bash
cp \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_load_test_repair.db
```

Otvorite kopiju:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_load_test_repair.db
```

Najpre pokušajte:

```sql
PRAGMA foreign_keys = ON;
BEGIN;

DELETE FROM order_items
WHERE product_id = 61
  AND NOT EXISTS (
      SELECT 1
      FROM products
      WHERE product_id = 61
  );

COMMIT;

PRAGMA foreign_key_check;
```

Posle delete-a:

```text
foreign_key_check -> nula redova
order_items count  -> 6826
integrity_check    -> ok
```

Za transakcijski bezbedniji rad najpre potvrdi:

```sql
SELECT COUNT(*)
FROM order_items
WHERE product_id = 61;
```

Nakon toga koristi transakciju.

Ako se nešto pokaže pogrešno:

```sql
ROLLBACK;
```

ne potvrđuje izmene.

---

### 7.1 Alternativa dodavanja missing product

Ako product 61 ne postoji u tabeli `products`:

```sql
INSERT INTO products (...)
VALUES (...);
```

Ne izmišljaj `SKU` (eng. Stock Keeping Unit, unikatni identifikator proizvoda), `name`, `price`, `category` i `supplier`. Uvek koristi validne podatke iz `master source`-a. Ako koristimo pogrešne podatke, tabela dobija novi proizvod sa lažnim informacijama. Zato je važno uvek proveriti i koristiti ispravne vrednosti iz pouzdanog izvora.

---

## 8. Deliberately damaged baza

---

Kursna damaged baza je:

```text
07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db
```

Ona vraća mnogo structure grešaka.

Primeri poruka su:

```text
Offset 61729 out of range
Rowid 108 out of order
Tree 10 page 41 cell 83
```

Prva provera:

```sql
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db
```

```sql
PRAGMA integrity_check;
```

Ovaj upit nije bezbedno dizajnirani SQL repair.

On prikazuje oštećenje.

Ne pokreće `.recover`.

Ne kopira fajl.

Ne menja databazu.

---

## 9. Prvi korak posle integrity greške

---

Prvi korak je kopiranje samo damaged fajla u izolovan folder:

```bash
mkdir -p \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04

cp \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_damaged_copy.db
```

Ne radi dalje nad:

- originalnom damaged bazom;
- live bazom;
- backup-om koji je validan;
- radnom kopijom koja se koristi u aplikaciji.

Ako treba ponovo napraviti kopiju:

```bash
cp --reflink=auto
```

nije zamena za `cp` ako se sistemski FS ne podržava.

Najsigurnije je običan `cp` u izolovan folder.

Nakon kopiranja, oštećena kopija ostaje read-only kandidat za `.recover`.

---

## 10. `.recover`

---

`.recover` pokušava da čita stranice koje može da razume i da napravi SQL script.

Pokreće se iz CLI:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_damaged_copy.db \
  ".recover" \
  > fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/recovered.sql
```

Ili u SQLite promptu:

```sql
.recover
```

Prvi oblik preusmerava SQL rezultujući izlaz u fajl.

Drugi oblik prikazuje rezultat u terminalu i ne pravi automatski odvojenu bazu.

Napravi novu recover bazu:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_recovered.db
```

Zatim:

```sql
.bail on
.read fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/recovered.sql

PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Napomena: `.recover` output može uključivati CLI ili recovery pragme.

Ako se isti SQL replayuje iz Python `executescript()`, CLI dot-linije treba filtrirati ili koristiti CLI za replay.

Najsigurnije je `.recover` i `.read` iz SQLite CLI.

### 10.1 Šta `.recover` može da spasi

---

`.recover` može da:

- pronalazi CREATE strukture;
- pronalazi još čitljive redove;
- snima dostupne podatke u SQL dump;
- pomaže da se stvori nova baza sa tim podacima.

Ne garantuje:

- da su svi redovi vraćeni;
- da su svi FK redovi validni;
- da su redovi redosledom isti;
- da su oštećeni indeksi identični;
- da su recentne WAL changes u bazu.

### 10.2 Recovered test iz kursa

---

Proverili smo da nova kursna recovered baza može imati:

```text
PRAGMA integrity_check -> ok
stores                  -> 6
employees               -> 41
categories              -> 14
suppliers               -> 6
products                -> 60
customers               -> 500
orders                  -> 3250
order_items             -> 6826
foreign_key_check       -> 321 redova
```

Ovo je važan rubni slučaj:

```text
integrity_check = ok
foreign_key_check = 321 broken links
```

Struktura je fizički čitljiva, ali recovered sadržaj i dalje može biti referentno neispravan.

Na primer, 321 red u `order_items` može upućivati na nepostojeće `orders`.

To se ne popravlja samo `PRAGMA integrity_check`.

Posle recover-a treba:

1. proveriti integrity;
2. pokrenuti foreign_key_check;
3. uporediti sve table count sa poslednjom dobrim backup bazom;
4. odrediti koje redove treba izvesti ili ponovo učitati;
5. fixovati ili potvrditi FK rupe;
6. napraviti novi čist backup recovered baze.

Ako recovered baze nema dovoljno podataka, restore sa poslednjeg validnog backup-a može biti bolji od daljeg `.recover` rada.

---

## 11. Važnost backup-a

---

`.recover` nije backup plan.

Backup plan:

- rešava poznatu poslednju validnu tačku;
- ima integrity i foreign key test;
- čuva starije verzije;
- može se restore-ovati u novu bazu;
- vraća podatke brže i pouzdanije od rescue procesa.

`.recover` je odgovor kada:

- nema validnog backup-a;
- backup je nedostupan;
- treba spasiti što više redova;
- oštećena baza je jedina kopija.

Restore validnog backup-a je obično bolji od `.recover`.

Ne treba premeštati recovered rezultat u live bazu dok se ne potvrdi.

---

## 12. Šta ne radi `VACUUM`

---

Health lekcija ne sme da poistoveti:

```text
VACUUM
```

sa:

```text
repair
```

`VACUUM` kompaktuje i reorganizuje fizičke stranice.

Ne rešava logički FKey problem.

Ne vraća izgubljene redove.

Ne popravlja corrupt .db ako se engine ne može čitati.

Na oštećenom fajlu može da završi greškom.

Ako su foreign keys isključeni i postoje orphan redovi:

```sql
VACUUM;
```

ne uklanja orphan redove.

Koristi se tek posle integrity i referentne provere.

Ne pokreći `VACUUM` kao prvi odgovor na damaged file.

---

## 13. SQLAlchemy 2.0 health i repair pristup

---

SQLAlchemy može da pokrene:

```python
session.execute(text("PRAGMA quick_check")).fetchall()
session.execute(text("PRAGMA integrity_check")).fetchall()
session.execute(text("PRAGMA foreign_key_check")).fetchall()
```

Primer:

```python
quick = session.execute(
    text("PRAGMA quick_check")
).scalars().all()

integrity = session.execute(
    text("PRAGMA integrity_check")
).scalars().all()

fk_errors = session.execute(
    text("""
        SELECT *
        FROM pragma_foreign_key_check
        """)
).mappings().all()
```

Za broj grešaka:

```python
fk_count = session.execute(
    text("""
        SELECT COUNT(*) AS fk_count
        FROM pragma_foreign_key_check
        """)
).scalar_one()
```

Za `foreign_keys=ON`:

```python
connection.exec_driver_sql("PRAGMA foreign_keys=ON")
```

Nakon toga možeš ponovo pokrenuti FK check.

Ne znači da su staroredujeve rupe uklonjene.

Za load-test kopiju Python koristi:

```python
repair.execute("PRAGMA foreign_keys=ON")
repair.execute("BEGIN")
repair.execute("""
    DELETE FROM order_items
    WHERE product_id = :product_id
      AND NOT EXISTS (
          SELECT 1
          FROM products
          WHERE product_id = :product_id
      )
""", {"product_id": 61})
repair.commit()
```

Za `.recover` Python može da pozove sqlite3 CLI sa argumentima:

```python
subprocess.run(
    ["sqlite3", str(damaged_copy), ".recover"],
    stdout=PIPE,
    stderr=PIPE,
    text=True,
    check=False,
)
```

Zatim se output čuva u fajl ili se replayuje kroz CLI.

Najsigurnije je replay u novoj bazi pomoću `.read`, jer `.recover` output može da sadrži SQLite CLI dot-komande.

Kompletna skripta:

- [SQLAlchemy health i repair primer 12/04](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.py)

---

## 14. Razlike prema PostgreSQL-u

---

Osnovni cilj je isti:

- proveriti page i strukturalni integritet;
- proveriti referentne ključeve;
- napraviti damage recovery;
- koristiti validan backup ako je dostupn.

Glavne razlike:

| Pojam                 | SQLite                      | PostgreSQL                                                                   |
| --------------------- | --------------------------- | ---------------------------------------------------------------------------- |
| Brza lokalna provera  | `PRAGMA quick_check`        | SQL/monitoring plus server checks, `pg_checksums` u okruženju                |
| Puna provera          | `PRAGMA integrity_check`    | server logs, `pg_amcheck`, replica checks, backup restore                    |
| Foreign key check     | `PRAGMA foreign_key_check`  | constraints enforced in server, `NOT VALID` checks, `CONSTRAINTS` validation |
| Referential fix       | ručni DELETE/UPDATE         | migration, FK validation, `NOT VALID` and `VALIDATE CONSTRAINT`              |
| Damaged file recovery | `.recover` i novi backup    | `pg_rewind`, PITR, base backup, WAL replay                                   |
| Point-in-time         | nije identičan SQLite model | PostgreSQL PITR                                                              |

PostgreSQL nema isti embedded `.db` page resurs.

Server ima WAL i replication modele koji mogu dati drugi recovery put.

Pa ipak `integrity_check` i `foreign_key_check` ideja ostaje:

```text
file health != foreign key health != business data health
```

---

## 15. Rubni slučajevi

---

### 15.1 `integrity_check` vraća prvi red greške

---

Ne prepisuj damaged fajl.

Sačuvaj output.

Zatvori sve aplikacione konekcije.

Napravi kopiju.

Proveri poslednji validan backup.

Tada odluči:

- restore;
- recover;
- ili kombinacija restore i re-import missing data.

### 15.2 Quick check je OK

---

To ne potvrđuje tuđe indexe.

U periodičnom monitoringu:

```sql
PRAGMA quick_check;
```

je brz, ali periodično ide:

```sql
PRAGMA integrity_check;
```

### 15.3 Foreign key check je prazan

---

To znači da nema pronađenih opservisanih FK prekršaja u trenutnom skupu.

Ne znači da aplikacioni podaci imaju ispravne business vrednosti.

### 15.4 Foreign key check vraća redove

---

Ne uključi samo foreign key.

Trebaju:

- business odluka;
- transakcija;
- backup pre izmene;
- ponovna foreign-key i integrity provera.

### 15.5 `.recover` vraća bazu sa integrity ok

---

To ne znači da je recovered baza kompletna.

Uporedite:

- broj redova;
- posljednji datum;
- sumu;
- stranog ključ;
- referentne brojeve.

### 15.6 `.recover` ne završava

---

Ne pokreni ga ponovo nad originalom.

Sačuvaj izlaz i poslednji poznati backup.

Proceni koje podatke treba vratiti iz druge kopije.

---

## 16. Vežbe

---

### Vežba 1: Live baze health

---

Otvorite radnu Brightwater bazu:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Pokrenite:

```sql
PRAGMA quick_check;
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Očekivani rezultati:

```text
quick_check = ok
integrity_check = ok
foreign_key_check = nula redova
```

### Vežba 2: Load-test FK check

---

Otvorite:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db
```

Pokrenite:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA foreign_keys = ON;
PRAGMA foreign_key_check;
```

Zapiši tri orphana:

```text
6827
6828
6829
```

Zašto foreign_keys ON ne uklanja te redove?

### Vežba 3: Probna FK popravka

---

Kopirajte load-test u probni folder i otvori kopiju:

```bash
cp \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_load_test_repair.db
```

U kopiji pokrenite:

```sql
PRAGMA foreign_keys = ON;
BEGIN;

DELETE FROM order_items
WHERE product_id = 61
  AND NOT EXISTS (
      SELECT 1
      FROM products
      WHERE product_id = 61
  );

COMMIT;

PRAGMA foreign_key_check;
PRAGMA integrity_check;

SELECT COUNT(*) FROM order_items;
```

Očekivano:

```text
foreign_key_check = nula redova
integrity_check = ok
order_items = 6826
```

### Vežba 4: Damaged check

---

Otvorite damaged bazu samo read-only:

```bash
sqlite3 -readonly \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db
```

Pokrenite:

```sql
PRAGMA integrity_check;
```

Zapiši da li je bilo grešaka.

Ne pokreći update nad originalom.

### Vežba 5: Recover probne kopije

---

Kopiraj damaged bazu i pokreni `.recover`:

```bash
mkdir -p \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04

cp \
  fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_damaged_copy.db

sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_damaged_copy.db \
  ".recover" \
  > fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/recovered.sql
```

Napravi novu bazu i učitaj SQL:

```bash
sqlite3 \
  fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/brightwater_recovered.db
```

```sql
.bail on
.read fast-api-course-my-work/sqlite_for_beginners/playground/health_repair/12_04/recovered.sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Šta se desilo sa integrity checkom?

Koliko je redova u:

```text
orders
order_items
customers
products
```

### Vežba 6: SQL i SQLAlchemy

---

Pokreni:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.sql
```

Pokreni SQLAlchemy skriptu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.py
```

Uporedite:

- live health;
- load-test FK rupe;
- probnu popravku;
- recovered integrity i FK rezultat.

Rešenja i skripte:

- [SQL health i repair vežba](../playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.sql)
- [CLI health checks](../playground/cli/14_health_checks.txt)
- [CLI recover damaged](../playground/cli/15_recover_damaged.txt)
- [SQLAlchemy health i repair](../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.py)

---

## 17. Samoprovjera

---

Odgovori bez gledanja rešenja:

1. Šta proverava `PRAGMA integrity_check`?
2. Šta proverava `PRAGMA quick_check` i kako je brži od integrity_check-a?
3. Šta proverava `PRAGMA foreign_key_check`?
4. Zašto `integrity_check = ok` ne garantuje da su FK validni?
5. Zašto `foreign_keys=ON` ne uklanja postojeće orphan redove?
6. Šta znači 6827/6828/6829 u load-test bazi?
7. Koja su tri načina popravke missing product FK problema?
8. Kako se pravi copy damaged baze?
9. Šta radi `.recover`?
10. Koje podatke `.recover` ne garantuje?
11. Može li recovered baza imati integrity_check=ok i foreign_key_check greške?
12. Zašto `.recover` nije backup plan?
13. Zašto restore validnog backup-a može biti bolji od recover-a?
14. Zašto `VACUUM` nije repair?
15. Kako se SQLAlchemy pokreće nad PRAGMA health checkovima?
16. Kako se isti zadatak razlikuje u PostgreSQL-u?

Ako možeš da objasniš poslednja tri pitanja i pokažeš razliku između integrity i foreign key health, prelazak na lekciju 12/05 je spreman.
