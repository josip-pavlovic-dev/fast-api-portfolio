# 02 — PostgreSQL klaster, baze, šeme i role

## Cilj lekcije

U ovoj lekciji razdvojićeš četiri pojma koja se često mešaju: **klaster**, **bazu**, **šemu** i **rolu**. Razumećeš gde se nalaze PostgreSQL objekti, kako se bira baza pri povezivanju i zašto šema nije isto što i baza ili korisnički nalog.

Primeri su samo za čitanje i koriste PostgreSQL 19 na portu `5433`, bazu `sql_learning` i lokalnu konekciju preko Unix socket-a. PostgreSQL 16 na portu `5432` je odvojen klaster sa svojim bazama i rolama; nemoj menjati port za vežbe iz ove lekcije.

## Klaster: skup baza kojima upravlja jedna PostgreSQL instanca

**PostgreSQL klaster baze podataka** je skup baza i objekata na nivou klastera kojima upravlja jedna PostgreSQL serverska instanca i koji su organizovani u njenom direktorijumu podataka. U ovom kontekstu reč _klaster_ ne znači nužno više servera povezanih radi visoke dostupnosti; ona opisuje jednu PostgreSQL instalaciju podataka kojom upravlja odgovarajuća instanca.

Na ovom računaru postoje dve odvojene PostgreSQL instance: PostgreSQL 19, označen kao `19/main`, koristi port `5433`, dok PostgreSQL 16, označen kao `16/main`, koristi port `5432`. One imaju odvojene direktorijume podataka, baze i role. Zato naziv baze sam po sebi nije dovoljan da utvrdiš gde se povezuješ: port bira odgovarajuću lokalnu instancu, a `-d` bira bazu unutar nje.

Port pripada krajnjoj tački PostgreSQL servera, ne bazi niti `psql` klijentu. Ako baze istog imena postoje u oba klastera, to su i dalje odvojene baze sa različitim podacima, šemama i rolama.

## Baza: logički prostor unutar klastera

**Baza** (`database`) je logička celina unutar klastera. PostgreSQL klaster može da sadrži više baza, na primer `sql_learning` i `chinook_postgresql_practice`. Svaka baza ima svoje šeme, tabele, poglede, funkcije i druge objekte baze.

Uobičajena PostgreSQL sesija povezana je sa jednom bazom. Upit poput `SELECT * FROM table_name;` traži objekat u trenutno izabranoj bazi; standardni SQL upit ne bira direktno tabelu iz druge baze istog klastera. U `psql`-u `\connect` odnosno `\c` uspostavlja konekciju sa drugom bazom. To nije SQLite `ATTACH DATABASE`: ne dodaje drugu bazu kao novu šemu u istoj PostgreSQL sesiji.

Kreiranje baze je administrativna promena klastera i zahteva odgovarajuće privilegije. Ova lekcija ništa ne kreira; koristi postojeću bazu `sql_learning` za pregled pojmova.

## Šema: imenski prostor unutar baze

**Šema** (`schema`) je imenski prostor unutar jedne baze. Ona sadrži objekte kao što su tabele, pogledi, funkcije i tipovi. Jedna baza može da sadrži više šema, a ime tabele je u bazi jedinstveno samo unutar svoje šeme. Zato dve različite šeme mogu da imaju tabele sa istim imenom, na primer `sales.orders` i `archive.orders`.

Uobičajene PostgreSQL šeme su `public`, `pg_catalog` i `information_schema`, ali njihova dostupnost i privilegije zavise od podešavanja baze. Šema `public` nije zasebna baza. `information_schema` i `pg_catalog` izlažu informacije o objektima i funkcijama PostgreSQL-a; nisu mesta za kursne tabele.

Kada u upitu navedeš samo ime tabele, PostgreSQL koristi podešavanje `search_path` da odredi u kojim šemama će je tražiti. Možeš da kvalifikuješ ime šemom i tako preciziraš objekat, na primer `public.orders`. `current_schema()` prikazuje trenutnu šemu, a `SHOW search_path;` prikazuje redosled pretrage. Šema je korisna za organizovanje i razdvajanje imena, ali sama po sebi nije bezbednosna granica: pristup kontrolišu privilegije na bazi, šemi i objektima. Dozvola `USAGE` nad šemom, na primer, sama po sebi ne daje dozvolu `SELECT` nad svakom tabelom u njoj.

## Rola: identitet i privilegije

**Rola** (`role`) je PostgreSQL identitet koji može da poseduje objekte i dobije privilegije. Rola može imati pravo prijavljivanja (`LOGIN`), ili može služiti kao grupa privilegija koju druge role nasleđuju. PostgreSQL izraz `USER` obično označava rolu koja može da se prijavi; `CREATE USER` je oblik `CREATE ROLE` koji podrazumeva `LOGIN`.

Role se definišu na nivou klastera, pa ih dele baze unutar istog klastera. To ne znači da svaka rola može da se poveže na svaku bazu ili da čita svaku tabelu: privilegije određuju da li rola sme da se poveže sa bazom, koristi šemu ili pristupi određenom objektu. Rola PostgreSQL-a takođe nije automatski isto što i Linux korisnik; lokalna `peer` autentifikacija može proveravati sistemski identitet prema pravilima servera, ali ne stvara automatski PostgreSQL rolu niti privilegije.

Pregled uloge ne zahteva menjanje podešavanja. U SQL upitu možeš da vidiš aktivnu rolu pomoću `current_user`; u `psql`-u `\du` prikazuje role dostupne u klasteru. Ova lekcija ne pravi nove role, ne menja lozinke i ne dodeljuje privilegije.

## Hijerarhija i veze između pojmova

Pojednostavljen model ovog kursa je: klaster sadrži baze, baza sadrži šeme, a šeme sadrže tabele i druge objekte. Role pripadaju klasteru i privilegijama kontrolišu pristup bazama i njihovim objektima.

```mermaid
flowchart TD
    c19["PostgreSQL 19 klaster<br/>port 5433"] --> db1["sql_learning"]
    c19 --> db2["chinook_postgresql_practice"]
    c16["Odvojeni PostgreSQL 16 klaster<br/>port 5432"] --> db3["Baze klastera 16"]
    db1 --> s1["Šeme"]
    db2 --> s2["Šeme"]
    s1 --> o1["Tabele i drugi objekti"]
    s2 --> o2["Tabele i drugi objekti"]
    role["Role i privilegije klastera"] -. "kontrolišu pristup" .-> db1
    role -. "kontrolišu pristup" .-> db2
    role -. "kontrolišu pristup" .-> db3
```

PostgreSQL reč _klaster_ može da se koristi i u kontekstu više servera, replikacije ili visoke dostupnosti. U ovoj lekciji i lokalnim putanjama `16/main` i `19/main` koristi se značenje PostgreSQL klastera baza kojim upravlja jedna server instanca; napredni sistemi visoke dostupnosti nisu tema.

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

`\dt` prikazuje tabele koje odgovaraju trenutnom `search_path`. Ako nijedna tabela ne odgovara, `psql` može prikazati poruku `Did not find any tables.` sa oznakom `error`; to je odgovor meta-komande na prazan rezultat, a ne greška SQL upita niti dokaz da konekcija ili baza ne postoje. `\dt` takođe nije potpuni pregled svih objekata u svim šemama; za pojedinačnu šemu koristi obrazac poput `\dt public.*`.

U bazi `sql_learning` kursne vežbe su privremene i nestaju zatvaranjem konekcije. Zato CLI primer umesto `\dt` koristi upit nad `information_schema.tables`, koji može čisto da prikaže `(0 rows)` ako nema trajnih korisničkih tabela.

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

## PostgreSQL i SQLite: različita hijerarhija

| Pojam                    | PostgreSQL                                                                         | SQLite u tipičnom kursnom radu                                                                      |
| ------------------------ | ---------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Glavna jedinica čuvanja  | Server klaster sadrži više logičkih baza                                           | Glavna baza je obično fajl koji otvara konekcija                                                    |
| Organizacija objekata    | Baza sadrži šeme, a šeme tabele i druge objekte                                    | SQLite CLI izlaže glavnu bazu kao `main`; tabele pripadaju bazi ili priključenom aliasu             |
| Dodatna baza u konekciji | Standardna sesija radi nad jednom izabranom bazom; `\connect` menja bazu konekcije | `ATTACH DATABASE` može priključiti drugu bazu istoj konekciji                                       |
| Role                     | PostgreSQL role upravljaju identitetima, vlasništvom i privilegijama u klasteru    | SQLite fajl nema ugrađene PostgreSQL role; pristup fajlu i aplikaciona pravila su drugačiji slojevi |

Najvažnije je da ne izjednačavaš PostgreSQL šemu sa SQLite `ATTACH` bazom. Šema je organizacioni prostor unutar jedne PostgreSQL baze; `ATTACH` priključuje drugi SQLite fajl konkretnoj SQLite konekciji.

## Vežbe za samostalnu proveru

Pokreni [02_postgresql_cluster_database_schema_roles.txt](../playground/cli/02_postgresql_cluster_database_schema_roles.txt) kroz `psql` u bazi `sql_learning` na portu `5433`. Vežba ne menja podatke.

1. Na osnovu `\conninfo` utvrdi port, trenutno izabranu bazu i rolu.
2. Uporedi rezultate `\l`, `\dn`, `\du` i `\dt`. Za svaki rezultat navedi da li opisuje klaster, bazu, šemu, rolu ili tabelu.
3. Prikaži `current_database()`, `current_schema()` i `current_user`. Objasni zašto ove vrednosti opisuju različite stvari.
4. Proveri `search_path` i objasni kako PostgreSQL pronalazi nešifrovano ime tabele.
5. Objasni zašto `\c` na drugu bazu nije ekvivalent SQLite `ATTACH DATABASE`.
6. Objasni zašto rola može postojati u klasteru, a ipak nemati pravo povezivanja na neku bazu ili čitanja neke tabele.
7. Navedi šta bi promenio u komandi za povezivanje da bi izabrao drugi klaster, a šta da bi izabrao drugu bazu u istom klasteru.

## Provera razumevanja

1. Šta znači PostgreSQL _database cluster_ i zašto ne mora da znači grupu više servera?
2. Koja je razlika između klastera i baze?
3. Zašto baza može sadržati više šema?
4. Kako se šema razlikuje od zasebne baze?
5. Koju ulogu imaju `search_path` i kvalifikovano ime `schema.table`?
6. Zašto `USAGE` privilegija nad šemom sama po sebi ne znači da možeš da čitaš njene tabele?
7. Koja je razlika između PostgreSQL role i operativnog korisnika?
8. Zašto se isti naziv baze na portovima `5433` i `5432` ne mora odnositi na iste podatke?

## Izvori za dalje čitanje

- [PostgreSQL 19 — Managing Databases](https://www.postgresql.org/docs/19/managing-databases.html)
- [PostgreSQL 19 — Schemas](https://www.postgresql.org/docs/19/ddl-schemas.html)
- [PostgreSQL 19 — Database Roles](https://www.postgresql.org/docs/19/user-manag.html)
- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [Uputstvo za PostgreSQL okruženje](../../sql_fundamentals_sqlite_to_postgresql/README.md)
- [SQLite oblast 00 — uvodni pojmovi](../../sqlite_for_beginners/00_intro/README.md)

## SQLAlchemy 2.0 veza

SQLAlchemy `Engine` se povezuje na izabrani PostgreSQL klaster, port i bazu preko drajvera; ORM modeli zatim mapiraju Python klase i atribute na tabele i kolone u šemi. U SQLAlchemy modelu možeš izričito da navedeš šemu za tabelu, ali to ne pretvara šemu u zasebnu bazu niti daje privilegije roli. PostgreSQL i dalje sprovodi dozvole na serveru, a jedna standardna SQLAlchemy sesija radi preko konekcije sa izabranom bazom.
