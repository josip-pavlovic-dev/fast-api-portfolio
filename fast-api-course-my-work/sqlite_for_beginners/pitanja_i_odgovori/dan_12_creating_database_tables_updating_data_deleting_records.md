# Dan 12 — Kreiranje tabela, izmena i brisanje podataka

> U ovom danu se fokusiramo na kreiranje tabela, izmenu i brisanje podataka u SQLite bazama koristeći SQLAlchemy i direktno SQL. Posebno se obraća pažnja na razliku između read-only i memorijskih baza, kao i na pravilno korišćenje `create_all()` metode.

## Pitanje: Kako radi SQLAlchemy Chinook playground i kada se koristi `create_all()`?

U ovom delu se objašnjava kako se koriste SQLAlchemy ORM modeli i `engine` za rad sa postojećim Chinook bazama, kao i kako se kreiraju nove tabele u memorijskoj bazi za vežbanje. Posebno se naglašava da `create_all()` ne menja postojeće tabele i da se ne koristi za migracije.

U suštini, **SQLAlchemy Chinook playground** omogućava rad sa postojećom bazom podataka bez rizika od njenog oštećenja, dok memorijska baza služi za eksperimentisanje sa kreiranjem i modifikacijom tabela i podataka. `create_all()` se koristi samo kada želimo da kreiramo tabele koje još ne postoje, i to isključivo u kontekstu memorijske ili probne baze.

Napomena: `create_all()` neće obrisati ili izmeniti postojeće tabele, pa se ne koristi za migracije ili promene šeme u postojećim bazama. Za takve operacije koriste se alati za migraciju kao što je Alembic.

Takođe, `create_all()` se obično poziva nad `engine` koji je povezan sa memorijskom ili probnom bazom, a ne nad glavnom read-only bazom, kako bi se izbeglo nenamerno kreiranje novih tabela u produkcionoj bazi.

---

### Zašto je editor prijavio greške u primeru `DISTINCT`?

U [05_distinct.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py) tri upita vraćaju redove različitog oblika: grad, par država–grad i grad sa `NOCASE` kolacijom.

U Python-u je dozvoljeno da se ista promenljiva `row` koristi u više petlji, ali proveravač tipova je za naredne dve petlje prijavio **incompatible types in assignment** jer je početni tip vezan za prvu petlju. Zato primer sada koristi različita imena: `city_row`, `country_city_row` i `nocase_row`. Podaci i SQL logika se time ne menjaju.

Quick Fix je zamenio funkcijski oblik `collate(Customer.city, "NOCASE")` metodom `Customer.city.collate("NOCASE")`. Oba oblika u ovom primeru grade isti SQL. Metod ne traži zaseban import funkcije `collate`, što čini promenu ispravnom, a `COLLATE` se i dalje primenjuje u `SQL`-u.

Proverom na zasebnim memorijskim podacima, `Paris` i `PARIS` tretiraju se kao jedna vrednost, dok `NULL` ostaje posebna vrednost.

---

### Dva prostora za vežbanje

1. **SQL Playground oblasti 02:** koristiš postojeću `playground/databases/chinook_practice.db` u read-only režimu. SQL skripte čitaju podatke; izuzetak za lekciju o tipovima su SQLite `TEMP` tabele, koje postoje samo u toj konekciji.

2. **SQLAlchemy Chinook Playground oblasti 02:** Python skripte u `sqlalchemy_chinook/playground/` čitaju istu postojeću radnu kopiju preko `SessionLocal`. `engine` je podešen sa SQLite `mode=ro`, tako da ta konekcija odbija upis u glavnu bazu.

3. **Vežbe oblasti 03 koje menjaju šemu ili podatke:** koristi novu zasebnu memorijsku bazu `:memory:` i probne modele/tabele, a ne Chinook bazu.

- Primer je u [SQLAlchemy Chinook README-u](../sqlalchemy_chinook/README.md#kako-su-podeljeni-sql-i-sqlalchemy-playground)

- Potpuni primer za ograničenja je u [lekciji 01 oblasti 03](../03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md)

**NAPOMENA:** `Read-only` podešavanje važi za tu konekciju (`engine` koji je otvoren u read-only režimu). `Read-only` režim **ne sprečava neki drugi `engine` ili drugi alat da otvori istu datoteku za pisanje**. Zato uvek proveri koju bazu i koji `engine` koristiš.

---

### `Base`, modeli, `engine`, sesija i `create_all()`

- `Base` i ORM modeli **opisuju** mapiranje postojećih Chinook tabela u Python-u. Njihovo uvoženje ne kreira tabele.

- `engine` određuje vezu sa konkretnom bazom. Paketov `engine` je namenjen postojećoj Chinook radnoj kopiji u read-only režimu.

- `SessionLocal()` pravi ORM sesiju na tom `engine`-u. Kroz `session.execute(select(...))` čitaš podatke; oblast 02 ne zahteva kreiranje tabela.

- `Base.metadata.create_all(engine)` je eksplicitna DDL operacija koja pokušava da kreira nedostajuće tabele na **bazi na koju pokazuje prosleđeni `engine`**. Ne popunjava početne podatke, ne menja postojeće tabele da bi se uskladile sa modelima i nije alat za migracije. Nemoj je pokretati nad glavnom ni radnom Chinook bazom.

- Za učenje `CREATE TABLE` koristi **nov** `create_engine("sqlite:///:memory:")` i posebne probne modele. `PracticeBase.metadata.create_all(memory_engine)` tada radi nad privremenom bazom, a ne nad `SessionLocal` ili Chinook fajlovima. Kada se zatvore sve konekcije te memorijske baze, podaci nestaju.

---

### Kako pokrenuti primer oblasti 02

Iz korena repozitorijuma, u Bash terminalu, koristeći `.venv`:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/05_distinct.py
```

Za drugu lekciju zameni ime poslednjeg `.py` fajla. `python.analysis.extraPaths` pomaže editoru da razreši importe, ali **ne menja** Pythonovu runtime putanju; zato terminalska komanda i dalje navodi `PYTHONPATH`.

---

## Provera Python vežbi 01–04 i priprema oblasti 03

U prve četiri SQLAlchemy skripte oblasti 02 izmene Quick Fix-a zadržavaju nameru primera: u lekciji 01 dodati su tipovi izrazima i rezultatu, a u lekcijama 03 i 04 različita imena promenljivih za rezultate različitog oblika. Lekcija 02 poredi ORM `Album` objekat sa redom izabranih kolona.

Za vežbu sortiranja u lekciji 04 proširen je prikaz kompanija na 15 redova: u trenutnoj kopiji to pokazuje svih 10 redova sa poznatom kompanijom, pa pet `NULL` vrednosti na kraju. Ako se sadržaj kopije promeni, broj poznatih vrednosti može biti drugačiji, pa prilagodi `LIMIT`.

Svih sedam **SQL skripti oblasti 03 izvršava se samostalno, svaka u novoj `:memory:` bazi**.

U [Danu 07](./dan_07_creating_database_tables_updating_data_deleting_records.md) dopunjen je izvršiv primer za zadatak 7 lekcije o ograničenjima: SQLAlchemy `default` naspram baznog `server_default`.

---

## Plan za preostale oblasti starog i ažuriranog kursa

Oblasti 04, 05 i 06 pripadaju starom delu kursa i pripremamo ih za vežbanje na **Chinook** kopiji. Oblast 07 i naredne oblasti korisnik radi tek po završetku starog dela. U ažuriranom kursu **Brightwater** je primarna baza za vežbanje, a Chinook sekundarna, za dodatne primere ili poređenja. Upiti se prilagođavaju šemi konkretne baze, jer tabele i kolone nisu nužno identične.

### Šta je pronađeno u početnom pregledu

| Oblast                                                      | Lekcije | SQL skripte | Vodič                                            |
| ----------------------------------------------------------- | ------: | ----------: | ------------------------------------------------ |
| [04 — Operatori](../04_some_sqlite_operators/README.md)     |       5 |           5 | [Dan 08](./dan_08_some_sqlite_operators.md)      |
| [05 — JOIN](../05_table_joins/README.md)                    |       4 |           4 | [Dan 09](./dan_09_table_joins.md)                |
| [06 — Agregati](../06_sqlite_aggregate_functions/README.md) |       9 |           9 | [Dan 10](./dan_10_sqlite_aggregate_functions.md) |

Svaka lekcija ima odeljak sa vežbama, a svih 18 SQL skripti iz oblasti 04–06 uspešno se izvršilo nad `chinook_practice.db` u read-only režimu. Za oblasti 04, 05 i 06 postoje i upareni SQLAlchemy primeri: pet za oblast 04, četiri za oblast 05 i devet za oblast 06. Python primeri su pokrenuti preko `.venv` i provereni nad istom read-only kopijom; rubni CTE primeri koriste samo podatke unutar upita.

Za oblast 04 dodat je [SQLAlchemy playground](../sqlalchemy_chinook/playground/04_some_sqlite_operators/) sa pet primera: `BETWEEN`, `IN`, `LIKE`, `GLOB` i `LIMIT`. Pokreću se iz korena repozitorijuma preko `.venv` i `PYTHONPATH`, kao što je prikazano u [uputstvu](../sqlalchemy_chinook/README.md#oblast-04--operatori). Ne pozivaju `create_all()` i koriste postojeću read-only Chinook konekciju.

Za oblast 05 dodat je [SQLAlchemy playground](../sqlalchemy_chinook/playground/05_table_joins/) sa po jednim primerom za `LEFT`, `INNER`, `CROSS` i `SELF JOIN`. Dodate su SQLAlchemy veze u lekcije, uključujući objašnjenja za `true()` kod Dekartovog proizvoda i `aliased()` kod self join-a. Dan 09 sada povezuje Python primere, a nebrojčani naslovi primera uklanjaju zabunu zbog neusaglašenih brojeva između teorije i vodiča.

Oblast 06 je sada usklađena sa ostalim oblastima: svaka od devet lekcija povezana je sa SQL i Python primerom, dodato je objašnjenje SQLAlchemy 2.0 i dopunjeni su README-i i Dan 10. Pregledani su transkripti svih devet lekcija; teorija razjašnjava da `COUNT(*)` broji redove, ispravlja delilac `6000` u `60000` za milisekunde u minute i objašnjava zašto `HAVING` bez `GROUP BY` u agregatnom upitu filtrira implicitnu grupu, a ne pojedinačne redove. Oblasti 04–06 starog kursa su pripremljene za učenje na Chinook radnoj kopiji.

Ispravljen je rubni slučaj u teoriji i README-u oblasti 04: ako je **granica** `BETWEEN` izraza `NULL`, rezultat nije uvek `UNKNOWN`. SQLite potvrđuje da `1 BETWEEN NULL AND 0` daje `0`, jer je `1 <= 0` netačno, dok `1 BETWEEN NULL AND 2` daje `NULL`. To ne menja pravilo da `WHERE` zadržava samo tačne uslove. Primer sa `NULL` kao levom vrednošću i poznatim granicama je zaseban slučaj.

U [SQLAlchemy Brightwater paketu](../sqlalchemy_brightwater/README.md) već postoje modeli, sesija i primeri u README-u za spojeve, agregate i druge teme ažuriranog kursa. Njegov `engine` otvara Brightwater radnu kopiju read-only; zaseban Chinook paket koristi svoju Chinook kopiju, takođe read-only. Ne treba pretpostaviti da je to jedan paket koji menja baze automatski. Oba modela opisuju postojeće šeme, ne kreiraju tabele samim importom.

Glavni [README kursa](../README.md) opisuje samo oblasti 00–06 kao obuhvaćen materijal, iako postoje i pripremljene oblasti posle njih; treba ga uskladiti sa novim redosledom učenja, bez predstavljanja ažuriranog dela kao već odrađenog. Dnevni plan takođe ne raspoređuje oblasti posle 02.

---

### Naredni rad

Oblasti 04–06 su pripremljene za samostalno učenje i vežbanje. Za oblast 06 provereno je svih devet SQL skripti u read-only režimu, a svih devet novih Python primera izvršeno je kroz `.venv` i poređeno sa odgovarajućim SQL primerima, uključujući rubne slučajeve. SQLite CLI je pri ovom pregledu verzije 3.54.1, a Python koristi SQLite 3.45.1, pa razlike verzija treba uzeti u obzir pri proveri primera.

Postojeće baze nisu menjane. Za upite nad radnim kopijama koristimo read-only konekcije; izmene šeme i podataka proveravamo u zasebnoj memorijskoj bazi, osim ako korisnik izričito ne zatraži drugačije. Ažurirani deo kursa ne treba menjati u okviru ove pripreme.

---
