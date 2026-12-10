# SQL osnove: od SQLite-a do PostgreSQL-a

Ova dopunska staza **pomaže da čitaš i sastavljaš `SQL` upite** i da postepeno prepoznaš **šta je zajedničko `SQLite`-u i `PostgreSQL`-u, a šta zavisi od konkretnog sistema.**

**NAPOMENA:** Ova staza **nije zamena** za postojeći [SQLite kurs](../sqlite_for_beginners/README.md) niti za praktičnu [PostgreSQL stazu](../postgresql_for_beginners/README.md). Ova staza služi **da poveže odgovarajuće lekcije iz oba sistema**, njihove odgovarajuće lekcije i daje teorijski most za paralelan rad u oba sistema. **Cilj je da se razvije sposobnost razumevanja i pisanja prenosivih `SQL` upita koji funkcionišu u oba okruženja.**

Glavno pravilo učenja je: **prvo razumi prenosivo značenje `SQLite`-a, a zatim nauči razlike u sintaksi, tipovima, funkcijama i okruženju**. Ne treba unapred pamtiti interne detalje oba sistema.

## Kako da koristiš materijale

1. Uči jednu oblast u paru: [SQLite lekciju oblasti 02](../sqlite_for_beginners/02_retriving_data_and_manipulating_data/README.md) i njen [PostgreSQL par](../postgresql_for_beginners/02_retriving_data_and_manipulating_data/README.md).

2. Za razumevanje **opšte strukture `SQL`-a** i **razlika u sintaksi i ponašanju `SQL`-a** između sistema koristi odgovarajuću **etapu iz ovog foldera.**

3. `SQLite` vežbe sa stvarnim podacima pokreći nad [radnom kopijom Chinook baze](../sqlite_for_beginners/playground/databases/chinook_practice.db), ne nad originalnom bazom.

4. Za `PostgreSQL` primere koji koriste **Chinook tabele** koristi namensku bazu `chinook_postgresql_practice`. Za male samostalne primere koristi `sql_learning`. Obe su na portu `5433`, a detalji za povezivanje su ispod.

---

## PostgreSQL lokalno

U ovom okruženju rade dva odvojena klastera:

- `PostgreSQL 19`, klaster `19/main`, port `5433`, sa bazom za vežbanje `sql_learning` (glavni klaster za ovu stazu)

- `PostgreSQL` Chinook praksa koristi zasebnu bazu `chinook_postgresql_practice` na istom portu; podešavanje i šema su opisani u [PostgreSQL Chinook vodiču](../postgresql_for_beginners/chinook/README.md).

- Postojeći `PostgreSQL 16`, klaster `16/main`, port `5432` je zadržan i ostavljen je netaknut, kako bi se omogućila kompatibilnost sa starijim projektima i testiranje u paralelnom okruženju.

---

### Osnovni pojmovi PostgreSQL okruženja

- `PostgreSQL server` je serverski deo sistema za upravljanje bazama podataka. On prihvata konekcije, proverava pristup, obrađuje SQL i čuva podatke. Klijentski alati, kao što su `psql` i aplikacije, šalju mu zahteve.

- `Cluster` (**klaster**) u PostgreSQL dokumentaciji je skup baza i objekata na nivou klastera kojima upravlja jedna PostgreSQL serverska instanca i koji se čuvaju u njenom direktorijumu podataka. To **ne znači nužno grupu više mrežnih servera**. U ovom Ubuntu okruženju oznake `16/main` i `19/main` identifikuju dve odvojene lokalne instance, svaku sa sopstvenim direktorijumom podataka, konfiguracijom, bazama i rolama.

- `Port` je broj na kome serverska instanca prihvata TCP konekcije. U ovom okruženju PostgreSQL 19 koristi `5433`, a PostgreSQL 16 koristi `5432` — podrazumevani PostgreSQL port. Više instanci može raditi na istom računaru kada imaju odvojene direktorijume podataka i različite lokalne krajnje tačke; pri TCP povezivanju ovde ih razlikujemo portom. Port pripada **serveru**, ne `psql` klijentu.

- `Database` (**baza**) je logička baza podataka unutar jednog klastera. Jedan klaster može sadržati više baza. Konekcija bira jednu bazu; običan SQL upit ne može direktno referencirati tabelu iz druge baze u istom klasteru. Za organizaciju tabela unutar jedne baze koriste se šeme. Uloge i neke administrativne postavke važe na nivou klastera, dok su tabele i drugi objekti šeme vezani za konkretnu bazu.

- `Schema` (**šema**) je imenski prostor unutar baze koji sadrži objekte, na primer tabele, poglede i funkcije. Šeme pomažu da se objekti organizuju i njihova imena razdvoje; šema nije zasebna baza. PostgreSQL često koristi šemu `public`, a `search_path` određuje u kojim šemama se traži nešifrovano ime objekta.

- `Role` (**uloga**) predstavlja PostgreSQL identitet za proveru pristupa i dodelu privilegija. Rola može imati pravo prijavljivanja (`LOGIN`) ili se koristiti za grupisanje privilegija. Reč `USER` u PostgreSQL-u je uobičajeno naziv za rolu koja može da se prijavi; `CREATE USER` je oblik `CREATE ROLE` sa pravom `LOGIN`. Rola mora postojati u klasteru na koji se povezuješ i mora imati dozvolu za izabranu bazu.

- `Unix socket` (**Unix-domain socket**) je lokalni IPC kanal između procesa na istoj mašini. Povezivanje preko putanje kao što je `/var/run/postgresql` ne koristi TCP, ali se i dalje povezuje na PostgreSQL server; serverov port određuje odgovarajući socket endpoint. Soket sam po sebi ne garantuje bržu ili sigurniju autentifikaciju — pravila pristupa i dalje određuje PostgreSQL.

- `Peer authentication` (**peer autentifikacija**) može se primeniti na lokalne Unix-socket konekcije. Server dobija identitet Linux korisnika koji je pokrenuo klijenta i proverava da li se on, eventualno uz mapiranje, poklapa sa traženom PostgreSQL rolom. To radi samo ako odgovarajuće pravilo postoji u `pg_hba.conf`; ne znači da svaki sistemski korisnik automatski ima PostgreSQL pristup ili superuser privilegije.

- `Superuser` je posebno privilegovana PostgreSQL rola koja može da obavlja većinu administrativnih operacija i zaobilazi mnoge uobičajene provere privilegija. Za svakodnevno učenje koristi običnu rolu sa potrebnim dozvolama; superuser nije potreban za `SELECT` upite.

Koristan mentalni model je: **klaster sadrži baze, baza sadrži šeme, a šeme sadrže tabele i druge objekte**. PostgreSQL role upravljaju pristupom na nivou klastera i objekata:

```mermaid
flowchart TD
    c19["PostgreSQL 19 / klaster 19/main<br/>port 5433"] --> db1["sql_learning"]
    c19 --> db2["chinook_postgresql_practice"]
    c16["PostgreSQL 16 / klaster 16/main<br/>port 5432"] --> db3["baze klastera 16"]
    db1 --> s1["šema"]
    db2 --> s2["šema"]
    s1 --> o1["tabele i drugi objekti"]
    s2 --> o2["tabele i drugi objekti"]
    r["PostgreSQL role i privilegije"] -. "kontrolišu pristup" .-> db1
    r -. "kontrolišu pristup" .-> db2
    r -. "kontrolišu pristup" .-> db3
```

### `psql` i PostgreSQL server nisu isto

`PostgreSQL` je sistem baze podataka; `psql` je **klijentski program za komandnu liniju**. `psql` može da se pokrene u više terminala i svaki put uspostavlja klijentsku konekciju ka odabranom serveru. Ne čuva bazu, ne pokreće sam PostgreSQL server i ne sluša na portu servera: šalje SQL serveru, a server vraća rezultate i poruke o greškama.

U ovom okruženju postoje dve različite serverske instance:

| PostgreSQL server | Lokalni klaster | Port | Primer baze za ovu stazu                      |
| ----------------- | --------------- | ---: | --------------------------------------------- |
| PostgreSQL 19     | `19/main`       | 5433 | `sql_learning`, `chinook_postgresql_practice` |
| PostgreSQL 16     | `16/main`       | 5432 | postojeće baze starijih projekata             |

Ove instance imaju **odvojene podatke i role**. Ime baze na portu `5433` ne označava automatski bazu istog imena na `5432`; moraš izabrati pravi server, bazu i rolu. Sam port ne daje pristup — izabrana baza i rola moraju postojati, a konfiguracija autentifikacije mora dozvoliti konekciju.

Primer koji se koristi u ovom kursu:

```bash
psql -h /var/run/postgresql -p 5433 -d sql_learning
```

- `psql` pokreće klijentski alat.
- `-h /var/run/postgresql` bira direktorijum lokalnih Unix socket-a, pa ova komanda ne koristi TCP.
- `-p 5433` bira PostgreSQL server koji koristi port `5433`; za socket konekciju time se bira odgovarajući lokalni socket, a ne „port na `psql`-u“.
- `-d sql_learning` bira bazu kojoj će klijent pokušati da pristupi.

Kada se koristi TCP, `-h` je ime ili adresa servera, na primer `localhost`; tada `-p` je TCP port na kom server sluša. `psql --version` prikazuje verziju **klijentskog programa**, a `SELECT version()` prikazuje verziju **servera na koji si se stvarno povezao**.

Za prvi dan je dovoljno da razlikuješ server od klijenta, klaster od baze i bazu od šeme, kao i da proveriš port pre rada. Pojmove poput indeksa, planera i transakcija možeš koristiti kao rečnik dok ih detaljno obrađuješ u kasnijim lekcijama.

### SQL pojmovi koji će se obrađivati u narednim etapama

- `CTE` (**Common Table Expression**) je imenovani upit definisan u `WITH` delu i dostupan u okviru jedne SQL naredbe. Nije trajna tabela niti se nužno materijalizuje kao privremena tabela; PostgreSQL planer može da ga obradi različito u zavisnosti od upita i verzije.

- `Rekurzivni CTE` je `CTE` čiji rekurzivni deo koristi rezultat prethodnog koraka. Uz uslov zaustavljanja može da obradi hijerarhijske podatke, kao što su stabla i organizacione strukture. Nije potreban za početne `SELECT` vežbe.

- `Data-modifying CTE` je `INSERT`, `UPDATE` ili `DELETE` smešten u `WITH` delu PostgreSQL naredbe. Može se kombinovati sa ostatkom naredbe, a `RETURNING` omogućava prosleđivanje redova koje je promena vratila. To je napredniji obrazac, ne obična privremena tabela i ne zamena za razumevanje transakcija.

- `Skupovne operacije` (`UNION`, `INTERSECT`, `EXCEPT`) kombinuju rezultatne redove više upita. `UNION` po podrazumevanom ponašanju uklanja duplikate, dok `UNION ALL` čuva sve redove; `INTERSECT` vraća zajedničke redove, a `EXCEPT` redove iz levog rezultata koji nisu u desnom. Upareni upiti moraju imati isti broj kolona odgovarajućih, međusobno kompatibilnih tipova. To su operacije nad skupovima rezultata, ne agregatne funkcije.

- `Indeks` je dodatna struktura koja može da pomogne nekim upitima. Može zauzimati prostor i usporiti upise jer se održava pri promenama podataka; planer ne mora da ga koristi i sekvencijalni prolaz može biti bolji izbor. PostgreSQL ima više pristupnih metoda, kao što su `B-tree`, `Hash`, `GiST`, `GIN` i `BRIN`; detalje treba učiti uz konkretne potrebe upita, ne napamet unapred.

- `Sekvencijalno skeniranje` (`Sequential Scan`) čita redove tabele sekvencijalno i proverava uslov. Nije automatski loš plan: može biti najbrži za malu tabelu ili upit koji vraća veliki deo redova. Planer bira pristup na osnovu procena, statistika, selektivnosti uslova i troškova.

- `Plan izvršenja` opisuje operacije koje PostgreSQL planer namerava da koristi. `EXPLAIN` prikazuje procenjeni plan; `EXPLAIN ANALYZE` stvarno izvršava naredbu i dodaje izmerene podatke, poput trajanja i broja redova. Zato `EXPLAIN ANALYZE` nad `INSERT`, `UPDATE` ili `DELETE` zaista menja podatke ako nije zaštićen odgovarajućom transakcijom. Za početne vežbe koristi ga samo nad upitima za čitanje.

- `Transakcija` grupiše jednu ili više naredbi u jedinicu rada. `BEGIN` započinje eksplicitnu transakciju, `COMMIT` potvrđuje njene izmene, a `ROLLBACK` odbacuje **još nepotvrđene** izmene. `ROLLBACK` ne može da poništi već potvrđen `COMMIT`. U `psql`-u je podrazumevano uključen autocommit, pa se naredbe van eksplicitne transakcije potvrđuju pojedinačno. PostgreSQL podržava konkurentan rad uz MVCC i zaključavanja; sama upotreba transakcije ne znači da svaki konflikt nestaje.

---

### Povezivanje na novu bazu

Pre nego što se povežeš na novu bazu, uveri se da je PostgreSQL 19 server pokrenut na portu `5433`, pa izaberi bazu `sql_learning`. Konekcija zahteva i PostgreSQL rolu koja postoji u tom klasteru i ima pristup toj bazi.

Poveži se na novu bazu sa sledećom komandom:

```bash
psql -h /var/run/postgresql -p 5433 -d sql_learning
```

Ova komanda koristi **lokalni Unix socket**. Ako `pg_hba.conf` za tu konekciju određuje `peer` autentifikaciju, server proverava sistemski identitet procesa koji je pokrenuo `psql` i mapira ga na traženu PostgreSQL rolu. To ne garantuje pristup samo zato što si pokrenuo `psql`: rola i dozvole moraju biti odgovarajuće. Za ove `SELECT` vežbe superuser nije potreban.

U `psql` promptu možeš da proveriš vezu i serversku verziju:

```sql
\conninfo
SELECT current_database(), current_user, version();
\q
```

`psql --version` prikazuje **verziju klijenta**, ne nužno servera. `SELECT version()` prikazuje verziju servera na koji si se povezao, a `\conninfo` pokazuje detalje aktivne konekcije. Navedi port u komandama da ne pomešaš PostgreSQL 19 na `5433` sa PostgreSQL 16 na `5432`. `\conninfo` i `\q` su `psql` meta-komande, a `SELECT` je SQL.

---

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

- Za teorijski par SQLite operatora iz oblasti 04, pogledaj [PostgreSQL operator lekcije](../postgresql_for_beginners/04_postgresql_operators/README.md). Materijal se dodaje postepeno, počevši od `BETWEEN`.

---
