# 02 — Često korišćene `psql` meta-komande

## Cilj lekcije

U ovoj lekciji koristićeš `psql` meta-komande za pregled baza, šema, tabela i relacija, podešavanje prikaza rezultata, merenje trajanja upita i bezbedan izvoz rezultata u CSV. Naučićeš i važnu razliku između komandi koje samo menjaju prikaz u klijentu i komandi koje traže podatke od PostgreSQL servera.

Primeri za pregled šeme koriste postojeću `chinook_postgresql_practice` bazu u PostgreSQL 19 klasteru na portu `5433`. SQL primeri su samo za čitanje, a CSV primer prikazuje rezultat na terminalu umesto da pravi fajl. Nemoj koristiti produkcionu ili nepoznatu bazu za probu komandi koje preusmeravaju izlaz ili čitaju fajl.

## Šta je `psql` meta-komanda?

**Meta-komanda** je naredba za upravljanje `psql` klijentom. Njen naziv obično počinje obrnutom kosom crtom (`\`), a obradu započinje sam klijent. Neke meta-komande, kao `\?`, menjaju samo ponašanje ili prikaz klijenta; druge, kao `\dt` i `\d`, koriste PostgreSQL sistemske kataloge da pronađu objekte i zato mogu poslati upite serveru koje `psql` sastavlja za tebe.

Ovo je preciznija razlika od tvrdnje da meta-komande „nikad ne komuniciraju sa serverom“: one nisu SQL sintaksa koju si ti uneo, ali određene meta-komande pitaju server za metapodatke i zatim formatiraju rezultat u klijentu.

```mermaid
flowchart LR
    user["Tvoj unos u psql"] --> client["psql klijent"]
    client --> local{"Komanda samo za klijenta?"}
    local -->|"pomoć ili podešavanje prikaza"| display["Izmeni pomoć ili prikaz lokalno"]
    local -->|"pregled tabela ili relacija"| catalog["psql traži metapodatke"]
    catalog --> server["PostgreSQL sistemski katalozi"]
    server --> client
    local -->|"CSV upit ka STDOUT"| copy["psql klijent vodi prenos"]
    copy --> server
    server --> copy
    copy --> output["CSV rezultat u terminalu"]
    client --> output
```

Meta-komande se u `psql` promptu obično izvršavaju odmah, ne završavaju se tačka-zarezom i često zauzimaju jedan fizički red. SQL naredbe, kao `SELECT`, šalju se serveru i završavaju se tačka-zarezom. Detaljniji uvod u ovu razliku nalazi se u [prethodnoj lekciji](./01_what_is_psql_tool.md).

## Pregledaj baze i objekte

`psql` sadrži komande za pregled različitih nivoa PostgreSQL hijerarhije. Baza koju si izabrao pri povezivanju određuje koje šeme i relacije možeš da pregledaš; lista baza `\l` odnosi se na klaster servera na koji si povezan.

| Meta-komanda         | Šta prikazuje                                         | Primer               |
| -------------------- | ----------------------------------------------------- | -------------------- |
| `\l` ili `\list`     | Baze u povezanom PostgreSQL klasteru                  | `\l`                 |
| `\dn`                | Šeme u trenutno izabranoj bazi                        | `\dn`                |
| `\dt`                | Tabele koje odgovaraju podrazumevanom pretražnom putu | `\dt`                |
| `\dt public.*`       | Tabele u `public` šemi                                | `\dt public.*`       |
| `\dv`                | Pogledi koji odgovaraju obrascu                       | `\dv public.*`       |
| `\di`                | Indeksi koji odgovaraju obrascu                       | `\di public.*`       |
| `\d public.artists`  | Strukturu konkretne relacije                          | `\d public.artists`  |
| `\d+ public.artists` | Prošireni opis relacije                               | `\d+ public.artists` |

**Relacija** je PostgreSQL pojam za objekte nad kojima se mogu definisati relacije redova i kolona, kao što su tabele i pogledi; pojedine `\d` varijante mogu da opisuju i indekse, sekvence ili druge objekte. `\dt` je uži pregled tabela, dok `\d` opisuje izabrani objekat.

`public.artists` je kvalifikovano ime: `public` je šema, `artists` je relacija. Navedi šemu kada želiš da izbegneš oslanjanje na `search_path` ili kada postoji više objekata sa sličnim imenima. `\dt` bez obrasca ne znači „prikaži sve tabele u svim bazama“; ono radi nad trenutno povezanom bazom i odgovara objektima koje `psql` pronađe prema svom obrascu i kontekstu. Ako nema poklapanja, `psql` može prikazati poruku o praznom rezultatu, što nije isto što i neuspešno povezivanje sa serverom.

Obrazac kao `public.*` pripada `psql` metakomandama, a ne SQL `LIKE` sintaksi. Znak `*` je wildcard obrasca meta-komande. Ako nisi siguran šta tačno označava objekat, koristi kvalifikovano ime u `\d`, a rezultate potvrdi upitom nad odgovarajućim katalogom ili `information_schema`.

```text
\conninfo
\l
\dn
\dt public.*
\d public.artists
\d+ public.artists
```

`\d+` daje proširene informacije, ali nije isto što i puna, prenosiva SQL migracija. Ne pretpostavljaj da je njegov ispis dovoljan da rekonstruiše sve zavisnosti ili dozvole objekta; za kompletan dump šeme koristićeš namenski backup alat u narednoj lekciji o dump-u i restore-u.

## Prilagodi prikaz rezultata

`psql` prikazuje rezultate u terminalu. Meta-komanda `\pset` podešava izlazni format i prikaz `NULL` vrednosti, dok `\x` uključuje **expanded display** — vertikalni prikaz u kojem je svaka kolona ispisana kao posebno polje. Ove postavke važe za trenutnu `psql` sesiju; ne menjaju PostgreSQL podatke niti trajne karakteristike baze.

```text
\pset format aligned
\pset null '(NULL)'
\x on
SELECT current_database() AS database_name,
       current_user AS database_role,
       NULL::text AS missing_value;
\x off
\pset format csv
SELECT artist_id, name
FROM public.artists
ORDER BY artist_id
LIMIT 5;
\pset format aligned
\pset null ''
```

U `aligned` formatu `psql` poravnava kolone radi čitljivosti. `csv` format ispisuje rezultat kao CSV, dok `\x on` prikazuje jedan red u vertikalnom obliku; `\x auto` bira oblik prema širini rezultata i terminala. `\pset null '(NULL)'` menja samo tekstualni prikaz SQL vrednosti `NULL`, ne pretvara je u string i ne menja podatke.

Za širok red `\x on` može biti čitljiviji, dok je `\x off` povratak na običan prikaz. `\pset format csv` važi i za sledeće upite dok ne promeniš format, pa ga posle izvoza vrati na `aligned` ili željeni oblik. U skripti su ta podešavanja privremena jer zatvaranje `psql` procesa završava tu sesiju.

## Izmeri vreme i razumi šta rezultat znači

Meta-komanda `\timing` uključuje ili isključuje ispis vremena koje je `psql` izmerio za komandu. Koristi je za grubu proveru rada upita, ne kao zamenu za plan izvršavanja, profilisanje ili ponovljiv benchmark.

```text
\timing on
SELECT COUNT(*) AS artist_count
FROM public.artists;
\timing off
```

Rezultat vremena zavisi od servera, opterećenja, keša, količine podataka, mrežne/socket komunikacije i prikaza rezultata u klijentu. Jedno merenje nad malom tabelom ne dokazuje da je indeks potreban ili da je upit efikasan; za plan izvršavanja koristićeš `EXPLAIN` kada ta tema dođe na red.

## Preusmeri ili izvezi rezultat

`\o` preusmerava izlaz narednih SQL upita iz `psql`-a u fajl ili pipe. Preusmeravanje ostaje aktivno dok ponovo ne izvršiš `\o` bez argumenta; zato proveri izlazno odredište i vrati standardni izlaz čim završiš.

```text
\pset format csv
\o ./artists_export.csv
SELECT artist_id, name
FROM public.artists
ORDER BY artist_id;
\o
\pset format aligned
```

Fajl iz `\o` nastaje na računaru na kojem radi `psql`, a relativna putanja se računa prema radnom direktorijumu klijenta. Postojeći fajl može biti prepisan. Pre pokretanja izaberi novu putanju i proveri da već ne sadrži podatke koje želiš da sačuvaš. `\o` izvozi oblikovani izlaz upita; sam po sebi nije backup baze.

`\copy` je `psql` meta-komanda za prenos redova između servera i fajla koji vidi klijentski računar. U sledećem read-only primeru rezultat se šalje na standardni izlaz, pa se nijedan fajl ne pravi:

```text
\copy (SELECT artist_id, name FROM public.artists ORDER BY artist_id LIMIT 5) TO STDOUT WITH (FORMAT csv, HEADER true)
```

`TO STDOUT` šalje CSV iz `psql`-a u terminal. Za zapis na klijentski disk možeš zameniti `STDOUT` novom putanjom, na primer `TO './artists_export.csv'`; proveri da odredište ne postoji ako ne želiš da ga prepišeš. `\copy` naredba se piše u jednom fizičkom redu i ne završava se SQL tačka-zarezom.

Nemoj mešati `\copy` i SQL naredbu `COPY`. Kod `\copy` klijent čita ili piše lokalni fajl i prenosi podatke preko konekcije; kod serverskog `COPY` fajl putanja pripada PostgreSQL serveru i zahteva odgovarajuću serversku dostupnost i privilegije. Za uvoz preko `\copy ... FROM` podaci se upisuju u bazu, pa taj oblik nije read-only i ne koristi se u ovoj vežbi.

| Potreba                                 | Alat                       | Gde je fajl / izlaz                            |
| --------------------------------------- | -------------------------- | ---------------------------------------------- |
| Preusmeri rezultate upita i psql prikaz | `\o`                       | Lokalni fajl klijenta ili standardni izlaz     |
| Izvezi redove tabele/upita kao CSV      | `\copy ... TO`             | Lokalni fajl klijenta ili `STDOUT`             |
| Uvezi CSV u tabelu                      | `\copy ... FROM`           | Lokalni fajl klijenta; menja bazu              |
| Napravi backup baze                     | `pg_dump` ili `pg_dumpall` | Obrađuje se u sledećoj lekciji, ne pomoću `\o` |

## Učitaj skriptu i proveri kontekst

`\i` učitava fajl iz trenutnog radnog direktorijuma `psql` procesa; za razliku od SQLTools-a, fajl može sadržati i `psql` meta-komande i SQL. U prethodnoj lekciji si koristio `\i`; koristi ga samo nad fajlom koji si pregledao, jer skripta može sadržati `\connect`, `\o`, `\copy FROM` ili lokalnu shell komandu `\!`.

Pre bilo kakve komande koja čita ili piše fajl, proveri:

1. da li se putanja odnosi na klijentski računar ili na PostgreSQL server;
2. da li komanda samo čita ili može da upiše bazu/fajl;
3. da li se izlaz preusmerava i kako se vraća na terminal;
4. da li si na PostgreSQL 19 portu `5433` i u očekivanoj bazi.

Za proveru konteksta koristi `\conninfo` ili SQL upit `SELECT current_database(), current_user;`. Za prelazak na drugu bazu koristi `\connect` samo kada to nameravaš; detalji o prelasku između `sql_learning` i Chinook baze nalaze se u [uvodnoj lekciji 04](../00_intro/04_postgresql_switching_databases_vs_sqlite_attach.md).

## PostgreSQL `psql` naspram SQLite CLI-ja

| Potreba               | SQLite CLI                       | PostgreSQL `psql`                                          |
| --------------------- | -------------------------------- | ---------------------------------------------------------- |
| Spisak tabela         | `.tables`                        | `\dt` ili `\dt public.*`                                   |
| Opis tabele           | `.schema tabela`                 | `\d schema.tabela` ili `\d+ schema.tabela`                 |
| Pomoć za CLI komande  | `.help`                          | `\?`                                                       |
| Pomoć za SQL sintaksu | SQLite dokumentacija / `EXPLAIN` | `\h SELECT`                                                |
| Preusmeri CLI izlaz   | `.once` ili `.output`            | `\o`, koje ostaje aktivno dok se ne resetuje               |
| CSV redova upita      | `.mode csv` i `.once`            | `\copy (SELECT ...) TO ... WITH (FORMAT csv, HEADER true)` |
| Dump/backup baze      | `.dump` i `.backup`              | `pg_dump` i `pg_restore`, zasebni alati                    |

Slična namena ne znači istu implementaciju: SQLite `.tables` je dot-komanda, PostgreSQL `\dt` je `psql` meta-komanda, a SQL `SELECT` je naredba servera. PostgreSQL dump alati i obnavljanje baze obrađuju se posebno; nemoj slati CLI komande u SQLTools ili pretpostaviti da je tekstualni izvoz CSV-a backup baze.

## Veza sa SQLAlchemy 2.0

`psql` meta-komande su korisne za ručni pregled; SQLAlchemy 2.0 aplikacija ne može da izvrši `\dt`, `\d` ili `\pset` jer ih PostgreSQL server ne prepoznaje kao SQL. U aplikaciji introspekciju šeme radi SQLAlchemy Inspector-om ili standardnim SQL upitima, oblikovanje rezultata kontroliše Python kod, a izvoz podataka implementira eksplicitnim tokovima aplikacije.

Konekcija koju koristi `psql` nezavisna je od `Engine`/`Session` konekcije u aplikaciji. Promena `\pset`, `\timing` ili `\o` utiče na trenutni `psql` klijent, ne na SQLAlchemy aplikaciju, server ili druge sesije.

## Vežba

Pokreni [06_common_psql_meta_commands.txt](../playground/cli/06_common_psql_meta_commands.txt) kroz `psql` u bazi `chinook_postgresql_practice` na portu `5433`. Vežba prikazuje objekte, formatira read-only rezultate i kopira mali CSV rezultat na standardni izlaz; ne menja podatke i ne pravi lokalni fajl.

1. Izvrši `\l` i objasni da li prikazuje baze trenutne sesije ili baze klastera.
2. Izvrši `\dn`, `\dt public.*`, `\d public.artists` i `\d+ public.artists`; za svaku komandu navedi da li prikazuje šemu, tabelu ili opis relacije.
3. Pokreni `\pset null '(NULL)'` i uporedi prikaz `NULL::text` sa praznim stringom `''::text`.
4. Uključi `\x on`, izvrši upit sa više kolona i zatim se vrati sa `\x off`.
5. Uključi `\timing on`, pokreni `SELECT COUNT(*) FROM public.artists;` i objasni zašto jedno merenje nije benchmark.
6. Pokreni `\copy (...) TO STDOUT WITH (FORMAT csv, HEADER true)` iz skripte. Objasni gde bi nastao fajl kada bi umesto `STDOUT` naveo putanju.
7. Samostalno napiši `\o` primer u psql promptu koristeći novu izlaznu putanju, zatim obavezno vrati izlaz komandom `\o`.
8. Objasni razliku između `\copy ... TO` i `\copy ... FROM` pre nego što bi ikada upisivao podatke.

## Provera razumevanja

1. Koja je razlika između psql meta-komande i SQL naredbe?
2. Zašto `\dt` može zahtevati upit ka PostgreSQL sistemskim katalozima, iako je sama komanda obrađena u `psql`-u?
3. Koja je razlika između `\l`, `\dn` i `\dt`?
4. Šta prikazuje `\d+` i zašto nije automatski potpuni backup šeme?
5. Da li `\pset null '(NULL)'` menja vrednost u bazi?
6. Zašto `\timing` nije zamena za `EXPLAIN` ili ponovljiv benchmark?
7. Koliko dugo `\o` preusmerava izlaz i kako ga vraćaš na terminal?
8. Koja je razlika između klijentskog `\copy` i serverskog `COPY`?
9. Zašto je `\copy ... FROM` drugačiji bezbednosni slučaj od `\copy ... TO STDOUT`?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `psql` reference](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — `psql` meta-commands](https://www.postgresql.org/docs/19/app-psql.html#APP-PSQL-META-COMMANDS)
- [PostgreSQL 19 — `COPY`](https://www.postgresql.org/docs/19/sql-copy.html)
- [PostgreSQL oblast 00 — baza, šeme i role](../00_intro/02_postgresql_cluster_database_schema_roles.md)
- [Prethodna lekcija: šta je `psql`](./01_what_is_psql_tool.md)
- [PostgreSQL CLI vežbe](../playground/cli/README.md)
