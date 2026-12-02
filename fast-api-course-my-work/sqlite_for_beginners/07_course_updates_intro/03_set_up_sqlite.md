# 03 — Priprema SQLite alata i prvi upit

## Cilj lekcije

U ovoj lekciji proveravamo alate, otvaramo Brightwater radnu bazu i izvršavamo prvi upit. Video prikazuje instalaciju na Windows-u i rad u DB Browser-u; naš postupak je prilagođen **VS Code-u i WSL/Linux terminalu**.

SQLite CLI i kursni materijali već su dostupni u ovom okruženju. Zato nećemo ponovo instalirati alate niti premeštati originalne fajlove. Na kraju povezujemo ovaj postupak sa **SQLAlchemy 2.0**.

Prethodna lekcija: [Šta je SQLite](./02_what_sqlite_is_and_where_it_is_used.md).

Sledeća lekcija: [Otvaranje Brightwater baze](./04_open_the_brightwater_database.md).

---

## 1. Šta video priprema, a šta koristimo mi?

| U videu                                     | U našem radu                                                                                       |
| ------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| Preuzimanje SQLite CLI alata za Windows     | Proveravamo već dostupni `sqlite3` u WSL-u.                                                        |
| Instalacija DB Browser-a                    | Koristimo VS Code i integrisani terminal; DB Browser nije potreban.                                |
| Novi folder kursa i raspakivanje materijala | Koristimo postojeći [folder kursa](./) i [nastavne materijale](./SQLite_course_lesson_files/).     |
| Kopiranje fajlova pored izvršnog programa   | Originali ostaju u materijalima; radne baze su u [playground/databases](../playground/databases/). |
| Grafički pregled i izvršavanje upita        | SQLite CLI, uz `.tables`, `.schema` i SQL naredbe.                                                 |

Komande za Windows Command Prompt ili PowerShell iz videa ne primenjujemo direktno u Bash-u. Ako alat jednog dana nije dostupan, koristi pouzdanu zvaničnu dokumentaciju i odgovarajući paket za konkretno okruženje; ne preuzimaj nasumične izvršne fajlove. Ne moraš za ovu lekciju da instaliraš DB Browser.

---

## 2. Provera okruženja u VS Code-u

Otvori integrisani terminal povezan sa WSL-om. Primeri u ovoj lekciji pretpostavljaju da si u **korenu repozitorijuma**. To proveravaš u Bash promptu:

```bash
pwd
command -v sqlite3
sqlite3 --version
```

- `pwd` prikazuje trenutni direktorijum; relativne putanje ispod njega zavise od tog direktorijuma.
- `command -v sqlite3` pokazuje koji se izvršni program pronalazi preko `PATH`-a. Ako ga ne pronađe, proveri da li koristiš pravi terminal i da li je alat dostupan.

- `sqlite3 --version` prikazuje verziju i podatke o CLI programu.

U vreme provere na ovom računaru CLI je bio `3.54.1`, a nalazio se u `~/.local/bin/sqlite3`. To je zabeleženo stanje, ne uslov da se baš ta verzija koristi zauvek. Ako dobiješ drugačiji rezultat, proveri svoje trenutno okruženje.

Kod nas nije potrebno da se `sqlite3` nalazi u istom folderu kao baza: Bash ga pronalazi preko `PATH`-a, a fajl baze zadajemo posebnom putanjom.

---

## 3. Gde su originali i radne kopije?

| Baza                                                                                       | Uloga                                  |
| ------------------------------------------------------------------------------------------ | -------------------------------------- |
| [`chinook/chinook.db`](../chinook/chinook.db)                                              | Referentni original za ranije lekcije. |
| [`SQLite_course_lesson_files/brightwater.db`](./SQLite_course_lesson_files/brightwater.db) | Referentni Brightwater original.       |
| `playground/databases/chinook_practice.db`                                                 | Radna Chinook kopija.                  |
| `playground/databases/brightwater_practice.db`                                             | Radna Brightwater kopija.              |

Originale čuvamo. U ovom koraku radnu kopiju otvaramo **samo za čitanje**; namerne izmene radnih baza radimo samo uz prethodni dogovor. Postojeće kopije ne prepisujemo automatski.

Uputstvo za kreiranje Brightwater kopije, ako ona ne postoji, nalazi se u [README-u radnih baza](../playground/databases/README.md). Uputstvo naglašava proveru odredišta: nemoj ga koristiti za reset postojeće kopije.

---

## 4. Otvaranje Brightwater baze iz terminala

U **Bash** promptu, iz korena repozitorijuma:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
```

Kada se pojavi SQLite prompt, u toj konekciji možeš uneti:

```text
.databases
.tables
```

`.databases` prikazuje priključene baze i putanje; `.tables` prikazuje dostupne tabele. U Brightwater nastavnoj bazi očekujemo osam glavnih tabela: `categories`, `customers`, `employees`, `order_items`, `orders`, `products`, `stores` i `suppliers`.

Ako je putanja pogrešna ili fajl nije dostupan, **pročitaj grešku i proveri `pwd` i putanju**. Ne prelazi na običnu read-write konekciju kao „rešenje“: običan `sqlite3 pogresna_putanja.db` može napraviti novu praznu bazu ako roditeljski direktorijum postoji. To ne bi bila Brightwater baza.

`-readonly` važi za otvorenu bazu te konekcije; nije globalna zaštita fajla od drugih programa niti automatska zaštita drugih zasebno priključenih baza. Ako koristiš VS Code ekstenziju, proveri njen način povezivanja; otvoren fajl u editoru ne znači sam po sebi read-only konekciju.

---

## 5. Prvi upit: prodavnice

U **SQLite CLI promptu**, posle otvaranja Brightwater radne kopije, unesi:

```sql
SELECT store_name, city, state
FROM stores
ORDER BY store_name;
```

| store_name           | city     | state |
| -------------------- | -------- | ----- |
| Brightwater Atlanta  | Atlanta  | GA    |
| Brightwater Austin   | Austin   | TX    |
| Brightwater Boston   | Boston   | MA    |
| Brightwater Chicago  | Chicago  | IL    |
| Brightwater Denver   | Denver   | CO    |
| Brightwater Portland | Portland | OR    |

Rezultat prikazuje šest prodavnica u početnoj radnoj kopiji. Upit u videu nema `ORDER BY`; ovde ga dodajemo da bi prikazani redosled bio određen. Bez `ORDER BY` SQLite ne garantuje redosled.

- `SELECT` bira kolone koje želiš da vidiš.
- `FROM stores` određuje tabelu iz koje čitamo.
- `ORDER BY store_name` sortira rezultat.
- `;` završava SQL naredbu. Višelinijski upit možeš uneti red po red: CLI sačekuje završetak naredbe.

Ovaj `SELECT` ne menja podatke. Za izlazak iz CLI-ja unesi:

```text
.quit
```

`.quit` je **CLI dot-komanda**, ne SQL, pa joj ne dodajemo `;`. Nakon nje vraćaš se u Bash prompt.

---

## 6. Prazna memorijska baza nije Brightwater

Ako iz Bash-a pokreneš:

```bash
sqlite3 :memory:
```

Otvara se nova prazna baza u memoriji, namenjena toj konekciji. Ona ne sadrži Brightwater tabele i nestaje kada se konekcija zatvori. Pokretanje `sqlite3` bez navedene baze uobičajeno takođe započinje sa prolaznom bazom, a ne otvara automatski Brightwater.

U toj praznoj sesiji `.tables` ne prikazuje Brightwater tabele. Izađi sa `.quit`, pa pokreni read-only komandu iz odeljka 4 ako želiš radnu Brightwater kopiju. Ovo je koristan način da razlikuješ **alat koji je pokrenut** od **baze na koju je povezan**.

---

### Razlika između `sqlite3`, `.open` i SQL-a

- `sqlite3 -readonly putanja` pokreće program iz Bash-a i otvara zadatu bazu read-only.
- `.open` je komanda unutar SQLite CLI-ja. U zavisnosti od opcija, obična `.open putanja` može otvoriti bazu za upis i napraviti novu ako ne postoji. Za naše početne vežbe koristimo eksplicitnu read-only komandu iz odeljka 4.

- `SELECT ...;` je SQL upit u već otvorenoj konekciji.

Ako video ili transkript spoji komandu i ime fajla, obrati pažnju na razmak: `.open` i putanja su odvojeni argumenti. Tačna sintaksa nije isto što i bezbedno otvaranje: potrebno je izabrati i odgovarajući režim.

---

## 7. Dodatni alati i razlike u verzijama

Za više detalja o `rlwrap`, `litecli`, SQLite CLI-ju i VS Code ekstenzijama pogledaj [uputstvo za SQLite u terminalu](../../../docs/fastapi/cheatsheets/fastapi_extensions_vscode/sqlite_terminal_litecli_rlwrap.md). Različiti alati otvaraju zasebne konekcije; njihove opcije i dot-komande nisu nužno identične.

U svakom SQLite klijentu možeš izvršiti:

```sql
SELECT sqlite_version();
```

Ovaj upit prikazuje verziju **SQLite biblioteke u klijentu koji je izvršava**. CLI i Python ne moraju koristiti istu biblioteku. U vreme provere `sqlite3` CLI je koristio `3.54.1`, a projektni Python `3.45.1`. Zbog toga neka novija mogućnost može raditi u CLI-ju, a ne i u Python-u. Proveravaj stvarne verzije kada dođemo do takve mogućnosti.

---

## 8. Najčešće poteškoće

| Problem                         | Šta proveriti                                                                                                                    |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `sqlite3` nije pronađen         | Jesi li u WSL terminalu i šta vraća `command -v sqlite3`? Instalacija ili `PATH` zavise od okruženja.                            |
| Baza se ne otvara               | Trenutni direktorijum, tačnu putanju, postojanje fajla i dozvole. Sačuvaj read-only režim.                                       |
| `no such table: stores`         | Da li je otvorena Brightwater radna kopija? Proveri `.databases` i `.tables`; možda si u praznoj memorijskoj ili pogrešnoj bazi. |
| Upit ne daje očekivani redosled | Da li ima odgovarajući `ORDER BY`?                                                                                               |
| SQLite čeka nastavak upita      | Da li je SQL naredba završena sa `;` i da li su navodnici zatvoreni?                                                             |
| `.tables` ne radi u Python kodu | To je komanda SQLite CLI-ja, ne SQL i ne Python metoda.                                                                          |

---

## 9. Provera razumevanja i vežbe

1. **Da li moram da preuzmem Windows `sqlite3.exe`?** Ne. Za WSL proveravamo odgovarajući Linux alat koji je već dostupan.
2. **Da li je `.tables` SQL naredba?** Ne. To je komanda konkretnog SQLite CLI alata.
3. **Zašto je važan `-readonly`?** On sprečava upis u otvorenu glavnu bazu kroz tu konekciju i pomaže da ne napravimo novu bazu usled pogrešne putanje.

4. **Zašto `sqlite3 :memory:` ne prikazuje Brightwater?** Otvara novu privremenu bazu, a ne postojeći fajl.
5. **Da li CLI i Python moraju koristiti istu SQLite verziju?** Ne. Svaki klijent može biti povezan sa drugačijom verzijom biblioteke.

Vežba:

1. U Bash-u proveri `pwd`, `command -v sqlite3` i `sqlite3 --version`.
2. Otvori Brightwater radnu kopiju read-only, proveri `.databases` i `.tables`.
3. Pokreni upit iz odeljka 5, a zatim promeni samo redosled u `ORDER BY city`.
4. Unesi `SELECT sqlite_version();`, zabeleži rezultat i izađi sa `.quit`.
5. Otvori praznu `:memory:` bazu, proveri `.tables` i zatvori je. Ne kreiraj ništa u radnim bazama.

---

## 10. Veza sa SQLAlchemy 2.0

Izvršivi primer za ovu lekciju: [03_set_up_sqlite.py](../sqlalchemy_brightwater/playground/07_course_updates_intro/03_set_up_sqlite.py). Pokretanje je opisano u [Brightwater README-u](../sqlalchemy_brightwater/README.md#playground--izvršive-vežbe).

**SQLAlchemy vežba:** Pomoću `select(func.sqlite_version())` proveri verziju SQLite biblioteke kroz paket i uporedi je sa verzijom CLI-ja. Prikaži prodavnice sortirane po gradu.

SQLAlchemy nije potreban da bi se instalirao ili koristio SQLite CLI. On je Python biblioteka koja koristi drajver, ovde Python-ov `sqlite3`, da otvori **sopstvenu konekciju** i izvrši SQL. Zato nije dovoljno da CLI već bude otvoren: Python upit ima zasebnu konekciju i može koristiti drugu verziju SQLite biblioteke.

---

### Proveri Python okruženje

Iz korena repozitorijuma, u **Bash-u**:

```bash
.venv/bin/python -c "import sqlite3, sqlalchemy; print('Python SQLite:', sqlite3.sqlite_version); print('SQLAlchemy:', sqlalchemy.__version__)"
```

Pri proveri su rezultat bili SQLite `3.45.1` i SQLAlchemy `2.0.38`; tvoji rezultati u budućnosti mogu biti drugačiji. Korišćenjem `.venv/bin/python` biramo projektni interpreter za ovu terminalsku komandu; to samo po sebi ne menja interpreter izabran u VS Code-u.

---

### Ista baza i isti upit kroz SQLAlchemy

Pokreni Python iz korena repozitorijuma:

```bash
.venv/bin/python
```

U Python prompt unesi:

```python
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

database_path = Path(
    "fast-api-course-my-work/sqlite_for_beginners/"
    "playground/databases/brightwater_practice.db"
).resolve()

database_url = URL.create(
    "sqlite+pysqlite",
    database=database_path.as_uri(),
    query={"mode": "ro", "uri": "true"},
)
engine = create_engine(database_url)

with engine.connect() as connection:
    print("SQLite u Python konekciji:", connection.scalar(text("SELECT sqlite_version()")))
    result = connection.execute(
        text("SELECT store_name, city, state FROM stores ORDER BY store_name")
    )
    for store_name, city, state in result:
        print(store_name, city, state)
```

Očekuje se istih šest prodavnica kao u CLI primeru. Primer koristi postojeću tabelu, **ne pravi je**.

- `Path.resolve()` određuje apsolutnu putanju na osnovu trenutnog radnog direktorijuma; zato primer pokreni iz korena repozitorijuma.

- `URL.create(...)` opisuje SQLite dijalekt, drajver i lokaciju; `mode=ro` zajedno sa `uri=true` otvara postojeću glavnu bazu samo za čitanje. Pogrešna putanja treba da prijavi grešku umesto da napravi novu bazu.

- `create_engine()` priprema `Engine`; stvarna konekcija se uspostavlja kada je zatražiš, na primer sa `engine.connect()`.
- `with` po završetku vraća konekciju u pool. `text(...)` predstavlja SQL tekst, a `execute(...)` ga izvršava na toj konekciji.

- Ovo je **SQLAlchemy Core**, a ne ORM model. Postoje odvojeni ORM paketi za [Chinook](../sqlalchemy_chinook/README.md) i [Brightwater](../sqlalchemy_brightwater/README.md); modeli jedne baze nisu automatski modeli za drugu.

Kada završiš sve primere sa `engine`, u Python promptu možeš osloboditi pool i izaći:

```python
engine.dispose()
exit()
```

Kao i kod CLI-ja, read-only režim odnosi se na ovu konekciju prema glavnoj bazi; ne sprečava druge programe da upisuju niti automatski štiti druge zasebno priključene baze. Za ORM, promene i transakcije biće potrebna posebna vežba i odgovarajuća probna baza.

---
