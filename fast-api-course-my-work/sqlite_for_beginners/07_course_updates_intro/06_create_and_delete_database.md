# 06 — Kreiranje i brisanje SQLite baze

## Cilj lekcije

Do sada smo otvarali postojeće baze Chinook i Brightwater. Sada upoznajemo kako nastaje nova SQLite baza, kako joj dodajemo tabelu i podatak, i šta uopšte znači brisanje baze.

Video koristi DB Browser i Windows komande. Naš rad je prilagođen **VS Code-u i WSL/Linux terminalu**. Pošto je brisanje destruktivno, praktični deo ove lekcije radi isključivo sa novom **memorijskom bazom**: nijednu postojeću bazu nećemo kreirati ponovo, menjati niti brisati.

Prethodna lekcija: [Pregled baze u VS Code-u](./05_tour_of_DB_browser_for_SQlite.md).

Sledeća oblast: [Čitanje podataka — SELECT, izrazi i aliasi](../08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md).

---

## 1. Šta znači „kreirati bazu“ u SQLite-u?

U uobičajenom radu SQLite baza nalazi se u **glavnom fajlu**, koji sadrži podatke, definicije tabela, indekse i druge objekte baze. SQLite ne zahteva poseban DB serverski proces: program koristi SQLite biblioteku za otvaranje i obradu baze.

Ipak, izjava „baza je samo jedan fajl“ je pojednostavljenje. U toku rada mogu postojati i pomoćni fajlovi kao što su `-journal`, `-wal` i `-shm`; baza može biti i u memoriji. O tome više u odeljku o bezbednom brisanju.

Razlikuj sledeće korake:

1. **Otvaranje ili kreiranje baze** — dobijaš konekciju prema datom fajlu ili memorijskoj bazi.
2. **Kreiranje tabele** — `CREATE TABLE` dodaje definiciju tabele u šemu te baze.
3. **Unos reda** — `INSERT` dodaje podatak u postojeću tabelu.
4. **Čitanje** — `SELECT` prikazuje podatke.

Nova baza može biti prazna: postojanje baze ne znači da već ima tabelu `notes`. Isto tako, kreiranje prazne tabele ne dodaje automatski redove u nju.

---

## 2. Prazna baza u memoriji — bezbedna vežba

U integrisanom terminalu VS Code-a, u **Bash** promptu:

```bash
sqlite3 :memory:
```

Ovo otvara novu praznu bazu u memoriji za tu SQLite konekciju. Ne otvara Chinook, Brightwater ni postojeću `sandbox.db`. Kada izađeš i zatvoriš konekciju, njena memorijska baza nestaje.

U otvorenom **SQLite CLI** promptu unesi:

```text
.databases
.tables
.mode table
```

`.databases` prikazuje glavnu bazu, ali za memorijsku bazu nema uobičajene putanje do fajla. `.tables` u početku ne prikazuje korisničke tabele. `.mode table` podešava prikaz rezultata u ovom klijentu.

**Važno:** dve nezavisne konekcije otvorene kao obični `:memory:` ne dele automatski istu bazu. Kada ponovo pokreneš `sqlite3 :memory:`, dobijaš novu praznu bazu.

---

## 3. Kreiraj tabelu i dodaj jedan red

U **istom SQLite CLI promptu** izvrši:

```sql
CREATE TABLE notes (
    note_id INTEGER PRIMARY KEY,
    note_text TEXT NOT NULL
);

INSERT INTO notes (note_text)
VALUES ('Moja prva baza');

SELECT note_id, note_text
FROM notes;
```

U svežoj memorijskoj bazi rezultat je:

| note_id | note_text      |
| ------: | -------------- |
|       1 | Moja prva baza |

Šta se dogodilo?

- `CREATE TABLE notes` dodaje tabelu **u već otvorenu bazu**; ne pravi novu bazu.
- `note_id INTEGER PRIMARY KEY` je u ovoj običnoj SQLite rowid tabeli poseban celobrojni ključ. Pošto ga nismo naveli u `INSERT`-u, SQLite mu dodeljuje vrednost.
- `note_text TEXT NOT NULL` zahteva vrednost koja nije `NULL`. To ne zabranjuje automatski prazan tekst `''`.
- `INSERT` dodaje jedan red; `SELECT` ga čita.

Da je baza već sadržala podatke, ne bi trebalo unapred pretpostavljati da će novi ID biti `1`. U drugoj SQLite tabeli sa drugačijom deklaracijom ključa mogu važiti druga pravila.

U CLI-ju proveri šemu:

```text
.tables
.schema notes
```

Zatim izađi komandom `.quit`. Zatvaranjem ove memorijske konekcije nestaju i tabela i red. Ne postoji fajl ove baze koji treba obrisati.

### Razlika između `DELETE` i `DROP TABLE`

Ako u **novoj** memorijskoj sesiji napraviš tabelu kao u gornjem primeru:

| Operacija                       | Šta uklanja?                                                               |
| ------------------------------- | -------------------------------------------------------------------------- |
| `DELETE FROM notes;`            | Redove iz `notes`, ali tabela ostaje. Bez `WHERE` uslova cilja sve redove. |
| `DROP TABLE notes;`             | Tabelu i njene redove iz otvorene baze.                                    |
| Zatvaranje `:memory:` konekcije | Čitavu tu memorijsku bazu, jer nema trajni fajl.                           |

`DROP TABLE` nije isto što i brisanje fajla baze: ostale tabele u istoj bazi nisu automatski uklonjene samo zato što je jedna tabela uklonjena. Ipak, ograničenja i zavisnosti mogu uticati na rezultat; detaljnije ih obrađuje [lekcija o `DROP TABLE`](../03_creating_database_tables_updating_data_deleting_records/07_sqlite_DROP_table_statement.md).

---

## 4. Šta bi bilo drugačije sa fajlom na disku?

Komanda `sqlite3 putanja/do/ime.db` bez read-only opcije uobičajeno otvara postojeći fajl ili može kreirati novu bazu ako fajl ne postoji. Ta putanja je relativna prema **trenutnom direktorijumu Bash-a**, osim ako je apsolutna. Roditeljski direktorijum mora biti dostupan i potrebne su odgovarajuće dozvole.

Primer je ovde samo objašnjenje sintakse — **nemoj ga sada pokretati nad postojećom bazom**:

```text
sqlite3 putanja/do/nove_baze.db
```

`.db` je uobičajena ekstenzija, ne obavezan SQLite format sam po sebi. Ako na toj putanji već postoji baza, običan poziv je otvara; ne pretpostavljaj da dobijaš novu praznu bazu i ne koristi takav poziv kao reset.

### Zamka: pogrešno ime

Ako omašiš naziv u uobičajenoj read-write konekciji, SQLite može otvoriti **novu praznu bazu** umesto postojeće. Tada `.tables` možda neće pokazati očekivane tabele, ali to ne dokazuje da je original izbrisan. Proveri:

1. `pwd` u Bash-u — iz kog direktorijuma radiš;
2. `.databases` u SQLite CLI-ju — koju putanju koristi konekcija;
3. `.tables` — da li se šema poklapa sa očekivanom.

Za čitanje postojeće Brightwater kopije koristi već proverenu komandu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Read-only otvaranje ne pravi novu bazu na pogrešnoj putanji, već prijavljuje grešku pri otvaranju. Ne uklanjaj `-readonly` samo da bi se greška „rešila“.

---

## 5. Da li se svaka izmena odmah čuva?

Video pojednostavljeno kaže da SQLite CLI svaku promenu odmah čuva. Preciznije:

- Bez izričito otvorene transakcije SQLite obično izvrši pojedinačnu uspešnu naredbu u implicitnoj transakciji koja se potvrdi kada se naredba dovrši.
- Ako pokreneš `BEGIN`, promene pripadaju eksplicitnoj transakciji; `COMMIT` je potvrđuje, a `ROLLBACK` vraća nepotvrđene promene. Sama upotreba CLI-ja ne zaobilazi transakcije.
- Kada konekciju sa otvorenom nepotvrđenom transakcijom zatvoriš, SQLite je poništava. Nakon uspešnog `COMMIT`-a običan `ROLLBACK` ne vraća već potvrđene izmene.
- Postupanje nakon greške može zavisiti od vrste greške i načina upravljanja transakcijom; proveri stanje i po potrebi eksplicitno uradi `ROLLBACK`. Transakcija nije rezervna kopija.

Grafički alat može odlagati potvrdu transakcije iza dugmeta kao što je _Write Changes_. To je ponašanje alata i njegove konekcije, a ne posebna SQL naredba. Iako u lekciji koristimo memorijsku bazu, pravila transakcija važe i tu.

---

## 6. Šta znači obrisati bazu sa diska?

Kod tipične SQLite baze uklanjanje glavnog fajla uklanja pristup toj bazi na toj putanji. Za razliku od serverskih DBMS-ova, ovde se za to obično radi sa fajlom kroz operativni sistem; `DROP TABLE` uklanja tabelu, a ne fajl cele baze.

**Ne brišemo nijednu postojeću bazu u ovom zadatku.** Ako kasnije odlučimo da obrišemo namensku probnu bazu:

1. Utvrdi **tačnu apsolutnu putanju i identitet** fajla. Proveri da nije original, druga radna baza ili baza aplikacije.
2. Ako podaci mogu biti potrebni, najpre napravi i proveri odgovarajuću rezervnu kopiju. Koristi SQLite postupak za konzistentnu kopiju aktivne baze, ne pretpostavljaj da je kopiranje samo glavnog fajla dovoljno.
3. Završi transakcije i zatvori **sve** programe i konekcije koji koriste tu bazu. Ako ne znaš da li je baza u upotrebi, nemoj je brisati.
4. Tek nakon izričitog dogovora ukloni **samo potvrđeni probni fajl** odgovarajućim postupkom za taj sistem, pa proveri rezultat. Ne koristi džoker znakove ni brisanje celog foldera.

Brisanje iz grafičkog upravljača fajlovima može koristiti korpu za otpatke, ali to zavisi od sistema i načina brisanja; terminalske komande često je zaobilaze. Nemoj računati da se obrisani fajl uvek može vratiti.

### Journal i WAL: važna ispravka video-uputstva

Video savetuje da se prateći `-journal` ili `-wal` fajl obriše zajedno sa bazom. **Nemoj ih ručno brisati kao opšte pravilo.** Oni mogu biti potrebni za oporavak ili sadržati potvrđene promene koje još nisu prenete u glavni fajl. SQLite-u treba dopustiti da njima upravlja; ako posle zatvaranja postoje neočekivani prateći fajlovi, najpre proveri stanje i postupak oporavka.

Na Unix/Linux sistemima brisanje otvorenog fajla ne mora biti sprečeno: neki proces može i dalje držati otvorenu staru datoteku, što dovodi do zbunjujućih i opasnih stanja. Zatvaranje svih konekcija i provera tačne putanje zato nisu samo formalnost.

---

## 7. Poređenje sa DB Browser-om

U videu se bira _New Database_, zatim se pravi tabela i klikće _Write Changes_. Mi u ovom trenutku umesto grafičkog postupka koristimo `sqlite3 :memory:` i SQL.

| Korak u videu                         | Naš način u ovoj lekciji               |
| ------------------------------------- | -------------------------------------- |
| Nova baza u grafičkom alatu           | Nova memorijska SQLite konekcija.      |
| Grafički editor tabele ili SQL editor | `CREATE TABLE` u CLI-ju.               |
| Dodavanje reda                        | `INSERT` u memorijsku bazu.            |
| Zatvaranje i brisanje novog fajla     | `.quit`; memorijska baza sama nestaje. |

Ovo pokazuje iste osnovne koncepte, ali ne proverava praktično brisanje stvarnog fajla. Ako poželiš vežbu sa bazom na disku, prvo ćemo se dogovoriti o **novoj namenskoj putanji** i postupku; nećemo koristiti ili prepisivati postojeće radne baze.

---

## 8. Provera razumevanja

1. **Da li `CREATE TABLE` kreira celu bazu?** Ne. Kreira tabelu u već otvorenoj bazi.
2. **Šta radi `sqlite3 :memory:`?** Otvara novu memorijsku bazu za tu konekciju; ona nestaje kada se konekcija zatvori.
3. **Da li je `DELETE FROM notes` isto što i `DROP TABLE notes`?** Ne. Prvo uklanja redove; drugo uklanja tabelu.
4. **Zašto se pogrešna putanja može učiniti kao prazna baza?** U uobičajenom read-write režimu SQLite može napraviti novu bazu na nepostojećoj putanji.
5. **Da li `sqlite3` svaku promenu bezuslovno potvrđuje?** Ne. U eksplicitnoj transakciji izmene čekaju odgovarajući završetak; ponašanje kod greške takođe treba proveriti.
6. **Da li je bezbedno automatski obrisati `-wal` fajl?** Ne. Može sadržati važne potvrđene promene; SQLite treba da upravlja tim fajlovima.
7. **Da li read-only u jednoj konekciji štiti fajl od svih drugih programa?** Ne. Odnosi se na pristup kroz tu konekciju, ne na sve procese i zasebno priključene baze.

---

## 9. Vežbe

Sve vežbe rade u **novoj `sqlite3 :memory:` sesiji**, ne nad postojećim fajlovima:

1. Proveri `.tables`, napravi `notes`, ponovo pokreni `.tables` i pregledaj `.schema notes`.
2. Unesi jedan red i prikaži ga. Šta se dešava ako ne navedeš `note_id`?
3. Obriši red sa `DELETE FROM notes;`, pa proveri da tabela još postoji i da je prazna.
4. Ukloni tabelu sa `DROP TABLE notes;` i proveri `.tables`. Zatim izađi sa `.quit`.
5. Ponovo pokreni `sqlite3 :memory:`. Zašto prethodne tabele više nema?
6. Bez izvršavanja nad fajlovima, objasni razliku između `DROP TABLE`, brisanja glavnog fajla i zatvaranja memorijske baze.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [06_create_and_delete_database.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/06_create_and_delete_database.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** U izolovanom memorijskom primeru dodaj još jednu belešku i prikaži obe po ID-ju. Nemoj koristiti `create_all()` nad postojećom bazom.

Kod SQLAlchemy-ja važno je razlikovati:

| Pojam                              | Uloga                                                                                      |
| ---------------------------------- | ------------------------------------------------------------------------------------------ |
| `create_engine(...)`               | Priprema `Engine` i parametre povezivanja; sama konekcija se uspostavlja kada je zatražiš. |
| `DeclarativeBase` i model          | Opisuju mapiranje i metapodatke tabele u Python-u.                                         |
| `Base.metadata.create_all(engine)` | Kreira tabele koje nedostaju u ciljnoj bazi; ne usklađuje postojeće tabele kao migracija.  |
| `Session` i `commit()`             | Omogućavaju rad sa ORM objektima i potvrđivanje transakcije.                               |
| `engine.dispose()`                 | Oslobađa konekcije koje su trenutno vraćene u pool; ne briše SQLite fajl sa diska.         |

### Izolovan ORM primer u memoriji

Iz korena repozitorijuma, u Bash-u, pokreni projektni Python:

```bash
.venv/bin/python
```

U Python promptu:

```python
from sqlalchemy import Integer, Text, create_engine, select
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column


class Base(DeclarativeBase):
    pass


class Note(Base):
    __tablename__ = "notes"

    note_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    note_text: Mapped[str] = mapped_column(Text, nullable=False)


engine = create_engine("sqlite+pysqlite:///:memory:")
Base.metadata.create_all(engine)

with Session(engine) as session:
    session.add(Note(note_text="Moja prva baza"))
    session.commit()
    note = session.scalars(select(Note)).one()
    print(note.note_id, note.note_text)

engine.dispose()
```

Očekivani ispis je `1 Moja prva baza`. `Base` u ovom primeru je **poseban, lokalni** skup metapodataka; nije `Base` iz Chinook ili Brightwater paketa. `create_all()` pravi `notes` u novoj memorijskoj bazi, `session.add()` dodaje objekat u sesiju, a `commit()` potvrđuje njegov upis. `select(Note)` vraća ORM objekat.

Kada se sesija zatvori i pozove `engine.dispose()`, korišćene konekcije iz pool-a se zatvaraju i ova memorijska baza nestaje. Ako bi neka druga konekcija i dalje bila otvorena, `dispose()` je ne bi nužno zatvorio. Ponašanje deljenja memorijske baze zavisi i od pool-a i načina otvaranja: obična memorijska baza vezana je za stvarnu SQLite konekciju, ne za sam tekst URL-a.

Za izlazak iz Pythona unesi `exit()`.

### Postojeće kursne baze

[Brightwater paket](../sqlalchemy_brightwater/README.md) i [Chinook paket](../sqlalchemy_chinook/README.md) podrazumevano otvaraju svoje radne kopije **read-only**. Njihovi modeli opisuju postojeće tabele; import modela ne kreira bazu. `create_all()` nije migracija i ne treba ga pokretati nad referentnim ili postojećim radnim bazama da bi se one „uskladile“.

Običan SQLAlchemy SQLite URL koji pokazuje na nepostojeći fajl može ga kreirati pri povezivanju; naš kursni read-only URL koristi `mode=ro` i ne pravi novu bazu zbog pogrešne putanje. `drop_all()` je destruktivna operacija koja uklanja tabele iz ciljane baze, a ne bezbedna zamena za brisanje fajla ili rezervnu kopiju.
