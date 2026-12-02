# 02 — Šta je SQLite i gde se koristi

## Cilj lekcije

Upoznajemo razliku između baze podataka, SQL-a, SQLite-a i alata kojima im pristupamo. Zatim poredimo SQLite sa serverskim bazama, razjašnjavamo gde se koristi i vežbamo iste SQL ideje na **Brightwater** i **Chinook** bazi.

Ovo je ponavljanje i produbljivanje ranije lekcije [Šta je SQLite](../00_intro/01_what_is_sqlite.md), ne potpuno nova tema.

Prethodna lekcija: [Dobrodošlica u ažurirani kurs](./01_welcome_to_updated_course.md).

Sledeća lekcija: [Postavljanje SQLite-a](./03_set_up_sqlite.md).

---

## 1. Šta je baza podataka?

**Baza podataka** je organizovana zbirka podataka i njihovih definicija. U relacionoj bazi podatke najčešće posmatramo kroz **tabele**, njihove kolone i redove. Sistem za upravljanje bazom pomaže pri čitanju i promeni podataka, sprovođenju određenih pravila i upravljanju transakcijama.

Na primer, u Brightwater tabeli `customers` jedan red predstavlja jednog registrovanog kupca; kolone opisuju njegova svojstva, poput imena i države. `products` sadrži proizvode, a `orders` porudžbine. Različite tabele mogu biti povezane ključevima.

---

### Tabela nije isto što i Excel radni list

Poređenje sa tabelom u proračunskoj aplikaciji pomaže na početku: obe imaju redove i kolone. Ali relaciona baza dodaje važne mogućnosti:

- **Šema** opisuje tabele, kolone, ograničenja i druge objekte baze.
- **Primarni ključ** omogućava razlikovanje redova; strani ključ može opisati vezu sa drugom tabelom.

- **SQL** omogućava da izabereš, filtriraš, spojiš i sažmeš podatke.
- **Transakcije** omogućavaju da povezane promene potvrdiš zajedno ili ih poništiš.

Redosled redova nije zagarantovan samo zato što vidiš neki redosled u ispisu: ako je bitan, navedi `ORDER BY`. Sama definicija stranog ključa u SQLite-u nije dovoljna da pretpostaviš da se proverava na svakoj konekciji: za to je potrebno proveriti i podesiti `PRAGMA foreign_keys`. O ograničenjima i transakcijama detaljnije u [oblasti 03](../03_creating_database_tables_updating_data_deleting_records/README.md).

---

## 2. SQL, SQLite, fajl baze i alati nisu isto

| Pojam             | Šta je                                                                       | Primer                                              |
| ----------------- | ---------------------------------------------------------------------------- | --------------------------------------------------- |
| **SQL**           | Jezik za rad sa relacionim podacima i šemom.                                 | `SELECT`, `INSERT`, `UPDATE`                        |
| **SQLite**        | Ugrađeni sistem za upravljanje relacionim bazama, realizovan kao biblioteka. | Obradi SQL i upravlja podacima baze.                |
| **Baza**          | Podaci, šema i drugi objekti kojima sistem upravlja.                         | `brightwater_practice.db` ili `chinook_practice.db` |
| **`sqlite3` CLI** | Komandni program koji koristi SQLite.                                        | `.tables`, `.schema`, izvršavanje SQL-a             |
| **VS Code**       | Editor i okruženje u kojem pišemo upite i otvaramo terminal.                 | `.sql` fajl i integrisani terminal                  |
| **SQLAlchemy**    | Python biblioteka za rad sa SQL bazama i mapiranje objekata.                 | Formiranje upita i mapiranje tabela u Python-u      |

Jedna SQLite biblioteka može otvoriti različite baze: **Brightwater i Chinook nisu dve različite vrste SQLite-a**. Njihovi podaci i šeme su različiti, ali SQL upite obrađuje isti sistem.

`sqlite3` kao CLI i Python-ov modul `sqlite3` nisu isti program, iako oba omogućavaju rad sa SQLite-om. SQLAlchemy nije ni SQLite ni sama baza: za rad sa SQLite-om koristi odgovarajući Python drajver, a pri radu sa drugim DBMS-om odgovarajući drugi dijalekt i drajver.

---

## 3. Kako SQLite izvršava upit?

Kada u SQLite CLI-ju pokreneš `SELECT`, pojednostavljeni tok je:

```text
ti → sqlite3 CLI → SQLite biblioteka → baza
                       ↓
                  rezultat → terminal
```

Pri radu kroz FastAPI i SQLAlchemy putanja je drugačija:

```text
FastAPI aplikacija → SQLAlchemy → Python SQLite drajver
                                       ↓
                               SQLite biblioteka → baza
```

SQLAlchemy može generisati SQL na osnovu Python izraza i modela, ali SQLite i dalje obrađuje SQL prema svojim pravilima. Promena Python modela sama po sebi ne menja postojeću šemu baze: za to su potrebni odgovarajući DDL i, kod postojećih sistema, pažljivo vođena migracija.

---

### Šta znači „ugrađen“ i „serverless“?

SQLite biblioteka se izvršava **u procesu programa koji je koristi**. Ne zahteva zasebno pokrenut SQLite serverski proces kojem se šalju zahtevi. To ne znači da SQLite radi „bez softvera“ ili da aplikacija ne može imati web server: znači samo da **SQLite nije zasebni DB server**.

Kod PostgreSQL-a ili MySQL-a, pojednostavljeno, aplikacija se preko drajvera i konekcije obraća posebnom procesu DB servera. On može biti na drugom računaru, ali i na istom, uz lokalnu konekciju. Razlika dakle nije „mreža naspram jednog računara“, već **poseban DB server naspram ugrađene biblioteke**.

---

## 4. Fajl baze i pomoćni fajlovi

SQLite baza se često nalazi u jednom glavnom fajlu. On sadrži šemu, podatke, indekse i druge objekte te baze. Nastavak `.db` je praktičan naziv, ali sam nastavak ne garantuje da je fajl zaista SQLite baza.

„Jedan fajl“ je korisno pojednostavljenje, ali tokom rada mogu postojati i pomoćni fajlovi:

- **rollback journal** čuva informacije potrebne za oporavak u odgovarajućem režimu;
- U **WAL** režimu može postojati `-wal` fajl sa promenama, kao i `-shm` fajl za koordinaciju.

Potvrđene promene mogu se nalaziti u WAL-u pre nego što budu prenete u glavni fajl. Zato kopiranje samo glavnog fajla aktivne baze nije pouzdana strategija za rezervnu kopiju. Ne briši prateće fajlove ručno; za konzistentnu kopiju koristi SQLite mehanizme, kao što su CLI `.backup` ili `VACUUM INTO`, uz odgovarajuću proveru odredišta.

SQLite može raditi i sa bazom u memoriji: `sqlite3 :memory:` otvara novu privremenu bazu za tu konekciju. Zatvaranjem konekcije ona nestaje, pa je pogodna za male eksperimente, ali nije trajna rezervna kopija.

---

## 5. Gde se SQLite koristi?

SQLite je čest izbor kada aplikacija treba lokalno da čuva i obrađuje podatke bez zasebnog DB servera:

- mobilne i desktop aplikacije, uključujući lokalne podatke, podešavanja ili keš;
- veb-pregledači za pojedine lokalne podatke, zavisno od proizvoda;
- ugrađeni uređaji i alati;
- manji servisi, prototipi, testovi i razvojna okruženja;
- analiza ili razmena podataka kada je SQLite fajl praktičan format.

To ne znači da baš svaka aplikacija, telefon ili pregledač koristi SQLite za sve navedene podatke. Takođe, mnogobrojnost uređaja ne znači da SQLite automatski odgovara svakoj vrsti opterećenja.

---

### Prednosti i odgovornosti

SQLite obično donosi jednostavno postavljanje, malu operativnu složenost i SQL mogućnosti uz transakcije. Ipak, aplikacija i dalje mora voditi računa o ispravnim upitima, ograničenjima, transakcijama, rezervnim kopijama i dozvolama pristupa fajlu. **Serverless ne znači bez održavanja.**

---

## 6. Kada SQLite nije prvi izbor?

Transkript pojednostavljeno opisuje SQLite kao bazu za „jednu aplikaciju ili jednu osobu u datom trenutku“. To **nije strogo pravilo**: više konekcija i procesa može pristupati istoj bazi. SQLite podržava više čitalaca, a u WAL režimu čitaoci i jedan pisac često mogu raditi istovremeno.

Ključno ograničenje je da nad jednom bazom može postojati **najviše jedan aktivni pisac u datom trenutku**. Upisi koji se takmiče mogu čekati ili dobiti grešku zaključavanja, u zavisnosti od okolnosti i podešavanja. WAL ne omogućava više istovremenih pisaca.

Serverska baza često je pogodnija kada:

- postoji veliki broj konkurentnih upisa koje SQLite ne može zadovoljiti;
- više udaljenih aplikacija treba da pristupa bazi preko mrežne usluge;
- potrebni su korisnički nalozi i detaljna prava **unutar DB servera**;
- zahtevi za upravljanje, dostupnost ili rast prevazilaze potrebe jednostavnog lokalnog fajla.

Broj korisnika sam po sebi nije dovoljan da odlučiš: važno je koliko često i koliko dugo upisuju, kakve su transakcije i kakva je infrastruktura. SQLite nema ugrađen serverski sistem naloga kao PostgreSQL; pristup lokalnoj bazi zavisi od dozvola operativnog sistema i načina na koji je aplikacija izložena. Nema ni opravdanja za deljenje fajla preko proizvoljnog mrežnog diska bez razumevanja zaključavanja i pouzdanosti tog sistema.

---

## 7. SQL znanje se prenosi, ali dijalekti se razlikuju

Ideje kao što su `SELECT`, `WHERE`, `JOIN` i `GROUP BY` korisne su i u PostgreSQL-u, MySQL-u i drugim relacionim sistemima. Ipak, ne treba pretpostaviti da je svaka naredba, tip ili ponašanje identično.

Na primer:

- SQLite afinitet i fleksibilnost tipova razlikuju se od strožih pravila drugih DBMS-ova;
- sintaksa za automatske ID-jeve, izmene šeme ili ograničavanje rezultata može se razlikovati;
- `NULL`, kolacije, datumi i transakcije zahtevaju proveru konkretnih pravila i podešavanja.

SQLAlchemy pomaže da izraziš i mapiraš mnogo zajedničkih stvari, ali ne uklanja sve razlike. Za ozbiljnu primenu upite i migracije proveravaj i na ciljnom DBMS-u. Za SQLite tipove pogledaj [lekciju o klasama skladištenja i afinitetu](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

---

## 8. Isti koncept na dve nastavne baze

Radne kopije nalaze se u [playground/databases](../playground/databases/). Originalni Chinook i Brightwater materijali ostaju referentni. Upite za čitanje pokreći nad radnim kopijama u **read-only** režimu; za promene ćemo birati namensku probnu bazu i prethodno se dogovoriti.

---

### Brightwater: kupci iz Teksasa

U integrisanom terminalu VS Code-a, iz korena repozitorijuma:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Zatim u SQLite CLI promptu:

```sql
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state = 'TX'
ORDER BY customer_id
LIMIT 5;
```

`WHERE` zadržava redove za koje uslov važi, `ORDER BY` određuje redosled, a `LIMIT` ograničava rezultat. U početnoj kopiji prvi ID-jevi su `11`, `13`, `14`, `16` i `21`. Posle završetka unesi `.quit`.

---

### Chinook: kupci iz SAD-a

Otvori drugu bazu iz terminala:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

U SQLite CLI-ju:

```sql
SELECT CustomerId, FirstName, LastName, Country
FROM customers
WHERE Country = 'USA'
ORDER BY CustomerId
LIMIT 5;
```

Princip filtriranja je isti, ali nazivi kolona i vrednosti su drugačiji. `TX` je savezna država u prvom primeru, a `USA` država u drugom; ovo **nisu jednaki filteri** niti očekujemo iste kupce ili isti broj rezultata.

SQL naredbe završavaju se sa `;`. `.tables`, `.schema` i `.quit` su posebne CLI komande, ne SQL. Obe konekcije su read-only; u editoru i dalje možeš sačuvati svoje upite kao tekst u `playground/sql/`.

---

## 9. Provera razumevanja

1. **Da li je SQLite baza isto što i SQL?**

   Ne. SQL je jezik, SQLite je sistem koji ga obrađuje, a baza sadrži podatke i šemu.

2. **Da li SQLite mora da pokreće zaseban DB server?**

   Ne. SQLite biblioteka radi unutar procesa programa koji koristi bazu.

3. **Da li „jedan fajl“ znači da nikada nema drugih fajlova?**

   Ne. Mogu postojati journal ili WAL i SHM fajlovi; postoje i baze u memoriji.

4. **Može li više korisnika ili procesa koristiti SQLite bazu?**

   Može, uz odgovarajuće konekcije i uslove pristupa. Ograničenje je jedan aktivni pisac nad bazom u datom trenutku.

5. **Da li SQLAlchemy uklanja potrebu za razumevanjem SQL-a?**

   Ne. On pomaže u radu iz Python-a, ali baza i dalje izvršava SQL i primenjuje sopstvena pravila.

6. **Zašto isti upit ne možeš uvek bez izmene koristiti u obe nastavne baze?**

   Baze imaju različite šeme i podatke. Na primer, `state` i `Country` nisu ista kolona ni isti poslovni pojam.

---

## 10. Vežbe

Koristi gore prikazane read-only konekcije; za svaku vežbu otvori naznačenu bazu.

**1. U `Brightwater bazi` prikaži tabele komandom `.tables`, zatim pregledaj kolone tabele `customers` pomoću `PRAGMA table_info(customers);`.**

```sql
.tables
PRAGMA table_info(customers);
```

**2. Prikaži sve kupce iz `TX` ili samo njihov broj pomoću `COUNT(*)`. Objasni razliku između broja redova i prikaza pet redova sa `LIMIT 5`.**

```sql
SELECT * FROM customers WHERE state = 'TX';
SELECT COUNT(*) FROM customers WHERE state = 'TX';
SELECT * FROM customers WHERE state = 'TX' LIMIT 5;
```

- Razlika je u tome što `COUNT(*)` vraća broj redova koji zadovoljavaju uslov, dok `SELECT *` prikazuje stvarne podatke. `LIMIT 5` ograničava prikaz na prvih pet redova, ali ne menja ukupan broj redova u bazi.

**3. U `Chinook bazi` pronađi kolone tabele `customers`, pa prikaži prvih pet kupaca iz `USA`, sortirano po `CustomerId`.**

```sql
PRAGMA table_info(customers);
SELECT * FROM customers WHERE Country = 'USA' ORDER BY CustomerId LIMIT 5;
```

**4. U `Chinook bazi` objasni zašto ne možeš samo zameniti naziv fajla baze i očekivati da će upit sa `first_name` raditi bez provere šeme.**

- Ne možeš samo zameniti naziv fajla baze jer različite baze imaju različite šeme: kolone se mogu zvati drugačije, imati različite tipove ili ograničenja. Pre upita uvek proveri šemu tabele pomoću `PRAGMA table_info(...)` ili `.schema`.

- Takođe, različite baze mogu imati različite indekse, ograničenja i pravila za validaciju podataka, pa jednostavna zamena fajla baze bez provere šeme može dovesti do grešaka ili neočekivanih rezultata.

- Uvek proveri šemu i strukturu tabele pre nego što napišeš upit koji očekuje određene kolone ili tipove podataka. Ovo je posebno važno kada radiš sa više baza ili kada koristiš ORM sloj koji može da mapira kolone na atribute modela, jer neusklađenost može dovesti do grešaka pri izvršavanju upita. Ne oslanjaj se na to da će kolone u različitim bazama imati ista imena, tipove ili ograničenja; uvek proveri i prilagodi upite prema stvarnoj šemi.

**5. Nacrtaj tok zahteva od Python aplikacije preko SQLAlchemy-ja do SQLite baze i uporedi ga sa SQLite CLI-jem.**

```mermaid
graph TD
    A[Python aplikacija] -->|SQLAlchemy| B[SQLAlchemy engine]
    B -->|SQL| C[SQLite baza]
    C -->|Rezultat| B
    B -->|Rezultat| A
```

- Ovaj tok zahteva ilustruje kako Python aplikacija koristi SQLAlchemy kao posrednika za generisanje i izvršavanje SQL upita nad SQLite bazom, dok CLI direktno šalje SQL upite bazi i prima rezultate.

- Kroz SQLAlchemy, Python aplikacija ne mora da gradi SQL stringove ručno; SQLAlchemy prevodi Python izraze u SQL i rukuje parametrizacijom, čime se smanjuje rizik od grešaka i SQL injekcija.

- Ovaj pristup takođe omogućava lakšu zamenu backend baze bez promene Python koda, pod uslovom da nova baza podržava iste SQL funkcionalnosti i tipove podataka. SQLAlchemy apstraktuje detalje specifične za SQLite, pa prelazak na drugu podržanu bazu može zahtevati minimalne ili nikakve izmene u Python kodu, osim eventualnog prilagođavanja tipova podataka ili SQL funkcija koje nisu univerzalno podržane.

- Ipak, važno je napomenuti da SQLAlchemy ne može u potpunosti eliminisati razlike između baza; neke specifične funkcionalnosti, performanse i ograničenja i dalje zavise od konkretne baze, pa je testiranje i dalje neophodno prilikom promene backend baze.

- Takođe, kada se koristi SQLAlchemy Core ili ORM, i dalje je potrebno razumeti osnovne SQL koncepte i ograničenja baze kako bi se izbegle greške i neefikasni upiti. Ovo uključuje razumevanje indeksa, tipova podataka, ograničenja i načina na koji baza optimizuje upite, jer neefikasno konstruisani upiti mogu značajno uticati na performanse aplikacije.

- U suštini, SQLAlchemy olakšava rad sa bazama i povećava sigurnost i prenosivost koda, ali ne oslobađa programera od odgovornosti da razume kako baza funkcioniše i kako se upiti izvršavaju. Stoga je kombinacija znanja o SQL-u, specifičnostima baze i veština korišćenja SQLAlchemy-ja ključna za efikasno i pouzdano upravljanje podacima.

**Rešenja proveravaj samostalno; u ovoj uvodnoj lekciji nije potrebno menjati podatke, kreirati tabele ili pokretati nastavne skripte koje menjaju šemu.**

---

## 11. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [02_what_sqlite_is_and_where_it_is_used.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/02_what_sqlite_is_and_where_it_is_used.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** U Core primeru za kupce iz Teksasa dodaj `last_name`, pa uporedi redove sa SQL upitom iz lekcije. Zašto isti opis kolona ne možeš bez provere koristiti za Chinook?

SQLAlchemy može da sastavi SQL i bez ručnog pisanja celog SQL stringa. Sledeći primer koristi **Core**, ne ORM model: `table()` i `column()` opisuju imena postojećih objekata za potrebe upita, ali ne kreiraju tabelu niti proveravaju celu njenu šemu.

Najpre u Python promptu napravi read-only `engine` prema [primeru iz lekcije 03](./03_set_up_sqlite.md#10-veza-sa-sqlalchemy-20), pa u istom promptu:

```python
from sqlalchemy import column, select, table

customers = table(
    "customers",
    column("customer_id"),
    column("first_name"),
    column("state"),
)

statement = (
    select(customers.c.customer_id, customers.c.first_name, customers.c.state)
    .where(customers.c.state == "TX")
    .order_by(customers.c.customer_id)
    .limit(5)
)

with engine.connect() as connection:
    for row in connection.execute(statement):
        print(row)
```

Primer odgovara Brightwater upitu iz odeljka 8, ali bira tri kolone umesto četiri. U početnoj kopiji vraća ID-jeve `11`, `13`, `14`, `16` i `21`. `select()`, `where()`, `order_by()` i `limit()` grade SQL izraz; vrednost `"TX"` SQLAlchemy prosleđuje kao parametar. SQLite zatim izvršava upit nad Brightwater bazom.

Ovaj opis tabele nije automatski primenljiv na Chinook, čije se kolone drugačije zovu. Za ORM vežbe dostupni su zasebni modeli za [Brightwater](../sqlalchemy_brightwater/README.md) i [Chinook](../sqlalchemy_chinook/README.md). Kada završiš primere, pozovi `engine.dispose()` i izađi sa `exit()`.

---
