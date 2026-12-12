# Koliko duboko učiti: PostgreSQL kao glavni kurs, SQLite paralelno

PostgreSQL je glavni kurs u trenutnom planu, a SQLite se nastavlja paralelno radi ponavljanja i poređenja. PostgreSQL materijali su već pripremljeni, pa je sada cilj da ih proučavaš redom; nova kursna lekcija se ne izrađuje. Za pitanja o PostgreSQL-u koristi [PostgreSQL Q&A](../../postgresql_for_beginners/pitanja_i_odgovori_postgresql/), a za SQLite pitanja postojeći [SQLite Q&A](../pitanja_i_odgovori/).

Dubina učenja zavisi od toga da li je koncept prenosiv između sistema ili specifičan za jednu bazu. Temeljno savladaj relacione i SQL osnove, zatim PostgreSQL ponašanje u okviru glavnog kursa. SQLite interne detalje proučavaj do praktičnog nivoa potrebnog za rad i poređenje, ne kao samostalan cilj.

## Temeljno savladati u oba sistema

- **Relacioni model:** tabele, redovi, kolone, ključevi, kardinalnosti `1:N` i `N:M`, normalizacija i referencijalni integritet.
- **SQL i značenje upita:** `SELECT`, filtriranje, sortiranje, `NULL`, agregacije, `JOIN`, podupiti, CTE-ovi, prozorske funkcije i operatori skupova tamo gde su obrađeni; `INSERT`, `UPDATE`, `DELETE` i `RETURNING` kada su podržani.
- **Šema i integritet podataka:** `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE` i `CHECK`; razumi zašto ograničenja pripadaju bazi, a ne samo validaciji u aplikaciji.
- **Transactions:** `BEGIN`, `COMMIT`, `ROLLBACK`, atomic changes and error handling. Understand concurrent access at the level needed to predict and safely handle behavior in each system.
- **Indexes and query plans:** understand when indexes help and read the course-level plan output. Do not equate SQLite `EXPLAIN QUERY PLAN` with PostgreSQL `EXPLAIN`.
- **Application access:** connections, transactions, parameterized statements, SQLAlchemy 2.0 Core/ORM, errors, and migrations; verify behavior against the actual database dialect.

## Šta dodatno učiti u PostgreSQL-u

Pošto je PostgreSQL glavni kurs, njegove server-side koncepte treba proučavati kroz pripremljene lekcije i vežbe: povezivanje sa serverom i bazom, šeme i uloge, privilegije, tipove podataka, transakcije, indekse i planove upita, backup/restore, migracije i bezbedan pristup iz aplikacije. Ne svoditi PostgreSQL rad samo na sintaksne razlike u odnosu na SQLite.

## SQLite: praktično razumeti specifičnosti

U SQLite-u nauči kako se koriste i kako utiču na rezultat ili operativni rad: storage classes i type affinity, `rowid`, `STRICT` tabele, relevantne `PRAGMA` naredbe, `.dump`/`.backup`, `ATTACH`, journaling/WAL i ograničenja pisanja. Dovoljno je da umeš da prepoznaš kada je neka od ovih osobina važna i da bezbedno uradiš vežbu; ne moraš pamtiti format datoteke niti unutrašnju implementaciju SQLite-a.

| Tema                            | PostgreSQL — glavni tok                                                | SQLite — paralelno poređenje                                           |
| ------------------------------- | ---------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| Prenosivi SQL i relacioni model | Temeljno: napiši, objasni i proveri upite.                             | Temeljno: koristi iste namere i uoči gde se rezultat razlikuje.        |
| Tipovi i ograničenja            | Razumi izabrani tip, server-side proveru i tipične upotrebe.           | Razumi affinity/storage class i praktične posledice za šemu i podatke. |
| Transakcije i konkurentnost     | Uči kroz PostgreSQL kursne primere i praktične transakcije.            | Razumi journaling/locking ponašanje koje utiče na konkretnu vežbu.     |
| Indeksi i planovi upita         | Vežbaj PostgreSQL indekse i čitanje `EXPLAIN` izlaza u meri kursa.     | Vežbaj indeksiranje i `EXPLAIN QUERY PLAN`; ne izjednačavaj izlaze.    |
| Administracija i alati          | Prouči PostgreSQL pristup, prava, backup/restore i migracije iz kursa. | Upoznaj SQLite CLI, `PRAGMA`, backup i datotečna pravila praktično.    |
| SQLAlchemy 2.0                  | Glavni primeri se izvršavaju nad PostgreSQL-om.                        | Uporedi SQLite dijalekt i testiraj razlike koje ORM ne uklanja.        |

## Dnevni način rada

1. Počni od aktuelne PostgreSQL lekcije i samostalno pokušaj njene vežbe.
2. Proveri rezultat na predviđenoj PostgreSQL bazi i zapiši nejasne pojmove.
3. Uradi SQLite poređenje kada postoji odgovarajuća tema; fokusiraj se na proverljivu razliku, ne na veštačko uparivanje.
4. Zabeleži PostgreSQL pitanja u njegov Q&A folder, a SQLite pitanja u SQLite Q&A folder.
5. Napredak meri razumevanjem i samostalnim rešavanjem, ne brojem pročitanih lekcija ni datumom.

Ako tema nema smislen SQLite ekvivalent, nastavi PostgreSQL lekciju i zabeleži zašto direktno poređenje ne postoji. SQLite ne predstavlja preduslov za napredovanje kroz glavni PostgreSQL kurs.

## Posle kursnih osnova

Kada PostgreSQL gradivo bude proučeno, plan predviđa napredni [SQLAlchemy 2.0 kurs](../../teorija_sqlalchemy_2/priprema_za_kurs/README.md) i primenu u projektima, prema [decembarskom planu rada](./plan_rada_decembar_2026.md). SQLAlchemy olakšava izražavanje upita kroz Python, ali ne uklanja razlike u tipovima, funkcijama, transakcijama i ponašanju PostgreSQL-a i SQLite-a.
