# 02 — PostgreSQL klaster, baze, šeme i role

## Cilj lekcije

U ovoj lekciji ćeš **temeljno razdvojiti** četiri pojma koja se često mešaju: **klaster**, **bazu**, **šemu** i **rolu**. Razumećeš gde se nalaze `PostgreSQL` **objekti** (_tabele_, _pogledi_, _funkcije_, _tipovi_ i _drugi objekti baze_), kako se **bira baza pri povezivanju** i zašto **šema nije isto što i baza ili korisnički nalog**.

Primeri su samo za čitanje i koriste `PostgreSQL 19` na **portu** `5433`, **bazu** `sql_learning` i **lokalnu konekciju** preko `Unix socket`-a.

`PostgreSQL 16` na **portu** `5432` predstavlja **odvojen klaster** sa svojim **bazama** i **rolama**.

**Napomena:** Za potrebe ove lekcije koristi isključivo port `5433` i nemoj menjati port za vežbe iz ove lekcije.

---

## Klaster: skup baza kojima upravlja jedna PostgreSQL instanca

**PostgreSQL klaster baze podataka** je skup baza i objekata na nivou klastera, kao što su role, kojima upravlja jedna pokrenuta PostgreSQL serverska instanca. Klaster je povezan sa svojim direktorijumom podataka (_data directory_); tablespace-ovi mogu da smeste neke datoteke na drugim lokacijama, a one su i dalje deo istog klastera.

U kontekstu ovog kursa reč _klaster_ ne znači više servera povezanih radi replikacije ili visoke dostupnosti; odnosi se na skup baza kojim upravlja jedna PostgreSQL instanca. Softverska instalacija određene verzije, kao što su PostgreSQL 16 ili 19, nije isto što i pokrenuta instanca: instalacija obezbeđuje programe, a instanca je pokrenuti server koji radi nad konkretnim klasterom. Više detalja o toj razlici i primerima iz ovog računara nalazi se u [Odgovoru 2 u Q&A za Dan 02](../pitanja_i_odgovori_postgresql/dan_02.md#odgovor-2).

Na ovom računaru postoje dve odvojene PostgreSQL instance: PostgreSQL 19, označen kao `19/main`, koristi port `5433`, dok PostgreSQL 16, označen kao `16/main`, koristi port `5432`. Imaju odvojene direktorijume podataka, baze i role. U komandi za ovu lekciju `-p 5433` bira endpoint PostgreSQL 19 instance, a `-d sql_learning` bira bazu unutar nje. Parametri `psql` komande i razlika između TCP i Unix socket konekcije obrađeni su u [lekciji 03](./03_connecting_to_postgresql_with_psql.md).

Ako baze istog imena postoje u oba klastera, to su i dalje odvojene baze sa različitim podacima, šemama i rolama.

---

## Baza: logički prostor unutar klastera

**Baza** (`database`) je logička celina unutar klastera. PostgreSQL klaster može da sadrži više baza, na primer `sql_learning` i `chinook_postgresql_practice`. Svaka baza ima svoje šeme, tabele, poglede, funkcije i druge objekte baze.

PostgreSQL sesija je povezana sa jednom izabranom bazom, a `\connect` odnosno `\c` u `psql`-u menja bazu te konekcije. Detaljno poređenje sa SQLite `ATTACH DATABASE` obrađeno je u [lekciji 04](./04_postgresql_switching_databases_vs_sqlite_attach.md).

Kreiranje baze je administrativna promena klastera i zahteva odgovarajuće privilegije. Ova lekcija ništa ne kreira; koristi postojeću bazu `sql_learning` za pregled pojmova.

---

## Šema: imenski prostor unutar baze

**Šema** (`schema`) je imenski prostor unutar jedne baze. Ona sadrži objekte kao što su tabele, pogledi, funkcije i tipovi. Jedna baza može da sadrži više šema, a ime tabele je u bazi jedinstveno samo unutar svoje šeme. Zato dve različite šeme mogu da imaju tabele sa istim imenom, na primer `sales.orders` i `archive.orders`.

Uobičajene PostgreSQL šeme su `public`, `pg_catalog` i `information_schema`, ali njihova dostupnost i privilegije zavise od podešavanja baze. Šema `public` nije zasebna baza. `information_schema` i `pg_catalog` izlažu informacije o objektima i funkcijama PostgreSQL-a; nisu mesta za kursne tabele.

Kada u upitu navedeš samo ime tabele, PostgreSQL koristi podešavanje `search_path` da odredi u kojim šemama će je tražiti. Možeš da kvalifikuješ ime šemom i tako preciziraš objekat, na primer `public.orders`. `current_schema()` prikazuje trenutnu šemu, a `SHOW search_path;` prikazuje redosled pretrage. Šema je korisna za organizovanje i razdvajanje imena, ali sama po sebi nije bezbednosna granica: pristup kontrolišu privilegije na bazi, šemi i objektima. Dozvola `USAGE` nad šemom, na primer, sama po sebi ne daje dozvolu `SELECT` nad svakom tabelom u njoj.

---

## Rola: identitet i privilegije

**Rola** (`role`) je PostgreSQL identitet koji može da poseduje objekte i dobije privilegije. Rola može imati pravo prijavljivanja (`LOGIN`), ili može služiti kao grupa privilegija koju druge role nasleđuju. `CREATE USER` je oblik `CREATE ROLE` koji podrazumeva `LOGIN`; samo postojanje role ne znači da ona može da se prijavi.

Role se definišu na nivou klastera, pa ih dele baze unutar istog klastera, ali ne i drugi odvojeni klasteri. To ne znači da svaka rola može da se poveže na svaku bazu ili da čita svaku tabelu: privilegije određuju da li rola sme da se poveže sa bazom, koristi šemu ili pristupi određenom objektu. PostgreSQL rola nije isto što i Linux korisnik. Lokalna `peer` autentifikacija može da proveri identitet klijentskog Linux procesa prema traženoj PostgreSQL roli ili podešenom mapiranju; autentifikacija i dozvole su odvojene provere. Detalji su u [Odgovoru 1 u Q&A za Dan 02](../pitanja_i_odgovori_postgresql/dan_02.md#odgovor-1) i u [lekciji 03](./03_connecting_to_postgresql_with_psql.md).

Pregled uloge ne zahteva menjanje podešavanja. U SQL upitu možeš da vidiš aktivnu rolu pomoću `current_user`; u `psql`-u `\du` prikazuje role dostupne u klasteru. Ova lekcija ne pravi nove role, ne menja lozinke i ne dodeljuje privilegije.

---

## Hijerarhija i veze između pojmova

Pojednostavljen model ovog kursa je: instanca upravlja klasterom; klaster sadrži baze i role; baza sadrži šeme, a šeme tabele i druge objekte. Svaki odvojeni klaster ima sopstvene role, a privilegije tih rola kontrolišu pristup bazama i njihovim objektima.

```mermaid
flowchart TD
    i19["PostgreSQL 19 instanca<br/>konfigurisan port: 5433"] --> c19["Klaster PostgreSQL 19"]
    c19 --> db1["sql_learning"]
    c19 --> db2["chinook_postgresql_practice"]
    c19 --> roles19["Role klastera 19"]
    i16["PostgreSQL 16 instanca<br/>konfigurisan port: 5432"] --> c16["Odvojeni klaster PostgreSQL 16"]
    c16 --> db3["Baze klastera 16"]
    c16 --> roles16["Role klastera 16"]
    db1 --> s1["Šeme"]
    db2 --> s2["Šeme"]
    s1 --> o1["Tabele i drugi objekti"]
    s2 --> o2["Tabele i drugi objekti"]
    roles19 -. "privilegije kontrolišu pristup" .-> db1
    roles19 -. "privilegije kontrolišu pristup" .-> db2
    roles16 -. "privilegije kontrolišu pristup" .-> db3
```

PostgreSQL reč _klaster_ može da se koristi i u kontekstu više servera, replikacije ili visoke dostupnosti. U ovoj lekciji i lokalnim putanjama `16/main` i `19/main` koristi se značenje PostgreSQL klastera baza kojim upravlja jedna server instanca; napredni sistemi visoke dostupnosti nisu tema.

---

## Provera pojmova u `psql`-u

Poveži se na `sql_learning` u PostgreSQL 19 klasteru:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

Ove `psql` meta-komande prikazuju različite nivoe:

```text
\conninfo
\l
\dn
\du
```

`\conninfo` prikazuje aktivnu konekciju; `\l` prikazuje baze vidljive u klasteru na koji si povezan; `\dn` prikazuje šeme u trenutno izabranoj bazi; `\du` prikazuje role klastera. Meta-komandama ne dodaješ tačka-zarez.

`\dt` prikazuje tabele koje odgovaraju trenutnom `search_path`. Ako nijedna tabela ne odgovara, `psql` prikazuje `Did not find any tables.` To je informativna poruka da nema rezultata za tu meta-komandu, a ne greška SQL upita niti dokaz da konekcija ili baza ne postoje. `\dt` nije potpuni pregled svih objekata u svim šemama; za pregled tabela u svim šemama koristi `\dt *.*`, a za pojedinačnu šemu obrazac poput `\dt public.*`.

CLI i SQL vežbe ove lekcije su samo za čitanje i ne kreiraju tabele. Upit nad `information_schema.tables` može da vrati `(0 rows)` kada nema trajnih korisničkih tabela koje odgovaraju filteru; to ne znači da se kursne vežbe brišu zatvaranjem konekcije. Samo objekti kreirani kao privremeni (`TEMP`) vezani su za sesiju i nestaju njenim završetkom.

Iste informacije možeš da proveriš SQL upitima koji samo čitaju sistemske poglede i kataloge:

```sql
SELECT current_database() AS database_name,
       current_schema() AS current_schema,
       current_user AS current_role;

SHOW search_path;

SELECT schema_name
FROM information_schema.schemata
ORDER BY schema_name;

SELECT rolname, rolcanlogin
FROM pg_roles
WHERE rolname = current_user;
```

`information_schema.schemata` prikazuje šeme vidljive kroz standardni informacioni interfejs. `pg_roles` je PostgreSQL katalog; uslov `rolname = current_user` ograničava primer na rolu aktivne sesije. Ovi upiti ne menjaju sistemske kataloge ni privilegije.

U [CLI vežbi za ovu lekciju](../playground/cli/02_postgresql_cluster_database_schema_roles.txt) možeš uporediti `\l`, `\dn` i `\du` sa SQL upitima, a zatim opciono isprobati `\dt` u `psql` promptu. Skripta je samo za čitanje i ne pravi šeme, tabele, baze niti role.

---

## PostgreSQL i SQLite: različita hijerarhija

| Pojam                    | PostgreSQL                                                                         | SQLite u tipičnom kursnom radu                                                                      |
| ------------------------ | ---------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Glavna jedinica čuvanja  | Server klaster sadrži više logičkih baza                                           | Glavna baza je obično fajl koji otvara konekcija                                                    |
| Organizacija objekata    | Baza sadrži šeme, a šeme tabele i druge objekte                                    | SQLite CLI izlaže glavnu bazu kao `main`; tabele pripadaju bazi ili priključenom aliasu             |
| Role                     | PostgreSQL role upravljaju identitetima, vlasništvom i privilegijama u klasteru    | SQLite fajl nema ugrađene PostgreSQL role; pristup fajlu i aplikaciona pravila su drugačiji slojevi |

Razlika između PostgreSQL `\connect` i SQLite `ATTACH DATABASE` obrađena je u [lekciji 04](./04_postgresql_switching_databases_vs_sqlite_attach.md); ovde je dovoljno da zapamtiš hijerarhiju klaster–baza–šema.

---

## Vežbe za samostalnu proveru

Pokreni [02_postgresql_cluster_database_schema_roles.txt](../playground/cli/02_postgresql_cluster_database_schema_roles.txt) kroz `psql` u bazi `sql_learning` na portu `5433`. Vežba ne menja podatke.

1. Na osnovu `\conninfo` utvrdi port, trenutno izabranu bazu i rolu.
2. Uporedi rezultate `\l`, `\dn`, `\du` i `\dt`. Za svaki rezultat navedi da li opisuje klaster, bazu, šemu, rolu ili tabelu.
3. Prikaži `current_database()`, `current_schema()` i `current_user`. Objasni zašto ove vrednosti opisuju različite stvari.
4. Proveri `search_path` i objasni kako PostgreSQL pronalazi nešifrovano ime tabele.
5. Objasni zašto ista rola u klasterima PostgreSQL 16 i PostgreSQL 19 predstavlja dva nezavisna identiteta.
6. Objasni zašto rola može postojati u klasteru, a ipak nemati pravo povezivanja na neku bazu ili čitanja neke tabele.
7. Navedi šta bi promenio u komandi za povezivanje da bi izabrao drugi klaster, a šta da bi izabrao drugu bazu u istom klasteru.

---

## Provera razumevanja

**1. Šta znači PostgreSQL _database cluster_ i zašto ne mora da znači grupu više servera?**

**Odgovor:** PostgreSQL _database cluster_ je skup baza i objekata na nivou klastera kojima upravlja jedna pokrenuta PostgreSQL serverska instanca. U ovoj lekciji taj naziv ne znači grupu više servera radi visoke dostupnosti. Klaster je povezan sa svojim direktorijumom podataka; tablespace-ovi mogu smestiti neke datoteke na drugim lokacijama, ali ih to ne pretvara u zaseban klaster.

**2. Koja je razlika između klastera i baze?**

**Odgovor:** Klaster je skup baza i objekata na nivou klastera kojima upravlja jedna PostgreSQL instanca, dok je baza pojedinačna logička celina unutar tog klastera. Baza sadrži svoje šeme i objekte; klaster obuhvata više takvih baza i globalne objekte kao što su role.

**3. Zašto baza može sadržati više šema?**

**Odgovor:** Baza može sadržati više šema radi logičke organizacije tabela i drugih objekata, grupisanja povezanih objekata i izbegavanja konflikata imena. Šeme mogu biti deo kontrole pristupa, ali nisu same po sebi bezbednosna granica: za stvarni pristup potrebne su odgovarajuće privilegije na šemi i konkretnim objektima.

**4. Kako se šema razlikuje od zasebne baze?**

**Odgovor:** I baza i šema su logički nivoi organizacije, ali baza je viša celina unutar klastera, dok je šema imenski prostor unutar jedne baze. Baza sadrži šeme i objekte, a šema grupiše objekte kao što su tabele i funkcije. Šema ne može postojati izvan baze. PostgreSQL baza nije jedan samostalan fajl poput tipične SQLite baze; njeni podaci se čuvaju kroz PostgreSQL direktorijum podataka i, po potrebi, tablespace-ove.

**5. Koju ulogu imaju `search_path` i kvalifikovano ime `schema.table`?**

**Odgovor:** `search_path` definiše redosled šema koje PostgreSQL pretražuje kada se objekat navede bez imena šeme. Kvalifikovano ime `schema.table` izričito navodi šemu i time precizira koji objekat se traži, bez oslanjanja na redosled pretrage.

**6. Zašto `USAGE` privilegija nad šemom sama po sebi ne znači da možeš da čitaš njene tabele?**

**Odgovor:** `USAGE` nad šemom dozvoljava roli da pronađe i koristi objekte u toj šemi po imenu, ali ne daje privilegije nad samim objektima. Da bi pročitala tabelu, roli je potrebna i privilegija `SELECT` nad tom tabelom; za menjanje podataka potrebne su odgovarajuće privilegije kao što su `INSERT`, `UPDATE` ili `DELETE`.

**7. Koja je razlika između PostgreSQL role i operativnog korisnika?**

**Odgovor:** PostgreSQL rola je identitet unutar klastera kome se dodeljuju vlasništvo i privilegije; operativni korisnik je zaseban nalog Linux-a. Rola može imati `LOGIN`, ali autentifikacija je metod kojim server proverava prijavu, a ne privilegija koju rola poseduje. Na primer, `peer` može proveriti ili mapirati Linux identitet klijentskog procesa na PostgreSQL rolu, ako je tako podešeno. Podudaranje imena naloga ne znači da su to isti identiteti.

**8. Zašto se isti naziv baze na portovima `5433` i `5432` ne mora odnositi na iste podatke?**

**Odgovor:** U ovom okruženju portovi `5433` i `5432` biraju endpoint-e dve različite PostgreSQL instance i njihova dva odvojena klastera. Opcija `-d` zatim bira bazu unutar izabranog klastera. Zato isti naziv baze na ta dva porta ne garantuje iste podatke; role i baze su zasebni objekti u svakom klasteru.

---

## Izvori za dalje čitanje

- [PostgreSQL 19 — Managing Databases](https://www.postgresql.org/docs/19/managing-databases.html)
- [PostgreSQL 19 — Schemas](https://www.postgresql.org/docs/19/ddl-schemas.html)
- [PostgreSQL 19 — Database Roles](https://www.postgresql.org/docs/19/user-manag.html)
- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [Uputstvo za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md)
- [SQLite oblast 00 — uvodni pojmovi](../../sqlite_for_beginners/00_intro/README.md)

---

## SQLAlchemy 2.0 veza

SQLAlchemy `Engine` se povezuje na izabrani PostgreSQL klaster, port i bazu preko drajvera; ORM modeli zatim mapiraju Python klase i atribute na tabele i kolone u šemi. U SQLAlchemy modelu možeš izričito da navedeš šemu za tabelu, ali to ne pretvara šemu u zasebnu bazu niti daje privilegije roli. PostgreSQL i dalje sprovodi dozvole na serveru, a jedna standardna SQLAlchemy sesija radi preko konekcije sa izabranom bazom.

---
