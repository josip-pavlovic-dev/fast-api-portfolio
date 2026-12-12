# PostgreSQL posle kursa — Junior i Senior putanje

Ovaj folder sadrži dodatni, samostalni program za učenje PostgreSQL-a nakon završenog zvaničnog kursa. Nije nastavak numerisanih kursnih oblasti: Junior i Senior putanje imaju sopstveni redosled, objašnjenja i izolovana okruženja za vežbu.

## Putanje

- [Junior putanja](./junior/README.md) — učvršćivanje praktičnih osnova: modelovanje podataka, integritet, transakcije, tipovi, privilegije i osnovna dijagnostika.
- [Senior putanja](./senior/README.md) — dublje razumevanje arhitekture, konkurentnosti, WAL-a, planiranja upita, bezbednosti i operativnih odluka.

Putanje su podeljene po folderima da bi se materijal učio postepeno i da se sadržaji različite dubine ne mešaju. Roadmap je širi od trenutno pripremljenih dokumenata; nove module dodajemo postepeno, nakon pregleda prethodnog materijala.

## Baze i SQLTools konekcije

| Putanja | SQLTools konekcija           | Baza              |
| ------- | ---------------------------- | ----------------- |
| Junior  | `PostgreSQL Junior Learning` | `junior_learning` |
| Senior  | `PostgreSQL Senior Learning` | `senior_learning` |

Obe baze su u lokalnom PostgreSQL 19 klasteru na portu `5433`; konekcije koriste Unix socket `/var/run/postgresql` i lokalnu `peer` autentifikaciju. Podešene su u [workspace SQLTools konfiguraciji](../../../.vscode/settings.json), bez lozinke u repozitorijumu. Node PostgreSQL drajver može da preuzme lokalno korisničko ime iz okruženja procesa kada ono nije zadato u konekciji.

Baze su odvojene radi bezbednog vežbanja i odvajanja podataka, ali se konektuju istim lokalnim PostgreSQL nalogom. To nije izolacija privilegija niti bezbednosna granica; u njima ne čuvaj produkcione ili poverljive podatke. Proveri odabranu bazu pre izvršavanja SQL-a:

```sql
SELECT current_database(), current_user, current_setting('server_version');
```

Kursne baze, uključujući `chinook_postgresql_practice` i `sql_learning`, ostaju izvan ove staze i ne koriste se za primere koji menjaju šemu ili podatke. Svaki početni SQL fajl pravi svoje objekte u zasebnoj šemi (`junior_lab` ili `senior_lab`) tek kada se fajl pokrene.

## Pokretanje SQL vežbi

Svaka putanja ima podfolder `sql/` sa izvršnim primerima. Izaberi odgovarajuću SQLTools konekciju i pokreni samo željeni upit pomoću **Run Selected Query**. Oznake `-- @block` grupišu primere; nemoj pokretati fajl nad drugom bazom ili kursnim klasterom.

Ako SQLTools PostgreSQL drajver nedostaje u drugom VS Code okruženju, instaliraj ekstenziju `mtxr.sqltools-driver-pg`. Za format konekcije i podršku za Unix socket pogledaj [SQLTools PostgreSQL driver](https://github.com/mtxr/vscode-sqltools/blob/dev/docs/src/pages/en/drivers/postgre-sql.mdx) i [node-postgres connection dokumentaciju](https://node-postgres.com/features/connecting).

## Odnos prema završenom kursu

Zvanične PostgreSQL lekcije i njihove kursne vežbe ostaju završene; ova putanja je dodatna literatura i sandbox praksa. Pitanja koja se odnose na zvanični kurs i dalje se beleže prema [uputstvima kursa](../../../.github/instructions/sqlite-postgresql-learning.instructions.md) u PostgreSQL Q&A folderu.

Osnovni pojmovi i sintaksa oslanjaju se na [zvaničnu PostgreSQL 19 dokumentaciju](https://www.postgresql.org/docs/19/index.html). Svaki modul navodi preciznije izvore i jasno razdvaja opšte SQL principe od PostgreSQL specifičnosti.
