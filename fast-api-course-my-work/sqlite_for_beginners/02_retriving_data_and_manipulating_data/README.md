# Oblast 02 — Čitanje i manipulisanje podacima

Ova oblast obrađuje `SELECT` upite: izbor izvora i kolona, sortiranje i filtriranje rezultata, `NULL` vrednosti i osnovne osobine SQLite tipova. Svaka lekcija se oslanja na prethodne, pa ih je najbolje prolaziti po redosledu.

---

## Lekcije

1. [`SELECT`: čitanje podataka i izraza](./01_sqlite_select_statement.md)
2. [Čitanje svih kolona iz tabele](./02_querying_data_from_all_columns_in_a_table.md)
3. [Čitanje određenih kolona iz tabele](./03_querying_data_from_specific_columns_in_a_table.md)
4. [Sortiranje rezultata pomoću `ORDER BY`](./04_sorting_data_using_order_by_clause.md)
5. [Uklanjanje ponovljenih vrednosti pomoću `DISTINCT`](./05_removing_duplicate_records_using_distinct_clause.md)
6. [Filtriranje redova pomoću `WHERE`](./06_filtering_data_with_where_clause.md)
7. [Prepoznavanje `NULL` vrednosti](./07_identifying_null_values.md)
8. [Tipovi podataka i klase skladištenja u SQLite-u](./08_sqllite_data_types.md)
9. [Aliasi kolona i tabela](./09_sqlite_aliases.md)

---

## Na šta posebno da obratiš pažnju

U ovoj oblasti je najvažnije da sigurno čitaš podatke i razumeš kako upit oblikuje rezultat. Temeljno uvežbaj sledeće:

- **Osnove `SELECT` upita:** razlikuj izvor redova (`FROM`), izbor kolona (`SELECT`), filtriranje (`WHERE`), sortiranje (`ORDER BY`) i ograničavanje rezultata (`LIMIT`).

- **Predvidiv redosled:** bez `ORDER BY` redosled nije garantovan; ako više redova deli istu vrednost za sortiranje, dodaj jedinstveni tie-breaker, naročito uz `LIMIT` ili straničenje.

- **`DISTINCT`:** jedinstvenost se odnosi na celu izabranu kombinaciju, ne samo na prvu kolonu, i uklanjaju se duplikati samo iz rezultata — tabela se ne menja.

- **`NULL`:** koristi `IS NULL` / `IS NOT NULL`; `NULL` nije isto što i `''`. Zapamti i razliku između `COUNT(*)` i `COUNT(kolona)`.

- **Logički uslovi:** koristi zagrade kada kombinuješ `AND` i `OR`, i razumi da poređenje sa `NULL` ne daje običan `TRUE` ili `FALSE`.

- **SQLite tipovi:** razlikuj deklarisani tip kolone od klase konkretne sačuvane vrednosti (`typeof()`); obične SQLite tabele imaju afinitet tipa, dok je `STRICT` zasebna opcija.

- **Aliasi:** olakšavaju čitanje rezultata i upita, ali ne preimenuju trajno kolone ili tabele.

---

## Granični slučajevi u lekcijama i vežbama

Granični slučajevi su obrađeni u teoriji i proveravaju se u odgovarajućim SQL fajlovima u [playground/sql/02_retriving_data_and_manipulating_data/](../playground/sql/02_retriving_data_and_manipulating_data/):

- `ORDER BY`: jednaki ključevi sortiranja i stabilan tie-breaker; podrazumevani položaj `NULL`, `NULLS FIRST/LAST`, prazan tekst i ASCII ograničenja `NOCASE`.

- `DISTINCT`: poređenje cele izabrane kombinacije; ponovljeni `NULL`, prazan tekst i razlika između `BINARY` i `NOCASE`; `COUNT(DISTINCT kolona)` ne broji `NULL`.

- `WHERE` i `NULL`: `AND`/`OR` prioritet i zagrade; poređenje sa `NULL` daje `UNKNOWN`; `IS NULL` nije isto što i poređenje sa praznim tekstom; `LIKE` koristi `%` i `_`.

- SQLite tipovi: afinitet može konvertovati vrednosti, a obična `INTEGER` kolona može sadržati nekonvertibilan tekst. `STRICT` zahteva verziju 3.37.0+ i dozvoljava samo konverzije bez gubitka, ali sam ne dodaje `NOT NULL`.

- Aritmetika i predstavljanje vrednosti: celobrojno naspram realnog deljenja, približna `REAL` preciznost, Boolean vrednosti i datumi bez posebne SQLite storage klase.

- Aliasi: citiranje naziva sa razmacima, opseg aliasa i razlika između prenosivog aliasa u `ORDER BY` i nestandardne upotrebe aliasa u `WHERE`.

Svih devet SQL vežbi možeš ponovo pokrenuti nad `chinook_practice.db`; otvori je sa `-readonly`. Vežba tipova pravi samo `TEMP` tabele u toj konekciji, koje nestaju kada se ona zatvori.

Za `STRICT` primere proveri verziju baš onog SQLite klijenta koji koristiš, jer CLI i SQLTools mogu koristiti različite biblioteke. Glavnu bazu `chinook/chinook.db` ne koristi za vežbanje.

---

### Prenosivo znanje i SQLite specifičnosti iz ove oblasti

- Izbor kolona (`SELECT`), filtriranje (`WHERE`), sortiranje (`ORDER BY`) i povezivanje tabela (`JOIN`) predstavljaju osnovu za rad sa relacijama u `SQL`-u. `JOIN` omogućava kombinovanje podataka iz više tabela na osnovu zajedničkih kolona, što je ključna tehnika u radu sa relacijama i njega zasebno obrađujemo u lekcijama o spajanju tabela.

- `DISTINCT` u kombinaciji sa `SELECT` omogućava izdvajanje jedinstvenih vrednosti iz rezultata upita, što je korisno kada želiš da eliminišeš duplikate i dobiješ precizniji pregled podataka.

- Pravilno rukovanje sa `NULL` predstavljaju temeljno SQL znanje koje će ti koristiti i u `MySQL`-u i u `PostgreSQL`-u. U praksi to znači razumevanje kako `NULL` utiče na upite, agregatne funkcije i logičke izraze, jer `NULL` nije jednako ničemu i zahteva posebnu pažnju prilikom filtriranja i kombinovanja podataka.

**NAPOMENA ŠTA NE TREBA DETALJNO PAMTITI:**

- **`SQLite storage klase` i njihovo ponašanje u praksi, uključujući `afinitet kolone`, `STRICT režim` i `ugrađene kolacije`, treba da razumeš praktično, ali ne moraš sada pamtiti sve interne detalje**.

- `Afinitet kolone` predstavlja **razliku između deklarisanog tipa kolone i stvarnog tipa vrednosti u sqlite upitu**. Npr. kolona deklarisana kao `INTEGER` može sadržati tekst koji nije konvertibilan u broj (npr. `'abc'`), ali će `SQLite` pokušati konverziju kada je to moguće (npr. konverziju `'123'` u broj), a rezultat može biti `NULL` ako konverzija nije moguća kao u slučaju `'abc'`. Ovo treba praktično razumeti, ali ne treba sada pamtiti sve interne detalje.

- `STRICT` i ugrađene kolacije (`COLLATE`) za potrebe poređenja i sortiranja u SQLite-u (npr. `BINARY`, `NOCASE`, `RTRIM`) treba praktično razumeti, ali ne treba sada pamtiti njegove detaljne interne detalje.

**NAPOMENA:** Kada promeniš bazu, ponovo proveri konkretne razlike u `tipovima`, `kolacijama` i `straničenju`.

Ovaj prioritet prati [plan učenja](../plan_ucenja/sta_je_vazno.md): prvo savladaj prenosive SQL koncepte i ponašanje podataka; SQLite specifičnosti nauči dovoljno da prepoznaš njihov uticaj u praksi.

---

### Kako da radiš vežbe

Za svaku lekciju postoje dva komplementarna načina vežbanja:

1. `SQL upit` napiši samostalno, pa ga proveri u odgovarajućem `.sql` fajlu u Playground-u.
2. Ponovi istu nameru pomoću `SQLAlchemy 2.0` i `ORM modela` iz `sqlalchemy_chinook`.
3. Odgovarajući `.py` fajl je rešenje za proveru, ne moraš ga gledati pre pokušaja.

Obe varijante čitaju istu `chinook_practice.db` kopiju. `SQLAlchemy` sesija je `read-only`, a `SQLite` vežbe koje prave `TEMP` tabele rade samo u trenutnoj `CLI` konekciji. **Ne koristi glavnu `chinook/chinook.db` za vežbanje.**

Detaljna uputstva, objašnjena `SQL` rešenja i proveru razumevanja naći ćeš u [dnevniku vežbi za dan 06](../pitanja_i_odgovori/dan_06_retriving_data_and_manipulating_data_vezbe.md). ORM komande i objašnjenje `read-only` zaštite nalaze se u [`sqlalchemy_chinook` README-u](../sqlalchemy_chinook/README.md).

---

### Uparene SQL i SQLAlchemy vežbe

| Lekcija              | SQL Playground rešenje                                                                                                                                                       | SQLAlchemy 2.0 primer                                                                                                     |
| -------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| 01 — `SELECT`        | [01_sqlite_select_statement.sql](../playground/sql/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.sql)                                                   | [01_select.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py)                     |
| 02 — sve kolone      | [02_querying_data_from_all_columns_in_a_table.sql](../playground/sql/02_retriving_data_and_manipulating_data/02_querying_data_from_all_columns_in_a_table.sql)               | [02_all_columns.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/02_all_columns.py)           |
| 03 — izabrane kolone | [03_querying_data_from_specific_columns_in_a_table.sql](../playground/sql/02_retriving_data_and_manipulating_data/03_querying_data_from_specific_columns_in_a_table.sql)     | [03_selected_columns.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/03_selected_columns.py) |
| 04 — `ORDER BY`      | [04_sorting_data_using_order_by_clause.sql](../playground/sql/02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.sql)                             | [04_order_by.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/04_order_by.py)                 |
| 05 — `DISTINCT`      | [05_removing_duplicate_records_using_distinct_clause.sql](../playground/sql/02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.sql) | [05_distinct.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py)                 |
| 06 — `WHERE`         | [06_filtering_data_with_where_clause.sql](../playground/sql/02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.sql)                                 | [06_where.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/06_where.py)                       |
| 07 — `NULL`          | [07_identifying_null_values.sql](../playground/sql/02_retriving_data_and_manipulating_data/07_identifying_null_values.sql)                                                   | [07_null_values.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/07_null_values.py)           |
| 08 — tipovi podataka | [08_sqllite_data_types.sql](../playground/sql/02_retriving_data_and_manipulating_data/08_sqllite_data_types.sql)                                                             | [08_data_types.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/08_data_types.py)             |
| 09 — aliasi          | [09_sqlite_aliases.sql](../playground/sql/02_retriving_data_and_manipulating_data/09_sqlite_aliases.sql)                                                                     | [09_aliases.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/09_aliases.py)                   |

Nazad na [glavni README kursa](../README.md).

---
