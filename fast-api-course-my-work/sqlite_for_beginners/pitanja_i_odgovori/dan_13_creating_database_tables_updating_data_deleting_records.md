# Dan 13 — Kreiranje tabela, izmena podataka i brisanje zapisa

U ovoj lekciji razmatramo kako se kreiraju tabele, kako se ažuriraju podaci i kako se brišu zapisi u SQLite-u, uz poseban fokus na ograničenja koja osiguravaju integritet podataka. Takođe ćemo objasniti gde se Pydantic uklapa u tok obrade zahteva u FastAPI aplikaciji u odnosu na SQLite ograničenja.

---

## Pitanje: Gde se Pydantic nalazi u dijagramu toka za SQLite ograničenja?

Pydantic se nalazi **pre SQLite ograničenja na putanji zahteva koji dolazi kroz FastAPI**, ali nije obavezna stanica za svaki upis u bazu. U [lekciji o SQLite ograničenjima](../03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md) dijagram zato prikazuje dva različita puta:

1. **HTTP zahtev ka FastAPI-ju:** FastAPI koristi Pydantic da parsira i validira ulazne podatke. Ako ulaz ne prolazi validaciju, FastAPI ga obično odbije odgovorom `422` pre nego što endpoint izvrši svoj `INSERT` ili `UPDATE`.

2. **Validan zahtev:** izvršavanje nastavlja kroz endpoint i poslovnu logiku; SQLAlchemy šalje `INSERT` ili `UPDATE` SQLite-u.

3. **Direktan upis:** SQLite CLI, skripta, migracija ili druga aplikacija može poslati SQL bez FastAPI-ja i Pydantic-a.

4. **SQLite ograničenja:** u oba slučaja SQLite proverava ograničenja definisana u šemi. Ako je pravilo prekršeno, upis se odbija.

Zato je tvoja pretpostavka **uglavnom tačna**: Pydantic ide pre pokušaja upisa u bazi, pa samim tim pre provere ograničenja od strane SQLite-a. Preciznije, Pydantic stoji samo na određenom ulaznom putu — FastAPI zahtevu — a ne između svih klijenata i baze.

---

### Razlika u odgovornosti

- **Pydantic** proverava podatke na granici aplikacije, na primer da li je polje prisutno, da li može da se parsira u očekivani tip ili da li je vrednost u dozvoljenom opsegu. Time aplikacija može rano da vrati korisniku jasnu grešku.

- **SQLite ograničenja** (`NOT NULL`, `UNIQUE`, `FOREIGN KEY`, `CHECK`) čuvaju pravila na nivou baze i važe za svaki upis, bez obzira na to koji klijent ga je poslao.

Neka pravila mogu biti predstavljena na oba sloja, ali oni se međusobno ne zamenjuju.

Na primer:

- **Pydantic** može proveriti oblik ili dužinu email adrese
- **Aplikacija** može i da proveri da li email već postoji, ali konačnu jedinstvenost treba da garantuje `UNIQUE` ograničenje u SQLite-u: provera u aplikaciji sama po sebi ne pokriva druge klijente niti istovremene upise. Slično tome, postojanje povezanog reda najbolje štiti `FOREIGN KEY` ograničenje.

**Zapamti tokove:**

```text
HTTP zahtev → FastAPI/Pydantic → endpoint → SQLAlchemy → INSERT/UPDATE → SQLite ograničenja
Drugi klijent ili skripta ───────────────────→ SQL ─────→ SQLite ograničenja
```

Prvi red uključuje validaciju ulaza za API; drugi je zaobilazi. Oba se sastaju na bazi, gde SQLite sprovodi ograničenja.

---

## Pitanje: Zašto `NULL` za `id INTEGER PRIMARY KEY` generiše broj umesto da upiše `NULL`?

To je posebna osobina SQLite-a. U **običnoj rowid tabeli**, kolona deklarisana tačno kao `INTEGER PRIMARY KEY` postaje alias za skriveni `rowid` te tabele. SQLite-u je `rowid` celobrojni ključ reda, pa u toj posebnoj koloni ne čuva `NULL`: kada `INSERT` prosledi `NULL`, SQLite to tumači kao zahtev da sam izabere slobodan ID.

Zato obe naredbe ispod dobijaju automatski ID:

```sql
-- Uobičajeno i jasnije: izostavi kolonu id.
INSERT INTO example (col1, col2) VALUES ('Test', 3);

-- SQLite posebnost: eksplicitni NULL takođe traži automatski ID.
INSERT INTO example (id, col1, col2) VALUES (NULL, 'Test', 3);
```

U primeru iz lekcije, postojeći ID-jevi su `1` i `2`, pa SQLite dodeljuje `3`. Bez `AUTOINCREMENT`, automatski dodeljeni ID je obično jedan veći od najvećeg trenutno korišćenog `rowid`-a; u praznoj tabeli obično počinje od `1`. Ako je najveći ID obrisan, SQLite može kasnije ponovo da ga iskoristi. `AUTOINCREMENT` nije potreban da bi se ID automatski generisao — on menja pravilo ponovne upotrebe ID-jeva i treba ga koristiti samo kada je to posebno pravilo aplikacije.

Eksplicitni `NULL` može biti praktičan kada upit iz nekog razloga zadržava kolonu `id` u svom spisku kolona, ali je ID za taj red nepoznat. U uobičajenom kodu je jasnije izostaviti `id` iz `INSERT` naredbe.

---

### Kada ovo pravilo važi?

**Automatsko dodeljivanje vrednosti za neku kolonu na ovaj način** važi samo u slučaju kada je **samo i isključivo samo** ta kolona deklarisana **tačno** kao `INTEGER PRIMARY KEY` u **`rowid` tabeli**.

Pod **`rowid` tabelom** se podrazumeva tabela koja je definisana bez naredbe `WITHOUT ROWID`. Ovo znači da je svaka tabela sa **jednim** `INTEGER PRIMARY KEY`-em ujedno i **prava rowid tabela**.

Ova veza u kojoj jedina `INTEGER PRIMARY KEY` kolona istovremeno postaje i alijas za **skriveni** `rowid` ključ, tj. vrednost kolone `id` postaje jednaka vrednosti `rowid`-a, i upravo ta veza omogućava automatsko generisanje ID-ja.

**NAPOMENA:** Ovo pravilo o automatskom dodeljivanju ID-ja preko `INTEGER PRIMARY KEY` kolone i njena veza sa skrivenim `rowid`-om **NE** važi samo zato što je kolona „celobrojnog tipa/INTEGER“ ili zato što je deo primarnog ključa (`PRIMARY KEY`):

- `INT PRIMARY KEY`, `TEXT PRIMARY KEY` i složeni primarni ključevi **nisu isti** poseban slučaj kao `INTEGER PRIMARY KEY` u **rowid tabeli**. `INT PRIMARY KEY` se ponaša kao `INTEGER PRIMARY KEY` samo u sintaksi, ali ne ostvaruje automatsko generisanje ID-ja preko `rowid`-a.

Primeri gde se ne primenjuje automatsko generisanje ID-ja preko `rowid`-a uključuju:

```sql
-- Primer 1: `INT PRIMARY KEY` ne koristi `rowid` automatski
CREATE TABLE primer1 (
    id INT PRIMARY KEY,
    ime TEXT
);

-- Ubacivanje podataka u primer1 tabelu
INSERT INTO primer1 (id, ime) VALUES (1, 'Marko');
INSERT INTO primer1 (id, ime) VALUES (2, 'Jelena');
INSERT INTO primer1 (id, ime) VALUES (3, 'Petar');

-- Ako pokušamo da ubacimo red sa istim ID-jem, dobićemo grešku zbog ponovljenog primarnog ključa
INSERT INTO primer1 (id, ime) VALUES (3, 'Ana');

-- Rezultat će biti greška:
Error near line 10: UNIQUE constraint failed: primer1.id

-- Dokaz da uneta vrednost `NULL` kao vrednost kolone `id` ali i izostavljanje vrednosti za kolonu `id` ne generiše automatski ID u primeru sa `INT PRIMARY KEY`
INSERT INTO primer1 (id, ime) VALUES (NULL, 'Miloš');
INSERT INTO primer1 (id, ime) VALUES (NULL, NULL);

-- Rezultat neće biti greška. Vrednost `NULL` će biti prihvaćena, ali automatski ID neće biti generisan.
-- Dakle, u slučaju `INT PRIMARY KEY`, automatsko generisanje ID-ja preko `rowid` ne funkcioniše pa je potrebno ručno dodeljivanje ID-ja, za razliku od `INTEGER PRIMARY KEY` kolone.

SELECT * FROM primer1;

╭──────┬────────╮
│  id  │  ime   │
╞══════╪════════╡
│    1 │ Marko  │
│    2 │ Jelena │
│    3 │ Petar  │
│ NULL │ Miloš  │
│ NULL │ NULL   │
╰──────┴────────╯

-- Dokaz da ne uneta vrednost za kolonu `id` takođe ne generiše automatski ID u primeru sa `INT PRIMARY KEY`
INSERT INTO primer1 (ime) VALUES ('Luka');

-- Rezultat neće biti greška: vrednost `NULL` će biti prihvaćena, ali automatski ID neće biti generisan.
SELECT * FROM primer1;

╭──────┬────────╮
│  id  │  ime   │
╞══════╪════════╡
│    1 │ Marko  │
│    2 │ Jelena │
│    3 │ Petar  │
│ NULL │ Miloš  │
│ NULL │ NULL   │
│ NULL │ Luka   │
╰──────┴────────╯
```

Zaključak: `INT PRIMARY KEY` ne generiše automatski ID, već prihvata `NULL` kao validnu vrednost, za razliku od `INTEGER PRIMARY KEY` koji koristi `rowid` za automatsko generisanje ID-ja.

```sql
-- Primer 2: `TEXT PRIMARY KEY` ne koristi `rowid` automatski
CREATE TABLE primer2 (
    id TEXT PRIMARY KEY,
    ime TEXT
);

-- Ubacivanje podataka u primer2 tabelu
INSERT INTO primer2 (id, ime) VALUES ('abc', 'Jovana');
INSERT INTO primer2 (id, ime) VALUES ('def', 'Ana');
INSERT INTO primer2 (id, ime) VALUES ('ghi', 'Milan');

-- Za unetu NULL vrednost u kolonu `id` ne dobijamo grešku jer `TEXT PRIMARY KEY` ne koristi `rowid` i prihvata NULL kao validnu vrednost
INSERT INTO primer2 (id, ime) VALUES (NULL, 'Petar');

SELECT * FROM primer2;

╭──────┬────────╮
│  id  │  ime   │
╞══════╪════════╡
│ abc  │ Jovana │
│ def  │ Ana    │
│ ghi  │ Milan  │
│ NULL │ Petar  │
╰──────┴────────╯

-- Ubacivanje još jednog reda sa NULL vrednošću u kolonu `id`
INSERT INTO primer2 (id, ime) VALUES (NULL, 'Luka');

-- Ne dobijamo grešku prilikom ubacivanja NULL vrednosti u kolonu `id` jer `TEXT PRIMARY KEY` ne koristi `rowid` i prihvata NULL kao validnu vrednost. Takođe i ponavljanje NULL vrednosti u koloni `id` je dozvoljeno.

SELECT * FROM primer2;

╭──────┬────────╮
│  id  │  ime   │
╞══════╪════════╡
│ abc  │ Jovana │
│ def  │ Ana    │
│ ghi  │ Milan  │
│ NULL │ Petar  │
│ NULL │ Luka   │
╰──────┴────────╯

-- Ubacivanje ponovljene vrednosti za kolonu `id` ('abc' se već pojavljuje u `id` koloni) i ponovljene vrednosti za kolonu `ime` ('Petar' se već pojavljuje u `ime` koloni kao vrednost)
INSERT INTO primer2 (id, ime) VALUES ('abc', 'Petar');

-- Rezultat će biti greška zbog kršenja jedinstvenog ograničenja primarnog ključa na koloni `id`:
Error near line 20: UNIQUE constraint failed: primer2.id

-- Ubacivanje reda bez unete vrednosti za kolonu `id` i ponovljene vrednosti u koloni `ime`
INSERT INTO primer2 (ime) VALUES ('Petar');

-- Rezultat neće biti greška, već će se ubaciti red sa NULL vrednošću u kolonu `id` i ponovljenom vrednošću u koloni `ime`:

SELECT * FROM primer2;

╭──────┬────────╮
│  id  │  ime   │
╞══════╪════════╡
│ abc  │ Jovana │
│ def  │ Ana    │
│ ghi  │ Milan  │
│ NULL │ Petar  │
│ NULL │ Luka   │
│ NULL │ Petar  │
╰──────┴────────╯
```

**ZAKLJUČAK:**

- Kolona `ime` može imati **ponovljene vrednosti i `NULL` vrednosti** bez problema pošto kolonu `ime` ne sadrži automatski UNIQUE ograničenje. Ovo znači da moramo eksplicitno definisati UNIQUE ograničenje ako želimo da kolona `ime` bude jedinstvena.

- Kolona `id` je drugačija i ona **automatski sadrži UNIQUE ograničenje zbog toga što je primarni ključ.** Ne koristi `rowid` tj. **ne postaje implicitno `rowid` kolona preko alijasa** i ponaša se kao obična kolona sa UNIQUE ograničenjem. **Možemo eksplicitno uneti vrednost `NULL` više puta u kolonu `id`** pošto u SQLite-u važi pravilo da **UNIQUE ograničenje za kolonu ne tretira više NULL vrednosti kao kršenje jedinstvenosti.**

Dakle:

- `TEXT PRIMARY KEY` ne koristi `rowid` i **dozvoljava NULL vrednosti**

- `INT PRIMARY KEY` nije isto što i `INTEGER PRIMARY KEY` i ne koristi `rowid` automatski. `INT PRIMARY KEY` ne generiše automatski ID, već prihvata `NULL` kao validnu vrednost i može imati više `NULL` vrednosti. Takođe, ako ne unesemo vrednost za `INT PRIMARY KEY`, neće se automatski generisati ID, već će se ubaciti `NULL`.

---

### Složeni primarni ključevi i `INTEGER PRIMARY KEY`

Složeni primarni ključevi i `INTEGER PRIMARY KEY` imaju međusobno drugačije ponašanje u pogledu **automatskog generisanja vrednosti i NULL vrednosti**. Takođe se razlikuju i od običnih primarnih ključeva definisanih kao `INT PRIMARY KEY` i `TEXT PRIMARY KEY`.

**Složeni primarni ključ/composite primary key ne može** imati `NULL` vrednosti u bilo kojoj koloni koja učestvuje u složenom primarnom ključu. Na primer `PRIMARY KEY (id1, id2)` -> ni `id1` ni `id2` ne mogu biti `NULL`.

```sql
-- Primer 3: složeni primarni ključ ne koristi `rowid` automatski
CREATE TABLE primer3 (
    id1 INTEGER,
    id2 INTEGER,
    ime TEXT,
    PRIMARY KEY (id1, id2)
);

-- Ubacivanje podataka u primer3 tabelu
INSERT INTO primer3 (id1, id2, ime) VALUES (4, 5, 'Nikola');
INSERT INTO primer3 (id1, id2, ime) VALUES (5, 6, 'Ivana');
INSERT INTO primer3 (id1, id2, ime) VALUES (6, 7, 'Marko');

-- Ako pokušamo da ubacimo red sa istim (id1, id2), dobićemo grešku zbog primarnog ključa
INSERT INTO primer3 (id1, id2, ime) VALUES (4, 5, 'Petar');
Error near line 32: UNIQUE constraint failed: primer3.id1, primer3.id2

--Takođe, ubacivanje samo jednog reda sa istom vrednosti koja već postoji u bilo kojoj od kolona koja učestvuje u složenom primarnom ključu neće izazvati grešku. Greška se javlja samo kada kombinacija svih kolona koje čine složeni primarni ključ nije jedinstvena, kao u primeru iznad gde pokušavamo da ubacimo `(4, 5, 'Petar')`.

INSERT INTO primer3 (id1, id2, ime) VALUES (4, 8, 'Jovana');

SELECT * FROM primer3;

╭─────┬─────┬────────╮
│ id1 │ id2 │  ime   │
╞═════╪═════╪════════╡
│   4 │   5 │ Nikola │
│   5 │   6 │ Ivana  │
│   6 │   7 │ Marko  │
│   4 │   8 │ Jovana │
╰─────┴─────┴────────╯

-- Ubacivanje redova sa NULL vrednostima u kolone koje učestvuju u složenom primarnom ključu ne izaziva grešku sve dok kombinacija svih kolona koje čine primarni ključ ostaje jedinstvena. Takođe, NULL se može koristiti više puta u istim i različitim kolonama koje učestvuju u složenom primarnom ključu, sve dok kombinacija svih kolona ostaje jedinstvena.

INSERT INTO primer3 (id1, id2, ime) VALUES (NULL, 9, 'Ana');
INSERT INTO primer3 (id1, id2, ime) VALUES (NULL, 10, 'Milan');
INSERT INTO primer3 (id1, id2, ime) VALUES (NULL, NULL, NULL);
INSERT INTO primer3 (id1, id2, ime) VALUES (1, NULL, 'Petar');

SELECT * FROM primer3;

╭──────┬──────┬────────╮
│ id1  │ id2  │  ime   │
╞══════╪══════╪════════╡
│    4 │    5 │ Nikola │
│    5 │    6 │ Ivana  │
│    6 │    7 │ Marko  │
│    4 │    8 │ Jovana │
│ NULL │    9 │ Ana    │
│ NULL │   10 │ Milan  │
│ NULL │ NULL │ NULL   │
│    1 │ NULL │ Petar  │
╰──────┴──────┴────────╯

-- Ubacivanje vrednosti u tabelu primer3 bez eksplicitnog ID-ja za kolonu id1 i id2
INSERT INTO primer3 (ime) VALUES ('Marko');

SELECT * FROM primer3;

╭──────┬──────┬────────╮
│ id1  │ id2  │  ime   │
╞══════╪══════╪════════╡
│    4 │    5 │ Nikola │
│    5 │    6 │ Ivana  │
│    6 │    7 │ Marko  │
│    4 │    8 │ Jovana │
│ NULL │    9 │ Ana    │
│ NULL │   10 │ Milan  │
│ NULL │ NULL │ NULL   │
│    1 │ NULL │ Petar  │
│ NULL │ NULL │ Marko  │
╰──────┴──────┴────────╯
```

**ZAKLJUČAK:**

- U prethodnim primerima smo videli da `INTEGER PRIMARY KEY` u **rowid tabeli automatski dodeljuje ID kada se izostavi ili se prosledi `NULL`.**

- Međutim, običan `INT PRIMARY KEY` bez `AUTOINCREMENT` ili `rowid` mehanizma **ne generiše automatski vrednost za ID kolonu, već zahteva eksplicitnu vrednost.** To znači da pokušaj ubacivanja `NULL` ili izostavljanje vrednosti za kolonu `id` u tabeli definisanoj kao `INT PRIMARY KEY` ne izaziva automatsko dodeljivanje ID-ja već se `id` koloni dodeljuje vrednost `NULL`.

- `AUTOINCREMENT` menja pravilo **ponovne upotrebe `ID`-jeva** i treba ga koristiti samo kada je to posebno pravilo aplikacije. `AUTOINCREMENT` nam u suštini **garantuje da SQLite neće ponovo koristiti prethodno dodeljene `ID`-jeve, čak i ako su obrisani.**

- `AUTOINCREMENT` se koristi samo u kombinaciji sa `INTEGER PRIMARY KEY` kolonom u **rowid tabeli** i menja ponašanje automatskog dodeljivanja ID-ja tako da SQLite neće ponovo koristiti prethodno dodeljene ID-jeve, čak i ako su obrisani. Bez `AUTOINCREMENT`, SQLite može ponovo koristiti obrisane ID-jeve.

---

### WITHOUT ROWID tabele i automatsko dodeljivanje ID-ja

- `WITHOUT ROWID` tabela nema skriveni `rowid`, pa njena `INTEGER PRIMARY KEY` kolona ne dobija automatski vrednost kolone `id` SQLite-ovim mehanizmom kreiranja konekcije između `INTEGER PRIMARY KEY` kolone i `rowid`-a.

- Ako se umesto `NULL` prosledi konkretan ceo broj, SQLite koristi taj broj, pod uslovom da ne krši primarni ključ.

```sql
-- Primer WITHOUT ROWID tabele
CREATE TABLE bez_rowid (
    id INTEGER PRIMARY KEY,
    ime TEXT
) WITHOUT ROWID;

-- Ubacivanje sa konkretnim ID-jem je dozvoljeno
INSERT INTO bez_rowid (id, ime) VALUES (1, 'Jovan');
INSERT INTO bez_rowid (id, ime) VALUES (2, 'Petar');
INSERT INTO bez_rowid (id, ime) VALUES (3, 'Ana');

-- Ubacivanje s novim ID-jem i NULL vrednošću za ime ne izaziva grešku
INSERT INTO bez_rowid (id, ime) VALUES (4, NULL);

SELECT * FROM bez_rowid;

╭────┬───────╮
│ id │  ime  │
╞════╪═══════╡
│  1 │ Jovan │
│  2 │ Petar │
│  3 │ Ana   │
│  4 │ NULL  │
╰────┴───────╯

-- Ubacivanje bez eksplicitnog ID-ja nije dozvoljeno
INSERT INTO bez_rowid (ime) VALUES ('Marko');
Error near line 56: NOT NULL constraint failed: bez_rowid.id

-- Ubacivanje sa NULL neće automatski generisati ID i nije dozvoljeno u WITHOUT ROWID tabeli
INSERT INTO bez_rowid (id, ime) VALUES (NULL, 'Marko');
Error near line 58: NOT NULL constraint failed: bez_rowid.id

-- Ubacivanje sa postojećim ID-jem će izazvati grešku zbog kršenja automatskog dodeljivanja UNIQUE vrednosti  za primarni ključ.

--Ovo važi za sve vrste tabela sa `WITHOUT ROWID` i `INTEGER PRIMARY KEY` kolonom, ali i sa `INT PRIMARY KEY` kolonom u rowid tabelama.

INSERT INTO bez_rowid (id, ime) VALUES (1, 'Marko');
Error near line 61: UNIQUE constraint failed: bez_rowid.id

-- Ubacivanje sa novim ID-jem koji još ne postoji u tabeli sa ponovljenom vrednošću za kolonu `ime` (koja nije jedinstvena) neće izazvati grešku, jer se krši samo jedinstvenost ID-ja, a ne drugih kolona.

INSERT INTO bez_rowid (id, ime) VALUES (5, 'Ana');
INSERT INTO bez_rowid (id, ime) VALUES (6, NULL);

SELECT * FROM bez_rowid;

╭────┬───────╮
│ id │  ime  │
╞════╪═══════╡
│  1 │ Jovan │
│  2 │ Petar │
│  3 │ Ana   │
│  4 │ NULL  │
│  5 │ Ana   │
│  6 │ NULL  │
╰────┴───────╯
```

**ZAKLJUČAK:**

- `NULL` ne znači automatski **„izgeneriši ID“ kod svih vrsta PRIMARY KEY kolona u tabelama.**

- **Vrednost u `PK` koloni ali i u drugim kolonama** će biti **prihvaćena ili odbijena** u skladu sa konkretnom **šemom tabele i njenim ograničenjima.**

**Pod konkretnom šemom tabele podrazumeva se analiza definicije tabele i njenih ograničenja:**

1. Da li je tabela definisana kao tabela sa **običnim `rowid`-om ili bez `rowid`-a**

2. Da li je `PK` kolona u tabeli deklarisana sa `INTEGER PRIMARY KEY` (što omogućava automatsko generisanje ID-ja, tabela ima posebnu vezu sa `rowid`-om) ili je definisana na neki drugi način koji ne omogućava automatsko generisanje ID-ja (npr. tabela ima običan `PRIMARY KEY` bez `INTEGER` tipa ili je `PK` složena kombinacija više kolona ili je tabela definisana kao `WITHOUT ROWID` tabela).

Ovo takođe objašnjava zašto `PRAGMA table_info` može prikazati `dflt_value` kao `NULL`, iako se ID automatski dodeljuje. `dflt_value` u tabeli nam govori da li je u šemi definisan izraz `DEFAULT`. Ako nije definisan `DEFAULT`, to ne znači da SQLite neće automatski dodeliti ID u rowid tabeli sa `INTEGER PRIMARY KEY` kolonom. Treba imati na umu da automatsko dodeljivanje ovde dolazi iz posebne veze `INTEGER PRIMARY KEY` kolone sa `rowid`-em, a ne iz `DEFAULT` klauzule.

---

### Da li se isto ponašanje primenjuje u drugim DBMS-ovima?

**Ne kao opšte SQL pravilo.** Automatsko generisanje ID-ja i značenje eksplicitnog `NULL` zavise od DBMS-a i deklaracije kolone. Neki sistemi imaju slično ponašanje, ali obično zahtevaju svoj poseban mehanizam:

| DBMS       | Potrebna deklaracija / pravilo                           | Kako se traži automatski ID                                                                                               |
| ---------- | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| SQLite     | `id INTEGER PRIMARY KEY` u rowid tabeli                  | Izostavi `id` ili navedi `NULL`.                                                                                          |
| MySQL      | Kolona deklarisana sa `AUTO_INCREMENT`                   | Možeš izostaviti kolonu; za takvu kolonu i `NULL` traži sledeći broj. Sam `PRIMARY KEY` nije isto što i `AUTO_INCREMENT`. |
| PostgreSQL | Identity kolona, npr. `GENERATED BY DEFAULT AS IDENTITY` | Izostavi kolonu ili koristi `DEFAULT`; nemoj pretpostaviti da eksplicitni `NULL` pokreće generator.                       |
| SQL Server | Kolona sa svojstvom `IDENTITY(seed, increment)`          | Uobičajeno je izostaviti kolonu iz `INSERT`-a; ručno zadavanje vrednosti zahteva posebno uključivanje `IDENTITY_INSERT`.  |

Praktično pravilo: **ne oslanjaj se na eksplicitni `NULL` kao prenosiv način za generisanje ID-ja**. Koristi mehanizam predviđen za izabrani DBMS; kada je kolona auto-generisana, najčešće je izostavi iz `INSERT` liste.

---

## Pitanje: Kako strani ključ povezuje dve tabele?

Strani ključ je ograničenje u **tabeli deteta**. On proverava da li vrednost FK kolone deteta upućuje na postojeći ključ u **tabeli roditelja**. To održava referencijalni integritet: ne možemo, na primer, dodati zaposlenog koji pripada departmanu koji ne postoji.

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys; -- proveri da rezultat bude 1

CREATE TABLE departments (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE employees (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    department_id INTEGER NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(id)
);

INSERT INTO departments (name) VALUES ('IT');
INSERT INTO employees (name, department_id) VALUES ('Ana', 1);
INSERT INTO employees (name, department_id) VALUES ('Petar', 1);

-- Odbija se jer roditelj sa id=999 ne postoji:
-- INSERT INTO employees (name, department_id) VALUES ('Mina', 999);
```

### Kako čitati ovaj primer?

- `departments.id` je primarni ključ i roditeljski ključ na koji pokazuje FK.
- `employees.department_id` je FK kolona u tabeli deteta. Njena vrednost `1` mora odgovarati postojećem `departments.id`.
- Dva zapisa zaposlenih smeju imati `department_id = 1`. FK kolona deteta **ne mora biti jedinstvena**; tako se modeluje veza „jedan departman — više zaposlenih“.
- Ciljna roditeljska kolona (ili kombinacija kolona kod složenog ključa) mora biti `PRIMARY KEY` ili `UNIQUE`. Bez jedinstvenosti, ista vrednost bi mogla da identifikuje više roditelja.
- `department_id NOT NULL` zahteva da svaki zaposleni u ovom primeru bude dodeljen departmanu. Kada FK kolona dozvoljava `NULL`, `NULL` se tretira kao nenavedena veza i ne mora odgovarati roditeljskom redu. FK ne zahteva da svaki departman ima zaposlene — proverava reference koje postoje na strani deteta.

FK ograničenje **ne spaja automatski** tabele. Ono validira vezu; ako želiš da dobiješ podatke iz obe tabele, napiši `JOIN`:

```sql
SELECT employees.name, departments.name AS department
FROM employees
JOIN departments ON departments.id = employees.department_id;
```

U SQLite-u sama deklaracija FK-a nije dovoljna da bi se provera izvršila: moraš uključiti `PRAGMA foreign_keys = ON` za **svaku konekciju**, pre nego što započne transakcija. Zbog toga treba proveriti podešavanje i u CLI-ju i u aplikaciji. Primer i detaljnija diskusija nalaze se u [teorijskoj lekciji o ograničenjima](../03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md#foreign-key--referencijalna-veza).

---
