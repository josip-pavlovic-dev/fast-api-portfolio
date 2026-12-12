# 05 — Održavanje PostgreSQL baze: `VACUUM`, `ANALYZE` i autovacuum

Ova lekcija je PostgreSQL par SQLite lekcije [12/05 — Održavanje baze](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md). Cilj nije da se SQLite `VACUUM` komanda preimenuje, već da se razume PostgreSQL-ov model verzija redova, oslobađanja prostora, statistike planera i automatskog održavanja.

Prethodna lekcija: [12/04 — Provera zdravlja i popravka PostgreSQL baze](./04_postgresql_health_checks_and_repair.md). Sledeća planirana tema: 12/06 — Migracije šeme i podataka (vidi [plan lekcija oblasti](./README.md)).

Materijal i primeri koriste PostgreSQL 19 na portu `5433`. Brightwater baza `brightwater_postgresql_practice` služi samo za read-only pregled statistike. Komande koje menjaju stanje demonstriraju se isključivo na privremenoj tabeli u bazi `sql_learning`; ne pokreću se `VACUUM`, `ANALYZE`, `REPACK` niti DML nad Brightwater-om, Chinook-om ili bazom aplikacije.

## Ciljevi lekcije

- Objasniti zašto `DELETE` u PostgreSQL-u ne uklanja odmah fizičku verziju reda.
- Razlikovati PostgreSQL `VACUUM`, `ANALYZE` i njihovu kombinovanu upotrebu.
- Razumeti kako autovacuum bira tabele za rutinsko održavanje i zašto je važan za sprečavanje XID wraparound-a.
- Čitati procenjene pokazatelje iz `pg_stat_user_tables` i napredak iz `pg_stat_progress_vacuum`.
- Razlikovati ponovno korišćenje prostora od vraćanja prostora operativnom sistemu.
- Uporediti SQLite kompaktiranje sa PostgreSQL 19 `REPACK` postupkom.
- Pokrenuti bezbedan `TEMP` demo kroz `psql` i SQLAlchemy 2.0 bez transakcije koja bi blokirala `VACUUM`.

## 1. Šta se dešava posle `UPDATE` ili `DELETE`

PostgreSQL koristi **MVCC** (_Multiversion Concurrency Control_, kontrola konkurentnosti pomoću više verzija), mehanizam koji čuva verzije redova kako bi istovremene transakcije mogle da čitaju dosledan snimak podataka. Pri `UPDATE`-u PostgreSQL pravi novu verziju reda, a pri `DELETE`-u označava postojeću verziju kao obrisanu; starija verzija ne može biti uklonjena dok postoji transakcija čiji snimak još može da je vidi.

Kada nijedna aktivna transakcija više ne može da vidi staru verziju, ona postaje **mrtav red** (_dead tuple_). Mrtav red nije logički dostupan kroz običan `SELECT`, ali zauzima prostor u tabeli i može imati odgovarajuće stavke u indeksima. Zato uspešan `DELETE` nije isto što i trenutno skraćivanje datoteke baze.

```text
UPDATE ili DELETE
  -> nastaje ili se označava verzija reda
  -> MVCC snimci i dalje mogu zahtevati staru verziju
  -> kada je više nijedan snimak ne zahteva, verzija može biti očišćena
  -> VACUUM oslobađa njen prostor za buduću upotrebu
```

**Održavanje baze** je skup operacija kojima se čiste zastarele verzije redova, ažuriraju statistike za planer upita i održavaju strukture potrebne za efikasan rad. PostgreSQL-ov uobičajeni tok održavanja čine `VACUUM`, `ANALYZE` i pozadinski autovacuum procesi.

```mermaid
flowchart TD
    change["INSERT / UPDATE / DELETE"] --> versions["MVCC verzije redova"]
    versions --> dead["Verzije koje više nisu vidljive"]
    dead --> vacuum["VACUUM ili autovacuum"]
    vacuum --> reuse["Prostor može da se ponovo koristi"]
    vacuum --> visibility["Održava visibility map"]
    vacuum --> freeze["Starenje XID-a i zaštita od wraparound-a"]
    change --> thresholds["Promene u tabeli"]
    thresholds --> analyze["ANALYZE ili autoanalyze"]
    analyze --> stats["Statistika kolona i raspodele"]
    stats --> planner["Planer bira plan upita"]
```

## 2. `VACUUM`: čišćenje i ponovno korišćenje prostora

`VACUUM` uklanja mrtve verzije redova i oslobađa prostor unutar tabele i indeksa kako bi mogao da se iskoristi za naredne redove. Rutinski oblik može da radi istovremeno sa uobičajenim `SELECT`, `INSERT`, `UPDATE` i `DELETE` upitima, ali troši ulazno/izlazne resurse i može da se sukobi sa nekim DDL operacijama ili drugim održavanjem.

```sql
VACUUM public.orders;
```

Opcija `VERBOSE` traži detaljan izveštaj u klijentskom izlazu, a `VACUUM (ANALYZE)` posle čišćenja prikuplja i statistike planera:

```sql
VACUUM (VERBOSE) public.orders;
VACUUM (ANALYZE) public.orders;
```

Običan `VACUUM` prvenstveno čini oslobođeni prostor dostupnim za ponovnu upotrebu unutar iste relacije; u većini slučajeva ne smanjuje datoteku tabele niti vraća taj prostor operativnom sistemu. PostgreSQL može da skrati potpuno prazne stranice na kraju tabele kada je to omogućeno i kada može da pribavi odgovarajuće zaključavanje, ali ne treba očekivati da će svaki vacuum smanjiti veličinu relacije.

`VACUUM` održava i **visibility map**, malu mapu stranica koja beleži da li su svi redovi na stranici vidljivi svim transakcijama. Ta informacija može pomoći indeksnom-only skeniranju da izbegne čitanje stranice tabele. Vacuum takođe učestvuje u „zamrzavanju” dovoljno starih verzija, što je deo zaštite od XID wraparound-a u odeljku 4.

Dugotrajna transakcija ili sesija u stanju `idle in transaction` može da zadrži stari snimak podataka. Dok ga PostgreSQL mora poštovati, neke stare verzije ne mogu bezbedno da se uklone, pa vacuum može imati manje prostora za čišćenje. Zato pored broja mrtvih redova treba proveriti trajanje transakcija, obim opterećenja i logove.

`VACUUM` nije alat za popravku neispravnog constraint-a, pogrešne poslovne vrednosti ili proizvoljne korupcije stranice. Pre ručnog pokretanja nad većom ili produkcionom tabelom proceni prava, trajanje, I/O opterećenje, konkurentne sesije i plan oporavka.

## 3. `ANALYZE`: statistike za planer

**Planer upita** procenjuje trošak mogućih načina izvršavanja SQL upita i bira plan. `ANALYZE` uzima uzorak podataka iz tabele i ažurira statistike kolona koje planer koristi pri proceni selektivnosti filtera, redosleda spajanja i sličnih odluka.

```sql
ANALYZE public.orders;
ANALYZE public.orders (order_date);
```

Prvi oblik analizira sve kolone navedene tabele, a drugi izričito ograničava analizu na `order_date`. Bez imena tabele, `ANALYZE` obrađuje relacije koje korisnik ima pravo da analizira u trenutnoj bazi. U PostgreSQL-u 19 je za obične tabele tipično potreban `MAINTAIN` pristup ili vlasništvo baze.

Detaljna statistika kolona čuva se u sistemskom katalogu `pg_statistic`; ne čitaj taj katalog direktno kao korisnički format, jer PostgreSQL izlaže pregled preko sistemskih funkcija i pogleda. Polje `pg_class.reltuples` je procena ukupnog broja redova za relaciju, a `pg_stat_user_tables.n_live_tup` i `n_dead_tup` su procenjeni brojevi živih i mrtvih redova.

Te procene nisu zamena za `COUNT(*)` niti obećanje da će svaka vrednost biti sveža u svakom trenutku. `ANALYZE` uzorkuje sadržaj, pa je procena približna i može se neznatno menjati između pokretanja. Za velike tabele uzorkovanje je razlog zbog kojeg se statistike mogu prikupiti mnogo brže nego što bi trajalo potpuno brojanje svakog reda.

Pokreni `ANALYZE` nakon velikog uvoza ili brisanja, većih promena raspodele vrednosti ili izmene koja utiče na kolone često korišćene u uslovima i spajanjima. Uobičajenim radom se bavi autoanalyze, ali poznata velika promena može opravdati ručni `ANALYZE` na tačno određenoj tabeli.

`ANALYZE` nije isto što i `EXPLAIN ANALYZE`: prva komanda osvežava statistike baze, dok druga izvršava zadati upit i prikazuje stvarni plan i merenja izvršavanja. `ANALYZE` može biti uključen i u kombinovanu komandu:

```sql
VACUUM (ANALYZE) public.orders;
```

U kombinovanom obliku PostgreSQL prvo obavlja vacuum, a zatim analizira odabrane tabele. Dve operacije imaju različite ciljeve: statistika ne uklanja mrtve verzije redova, a čišćenje prostora samo po sebi ne ažurira sve statistike distribucije kolona.

## 4. Autovacuum i zaštita od XID wraparound-a

**Autovacuum** je skup serverskih pozadinskih procesa koji periodično proveravaju statistike tabela i pokreću `VACUUM` ili `ANALYZE` kada je potrebno. U uobičajenoj konfiguraciji je uključen; za prikupljanje statistika aktivnosti potreban je i `track_counts`.

Za promene `UPDATE`/`DELETE`, uprošćen prag za vacuum sastoji se od osnovnog praga i dela veličine tabele, a PostgreSQL 19 dodaje i podesivi maksimalni prag. PostgreSQL ima odvojene pragove za insert-driven vacuum i autoanalyze; konkretne vrednosti mogu biti podešene globalno ili pojedinačno za tabelu, zato se ne treba oslanjati na jednu fiksnu brojku za sve instalacije.

Važne postavke uključuju:

| Postavka                                                                       | Uloga                                                                                          |
| ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------- |
| `autovacuum` i `track_counts`                                                  | Uključuju autovacuum mehanizam i sakupljanje potrebnih brojača.                                |
| `autovacuum_vacuum_threshold` i `autovacuum_vacuum_scale_factor`               | Učestvuju u pragu za vacuum nakon izmena i brisanja.                                           |
| `autovacuum_vacuum_max_threshold`                                              | U PostgreSQL-u 19 ograničava izračunati prag za vacuum nad promenjenim ili obrisanim redovima. |
| `autovacuum_vacuum_insert_threshold` i `autovacuum_vacuum_insert_scale_factor` | Učestvuju u insert-driven vacuum-u radi održavanja vidljivosti i zamrzavanja.                  |
| `autovacuum_analyze_threshold` i `autovacuum_analyze_scale_factor`             | Učestvuju u pragu za automatsko osvežavanje statistika.                                        |
| `autovacuum_freeze_max_age`                                                    | Pokreće zaštitno vacuum održavanje pre opasnosti od XID wraparound-a.                          |

`VACUUM` mora povremeno da **zamrzne** dovoljno stare verzije transakcija. PostgreSQL koristi ograničene 32-bitne ID-jeve transakcija (XID); **wraparound** bi značio da se brojevi jednom „prevrte” i da stare i nove transakcije više ne mogu bezbedno da se porede. Autovacuum zato pokreće zaštitni vacuum zbog starosti XID-a čak i kada je uobičajeni autovacuum isključen; to nije razlog da se redovno održavanje isključi.

Autovacuum nije garancija da je svaka tabela trenutno optimalna ili da statistika odgovara poslovnoj nameri. Proveravaj poslednje vreme vacuum-a i autoanalyze-a, procenjeni broj mrtvih redova, promene od poslednjeg analyze-a, postavke i trajanje transakcija. Podešavanje pragova zavisi od veličine tabela, stope izmena i raspoloživih resursa; ne menjaj globalnu konfiguraciju samo na osnovu jednog očitanja kursne baze.

## 5. Veličina relacije i `REPACK` u PostgreSQL-u 19

`pg_relation_size()` prikazuje prostor koji zauzima glavni deo relacije, dok `pg_total_relation_size()` obuhvata i indekse i TOAST prostor. To su merenja zauzetog prostora, ne procena slobodnog diska na serveru. SQL fajl [05_maintenance.sql](../sql/12_postgresql_administration_UPDATED/05_maintenance.sql) prikazuje obe veličine zajedno sa procenama i vremenima održavanja.

Razlikuj tri cilja:

1. `VACUUM` čisti verzije redova koje više nisu potrebne i prostor ostavlja za ponovno korišćenje unutar relacije.
2. `ANALYZE` osvežava statistike koje planer koristi.
3. Fizičko prepisivanje relacije je posebna, skuplja operacija koja privremeno zahteva dodatni prostor i planiranje uticaja na konkurentne sesije.

PostgreSQL 19 uvodi SQL komandu `REPACK` za prepisivanje relacije, povraćaj prostora i, po izboru, preuređivanje redova prema indeksu. `REPACK` zamenjuje stare namene `VACUUM FULL` i `CLUSTER`; stare komande su zadržane radi kompatibilnosti, a PostgreSQL 19 dokumentacija označava `VACUUM FULL` kao zastareo oblik. `REPACK` nije rutinska zamena za autovacuum: može zahtevati slobodan prostor približan zbiru veličine tabele i indeksa, a način zaključavanja i opcija `CONCURRENTLY` imaju dodatne uslove.

Ova lekcija ne pokreće `REPACK`, `VACUUM FULL`, `CLUSTER`, `REINDEX` niti ekstenziju za merenje bloat-a. Takav zahvat se razmatra tek kada merenja pokažu opravdan razlog i kada su potvrđeni backup, slobodan disk, prava, očekivani lock-ovi i plan rada.

## 6. Read-only pregled stanja

Sistemski pogled `pg_stat_user_tables` prikazuje aktivnosti tabela u korisničkim šemama, uključujući `n_live_tup`, `n_dead_tup`, `n_mod_since_analyze`, `last_autovacuum` i `last_autoanalyze`. Kumulativne statistike se ne ažuriraju u svakoj instrukciji u realnom vremenu; posmatraj trend i kontekst, a ne jedan broj kao konačan dokaz.

U trenutno pripremljenoj Brightwater bazi `n_live_tup` pokazuje nulu za tabele koje sadrže podatke, što je koristan primer zastarele ili tek neosvežene procene. To ne znači da treba pokrenuti `VACUUM` ili `ANALYZE` nad Brightwater bazom: u ovom kursu Brightwater ostaje samo za čitanje, a dijagnostički primeri je ne menjaju.

```sql
SELECT
    schemaname,
    relname AS table_name,
    n_live_tup AS estimated_live_rows,
    n_dead_tup AS estimated_dead_rows,
    n_mod_since_analyze,
    last_autovacuum,
    last_autoanalyze,
    pg_size_pretty(pg_relation_size(relid)) AS heap_size,
    pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(relid) DESC, relname;
```

`pg_stat_progress_vacuum` prikazuje napredak vacuum operacija koje se trenutno izvršavaju. Prazan rezultat znači samo da u trenutku upita nema vidljivog vacuum procesa za tu bazu; ne dokazuje da vacuum nikada nije pokrenut ili da je održavanje nepotrebno.

Pogled [05_maintenance.sql](../sql/12_postgresql_administration_UPDATED/05_maintenance.sql) čita PostgreSQL 19 autovacuum postavke, procene i veličine Brightwater tabela, kao i aktivni vacuum napredak. Ne izvršava DDL, DML, `VACUUM` ni `ANALYZE`.

## 7. Bezbedan praktični primer

Bash runner [16_postgresql_maintenance.sh](../playground/cli/16_postgresql_maintenance.sh) prvo proverava endpoint, bazu, port i major verziju servera. Read-only pregled pokreće nad `brightwater_postgresql_practice` u `REPEATABLE READ READ ONLY` transakciji, a zatim otvara odvojenu konekciju ka `sql_learning` za `TEMP` demonstraciju.

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/16_postgresql_maintenance.sh
```

SQL fajl [05_maintenance_temp_demo.sql](../sql/12_postgresql_administration_UPDATED/05_maintenance_temp_demo.sql) pravi samo privremenu tabelu u `sql_learning`, ubacuje 1000 sintetičkih redova, radi početni `ANALYZE`, briše prvih 900 redova, izvršava `VACUUM` i zatim ponovo osvežava statistiku. Demo pokazuje zastarelu procenu `pg_class.reltuples` pre vakuumiranja i završnih 100 redova nakon `VACUUM` i `ANALYZE`; veličina relacije ne mora da se smanji jer običan `VACUUM` prvenstveno priprema prostor za ponovno korišćenje.

U pre-vacuum merenju se čita samo katalog, a ne radi se dodatni `COUNT(*)` nad tabelom. Skeniranje tabele može samo da obavi oportunističko čišćenje stranica, pa bi takva provera promenila ono što sledeći `VACUUM` treba da demonstrira. `DELETE 900` u izlazu `psql` daje broj obrisanih redova; tačan broj preostalih redova proverava se nakon vacuum-a.

`VACUUM` ne može da se izvrši unutar transakcionog bloka. Zato se ovaj fajl pokreće kroz običan `psql -f` bez `--single-transaction` i bez spoljnog `BEGIN`; ako bi se ceo fajl izvršio u jednom transakcionom bloku, `VACUUM` bi prijavio grešku. Privremena tabela je ograničena na sesiju i eksplicitno se briše na kraju; ako se sesija neočekivano prekine, PostgreSQL uklanja njen privremeni objekat pri zatvaranju konekcije.

## 8. Veza sa SQLAlchemy 2.0

SQLAlchemy može da čita statistike kroz `SessionLocal`, čiji Brightwater engine podrazumevano radi read-only. Za vacuum demonstraciju koristi se zaseban engine ka `sql_learning` i jedna `Connection` sa `isolation_level="AUTOCOMMIT"`; taj režim je obavezan zato što PostgreSQL odbija `VACUUM` unutar standardne transakcije.

Pojednostavljen obrazac je:

```python
with scratch_engine.connect() as connection:
    connection = connection.execution_options(isolation_level="AUTOCOMMIT")
    connection.exec_driver_sql("VACUUM maintenance_demo_12_05")
```

Vežba [05_maintenance.py](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/05_maintenance.py) proverava Brightwater samo za čitanje, a zatim koristi `sql_learning` i privremenu tabelu za `ANALYZE`, `DELETE` i `VACUUM`. Svi koraci nad privremenom tabelom koriste istu konekciju. Zbog toga se `TEMP` tabela pravi sa `ON COMMIT PRESERVE ROWS`; opcija `ON COMMIT DROP` bi je uklonila nakon prve potvrđene instrukcije u autocommit režimu.

Ne koristi `Session.begin()` oko `VACUUM` komande, ne pokušavaj da je pošalješ kroz Brightwater engine i ne sklanjaj proveru identiteta konekcije. Zatvaranje konekcije uklanja `TEMP` tabelu; trajna tabela se ne kreira.

Pokretanje iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/05_maintenance.py
```

## 9. Poređenje sa SQLite lekcijom

| Tema                      | SQLite                                                                                   | PostgreSQL 19                                                                                                     |
| ------------------------- | ---------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Promena ili brisanje reda | Oslobađa prostor na SQLite stranicama; `freelist_count` i `page_count` pomažu u merenju. | MVCC ostavlja verzije redova dok ih aktivni snimci mogu zahtevati; procene su u `pg_stat_user_tables`.            |
| Rutinsko čišćenje         | `VACUUM` rekonstruiše SQLite bazu i obično vraća slobodan prostor fajl-sistemu.          | Običan `VACUUM` čisti mrtve verzije i priprema prostor za ponovno korišćenje; najčešće ne smanjuje fajl relacije. |
| Fizičko prepisivanje      | `VACUUM` ili `VACUUM INTO` za kompaktnu SQLite datoteku.                                 | `REPACK` za fizičko prepisivanje; planira se zbog prostora, trajanja i lock-ova.                                  |
| Statistika planera        | `ANALYZE`, `sqlite_stat1` i `PRAGMA optimize`.                                           | `ANALYZE`, `pg_statistic`, `pg_class.reltuples` i autovacuum/autoanalyze.                                         |
| Automatizacija            | `PRAGMA optimize` i aplikaciono ili spolja zakazano održavanje.                          | Serverski autovacuum prati promene, održava prostor, osvežava statistike i štiti od XID wraparound-a.             |
| Fajlovi                   | Kursna SQLite baza je datoteka kojom upravlja SQLite engine.                             | PostgreSQL fizičkim fajlovima upravlja server; ne kopiraj ih ručno dok server radi.                               |

Ove operacije nisu međusobno zamenljive. SQLite `VACUUM` i PostgreSQL `VACUUM` imaju sličan naziv, ali drugačiji primarni cilj. PostgreSQL `ANALYZE` takođe nije fizičko kompaktiranje i ne predstavlja repair postupak.

## 10. Vežbe

1. Pokreni [Bash runner](../playground/cli/16_postgresql_maintenance.sh) i zapiši kojim redom potvrđuje Brightwater i `sql_learning` ciljeve.
2. U read-only izlazu pronađi `autovacuum`, `track_counts`, `autovacuum_vacuum_threshold` i `autovacuum_analyze_scale_factor`; objasni da se prikazuje trenutna konfiguracija, a ne univerzalna preporuka.
3. Uporedi `estimated_live_rows` iz `pg_stat_user_tables` sa tačnim kursnim brojem iz ranije health-check lekcije; objasni zašto se razlikuju.
4. U `TEMP` demo izlazu pronađi `DELETE 900`, procenu pre vacuum-a i broj redova nakon `VACUUM` i `ANALYZE`.
5. Objasni zašto se `VACUUM` izvršava izvan transakcije i zašto runner ne koristi opciju `psql --single-transaction`.
6. Pokreni [SQLAlchemy 2.0 primer](../sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/05_maintenance.py) i pronađi gde se proverava identitet scratch konekcije i postavlja autocommit.
7. Potvrdi da je ceo `TEMP` demo izvršen na `sql_learning`, da nema trajne tabele `maintenance_demo_12_05` i da Brightwater nije izmenjen.
8. Objasni zašto običan PostgreSQL `VACUUM` ne mora da smanji veličinu relacije i zašto se `REPACK` ne pokreće rutinski.

## 11. Samoprovera

1. Šta je MVCC i zašto PostgreSQL čuva više verzija reda?
2. Kada stara verzija postaje mrtav tuple i šta `VACUUM` radi sa njenim prostorom?
3. Koja je razlika između `VACUUM` i `ANALYZE`?
4. Zašto `n_live_tup`, `n_dead_tup` i `pg_class.reltuples` nisu uvek egzaktni brojevi?
5. Kako autovacuum bira da li su potrebni vacuum i autoanalyze?
6. Zašto autovacuum ostaje važan čak i kada aplikacija sama pokreće periodični `VACUUM`?
7. Šta je XID wraparound i kako vacuum održavanje pomaže u njegovom sprečavanju?
8. Zašto običan `VACUUM` najčešće ne vraća prostor operativnom sistemu?
9. Šta PostgreSQL 19 `REPACK` radi drugačije i zašto se ne koristi kao rutinsko održavanje?
10. Zašto `VACUUM` ne može da se izvrši u transakcionom bloku?
11. Zašto je `ON COMMIT PRESERVE ROWS` važan za privremenu tabelu u SQLAlchemy autocommit demo-u?
12. Koje su suštinske razlike između SQLite `VACUUM`, PostgreSQL `VACUUM` i PostgreSQL 19 `REPACK`?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `VACUUM`](https://www.postgresql.org/docs/19/sql-vacuum.html)
- [PostgreSQL 19 — `ANALYZE`](https://www.postgresql.org/docs/19/sql-analyze.html)
- [PostgreSQL 19 — Rutinsko vacuum održavanje](https://www.postgresql.org/docs/19/routine-vacuuming.html)
- [PostgreSQL 19 — Konfiguracija vacuum-a i autovacuum-a](https://www.postgresql.org/docs/19/runtime-config-vacuum.html)
- [PostgreSQL 19 — `REPACK`](https://www.postgresql.org/docs/19/sql-repack.html)
- [PostgreSQL 19 — Statistički sistem i monitoring](https://www.postgresql.org/docs/19/monitoring-stats.html)
- [PostgreSQL 19 — Progress reporting](https://www.postgresql.org/docs/19/progress-reporting.html)
- [SQLite izvorna lekcija 12/05](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md)
