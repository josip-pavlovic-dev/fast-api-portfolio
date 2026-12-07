# Dan 12 — SQLAlchemy Chinook playground

> Danas počinjem da vežbam u SQLAlchemy Chinook playground-u. Pitanja obuhvataju Python skripte, modele i sesije, pokretanje preko `.venv` i `PYTHONPATH`, kao i razliku između read-only Chinook baze i zasebnih memorijskih primera za kreiranje i izmenu podataka.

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

## Pitanje: Kako da vežbam u svojoj Python skripti umesto u Python promptu?

Možeš da napraviš svoju `.py` datoteku pored rešenog primera i da je pokrećeš iz Bash terminala. Deo [README-a](../sqlalchemy_chinook/README.md#pokretanje-prve-vežbe) prvo pokazuje interaktivni Python prompt; niže, u odeljku za oblast 02, nalazi se i komanda za pokretanje cele skripte. Oba načina koriste iste modele i read-only sesiju; razlikuje se način unosa koda.

---

### 1. Napravi svoj fajl

U VS Code Explorer-u otvori [folder SQLAlchemy vežbi oblasti 02](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/), klikni desnim tasterom na folder, izaberi **New File** i upiši `01_select1.py`. Ovo je tvoja zasebna vežba; [01_select.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py) ostaje sačuvano rešenje.

Fajl možeš napraviti potpuno prazan i postepeno ga popunjavati. Prazan Python fajl se uspešno pokreće, ali ne ispisuje ništa. Na primer, u njega možeš uneti i sačuvati:

```python
from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album

with SessionLocal() as session:
    statement = select(Album.album_id, Album.title).order_by(Album.album_id).limit(5)
    for album_id, title in session.execute(statement):
        print(album_id, title)
```

`select()` gradi upit, `session.execute()` ga izvršava, a `for` i `print()` ispisuju redove. `with` zatvara sesiju na kraju bloka. Ovo je pojednostavljena vežba izbora kolona, ne kopija svih primera iz rešenog `01_select.py`.

---

### 2. Pokreni fajl iz korena repozitorijuma

Otvori VS Code terminal i proveri trenutni direktorijum komandom `pwd`. Ako nisi u korenu, pređi u njega:

```bash
cd /home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio
```

Zatim, u **Bash** promptu, ne u Python promptu `>>>`, pokreni:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py
```

Ovo očekuje da si prethodno napravio i sačuvao `01_select1.py`. Za rešeni primer u poslednjoj putanji zameni ime sa `01_select.py`. Program ispiše rezultat i vrati te u Bash; ne treba unositi `exit()` kao pri izlasku iz Python prompta.

`.venv/bin/python` bira projektni interpreter. `PYTHONPATH` dodaje kursni folder u putanju za **tu komandu**, tako da Python može da pronađe paket `sqlalchemy_chinook`; ne menja fajl ni trajno podešavanje terminala. Putanje u komandi su relativne prema korenu repozitorijuma, zato je važno gde se nalazi terminal. Moguće je pokrenuti skriptu i iz drugog direktorijuma, ali tada treba prilagoditi putanje.

VS Code `python.analysis.extraPaths` pomaže Pylance-u da razreši importe, ali sam po sebi ne podešava `PYTHONPATH` za pokrenuti program. Zato zeleno dugme za pokretanje može imati drugačije okruženje; navedena Bash komanda je pouzdan postupak za ovaj projekat.

`SessionLocal` iz Chinook paketa otvara postojeću `chinook_practice.db` sa `mode=ro`; ovaj primer samo čita podatke i ne traži `Base.metadata.create_all()`. Read-only režim važi za tu konekciju, ne za druge programe ili konekcije.

---

### Da li prethodno treba aktivirati `.venv`?

Ne moraš. Komanda iz korena repozitorijuma:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners .venv/bin/python
```

direktno pokreće interpreter iz `.venv`; `source` nije potreban. Pošto nije navedena skripta, komanda otvara interaktivni Python prompt `>>>`; izađi sa `exit()`.

Ako želiš, u Bash-u možeš prvo aktivirati okruženje i zatim pozvati `python` bez pune putanje:

```bash
source .venv/bin/activate
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners python
```

Aktivacija podešava trenutnu terminalsku sesiju, prvenstveno njen `PATH`, tako da `python` pronalazi interpreter iz `.venv`. I dalje navodiš `PYTHONPATH` radi pronalaženja kursnog paketa. Posle izlaska iz Python prompta aktivaciju možeš završiti komandom `deactivate` u Bash-u. Ako navodiš `.venv/bin/python`, ta putanja se koristi i bez aktivacije; `source` pre nje je dozvoljen, ali suvišan.

Za vežbanje u `.py` fajlu umesto interaktivnog prompta, iza `.venv/bin/python` ili aktiviranog `python` dodaj putanju do skripte kao u prethodnom primeru.

---

### Šta je `PYTHONPATH` i kako nastaje komanda?

`PYTHONPATH` je promenljiva okruženja koju Python, pri pokretanju, koristi da doda direktorijume u svoju listu putanja za traženje modula, `sys.path`. Kada skripta sadrži:

```python
from sqlalchemy_chinook.models import Album
```

Python traži paket `sqlalchemy_chinook` u direktorijumima dostupnim za import. U ovom projektu struktura je:

```text
fast-api-portfolio/                         # koren repozitorijuma
├── .venv/bin/python                        # projektni interpreter
└── fast-api-course-my-work/
    └── sqlite_for_beginners/               # direktorijum za PYTHONPATH
        └── sqlalchemy_chinook/             # paket koji želimo da uvezemo
            ├── models.py
            └── playground/
                └── 02_retriving_data_and_manipulating_data/
                    ├── 01_select.py
                    └── 01_select1.py       # kada napraviš svoju skriptu
```

U `PYTHONPATH` stavljamo **roditeljski direktorijum paketa**, `fast-api-course-my-work/sqlite_for_beginners`, a ne putanju do `models.py`, skripte ili same baze. Python zatim unutar njega pronalazi `sqlalchemy_chinook`. `.venv` daje interpreter i instalirane biblioteke, kao SQLAlchemy; aktivacija sama ne dodaje ovaj kursni direktorijum u putanju za import.

Komanda iz **korena repozitorijuma**:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py
```

Čita se sleva nadesno:

1. `PYTHONPATH=...` postavlja vrednost u okruženju samo za ovaj pokrenuti program i njegove potomke. U Bash-u ovo ne menja trajno vrednost u tekućem terminalu. Ako je ranije postojala, za ovu komandu je zamenjena, a posle ostaje kakva je bila.

2. `.venv/bin/python` je program koji se pokreće, konkretno projektni Python interpreter.

3. Poslednja putanja je argument interpreteru: to je **fajl koji treba izvršiti**. `01_select1.py` moraš prethodno napraviti i sačuvati; za postojeći rešeni primer koristi `01_select.py`.

4. Obrnuta kosa crta `\` na kraju reda u Bash-u spaja naredni red sa tekućim. Nije deo Python putanje. Iza nje ne sme biti razmaka; cela komanda može se napisati i u jednom redu.

Sve tri putanje su ovde relativne prema trenutnom direktorijumu Bash-a. Pre pokretanja proveri `pwd` i po potrebi pređi u koren repozitorijuma. `PYTHONPATH` ne određuje radni direktorijum i ne otvara bazu: Chinook `SessionLocal` otvara svoju radnu kopiju preko read-only `engine`-a definisanog u paketu.

**Sa aktivnim `.venv` u istom terminalu**, možeš da izostaviš `.venv/bin/` i pozoveš `python`:

```bash
source .venv/bin/activate
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py
```

`source` menja `PATH` te Bash sesije; `command -v python` proverava koji će se `python` pokrenuti. `deactivate` vraća izmene aktivacije. Aktiviranje u jednom terminalu ne aktivira drugi.

Za proveru Python putanja iz korena:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -c "import sys; print('\n'.join(sys.path))"
```

---

#### Šta znači opcija `-c`?

`-c` je **opcija Python interpretera**: govori Python-u da izvrši Python kod koji je naveden odmah posle nje, umesto da pročita kod iz `.py` fajla. U Bash terminalu, iz korena repozitorijuma:

```bash
.venv/bin/python -c "print(2 + 3)"
```

Ispis je `5`, a program se završava i vraća te u Bash. Ne otvara se Python prompt `>>>` i ne kreira se Python fajl. Nasuprot tome, `.venv/bin/python` bez `-c` i bez fajla u interaktivnom terminalu otvara Python prompt.

Uporedi tri načina pokretanja:

| Komanda                                  | Odakle Python dobija kod?   | Šta se dešava?                      |
| ---------------------------------------- | --------------------------- | ----------------------------------- |
| `.venv/bin/python`                       | Unosiš ga u Python prompt   | Interaktivni rad; izlaz sa `exit()` |
| `.venv/bin/python -c "print(2 + 3)"`     | Iz teksta iza `-c`          | Izvrši kod i vrati se u Bash        |
| `.venv/bin/python putanja/do/skripte.py` | Iz postojeće `.py` datoteke | Izvrši skriptu i vrati se u Bash    |

`-c` je korisno za **kratke provere**; za duže vežbe, kao što je `01_select1.py`, lakše je pisati, sačuvati i pokretati `.py` fajl. Ove komande unosiš u **Bash**, ne u Python prompt.

---

#### Raščlanjivanje odabrane komande

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -c "import sys; print('\n'.join(sys.path))"
```

1. `PYTHONPATH=...` dodaje kursni direktorijum za traženje modula tokom ovog pokretanja; ne kreira fajl i ne aktivira `.venv`.
2. `\` nastavlja Bash komandu u sledećem redu.
3. `.venv/bin/python` pokreće interpreter iz projektnog virtualnog okruženja.
4. `-c` kaže interpreteru da je naredni argument Python kod.
5. `"import sys; print('\n'.join(sys.path))"` je **jedan argument** koji Bash prosleđuje Python-u; spoljašnji dvostruki navodnici omogućavaju da razmaci i znakovi unutar koda ne postanu odvojeni Bash argumenti.

Unutar tog argumenta nalaze se **dve Python naredbe**:

```python
import sys
print('\n'.join(sys.path))
```

U jednolinijskom primeru tačka-zarez `;` razdvaja Python naredbe. Ovde je unutar Bash navodnika, zato ga Bash ne tumači kao razdvajanje svojih komandi. U normalnoj `.py` datoteci jednostavnije je svaku naredbu napisati u posebnom redu.

- `import sys` uvozi standardni Python modul `sys`, koji pruža pristup delovima okruženja interpretera.
- `sys.path` je lista direktorijuma koje Python koristi pri traženju modula; ne predstavlja SQL upit niti listu baza.
- `'\n'` u Python zapisu predstavlja znak novog reda. Poziv `'\n'.join(sys.path)` spaja elemente liste tako da se svaki prikazuje u zasebnom redu.

- `print(...)` ispisuje taj spojeni tekst u terminal.

**Navodnici su važni:** spoljašnji dvostruki navodnici pripadaju Bash sintaksi i ne postaju deo Python koda. Unutrašnji jednostruki navodnici ostaju deo Python izraza `'\n'`. Za kod koji sadrži druge navodnike ili posebne Bash znakove potrebno je pažljivo citiranje; složenije primere radije sačuvaj u `.py` fajl. Ne ubacuj neproveren korisnički unos direktno u Python kod prosleđen opciji `-c`.

Opcija `-c` sama po sebi **ne znači read-only**: kod koji joj proslediš može menjati ili brisati fajlove i podatke u bazi. Pokreći samo kod koji razumeš i kome veruješ.

---

#### Kako razumeti ispis i prazan prvi red?

Provera u ovom projektu pokazala je da su početne stavke sledeće:

```text
                                               ← prazan prvi red (sys.path[0] je '')
/home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio/fast-api-course-my-work/sqlite_for_beginners
...
```

`sys.path` je lista putanja koje Python koristi pri traženju modula koje koristi u import izrazima.

Prvi element (red, indeks 0, `sys.path[0]`) je prazan string `''` kada se koristi `-c`, što označava **trenutni radni direktorijum za traženje modula**.

Naredni element (red, indeks 1, `sys.path[1]`) je kursni direktorijum dodat kroz `PYTHONPATH` u kome Python traži module pre nego što pređe na standardnu biblioteku (`stdlib`) i `site-packages`.

Ostale stavke (red, indeksi 2 i dalje, `sys.path[2:]`) obuhvataju Python standardnu biblioteku i `site-packages` iz `.venv`. Njihove konkretne putanje i redosled mogu zavisiti od okruženja.

Prazan string možeš jasnije prikazati pomoću `repr()`:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -c "import sys; print(repr(sys.path[0]))"
```

U ovoj proveri ispis je `''`, a ne poruka da je stavka nestala ili da nemaš pravo pristupa.

---

#### `-c` i putanja skripte nisu isto

Kod `-c` prva stavka `sys.path` u uobičajenom režimu predstavlja trenutni direktorijum. Pri **direktnom izvršavanju `.py` fajla**, Python polazno koristi direktorijum u kojem se nalazi ta skripta. To nisu nužno isti direktorijumi: `pwd` može pokazivati koren repozitorijuma, a skripta može biti duboko u `playground/` folderu. Zato ulazak u koren ne dodaje automatski `sqlite_for_beginners/` u import putanje.

```mermaid
flowchart TD
    A[Pokretanje sa -c] --> B[sys.path[0] = '' (trenutni direktorijum)]
    B --> C[sys.path[1] = PYTHONPATH]
    C --> D[sys.path[2:] = stdlib i site-packages iz .venv]
```

Ovo opisuje uobičajeno pokretanje; posebne opcije poput `-P` ili `-I` menjaju bezbednosno ponašanje početne putanje, a `-I` ignoriše i promenljive `PYTHON*` okruženja. Ne treba pretpostaviti da je svaka Python konfiguracija identična.

---

#### Može li kod posle `-c` dobiti argumente?

Da. Argumenti **posle Python koda** dostupni su kroz `sys.argv`:

```bash
.venv/bin/python -c "import sys; print(sys.argv)" primer
```

Provereni ispis:

```text
['-c', 'primer']
```

Ovde je `sys.argv[0]` oznaka `-c`, a `sys.argv[1]` je argument `primer`. Ne mešaj `sys.argv`, koji sadrži argumente pokrenutog programa, sa `sys.path`, koji sadrži mesta za traženje modula.

Ako je `.venv` već aktiviran u istom Bash terminalu, možeš umesto `.venv/bin/python` koristiti `python`; `-c`, Python kod i eventualni `PYTHONPATH` ostaju isti.

**NAPOMENA** Provera postojećeg `01_select.py` bez `PYTHONPATH` u ovoj okolini prijavila je `ModuleNotFoundError: No module named 'sqlalchemy_chinook'`; sa aktiviranim `.venv` i `PYTHONPATH` skripta je uspešno izvršena.

---

#### Šta je `PATH` i kako ga Bash koristi?

`PATH` je promenljiva okruženja kojom Bash i drugi programi dobavljaju lista direktorijuma u kojima traže izvršivi fajl. Na Linuxu/WSL-u direktorijumi su razdvojeni dvotačkom `:`.

Na primer, pojednostavljen prikaz može biti:

```text
/home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio/.venv/bin
/home/jole-pavlovic-dev/.local/bin
/usr/local/bin
/usr/bin
```

Kada u Bash-u napišeš:

```bash
python skripta.py
```

Bash ne zna unapred gde se nalazi `python`. Redom proverava direktorijume iz `PATH`, počevši od prvog. Prvi pronađeni izvršivi fajl naziva `python` postaje pokrenuti program.

Na primer, ako je projektni `.venv/bin` na početku `PATH`-a, potražiće:

```text
.venv/bin/python  -> pronađeno
~/.local/bin/python
/usr/local/bin/python
/usr/bin/python
```

U ovoj proveri pre aktivacije:

```text
python -> /usr/bin/python
```

Posle:

```bash
source .venv/bin/activate
```

`python` je pokazivao na:

```text
python -> /home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio/.venv/bin/python
```

Aktivacija je promenila `PATH` tekućeg Bash terminala tako da je apsolutna putanja do `.venv/bin` došla na prvo mesto. Aktivacija ne kopira program u sistemski direktorijum; samo menja redosled u kojem Bash traži naredbe.

Za proveru koristi:

```bash
command -v python
type -a python
python -c "import sys; print(sys.executable)"
```

- `command -v python` ispisuje lokaciju ili način na koji će Bash razrešiti `python`.
- `type -a python` može da prikaže više pronađenih mesta i razlikuje Bash funkciju, alias, ugrađenu komandu i fajl na disku.
- `python -c "import sys; print(sys.executable)"` potvrđuje koji Python interpreter fajl zapravo pokreće.
- `command -v` je user-friendly i pouzdaniji od isključivog oslanjanja na `which`.

**Važno:** `PATH` ne proverava datoteku u trenutnom direktorijumu samo zato što se nalazi tu. Za bezbednost se obično ne dodaje prazan stavak ili obična tačka (`.`) na početak `PATH`-a. Umesto toga, koristiš eksplicitnu putanju kao `./skripta.py` ili pokrećeš Python sa punom relativnom putanjom.

`PATH` traži direktorijume bez rekurzije: `.venv` može sadržati `python`, ali Bash ne traži rekurzivno u svim podfolderima. Mora da zna tačno mesto ili da `.venv/bin` bude jedna od stavki u `PATH`-u.

Na Linuxu, `PATH` obično koristi pun naziv fajla i ne dodaje `.exe` kao Windows. Ulaz u `PATH` može biti relativan ili apsolutan. Aktivacija u ovom projektu postavlja `.venv/bin` kao deo apsolutnog projekta:

```bash
source .venv/bin/activate
```

Ako aktivaciju ne želiš, putanja do projekta u Bash-u možeš navesti eksplicitno:

```bash
.venv/bin/python skripta.py
```

I ovde je prva reč tačna putanja do izvršnog programa, pa se `PATH` ne koristi da se pronađe `python`.

---

#### Kako izgleda promena `PATH`-a?

Primer samo za jednu naredbu:

```bash
PATH="$PWD/.venv/bin:$PATH" python -c "import sys; print(sys.executable)"
```

Pri čitanju ove komande:

1. Bash započinje dodelu `PATH="$PWD/.venv/bin:$PATH"` samo za naredbu `python`.
2. `$PWD` predstavlja apsolutnu putanju trenutnog direktorijuma; iz korena repozitorijuma to je putanja do `fast-api-portfolio`.
3. `:` razdvaja direktorijume u novom `PATH`-u.
4. `$PATH` na desnoj strani znači stari `PATH`, pa se nove vrednosti dodaju ispred postojećih.
5. Bash traži `python` i nalazi ga u `.venv/bin`.
6. Posle završetka naredbe stari `PATH` ostaje neizmenjen u tekućoj Bash sesiji.

Ako zamenimo `$PWD/.venv/bin` relativnim `.venv/bin`, važiće samo dok terminal ostaje u istom direktorijumu:

```bash
PATH=".venv/bin:$PATH" python -c "import sys; print(sys.executable)"
```

Prelazak u drugi direktorijum može učiniti relativnu putanju pogrešnom. Zato je aktivacija ili apsolutna putanja pouzdanija za duži rad.

Za trajnu promenu u trenutnoj Bash sesiji koristi `export`:

```bash
export PATH="$PWD/.venv/bin:$PATH"
python -c "import sys; print(sys.executable)"
```

`source .venv/bin/activate` praktično radi vršenje komande sa ovakvim trajnim podešavanjem, ali podešava i promenljive poput `VIRTUAL_ENV` i pamti staru vrednost za `deactivate`.

Bez aktivacije dodela postaje karakteristika tekuće sesije samo ako koristiš `export`:

```bash
export VIRTUAL_ENV="$PWD/.venv"
export PATH="$VIRTUAL_ENV/bin:$PATH"
```

Za vežbu u projektu ne treba ručno da uveš ta podešavanja kada možeš da koristiš `source` ili eksplicitnu putanju.

---

#### Razlika između `source`, dodele i `export`

| Način                  | Obim                               | Primer                                   |
| ---------------------- | ---------------------------------- | ---------------------------------------- |
| Eksplicitna putanja    | Samo taj poziv programa            | `.venv/bin/python skripta.py`            |
| Dodela ispred komande  | Samo taj proces i njegovi potomci  | `PATH="$PWD/.venv/bin:$PATH" python ...` |
| `export` u Bash sesiji | Svi kasniji procesi u istoj sesiji | `export PATH="$PWD/.venv/bin:$PATH"`     |
| `source` .venv skripte | Aktivna Bash sesija                | `source .venv/bin/activate`              |

Dodela u obliku:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python skripta.py
```

postavlja **okruženje samo za pokrenuti Python proces**. `PYTHONPATH` nije deo `PATH` niti se `PATH` postaje trajno promenjen tom dodelom.

Ako želiš da `PYTHONPATH` ostane u svim kasnijim Python komandama te sesije, koristi:

```bash
export PYTHONPATH="$PWD/fast-api-course-my-work/sqlite_for_beginners"
python -c "import sqlalchemy_chinook; print(sqlalchemy_chinook.__file__)"
```

Izlazak iz aktiviranog okruženja ne uklanja ručno definisan `PYTHONPATH`. On ostaje u Bash sesiji sve dok ga ne isprazniš, ne zatvoriš terminal ili ne postaviš drugu vrednost:

```bash
unset PYTHONPATH
```

Za ovu vežbu čitljivije je ponavljati kratku inline dodelu `PYTHONPATH=...` pre svake komande, jer se ne zaboravlja da je to specifično za taj poziv.

---

#### Kako `PATH` i `PYTHONPATH` zajedno rade?

Zamislimo komandu:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py
```

U njoj su dve odvojene funkcije:

1. `.venv/bin/python` ili aktivirani `python` pronalazi **Python program** preko eksplicitne putanje ili `PATH`-a.
2. `PYTHONPATH` kaže Python program u kojoj roditeljskoj folder treba da traži paket `sqlalchemy_chinook`.

`PATH` nema veze sa načinom na koji Python pronalazi `sqlalchemy_chinook` kada je program već pokrenut. `PYTHONPATH` nema kontrolu nad Bash-om i ne može da pronađe izvršni program. To su dva odvojena pronalaska:

```text
Bash:    gde je python?            -> PATH
Python:  gde je sqlalchemy_chinook? -> PYTHONPATH i sys.path
```

Ako su u `.venv` instalirani i Python i SQLAlchemy, a paket kursa nije pronađen, najčešći problem nije `.venv` nego nedostatak tačnog `PYTHONPATH`-a. U ovom projektu roditeljski folder kursnog paketa je:

```text
fast-api-course-my-work/sqlite_for_beginners
```

Zato komanda radi:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py
```

Provera u projektu potvrdila je da se posle aktivacije `.venv` pokreće putanja:

```text
/home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio/.venv/bin/python
```

Ista komanda sa `PYTHONPATH` uspešno je uvezla:

```text
/home/jole-pavlovic-dev/code/python-automation-lab/fast-api-portfolio/fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/__init__.py
```

Za razliku od toga, prekidanje `PYTHONPATH` nije problem za Bash koji pokreće `.venv/bin/python`, ali jeste problem za Python import paketa. Vrednost direktorijuma se vidi u:

```bash
PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners \
  .venv/bin/python -c "import sys, sqlalchemy_chinook; print(sys.path); print(sqlalchemy_chinook.__file__)"
```

---

#### Zašto ne menja Pylance postavka `extraPaths`

Pylance postavka `python.analysis.extraPaths` samo dodatno pomaže VS Code analizi importova i može prikazati resolver i dijagnostike bez prijavljenog greškog importa.

To podešavanje nije promena `PATH`-a i nije isto što i `PYTHONPATH` tekućeg terminala. Zato zeleno dugme za pokretanje ili drugačiji terminal može da koristi drugi interpreter ili ne proveri isti paket.

Pouzdana procedura za ovaj projekat je:

1. Otvoriti terminal u korenu repozitorijuma i proveriti `pwd`.
2. Proveriti interpreter komandom `command -v python` ako je `.venv` aktiviran.
3. Ili otvoriti projektni interpreter eksplicitno putem `.venv/bin/python`.
4. Navesti `PYTHONPATH=fast-api-course-my-work/sqlite_for_beginners` za import `sqlalchemy_chinook`.
5. Pokrenuti skriptu preko pune relativne putanje iz korena.

Ovaj redosled je način da se izdvoje dve vrste grešaka:

- `python: command not found` ili pogrešan interpreter → problem `PATH`-a.
- `ModuleNotFoundError: No module named 'sqlalchemy_chinook'` → problem `sys.path` i `PYTHONPATH`-a.
- Greška u importu koju Pylance prikazuje u editoru, a skripta se pokreće → moguće je pokretanje sa drugačijim okruženjem ili nepotpunom `extraPaths` postavkom.

Razlikovanje `PATH`-a i `PYTHONPATH`-a ne menja način na koji se otvara baza: [database.py](../sqlalchemy_chinook/db/database.py) računa putanju radne kopije preko `Path(__file__).resolve()` i poziva je u read-only režimu, a ne preko trenutnog direktorijuma. Zato pokretanje iz korena i read-only DB veza ostaju odvojene odluke.

---

## Pitanje: Šta znače `literal_column`, `Row`, `one()`, `first()` i `scalars()`?

Razmotri [01_select.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select.py). Skripta ima **dva odvojena upita**:

1. Prvi bira tri SQL izraza bez tabele i vraća **jedan red sa tri vrednosti**.
2. Drugi čita prvih pet albuma i vraća **više redova**, iz kojih dobijamo ORM objekte.

Upiti se izvršavaju nad Chinook radnom kopijom kroz read-only sesiju; nisu potrebni `CREATE TABLE` ni `create_all()`.

---

### 1. `literal_column()` — doslovni tekst SQL izraza

`literal_column()` pravi SQLAlchemy **tekstualni SQL izraz**, odnosno fragment SQL-a koji SQLAlchemy umeće u generisani upit. Naziv govori na `literal`, ali `literal_column("7 + 7")` ne predstavlja tekstualnu vrednost `"7 + 7"`; predstavlja doslovni fragment SQL-a `7 + 7`.

Razlika u odnosu na obično `literal()` je u tome da se tekst ne pretvara u vezani (`bind`) parametar:

| SQLAlchemy izraz          | Obični SQL kompajl za SQLite       | Šta vraća SQLite |
| ------------------------- | ---------------------------------- | ---------------- |
| `literal_column("7 + 7")` | `SELECT 7 + 7`                     | broj `14`        |
| `literal("7 + 7")`        | `SELECT ?`, uz parametar `"7 + 7"` | tekst `"7 + 7"`  |

Provera nad read-only Chinook sesijom potvrdila je `14` kao Python `int` za prvi izraz i `"7 + 7"` kao Python `str` za drugi izraz. Ako se za `literal()` koristi debug režim sa `literal_binds=True`, isti upit može biti prikazan kao `SELECT '7 + 7' AS value`; to je način prikaza ili kompajliranja literalne vrednosti, ne isto što i `literal_column()`.

U primerima:

```sql
SELECT 7 + 7 AS sum
```

`7 + 7` nije veličina koju je SQLAlchemy citirao kao string. Umesto toga, ceo tekst postaje SQL izraz koji **SQLite prepoznaje i izračunava**. SQLite mora da parsira ceo upit i da izračuna izraz; SQLAlchemy ovde ne dodaje bind parametar i ne proverava sintaksu fragmenta.

`.label("sum")` dodaje alias u SQL-u i čini stabilnije pristupanje koloni u Python redu, npr. `expressions["sum"]` ili u ovom primeru `expressions.sum`. Alias ne menja vrednost rezultata, a `.label()` nije isto što i SQL `CAST`.

Takav tekstualni fragment može biti opasan ako je sastavljen od korisničkog unosa. `literal_column("7 + 7")` ne bezbedno citira niti parametriše delove izraza. Za korisničke vrednosti koristi vezane parametre i SQLAlchemy kolone, npr. `where(Album.title == trazeni_naziv)`, a za dinamičke SQL konstrukcije koristi eksplicitne SQLAlchemy funkcije i validiraj dozvoljene nazive. `literal_column()` je namenjen pouzdanim, unapred poznatim SQL fragmentima.

U skripti:

```python
literal_column("7 + 7", type_=Integer).label("sum")
```

Komponente znače:

- `"7 + 7"`: SQL izraz; SQLite ga računa kada izvrši upit.
- `type_=Integer`: SQLAlchemy tip izraza; pomaže tipizaciji, operacijama nad izrazom i po potrebi obradi rezultata. To **nije SQL `CAST`**, ne menja šemu i ne garantuje da SQLite mora proizvesti celobrojnu vrednost.

- `.label("sum")`: daje rezultatskoj koloni alias, kao SQL `AS sum`.

Ceo prvi upit iz skripte na SQLite-u daje:

```sql
SELECT 7 + 7 AS sum,
       5 / 2 AS integer_division,
       5.0 / 2 AS real_division;
```

Proveren rezultat je jedan red `(14, 2, 2.5)`:

| SQL izraz | Rezultat | Objašnjenje                         |
| --------- | -------: | ----------------------------------- |
| `7 + 7`   |     `14` | sabiranje dva broja                 |
| `5 / 2`   |      `2` | SQLite deli dva celobrojna operanda |
| `5.0 / 2` |    `2.5` | jedan operand je realan broj        |

SQLAlchemy ovde prenosi doslovni SQL, pa za ovaj primer ne treba pretpostaviti da je svaka Python operacija `/` prevedena identično.

**Važna razlika:** `literal_column("7 + 7")` predstavlja SQL izraz koji baza izračunava. `literal("7 + 7")` predstavlja Python tekstualnu vrednost koja se uobičajeno šalje kao vezani parametar; ta vrednost je string `7 + 7`, a ne zahtev bazi da sabere dva broja.

`literal_column()` ne proverava niti bezbedno parametrizuje proizvoljan SQL tekst. Nemoj u njega spajati korisnički unos: vrednosti prosleđuj kroz SQLAlchemy izraze i vezane parametre, npr. `.where(Album.title == trazeni_naziv)`. Takvi parametri služe za **vrednosti**, ne za proizvoljne nazive tabela, kolona ili SQL sintaksu.

---

### 2. `Row[tuple[int, int, float]]` — anotacija jednog rezultatskog reda

```python
from sqlalchemy.engine import Row

expressions: Row[tuple[int, int, float]] = session.execute(...).one()
```

`session.execute(...)` daje objekat rezultata, a `.one()` iz njega vraća **jedan SQLAlchemy `Row`**. `Row` predstavlja jedan red sa izabranim vrednostima i ponaša se slično imenovanom tuple-u, ali je posebna SQLAlchemy klasa, nije običan `tuple`.

Anotacija `Row[tuple[int, int, float]]` opisuje red čije su tri vrednosti redom `int`, `int` i `float`. To je informacija za čitaoca i statički proveravač, ne SQL naredba.

Sama anotacija ne proverava sadržaj u izvršavanju niti pretvara vrednosti; red u anotaciji mora odgovarati stvarnom upitu. `type_=Integer` u SQL izrazu i Python anotacija `int` imaju različite uloge, iako sarađuju pri tipizaciji.

| Položaj u redu | Vrednost | Očekivani Python tip |
| -------------- | -------: | -------------------- |
| prvi           |     `14` | `int`                |
| drugi          |      `2` | `int`                |
| treći          |    `2.5` | `float`              |

Kod trenutne skripte provereno je:

```text
(14, 2, 2.5)
```

Pristup je moguć po indeksu ili kroz mapiranje imena:

```python
print(expressions[0])                 # 14
print(expressions[1])                 # 2
print(expressions[2])                 # 2.5
print(expressions._mapping["sum"])     # 14
zbir, celobrojno, realno = expressions
```

Alias `sum` pripada rezultatu upita; ne dodaje kolonu u šemu. `Row` sa jednom vrednošću i dalje je red: npr. `(14,)` nije isto što i broj `14`.

---

### 3. Zašto `.one()`, a ne `.first()`?

`one()` proverava očekivanje: **u rezultatu mora biti tačno jedan red**.

| Broj redova | `result.one()`                | `result.first()`                 |
| ----------- | ----------------------------- | -------------------------------- |
| 0           | podiže `NoResultFound`        | vraća `None`                     |
| 1           | vraća taj `Row`               | vraća taj `Row`                  |
| više        | podiže `MultipleResultsFound` | vraća prvi red i odbacuje ostale |

Prvi upit u skripti je `SELECT` tri izraza bez `FROM` i bez filtriranja. U ovom SQLite primeru rezultat ima tačno jedan red, pa `.one()` izražava to očekivanje i prijavljuje odstupanje umesto da ga prikrije. Broj izabranih kolona je tri, ali je **broj redova jedan**.

`first()` je smislen kada je dovoljan prvi red i prihvatljivo je da ga nema ili da postoje drugi. U SQLAlchemy 2.0 `Result.first()` **ne dodaje SQL `LIMIT 1`**: poziva se nakon što je upit izvršen, zatvara rezultat i odbacuje ostale redove. Ako želiš da sama baza vrati najviše jedan red, dodaj `.limit(1)` u `select()`. Bez odgovarajućeg `ORDER BY` „prvi“ nije pouzdano određen.

Na primer, unutar otvorene sesije:

```python
statement = select(Album).order_by(Album.album_id).limit(1)
album_row = session.execute(statement).first()
```

Ovde `.limit(1)` ograničava SQL upit, dok `.first()` uzima prvi rezultat ili vraća `None` ako ga nema. Kada se uslovom traži jedinstveni ID i očekuje se da album mora postojati, `one()` bolje iskazuje to očekivanje.

Slično, `.one()` ne menja upit automatskim `LIMIT`-om; proverava kardinalnost rezultata. `.one_or_none()` vraća `None` ako nema reda, jedan `Row` ako postoji tačno jedan i grešku ako ih je više. `result.scalar_one()` zahteva tačno jedan **red** i iz njega vraća vrednost prve kolone, ne proverava da je izabrana samo jedna kolona.

---

### 4. `scalars()` — prva izabrana vrednost iz svakog reda

```python
statement = select(Album).order_by(Album.album_id).limit(5)
for album in session.scalars(statement):
    print(album.album_id, album.title, album.artist_id)
```

`select(Album)` bira ORM entitet. SQLAlchemy generiše izbor mapiranih kolona, npr.:

```sql
SELECT albums."AlbumId", albums."Title", albums."ArtistId"
FROM albums
ORDER BY albums."AlbumId"
LIMIT ? OFFSET ?;
```

`?` su mesta za parametre, uključujući limit 5; konkretan SQL prikaz može zavisiti od dijalekta. SQL vraća kolone, a ORM od njih pravi `Album` objekat za svaki rezultat.

`session.execute(statement)` vraća `Result` čiji redovi imaju oblik `(Album objekat,)`. `session.scalars(statement)` izvršava upit i vraća `ScalarResult` koji podrazumevano iz svakog reda izdvaja njegov **prvi element**. Za ovaj upit to je `Album` objekat, pa u petlji direktno koristiš `album.title`. To je praktično isto što i `session.execute(statement).scalars()`.

Prikaz razlike u obliku rezultata:

```text
session.execute(select(Album))       session.scalars(select(Album))

(Album objekat,)                    Album objekat
(Album objekat,)                    Album objekat
...                                ...
```

Imaj na umu da je ovo šematski prikaz. `execute()` ne vraća listu automatski: daje rezultat čije redove možeš iterirati ili preuzeti, na primer sa `.all()`. Isto važi za rezultat koji vraća `scalars()`.

**Scalar ne znači nužno broj:** to je jedna vrednost iz reda; ona može biti broj, tekst, `None` ili ORM objekat. `scalars()` ne znači „vrati samo jedan red“ niti „pretvori više kolona u više vrednosti“. Broj redova ostaje određen upitom.

Na primer:

```python
stmt = select(Album.album_id, Album.title).order_by(Album.album_id).limit(2)
print(session.execute(stmt).all())  # [(1, '...'), (2, '...')]
print(session.scalars(stmt).all())  # [1, 2] — samo prvi element svakog reda
```

U početnoj Chinook kopiji prva dva reda sadrže naslove `For Those About To Rock We Salute You` i `Balls to the Wall`. Svaki poziv `session.execute(stmt)` odnosno `session.scalars(stmt)` u primeru zasebno izvršava upit; ne pokušavamo dva puta da potrošimo isti rezultat.

Ako želiš i ID i naziv, koristi `execute()` i redove. Za `select(Album.title)` poziv `scalars()` vraća naslove. `Result.scalars(index=...)` može odabrati i drugu poziciju ili ključ, ali podrazumevana vrednost je prva.

`session.scalars(stmt)` vraća rezultat za iteraciju, ne odmah listu; `.all()` ga preuzima kao listu. `session.scalars(stmt).one()` očekuje jedan red i vraća njegov prvi element; `.first()` vraća prvi element ili `None`. Ako prvi element sam po sebi može biti SQL `NULL`, `None` iz `scalars().first()` može značiti i prvi red sa `NULL` i da nema reda. Kada je razlika važna, koristi `execute(...).first()` ili `.one_or_none()`: red `(None,)` razlikuje se od odsustva reda `None`.

---

### Pitanje: Šta tačno `session.scalars(stmt)` vraća i kako `for` prolazi kroz njega?

U tvojoj skripti [01_select1.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py):

```python
stmt = select(Album).order_by(Album.album_id).limit(5)

for album in session.scalars(stmt):
    print(album.album_id, album.title, album.artist_id)
```

Važno je razlikovati **rezultat** od pojedinačnih **elemenata rezultata**:

1. `stmt` je SQLAlchemy objekat koji opisuje upit. Samo njegovo kreiranje ne izvršava upit.
2. `session.scalars(stmt)` izvršava upit i vraća **`ScalarResult`** — objekat rezultata kroz koji može da se iterira. Nije lista niti jedan `Album`.

3. Pri iteraciji `ScalarResult` iz svakog rezultatskog reda podrazumevano izdvaja prvi element. Kod `select(Album)` taj element je ORM objekat `Album`.

4. Svakim prolazom petlje promenljiva `album` dobija sledeći objekat `Album`. Petlja se završava kada nema više elemenata.

Koristan mentalni model je:

```text
stmt                         → opis upita
session.scalars(stmt)        → ScalarResult[Album]
prvi prolaz for petlje       → prvi Album objekat
drugi prolaz for petlje      → drugi Album objekat
...
```

`ScalarResult[Album]` ovde objašnjava **tip rezultata i njegovih elemenata**. U kodu ne treba ručno da praviš `ScalarResult`; vraća ga `session.scalars()`. Oblik elementa zavisi od upita: kod `select(Album.title)` elementi su naslovi, a ne `Album` objekti.

---

#### Kako `for` dobija sledeći element?

Python nad objektom posle `in` poziva `iter(...)`, a zatim iz dobijenog iteratora uzima elemente dok se ne potroši. To je mehanizam iteracije; `ScalarResult` ga podržava, pa se može direktno koristiti u `for` petlji. Ne mora unapred da se pretvori u listu.

Možeš da ga izdvojiš u promenljivu, što je istovetno tvojoj petlji:

```python
result = session.scalars(stmt)

print(type(result).__name__)  # ScalarResult

for album in result:
    print(album.album_id, album.title)
```

Promenljiva `result` je objekat rezultata; **nije isto što i** promenljiva `album`, koja tokom petlje predstavlja jedan njegov element. Ako `SELECT` ne pronađe nijedan red, rezultat je i dalje `ScalarResult`, ali se telo petlje neće izvršiti nijednom.

---

#### Rezultat se troši

Iteracija prolazi kroz preostale elemente rezultata. U proveri nad read-only Chinook kopijom:

```python
result = session.scalars(stmt)
iterator = iter(result)

prvi_album = next(iterator)  # prvi Album
print(prvi_album.album_id)   # 1

print([album.album_id for album in result])  # [2, 3, 4, 5]
print(list(result))                          # []

# Nakon što su svi elementi potrošeni, rezultat je prazan. Ponovna iteracija nad istim rezultatom neće vratiti elemente.
```

Prvi album je već preuzet pomoću `next()`, pa sledeća iteracija nastavlja od drugog. Kada su svi elementi potrošeni, ponovna iteracija nad **istim rezultatom** ne počinje ispočetka. `next(iterator)` bez podrazumevane vrednosti podiže `StopIteration` ako elemenata više nema; `for` sam obrađuje taj završetak.

Ako želiš rezultat ponovo, možeš ponovo izvršiti upit:

```python
ponovo = session.scalars(stmt)
```

Ili unapred preuzmi elemente u listu kada želiš više prolazaka:

```python
albumi = session.scalars(stmt).all()

for album in albumi:
    print(album.title)

for album in albumi:
    print(album.artist_id)
```

`.all()` preuzima preostale elemente u listu, što je praktično za ponovnu upotrebu, ali kod velikih rezultata može potrošiti više memorije.

Pokretanje upita ponovo može vratiti i drugačije podatke ako se baza u međuvremenu promenila. Upite i obradu rezultata obavljaj unutar `with SessionLocal() as session:` bloka; naročito pristup ORM relacijama može zahtevati otvorenu sesiju.

---

### Pitanje: Kada `session.execute(stmt)`, a kada `session.scalars(stmt)`?

Oba poziva **izvršavaju upit**. Razlikuju se po tome **kakav oblik rezultata želiš u Python-u**:

| Poziv                   | Objekat rezultata | Svaki element                          |
| ----------------------- | ----------------- | -------------------------------------- |
| `session.execute(stmt)` | `Result`          | `Row` sa izabranim vrednostima         |
| `session.scalars(stmt)` | `ScalarResult`    | podrazumevano prvi element svakog reda |

Ovo nije pravilo da se `execute()` koristi isključivo za kolone, a `scalars()` isključivo za ORM modele: **oba mogu izvršiti iste SELECT upite**. Izaberi ih prema tome da li želiš ceo red ili jednu izdvojenu vrednost iz svakog reda.

---

#### Tvoj primer 1: tri SQL izraza

U [01_select1.py](../sqlalchemy_chinook/playground/02_retriving_data_and_manipulating_data/01_select1.py) prvi upit bira tri izraza:

```python
expressions = session.execute(
    select(
        literal_column("7 + 7", type_=Integer).label("zbir"),
        literal_column("5/2", type_=Integer).label("celobrojno_deljenje"),
        literal_column("5.0/2", type_=Float).label("decimalno_deljenje"),
    )
).one()
```

`execute()` je prirodan izbor jer želiš sve tri vrednosti u jednom redu: `(14, 2, 2.5)`. Zatim `one()` zahteva da postoji tačno jedan red. Kada bi isti upit izvršio preko `session.scalars(...).one()`, dobio bi samo prvu vrednost `14`, ne i oba rezultata deljenja.

---

#### Tvoj primer 2: ORM objekti albuma

```python
stmt = select(Album).order_by(Album.album_id).limit(5)

for album in session.scalars(stmt):
    print(album.album_id, album.title, album.artist_id)
```

Ovde biraš jedan ORM entitet `Album` i želiš da u svakoj iteraciji direktno dobiješ **objekat `Album`**. `scalars()` to radi izvlačenjem prvog elementa svakog rezultatskog reda.

Mogao bi upotrebiti i `execute()`, ali tada dobijaš red koji sadrži objekat:

```python
for row in session.execute(stmt):
    album = row[0]
    print(album.album_id, album.title, album.artist_id)
```

Dakle, `execute()` nije pogrešan: `scalars()` je ovde praktičniji zato što ne moraš ručno izdvajati objekat iz svakog reda.

---

#### Tvoj primer 3: naziv i kompozitor

```python
statement = select(Track.name, Track.composer).order_by(Track.track_id).limit(5)

for name, composer in session.execute(statement):
    print(name, composer)
```

Ovde ti trebaju **obe izabrane vrednosti**, pa je `execute()` dobar izbor. Svaki `Row` sadrži `(name, composer)` i Python ih raspakuje u dve promenljive. Ako kompozitor u bazi ima SQL `NULL`, Python vrednost je `None`; red se ne izostavlja samo zbog `NULL` vrednosti.

Ako bi umesto toga napisao:

```python
for name in session.scalars(statement):
    print(name)
```

Dobio bi samo `Track.name`, prvu izabranu vrednost iz svakog reda. Kompozitor se ne vraća kroz taj `ScalarResult`. Korišćenje `for name, composer in session.scalars(statement)` ovde je pogrešno: element je string naziva, a ne red sa dve kolone; pokušaj njegovog raspakivanja može podići grešku ili nenamerno raspakovati znakove.

---

#### Kada je `scalars()` koristan za običnu kolonu?

Kada ti je potreban samo naziv:

```python
names = select(Track.name).order_by(Track.track_id).limit(5)

for name in session.scalars(names):
    print(name)
```

Rezultat je niz pojedinačnih string vrednosti, ne `Row` objekata. Ako ti treba lista, možeš pozvati `session.scalars(names).all()`; bez `.all()` rezultat je pogodan za iteraciju i troši se kako ga obrađuješ.

---

#### Kratko pravilo za odluku

- **Sve izabrane vrednosti u redu?** `execute()`.
- **Samo prva izabrana vrednost u svakom redu?** `scalars()`.
- **Jedan ORM entitet kao `Album`?** Često `scalars()`, jer želiš direktno objekat.
- **Jedna ili više vrednosti u istom redu?** Za sve koristi `execute()`; `scalars()` podrazumevano izdvoji samo prvu.

`session.scalars(stmt)` praktično odgovara `session.execute(stmt).scalars()`: to su dva načina da dobiješ isti oblik rezultata, ne dva nezavisna upita ako se koristi samo jedan od njih.

`Result.scalars(index=...)` omogućava i izbor druge pozicije; `Session.scalars(stmt)` podrazumevano koristi prvu.

Izvršio sam tvoje oblike upita nad `chinook_practice.db` u read-only režimu: `execute()` za albume daje `Row` koji sadrži `Album`, a `scalars()` direktno `Album`. Za `Track.name, Track.composer` prvi daje oba polja, dok drugi daje samo nazive.

---

### Kratak pregled

| Pojam                         | Suština                                                            |
| ----------------------------- | ------------------------------------------------------------------ |
| `literal_column("7 + 7")`     | SQL izraz zapisan kao doslovni tekst                               |
| `Row[tuple[int, int, float]]` | anotacija jednog rezultatskog reda sa tri vrednosti                |
| `.first()`                    | vraća prvi red ili `None`; ne dodaje `LIMIT`                       |
| `.one()`                      | zahteva tačno jedan red i baca grešku ako nema ili ima više redova |
| `.all()`                      | vraća sve preostale redove kao listu                               |
| `.scalars()`                  | iz svakog reda podrazumevano izdvaja prvi element                  |
| `.scalars(index=...)`         | iz svakog reda izdvaja element sa specificiranim indeksom          |

---

### Za samostalnu proveru

**1. U prvom upitu promeni SQL izraz na `7 + 8`. Ko izračunava rezultat i gde se vidi alias?**

- Rezultat se izračunava u SQL-u, a alias se vidi u ispisu rezultata u Python-u.

- U Python-u se rezultat prikazuje kao red ili lista redova, a alias se koristi kao ključ za pristup vrednosti u svakom redu. Na primer, ako je alias `rezultat`, vrednost se dobija kao `red["rezultat"]` gde se pod red podrazumeva instanca `Row` objekta. U slučaju kada se koristi `scalars()`, rezultat je pojedinačna vrednost iz svakog reda, a ne kompletan `Row` objekat.

- Takođe, moguće je koristiti atributni pristup, npr. `red.rezultat`, što je često zgodnije kada se radi sa ORM objektima ili kada su kolone jasno definisane.

**2. Uporedi `execute(select(Album)).first()` i `scalars(select(Album)).first()` uz isti `ORDER BY`. Koji je tip rezultata i kako dolaziš do naslova?**

- `execute(select(Album)).first()` vraća prvi red kao `Row` objekat, dok `scalars(select(Album)).first()` vraća prvi element iz svakog reda, što je u ovom slučaju `Album` objekat.

- Da bi se došlo do naslova albuma, u prvom slučaju koristi se `red[Album.title]` ili `red.title`, dok u drugom slučaju direktno pristupamo atributu `title` na `Album` objektu, npr. `album.title`.

- U prvom slučaju rezultat je `Row` objekat i potrebno je koristiti ključ ili atribut da bi se došlo do vrednosti, dok u drugom slučaju rezultat je direktno `Album` objekat i pristup atributu je jednostavan.

- **ZAKLJUČAK:** Kada se koristi `scalars()`, SQLAlchemy automatski izvlači prvi element iz svakog reda, što je korisno kada je upit fokusiran na jednu kolonu ili ORM objekat, dok `execute()` vraća kompletan red i omogućava pristup svim kolonama.

**3. Pokreni `select(Album.album_id, Album.title)` jednom sa `execute()`, a jednom sa `scalars()`. Koja se vrednost ne pojavljuje u drugom ispisu?**

- Kada se koristi `scalars()` sa više kolona, SQLAlchemy automatski uzima samo prvu kolonu iz svakog reda. U ovom slučaju, `Album.album_id` će se pojaviti u drugom ispisu, dok `Album.title` neće.

- **Napomena:** Ako je potrebno dobiti više kolona, treba koristiti `execute()` umesto `scalars()`.

**4. Uporedi `one()` i `first()` na upitu za nepostojeći ID; zatim na upitu koji vraća više albuma. Pre poziva upoznaj se sa izuzecima iz tabele.**

- `one()` baca `NoResultFound` ako nema rezultata, dok `first()` vraća `None`. Ako upit vraća više redova, `one()` baca `MultipleResultsFound`, dok `first()` vraća prvi red. Dakle, `one()` je strožiji i zahteva tačno jedan rezultat, dok `first()` omogućava fleksibilnije rukovanje rezultatima.

- **Napomena:** `one()` je koristan kada očekujemo tačno jedan rezultat i želimo da greška bude jasno signalizirana, dok je `first()` pogodniji kada želimo da dobijemo prvi rezultat ili `None` bez podizanja izuzetka. Uvek je dobro rukovati izuzecima `NoResultFound` i `MultipleResultsFound` kada koristimo `one()`, kako bi aplikacija mogla pravilno reagovati na različite scenarije.

Primeri su provereni sa **SQLAlchemy 2.0.38**: Chinook upiti su izvršavani u read-only režimu, dok su slučajevi sa nulom, jednim i više redova testirani u zasebnoj memorijskoj bazi.

---

## Provera Python vežbi 01–04 i priprema oblasti 03

U prve četiri `SQLAlchemy` skripte za oblast `02_retriving_data_and_manipulating_data` izmene **Quick Fix-a** zadržavaju nameru primera: U **lekciji 01** dodati su tipovi izrazima i rezultatu, a u **lekcijama 03 i 04** različita imena promenljivih za rezultate različitog oblika. **Lekcija 02** poredi ORM `Album` objekat sa redom izabranih kolona.

**Za vežbu sortiranja u lekciji 04 proširen je prikaz kompanija na 15 redova**: U trenutnoj kopiji to pokazuje svih 10 redova sa poznatom kompanijom, pa pet `NULL` vrednosti na kraju. Ako se sadržaj kopije promeni, broj poznatih vrednosti može biti drugačiji, pa prilagodi `LIMIT`.

Svih sedam **SQL skripti oblasti 03 izvršava se samostalno, svaka u novoj `:memory:` bazi**.

U [Danu 07](./dan_07_creating_database_tables_updating_data_deleting_records.md) dopunjen je izvršiv primer za zadatak 7 lekcije o ograničenjima: SQLAlchemy `default` naspram baznog `server_default`.

---

## Plan za preostale oblasti starog i ažuriranog kursa

**Oblasti 04, 05 i 06** pripadaju starom delu kursa i pripremamo ih za vežbanje na **Chinook** kopiji.

**Oblast 07 i naredne oblasti** korisnik radi tek po završetku starog dela. U ažuriranom kursu od oblasti 07 pa nadalje, **Brightwater** je primarna baza za vežbanje, a **Chinook** sekundarna, za dodatne primere ili poređenja. Upiti se prilagođavaju šemi konkretne baze, jer tabele i kolone nisu nužno identične.

---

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

## Pitanje: Zašto **ArtistId** u izlazu **PRAGMA table_info(artists)** ima za kolonu **dflt_value** vrednost **NULL**?

Kratak odgovor: **`dflt_value` prikazuje eksplicitnu `DEFAULT` klauzulu iz definicije kolone. U prikazanoj šemi takva klauzula ne postoji.** Automatsko dodeljivanje ID-ja u `artists.ArtistId` dolazi od posebnog SQLite ponašanja za `INTEGER PRIMARY KEY`, a ne od `DEFAULT` vrednosti. `AUTOINCREMENT` je dodatno pravilo za izbor automatskog ID-ja; ni ono nije `DEFAULT`.

---

## Primer: Pregled šeme tabela u Chinook bazi

```sql
SQLite-3.54 chinook_practice.db-> .tables
albums      customers     genres            invoices        playlist_track     tracks
artists     employees     invoice_items     media_types     playlists
SQLite-3.54 chinook_practice.db-> PRAGMA table_info(albums);
╭─────┬──────────┬───────────────┬─────────┬────────────┬────╮
│ cid │   name   │     type      │ notnull │ dflt_value │ pk │
╞═════╪══════════╪═══════════════╪═════════╪════════════╪════╡
│   0 │ AlbumId  │ INTEGER       │       1 │ NULL       │  1 │
│   1 │ Title    │ NVARCHAR(160) │       1 │ NULL       │  0 │
│   2 │ ArtistId │ INTEGER       │       1 │ NULL       │  0 │
╰─────┴──────────┴───────────────┴─────────┴────────────┴────╯
SQLite-3.54 chinook_practice.db-> PRAGMA table_info(artists);
╭─────┬──────────┬───────────────┬─────────┬────────────┬────╮
│ cid │   name   │     type      │ notnull │ dflt_value │ pk │
╞═════╪══════════╪═══════════════╪═════════╪════════════╪════╡
│   0 │ ArtistId │ INTEGER       │       1 │ NULL       │  1 │
│   1 │ Name     │ NVARCHAR(120) │       0 │ NULL       │  0 │
╰─────┴──────────┴───────────────┴─────────┴────────────┴────╯
SQLite-3.54 chinook_practice.db-> .schema albums;
CREATE TABLE "albums"
(
    [AlbumId] INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    [Title] NVARCHAR(160)  NOT NULL,
    [ArtistId] INTEGER  NOT NULL,
    FOREIGN KEY ([ArtistId]) REFERENCES "artists" ([ArtistId])
                ON DELETE NO ACTION ON UPDATE NO ACTION
);
CREATE INDEX [IFK_AlbumArtistId] ON "albums" ([ArtistId]);
SQLite-3.54 chinook_practice.db-> .schema artists;
CREATE TABLE "artists"
(
    [ArtistId] INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    [Name] NVARCHAR(120)
);
SQLite-3.54 chinook_practice.db-> PRAGMA foreign_keys = ON;
```

---

### Prvo razdvojimo dve kolone `ArtistId`

U izlazu za `albums` vidimo sledeće informacije o kolonama:

```sql
╭─────┬──────────┬───────────────┬─────────┬────────────┬────╮
│ cid │   name   │     type      │ notnull │ dflt_value │ pk │
╞═════╪══════════╪═══════════════╪═════════╪════════════╪════╡
│   0 │ AlbumId  │ INTEGER       │       1 │ NULL       │  1 │
│   1 │ Title    │ NVARCHAR(160) │       1 │ NULL       │  0 │
│   2 │ ArtistId │ INTEGER       │       1 │ NULL       │  0 │
╰─────┴──────────┴───────────────┴─────────┴────────────┴────╯

CREATE TABLE "albums"
(
    [AlbumId] INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    [Title] NVARCHAR(160)  NOT NULL,
    [ArtistId] INTEGER  NOT NULL,
    FOREIGN KEY ([ArtistId]) REFERENCES "artists" ([ArtistId])
                ON DELETE NO ACTION ON UPDATE NO ACTION
);
CREATE INDEX [IFK_AlbumArtistId] ON "albums" ([ArtistId]);
```

`cid` je redni broj kolone u tabeli, počinje od 0. U izlazu za tabelu `albums`, kolona u tabeli `albums` sa nazivom `AlbumId` ima `cid = 0`, kolona `Title` ima `cid = 1`, a kolona `ArtistId` ima `cid = 2`. Ove informacije su korisne kada **želiš da identifikuješ kolone po njihovom redosledu u tabeli**, što može biti važno pri radu sa SQLite internim strukturama ili prilikom generisanja dinamičkih upita. Koristi se pri pisanju skripti ili alata koji automatski obrađuju kolone na osnovu njihovog rednog broja. Na primer u Python skripti možeš koristiti `PRAGMA table_info(albums)` i zatim iterirati kroz rezultat da bi dobio `cid` za svaku kolonu.

`name` predstavlja ime kolone u tabeli. U izlazu za tabelu `albums`, kolona sa imenom `AlbumId` (`name = AlbumId`) je primarni ključ, kolona sa `name = Title` sadrži naziv albuma, a kolona sa `name = ArtistId` predstavlja spoljni ključ koji povezuje album sa umetnikom. Ove informacije su korisne kada želiš da identifikuješ kolone po njihovom imenu, što je često slučaj pri generisanju SQL upita ili pri radu sa ORM-ovima kao što je SQLAlchemy, gde se kolone referenciraju po njihovim imenima.

`type` označava deklarisani tip podataka kolone u SQL tabeli. **Napomena:** Ove vrednosti se u `SQLite`-u mogu razlikovati od **striktnih SQL tipova i ne garantuje striktno poštovanje tipa prilikom unosa podataka u bazu**, što znači da SQLite može prihvatiti vrednosti koje ne odgovaraju striktno deklarisanom tipu. U izlazu za tabelu `albums`, kolona `AlbumId` je tipa `INTEGER`, kolona `Title` je tipa `NVARCHAR(160)` a u SQLite-u se tretira kao tip `TEXT`. Takođe, kolona `ArtistId` je tipa `INTEGER` a ovaj tip se u SQLite-u tretira kao tip `INTEGER` isto. U praksi, to znači da SQLite koristi fleksibilan tip sistema, pa je važno biti svestan kako se deklarisani tipovi mapiraju na stvarne tipove u SQLite-u.

Ove informacije su korisne kada želiš da znaš koji tip podataka se očekuje u svakoj koloni, što je važno pri definisanju modela u ORM-ovima ili pri validaciji podataka pre unosa u bazu.

`notnull` označava da li je kolona deklarisana sa `NOT NULL` ograničenjem. Vrednost `1` znači da kolona ne može imati `NULL` vrednost, dok `0` znači da kolona može imati `NULL` vrednost. U izlazu za tabelu `albums`, sve kolone imaju `notnull = 1`, što znači da nijedna kolona ne može biti `NULL`. Ove informacije su korisne kada želiš da znaš koja polja su obavezna prilikom unosa podataka u bazu. U kontekstu ORM-ova kao što je SQLAlchemy, ovo ti pomaže da pravilno definišeš kolone sa `nullable=False` za obavezna polja i `nullable=True` za opcionalna polja, čime se osigurava konzistentnost između baze i aplikacije.

`pk` označava da li je kolona deo primarnog ključa. Vrednost `1` znači da je kolona deo primarnog ključa, dok `0` znači da nije. U izlazu za tabelu `albums`, kolona `AlbumId` ima `pk = 1`, što znači da je primarni ključ, dok kolone `Title` i `ArtistId` imaju `pk = 0`, što znači da nisu deo primarnog ključa. Ove informacije su korisne kada želiš da identifikuješ primarni ključ tabele, što je važno pri definisanju relacija između tabela i pri radu sa ORM-ovima kao što je SQLAlchemy, gde se primarni ključevi koriste za mapiranje objekata na redove u bazi.

Za kraj, `dflt_value` označava SQL izraz koji je definisan u `DEFAULT` klauzuli za kolonu u tabeli, ako takva klauzula postoji. Na primer, ako imamo kolonu definisanu kao `Price INTEGER DEFAULT 0`, tada će `dflt_value` za tu kolonu biti `0`. Ovo važi i za druge tipove podataka, na primer `CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP` će imati `dflt_value` kao `CURRENT_TIMESTAMP`.

Ne znači da će svaki postojeći red imati vrednost `NULL`, niti da je dozvoljeno izostaviti tu kolonu prilikom unosa.

Kada `INSERT` izostavi kolonu, SQLite koristi njen eksplicitni `DEFAULT`, ako postoji; u suprotnom je početna vrednost `NULL`. Zatim ograničenja određuju da li red može biti upisan:

- ako je kolona nullable, taj `NULL` može biti sačuvan;
- ako kolona ima `NOT NULL`, unos se odbija;
- `INTEGER PRIMARY KEY` je poseban slučaj: izostavljanje ID-ja (ili prosleđivanje `NULL`) traži od SQLite-a da dodeli `rowid`.

Zato `dflt_value` sam ne govori da li izostavljanje kolone uspeva. Za to zajedno proveri `dflt_value`, `notnull`, `pk` i definiciju u `.schema`.

---

### Zašto `albums.Title` ima `notnull = 1`, `dflt_value = NULL` i `pk = 0`?

Ove tri vrednosti nisu u sukobu; opisuju tri različite osobine kolone:

| Kolona            | `notnull` | `dflt_value`   | `pk` | Šta se dešava ako se izostavi iz `INSERT`-a                      |
| ----------------- | --------: | -------------- | ---: | ---------------------------------------------------------------- |
| `albums.AlbumId`  |         1 | nema `DEFAULT` |    1 | SQLite automatski dodeljuje ID zbog `INTEGER PRIMARY KEY`        |
| `albums.Title`    |         1 | nema `DEFAULT` |    0 | podrazumevana vrednost bi bila `NULL`, pa `NOT NULL` odbija unos |
| `albums.ArtistId` |         1 | nema `DEFAULT` |    0 | unos se odbija; moraš navesti ID umetnika                        |

Za `Title` konkretno:

1. `dflt_value = NULL`: u `.schema albums` nema `DEFAULT ...` za `Title`.
2. `pk = 0`: `Title` nije primarni ključ i nema posebno automatsko dodeljivanje vrednosti.
3. `notnull = 1`: red ne sme na kraju sadržati SQL `NULL` u `Title`.

Prema tome, ako bi izostavio `Title`, SQLite bi prvo imao podrazumevanu vrednost `NULL`, a zatim bi `NOT NULL` ograničenje odbilo ceo red. To **ne** znači da će se `NULL` upisati u tabelu. Ako izričito pošalješ `Title = NULL`, `DEFAULT` se takođe ne koristi i unos se opet odbija.

Nasuprot tome, kada izostaviš `AlbumId`, SQLite može generisati njegovu vrednost jer je `INTEGER PRIMARY KEY`. `AUTOINCREMENT` menja pravilo ponovnog korišćenja automatski dodeljenih ID-jeva, ali nije razlog zbog kog je `Title` obavezan.

### Bezbedan primer u `:memory:` bazi

Nemoj isprobavati `INSERT` naredbe nad Chinook bazom. U Bash terminalu otvori izolovanu SQLite bazu:

```bash
sqlite3 :memory:
```

U SQLite CLI promptu napravi probne tabele i umetnika:

```sql
PRAGMA foreign_keys = ON;

CREATE TABLE artists_demo (
    ArtistId INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    Name TEXT
);

CREATE TABLE albums_demo (
    AlbumId INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    Title NVARCHAR(160) NOT NULL,
    ArtistId INTEGER NOT NULL,
    FOREIGN KEY (ArtistId) REFERENCES artists_demo (ArtistId)
);

INSERT INTO artists_demo (Name)
VALUES ('Demo artist');
```

Sada probaj izostaviti `Title`:

```sql
INSERT INTO albums_demo (ArtistId)
VALUES (1);
```

Očekivana je greška nalik:

```text
NOT NULL constraint failed: albums_demo.Title
```

Red nije upisan. Zatim navedi `Title`, a `AlbumId` izostavi:

```sql
INSERT INTO albums_demo (Title, ArtistId)
VALUES ('Demo album', 1);

SELECT AlbumId, Title, ArtistId
FROM albums_demo;
```

Ovaj unos uspeva: `AlbumId` SQLite generiše, dok su `Title` i `ArtistId` eksplicitno navedeni. `PRAGMA foreign_keys = ON` omogućava da probni strani ključ proveri i postojanje umetnika. Zatvaranjem konekcije sa `.quit` briše se ova memorijska baza.

U izlazu za `artists`, `ArtistId` je prAko kolona nema definisan `DEFAULT`, `dflt_value` je SQL `NULL` u izlazu `PRAGMA table_info(...)`. To opisuje samo šemu: **ne postoji izraz koji bi baza koristila kao eksplicitnu podrazumevanu vrednost**.imarni ključ:

```sql
[ArtistId] INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL
```

`INTEGER PRIMARY KEY` u običnoj SQLite tabeli je poseban slučaj: kolona je alias za interni `rowid`. Kada se pri unosu ID izostavi, SQLite automatski dodeljuje celobrojni ID. Isti automatski izbor se dešava ako se eksplicitno prosledi `NULL` za ovu kolonu. Zato SQLite može da proizvede ID **iako `dflt_value` nema vrednost**.

---

### Šta tačno govori `dflt_value`?

`PRAGMA table_info(...)` prikazuje, između ostalog:

- `notnull` — da li je kolona deklarisana kao `NOT NULL`;
- `pk` — da li je kolona deo primarnog ključa; `1` ovde znači da je `ArtistId` primarni ključ;
- `dflt_value` — SQL izraz iz `DEFAULT` klauzule, ako je takva klauzula definisana.

U izlazu za `artists.ArtistId`, `notnull = 1` i `pk = 1`, ali `dflt_value` je SQL `NULL`, jer `.schema artists` **ne** prikazuje `DEFAULT ...`. Te kolone opisuju odvojene stvari: `NOT NULL` ne zadaje vrednost, a primarni ključ ne mora imati eksplicitni `DEFAULT` da bi SQLite generisao svoj `rowid`.

Oblik rezultata koji tvoj CLI prikazuje kao `NULL` ne znači da SQLite pri izostavljanju ID-ja upisuje NULL. To je vrednost metapodatka koja označava da nema navedene podrazumevane SQL klauzule. U `.mode list` prazno polje za kolonu bez `DEFAULT` može izgledati drugačije nego u tabelarnom prikazu.

Provera DDL-a potvrđuje tumačenje:

```text
CREATE TABLE "artists"
(
    [ArtistId] INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    [Name] NVARCHAR(120)
);
```

Ovde nema `DEFAULT <izraz>`. `AUTOINCREMENT` nije alias za `DEFAULT`, niti se njegova svrha prikazuje u koloni `dflt_value`.

---

### Bezbedna provera u memorijskoj bazi

Nemoj zbog ove provere menjati Chinook bazu. U Bash terminalu otvori novu memorijsku bazu:

```bash
sqlite3 :memory:
```

Zatim, u SQLite CLI promptu, pokreni:

```sql
CREATE TABLE artists_demo (
    ArtistId INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    Name TEXT
);

INSERT INTO artists_demo (Name)
VALUES ('ID izostavljen');

INSERT INTO artists_demo (ArtistId, Name)
VALUES (NULL, 'Prosleđen NULL');

SELECT ArtistId, Name
FROM artists_demo
ORDER BY ArtistId;

PRAGMA table_info(artists_demo);
```

Rezultat upita sadrži ID-jeve `1` i `2`, iako `INSERT` nije zadao ID u prvom redu, a u drugom je zadao `NULL`. U `PRAGMA table_info` za `ArtistId` i dalje nema izraza `DEFAULT`. Pošto je baza `:memory:`, tabela nestaje kada zatvoriš tu konekciju.

Ako želiš da razlikuješ kolonu bez `DEFAULT` od kolone sa izričitim `DEFAULT NULL`, možeš pregledati tip metapodatka. Ovo je dodatni test u memoriji:

```sql
CREATE TABLE defaults_demo (
    without_default TEXT,
    explicit_null TEXT DEFAULT NULL,
    named_default TEXT DEFAULT 'unknown'
);

SELECT name, quote(dflt_value), typeof(dflt_value)
FROM pragma_table_info('defaults_demo')
ORDER BY cid;
```

U SQLite-u, `dflt_value` za `without_default` je stvarna SQL `NULL` metapodatka (`typeof(...)` daje `null`); `DEFAULT NULL` se čuva kao tekstualni SQL izraz `NULL` (`typeof(...)` daje `text`). Zato u slučaju nejasnog prikaza koristi `.schema` ili `typeof(dflt_value)`, umesto da zaključuješ samo po tome kako CLI formatira ćeliju. U tvom konkretnom primeru `.schema artists` potvrđuje da `DEFAULT` nije naveden.

---

### Zašto postoji `AUTOINCREMENT`?

Kod `INTEGER PRIMARY KEY` SQLite automatski dodeljuje ID i bez reči `AUTOINCREMENT`. Reč `AUTOINCREMENT` menja pravilo izbora narednih automatski generisanih ID-jeva tako da se, u uobičajenom trajnom radu baze, ranije upotrebljeni ID-jevi ne koriste ponovo nakon brisanja redova. To **ne** garantuje uzastopne brojeve bez rupa i može imati dodatni trošak. Za ovaj primer je važno samo da ne pomešaš:

```text
INTEGER PRIMARY KEY  -> omogućava automatsko dodeljivanje rowid-a
AUTOINCREMENT        -> ograničava ponovno korišćenje automatski dodeljenih ID-jeva
DEFAULT ...          -> eksplicitna podrazumevana vrednost/izraz za kolonu
```

Na primer, `albums.AlbumId` je takođe `INTEGER PRIMARY KEY AUTOINCREMENT`, pa se automatski dodeljuje kada se izostavi. `albums.ArtistId` je obična `INTEGER NOT NULL` strana ključna kolona: za nju se ID ne generiše.

---

### Veza sa SQLAlchemy 2.0

Model u [sqlalchemy_chinook/models.py](../sqlalchemy_chinook/models.py) prati postojeću tabelu:

```python
class Artist(Base):
    __tablename__ = "artists"
    __table_args__ = {"sqlite_autoincrement": True}

    artist_id: Mapped[int] = mapped_column(
        "ArtistId", Integer, primary_key=True
    )
```

`primary_key=True` označava mapirani primarni ključ. SQLAlchemy za njega ne mora da zada `default=` ili `server_default=` da bi SQLite dodelio ID: tu dodelu obavlja SQLite zbog `INTEGER PRIMARY KEY`.

Opcija `sqlite_autoincrement=True` traži SQLite-specifičnu `AUTOINCREMENT` klauzulu u DDL-u prilikom kreiranja tabele, što odgovara prikazanoj šemi u SQLite-u. Ona nije isto što i `server_default`.

Uopšteno, `default=` je SQLAlchemy-jev podrazumevani generator pri sastavljanju unosa, dok `server_default=` opisuje `DEFAULT` koji treba da postoji u šemi baze. Nijedno nije potrebno samo da bi SQLite generisao vrednost za `INTEGER PRIMARY KEY`. `Album.artist_id` je drugačiji slučaj: mapiran je kao strani ključ i vrednost umetnika se prosleđuje za svaki album.

**Zaključak:** za `artists.ArtistId`, `dflt_value = NULL` znači da nema eksplicitne `DEFAULT` klauzule; ID se i dalje generiše zbog `INTEGER PRIMARY KEY`. Za `albums.ArtistId`, ista vrednost znači da nema podrazumevanog umetnika, a kolona je strani ključ, ne primarni ključ.

Zvanična dokumentacija: [PRAGMA `table_info`](https://sqlite.org/pragma.html#pragma_table_info) i [SQLite `AUTOINCREMENT`](https://sqlite.org/autoinc.html).

---

## Pitanje: Da li `NULL` u `dflt_value` ima veze sa `nullable` ili sa vrednostima u koloni?

Da — dobro si razumeo. U izlazu `PRAGMA table_info(...)`, `dflt_value = NULL` znači da **u definiciji kolone nije naveden `DEFAULT` izraz**. To nije izveštaj o vrednostima koje su trenutno sačuvane u toj koloni i nije isto što i `nullable`.

Razlikuj ove informacije:

| Informacija                       | Šta opisuje                                       |
| --------------------------------- | ------------------------------------------------- |
| `dflt_value`                      | Da li šema definiše podrazumevani izraz za kolonu |
| `notnull` / SQLAlchemy `nullable` | Da li je SQL `NULL` dozvoljen u toj koloni        |
| Vrednost iz `SELECT`              | Šta je stvarno sačuvano u konkretnom redu         |

Za `albums.Title` važi `dflt_value = NULL`, `notnull = 1`, `pk = 0`. To znači da nema podrazumevanog izraza, kolona ne sme sadržati SQL `NULL` i nije primarni ključ. Postojeći redovi ipak imaju svoje stvarne naslove; `PRAGMA` ne prikazuje njihove vrednosti.

Ako pri `INSERT`-u izostaviš `Title`, pošto nema `DEFAULT`, SQLite bi za izostavljenu kolonu koristio `NULL`, ali bi zatim `NOT NULL` ograničenje odbilo unos. Ako bi kolona bila nullable, isti izostavljeni `Title` mogao bi biti sačuvan kao `NULL`. Dakle, `dflt_value` nema direktnu vezu sa nullable pravilom, mada kombinacija `DEFAULT` i `NOT NULL` utiče na to da li izostavljeni podatak može biti upisan.

Možeš ih posmatrati odvojeno:

```sql
-- Metapodaci šeme: nema DEFAULT izraza za Title.
SELECT name, dflt_value, typeof(dflt_value)
FROM pragma_table_info('albums')
WHERE name = 'Title';

-- Stvarne vrednosti iz redova albuma.
SELECT Title, typeof(Title)
FROM albums
ORDER BY AlbumId
LIMIT 3;
```

Prvi upit proverava definiciju, a drugi čita podatke. Za ovu kolonu `.schema albums` dodatno potvrđuje da je `Title` definisan kao `NOT NULL` bez `DEFAULT`.

---

## Pitanje: Da li se isto dešava ako izostavim `albums.ArtistId`?

**Da.** U tvojoj šemi `albums.ArtistId` ima `dflt_value = NULL` i `notnull = 1`, pa ako ga izostaviš iz `INSERT`-a, SQLite bi za tu kolonu koristio `NULL`, a zatim bi `NOT NULL` odbio ceo red. To je isti deo pravila kao kod `Title`.

Razlika je u ulozi kolone:

- `Title` je obavezan tekstualni podatak (`NOT NULL`), nije ključ.
- `ArtistId` je obavezan strani ključ (`NOT NULL`), nije primarni ključ i SQLite mu ne generiše ID.
- `AlbumId` je `INTEGER PRIMARY KEY`, pa SQLite može automatski dodeliti njegov ID. To je poseban SQLite slučaj i ne važi za svaku primarnu ili stranu ključnu kolonu.

Dakle, iako se izostavljen `ArtistId` privremeno tretira kao `NULL`, vrednost se **ne upisuje** u `albums`, jer `NOT NULL` ograničenje odbija unos. Ako umesto izostavljanja eksplicitno pošalješ `NULL`, rezultat je takođe greška `NOT NULL`; eksplicitni `NULL` ne aktivira `DEFAULT`.

Strani ključ sam po sebi ne generiše vrednost — on proverava vezu sa `artists.ArtistId`. SQLite-ova provera stranih ključeva dozvoljava `NULL` u detetu kada je ta kolona nullable (jer nema ne-NULL vrednosti koju bi trebalo pronaći u roditeljskoj tabeli). Ovde je to pravilo nadjačano time što je `ArtistId` `NOT NULL`. Ako proslediš broj, na primer `ArtistId = 99999`, SQLite odbija ga kao nepostojećeg umetnika **samo ako je provera stranih ključeva uključena na toj konekciji**:

```sql
PRAGMA foreign_keys = ON;
```

Za tvoju bazu, zamišljeni rezultat je:

```sql
-- Ne navodi ArtistId: bez DEFAULT SQLite koristi NULL,
-- a NOT NULL odbija unos.
INSERT INTO albums (Title)
VALUES ('Probni album');

-- Navodi Title, ali prosleđuje NULL za ArtistId:
-- NOT NULL odbija unos.
INSERT INTO albums (Title, ArtistId)
VALUES ('Probni album', NULL);

-- Navodi oba obavezna podatka; uz uključen FK,
-- ArtistId mora postojati u artists.
INSERT INTO albums (Title, ArtistId)
VALUES ('Probni album', 1);
```

Ove `INSERT` primere nemoj izvršavati nad `chinook_practice.db`: ona je za ovu oblast read-only. Za njih koristi novu `:memory:` bazu, kao u prethodnom primeru. U njoj bi, uz postavljene iste tabele i `PRAGMA foreign_keys = ON`, prvi pokušaj dao `NOT NULL constraint failed: albums_demo.ArtistId`, a unos postojećeg umetnika uspeo.

| Kolona     | Izostavljena vrednost bez `DEFAULT`                                                                | Rezultat u tvojoj šemi                              |
| ---------- | -------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| `AlbumId`  | `NULL` kao uobičajena podrazumevana vrednost, ali posebna `INTEGER PRIMARY KEY` logika generiše ID | Unos može uspeti bez eksplicitnog ID-ja             |
| `Title`    | `NULL`                                                                                             | `NOT NULL` odbija unos                              |
| `ArtistId` | `NULL`                                                                                             | `NOT NULL` odbija unos; strani ključ ne generiše ID |

---

## Pitanje: Šta tačno prikazuje rezultat `PRAGMA table_info(albums)`?

Dobro je razmišljati o tome kao o **opisu šeme tabele**, a ne kao o prikazu njenih podataka. `PRAGMA table_info(albums)` vraća po jedan metapodatkovni red za svaku kolonu u `albums`. SQLite sastavlja taj rezultat iz definicije tabele; ne čita po jedan album da bi napravio ove redove.

Zato `type` prikazuje deklaraciju iz `CREATE TABLE`:

```sql
[Title] NVARCHAR(160) NOT NULL
```

`PRAGMA table_info` prikazuje `NVARCHAR(160)` — deklarisani tip, kako je zapisan u šemi. SQLite ne menja taj prikaz u `TEXT`. Zasebno, kada određuje afinitet kolone, SQLite klasifikuje `NVARCHAR(160)` kao **TEXT affinity**, jer naziv tipa sadrži `CHAR`. Dakle, preciznije je reći „SQLite mu dodeljuje TEXT afinitet“ nego „`PRAGMA` prikazuje tip kao `TEXT`“.

| `PRAGMA` polje | Šta opisuje za kolonu                                                                         |
| -------------- | --------------------------------------------------------------------------------------------- |
| `cid`          | Pozicija kolone u tabeli, počevši od `0`.                                                     |
| `name`         | Ime kolone iz šeme, na primer `Title`.                                                        |
| `type`         | Deklarisani tip iz `CREATE TABLE`, ovde `NVARCHAR(160)`. Nije tip jedne konkretne vrednosti.  |
| `notnull`      | Da li šema zahteva da kolona ne bude `NULL`; `1` znači da je postavljen uslov `NOT NULL`.     |
| `dflt_value`   | SQL izraz iz `DEFAULT` klauzule; `NULL` u ovom metapodatku znači da `DEFAULT` nije definisan. |
| `pk`           | Da li je kolona deo primarnog ključa; `0` znači da nije.                                      |

Ovo su informacije iz **šeme**:

```text
deklaracija: NVARCHAR(160)
afinitet kolone u SQLite-u: TEXT
```

A ovo je zasebna informacija o **konkretnoj vrednosti u redu**. Proverava se sa `typeof()`:

```sql
SELECT Title, typeof(Title)
FROM albums
ORDER BY AlbumId
LIMIT 3;

-- Primer rezultata:
╭───────────────────────────────────────┬───────────────╮
│                 Title                 │ typeof(Title) │
╞═══════════════════════════════════════╪═══════════════╡
│ For Those About To Rock We Salute You │ text          │
│ Balls to the Wall                     │ text          │
│ Restless and Wild                     │ text          │
╰───────────────────────────────────────┴───────────────╯
```

Za obične nazive albuma u Chinook bazi `typeof(Title)` prikazuje `text`.

Funkcija `typeof()` **ne prikazuje deklaraciju** `NVARCHAR(160)` već prikazuje **SQLite storage class vrednosti** koju je upit pročitao.

Kod običnih `SQLite` tabela **kolona ima afinitet, a pojedinačne vrednosti imaju storage class!!!**

Zato je najpreciznije reći:

- **`PRAGMA table_info` pokazuje šta je deklarisano u šemi** (deklarisani tip kolone, kako je zapisan u `CREATE TABLE`) i dodatne informacije kao što su da li kolona može biti `NULL`, da li ima `DEFAULT` vrednost (ako nema `DEFAULT` vrednost, u metapodatku će stajati `NULL`) i da li je deo primarnog ključa.

- **SQLite iz te deklaracije izvodi afinitete za tipove kolona** na osnovu deklarisanog tipa kolona.
- **type affinity / afinitet kolone** predstavlja pravilo koje **SQLite koristi da odredi kako će skladištiti vrednosti u koloni na osnovu njenog deklarisanog tipa**. Za kolone koje imaju `CHAR`, `INT`, `BLOB`, `REAL` ili `NUMERIC` u nazivu deklarisanog tipa, SQLite određuje odgovarajući afinitet. Tako na primer `NVARCHAR(160)` sadrži `CHAR` u nazivu deklarisanog tipa pa `SQLite` određuje **tekstualni afinitet** (`TEXT` affinity). Takođe, treba napomenuti da kolona deklarisana sa npr. `INTEGER CHAR` u nazivu deklarisanog tipa dobija `INTEGER` afinitet, jer `INTEGER` ima prioritet nad `CHAR` u određivanju afiniteta.

- **`typeof()` pokazuje storage class konkretne vrednosti.**

Ove tri stvari su povezane, ali nisu isti podatak.

---

## Pitanje: Da li je odeljak `Rowid i WITHOUT ROWID` u lekciji CREATE TABLE teorijski ispravan?

**Ne u potpunosti. Osnovne ideje su uglavnom tačne, ali nekoliko rečenica i komentara može stvoriti pogrešnu sliku.** Pregled se odnosi na odeljak u [lekciji `CREATE TABLE`, prvi deo](../03_creating_database_tables_updating_data_deleting_records/02_sqlite_create_table_statement_part_1.md). U vreme ovog pregleda lekcija još nije bila izmenjena; naknadno je dopunjena ispravkama teorije i komentara, bez menjanja SQL primera i izlaza iz SQLite terminala.

---

### Delovi koji su tačni

- Obična SQLite **rowid tabela** ima skriveni, jedinstveni `rowid`; on se ne pojavljuje u `SELECT *`, ali se može zatražiti eksplicitno.

- U običnoj rowid tabeli, kolona definisana tačno kao `INTEGER PRIMARY KEY` je alias za `rowid`. Njihove vrednosti su ista vrednost, ne dve nezavisne kolone.

- `WITHOUT ROWID` tabela nema skriveni `rowid` i mora imati primarni ključ. Može biti prikladna za neke tabele sa složenim ili necelobrojnim ključem.

- Tabela bez eksplicitne kolone `INTEGER PRIMARY KEY` i dalje ima skriveni `rowid`, čak i ako ima neki drugi primarni ključ. U običnoj SQLite tabeli takav drugi PK nije alias za `rowid`.

- Primer tabele bez PK-a pravilno pokazuje da korisnička kolona `id INTEGER` i skriveni `rowid` nisu isto: ako `id` izostane pri unosu, ona može ostati `NULL`, dok SQLite i dalje dodeljuje skriveni `rowid`.

---

### Šta treba ispraviti ili precizirati

1. **`SELECT rowid` već traži `rowid`.** U primeru gde `id INTEGER PRIMARY KEY`, `rowid` i `id` su aliasi za istu vrednost. Ako SQLite CLI prikaže zaglavlje `id` za `SELECT rowid`, to je samo ime izlazne kolone; `SELECT rowid AS rowid` preimenuje zaglavlje, ali ne otkriva neku drugu ili „stvarniju“ vrednost. Skriveni `rowid` se _ne prikazuje automatski u `SELECT _`* — zato ga treba navesti kao izraz, npr. `SELECT rowid AS internal_rowid, \* FROM my_table;`.

2. **`rowid` nije fizička adresa ni direktan pokazivač na mesto reda.** SQLite ga koristi kao celobrojni ključ za pronalaženje zapisa u B-tree strukturi, pa je lookup po `rowid` optimizovan. Nije međutim memorijska ili fajl-adresa reda. Formulacije „direktan pristup fizičkoj lokaciji“ i „direktan pokazivač na fizičku lokaciju“ zato nisu tačne.

3. **Ne oslanjaj se na nealiasovani `rowid` kao trajni identifikator aplikacije.** Ako `rowid` nije alias za deklarisani `INTEGER PRIMARY KEY`, njegova vrednost može se promeniti, na primer nakon `VACUUM`. Koristi eksplicitni primarni ključ za identitet koji aplikacija čuva i koristi kroz vreme.

4. **„Primarni ključ je jedini način identifikacije redova“ je preširoko.** Kod `WITHOUT ROWID`, primarni ključ je ključ kojim se tabela organizuje/indeksira i nema dodatnog skrivenog `rowid`. To ne zabranjuje traženje reda preko neke druge kolone ili indeksa, niti znači da SQL upit mora uvek filtrirati po PK-u.

5. **`WITHOUT ROWID` ne nasleđuje automatsko dodeljivanje ID-ja.** U primeru `id INTEGER PRIMARY KEY` koji završava sa `WITHOUT ROWID`, `id` više nije alias za `rowid`; automatsko `rowid` generisanje se ne dešava. Zato primer ispravno navodi ID-jeve eksplicitno u `INSERT`-u. `AUTOINCREMENT` nije podržan za `WITHOUT ROWID` tabele, a kolone njihovog primarnog ključa su obavezne (`NOT NULL`).

6. **Ušteda prostora i ubrzanje nisu zagarantovani.** Zvanična dokumentacija opisuje `WITHOUT ROWID` kao moguću optimizaciju, naročito za necelobrojne ili složene primarne ključeve i redove koji nisu veoma veliki. Za tabelu sa jednim celobrojnim PK-om obična rowid tabela je obično bolji izbor; za konkretan workload prednost treba meriti, ne pretpostaviti.

7. **SQL kodni blokovi sadrže i izlazne tabele.** ASCII prikazi rezultata koji nisu prefiksirani sa `--` nisu SQL naredbe; kopiranje celog bloka u SQLite CLI izazvaće sintaksnu grešku. Rezultate treba premestiti u odvojene blokove `text` ili označiti kao komentare izvan izvršivog SQL primera.

---

### Šta je dovoljno da zapamtiš

Za ovaj kurs nije potrebno učiti detalje fizičkog formata B-tree stranica. Dovoljno je praktično razumeti:

```text
Obična rowid tabela:
    ima skriveni celobrojni rowid
    INTEGER PRIMARY KEY je njegov alias
    SELECT * ga ne prikazuje; SELECT rowid ga eksplicitno traži

WITHOUT ROWID tabela:
    nema skriveni rowid
    mora imati primarni ključ, koji služi kao ključ organizacije tabele
    nema automatsko generisanje rowid-a niti podršku za AUTOINCREMENT
```

Važan praktičan zaključak: za standardni generisani ID obično izaberi `INTEGER PRIMARY KEY`; nemoj koristiti skriveni `rowid` kao trajni poslovni identifikator. `WITHOUT ROWID` razmatraj samo kada struktura ključa i merenja pokazuju korist.

---

## Pitanje: Zašto MyPy prijavljuje `import-not-found` za PostgreSQL SQLAlchemy paket?

U prvom primeru MyPy prijavljuje da ne može da pronađe
`sqlalchemy_postgresql_chinook.db.database`; na slici je prikazan i isti problem
za `sqlalchemy_postgresql_chinook.models`. To su dva modula unutar istog
lokalnog paketa, pa uzrok nije u pojedinačnoj liniji koda: MyPy ne zna gde mu je
roditeljski direktorijum paketa.

Važno je razlikovati tri nezavisna mehanizma:

- `python.analysis.extraPaths` utiče na Pylance i dijagnostiku editora.
- `PYTHONPATH` dodaje direktorijume putanji za import kada se Python program
  izvršava.
- MyPy koristi svoju putanju za pronalaženje modula, podešenu preko `mypy_path`
  u konfiguraciji ili promenljive okruženja `MYPYPATH`.

Zato činjenica da Pylance ne prijavljuje grešku ili da se skripta izvršava uz
`PYTHONPATH` ne dokazuje da MyPy može da pronađe lokalni paket. U ovom projektu
roditeljski direktorijumi su `fast-api-course-my-work/postgresql_for_beginners`
za paket `sqlalchemy_postgresql_chinook` i
`fast-api-course-my-work/sqlite_for_beginners` za `sqlalchemy_chinook`.

Repozitorijumski [`mypy.ini`](../../../mypy.ini) navodi oba direktorijuma u
`mypy_path` i usmerava proveru ka `.venv` interpreteru, gde su instalirani
SQLAlchemy i ostale zavisnosti. To podešavanje rešava importe iz svih devet
PostgreSQL primera bez menjanja njihovih upita ili dodavanja `sys.path` koda u
svaku skriptu.

Iz korena repozitorijuma proveri ih komandom:

```bash
mypy --show-error-codes \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/02_retriving_data_and_manipulating_data/*.py
```

Ova konfiguracija služi MyPy-u; za pokretanje skripti i dalje koristi
PostgreSQL `PYTHONPATH` ili VS Code konfiguraciju opisanu u
[PostgreSQL SQLAlchemy README-u](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md).

---
