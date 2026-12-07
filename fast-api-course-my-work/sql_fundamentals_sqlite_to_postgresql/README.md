# SQL osnove: od SQLite-a do PostgreSQL-a

Ova dopunska staza pomaže da čitaš i sastavljaš SQL upite i da postepeno prepoznaš šta je zajedničko SQLite-u i PostgreSQL-u, a šta zavisi od konkretnog sistema. Nije zamena za postojeći SQLite kurs: povezuje se sa njegovim lekcijama i priprema teren za kasniji prelazak na PostgreSQL.

Glavno pravilo učenja je: **prvo razumi prenosivo značenje SQL-a, a zatim nauči razlike u sintaksi, tipovima, funkcijama i okruženju**. Ne treba unapred pamtiti interne detalje oba sistema.

## Kako da koristiš materijale

1. Nastavi da učiš osnove `SELECT` upita u [SQLite oblasti 02](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/README.md).
2. Za razumevanje opšte strukture i razlika između sistema koristi lekcije iz ovog foldera.
3. SQLite vežbe sa stvarnim podacima pokreći nad [radnom kopijom Chinook baze](../sqlite_for_beginners/playground/databases/chinook_practice.db), ne nad originalnom bazom.
4. Za lokalne PostgreSQL vežbe koristi podešenu bazu `sql_learning` na portu `5433`; detalji za povezivanje su ispod.

## PostgreSQL lokalno

U ovom okruženju rade dva odvojena klastera:

- PostgreSQL 19, klaster `19/main`, port `5433`, sa bazom za vežbanje `sql_learning`.
- PostgreSQL Chinook praksa koristi zasebnu bazu `chinook_postgresql_practice`
  na istom portu; podešavanje i šema su opisani u
  [PostgreSQL Chinook vodiču](../postgresql_for_beginners/chinook/README.md).
- Postojeći PostgreSQL 16, klaster `16/main`, port `5432`; ostavljen je netaknut.

Poveži se na novu bazu sa:

```bash
psql -h /var/run/postgresql -p 5433 -d sql_learning
```

Konekcija preko lokalnog Unix socketa koristi `peer` autentifikaciju: PostgreSQL ulogu povezuje sa Linux korisnikom, pa za ovu lokalnu vezu nije postavljena lozinka. Uloga ima pristup svojoj bazi, ali nije PostgreSQL superuser.

U `psql` promptu možeš da proveriš vezu i serversku verziju:

```sql
\conninfo
SELECT current_database(), current_user, version();
\q
```

`psql --version` prikazuje **verziju klijenta**, ne nužno servera. `SELECT version()` prikazuje verziju servera na koji si se povezao. Navedi port da ne bi slučajno pomešao novi klaster na `5433` sa postojećim klasterom na `5432`. `\conninfo` i `\q` su `psql` meta-komande, a `SELECT` je SQL.

## Etape učenja

### Etapa 1 — Struktura upita i prvi CTE

**Pripremljeno u ovoj etapi:** [Kako čitati SQL upit i šta radi `WITH`](./01_query_structure_and_cte_basics.md).

Obrađuje redosled klauzula, razliku između redosleda pisanja i logičkog tumačenja, CTE definisan sa `WITH`, `VALUES` kao mali izvor redova i kratak uvod u `WITH RECURSIVE`. Pokazuje i jednu korisnu razliku: SQLite dozvoljava rekurzivni CTE bez ključne reči `RECURSIVE`, ali PostgreSQL zahteva tu ključnu reč. Zato ćemo je u prenosivim primerima uvek pisati.

### Etapa 2 — CTE-jevi i rekurzivni upiti

**Planirano:** imenovanje i opseg CTE-ja, više zavisnih CTE-jeva, početni (_anchor_) i rekurzivni deo, uslovi zaustavljanja, ciklusi i razlike u evaluaciji i materijalizaciji. Postojeće [SQLite lekcije o CTE-jevima](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md) biće referenca, a nova lekcija će naglasiti šta treba imati na umu pri prelasku na PostgreSQL.

### Etapa 3 — Skupovne operacije

**Planirano:** `UNION`, `UNION ALL`, `INTERSECT` i `EXCEPT` — kako kombinuju rezultatne redove, kako se uklanjaju duplikati i zašto sistemi mogu različito da odrede tipove kombinovanih kolona. Ovo je posebno važno za razumevanje uloge `UNION ALL` u rekurzivnim CTE-jevima. Postojeća [SQLite lekcija o skupovnim operacijama](../sqlite_for_beginners/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md) ostaje praktična polazna tačka.

### Etapa 4 — Spajanje tekstualnih vrednosti

**Planirano:** operator `||`, funkcije `concat()` i `concat_ws()`, ponašanje sa `NULL` vrednostima i tipovima koji nisu tekst, kao i verzije SQLite-a koje podržavaju pojedine funkcije. Primeri će eksplicitno razdvojiti šta radi isto, a šta nije prenosivo.

### Etapa 5 — Prenosivost i praktičan prelazak

**Planirano:** pregled važnih razlika u imenima i citiranju identifikatora, tipovima i konverzijama, parametrima, datumima i vremenu, ograničavanju rezultata i radu klijenta sa bazom. Zatim ćemo iste namere proveravati nad SQLite-om i već podešenim PostgreSQL 19 klasterom; server ne treba ponovo instalirati.

## Veza sa postojećim kursem

- [SQLite `SELECT` lekcija](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md) već objašnjava osnovni oblik `SELECT` upita; ova staza ga povezuje sa PostgreSQL-om.
- [Plan prioriteta za SQLite](../sqlite_for_beginners/plan_ucenja/sta_je_vazno.md) objašnjava šta vredi savladati temeljno kao prenosivi SQL, a šta je dovoljno praktično razumeti kao SQLite posebnost.
- Svaka teorijska lekcija u ovoj stazi završava se kratkom vezom sa SQLAlchemy 2.0, ali SQLAlchemy neće zameniti učenje samog SQL-a.
- Za uporedne praktične lekcije i Chinook primere pogledaj
  [PostgreSQL oblast 02](../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md)
  i [SQLAlchemy PostgreSQL paket](../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md).

---
