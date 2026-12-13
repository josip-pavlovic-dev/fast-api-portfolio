---
applyTo: "fast-api-course-my-work/**"
---

# Uputstva za SQLite, PostgreSQL i SQLAlchemy materijale

## Pre početka rada

- Pre pisanja ili menjanja kursnog materijala pročitaj README kursa i README odgovarajuće postojeće oblasti. README nije obavezan u svakom SQL, ORM ili playground podfolderu; u tim slučajevima koristi README oblasti, osim ako zadatak izričito zahteva zasebna uputstva. Planove u [plan_ucenja/](../../fast-api-course-my-work/sqlite_for_beginners/plan_ucenja/) koristi kao aktuelni redosled učenja za oba kursa: PostgreSQL je glavni tok, a SQLite se obrađuje paralelno kao dopuna i poređenje; plan ne menja pravilo da su PostgreSQL kursni materijali završeni.

- Ako README nedostaje u postojećoj oblasti koju zadatak obuhvata, napravi smislen README kao deo tog zadatka na osnovu postojeće strukture i sadržaja; nemoj zaustaviti rad samo zato što README nedostaje. Ne kreiraj README ili novu oblast za direktorijum koji ne postoji i nije obuhvaćen zahtevom. Pravilo da se rad nastavi važi samo za nedostajući README. Ako zahtev ili ova uputstva zahtevaju korišćenje plana učenja za postojeću SQLite oblast, a plan nedostaje, stani i pitaj korisnika kako da postupi; ako nije jasno da li je plan potreban za zadatak, pitaj korisnika umesto da nagađaš.

- Radi postepeno: obrađuj jednu SQLite lekciju ili jasno ograničenu etapu po zahtevu. PostgreSQL kursni materijal je završen završnom lekcijom [13/03 — Sledeći koraci](../../fast-api-course-my-work/postgresql_for_beginners/13_capstone_and_wrap_up_UPDATED/03_postgresql_next_steps.md); nemoj nastavljati izradu PostgreSQL lekcija ili pratećih kursnih SQL/CLI/SQLAlchemy vežbi. Održavaj i dopunjavaj [Junior](../../fast-api-course-my-work/postgresql_for_beginners/00_intro/postgresql_cheatsheet_junior.md) i [Senior PostgreSQL cheatsheet-ove](../../fast-api-course-my-work/postgresql_for_beginners/00_intro/postgresql_cheatsheet_senior.md) kao šire referentne izvore, uključujući proverene teme izvan kursa. Buduća pitanja o PostgreSQL kursu obrađuj kao Q&A prema pravilu ispod, osim ako korisnik izričito ne promeni ovaj dogovor.

- Izričit postkursni izuzetak: samostalne Junior i Senior putanje pripadaju folderu [post_course_learning/](../../fast-api-course-my-work/postgresql_for_beginners/post_course_learning/); one nisu nove lekcije završenog kursa. Njihove SQL vežbe koriste isključivo odvojene baze `junior_learning` i `senior_learning` u PostgreSQL 19 klasteru na portu `5433`, nikada kursne baze.

- Zadrži postojeća imena foldera i fajlova, uključujući istorijsko pisanje `retriving` u putanjama.

- Pri radu sa putanjama ispiši `fast-api-course-my-work/` samo jednom: izbegni grešku poput `fast-api-course-my-work/fast-api-course-my-work/...`. Pre primene izmene proveri ciljnu putanju u odnosu na root repozitorijuma. Ako uređivač prijavi `ENOENT` ili samo delimično primeni patch, proveri koje izmene su već sačuvane i nastavi samo sa nedostajućim delom umesto da ponovo generišeš ili prepisuješ sve.

## Mapa materijala i baza

- [sqlite_for_beginners/](../../fast-api-course-my-work/sqlite_for_beginners/) sadrži SQLite kurs. U starom delu `oblasti 00–06` bazu biraj prema mapi konkretnih oblasti ispod; ne pretpostavljaj da ceo taj opseg koristi istu bazu. `Oblasti 07–13` pripadaju ažuriranom delu kursa, gde je radna kopija [Brightwater baze](../../fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db) primarna, a radna kopija [Chinook baze](../../fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db) sekundarna.

- U SQLite vežbama, `oblasti 02` i `04–06` koriste radnu kopiju [Chinook baze](../../fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db). Oblast 03 je poseban slučaj: kanonska baza je [sqlite_playground.db](../../fast-api-course-my-work/playground/sqlite3/sqlite_playground.db), namerno smeštena izvan `sqlite_for_beginners/`; putanja do nje nije putanja do SQL skripti. Pri izvršavanju skripti prati [README oblasti 03](../../fast-api-course-my-work/sqlite_for_beginners/03_creating_database_tables_updating_data_deleting_records/README.md), koji preporučuje novu `:memory:` bazu za svaku skriptu ili praznu sandbox bazu u SQLTools-u. Nikada ne koristi kopije iz `sqlite_for_beginners/playground/databases/` za oblast 03. SQL skripte su pod [sqlite_for_beginners/playground/sql/](../../fast-api-course-my-work/sqlite_for_beginners/playground/sql/); SQLAlchemy primeri postoje samo u [sqlalchemy_chinook/](../../fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_chinook/) i [sqlalchemy_brightwater/](../../fast-api-course-my-work/sqlite_for_beginners/sqlalchemy_brightwater/). Za svaku lekciju proveri README odgovarajuće oblasti i koristi njene instrukcije za konkretnu bazu i način rada.

- [postgresql_for_beginners/](../../fast-api-course-my-work/postgresql_for_beginners/) sadrži PostgreSQL parove lekcija i baze [Chinook](../../fast-api-course-my-work/postgresql_for_beginners/chinook/README.md) i [Brightwater](../../fast-api-course-my-work/postgresql_for_beginners/brightwater/README.md). SQL skripte su u [postgresql_for_beginners/sql/](../../fast-api-course-my-work/postgresql_for_beginners/sql/), ORM vežbe za Chinook su u [sqlalchemy_postgresql_chinook/](../../fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook), a Brightwater paket u [sqlalchemy_postgresql_brightwater/](../../fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater) pokriva oblast 07, prvih osam lekcija oblasti 08 i njen završni projekat, kao i svih deset lekcija oblasti 09, uključujući završni projekat analize prodaje. Za tačan sadržaj i redosled uvek proveri README konkretne oblasti i koristi odgovarajuće baze navedene u njemu.

- [sql_fundamentals_sqlite_to_postgresql/](../../fast-api-course-my-work/sql_fundamentals_sqlite_to_postgresql/) služi za poređenje prenosivog SQL-a i razlika između dijalekata.

## Formiranje Q&A fajlova

- Q&A organizuj po danu učenja, **ne po pojedinačnom pitanju ili temi**: jedan dnevni fajl sadrži više numerisanih parova pitanja i odgovora iz tog dana. Nemoj praviti novi fajl kao što su `psql_conninfo_vscode_terminal.md` ili `provera_odgovora_*.md` kada postoji odgovarajući dnevni fajl.

- **PostgreSQL:** pitanja o završenom kursu beleži u [pitanja_i_odgovori_postgresql/](../../fast-api-course-my-work/postgresql_for_beginners/pitanja_i_odgovori_postgresql), u dnevni fajl koji je korisnik naveo ili koji je trenutno otvoren u aktivnom editoru, na primer `dan_01.md`. Ako korisnik navede tačnu putanju, koristi nju i dodaj novi par na kraj postojećeg sadržaja; ne otvaraj poseban fajl za novu temu. Novi dnevni fajl, po obrascu `dan_NN.md`, napravi samo kada korisnik izričito započne novi dan ili zatraži novu datoteku. Ako nijedno od toga ne važi ili nije jasno koji je aktivni dan ili odredišni fajl, pitaj korisnika umesto da nagađaš ili praviš tematski fajl.

- **SQLite:** nastavi Q&A u [pitanja_i_odgovori/](../../fast-api-course-my-work/sqlite_for_beginners/pitanja_i_odgovori) koristeći postojeće dnevne nazive kao što su `dan_01_intro.md` i `dan_02_intro.md`. Ako korisnik navede tačnu putanju, koristi je. Ako je ne navede, dopuni fajl samo kada se u Q&A folderu odgovarajuće oblasti nalazi tačno jedan odgovarajući dnevni fajl; ako ih ima više ili nijedan, pitaj za putanju i nemoj praviti novi fajl zbog nejasnoće.

- **Struktura dnevnog fajla:** uskladi je sa postojećim SQLite Q&A primerima: jedan H1 naslov za dan, zatim po jedan `## Pitanje N` i `## Odgovor N` za svaki par, razdvojeni horizontalnim pravilom. Ispod pitanja sačuvaj korisnikovu poruku doslovno i celovito; više povezanih podpitanja iz iste poruke ostaju zajedno u tom pitanju, a jasno nepovezana pitanja iz jedne poruke postaju uzastopni parovi u istom fajlu i zadržavaju izvorni redosled. Ispod odgovora napiši detaljan odgovor na srpskoj latinici, po potrebi sa `###` podnaslovima, proverljivim primerima, korisnim Mermaid dijagramima i izvorima.

```markdown
# Pitanja i odgovori — Dan 01: Uvod u PostgreSQL

## Pitanje 1

<doslovan tekst korisnikovog pitanja ili zahteva>

---

## Odgovor 1

<detaljan odgovor>

---

## Pitanje 2

<sledeće pitanje istog dana>

---

## Odgovor 2

<detaljan odgovor>
```

- **Numerisanje i spajanje:** pre dopune proveri postojeće parove i nastavi od najvećeg broja; `Pitanje N` i `Odgovor N` uvek se poklapaju. Ne resetuj brojeve zbog nove teme. Ako korisnik zatraži spajanje Q&A fajlova, prenesi sadržaj u navedeni dnevni fajl, sačuvaj postojeće odgovore, ukloni dupliranje i numeriši parove dosledno; ne briši izvorne fajlove osim ako korisnik to izričito zatraži.

- Pitanja koja sadrže tajne ili osetljive lične podatke rediguj pre zapisivanja. Ako korisnik izričito kaže da pitanje nije za Q&A evidenciju, nemoj ga upisivati. Putanje do Q&A fajlova proveri u odnosu na root repozitorijuma. U chatu prikaži samo kratak sažetak onoga što je dodato ili spojeno, bez ponavljanja celog odgovora.

## Rečnik termina za PostgreSQL oblasti

- Na zahtev korisnika održavaj poseban `recnik_termina.md` u korenu svake PostgreSQL oblasti; ovo je dopunsko sredstvo za učenje, ne nova lekcija niti SQL/CLI/SQLAlchemy vežba. Ovaj rečnik je predviđen samo za PostgreSQL oblasti; nemoj automatski uvoditi isti fajl u SQLite oblasti.
- U rečnik dodaj odeljak po završenoj lekciji i uvrsti stručne termine iz te lekcije koji bi mogli biti novi ili nejasni. Predstavi ih kao predloge za proveru, jer asistent ne može sam znati šta je korisniku lično poznato; korisnik može označiti poznate termine ili zatražiti dopunu. Definicije piši na srpskoj latinici, jasno i u kontekstu lekcije; dodaj kratak primer kada pomaže razumevanju.
- Počni u oblasti [00_intro/](../../fast-api-course-my-work/postgresql_for_beginners/00_intro/) rečnikom zasnovanim na lekciji 01. Kada korisnik završi oblast i pređe u sledeću, napravi zaseban početni `recnik_termina.md` u folderu nove oblasti; nemoj unapred kreirati rečnike za oblasti koje još nisu započete.
- Dodaj ili održavaj vezu ka rečniku u README-ju odgovarajuće oblasti. Ne ponavljaj već definisan termin bez potrebe; ako se ponovo pojavi sa novim značenjem ili važnom nijansom, dodaj kratku dopunu ili vezu na raniji unos.

## Način objašnjavanja

- Tekst u nastavnim fajlovima — teorijskim lekcijama, Q&A odgovorima i drugim materijalima — piši detaljno i jasno na srpskoj latinici. Definiši nov pojam kada se prvi put pojavi, objasni uzrok i posledicu, a zatim pokaži proverljive SQL/Python primere i važne rubne slučajeve. Prozne pasuse piši kao smislene, razvijene pasuse u jednoj liniji izvornog Markdown-a; nemoj prelamati svaku rečenicu u poseban red.
- Koristi Mermaid dijagrame kada pomažu da se objasne tok, poređenje ili relacija. Ne ponavljaj detaljno temu koja je namenjena kasnijoj lekciji; poveži je kratko i uputi na tu lekciju.
- Istakni šta treba temeljno savladati kao prenosivi SQL, a koje SQLite specifičnosti treba razumeti praktično bez nepotrebnog ulaženja u interne detalje. Kada je korisno, uporedi PostgreSQL sintaksu, tipove, NULL ponašanje, kolacije ili alate.
- Završi teorijsku lekciju odeljkom koji povezuje temu sa SQLAlchemy 2.0. Postojeće ORM modele i API u repozitorijumu koristi isključivo kao read-only reference; relevantne primere kopiraj u odgovarajući kursni folder i prilagodi ih tamo, bez menjanja originalnih aplikacionih fajlova.

## Bezbednost baza i izvršavanje vežbi

- Izvorne SQLite baze iz kursnih resursa — [Chinook (`chinook.db`)](../../fast-api-course-my-work/sqlite_for_beginners/chinook/chinook.db) i [Brightwater (`brightwater.db`)](../../fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db) — služe kao neizmenljive reference: nemoj ih menjati. Datoteke pod [playground/databases/](../../fast-api-course-my-work/sqlite_for_beginners/playground/databases/) su radne kopije za vežbe, među njima `chinook_practice.db` i `brightwater_practice.db`; koristi odgovarajuću kopiju za konkretnu oblast. Za oblast 03 primeni kanonsko pravilo iz mape materijala iznad. Uvek proveri da li koristiš ispravnu bazu pre izvršavanja SQL/Python primera.
- PostgreSQL Chinook baza je serverska baza `chinook_postgresql_practice` u klasteru PostgreSQL 19 na portu `5433`, a ne `.db` fajl u repozitorijumu. U [fast-api-course-my-work/postgresql_for_beginners/](../../fast-api-course-my-work/postgresql_for_beginners/), folder [chinook/](../../fast-api-course-my-work/postgresql_for_beginners/chinook/) sadrži šemu i uvoznik, [sqlalchemy_postgresql_chinook/db/](../../fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/db/) Python kod za konekciju i sesije, a [sqlalchemy_postgresql_chinook/playground/](../../fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_chinook/playground/) izvršne Python vežbe. PostgreSQL upravlja fizičkim fajlovima baze u svom direktorijumu podataka; ne traži ih u navedenim folderima niti ih ručno menjaj. Navedi port pri povezivanju da se ne bi slučajno koristio klaster na `5432`. `psql` je klijentski alat, odvojen od PostgreSQL servera. Pre upotrebe verzijski specifične sintakse ili funkcije proveri verziju servera pomoću `SELECT version()` i potvrdi da je podržana. Verzija servera dobijena pomoću `SELECT version()` ima prednost nad verzijom navedenom u ovim uputstvima; ako se razlikuje, obavesti korisnika i prilagodi sintaksu stvarnoj verziji. Ako server na portu `5433` nije dostupan ili ne podržava potrebnu sintaksu, ne izvršavaj primer; navedi ograničenje i ponudi prenosivu alternativu ili pitaj korisnika kako da postupi. Uvek proveri README konkretne oblasti za dodatna uputstva o povezivanju i korišćenju baze.
- PostgreSQL Chinook kolone su u `snake_case` obliku, na primer `album_id` i `invoice_date`. Proveri stvarnu šemu i ORM modele umesto da prenosiš SQLite nazive poput `AlbumId`.
- SQLAlchemy vežbe za PostgreSQL pokreći iz korena repozitorijuma sa `.venv/bin/python` i `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners`. Koristi `SessionLocal` iz odgovarajućeg paketa; nemoj pozivati `Base.metadata.create_all()` nad postojećom kursnom bazom. Sesije za PostgreSQL Chinook i Brightwater primere su read-only.
- SQL vežbe organizuj po oblasti i lekciji, koristi postojeći `-- @block` obrazac i zadrži korisne komentare. U README-ju navedi da se pojedinačni SQL pokreće sa **Run Selected Query**; ako CodeLens pokreće ceo aktivni blok, prati postojeće uputstvo o privremenom uklanjanju komentara osim `-- @block`.
- Za SQL/Python primere ciljano pokreni samo nove ili promenjene primere nad odgovarajućom lokalnom bazom kada je dostupna; pre izvršavanja potvrdi da je izabrana odgovarajuća baza. Ne pokreći neizmenjene primere ili celu oblast bez potrebe. Ako baza ili potreban alat nije dostupan, jasno navedi ograničenje i uradi najmanju preostalu odgovarajuću proveru. Za promenjene Python primere koristi `.venv` i proveri tipove i sintaksu dostupnim alatima; nemoj instalirati novi alat bez potrebe.
