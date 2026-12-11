# 01 — Šta je `psql` alat

## Cilj lekcije

U ovoj lekciji upoznaćeš `psql` komandni alat kao PostgreSQL klijentski program, naučićeš kako razlikovati njegove meta-komande od SQL naredbi i izvršićeš prvi mali upit u interaktivnoj sesiji. Tako ćeš znati šta se obrađuje lokalno u klijentu, a šta se zaista šalje PostgreSQL serveru.

Primeri su samo za čitanje i namenjeni su PostgreSQL 19 klasteru na portu `5433`, bazi `sql_learning` i lokalnoj Unix socket konekciji. Druga lokalna instanca koristi port `5432`; proveri ciljnu konekciju pre rada. Detalji o izboru porta, baze i načinu povezivanja obrađeni su u [uvodnoj lekciji o povezivanju](../00_intro/03_connecting_to_postgresql_with_psql.md).

## PostgreSQL, server, SQL i `psql` nisu ista stvar

**PostgreSQL** je sistem za upravljanje bazom podataka čiji serverski proces upravlja bazama i izvršava SQL. **SQL** je jezik kojim opisuješ upite i promene podataka. **Klijent** je program koji se povezuje sa serverom i razmenjuje zahteve i rezultate. `psql` je PostgreSQL-ov interaktivni komandni klijent; on sam nije ni server ni baza.

Kada pokreneš `psql`, klijent uspostavlja konekciju sa već pokrenutim serverom. Ako je konekcija uspešna, dobijaš **prompt** — vidljiv pozivni znak koji pokazuje da je klijent spreman za unos. SQL naredbe koje uneseš šalju se serveru; posebne komande `psql`-a, koje se zovu **meta-komande**, obrađuje sam klijent.

| Pojam             | Značenje                                             | Primer                                |
| ----------------- | ---------------------------------------------------- | ------------------------------------- |
| PostgreSQL server | Serverski proces koji upravlja bazama i obrađuje SQL | Lokalni PostgreSQL 19 na portu `5433` |
| SQL               | Jezik za čitanje i promenu podataka                  | `SELECT current_database();`          |
| Klijent           | Program koji komunicira sa serverom                  | `psql` ili SQLAlchemy aplikacija      |
| `psql`            | PostgreSQL interaktivni komandni klijent             | Program pokrenut iz terminala         |
| Meta-komanda      | Komanda koju obrađuje `psql`, ne PostgreSQL server   | `\conninfo`                           |
| Prompt            | Oznaka u terminalu da je klijent spreman za unos     | `sql_learning=>`                      |

Ovaj dijagram prikazuje putanju unosa. `psql` najpre prepoznaje da li si uneo meta-komandu ili SQL; samo SQL stiže do servera kao SQL zahtev.

```mermaid
flowchart LR
    terminal["VS Code terminal"] --> psql["psql klijent"]
    user["Tvoj unos"] --> psql
    psql --> kind{"Vrsta unosa"}
    kind -->|"psql meta-komanda"| local["Obrađuje je psql klijent"]
    kind -->|"SQL, npr. SELECT ...;"| server["PostgreSQL server"]
    server --> result["Rezultat ili SQL greška"]
    result --> psql
    local --> output["Ispis u terminal"]
    result --> output
```

`psql` se često opisuje kao terminalni ili command-line klijent. Termin „interaktivni“ znači da možeš da unosiš naredbe i odmah vidiš odgovore u istoj sesiji; isti klijent može raditi i neinteraktivno, čitajući skriptu iz fajla.

## Pokreni `psql` iz VS Code terminala

Pre povezivanja možeš proveriti verziju instaliranog klijenta:

```bash
psql --version
```

Zatim, iz korena repozitorijuma, poveži se na kursnu bazu za samostalne primere:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning
```

Opcija `-X` kaže klijentu da ne učitava `psqlrc` startup fajlove, uključujući lični `~/.psqlrc`, pa rezultat manje zavisi od dodatnih podešavanja klijenta. Opcije `-h`, `-p` i `-d` biraju endpoint i bazu; detaljno su objašnjene u lekciji o povezivanju. U kursnom okruženju se `psql` povezuje preko Unix socket-a na port `5433`; ne dodaj lozinku u komandnu liniju ili kursni fajl.

`psql --version` prikazuje verziju klijentskog programa na tvom računaru, a ne nužno verziju servera. Posle povezivanja proveri aktivnu sesiju:

```text
\conninfo
```

Zatim pošalji SQL upit serveru:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role;
```

`current_database()` i `current_user` su SQL funkcije koje PostgreSQL izvršava na serveru. `\conninfo` je meta-komanda koju izvršava `psql`; ona ne mora da se završava tačka-zarezom.

## Razlikuj SQL naredbu i `psql` meta-komandu

SQL naredbe počinju SQL sintaksom i u interaktivnom `psql`-u se uobičajeno završavaju tačka-zarezom. Tačka-zarez govori `psql`-u da je unos SQL naredbe završen i da može da je pošalje serveru. SQL možeš pisati u više linija:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role;
```

`psql` čuva nepotpun višelinijski SQL u **query buffer-u** — privremenom prostoru u klijentu u kojem se sastavlja upit. Dok ne uneseš tačka-zarez, upit se ne izvršava, a podrazumevani prompt obično pokazuje da je unos nastavljen. Meta-komanda `\r` briše nepotpun sadržaj query buffer-a; `\g` šalje trenutno sastavljeni upit serveru.

Meta-komande počinju obrnutom kosom crtom (`\`) i obrađuje ih `psql` klijent. One se po pravilu izvršavaju odmah, ne završavaju se tačka-zarezom i nisu PostgreSQL SQL sintaksa.

| Unos                | Ko ga obrađuje                   | Da li se šalje serveru?       | Primer                       |
| ------------------- | -------------------------------- | ----------------------------- | ---------------------------- |
| SQL naredba         | PostgreSQL server                | Da                            | `SELECT current_database();` |
| `psql` meta-komanda | `psql` klijent                   | Ne kao SQL                    | `\conninfo`                  |
| Shell komanda       | Bash ili drugi terminalski shell | Ne, osim ako pokrene klijenta | `psql --version`             |

Ove razlike su važne u VS Code-u: SQLTools upitnik šalje SQL serveru, ali ne razume `psql` meta-komande kao `\conninfo`, `\h` ili `\q`. Fajl koji meša SQL i `psql` komande mora se izvršavati kroz `psql`.

## Zatraži pomoć i izađi iz klijenta

Komanda `\?` prikazuje pomoć za `psql` meta-komande, dok `\h` prikazuje sintaksu SQL naredbi koje razume PostgreSQL server:

```text
\?
\h SELECT
```

`\?` je pomoć o klijentskom alatu; `\h SELECT` je pomoć o PostgreSQL SQL naredbi `SELECT`. Nijedna od njih ne menja bazu niti kreira objekte. Komande možeš ponoviti direktno u promptu kada želiš detalje za drugu SQL naredbu.

Za izlazak iz `psql`-a koristi:

```text
\q
```

`\q` zatvara trenutni klijentski program i njegovu konekciju. Ne zaustavlja PostgreSQL server, ne briše bazu i ne zaustavlja druge klijente. Zatvaranje terminala nije zamena za jasno završavanje interaktivne `psql` sesije.

Ako SQL još nije poslat, `Ctrl+C` prekida trenutni unos; dok upit već izvršava server, može se koristiti da se zatraži prekid upita. Ishod zavisi od toga da li server već obavlja promenu unutar transakcije, zato se u narednim oblastima uči i kontrola transakcija. U ovoj lekciji pokrećemo samo upite za čitanje.

## Pokreni skriptu interaktivno ili iz terminala

U aktivnoj `psql` sesiji meta-komanda `\i` čita lokalni fajl kroz klijentski proces. Putanja je relativna prema radnom direktorijumu iz kojeg je pokrenut `psql`, ne prema PostgreSQL serveru:

```text
\i fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
```

Skriptu možeš pokrenuti i iz terminala pomoću opcije `-f`. U neinteraktivnom radu dodaj `ON_ERROR_STOP=1`, **psql promenljivu** koja zaustavlja skriptu na prvoj SQL grešci i daje neuspešan izlazni status:

```bash
psql -X -h /var/run/postgresql -p 5433 -d sql_learning \
  -v ON_ERROR_STOP=1 \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/05_what_is_psql_tool.txt
```

`-f` obrađuje fajl kroz `psql`; fajl može sadržati i SQL i `psql` meta-komande. To nije isto što i proslediti fajl PostgreSQL serveru kao sirovi tekst. Ne pokreći nepoznate skripte: osim SQL naredbi mogu sadržati meta-komande koje menjaju konekciju, pišu lokalne fajlove ili pokreću komande terminala.

## `psql` naspram SQLite CLI-ja

| Tema                | SQLite `sqlite3` CLI               | PostgreSQL `psql`                                              |
| ------------------- | ---------------------------------- | -------------------------------------------------------------- |
| Šta otvara/povezuje | SQLite fajl ili `:memory:` bazu    | Konekciju sa PostgreSQL serverom i izabranom bazom             |
| Meta-komande        | Počinju tačkom, npr. `.tables`     | Počinju obrnutom kosom crtom, npr. `\dt`                       |
| SQL                 | Izvršava ga SQLite biblioteka      | Šalje ga i izvršava PostgreSQL server                          |
| SQL pomoć           | CLI `.help` pomaže za dot-komande  | `\?` pomaže za `psql`, `\h` za SQL naredbe                     |
| Izlazak             | `.quit` ili `.exit`                | `\q`                                                           |
| Dump/backup         | `.dump` i `.backup` su CLI komande | `pg_dump` i `pg_restore` su zasebni alati, nisu `psql` komande |

Pravila za običan SQL često su slična, ali se ne prenose svi tipovi, operatori i alati iz jednog sistema u drugi. Posebno zapamti da `psql \connect` ili `\q` nisu SQL naredbe i ne mogu se izvršiti kroz SQLAlchemy.

## Veza sa SQLAlchemy 2.0

`psql` je ručni klijent za proveru konekcije i izvršavanje upita; SQLAlchemy 2.0 koristi Python PostgreSQL drajver i svoj `Engine` da uspostavi zasebnu konekciju. Obe putanje moraju ciljati odgovarajući server, port i bazu, ali `psql` prompt i njegove meta-komande nisu dostupni u Python sesiji. U ORM-u koristiš SQLAlchemy izraze i transakcije, a ne komande `\conninfo` ili `\q`.

U okviru ove oblasti komande koje menjaju izlaz, čitaju fajl ili pokreću shell biće objašnjene odvojeno; ne mešaj ih sa SQL vežbama. Za postojeće SQLAlchemy primere pogledaj [PostgreSQL Chinook vežbe](../sqlalchemy_postgresql_chinook/README.md), ali ne pokreći ih nad Chinook bazom ako nisu označene kao read-only.

## Vežba

Pokreni [05_what_is_psql_tool.txt](../playground/cli/05_what_is_psql_tool.txt) kroz `psql` u bazi `sql_learning` na portu `5433`. Vežba ne pravi tabele, ne menja podatke i ne zaustavlja klijentsku sesiju.

1. U terminalu pokreni `psql --version`. Zapiši koju komponentu ta verzija opisuje.
2. Poveži se komandom iz lekcije i pokreni `\conninfo`. Zapiši bazu, port i način povezivanja.
3. U promptu pokreni `\?` i pronađi objašnjenje za `\q`.
4. Pokreni `\h SELECT` i objasni da li je to pomoć za klijent ili za SQL sintaksu.
5. Pokreni `SELECT current_database(), current_user;` i uporedi rezultat sa `\conninfo`.
6. Otvori SQL upit u više linija, završi ga tačka-zarezom i objasni kada je poslat serveru.
7. Izađi sa `\q`. Objasni šta se zatvara, a šta nastavlja da radi.
8. Objasni zašto fajl `05_what_is_psql_tool.txt` mora da se pokrene kroz `psql`, a ne kao SQLTools upit.

## Provera razumevanja

1. Koja je razlika između PostgreSQL servera, SQL-a i `psql` klijenta?
2. Ko obrađuje `\conninfo`, a ko `SELECT current_database();`?
3. Zašto se SQL naredba u `psql`-u završava tačka-zarezom, a meta-komanda ne?
4. Koja je razlika između `\?` i `\h SELECT`?
5. Šta zatvara `\q`, a šta ostaje aktivno?
6. Koja je razlika između `\i` u postojećoj sesiji i pokretanja `psql -f` iz terminala?
7. Zašto treba pregledati `.txt` fajl pre pokretanja kroz `psql`?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `psql`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — `psql` options and meta-commands](https://www.postgresql.org/docs/19/app-psql.html#APP-PSQL-OPTIONS)
- [PostgreSQL 19 — SQL command help](https://www.postgresql.org/docs/19/app-psql.html#APP-PSQL-META-COMMANDS)
- [PostgreSQL oblast 00 — povezivanje sa `psql`](../00_intro/03_connecting_to_postgresql_with_psql.md)
- [SQLite izvorna lekcija: šta je `sqlite3` alat](../../sqlite_for_beginners/01_some_basic_sql_commands/01_what_is_sqlite3_tool.md)
- [PostgreSQL CLI vežbe](../playground/cli/README.md)
