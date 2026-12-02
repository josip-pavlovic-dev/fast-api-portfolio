# 05 — Pregled baze: od DB Browser-a do VS Code-a

## Cilj lekcije

Video upoznaje radno okruženje **DB Browser for SQLite**: pregled šeme, redova, filtriranje, izvršavanje upita i prikaz rezultata. Mi iste osnovne zadatke radimo u **VS Code-u i njegovom SQLite CLI terminalu**, bez obaveze da instaliramo ili koristimo DB Browser.

Važno je razlikovati:

1. pregled podataka od njihove izmene;
2. tekst upita u editoru od samih podataka u bazi;
3. podešavanja konekcije od podešavanja koja mogu trajati u bazi;
4. rezultat upita od njegovog grafičkog prikaza.

Prethodna lekcija: [Upoznavanje Brightwater baze](./04_open_the_brightwater_database.md).

Sledeća lekcija u ovoj oblasti: [Kreiranje i brisanje baze](./06_create_and_delete_database.md).

---

## 1. Šta video pokazuje i kako radimo mi?

| U DB Browser-u                                             | U našem postupku                                                                            |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| Database Structure — pregled šeme                          | `.tables`, `.schema` i odgovarajući `PRAGMA` upiti.                                         |
| Browse Data — redovi, filter i sortiranje                  | `SELECT`, `WHERE`, `ORDER BY` i po potrebi `LIMIT`.                                         |
| Execute SQL — SQL editor                                   | SQL pišemo u VS Code-u, a izvršavamo u `sqlite3` CLI-ju ili drugom odgovarajućem klijentu.  |
| Edit Pragmas — pregled podešavanja                         | Čitamo pojedinačne vrednosti pomoću `PRAGMA` naredbi.                                       |
| Write/Revert Changes — potvrđivanje ili odbacivanje izmena | Najpre razumemo transakcije i režim pristupa; u ovoj lekciji koristimo read-only konekciju. |
| Plot — grafikon rezultata                                  | SQLite CLI ispisuje rezultat kao tabelu; grafikon zahteva dodatni alat ili program.         |
| SQL Log — izvršene naredbe                                 | Čuvamo upite u `.sql` fajlovima; način prikaza izvršenog SQL-a zavisi od klijenta.          |

Ovo su **funkcionalne paralele**, ne tvrdnja da su kontrole različitih programa potpuno iste. Prečice iz videa važe za DB Browser i ne treba ih pretpostavljati u VS Code-u, SQLTools-u ili terminalu. U video primeru `Ctrl+D` duplira liniju; to nije univerzalna prečica za grafikone.

---

## 2. Bezbedan početak: Brightwater radna kopija

U integrisanom WSL terminalu VS Code-a, iz **korena repozitorijuma**, u Bash-u:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

U SQLite CLI promptu:

```text
.databases
.tables
.mode table
.nullvalue [NULL]
```

`.databases` pomaže da proveriš koju bazu gledaš. `.mode table` i `.nullvalue [NULL]` menjaju **prikaz u ovoj CLI sesiji**, ne podatke. Dot-komande pripadaju SQLite CLI-ju i ne završavaju se sa `;`; SQL naredbe u nastavku završavaju se tačka-zarezom.

Koristimo **radnu kopiju i read-only konekciju**. Originalni fajl u kursnim materijalima je referenca. Izmene u bilo kojoj postojećoj bazi ne radimo bez izričitog dogovora. `-readonly` se odnosi na otvorenu glavnu bazu te konekcije, ne na druge programe ili zasebno priključene baze.

Za izlazak iz CLI-ja koristi `.quit`. Ako fajl nije dostupan, proveri `pwd`, naziv i putanju; nemoj kao prečicu ukloniti `-readonly`, jer običan SQLite poziv sa nepostojećim imenom može napraviti novu praznu bazu.

---

## 3. Database Structure: pregled šeme

U CLI-ju možeš pregledati tabelu kupaca:

```text
.schema customers
```

Ili dobiti tabelarni pregled kolona:

```sql
PRAGMA table_info(customers);
```

`.schema` prikazuje SQL definicije objekata koji odgovaraju navedenom obrascu. `PRAGMA table_info` pokazuje nazive i deklarisane tipove kolona, podrazumevane vrednosti i informacije o ključu i `NOT NULL` deklaraciji. Za strane ključeve pojedinačne tabele možeš pregledati:

```sql
PRAGMA foreign_key_list(orders);
```

Za opšti pregled objekata u glavnoj šemi:

```sql
SELECT type, name, tbl_name
FROM sqlite_schema
WHERE substr(name, 1, 7) <> 'sqlite_'
ORDER BY type, name;
```

Upit namerno izostavlja SQLite-ove interne objekte sa prefiksom `sqlite_`; ne pokazuje nužno sve što se fizički nalazi u bazi. Na primer, SQLite za pojedine `UNIQUE` i primarne ključeve može napraviti interne `sqlite_autoindex_...` indekse. Zato izjava iz videa da su „indeksi prazni“ ne znači da SQLite nema **nijedan** interni indeks.

Šema opisuje strukturu i pravila. Redovi su podaci koji u toj strukturi trenutno postoje; posmatranjem samo šeme ne znaš automatski koliko redova ima tabela.

---

## 4. Browse Data: pregled i broj redova

Za prvih deset kupaca prema ID-ju:

```sql
SELECT customer_id, first_name, last_name, city, loyalty_tier
FROM customers
ORDER BY customer_id
LIMIT 10;
```

`LIMIT 10` ograničava **rezultat tog upita**, ne briše ili skriva redove iz baze. Ukupan broj kupaca proveravamo posebnim upitom:

```sql
SELECT COUNT(*) AS broj_kupaca
FROM customers;
```

U početnoj Brightwater kopiji rezultat je `500`. Broj može biti drugačiji u kasnije izmenjenoj kopiji. `COUNT(*)` broji redove čak i kada neka kolona tog reda sadrži `NULL`.

### Stranice rezultata

DB Browser prikazuje podatke po stranicama. U SQL-u se druga grupa od deset redova može zatražiti ovako:

```sql
SELECT customer_id, first_name, last_name
FROM customers
ORDER BY customer_id
LIMIT 10 OFFSET 10;
```

`OFFSET 10` preskače prvih deset redova sortiranog rezultata, a `LIMIT 10` vraća narednih najviše deset. Za pouzdan redosled koristi `ORDER BY` sa jedinstvenim završnim kriterijumom, ovde `customer_id`. Ako se podaci između dva upita promene, stranice se ipak mogu pomeriti; `OFFSET` na velikim skupovima može biti spor. Naprednije načine stranizacije obradićemo po potrebi.

---

## 5. Sortiranje i filtriranje

U videu se klikće na zaglavlje `city`, a zatim koristi filter za Denver. U SQL-u isti cilj izražavamo jasno:

```sql
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE city = 'Denver'
ORDER BY customer_id;
```

Ovaj upit bira kupce čiji je `city` **tačno** `'Denver'` prema primenjenoj kolaciji. Različita podešavanja grafičkog filtera mogu imati drugačiju semantiku, na primer delimično poklapanje; nemoj pretpostaviti da je svako GUI filtriranje isto kao SQL `=`.

Za broj rezultata:

```sql
SELECT COUNT(*) AS kupci_u_denveru
FROM customers
WHERE city = 'Denver';
```

U početnoj kopiji ima `23` takva kupca. Sklanjanje `WHERE` uslova iz upita ponovo uključuje sve kupce; ne menja nijedan red.

Ako želiš sortiranje svih kupaca po gradu:

```sql
SELECT customer_id, first_name, city
FROM customers
ORDER BY city ASC, customer_id ASC
LIMIT 10;
```

Drugi kriterijum određuje redosled kupaca sa istim gradom. SQLite podrazumevano smešta `NULL` na početak pri `ASC`, a na kraj pri `DESC`, osim ako se izričito ne zada drugačije. `NULL` nije isto što i `''`; `.nullvalue [NULL]` olakšava njihovo razlikovanje. Detaljnije u [lekciji o sortiranju](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md).

---

## 6. Write Changes, Revert Changes i transakcije

Video prikazuje promenu vrednosti u grafičkoj ćeliji, a zatim odustajanje. **Mi ovde ne menjamo nijednu ćeliju**: radimo u read-only konekciji.

Korisno je razumeti tri različita koraka:

1. Menjanje teksta u editoru ili ćeliji interfejsa može najpre promeniti samo ono što je prikazano u interfejsu.
2. Kada klijent zaista izvrši `INSERT`, `UPDATE` ili `DELETE`, izmena može biti deo **nepotvrđene transakcije**.
3. `COMMIT` potvrđuje transakciju, a `ROLLBACK` odbacuje njene nepotvrđene izmene. Kada su promene već potvrđene, obični `ROLLBACK` ih ne poništava.

Dugmad **Write Changes** i **Revert Changes** u videu odnose se na rad konkretnog alata i njegove nepotvrđene izmene. Ne treba zaključiti da se sve izmene nužno nalaze isključivo „u memoriji“ do klika: SQLite može koristiti journal ili WAL i fizički zapisivati podatke i pre konačne potvrde. Šta se dešava zavisi od klijenta, transakcije i režima.

`ROLLBACK` nije zamena za rezervnu kopiju. Sa druge strane, čuvanje `.sql` fajla u VS Code-u čuva **tekst skripte**, a ne potvrđuje automatski transakciju niti menja bazu. Detaljnije ćemo raditi transakcije i bezbedan upis na namenskoj probnoj bazi.

---

## 7. Pregled PRAGMA podešavanja

U SQLite CLI promptu možeš samo pročitati:

```sql
PRAGMA foreign_keys;
PRAGMA journal_mode;
PRAGMA user_version;
```

| Naredba                | Šta proverava                                                                          |
| ---------------------- | -------------------------------------------------------------------------------------- |
| `PRAGMA foreign_keys;` | Da li je provera stranih ključeva uključena u **trenutnoj konekciji**.                 |
| `PRAGMA journal_mode;` | Trenutni režim dnevnika za bazu, na primer `delete` ili `wal`.                         |
| `PRAGMA user_version;` | Aplikacioni broj verzije zapisan u bazi; SQLite mu sam ne dodeljuje poslovno značenje. |

Na proveri ove konkretne CLI konekcije vrednosti su bile `0`, `delete` i `0`. One nisu univerzalna pravila, a `foreign_keys` sa druge konekcije može dati drugačiji rezultat. Definisani strani ključ i uključena provera stranih ključeva nisu isto.

Nisu svi `PRAGMA` upiti samo čitanje ili samo lokalno podešavanje: neki menjaju stanje konekcije, a neki i samu bazu. Zato u ovoj lekciji ne izvršavamo dodele poput `PRAGMA ... = ...`.

---

## 8. Execute SQL: više upita i `.sql` fajlovi

U CLI-ju možeš izvršiti:

```sql
SELECT COUNT(*) AS broj_kupaca FROM customers;
SELECT COUNT(*) AS broj_porudzbina FROM orders;
```

Na početnoj kopiji rezultati su `500` i `3413`. SQLite CLI ispisuje rezultat svake naredbe, za razliku od ponašanja prikazanog u videu gde se u mreži rezultata vidi poslednji upit. Način pokretanja selektovanog teksta i prikaza više rezultata zavisi od alata.

VS Code ti omogućava da SQL tekst sačuvaš u `.sql` fajlu unutar `playground/sql/`. Da bi ga SQLite CLI izvršio, CLI mora već biti pokrenut nad odgovarajućom bazom, a zatim možeš koristiti:

```text
.read putanja/do/proverenog_upita.sql
```

Ovo je obrazac, ne naziv postojećeg fajla. Putanja je relativna prema trenutnom radnom direktorijumu procesa CLI-ja. `.read` izvršava **sadržaj celog fajla**, ne samo trenutno izabrani tekst u VS Code-u: pre pokretanja pročitaj skriptu i proveri konekciju. Skripta može sadržati izmene ili CLI komande koje pišu fajlove; read-only režim glavne baze sam po sebi ne zabranjuje sve takve radnje.

---

## 9. Rezultat upita i grafikon

Video pravi grafikon prodaje po gradu. U CLI-ju prvo dobijamo **tabelu podataka**; on u ovom postupku ne crta DB Browser grafikon. Za vizuelizaciju bi bio potreban poseban alat, ekstenzija ili Python program. Nije potrebno sada instalirati ništa ili izvoziti podatke da bi razumeo SQL.

Sledeći upit je pregled primera; `JOIN`, `GROUP BY` i agregacije učimo detaljno u svojim lekcijama:

```sql
SELECT
    s.store_name,
    s.city,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS prihod
FROM stores AS s
JOIN orders AS o ON o.store_id = s.store_id
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY s.store_id, s.store_name, s.city
ORDER BY prihod DESC, s.store_id;
```

- Povezujemo prodavnicu, njene porudžbine i njihove stavke.
- Za svaku stavku računamo `quantity × unit_price × (1 − discount)` i izostavljamo otkazane porudžbine, prema pravilima nastavnog skupa.
- Grupisanjem po ID-ju prodavnice ne spajamo dve različite prodavnice samo zato što imaju isti grad.
- Ovaj `INNER JOIN` prikazuje samo prodavnice sa odgovarajućim stavkama; internet porudžbine bez `store_id` nisu uključene, kao ni prodavnica bez odgovarajućih stavki.

U početnoj kopiji rezultat sadrži šest prodavnica, a Austin je prvi sa iznosom `134744.59`. To je zaključak za **ovu kopiju, ovaj period i ovu definiciju**, ne tvrdnja za bilo koje druge podatke. Povrati u ovom upitu nisu posebno isključeni; za drugačiju poslovnu definiciju prvo razjasni pravila.

`ROUND(..., 2)` zaokružuje rezultat, ali `REAL` koristi binarni pokretni zarez i ovo nije garancija tačne decimalne novčane aritmetike. Prikaz ne mora sadržati završnu nulu, na primer `114394.1` umesto `114394.10`.

---

## 10. Vežba iz videa i provera razumevanja

### Porudžbine prodavnice 3

U read-only Brightwater konekciji:

```sql
SELECT order_id, store_id, order_date
FROM orders
WHERE store_id = 3
ORDER BY order_date DESC, order_id DESC
LIMIT 10;
```

`DESC` prikazuje najnovije datume prvo. Kod istog datuma dodatni `order_id` daje određen redosled. `LIMIT 10` prikazuje samo prvih deset; zaseban `COUNT(*)` sa istim `WHERE` uslovom u početnoj kopiji vraća `282`. Pogledaj `stores` ako želiš da utvrdiš kojoj prodavnici pripada ID 3, umesto da to pretpostavljaš.

### Pitanja i odgovori

1. **Da li filter u upitu briše ostale redove?** Ne. `WHERE` ograničava rezultat tog upita.
2. **Da li čuvanje `.sql` fajla potvrđuje transakciju?** Ne. Čuva tekst fajla; izvršavanje i transakcija su zasebne stvari.
3. **Da li `ROLLBACK` poništava već potvrđen `COMMIT`?** Ne; poništava nepotvrđene izmene u transakciji koja se vraća.
4. **Zašto `.read` nije isto što i pokretanje selekcije u editoru?** `.read` učitava čitav navedeni fajl, a ne izbor u editoru.
5. **Da li grafikon dokazuje da je poslovni obračun tačan?** Ne. Prvo proveri skup redova, veze i poslovna pravila; grafikon samo prikazuje rezultat.
6. **Da li `PRAGMA foreign_keys` opisuje sve konekcije?** Ne. Prikazuje stanje trenutne konekcije.

### Dodatna vežba

1. Pregledaj `.schema customers`, zatim `PRAGMA table_info(customers);`.
2. Prikaži kupce iz Denvera, zatim zasebno njihov broj. Uporedi rezultat sa svih 500 kupaca.
3. Izvrši upit za prodavnicu 3 bez `LIMIT` i uporedi broj redova sa zasebnim `COUNT(*)`.
4. Objasni zbog čega prodavnica bez prodajnih stavki ne bi bila prikazana u gornjem izveštaju sa `INNER JOIN`.

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [05_tour_of_DB_browser_for_SQlite.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Prikaži prvih deset kupaca iz Denvera i njihov ukupan broj bez `LIMIT`; uporedi ga sa SQL rezultatom.

U SQLAlchemy-ju se pregled, filtriranje i sortiranje mogu izraziti kroz Python modele. Koristićemo postojeći [Brightwater ORM paket](../sqlalchemy_brightwater/README.md), čiji `SessionLocal` podrazumevano otvara radnu kopiju read-only.

Iz korena repozitorijuma u Bash-u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

U Python promptu:

```python
from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order

with SessionLocal() as session:
    customers = (
        select(Customer.customer_id, Customer.first_name, Customer.city)
        .where(Customer.city == "Denver")
        .order_by(Customer.customer_id)
        .limit(5)
    )
    for customer_id, first_name, city in session.execute(customers):
        print(customer_id, first_name, city)

    count = session.scalar(
        select(func.count()).select_from(Customer).where(Customer.city == "Denver")
    )
    print("Ukupno u Denveru:", count)
```

`select()` određuje rezultat, `.where()` filtrira, `.order_by()` sortira, a `.limit(5)` ograničava prikaz. `func.count()` u drugom upitu broji sve odgovarajuće redove; ne broji samo pet redova prvog upita. U početnoj kopiji ukupan rezultat je `23`. SQLAlchemy prosleđuje vrednost `"Denver"` kao parametar, umesto da je treba ručno umetati u SQL tekst.

Isti princip primeni na porudžbine:

```python
with SessionLocal() as session:
    statement = (
        select(Order.order_id, Order.order_date)
        .where(Order.store_id == 3)
        .order_by(Order.order_date.desc(), Order.order_id.desc())
        .limit(10)
    )
    for order_id, order_date in session.execute(statement):
        print(order_id, order_date)
```

Ovo odgovara prethodnom SQL primeru, osim što ne prikazuje kolonu `store_id` jer znamo da je filter ograničava na 3. `print(statement)` može pokazati SQLAlchemy prikaz pripremljenog izraza sa parametrima; prikaz nije isto što i izvršavanje upita.

`with SessionLocal()` zatvara sesiju po izlasku iz bloka. To nije isto što i `COMMIT`; ove vežbe samo čitaju i read-only konekcija odbija upis. Za izlazak iz Python prompta unesi `exit()`.
