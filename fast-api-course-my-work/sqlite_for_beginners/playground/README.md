# Playground — prostor za vežbanje

Ovde rešavaj praktične zadatke iz lekcija. Teorijski materijali ostaju u svojim oblastima. Odgovore i upite čuvaj u odgovarajućim fajlovima ispod `sql/` ili `cli/`.

## Struktura

```text
playground/
├── databases/
│   ├── README.md
│   ├── chinook_practice.db            # lokalna kopija Chinook baze
│   ├── brightwater_practice.db        # lokalna kopija Brightwater baze
│   └── sandbox.db                     # lokalna probna baza za eksperimente
├── cli/                               # beleške i vežbe za SQLite CLI alat
│   ├── README.md
│   ├── 01_what_is_sqlite3_tool.txt
│   ├── 02_some_commonly_used_sqlite3_commands.txt
│   ├── 03_sqlite_dump_command.txt
│   ├── 04_sqlite_schema_and_drop_table.txt
│   ├── 05_brightwater_cli_setup_and_tour.txt
│   └── 06_create_delete_in_memory_database.txt
└── sql/                               # SQL skripte za vežbe iz lekcija
    ├── 00_intro/
    ├── 02_retriving_data_and_manipulating_data/
    ├── 03_creating_database_tables_updating_data_deleting_records/
    ├── 04_some_sqlite_operators/
    ├── 05_table_joins/
    ├── 06_sqlite_aggregate_functions/
    ├── 07_course_updates_intro/
    ├── 08_querying_data_UPDATED/
    └── 09_joining_and_relationships_UPDATED/
```

Fajlovi `sql/` i `cli/` prate lekcije. SQL skripte sadrže proverene primere, rešenja i komentare za samostalnu proveru; prvo pokušaj zadatak bez gledanja rešenja.

Oblasti `02`, `04`, `05` i `06` imaju i uparene ORM primere u [`sqlalchemy_chinook/playground/`](../sqlalchemy_chinook/playground/), koji se izvršavaju nad Chinook kopijom read-only.

Za oblasti `07`, `08` i `09`, SQLAlchemy primeri nalaze se u [Brightwater playground-u](../sqlalchemy_brightwater/playground/) i povezani su sa [SQL skriptama](./sql/) iz pojedinačnih lekcija.

Uputstvo za pokretanje je u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**Tekstualne i dijagramske zadatke rešavaj u komentarima ili svojim beleškama.**

---

## Priprema baza

Originalne Chinook i Brightwater baze ostaju neizmenjene. Vežbaj na lokalnim kopijama. Fajlovi baza i njihovi `SQLite journal/WAL` prateći fajlovi su isključeni iz `Git`-a, dok su `SQL skripte` i `README` fajlovi verzionisani što omogućava praćenje promena u vežbama.

Prvi put napravi kopiju i praznu bazu iz root-a repozitorijuma, nakon provere da ciljni fajlovi još ne postoje:

```bash
mkdir -p fast-api-course-my-work/sqlite_for_beginners/playground/databases
cp fast-api-course-my-work/sqlite_for_beginners/chinook/chinook.db fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/databases/sandbox.db
```

Poslednja komanda otvara SQLite CLI i kreira `sandbox.db` ako ne postoji. Izađi iz CLI-ja komandom `.quit`. Komanda `cp` prepisuje postojeće odredište; nemoj je ponavljati radi resetovanja bez provere sadržaja i izričitog dogovora.

Detalji o lokalnim bazama i kreiranju Brightwater kopije nalaze se u [databases/README.md](./databases/README.md). Postojeće radne baze ne menjaj niti prepisuj bez prethodne provere i dogovora.

---

## Rad na SQL vežbama

1. Otvori teorijsku lekciju i pročitaj zadatke u odeljku **Vežbe**.
2. Otvori istoimeni `.sql` fajl u odgovarajućem podfolderu `sql/`. Za oblasti 02, 04, 05 i 06 prati i link ka uparenom `.py` primeru u teorijskom fajlu ili [SQLAlchemy Chinook README-u](../sqlalchemy_chinook/README.md).

3. Prvo pokušaj svaki zadatak samostalno. Zatim pokreni odgovarajući SQL blok da proveriš rezultat; tekstualne ili dijagramske odgovore dopiši u komentarima ili svojim beleškama.

4. Izaberi bazu prema vrsti vežbe:
   - **Oblast 00:** `01_what_is_sqlite.sql` i `03_how_to_connect_to_sqlite.sql` su provere za Chinook kopiju; `02_attaching_sample_database_to_sqlite.sql` i `04_database_concepts.sql` pokreći iz root-a u svežoj `:memory:` konekciji. Skripta 02 priključuje postojeće Chinook fajlove kao read-only; skripta 04 pravi i popunjava sopstvene tabele samo u memoriji.

   - **Oblasti 02, 04, 05 i 06** sadrže upite za čitanje **Chinook baze**. Koristi `databases/chinook_practice.db` samo za čitanje. Agregatne funkcije u oblasti 06 uključuju i CTE primere nad privremenim vrednostima, ali ne menjaju bazu.

   - **Oblast 03** kreira tabele i menja ili briše podatke. Za CLI otvori novu memorijsku bazu iz root-a repozitorijuma:

   ```bash
   sqlite3 :memory:
   ```

   U SQLTools-u koristi namensku novu/praznu probnu bazu, nikada Chinook ili bazu aplikacije. Postojeću `databases/sandbox.db` ne smatraj automatski praznom i ne menjaj je ili resetuj bez izričitog dogovora. SQL skripte oblasti 03 nisu namenjene za pokretanje više puta nad istom već popunjenom bazom.

5. U SQLite CLI-ju pokreni odgovarajuću skriptu komandom `.read`, na primer za oblast 02:

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.sql
   ```

   **Primer iz oblasti 03, koji treba pokrenuti u svežoj `:memory:` konekciji:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.sql
   ```

   **Primer iz oblasti 04:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/04_some_sqlite_operators/01_sqlite_BETWEEN_operator.sql
   ```

   **Primer iz oblasti 05:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/05_table_joins/01_sqlite_LEFT_join.sql
   ```

   **Primer iz oblasti 06:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/06_sqlite_aggregate_functions/01_introduction_to_sqlite_aggregate_functions.sql
   ```

   **Primer iz oblasti 09, nakon što je Brightwater radna kopija otvorena read-only:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql
   ```

   **Primer iz oblasti 09, lekcija 03 (SQLite 3.39.0 ili noviji):**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.sql
   ```

   **Primer iz oblasti 09, lekcija 04:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql
   ```

   **Primer iz oblasti 09, lekcija 05:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql
   ```

   **Primer iz oblasti 09, lekcija 06 (SQLite 3.44.0 ili noviji za uređeni `GROUP_CONCAT`):**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.sql
   ```

   **Primer iz oblasti 09, lekcija 07:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/07_subqueries.sql
   ```

   **Primer iz oblasti 09, lekcija 08:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql
   ```

   **Primer iz oblasti 09, lekcija 09:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql
   ```

   **Primer iz oblasti 09, završni projekat:**

   ```sql
   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.sql
   ```

6. Materijali za ažurirani kurs:
   - Oblast `07_course_updates_intro` koristi Brightwater radnu kopiju za čitanje.
   - Skripte `03_set_up_sqlite.sql`, `04_open_the_brightwater_database.sql` i `05_tour_of_DB_browser_for_SQlite.sql` su read-only.

   - `06_create_and_delete_database.sql` kreira tabelu i unosi probni red, zato ga pokreći **isključivo u novoj `sqlite3 :memory:` konekciji**.

   - Oblast `08_querying_data_UPDATED` sadrži po jednu read-only SQL skriptu za svaku od devet lekcija. Koristi `brightwater_practice.db` otvorenu sa `-readonly` a **SQL fajlove možeš izvršavati pojedinačno ili učitati pomoću `.read`.**

   - Oblast `09_joining_and_relationships_UPDATED` ima devet SQL skripti **za lekcije 02–10**.

   - **Uvodna lekcija 01** ima provere ključeva u teoriji i SQLAlchemy primer. Otvori `brightwater_practice.db` sa `-readonly`.

   - **Skripta za lekciju 03** koristi `RIGHT JOIN` i `FULL OUTER JOIN`, pa zahteva SQLite 3.39.0 ili noviji.

   - Uređeni `GROUP_CONCAT` u **skripti lekcije 06** zahteva SQLite 3.44.0 ili noviji.

   - SQLAlchemy primeri oblasti 07–09 koriste read-only Brightwater radnu kopiju, osim lekcije 07/06, koja namerno pravi zasebnu bazu u memoriji. Koristi komandu i pregled primera iz [Brightwater README-a](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

   - CLI tokovi za upoznavanje Brightwater-a i memorijsku bazu opisani su u `cli/05_brightwater_cli_setup_and_tour.txt` i `cli/06_create_delete_in_memory_database.txt`. Drugi fajl ne otvara niti pravi memorijsku bazu: najpre pokreni `sqlite3 :memory:` iz Bash-a, pa tek onda učitaj `.txt` fajl pomoću `.read`.

---

## SQLAlchemy 2.0 vežbe za oblast 02

Devet Python primera u `../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/` prati devet teorijskih lekcija oblasti 02. Svaki `.py` fajl je ORM pandan istoimenoj SQL vežbi: pokreni ga iz korena repozitorijuma preko komande iz [SQLAlchemy Chinook README-a](../sqlalchemy_chinook/README.md). Primeri koriste `SessionLocal` i `chinook_practice.db` u read-only režimu; ne prosleđuj im drugu bazu i ne pozivaju `create_all()`.

**Za oblast 04** postoji pet primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/04_some_sqlite_operators/), po jedan za svaku lekciju. Pokretanje je opisano u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-04--operatori). I oni koriste istu read-only konekciju; SQL skripte i Python primeri dopunjuju jedni druge.

**Za oblast 05** postoji četiri primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/05_table_joins/), po jedan za svaku lekciju. Pogledaj komande u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-05--spajanje-tabela); primeri koriste read-only Chinook `SessionLocal`.

**Za oblast 06** postoji devet primera u [SQLAlchemy Chinook playground-u](../sqlalchemy_chinook/playground/06_sqlite_aggregate_functions/), po jedan za svaku lekciju. Pogledaj komandu za pokretanje i opis rubnih slučajeva u [SQLAlchemy README-u](../sqlalchemy_chinook/README.md#oblast-06--agregatne-funkcije). Primeri koriste read-only Chinook `SessionLocal`; CTE primeri rade nad izrazima u upitu i ne menjaju postojeće tabele.

---

## Pre pokretanja SQL skripti

Pre nego što učitaš SQL skriptu pomoću `.read`, uveri se da je SQLite CLI pokrenut nad odgovarajućom bazom. Ako koristiš memorijsku bazu, pokreni:

```bash
sqlite3 :memory:
```

Zatim možeš učitati skriptu:

```sql
.read putanja/do/tvoje/skripte.sql
```

**NAPOMENA:** Putanje u primerima su date u odnosu na root repozitorijuma. Ako radiš u GUI ekstenziji, otvori `.sql` fajl i izvrši upit nad povezanom bazom. Oblast 01 se vežba kroz fajlove u `cli/`; oni sadrže dot-komande, a ne SQL skripte.

Pre `.read` komande, SQLite CLI mora već biti pokrenut nad bazom. Kada vidiš SQLite prompt, na primer `SQLite>`, možeš odmah uneti SQL upit i pritisnuti Enter:

```sql
SELECT Name
FROM artists
LIMIT 5;
```

SQL naredbu završi tačka-zarezom `;`. `.read` je SQLite CLI komanda koja učitava i izvršava linije iz fajla u toj istoj konekciji; ona nije Bash komanda i ne unosi se pre pokretanja `sqlite3`. Ekstenzija fajla (`.txt` ili `.sql`) sama po sebi ne određuje sadržaj ni ponašanje — važno je da fajl sadrži važeće CLI komande ili SQL naredbe.

---

## Rad na SQLite CLI vežbama

Fajlovi u `cli/` služe za beleženje komandi koje počinju tačkom, kao što su `.tables`, `.schema`, `.mode` i `.dump`. To su komande SQLite alata, a ne SQL naredbe; pokreći ih u SQLite CLI-ju, ne kao obične SQL upite u editoru.

Pregled svake skripte i odgovarajuće konekcije nalazi se u [CLI README-u](./cli/README.md). Možeš ih izvršavati pojedinačno ili učitati tekstualni fajl iz CLI-ja pomoću `.read`, na primer:

```sql
.read fast-api-course-my-work/sqlite_for_beginners/playground/cli/02_some_commonly_used_sqlite3_commands.txt
```

Za vežbe iz oblasti 03, [04_sqlite_schema_and_drop_table.txt](./cli/04_sqlite_schema_and_drop_table.txt) koristi `.tables` i `.schema` za pregled DDL-a, zatim demonstrira `DROP TABLE` unutar transakcije i vraćanje šeme sa `ROLLBACK`. Pokreni je iz nove `sqlite3 :memory:` konekcije.

`01_what_is_sqlite3_tool.txt` i `02_some_commonly_used_sqlite3_commands.txt` sadrže bezbedne provere nad Chinook kopijom; druga skripta uključuje i uspešan upit bez rezultata. \

U CLI-ju 3.54.1 interaktivna kombinacija `.headers on` i praznog CSV rezultata ne prikazuje zaglavlje; teorijska lekcija pokazuje `-header` kao alternativu kada je zaglavlje potrebno.

`03_sqlite_dump_command.txt` proverava bazu, a granični slučaj prazne tabele demonstrira se u odvojenoj memorijskoj sesiji.

Beleške u `cli/` služe za vežbe komandnog alata. Rešenja redovnih SQL vežbi čuvaj u odgovarajućim `.sql` fajlovima u `playground/sql/`; možeš ih pokrenuti pojedinačno na promptu ili učitati pomoću `.read`.

Vežbe koje izvoze fajlove (na primer CSV ili SQL dump) pokreći iz root-a repozitorijuma i čuvaj rezultate u `playground/`. Pre nego što ih dodaš u Git, proveri da ne sadrže nepotrebne ili osetljive podatke.

---

## Napomene

- Uvek proveri da li su fajlovi koje učitavaš u CLI validni i da ne sadrže osetljive podatke.
- Koristi `.read` za učitavanje skripti kako bi se izbegle greške pri ručnom kucanju komandi.
- Za SQL vežbe koristi odvojene `.sql` fajlove i pokreći ih u odgovarajućim sesijama SQLite CLI-ja.

- Kada izvoziš rezultate u fajlove, uvek proveri putanje i sadržaj kako bi izbegao prepisivanje važnih podataka ili curenje osetljivih informacija.

- Redovno proveravaj verziju SQLite CLI-ja koju koristiš, jer se ponašanje komandi i podrška za određene opcije može razlikovati između verzija.

- Uvek testiraj svoje skripte u čistoj sesiji kako bi izbegao neželjene posledice prethodnih komandi ili promena u bazi.
- Prati dobre prakse verzionisanja i čuvanja rezervnih kopija važnih podataka pre izvođenja destruktivnih operacija kao što su `DROP TABLE` ili `DELETE`.

---
