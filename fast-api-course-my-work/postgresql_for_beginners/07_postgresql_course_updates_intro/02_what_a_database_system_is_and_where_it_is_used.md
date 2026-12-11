# 02 — Šta je sistem baze podataka i gde se koristi

## Cilj lekcije

U ovoj lekciji razdvajamo podatke, bazu podataka, sistem za upravljanje bazom podataka i SQL, a zatim razmatramo kako se modeli baza biraju prema vrsti problema. Cilj je da razumeš zašto aplikacije čuvaju podatke u namenskom sistemu, kako relacioni model opisuje poslovne podatke i zašto nijedna vrsta baze nije najbolji izbor za svaki zadatak.

Ovo je opšta teorijska osnova za rad sa bazama, a ne ponavljanje PostgreSQL arhitekture, klastera i konekcija iz [oblasti 00](../00_intro/README.md). Primere koristimo samo da bismo povezali pojmove sa Brightwater podacima.

## 1. Podatak, baza podataka i sistem za upravljanje bazom

**Podatak** je zabeležena vrednost ili činjenica, na primer datum porudžbine, cena proizvoda ili status isporuke. **Informacija** je značenje koje dobijamo kada podatke posmatramo u određenom poslovnom kontekstu; sama cifra `39.99` nije dovoljna da znamo da li predstavlja cenu proizvoda, popust ili trošak.

**Baza podataka** je organizovana zbirka međusobno povezanih podataka i opisa njihove strukture. U bazi su važni i sami redovi i pravila koja kažu kakvi podaci mogu da se čuvaju, kako se prepoznaje pojedinačan zapis i kako se zapisi povezuju.

**Sistem za upravljanje bazom podataka** (DBMS — _Database Management System_) je softver koji omogućava definisanje strukture, čitanje i promenu podataka, proveru ograničenja, koordinaciju istovremenog rada i oporavak nakon greške. **Relacioni DBMS** (RDBMS) organizuje podatke u relacije koje se obično prikazuju kao tabele, a veze među njima opisuje ključevima i ograničenjima.

**SQL** je jezik kojim opisujemo upite i promene za relacione sisteme. SQL nije baza niti DBMS: PostgreSQL je jedan RDBMS, a `SELECT` je primer SQL naredbe koju takav sistem može da obradi.

| Pojam                 | Značenje                                                 | Primer                                              |
| --------------------- | -------------------------------------------------------- | --------------------------------------------------- |
| Podatak               | Zabeležena vrednost bez dodatnog tumačenja               | `2026-12-11`, `39.99`, `Shipped`                    |
| Baza podataka         | Organizovani podaci i opis njihove strukture             | Skup podataka o kupcima, porudžbinama i proizvodima |
| DBMS                  | Softver koji upravlja bazom i izvršava zahteve           | PostgreSQL server                                   |
| RDBMS                 | DBMS koji koristi relacioni model i veze među relacijama | Sistemi koji izlažu tabele, ključeve i SQL          |
| SQL                   | Jezik za opisivanje upita i promena                      | `SELECT`, `INSERT`, `UPDATE`                        |
| Klijentska aplikacija | Program koji šalje zahteve DBMS-u                        | `psql`, SQL editor ili veb aplikacija               |

Izraz „baza“ se u razgovoru ponekad koristi i za podatke i za DBMS koji njima upravlja. Kada preciznost utiče na rad, razdvoj pojmove: aplikacija je klijent, PostgreSQL je DBMS, a `brightwater_postgresql_practice` je konkretna baza koju taj server upravlja.

## 2. Zašto se podaci čuvaju u DBMS-u

Aplikacija bi mogla da upisuje vrednosti u tekstualne ili JSON fajlove, ali kada podaci postanu važni za poslovanje, potrebno je dosledno pronaći, povezati i promeniti zapise, zaštititi ih od neispravnih vrednosti i podržati više operacija u isto vreme. DBMS obezbeđuje zajednički sloj kroz koji različiti klijenti mogu da koriste podatke prema definisanim pravilima.

**Šema** je opis organizacije podataka: tabela, kolone, tipovi i ograničenja. **Ograničenje** je pravilo koje DBMS proverava, na primer da identifikator mora biti jedinstven ili da obavezna vrednost ne sme nedostajati. **Primarni ključ** identifikuje red u tabeli, a **strani ključ** povezuje red sa postojećim redom u drugoj tabeli.

Na primer, katalog može imati tabelu `products`, porudžbine tabelu `orders`, a pojedinačne stavke tabelu `order_items`. Identifikator porudžbine može da se ponovi u `order_items`, jer jedna porudžbina sadrži više stavki; veza preko ključa omogućava sistemu da pronađe koje stavke pripadaju kojoj porudžbini.

**Transakcija** je logička celina jedne ili više operacija nad podacima. Kada je promena sastavljena iz više koraka, transakcija omogućava da se koraci potvrde zajedno ili da se ne potvrde ako je došlo do greške. Svojstva ACID opisuju ciljeve takve obrade: **atomarnost** znači „sve ili ništa“, **doslednost** znači očuvanje ograničenja, **izolacija** opisuje ponašanje istovremenih transakcija, a **trajnost** znači da potvrđeni rezultat treba da preživi uobičajene prekide procesa. Tačne garancije i podešavanja zavise od konkretnog DBMS-a.

```mermaid
flowchart LR
    user["Korisnik ili poslovni zadatak"] --> app["Aplikacija ili SQL klijent"]
    app --> request["Upit ili promena"]
    request --> dbms["DBMS"]
    dbms --> rules["Šema i ograničenja"]
    dbms --> storage["Skladišteni podaci"]
    storage --> dbms
    dbms --> result["Rezultat ili potvrda"]
    result --> app
```

DBMS ne zna sam poslovno značenje svakog podatka. Aplikacija i ljudi koji projektuju šemu moraju da definišu da li je iznos bruto ili neto, koji status znači da je porudžbina završena i koji vremenski period izveštaj obuhvata; DBMS zatim sprovodi tehnička pravila koja su zaista definisana.

## 3. Kako relacioni model opisuje podatke

**Relacija** je skup povezanih zapisa, a u svakodnevnom radu najčešće je posmatramo kao tabelu. **Red** predstavlja jedan zapis, **kolona** jednu vrstu vrednosti, a **tip podatka** ograničava koje vrednosti kolona može da čuva. Tabela `products` zato može da sadrži po jedan red za svaki proizvod i kolone za identifikator, naziv i cenu.

Povezivanje tabela omogućava da se podaci o istom poslovnom događaju čuvaju na odgovarajućem mestu umesto da se nepotrebno ponavljaju. Sledeći dijagram prikazuje pojednostavljenu vezu između kupca, porudžbine, stavki porudžbine i proizvoda; strelica označava da se kolona sa ključem koristi za povezivanje, a ne da su tabele iste vrste.

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : "moze imati"
    ORDERS ||--|{ ORDER_ITEMS : "sadrzi"
    PRODUCTS ||--o{ ORDER_ITEMS : "pojavljuje se u"
```

Jedan **redni nivo** (granularnost) opisuje šta predstavlja jedan red rezultata ili izvorne tabele. Red u `orders` predstavlja porudžbinu, dok red u `order_items` predstavlja jednu stavku; nakon spajanja tabela jedna porudžbina može zato zauzimati više izlaznih redova. Razumevanje rednog nivoa sprečava pogrešno brojanje i sabiranje.

Relacione tabele se ne organizuju samo zato što je takav prikaz lep. Razdvajanje kupaca, porudžbina i stavki pomaže da se određena činjenica održava na jednom odgovarajućem mestu i povezuje preko ključeva. Ovo smanjuje neke vrste dupliranja, ali ne znači da je svaki podatak uvek zabranjeno ponavljati; projektovanje zavisi od značenja, zahteva i kompromisa sistema.

## 4. Različiti modeli baza i tipični zadaci

**Model podataka** opisuje kako sistem organizuje i pronalazi podatke. Modeli mogu biti kombinovani u jednom proizvodu, pa kategorije ispod objašnjavaju najčešću namenu, a ne strogu podelu bez izuzetaka.

| Model ili sistem             | Kako se podaci tipično organizuju                            | Primer zadatka                                            |
| ---------------------------- | ------------------------------------------------------------ | --------------------------------------------------------- |
| Relaciona baza               | Tabele, ključevi, tipovi i ograničenja                       | Kupci, porudžbine, finansijski zapisi i inventar          |
| Dokumentna baza              | Samostalni dokumenti sa ugnježdenim poljima                  | Sadržaj čiji se atributi razlikuju između zapisa          |
| Ključ-vrednost               | Vrednost se pronalazi preko ključa                           | Keš, kratkotrajna sesija ili podešavanje                  |
| Graf baza                    | Čvorovi i veze između njih                                   | Mreže zavisnosti, preporuke i veze među entitetima        |
| Analitičko skladište         | Podaci pripremljeni za čitanje i agregiranje velikih skupova | Izveštaji, trendovi i poslovna analitika                  |
| Vremensko orijentisan sistem | Vrednosti povezane sa vremenskim oznakama                    | Metrike, senzorski događaji i praćenje promena kroz vreme |

**NoSQL** je širok naziv za neke sisteme koji ne koriste klasični relacioni model kao osnovni model; taj naziv ne znači da sistem nema upite, strukturu ili pravila. Pojedini proizvodi kombinuju modele, a relacioni DBMS može podržati i dokumentno orijentisane vrednosti uz relacione tabele. Zato izbor nije jednostavno „SQL ili bez ikakve strukture“.

**OLTP** (_Online Transaction Processing_) označava radne sisteme koji obrađuju operativne događaje, kao što su kreiranje porudžbine ili evidentiranje plaćanja. „Online“ ovde ne znači samo internet: naglasak je na mnogo kratkih, pojedinačnih transakcija koje treba dosledno obraditi. **OLAP** (_Online Analytical Processing_) označava analizu većih skupova podataka radi izveštavanja i traženja obrazaca; upiti često čitaju i agregiraju više redova nego operativna transakcija.

Sistem koji čuva trenutni inventar i prima porudžbine može biti operativni izvor podataka, dok odvojeno analitičko skladište može sabirati istoriju prodaje za izveštaje. Takva podela nije obavezna za svaki projekat; zavisi od količine podataka, zahteva za izveštavanjem, učestalosti upisa i mogućnosti održavanja.

## 5. Gde se baze koriste

Baze se koriste kada podaci treba da budu ponovo pronađeni, ažurirani, povezani sa drugim podacima ili dostupni različitim delovima sistema. Primeri su evidencije kupaca, katalog proizvoda, rezervacije, obračun plaćanja, inventar, zdravstveni ili administrativni sistemi, aplikaciona podešavanja, logovi događaja i analiza poslovnih trendova. Osetljivost podataka i zakonske obaveze određuju dodatne zahteve za pristup, čuvanje i brisanje.

Način isporuke DBMS-a može biti **ugrađen u aplikaciju**, **instaliran kao zaseban server** ili ponuđen kao **upravljana usluga** kod provajdera. Ugrađeni pristup znači da komponenta baze radi u sklopu procesa ili uređaja aplikacije; zaseban server prihvata konekcije klijenata; kod upravljane usluge provajder obavlja deo instalacije, zakrpa i operativnog održavanja. To su različiti načini postavljanja i upravljanja, a ne različiti poslovni tipovi podataka.

Količina podataka sama ne određuje izbor. Mala aplikacija može zahtevati stroge transakcije i više istovremenih upisa, dok veći skup podataka može biti jednostavan za čitanje; potrebno je razmotriti upite, konkurentnost, integritet, dostupnost, bezbednost, rezervne kopije, cenu i znanje tima.

| Pitanje pri izboru                    | Zašto je važno                                                                   |
| ------------------------------------- | -------------------------------------------------------------------------------- |
| Kakve podatke i veze imamo?           | Određuje koliko su bitni šema, ključevi i integritet veza.                       |
| Kako aplikacija čita i menja podatke? | Kratki transakcioni upisi razlikuju se od širokih analitičkih upita.             |
| Koliko klijenata radi istovremeno?    | Uticaj ima broj upisa, trajanje transakcija i način konkurentnog pristupa.       |
| Ko održava sistem?                    | Backup, nadzor, zakrpe i oporavak zahtevaju vreme i odgovornost.                 |
| Ko sme da pristupi podacima?          | Privilegije, autentifikacija i zaštita tajni deo su dizajna, ne dodatak za kraj. |

## 6. Relacioni primer na Brightwater podacima

Sledeći PostgreSQL upit povezuje porudžbinu sa njenim stavkama. Sve tabele i kolone pripadaju već pripremljenoj Brightwater šemi; upit je samo za čitanje i ilustruje relacione veze, a nije zahtev da se šema ili podaci menjaju.

```sql
SELECT o.order_id,
       o.order_date,
       oi.line_no,
       oi.product_id,
       oi.quantity
FROM public.orders AS o
JOIN public.order_items AS oi
  ON oi.order_id = o.order_id
ORDER BY o.order_id, oi.line_no
LIMIT 5;
```

Uslov `oi.order_id = o.order_id` povezuje red porudžbine sa redovima njenih stavki. Rezultat je na nivou stavke: isti `order_id` može se ponoviti zato što jedna porudžbina može imati više proizvoda. Ako poslovno pitanje traži broj porudžbina, broj stavki i broj porudžbina nisu zamenljive mere; prvo treba definisati šta se broji.

Ovaj primer koristi PostgreSQL tabelu `public.orders`, ali ideja primarnog i stranog ključa važi za relaciono modelovanje šire. Tačni nazivi, tipovi i ponašanje ipak uvek zavise od šeme konkretnog sistema; proveri postojeće relacije u [Brightwater vodiču](../brightwater/brightwater_schema_relationships_and_table_creation_order.md).

## 7. Šta treba naučiti temeljno

Temeljno savladaj razliku između podataka, baze i DBMS-a; značenje tabele, reda, kolone, ključa, ograničenja i transakcije; kao i razlog zbog kog rezultat upita mora da se tumači prema svom rednom nivou. Ovi pojmovi pomažu pri prelasku između sistema i pri razgovoru o arhitekturi aplikacije.

Nije potrebno unapred pamtiti sve proizvode, interne strukture, indekse ili detalje administracije svakog modela baze. Kada budeš birao sistem za konkretan projekat, proveri dokumentaciju proizvoda, obrazac upita, garancije transakcija, zahteve za rad i plan održavanja.

## 8. Provera razumevanja

1. Koja je razlika između baze podataka i sistema koji njome upravlja?
2. Zašto SQL nije isto što i relacioni DBMS?
3. Kako se razlikuju primarni i strani ključ?
4. Šta znači da rezultat ima nivo stavke umesto nivoa porudžbine?
5. Koja je tipična razlika između OLTP i OLAP zadatka?
6. Zašto naziv NoSQL ne znači da sistem nema upite ili strukturu?
7. Koje osobine sistema treba razmotriti osim količine podataka?

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 je Python biblioteka koja klijentskom kodu omogućava da gradi SQL upite i mapira relacione tabele u Python objekte. `Engine` upravlja povezivanjem preko odgovarajućeg dijalekta i drajvera, a ORM modeli opisuju kako se Python klase odnose prema tabelama; PostgreSQL i dalje čuva podatke, sprovodi ograničenja i izvršava SQL. SQLAlchemy zato olakšava rad aplikacije, ali ne uklanja potrebu da razumeš relacije, transakcije i stvarnu šemu.

Za sledeće korake pogledaj [PostgreSQL tutorial](https://www.postgresql.org/docs/19/tutorial.html), [PostgreSQL uvod](../00_intro/01_what_is_postgresql.md) i [SQLAlchemy 2.0 Unified Tutorial](https://docs.sqlalchemy.org/en/20/tutorial/).
