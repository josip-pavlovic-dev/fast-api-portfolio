# Šta je važno naučiti u SQLite-u pre prelaska na PostgreSQL

Ne moraš **duboko da učiš SQLite interne detalje** ako ti je cilj da kasnije radiš sa `MySQL`-om i `PostgreSQL`-om. Važno je da kroz `SQLite` dobro savladaš **temelje relacionih baza i SQL** — to znanje se prenosi!

`SQLite` je odličan alat za učenje **osnovnih principa relacionih baza i SQL-a** jer je lagan, jednostavan za instalaciju i ne zahteva server. Kroz rad sa `SQLite`-om možeš savladati ključne koncepte koji se primenjuju i na druge baze, dok ćeš specifične detalje svake baze učiti kada budeš prelazio na njih. Fokusiraj se na **praktično razumevanje SQL-a i relacionih baza**, a ne na unutrašnju implementaciju `SQLite`-a.

---

## Osnovni koncepti i veštine koje treba savladati

U ovom delu se fokusiramo na **ono što je ključno za razumevanje i praktičan rad sa SQLite-om**, a što se lako prenosi na druge relacionе baze.

**Ne ulazimo u detalje implementacije `SQLite`-a**, već u osnovne koncepte i veštine koje će ti biti potrebne u svakodnevnom radu sa `SQL`-om i bazama podataka.

Na ovom nivou, **fokus pri učenju** treba da bude na:

- Shvatanju i razumevanju osnovnih `SQL` naredbi (`SELECT`, `INSERT`, `UPDATE`, `DELETE` i `CREATE TABLE`) i sticanju sposobnosti da ih praktično primeniš u radu sa bazom podataka.

- Razumevanju kako funkcioniše model podataka, posebno **struktura podataka koje čuvaju informacije u bazi**, tj. `tabele`, `kolone`, `redovi` i `tipovi podataka` kao i njihova svojstva i ograničenja. Posebno je važno razumeti **kako se dizajn tabele i izbor tipova podataka** odražavaju na **integritet podataka, performanse upita i skalabilnost**.

- **NAPOMENA:** `Skalabilnost` je sposobnost baze da efikasno rukuje rastućim količinama podataka i opterećenja baze u realnim scenarijima! U kontekstu `SQLite`-a, skalabilnost može biti ograničena zbog načina na koji `SQLite` rukuje zaključavanjem fajla i brojem istovremenih pisaca, pa je važno razumeti ove aspekte pri dizajniranju aplikacija koje koriste `SQLite`.

- Veoma je važno shvatiti i praktično razumeti **veze između tabela**, uključujući razumevanje relacija `1:N` i `N:M`, kao i kako se one implementiraju kroz strane ključeve (`FK`) i povezane tabele (`junction tables`). Takođe je **važno razumeti** kako se ove relacije odražavaju na dizajn baze, integritet podataka i performanse upita. Posebno je važno razumeti kako se relacije i strane ključeve pravilno koriste u scenarijima sa konkurentnim pristupom i kako se greške u vezi sa integritetom podataka pravilno detektuju i rešavaju.

- **NAPOMENA** `Konkurentni pristup` se odnosi na situacije **kada više korisnika ili procesa istovremeno pristupa bazi podataka**. Na primer, kada više korisnika pokušava da ažurira isti red u tabeli u isto vreme sa različitih konekcija ili aplikacija. Važno je razumeti kako se greške i konflikti u vezi sa integritetom podataka pravilno detektuju i rešavaju u ovakvim scenarijima. Ovo uključuje **razumevanje mehanizama zaključavanja, izolacionih nivoa transakcija i strategija za rešavanje konflikata pri istovremenom pristupu bazi**. Takođe je važno razumeti kako se ove strategije primenjuju u praksi i kako se greške u vezi sa konkurentnim pristupom pravilno detektuju i rešavaju.

- Shvatanju i praktičnom razumevanju kako funkcioniše **upravljanje transakcijama i rešavanje konflikata pri istovremenom pristupu bazi**, uključujući razumevanje kako `SQLite` rukuje **zaključavanjem fajla i ograničenjima broja istovremenih pisaca**, kao i kako pravilno koristiti transakcije (`BEGIN`, `COMMIT`, `ROLLBACK`) za očuvanje integriteta podataka u scenarijima sa konkurentnim pristupom.

- Shvatanju i praktičnom razumevanju kako funkcionišu **ograničenja integriteta**, uključujući razumevanje kako `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE` i `CHECK` ograničenja funkcionišu i kako se primenjuju u praksi. Takođe je važno razumeti kako se ova ograničenja kombinuju i kako utiču na dizajn baze i integritet podataka. Posebno je važno razumeti kako se ograničenja primenjuju u scenarijima sa konkurentnim pristupom i kako se greške u vezi sa integritetom podataka pravilno detektuju i rešavaju.

- Shvatanju i praktičnom razumevanju **indeksiranja** (`CREATE INDEX` i `DROP INDEX`) i **razumevanje performansi upita** (`EXPLAIN QUERY PLAN`), uključujući razumevanje **kako i kada** koristiti indekse **za poboljšanje performansi upita** i kako različite strukture indeksa utiču na brzinu izvršavanja upita. Takođe je važno razumeti kako se indeksi kombinuju sa ograničenjima integriteta i kako utiču na performanse pri različitim tipovima upita, uključujući i scenarije sa konkurentnim pristupom bazi.

- Takođe je važno znati **kako aplikacija komunicira sa bazom**, uključujući razumevanje korišćenja `SQL` upita iz aplikacionog koda, rukovanja konekcijama, pripremljenih izjava i mehanizama za upravljanje transakcijama iz aplikacije. Ovo uključuje i razumevanje kako se greške i konflikti pri istovremenom pristupu bazi pravilno detektuju i rešavaju iz aplikacionog koda, kako se transakcije kombinuju sa zaključavanjem i kako se obezbeđuje integritet podataka u realnim scenarijima.

**Na ovaj način ćeš steći praktične veštine koje su primenljive i na druge relacionе baze, dok ćeš specifičnosti SQLite-a učiti po potrebi!**

---

### Vredi temeljno naučiti

Ovo su ključne oblasti koje će ti omogućiti da razumeš i efikasno koristiš SQLite, a istovremeno stekneš znanje koje se lako prenosi na druge relacionе baze:

- `tabele`, `kolone`, `redove` i `tipove podataka`, uključujući razliku između `storage klasa` i `afiniteta kolona` i kako se oni ponašaju u praksi, kao i osnovne SQLite specifičnosti poput `rowid` i ponašanja `NULL` vrednosti, kao i osnovne operacije nad njima (`ubacivanje`, `ažuriranje`, `brisanje` i `čitanje`)

- `primarne` i `strane ključeve`, `NOT NULL`, `UNIQUE` i `CHECK` ograničenja i njihovu primenu u praksi, uključujući kako se definišu i kako utiču na integritet podataka

- `veze 1:N` i `N:M`, `normalizaciju` i kako se one implementiraju u praksi kroz tabele i veze između njih

- `SELECT`, filtriranje, sortiranje, agregacije i `JOIN`, uključujući razumevanje različitih tipova `JOIN`-ova i kada ih koristiti

- `INSERT`, `UPDATE`, `DELETE` i `transakcije`, sa naglaskom na **pravilno korišćenje transakcija za očuvanje integriteta podataka**, uključujući kada koristiti eksplicitne transakcije, kako se ponašaju u slučaju grešaka i kako se kombinuju sa zaključavanjem i konkurentnim pristupom bazi, kao i kako se pravilno rukuje greškama i konfliktima u praksi

- `indekse` i osnovno razumevanje `plana upita`, uključujući kada i kako koristiti indekse za optimizaciju performansi upita, kao i kako analizirati i interpretirati plan upita u praksi

- `Konekcije`, `transakcije` i kako aplikacija pristupa bazi, uključujući **razumevanje razlike između autocommit režima i eksplicitnog upravljanja transakcijama**, kao i kako se pravilno zatvaraju konekcije i osigurava integritet podataka u višekorisničkom okruženju, posebno u kontekstu SQLite-ovog zaključavanja fajla i ograničenja broja istovremenih pisaca, kao i kako se nositi sa potencijalnim konfliktima i greškama prilikom konkurentnog pristupa bazi u praksi, uključujući primere i najbolje prakse za rukovanje ovim situacijama

---

### Dovoljno je razumeti, ne pamtiti u detalje

SQLite-ove specifičnosti kao što su `rowid`, tipovi i **affinity**, `PRAGMA`, `.dump`, `.backup`, `ATTACH`, zaključavanje fajla (`file locking`) i to da `SQLite` obično **DOZVOLJAVA samo JEDNOG pisca u bazi u datom trenutku**. Dobro je znati da postoje i kada su korisni, ali ne moraš sada proučavati format fajla ili unutrašnju implementaciju SQLite-a. Fokusiraj se na praktičnu upotrebu i razumevanje kako ove specifičnosti utiču na rad sa bazom u realnim scenarijima, posebno u kontekstu konkurentnog pristupa i transakcija.

Kada pređeš na `MySQL` i `PostgreSQL`, ponovo ćeš učiti njihove razlike: `tipove`, `automatsko generisanje ID-jeva`, `upsert sintaksu`, `ograničenja` i `ponašanje transakcija`.

`SQLAlchemy` pomaže u radu sa modelima, ali **ne uklanja sve razlike između baza** — aplikaciju i upite treba testirati i na bazi koju ćeš stvarno koristiti.

Moj predlog: **Završi `SQLite osnove` i napravi mali `FastAPI projekat` koji pokriva `CRUD`, `relacije` i `transakcije`. Zatim prebaci taj projekat na `PostgreSQL`, pa po potrebi uči `MySQL`. Tako ćeš lakše uočiti šta je opšti SQL, a šta specifičnost jednog sistema.**

---
