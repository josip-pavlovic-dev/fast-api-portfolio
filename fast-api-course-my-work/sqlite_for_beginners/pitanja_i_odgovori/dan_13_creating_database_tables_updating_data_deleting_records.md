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

Automatsko dodeljivanje na ovaj način važi za **jednu kolonu deklarisanu tačno kao `INTEGER PRIMARY KEY` u rowid tabeli**. Ne važi samo zato što je kolona „celobrojnog tipa“ ili zato što je deo primarnog ključa:

- `INT PRIMARY KEY`, `TEXT PRIMARY KEY` i složeni primarni ključevi nisu isti poseban slučaj kao `INTEGER PRIMARY KEY` u rowid tabeli.

- `WITHOUT ROWID` tabela nema skriveni `rowid`, pa njena `INTEGER PRIMARY KEY` kolona ne dobija ID ovim mehanizmom automatski.

- Ako se umesto `NULL` prosledi konkretan ceo broj, SQLite koristi taj broj, pod uslovom da ne krši primarni ključ.

Kod ostalih definicija kolona, `NULL` ne znači automatski „izgeneriši ID“: vrednost će biti prihvaćena ili odbijena u skladu sa konkretnom šemom i njenim ograničenjima.

Ovo takođe objašnjava zašto `PRAGMA table_info` može prikazati `dflt_value` kao `NULL`, iako se ID automatski dodeljuje. `dflt_value` govori da li je u šemi definisan izraz `DEFAULT`; automatsko dodeljivanje ovde dolazi iz posebne veze `INTEGER PRIMARY KEY` kolone sa `rowid`-em, a ne iz `DEFAULT` klauzule.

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
