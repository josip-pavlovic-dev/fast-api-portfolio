# SQL osnove: od SQLite-a do PostgreSQL-a

Ova dopunska staza pomaže da čitaš i sastavljaš SQL upite i da postepeno prepoznaš šta je zajedničko SQLite-u i PostgreSQL-u, a šta zavisi od konkretnog sistema. Nije zamena za postojeći SQLite kurs niti za praktičnu PostgreSQL stazu: povezuje njihove odgovarajuće lekcije i daje teorijski most za paralelan rad u oba sistema.

Glavno pravilo učenja je: **prvo razumi prenosivo značenje SQL-a, a zatim nauči razlike u sintaksi, tipovima, funkcijama i okruženju**. Ne treba unapred pamtiti interne detalje oba sistema.

## Kako da koristiš materijale

1. Uči jednu oblast u paru: [SQLite lekciju oblasti 02](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/README.md) i njen [PostgreSQL par](../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md).

2. Za razumevanje **opšte strukture `SQL`-a** i **razlika u sintaksi i ponašanju `SQL`-a** između sistema koristi odgovarajuću etapu iz ovog foldera.

3. `SQLite` vežbe sa stvarnim podacima pokreći nad [radnom kopijom Chinook baze](../sqlite_for_beginners/playground/databases/chinook_practice.db), ne nad originalnom bazom.

4. Za `PostgreSQL` primere koji koriste Chinook tabele koristi namensku bazu `chinook_postgresql_practice`; za male samostalne primere koristi `sql_learning`. Obe su na portu `5433`, a detalji za povezivanje su ispod.

## PostgreSQL lokalno

U ovom okruženju rade dva odvojena klastera:

- `PostgreSQL` 19, klaster `19/main`, port `5433`, sa bazom za vežbanje `sql_learning` (glavni klaster za ovu stazu)
- `PostgreSQL` Chinook praksa koristi zasebnu bazu `chinook_postgresql_practice` na istom portu; podešavanje i šema su opisani u [PostgreSQL Chinook vodiču](../postgresql_for_beginners/chinook/README.md).

- Postojeći `PostgreSQL` 16, klaster `16/main`, port `5432` je zadržan i ostavljen je netaknut, kako bi se omogućila kompatibilnost sa starijim projektima i testiranje u paralelnom okruženju.

Poveži se na novu bazu sa:

```bash
psql -h /var/run/postgresql -p 5433 -d sql_learning
```

Konekcija preko **lokalnog Unix socketa** koristi `peer` **autentifikaciju**: `PostgreSQL` se povezuje preko Unix socketa sa Linux korisnikom koji pokreće `psql`. Ulogovanje se vrši automatski na osnovu korisnika sistema. U ovom slučaju, `PostgreSQL` superuser nije potreban, a korisnik sistema koji pokreće `psql` (npr. `jole-pavlovic-dev` ili ko se uloguje na sistem) ima pristup svojoj bazi, ali nije `PostgreSQL` superuser.

U `psql` promptu možeš da proveriš vezu i serversku verziju:

```sql
\conninfo
SELECT current_database(), current_user, version();
\q
```

`psql --version` prikazuje **verziju klijenta**, ne nužno servera. `SELECT version()` prikazuje verziju servera na koji si se povezao. Navedi port da ne bi slučajno pomešao novi klaster na `5433` sa postojećim klasterom na `5432`. `\conninfo` i `\q` su `psql` meta-komande, a `SELECT` je SQL.

## Etape učenja

Etape su organizovane tako da prvo pokrivaju **osnovne koncepte `SQL` upita**, a zatim prelaze na **naprednije teme kao što su CTE-jevi, rekurzivni upiti, skupovne operacije i praktična prenosivost između SQLite-a i PostgreSQL-a**.

Svaka etapa sadrži pripremljene materijale i praktične primere koji omogućavaju da se koncepti odmah primene u lokalnim bazama. Fokus je na razumevanju razlika između **SQLite-a** i **PostgreSQL-a**, kao i na razvijanju prenosivih `SQL` upita.

---

### Etapa 1 — Struktura upita i prvi CTE

**Pripremljeno u ovoj etapi:** [Kako čitati SQL upit i šta radi `WITH`](./01_query_structure_and_cte_basics.md).

Vežbaj prvo primere u `SQLite`-u, pa pokreni odgovarajuće `PostgreSQL` primere na kraju. Lekcija objašnjava **redosled klauzula naspram logičkog toka upita, `WHERE` i `HAVING`, grupisanje i agregate, CTE-jeve i njihove zavisnosti, `VALUES` i razlike u tipovima, materijalizaciju, PostgreSQL data-modifying CTE-jeve i početni pregled rekurzije**. Uključuje i prenosivost upita, Mermaid dijagrame, samostalnu proveru i vezu sa SQLAlchemy 2.0.

Pokazuje i jednu korisnu razliku: **SQLite dozvoljava rekurzivni CTE bez ključne reči `RECURSIVE`, ali PostgreSQL zahteva tu ključnu reč**. Zato ćemo je u prenosivim primerima uvek pisati.

---

### Etapa 2 — CTE-jevi i rekurzivni upiti

**Pripremljeno:** [CTE-jevi i rekurzivni upiti](./02_ctes_and_recursive_queries.md).

Obrađuje **opseg običnog CTE-ja, više zavisnih koraka, početni (_anchor_) i rekurzivni deo, uslove zaustavljanja, `UNION ALL`, cikluse, redosled rezultata i razlike u materijalizaciji**.

`SQLite/Chinook` i `PostgreSQL/Chinook` primeri provereni su u lokalnim bazama.

---

### Etapa 3 — Skupovne operacije

**Pripremljeno:** [Skupovne operacije: `UNION`, `INTERSECT` i `EXCEPT`](./03_set_operations.md).

Obrađuje **kombinovanje rezultatnih redova, duplikate i multiplicitet, tipove, redosled operatora i razlike u podršci između SQLite-a i PostgreSQL-a**. `Chinook` primeri provereni su u obe lokalne baze. Postojeća [SQLite lekcija o skupovnim operacijama](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md) ostaje praktična polazna tačka.

---

### Etapa 4 — Spajanje tekstualnih vrednosti

**Pripremljeno:** [Spajanje tekstualnih vrednosti: ||, concat() i concat_ws()](./04_string_concatenation.md).

Obrađuje **`NULL` naspram praznog teksta, tipove koji nisu tekst, `SQLite` verzijsku podršku, primere nad `Chinook` bazama i vezu sa `SQLAlchemy 2.0`**.

---

### Etapa 5 — Prenosivost i praktičan prelazak

**Pripremljeno:** [Prenosivost SQL-a i praktičan prelazak između SQLite-a i PostgreSQL-a](./05_portability_and_practical_transition.md).

Zaokružuje stazu poređenjem **šema i identifikatora, tipova i konverzija, bind parametara, datuma i vremenskih zona, sortiranja i ograničavanja rezultata, kao i komandi klijentskih alata**. Završni `Chinook` primeri provereni su na lokalnim `SQLite 3.54.1` i `PostgreSQL 19.0` bazama; `SQLAlchemy 2.0` primer parametara proveren je na oba dijalekta.

---

## Veza sa postojećim kursem

Ovaj folder je **teorijski most**, **ne** uslov koji treba završiti pre početka praktičnih `PostgreSQL` vežbi. Radi ga uz odgovarajuću oblast. Za **oblast 02** već postoje uparene `SQLite` i `PostgreSQL` lekcije.

- [SQLite SELECT lekcija](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md) već objašnjava osnovni oblik `SELECT` upita; ova staza ga povezuje sa `PostgreSQL`-om.

- [Plan prioriteta za SQLite](../sqlite_for_beginners/plan_ucenja/sta_je_vazno.md) objašnjava šta vredi savladati temeljno kao prenosivi SQL, a šta je dovoljno praktično razumeti kao SQLite posebnost.

- Svaka teorijska lekcija u ovoj stazi završava se kratkom vezom sa SQLAlchemy 2.0, ali SQLAlchemy neće zameniti učenje samog SQL-a.

- Za uporedne praktične lekcije i `Chinook` primere pogledaj [PostgreSQL oblast 02](../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md) i [SQLAlchemy PostgreSQL paket](../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md).

---
