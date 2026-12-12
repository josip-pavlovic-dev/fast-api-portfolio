# 04 — `UPSERT` pomoću `INSERT ... ON CONFLICT`

## Cilj lekcije

Blagajna šalje dopunu poklon-kartice; kod kartice može već postojati ili može biti nov. Običan `INSERT` odbija ponovljen jedinstveni kod, dok aplikacioni obrazac „prvo `SELECT`, zatim `INSERT` ili `UPDATE`“ može imati trku između dva upita. PostgreSQL `INSERT ... ON CONFLICT` rešava taj slučaj u jednoj DML naredbi: pri konfliktu može da izmeni postojeći red, da ga ignoriše ili, na PostgreSQL 19 serveru, da ga vrati bez izmene.

SQLite polazna tačka je [lekcija 04](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md), njen [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step_transcript.txt) i kursni [SQL primer](../../sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.sql). Osnovni `DO UPDATE` i `DO NOTHING` obrasci postoje u oba sistema; `DO SELECT` je dodatna PostgreSQL 19 mogućnost i nije SQLite sintaksa.

## 1. Šta znači `UPSERT`

**UPSERT** je uobičajen naziv za postupak koji pokušava `INSERT`, a zatim pri određenom jedinstvenom konfliktu bira alternativnu akciju. To nije zasebna PostgreSQL naredba; zapisuje se kao `INSERT` sa `ON CONFLICT` klauzulom.

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 30.00
FROM lesson04_customers AS customer
WHERE customer.email = 'alex@example.test'
ON CONFLICT (code)
DO UPDATE SET balance = lesson04_gift_cards.balance + EXCLUDED.balance;
```

Ako kod ne postoji, PostgreSQL umeće novi red. Ako kod već postoji i odgovara konfliktnoj meti, pokreće se izabrana grana `DO UPDATE`, `DO NOTHING` ili — na PostgreSQL 19 — `DO SELECT`. Ostala ograničenja i dalje važe; `ON CONFLICT` nije opšte „progutaj svaku grešku“ dugme.

```mermaid
flowchart TD
    I["INSERT predloženog reda"] --> U{"Da li postoji konflikt na izabranoj UNIQUE/PK meti?"}
    U -->|"ne"| N["umetni novi red"]
    U -->|"da"| A{"Konfliktna akcija"}
    A -->|"DO UPDATE"| D["izmeni postojeći red"]
    A -->|"DO NOTHING"| G["preskoči konfliktni red"]
    A -->|"DO SELECT — PostgreSQL 19"| S["vrati postojeći red bez izmene"]
    N --> R["RETURNING rezultat"]
    D --> R
    G --> R
    S --> R
```

## 2. Zašto ne raditi `SELECT`, pa `INSERT` ili `UPDATE`

Na prvi pogled aplikacija može da proveri kod, a zatim odluči šta da radi:

```text
SELECT da li code postoji
    -> ako postoji: UPDATE
    -> ako ne postoji: INSERT
```

Problem je što su to odvojene naredbe. Između `SELECT` i narednog upisa druga konekcija može da doda isti kod ili da promeni ciljni red; zato aplikacija mora dodatno da se bavi transakcijom, zaključavanjem i ponavljanjem pokušaja. `ON CONFLICT` vezuje odluku za stvarno ograničenje jedinstvenosti na serveru i obrađuje upis u jednoj naredbi.

Za običan insert-or-update PostgreSQL obezbeđuje atomsku odluku između umetanja i izabrane konfliktne akcije, pod uslovom da konflikt odgovara ciljnom jedinstvenom indeksu ili ograničenju. To ne znači da je cela poslovna operacija automatski potvrđena: transakcija i dalje može biti poništena, a greške iz drugih ograničenja i dalje moraju biti obrađene.

## 3. Konfliktna meta mora da odgovara jedinstvenosti

`ON CONFLICT` mora da se osloni na pravilo koje zaista sprečava duplikate. U ovoj vežbi `code` je jedinstven:

```sql
CONSTRAINT uq_lesson04_gift_cards_code UNIQUE (code)
```

Zato je odgovarajuća konfliktna meta:

```sql
ON CONFLICT (code)
```

Možeš navesti kolonu ili kolone koje odgovaraju jedinstvenom indeksu/ograničenju, ili imenovano ograničenje:

```sql
ON CONFLICT ON CONSTRAINT uq_lesson04_gift_cards_code
```

Ako je jedinstven samo par `(customer_id, code)`, konfliktna meta mora predstavljati taj par, a ne samo `code`. Bez odgovarajuće jedinstvenosti PostgreSQL nema pravilo koje određuje kada je red konfliktan i prijaviće grešku za konfliktni cilj.

`ON CONFLICT (code)` ne pretvara druge greške u alternativnu akciju. Neispravan strani ključ, `NOT NULL` greška ili `CHECK` koji odbija saldo i dalje završavaju naredbu greškom. Za ovu lekciju cilj konflikta je jedinstveni kod, a ograničenja za kupca, saldo i obavezne vrednosti nastavljaju da štite tabelu.

## 4. Priprema bezbedne PostgreSQL vežbe

Vežba koristi samo bazu `sql_learning` na PostgreSQL 19 serveru, port `5433`, i sesijske privremene tabele `lesson04_customers` i `lesson04_gift_cards`. Ne koristi Brightwater, Chinook ili bazu aplikacije. Identifikatori se generišu pomoću PostgreSQL `IDENTITY`, saldo se čuva kao `numeric(12,2)`, a kolone `status` i `issued_on` pomažu da se vidi šta ostaje neizmenjeno pri upsert-u.

Umetanje početnih kartica u skripti koristi kupce pronađene po jedinstvenom email-u, pa ne zavisi od fiksnih ID-jeva sekvence. Celokupna provera ciljne baze, privremene šeme i PostgreSQL verzije nalazi se u [SQL vežbi](../sql/10_building_and_changing_data_UPDATED/04_postgresql_upsert_insert_or_update.sql). Za SQLAlchemy postoji zaseban [PostgreSQL primer](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/04_upsert_insert_or_update.py).

## 5. `DO UPDATE`: izmeni postojeći red

Najčešći obrazac za dopunu salda sabira trenutno stanje sa vrednošću iz predloženog reda:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 30.00
FROM lesson04_customers AS customer
WHERE customer.email = 'alex@example.test'
ON CONFLICT (code)
DO UPDATE SET
    balance = lesson04_gift_cards.balance + EXCLUDED.balance
RETURNING code, balance;
```

U izrazu `lesson04_gift_cards.balance` je trenutni saldo reda koji je već u tabeli. `EXCLUDED` označava predloženi red koji je pokušao da bude umetnut, pa je `EXCLUDED.balance` ovde dopuna od `30.00`. Ako postojeća kartica ima saldo nula, rezultat je `30.00`; ako ne postoji, umeće se novi red sa saldom `30.00`.

`EXCLUDED` nije tabela koja sadrži sve postojeće redove. To je posebna referenca na vrednosti predložene za `INSERT`; nazivi kolona iza nje moraju postojati u ciljnoj tabeli. PostgreSQL prihvata i pisanje velikim ili malim slovima, ali se u ovom kursu koristi standardni oblik `EXCLUDED`.

### 5.1 Dopuna nasuprot zameni

Razlikuj sabiranje nove vrednosti sa saldom koji je već sačuvan od postavljanja tačne nove vrednosti:

```sql
-- Dopuna: postojeći saldo plus predložena dopuna.
DO UPDATE SET balance =
    lesson04_gift_cards.balance + EXCLUDED.balance
```

```sql
-- Zamena: novi saldo postaje tačno predložena vrednost.
DO UPDATE SET balance = EXCLUDED.balance
```

Za pitanje „dodaj još 30“ koristi sabiranje; za pitanje „postavi saldo na tačno 40“ koristi zamenu. Drugi obrazac je idempotentan za isti konačni iznos: ponavljanje upita i dalje postavlja isti saldo. Prvi obrazac je događaj-delta: ako se ista dopuna ponovi posle neizvesnog mrežnog odgovora, saldo se može povećati dvaput; sistem koji prima ponovljive platne događaje obično treba zaseban jedinstveni ID događaja i transakcionu proveru duplikata.

### 5.2 Menjaj samo kolone koje poslovno pravilo traži

Deo posle `DO UPDATE SET` određuje koje se kolone menjaju. U ovoj vežbi menjamo samo `balance`; `customer_id`, `status`, `issued_on` i `card_id` ostaju vrednosti postojećeg reda. To sprečava da obična dopuna slučajno promeni vlasnika ili datum prvog izdavanja kartice.

Ako treba postaviti više kolona, navedi ih izričito:

```sql
DO UPDATE SET
    balance = EXCLUDED.balance,
    status = EXCLUDED.status
```

Nemoj dodavati kolonu u `SET` samo zato što je prisutna u predloženom redu. Promena vlasnika ili statusa može imati drugačiju poslovnu semantiku od promene salda.

### 5.3 Uslovna `DO UPDATE`

`WHERE` posle `SET` uslovljava izmene konfliktног reda, a ne pokušaj umetanja:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0002', 40.00
FROM lesson04_customers AS customer
WHERE customer.email = 'abigail@example.test'
ON CONFLICT (code)
DO UPDATE SET balance = EXCLUDED.balance
WHERE lesson04_gift_cards.balance IS DISTINCT FROM EXCLUDED.balance
RETURNING code, balance;
```

Ako saldo već iznosi `40.00`, uslov je netačan, postojeći red se ne ažurira i taj red ne stiže do `RETURNING` rezultata. U PostgreSQL-u konfliktni red može i dalje biti zaključan dok se odluka obrađuje, ali nema promene kada `WHERE` ne dozvoli `UPDATE`. Ovaj obrazac je koristan kada želiš da izbegneš bespotrebno ažuriranje nepromenjenih vrednosti, ali prazan rezultat tada znači i „konflikt je postojao, uslov za ažuriranje nije prošao“.

## 6. `DO NOTHING`: preskoči konflikt

Ako je cilj da duplikat ne izazove grešku i da postojeći red ostane potpuno netaknut:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 30.00
FROM lesson04_customers AS customer
WHERE customer.email = 'abigail@example.test'
ON CONFLICT (code)
DO NOTHING
RETURNING card_id, code, balance;
```

Ako `BW-GC-0004` već postoji, `DO NOTHING` ne menja ni saldo, ni vlasnika, ni status, ni datum. Sve vrednosti iz predloženog reda se odbacuju za taj konfliktni unos. Ako kod ne postoji, `INSERT` ga normalno dodaje i `RETURNING` vraća novi red.

Kada postoji konflikt, `DO NOTHING ... RETURNING` ne vraća postojeći red, jer nijedan red nije umetnut niti ažuriran. Prazan rezultat zato može biti očekivani ishod, a ne greška. Ako želiš da vidiš konačni saldo posle `DO NOTHING`, uradi poseban `SELECT`; za PostgreSQL 19 postoji i `DO SELECT` koji opisujemo u sledećem odeljku.

## 7. PostgreSQL 19 `DO SELECT`: vrati postojeći red

PostgreSQL 19 podržava konfliktnu akciju `DO SELECT`: kod koji ne postoji se umeće, a kada postoji konflikt na izabranoj meti vraća se postojeći red bez ažuriranja. To je PostgreSQL proširenje, a ne deo SQLite lekcije:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 99.00
FROM lesson04_customers AS customer
WHERE customer.email = 'abigail@example.test'
ON CONFLICT (code)
DO SELECT
RETURNING card_id, code, customer_id, balance, status, issued_on;
```

Ako `BW-GC-0004` već postoji sa saldom `30.00`, rezultat prikazuje postojeći saldo `30.00`; predloženi `99.00` nije upisan. Ako kod ne postoji, red se umetne i bude vraćen. U ovom smislu `DO SELECT` objedinjuje „insert-or-get“ tok, dok `DO NOTHING` samo preskoči konflikt i ostavi aplikaciji da naknadno pročita red.

`DO SELECT` može opcionalno da traži i redno zaključavanje kao što su `FOR UPDATE` ili `FOR KEY SHARE`. Zaključavanje je važno kada će naredna operacija zavisiti od pročitanog reda; ono nije zamena za razumevanje opsega transakcije i ne treba ga dodavati rutinski.

U PostgreSQL `RETURNING` izrazu dostupni su i `OLD` i `NEW`. Pri konfliktnoj `DO SELECT` grani oba opisuju postojeći red, jer nije bilo izmene; pri novom insertu `OLD` je `NULL`, a `NEW` je umetnuti red. Primer lokalno proveren na PostgreSQL 19:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 99.00
FROM lesson04_customers AS customer
WHERE customer.email = 'abigail@example.test'
ON CONFLICT (code)
DO SELECT
RETURNING
    OLD.balance AS old_balance,
    NEW.balance AS returned_balance;
```

Na PostgreSQL serveru koji ne podržava `DO SELECT`, koristi `DO NOTHING` pa odvojeni `SELECT`, ili proveri da li je `ON CONFLICT DO UPDATE` zaista odgovarajuće poslovno pravilo. Ova vežba proverava da je ciljna sesija PostgreSQL 19 pre izvršavanja sintakse `DO SELECT`.

## 8. `RETURNING` i konačan ishod

`RETURNING` vraća rezultat akcije koja se zaista dogodila:

| Ishod                                | Šta `RETURNING` vraća                                  |
| ------------------------------------ | ------------------------------------------------------ |
| Novi kod, insert uspe                | novoumetnuti red (`NEW`)                               |
| Konflikt i `DO UPDATE`               | izmenjeni red; `OLD` je prethodno, a `NEW` novo stanje |
| Konflikt i `DO NOTHING`              | nema vraćenog konfliktnog reda                         |
| Konflikt i PostgreSQL 19 `DO SELECT` | postojeći red, bez izmene                              |
| `DO UPDATE WHERE` uslov je netačan   | nema vraćenog reda jer `UPDATE` nije izvršen           |

`RETURNING` ne potvrđuje transakciju. Ako je naredba izvršena unutar otvorenog `BEGIN` bloka i posle nje sledi `ROLLBACK`, vraćena vrednost je bila rezultat privremene izmene i ta izmena se poništava. Aplikacija treba da potvrdi transakciju pre nego što izmeni predstavi kao trajno uspešnu.

Za PostgreSQL 19 možeš iskoristiti `OLD`/`NEW` da prepoznaš i prikažeš šta se desilo:

```sql
INSERT INTO lesson04_gift_cards (customer_id, code, balance)
SELECT customer.customer_id, 'BW-GC-0004', 30.00
FROM lesson04_customers AS customer
WHERE customer.email = 'alex@example.test'
ON CONFLICT (code)
DO UPDATE SET
    balance = lesson04_gift_cards.balance + EXCLUDED.balance
RETURNING
    OLD.card_id AS previous_card_id,
    NEW.card_id AS result_card_id,
    OLD.balance AS balance_before,
    NEW.balance AS balance_after;
```

Kod novog reda `OLD` vrednosti su `NULL`; kod konfliktnog `DO UPDATE` reda `OLD` opisuje sačuvane vrednosti pre izmene, a `NEW` konačne vrednosti posle nje. Ne pretpostavljaj redosled izlaza ako jedna naredba obrađuje više predloženih redova; za sortirani izveštaj koristi poseban upit sa `ORDER BY`.

## 9. Ostala ograničenja i rubni slučajevi

`ON CONFLICT` obrađuje konflikt na navedenom primarnom ili jedinstvenom cilju. Ako `balance` krši `CHECK`, `customer_id` ne upućuje na kupca ili nedostaje obavezna vrednost, PostgreSQL i dalje prijavljuje odgovarajuću grešku. Negativna vrednost ne postaje automatski bezbedna samo zato što se upis zove UPSERT.

Višeredni `INSERT ... ON CONFLICT DO UPDATE` ne može više puta da ažurira isti postojeći red u jednoj naredbi. Ako predloženi skup sadrži više redova sa istim konfliktnim kodom, PostgreSQL može prijaviti `cardinality_violation`; pre UPSERT-a grupiši ili ukloni duplikate iz ulaznog skupa prema jasnom poslovnom pravilu.

Izbegavaj da jedan konfliktni cilj prikriva konflikt na drugom jedinstvenom pravilu. Na primer, `ON CONFLICT (code)` rešava ponovljen `code`, ali ne i duplirani email kupca u drugoj tabeli. Izbor cilja je deo namere upita i treba da se poklapa sa jedinstvenim pravilom koje predstavlja poslovni identitet reda.

## 10. Zašto `INSERT OR REPLACE` nije zamena

SQLite ima stariju `INSERT OR REPLACE` sintaksu, ali ona nije ekvivalentna ažuriranju jednog polja. Pri jedinstvenom konfliktu može obrisati postojeći red i umetnuti drugi; tada se mogu izgubiti kolone koje novi unos nije naveo, promeniti vrednosti iz `DEFAULT`-a i pokrenuti posledice stranih ključeva ili trigger-a.

PostgreSQL nema SQLite `INSERT OR REPLACE` oblik. Kada poslovno pravilo kaže „pri istom kodu promeni saldo, ali sačuvaj vlasnika i datum“, napiši:

```sql
ON CONFLICT (code)
DO UPDATE SET balance = EXCLUDED.balance
```

Izričita `DO UPDATE SET` lista čini vidljivim koje se kolone menjaju i ne predstavlja brisanje pa ponovno kreiranje reda.

## 11. SQLAlchemy 2.0 sa PostgreSQL-om

PostgreSQL `ON CONFLICT` metode pripadaju PostgreSQL dijalektnoj verziji `insert()` konstruktora, a ne generičkom `sqlalchemy.insert()`:

```python
from sqlalchemy.dialects.postgresql import insert as pg_insert
```

Za dopunu koristi isti insert izraz da bi `excluded` sigurno referencirao baš vrednosti koje su predložene za taj upsert:

```python
top_up = pg_insert(GiftCard).values(
    customer_id=customer_id,
    code="BW-GC-0004",
    balance=Decimal("30.00"),
)

top_up = top_up.on_conflict_do_update(
    index_elements=[GiftCard.code],
    set_={"balance": GiftCard.balance + top_up.excluded.balance},
).returning(GiftCard.card_id, GiftCard.code, GiftCard.balance)

result = session.execute(top_up).one()
```

`index_elements` navodi konfliktnu metu; `set_` navodi kolone koje treba promeniti; `top_up.excluded.balance` je predložena vrednost, dok je `GiftCard.balance` vrednost konfliktnog reda. Za `DO NOTHING` koristi `pg_insert(...).on_conflict_do_nothing(index_elements=[GiftCard.code])`; sa `.returning(...)`, konfliktni slučaj daje prazan rezultat.

U instaliranom repozitorijumskom SQLAlchemy 2.0.38, PostgreSQL `Insert` izlaže `on_conflict_do_update()` i `on_conflict_do_nothing()`, ali nema posebnu metodu `on_conflict_do_select()`. Zato teorija i SQL skripta prikazuju PostgreSQL 19 `DO SELECT`, dok izvršivi SQLAlchemy primer tu granu koristi kroz eksplicitan `text()` SQL. Proveri API instalirane SQLAlchemy verzije pre nego što pretpostaviš da novija server sintaksa ima odgovarajući ORM konstruktor.

```python
existing_or_inserted = session.execute(
    text("""
        INSERT INTO lesson04_gift_cards (customer_id, code, balance)
        VALUES (:customer_id, :code, :balance)
        ON CONFLICT (code) DO SELECT
        RETURNING card_id, code, balance
    """),
    {
        "customer_id": customer_id,
        "code": "BW-GC-0004",
        "balance": Decimal("99.00"),
    },
).one()
```

`ON CONFLICT DO UPDATE` u SQLAlchemy-ju ne poziva automatski Python `Column.onupdate` vrednosti; ako se polje kao `updated_at` mora promeniti tokom konfliktnog ažuriranja, navedi ga eksplicitno u `set_`. PostgreSQL `NUMERIC` saldo predstavlja Python `Decimal`, pa ne koristi `float` za novčanu aritmetiku.

SQLAlchemy vežba koristi odvojeni engine ka `sql_learning`, privremene modele i `NullPool`. `Base.metadata.create_all()` i `drop_all()` u tom primeru ciljaju samo privremene tabele te sesije; ne koristi read-only Brightwater `SessionLocal` niti menja postojeću Brightwater ili Chinook šemu.

## 12. SQLite i PostgreSQL poređenje

| Tema                           | SQLite                                                            | PostgreSQL                                                                             |
| ------------------------------ | ----------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| `DO UPDATE` i `DO NOTHING`     | podržani u `INSERT ... ON CONFLICT`                               | podržani u `INSERT ... ON CONFLICT`                                                    |
| Predložene vrednosti           | `excluded.column`                                                 | `EXCLUDED.column`                                                                      |
| Konfliktna meta                | odgovarajući PK ili `UNIQUE` indeks                               | PK ili jedinstveni indeks/ograničenje koji PostgreSQL koristi za utvrđivanje konflikta |
| Vrati postojeći red bez izmene | `DO NOTHING` pa poseban `SELECT`                                  | PostgreSQL 19 nudi `DO SELECT` uz `RETURNING`                                          |
| `INSERT OR REPLACE`            | poseban konfliktni algoritam, može obrisati i ponovo umetnuti red | nema direktni ekvivalent; koristi precizan `DO UPDATE`                                 |
| Saldo                          | kursni primer koristi SQLite `REAL`                               | vežba koristi `numeric(12,2)` i Python `Decimal`                                       |
| Konekcija i transakcije        | lokalna SQLite konekcija/fajl                                     | server, sesijska privremena tabela i PostgreSQL transakcija                            |

Prenosivi koncept koji treba temeljno savladati jeste da jedinstveni ključ definiše identitet konflikta, da `DO UPDATE` mora jasno navesti promene i da predloženi red dolazi kroz `EXCLUDED`. SQLite-specifičan `INSERT OR REPLACE` prepoznaj kao drugačiju konfliktu strategiju; ne prenosi ga u PostgreSQL kao da je ažuriranje postojećeg reda.

## 13. Vežbe

Pokreni SQL skriptu redom u jednoj PostgreSQL 19 konekciji. U SQLTools-u koristi **Run Selected Query** i zadrži istu aktivnu konekciju, jer su sve tabele `TEMP`. DML blokovi menjaju samo sintetičke redove ove vežbe.

1. Proveri početno stanje: kartica `BW-GC-0004` ima saldo nula.
2. Dopuni je za `30.00` pomoću `DO UPDATE`; proveri da rezultat vrati saldo `30.00`.
3. Pokušaj isti kod preko `DO NOTHING`; rezultat `RETURNING` za konflikt je prazan, a stanje i vlasnik ostaju nepromenjeni.
4. Ponovi konflikt preko PostgreSQL 19 `DO SELECT`; postojeći red se vraća, ali saldo ostaje `30.00`.
5. Postavi `BW-GC-0002` na tačno `40.00` i proveri da novi kod `BW-GC-NEW` bude umetnut.
6. Uporedi konačne `status` i `issued_on` vrednosti da vidiš da upsert koji menja samo `balance` sačuva ostale kolone.
7. Pokreni SQLAlchemy primer i uporedi PostgreSQL dijalektne `DO UPDATE`/`DO NOTHING` konstrukcije i `text()` poziv za `DO SELECT`.

Pre čišćenja očekuju se tri kartice: `BW-GC-0002` sa saldom `40.00`, `BW-GC-0004` sa saldom `30.00` i nova `BW-GC-NEW` sa saldom `25.00`. Datum i generisani ID-jevi zavise od serverskog default-a i stanja sekvence; postojeći `status` i `issued_on` na kartici `BW-GC-0004` treba da ostanu sačuvani.

## 14. Samoprovjera

1. Šta znači UPSERT i zašto to nije zasebna PostgreSQL naredba?
2. Zašto `ON CONFLICT (code)` zahteva odgovarajuće jedinstveno pravilo?
3. Koja je razlika između `lesson04_gift_cards.balance` i `EXCLUDED.balance`?
4. Kako se razlikuje dopuna salda od postavljanja tačne vrednosti?
5. Šta se dešava sa vlasnikom i datumom ako ih izostaviš iz `DO UPDATE SET`?
6. Zašto konfliktni `DO NOTHING ... RETURNING` rezultat može biti prazan?
7. Koju dodatnu mogućnost daje PostgreSQL 19 `DO SELECT`?
8. Zašto retry iste dopune može uvećati saldo dvaput?
9. Zašto `INSERT OR REPLACE` nije isto što i `ON CONFLICT DO UPDATE`?
10. Zašto je `pg_insert()` potreban za SQLAlchemy PostgreSQL `ON CONFLICT` API?
11. Zašto `DO UPDATE` i `DO SELECT` ne zamenjuju proveru ostalih constraint-a?
12. Kada su `OLD` i `NEW` različiti kod PostgreSQL UPSERT-a?

### Zvanična dokumentacija

- [PostgreSQL 19 — `INSERT` i `ON CONFLICT`](https://www.postgresql.org/docs/19/sql-insert.html)
- [PostgreSQL 19 — vraćanje `OLD`/`NEW` vrednosti](https://www.postgresql.org/docs/19/dml-returning.html)
- [SQLAlchemy 2.0 — PostgreSQL `ON CONFLICT`](https://docs.sqlalchemy.org/en/20/dialects/postgresql.html#insert-on-conflict-upsert)
