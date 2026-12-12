# 02 — Transakcije, izolacija i bezbedna promena podataka

Transakcije povezuju više SQL operacija u jednu logičku promenu i određuju šta se dešava kada se u isto vreme nad podacima radi iz više sesija. U ovom modulu primenićemo ih na prenos novca između dva računa, zatim posmatrati razliku između `READ COMMITTED` i `REPEATABLE READ`, i objasniti kako zaključavanje, savepoint-i i ponovni pokušaji utiču na ispravnost aplikacije.

## Ciljevi učenja

Po završetku modula moći ćeš da prepoznaš granice transakcije, upotrebiš `BEGIN`, `COMMIT` i `ROLLBACK`, objasniš ACID, uporediš PostgreSQL nivoe izolacije, bezbedno grupišeš izmene koje zavise jedna od druge, prepoznaš kada čitanje ili pisanje čeka na zaključavanje i objasniš zašto se retry radi za celu transakciju, a ne samo za poslednji upit. Vežbe koriste isključivo `junior_learning`, u šemi `junior_lab`.

## 1. Šta je transakcija?

**Transakcija** je logička celina SQL operacija čiji se efekti potvrđuju zajedno ili odbacuju zajedno. U PostgreSQL-u se svaka naredba izvršava u transakcionom kontekstu: ako ne započneš eksplicitnu transakciju, server svaku uspešnu naredbu izvršava kao zasebnu implicitnu transakciju. Režim klijenta koji automatski potvrđuje svaku naredbu često se naziva _autocommit_. Zato dva uzastopna `UPDATE` upita bez `BEGIN` nisu automatski jedna poslovna operacija.

Za prenos novca sa računa A na račun B obe promene moraju uspeti zajedno. Ako se iznos oduzme sa A, a sesija pukne pre nego što ga doda na B, sistem ne sme ostati u tom delimičnom stanju. Transakcija omogućava da nakon svih provera potvrdiš obe promene sa `COMMIT`, ili ih odbaciš sa `ROLLBACK`.

Četiri svojstva transakcija često se nazivaju **ACID**:

| Svojstvo                     | Značenje                                                                                                          | PostgreSQL primer                                                           |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| **Atomicity** (atomarnost)   | Sve operacije u transakciji uspeju kao celina ili se njihove promene odbace.                                      | Zaduženje, odobrenje računa i upis evidencije prenosa potvrđuju se zajedno. |
| **Consistency** (doslednost) | Transakcija čuva definisana pravila integriteta.                                                                  | `CHECK (balance >= 0)` sprečava potvrdu negativnog stanja.                  |
| **Isolation** (izolacija)    | Istovremene transakcije ne smeju da vide nedozvoljena međustanja; nivo izolacije određuje šta mogu da posmatraju. | Druga sesija ne vidi necommitovanu promenu računa.                          |
| **Durability** (trajnost)    | Uspešno potvrđene promene ostaju sačuvane u granicama podešenog modela trajnosti.                                 | WAL i konfiguracija commita omogućavaju oporavak nakon pada.                |

Ograničenja baze pomažu u očuvanju doslednosti, ali sama po sebi ne opisuju svako poslovno pravilo. `CHECK` nad jednim redom može sprečiti negativno stanje; pravilo poput „najmanje jedan dežurni zaposleni mora ostati na dužnosti” obuhvata više redova i traži dodatno pažljivo projektovanje transakcije ili ograničenja.

## 2. `BEGIN`, `COMMIT` i `ROLLBACK`

`BEGIN` započinje eksplicitni transakcioni blok. Sve naredne naredbe na istoj konekciji pripadaju tom bloku dok se ne pozove `COMMIT` ili `ROLLBACK`. `COMMIT` potvrđuje promene, a `ROLLBACK` odbacuje sve promene transakcije. Izlazi i greške aplikacije ne zatvaraju uvek transakciju onako kako očekuješ, pa eksplicitno završavanje transakcije i pravilno zatvaranje konekcije predstavljaju deo pouzdanog koda.

```sql
BEGIN;

UPDATE junior_lab.accounts
SET balance = balance - 25.00
WHERE owner_name = 'Ana'
  AND balance >= 25.00;

UPDATE junior_lab.accounts
SET balance = balance + 25.00
WHERE owner_name = 'Boris';

-- COMMIT potvrđuje promene; ROLLBACK ih odbacuje.
COMMIT;
```

Ovaj kraći primer ilustruje sintaksu, ali nije dovoljan za produkcioni prenos: moraš proveriti da su oba računa pronađena i da je zaduženje zaista uspelo. Za bezbedniji, proverljiv transfer koristi kompletan blok u [SQL vežbi](./sql/02_transactions_and_safe_data_changes.sql), koji zaključava račune i zadužuje, odobrava i evidentira prenos u jednoj transakciji.

Ako bilo koja SQL naredba unutar transakcionog bloka završi greškom, PostgreSQL označava tekuću transakciju kao neuspelu. U tom stanju naredne komande se odbijaju dok ne uradiš `ROLLBACK`, ili `ROLLBACK TO SAVEPOINT` ako je pre greške postavljen savepoint; `COMMIT` nad neuspelim blokom ne sačuva njegove delimične promene. Proveri tekst greške i stanje konekcije pre nego što pokušaš da nastaviš rad.

Nemoj ostavljati transakciju otvorenu dok razmišljaš ili čekaš korisnički unos. Otvorena transakcija može duže držati zaključavanja, blokirati druge pisce i zadržati stare verzije podataka koje PostgreSQL još ne sme da očisti. Pripremi upit, započni transakciju neposredno pre promene, proveri rezultate i završi je što pre.

Trajnost potvrde zavisi i od konfiguracije servera i skladišta. U uobičajenom podrazumevanom PostgreSQL režimu `synchronous_commit = on`, lokalni WAL se ispražnjava pre potvrde commita; isključivanje sinhronog commita može povećati rizik gubitka najskorijih potvrđenih transakcija pri padu. Za ovaj kursni sandbox nemoj menjati globalne postavke kao što su `fsync` ili `synchronous_commit`.

## 3. Bezbedne izmene i poslovni integritet

Čest izvor grešaka je čitanje vrednosti u aplikaciju, računanje nove vrednosti izvan baze, pa kasniji upis apsolutnog broja. Ako dve sesije pročitaju `quantity = 10` i obe izračunaju `9`, dve prodaje mogu ostaviti stanje `9` umesto `8`. Kada poslovno pravilo dozvoljava, izrazi izmenu i njenu preduslovnu proveru u jednom iskazu:

```sql
UPDATE junior_lab.inventory
SET quantity = quantity - 1
WHERE product_id = 42
  AND quantity > 0
RETURNING quantity;
```

Ako iskaz vrati jedan red, stavka je smanjena; ako vrati nula redova, proizvod nije pronađen ili uslov `quantity > 0` nije ispunjen. `RETURNING` daje izmenjenu vrednost bez dodatnog čitanja koje bi moglo pripadati novijem stanju. U aplikaciji obradi oba ishoda eksplicitno — nemoj prikazati uspeh ako update nije pogodio nijedan red.

Izdvojena transakcija nije zamena za ograničenja. Ograničenja kao `PRIMARY KEY`, `UNIQUE`, `FOREIGN KEY`, `NOT NULL` i `CHECK` štite bazu i kada se zapis šalje iz druge aplikacije, `psql`-a ili administrativnog alata. Na primer, `CHECK (balance >= 0)` treba da ostane na tabeli čak i ako aplikacija pre proverava stanje. Poslovna provera aplikacije poboljšava korisničku poruku; constraint štiti bazu od pogrešne ili istovremene izmene.

### Transfer računa kao jedan posao

Transfer obrađuje najmanje tri povezana faktička dejstva: zadužiti izvorni račun, odobriti odredišni račun i dodati red u evidenciju. Ako je evidencija obavezna, ona pripada istoj transakciji; u suprotnom baza može prikazivati novac koji je promenio vlasnika bez zapisa o transferu, ili evidenciju prenosa koji nije promenio saldo.

U [SQL vežbi](./sql/02_transactions_and_safe_data_changes.sql) transfer prvo uzima `FOR UPDATE` zaključavanje nad oba računa, u determinističkom redosledu, a zatim koristi jedan `UPDATE` sa preduslovima i `RETURNING`. Podaci o transferu umeću se samo kada su oba računa pronađena i uslov dovoljnog salda ispunjen. Update i evidencija su u istoj SQL naredbi, pa ako unos evidencije padne zbog constraint-a, PostgreSQL odbacuje i promene stanja.

Transfer primer je namerno **ponovljiv kao radnja, ne kao seed**: svaki put kada uspešno pokreneš njegov blok, prenosi se novi iznos i dodaje se nova stavka evidencije. Blok za transfer ostavlja transakciju otvorenom posle provere rezultata; u istoj sesiji pokreni tačno jedan od blokova `COMMIT` ili `ROLLBACK`. Za probu izaberi `ROLLBACK`, a stvarni transfer potvrdi sa `COMMIT` tek pošto proveriš stanje i evidenciju. Nemoj naslepo ponavljati finansijski ili drugi ne-idempotentan zahtev posle prekida mreže: server je možda već potvrdio transakciju iako klijent nije primio odgovor.

## 4. Nivoi izolacije u PostgreSQL-u

**Izolacija** određuje koji podaci su vidljivi transakciji tokom konkurentnog rada. PostgreSQL podrazumevano koristi `READ COMMITTED`. Izolacija ne znači da sve transakcije rade redom niti da nikada nema čekanja; ona definiše vidljivost snapshot-a, dok zaključavanja i konflikti određuju koje operacije moraju da sačekaju ili budu odbijene.

| Nivo               | Šta transakcija može da vidi                                                                                                        | Važna posledica                                                                                                                                   |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| `READ UNCOMMITTED` | PostgreSQL ovo ponašanje tretira kao `READ COMMITTED`; ne omogućava čitanje necommitovanih promena.                                 | Izbor tog naziva ne daje slabiju izolaciju u PostgreSQL-u.                                                                                        |
| `READ COMMITTED`   | Svaki iskaz dobija snapshot sa promenama koje su commitovane pre početka tog iskaza.                                                | Dva `SELECT` upita u istoj transakciji mogu videti različite vrednosti ako se druga sesija commitovala između njih.                               |
| `REPEATABLE READ`  | Transakcija vidi stabilan snapshot ustanovljen njenim prvim iskazom koji nije kontrola transakcije, uz sopstvene prethodne promene. | Ponovljena čitanja ostaju stabilna; PostgreSQL ne dozvoljava phantom read na ovom nivou, ali su i dalje moguće određene anomalije serijalizacije. |
| `SERIALIZABLE`     | Garantuje rezultat ekvivalentan nekom serijskom redosledu commitovanih transakcija.                                                 | PostgreSQL može prekinuti jednu transakciju sa serialization failure; aplikacija mora ponoviti celu transakciju.                                  |

Trenutni nivo izolacije sesije proveri pomoću `SHOW transaction_isolation;`. Nivo za jednu transakciju možeš izabrati neposredno uz `BEGIN`, kao u vežbi; izaberi ga pre prvog upita koji čita ili menja podatke.

PostgreSQL prihvata `READ UNCOMMITTED` radi SQL kompatibilnosti, ali ga sprovodi kao `READ COMMITTED`; nijedan nivo ne izlaže prljava čitanja. `REPEATABLE READ` koristi snapshot isolation: daje stabilan pogled, ali ne znači da će svaka moguća kombinacija više redova odgovarati nekom serijskom redosledu. Na primer, dva `REPEATABLE READ` procesa koja pročitaju isti uslov i izmene različite redove mogu zajedno prekršiti poslovno pravilo koje nije izraženo constraint-om. `SERIALIZABLE` može otkriti takve konflikte i prekinuti jednu transakciju umesto da potvrdi nebezbedan ishod.

```mermaid
sequenceDiagram
    participant A as Sesija A
    participant DB as PostgreSQL
    participant B as Sesija B
    A->>DB: BEGIN ISOLATION LEVEL READ COMMITTED
    A->>DB: SELECT counter
    DB-->>A: vrednost 0
    B->>DB: UPDATE counter = counter + 1
    B->>DB: COMMIT
    A->>DB: SELECT counter
    DB-->>A: nova vrednost 1
    A->>DB: COMMIT
```

U gornjem toku svaki upit sesije A dobija novi snapshot jer je nivo `READ COMMITTED`. Kada bi A koristila `REPEATABLE READ`, drugi `SELECT` bi zadržao vrednost iz njenog prvog snapshot-a; po završetku transakcije novi upit iz druge transakcije video bi vrednost koju je B potvrdila.

Za manje iznenađenja izaberi nivo izolacije na osnovu pravila koje treba sačuvati, ne na osnovu pretpostavke da je „strožije uvek brže ili jednostavnije”. Viši nivo može dovesti do serialization failure koje aplikacija mora pravilno ponoviti; `SERIALIZABLE` nije besplatna zamena za oblikovanje constraint-a i kratke transakcije.

`BEGIN`, `COMMIT` i `ROLLBACK` su prenosivi koncepti, ali nemoj preslikavati PostgreSQL-ova row-level zaključavanja i isolation semantics direktno na SQLite. SQLite koristi drugačiji model konkurentnog pisanja i ima sopstvene oblike `BEGIN DEFERRED`, `BEGIN IMMEDIATE` i `BEGIN EXCLUSIVE`; konkretno ponašanje proveri u SQLite materijalima umesto da pretpostaviš da PostgreSQL primer važi u oba sistema.

## 5. Vežba: snapshot-i kroz dve sesije

Vežba koristi tabelu `junior_lab.isolation_demo`, koja sadrži jedan brojač. SQL fajl je priprema samo jednom i početni red dodaje pomoću `ON CONFLICT DO NOTHING`, tako da ponovnim pokretanjem ne vraća tvoje stanje na nulu.

### `READ COMMITTED`

1. U obe sesije poveži se na `junior_learning` i proveri `current_database()`. U **Sesiji A** pokreni blok „A — započni READ COMMITTED i pročitaj brojač”; zadrži transakciju otvorenom.
2. Dok A čeka, u **Sesiji B** pokreni blok „B — promeni brojač i potvrdi”. B uvećava brojač za jedan i odmah potvrđuje svoju transakciju.
3. Vrati se u A i pokreni blok „A — pročitaj ponovo i završi”. Novi `SELECT` treba da vidi uvećanu vrednost, jer je to novi iskaz `READ COMMITTED` transakcije.

### `REPEATABLE READ`

1. Pokreni u A blok „A — započni REPEATABLE READ i pročitaj brojač”.
2. Pokreni ponovo blok za izmenu u B i potvrdi je.
3. Ponovi `SELECT` u A pomoću bloka „A — snapshot REPEATABLE READ”. A treba da vidi svoju ranije pročitanu vrednost, iako je B commitovala novu.
4. Završi A sa `COMMIT`, a zatim izvrši običan `SELECT`; nova transakcija će videti trenutno potvrđeno stanje.

Ako sesija A slučajno zatvori konekciju ili klijent automatski vrati transakciju, A više nema stari snapshot i demonstracija ne važi. Za pouzdan rezultat koristi dva odvojena `psql` terminala ili proveri da svako pokretanje SQLTools koristi isti `pg_backend_pid()` u okviru jedne sesije.

## 6. Zaključavanja, čekanje i deadlock

**Zaključavanje reda** je mehanizam koji koordinira izmene istog reda između konkurentnih transakcija. `SELECT ... FOR UPDATE` zaključava redove koje vrati i sprečava drugu transakciju da ih istovremeno izmeni ili obriše dok se tekuća transakcija ne završi. Običan `SELECT` uglavnom može čitati raniju commitovanu verziju reda i ne čeka na takvo row-level zaključavanje; DDL i jači table-level lock-ovi imaju drugačije posledice.

Ako više transakcija menja iste redove, obrađuj ih u doslednom redosledu, na primer po primarnom ključu, i zadrži transakciju kratkom. **Deadlock** nastaje kada se transakcije međusobno čekaju u krugu — A drži zaključavanje koje čeka B, a B drži zaključavanje koje čeka A. PostgreSQL detektuje deadlock i prekida jednu transakciju, ali ne garantuje koja će biti izabrana kao žrtva.

Kad dobiješ lock timeout, deadlock ili serialization failure, aplikacija mora prepoznati konkretan SQLSTATE i primeniti promišljen postupak. Kod `40001` (_serialization_failure_) ponovi celu logičku transakciju na novom snapshot-u; kod `40P01` (_deadlock_detected_) prvo potvrdi da je operacija bezbedna za ponavljanje. Nemoj uhvatiti bilo koju grešku i ponoviti samo poslednji `UPDATE`: ranija čitanja i odluke mogu biti zasnovane na zastarelom stanju.

## 7. Savepoint-i i delimični rollback

**Savepoint** je tačka unutar postojeće transakcije kojoj možeš da se vratiš bez odbacivanja svih ranijih izmena. `ROLLBACK TO SAVEPOINT` odbacuje promene napravljene posle te tačke, ali transakcija ostaje otvorena; `RELEASE SAVEPOINT` uklanja ime tačke i ne potvrđuje transakciju. Tek `COMMIT` potvrđuje promene preostale u celom transakcionom bloku.

Blok savepoint-a u SQL vežbi prvo promeni vrednost, postavi savepoint, napravi dodatnu probnu promenu, vrati se do savepoint-a, proveri da je prva izmena još vidljiva i na kraju odbaci celu transakciju. Takav redosled pokazuje razliku između unutrašnje tačke oporavka i kraja transakcije. Savepoint-i su korisni kada aplikacija očekuje ograničenu grešku u delu posla, ali ih nemoj koristiti da prikriješ nepoznate greške ili da nastaviš posle stanja koje više ne možeš da protumačiš.

## 8. Ponašanje retry-ja i idempotentnost

**Idempotentna operacija** daje isti konačni rezultat kada se isti zahtev bezbedno ponovi, umesto da svaki pokušaj još jednom primeni efekat. `INSERT ... ON CONFLICT DO NOTHING` često čini seed podatke ponovljivim; transfer od 25.00, s druge strane, nije idempotentan jer svaki uspešan pokušaj prenosi dodatnih 25.00.

Ako klijent izgubi vezu dok čeka odgovor na `COMMIT`, klijent možda ne zna da li je server commit već završio. Ponovni pokušaj može duplirati operaciju. Produkcione aplikacije za takve zahteve obično koriste jedinstven identifikator zahteva, čuvan uz rezultat operacije, da bi retry prepoznao već obrađeni zahtev. Ovaj modul objašnjava zašto je to važno; puna idempotency-key implementacija zavиси od API-ја aplikacije i nalazi se van opsega ove sandbox vežbe.

## 9. Veza sa SQLAlchemy 2.0

SQLAlchemy `Session` grupiše ORM upite i izmene u transakcioni kontekst, ali samu ACID semantiku i izolaciju sprovodi PostgreSQL. Čest SQLAlchemy 2.x obrazac je `with SessionLocal.begin() as session:`: pri normalnom izlasku iz bloka transakcija se potvrdi, a ako se izuzetak propagira iz bloka, radi se rollback i sesija se zatvara. To ne može vratiti spoljni efekat kao što je već poslata e-pošta ili HTTP zahtev; spoljne akcije treba orkestrirati odvojeno od DB transakcije.

Za izmenu računa ORM kod može prvo učitati potrebne redove u predvidljivom redosledu i dodati `with_for_update()` na SQLAlchemy `select()` izraz, pa unutar iste kratke transakcije proveriti saldo, promeniti objekte i dodati red evidencije. PostgreSQL constraint-i ostaju poslednja zaštita i kada ORM već radi poslovne provere; nemoj uklanjati `CHECK`, `UNIQUE` ili strani ključ zato što postoji Python `if`.

## Vežba

1. Pokreni setup i proveri da si na `junior_learning`; pregledaj stanje Ane i Borisa.
2. Pokreni blok za transfer, proveri oba salda i evidenciju, pa u istoj sesiji pokreni `ROLLBACK` blok. Potvrdi da su se vratili na početno stanje.
3. Izvrši transfer ponovo i pokreni `COMMIT` blok; proveri da se zbir njihovih salda nije promenio i da je nastao tačno jedan novi red u `account_transfers`.
4. Namerno zameni iznos u CTE-u vrednošću većom od Aninog salda. Transfer treba da vrati nula redova i ne promeni nijedan saldo; nakon te provere možeš vratiti transakciju ili je završiti bez izmene.
5. Izvedi `READ COMMITTED` i `REPEATABLE READ` eksperimente kroz dve sesije i svojim rečima objasni u kom trenutku svaka sesija dobija snapshot.
6. Pokreni savepoint blok i objasni koje izmene prežive `ROLLBACK TO SAVEPOINT`, a koje na kraju odbaci `ROLLBACK`.

## Šta treba temeljno razumeti

Temeljno savladaj granice i ishod transakcije, razliku između jednog atomarnog iskaza i više iskaza obuhvaćenih jednim `BEGIN`/`COMMIT`, kao i činjenicu da se `READ COMMITTED` snapshot obnavlja za svaki iskaz. Nauči da proveriš koliko redova je promenjeno i da koristiš constraint-e kao zaštitu integriteta. Praktično razumi `FOR UPDATE`, savepoint-e i SQLSTATE za retry; nije potrebno memorisati svaki interni lock mode da bi bezbedno koristio uobičajene transakcije.

## Zvanični izvori

- [PostgreSQL 19 — Transactions](https://www.postgresql.org/docs/19/tutorial-transactions.html)
- [PostgreSQL 19 — Transaction Isolation](https://www.postgresql.org/docs/19/transaction-iso.html)
- [PostgreSQL 19 — Explicit Locking](https://www.postgresql.org/docs/19/explicit-locking.html)
- [PostgreSQL 19 — `BEGIN`](https://www.postgresql.org/docs/19/sql-begin.html)
- [PostgreSQL 19 — `SAVEPOINT`](https://www.postgresql.org/docs/19/sql-savepoint.html)
- [PostgreSQL 19 — `ROLLBACK TO SAVEPOINT`](https://www.postgresql.org/docs/19/sql-rollback-to.html)
