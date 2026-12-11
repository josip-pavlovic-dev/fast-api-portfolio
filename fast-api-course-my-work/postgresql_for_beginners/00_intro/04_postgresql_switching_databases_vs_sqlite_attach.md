# 04 — Korišćenje postojeće baze: `psql \connect` i SQLite `ATTACH`

## Cilj lekcije

U ovoj lekciji povezaćeš se sa postojećom PostgreSQL Chinook bazom, proveriti da li si prešao u drugu bazu i uporediti PostgreSQL `psql` komandu `\connect` sa SQLite SQL naredbom `ATTACH DATABASE`. Ključna razlika je da `\connect` promeni bazu aktivne PostgreSQL konekcije, dok SQLite `ATTACH` dodaje drugu bazu istoj SQLite konekciji.

Koristićemo samo `SELECT` upite nad `chinook_postgresql_practice` i bazom `sql_learning` u PostgreSQL 19 klasteru na portu `5433`. Chinook baza je postojeća radna kopija za pregled; ne menjaj njene podatke ili šemu.

---

## PostgreSQL baze su odvojene celine u klasteru

U ovom klasteru postoje odvojene baze `sql_learning` i `chinook_postgresql_practice`. Obe koriste isti PostgreSQL server na portu `5433`, ali svaka ima sopstvene šeme, tabele i podatke. Ime baze nije šema: `public.artists` označava tabelu `artists` u šemi `public` trenutno izabrane baze, a ne tabelu u bilo kojoj drugoj bazi.

`psql` se uobičajeno povezuje sa jednom bazom po sesiji. Da bi prešao na drugu bazu, koristi meta-komandu `\connect` ili njen kraći alias `\c`:

```text
\conninfo
\connect chinook_postgresql_practice
\conninfo
```

Posle uspešnog povezivanja, `\conninfo` prikazuje novu bazu. Host ili socket, port i rola ostaju isti ako ih ne navedeš drugačije. PostgreSQL uspostavlja novu vezu sa izabranom bazom; `\connect` nije SQL naredba i ne dodaje drugu bazu kao novu šemu u postojećoj sesiji.

Kada želiš da se vratiš na bazu za samostalne vežbe, ponovo se poveži:

```text
\connect sql_learning
\conninfo
```

Završi ili poništi aktivnu transakciju pre promene baze. Promena konekcije ne prenosi nepotvrđene izmene iz jedne baze u drugu. Ako povezivanje sa novom bazom ne uspe, proveri ime baze, izabrani port, rolu i dozvole; nemoj pretpostaviti da je baza automatski napravljena.

## Proveri gde se upit izvršava

Pre pregleda podataka uvek proveri ime aktivne baze:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role;
```

U `sql_learning` ovaj upit treba da prikaže `sql_learning`; posle `\connect chinook_postgresql_practice` treba da prikaže `chinook_postgresql_practice`. Zatim možeš pročitati nekoliko izvođača iz te baze:

```sql
SELECT artist_id, name
FROM public.artists
ORDER BY artist_id
LIMIT 5;
```

Tabela `artists` i kolone `artist_id`, `name` pripadaju PostgreSQL Chinook šemi; nazivi kolona su u `snake_case`. U ovoj vežbi ne pozivaj `INSERT`, `UPDATE`, `DELETE`, `CREATE` ili `DROP`. Detalji o postojećoj bazi i njenoj šemi nalaze se u [Chinook vodiču za PostgreSQL](../chinook/README.md).

## SQLite `ATTACH` dodaje bazu istoj konekciji

U SQLite CLI-ju `ATTACH DATABASE` priključuje drugu bazu aktivnoj konekciji pod aliasom. Na primer, uz glavnu bazu `main`, Chinook može biti dostupan pod aliasom `chinook`:

```sql
ATTACH DATABASE 'file:path/to/chinook.db?mode=ro' AS chinook;

SELECT Name
FROM chinook.artists
ORDER BY Name
LIMIT 5;
```

Ovde `chinook.artists` označava tabelu u priključenoj SQLite bazi, dok druga baza ostaje dostupna istoj konekciji zajedno sa `main`. URI sa `mode=ro` traži otvaranje postojeće baze samo za čitanje. Stvarna putanja zavisi od lokacije SQLite fajla i radnog direktorijuma; za kursnu Chinook bazu koristi tačne korake iz [SQLite lekcije o otvaranju i priključivanju baze](../../sqlite_for_beginners/00_intro/02_attaching_sample_database_to_sqlite.md).

PostgreSQL `\connect` nema to značenje. Posle `\connect chinook_postgresql_practice`, `sql_learning` nije dostupna kao dodatna šema u toj konekciji; aktivna baza je sada `chinook_postgresql_practice`. PostgreSQL nema SQLite-ov ugrađeni `ATTACH DATABASE` za direktan rad sa dve baze u istoj sesiji. Za povezivanje podataka iz drugih baza postoje naprednije opcije, kao što su `postgres_fdw` ili `dblink`, ali one zahtevaju posebno podešavanje i nisu potrebne za ovaj kursni uvod.

## Mentalni model

```mermaid
flowchart LR
  subgraph SQLite["SQLite"]
    SC["Jedna SQLite konekcija"]
    SC --> MAIN[("main")]
    SC -->|"ATTACH AS chinook"| CH[("chinook")]
  end
  subgraph PostgreSQL["PostgreSQL / psql"]
    P1["Aktivna baza: sql_learning"]
    P1 -->|"promena konekcije"| P2["Aktivna baza: chinook_postgresql_practice"]
  end
```

Leva strana prikazuje istovremeni pristup `main` bazi i priključenom alias-u u jednoj SQLite konekciji. Desna strana prikazuje promenu aktivne baze u `psql`; strelica označava prelaz iz jednog stanja u drugo, a ne pristup obema bazama u isto vreme.

| Operacija                  | SQLite CLI                                                     | PostgreSQL `psql`                                                                   |
| -------------------------- | -------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| Rad sa drugom bazom        | `ATTACH DATABASE ... AS alias` dodaje bazu trenutnoj konekciji | `\connect database_name` menja bazu aktivne `psql` konekcije                        |
| Referenciranje objekta     | `alias.table_name` može označiti tabelu priključene baze       | `schema.table_name` označava tabelu šeme u trenutno izabranoj bazi                  |
| Provera aktivne baze       | `.databases` prikazuje glavnu i priključene baze               | `\conninfo` i `current_database()` prikazuju aktivnu PostgreSQL bazu                |
| Efekat na postojeću sesiju | Jedna konekcija može videti `main` i priključene alias-e       | Povezivanje sa drugom bazom uspostavlja drugu sesiju; prethodna baza nije priložena |

Ne mešaj PostgreSQL **šemu** sa priključenom SQLite bazom. Šema organizuje objekte unutar jedne PostgreSQL baze; `ATTACH` u SQLite-u uvodi dodatnu bazu u konkretnu konekciju.

## Prateća CLI vežba

Pokreni [04_switch_databases_with_psql.txt](../playground/cli/04_switch_databases_with_psql.txt) kroz `psql` sa početnom bazom `sql_learning` na portu `5433`. Fajl koristi `\connect` da pređe na `chinook_postgresql_practice`, izvršava samo `SELECT` nad `public.artists`, a zatim se vraća na `sql_learning`.

Proveri rezultat pomoću `\conninfo` i `current_database()` posle svake promene. Cilj je da uočiš da se baza menja, ali da port ostaje `5433`, i da PostgreSQL ne prikazuje obe baze kao šeme iste konekcije.

## Vežbe za samostalnu proveru

1. Pokreni CLI vežbu i zabeleži vrednost `current_database()` pre promene baze, u Chinook bazi i nakon povratka.
2. Uporedi `\conninfo` pre i posle `\connect`. Koje vrednosti se promene, a koje ostanu iste?
3. U Chinook bazi pokreni samo `SELECT` nad `public.artists`. Objasni zašto `public` označava šemu, a `chinook_postgresql_practice` bazu.

4. Objasni zašto posle `\connect chinook_postgresql_practice` ne možeš da napišeš `sql_learning.public.neka_tabela` da bi pristupio drugoj bazi.

5. Uporedi PostgreSQL `\connect` sa SQLite `ATTACH DATABASE`: koja operacija menja aktivnu bazu, a koja dodaje alias u istu konekciju?

6. Objasni zašto `ATTACH ... mode=ro` i PostgreSQL read-only `SELECT` primer imaju različitu ulogu.
7. Navedi šta proveravaš ako `\connect` prijavi da baza ne postoji ili da rola nema dozvolu.

---

## Provera razumevanja

1. Da li `\connect` priključuje drugu `PostgreSQL` bazu postojećoj sesiji kao SQLite `ATTACH`?
2. Šta prikazuje `current_database()` posle uspešne komande `\connect`?
3. Koja je razlika između `public.artists` šeme u PostgreSQL bazi i `chinook_postgresql_practice` baze?
4. Zašto se SQLAlchemy konekcija na drugu bazu ne menja pomoću `psql` meta-komande?
5. Koje vrste naredbi koristimo nad Chinook bazom u ovoj lekciji i zašto?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `psql` meta-komande](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — `current_database` i druge informacione funkcije](https://www.postgresql.org/docs/19/functions-info.html)
- [SQLite — `ATTACH DATABASE`](https://www.sqlite.org/lang_attach.html)
- [PostgreSQL Chinook baza](../chinook/README.md)
- [SQLite izvorna lekcija o priključivanju baze](../../sqlite_for_beginners/00_intro/02_attaching_sample_database_to_sqlite.md)

## SQLAlchemy 2.0 veza

`psql \connect` je komanda PostgreSQL klijenta, ne SQL i ne Python API. SQLAlchemy `Engine` se konfiguriše za konkretnu bazu kroz konekcione podatke; `Session` koristi konekciju tog engine-a i ne može da izvrši `\connect`. Ako aplikaciji trebaju dve baze, njihove konekcije se podešavaju eksplicitno, umesto da se SQLite `ATTACH` ili `psql` meta-komanda prenesu u ORM kod.
