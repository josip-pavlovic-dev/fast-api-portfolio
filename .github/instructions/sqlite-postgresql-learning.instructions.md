---
applyTo: "fast-api-course-my-work/**"
---

# Uputstva za SQLite, PostgreSQL i SQLAlchemy materijale

## Pre početka rada

- Pročitaj `README.md` kursa i odgovarajuće oblasti pre pisanja ili menjanja teorije, SQL-a ili Python vežbi. Koristi `plan_ucenja/README.md`, `plan_ucenja/sta_je_vazno.md` i najnoviji plan/status za napredak; ne zaključuj da je oblast završena samo na osnovu starijeg dnevnog zapisa.
- Radi postepeno: obrađuj jednu lekciju ili jasno ograničenu etapu po zahtevu. Ne generiši celu oblast odjednom. PostgreSQL teme uvodi uz odgovarajuću SQLite temu i objasni razlike konkretno, bez odlaganja svih PostgreSQL vežbi do kraja SQLite kursa.
- Zadrži postojeća imena foldera i fajlova, uključujući istorijsko pisanje `retriving` u putanjama.
- Pri radu sa putanjama ispiši `fast-api-course-my-work/` samo jednom: izbegni grešku poput `fast-api-course-my-work/fast-api-course-my-work/...`. Pre primene izmene proveri ciljnu putanju u odnosu na root repozitorijuma. Ako uređivač prijavi `ENOENT` ili samo delimično primeni patch, proveri koje izmene su već sačuvane i nastavi samo sa nedostajućim delom umesto da ponovo generišeš ili prepisuješ sve.

## Mapa materijala i baza

- `sqlite_for_beginners/` sadrži SQLite kurs. Stari deo oblasti 00–06 uči se na Chinook-u; oblasti 07–13 pripadaju ažuriranom kursu, gde je Brightwater primarna, a Chinook sekundarna baza.
- U SQLite vežbama, oblasti 02 i 04–06 koriste Chinook; oblast 03 za izmene strukture i podataka radi u izolovanoj probnoj ili memorijskoj bazi. SQL skripte su pod `sqlite_for_beginners/playground/sql/`; SQLAlchemy primeri su razdvojeni u `sqlalchemy_chinook/` i `sqlalchemy_brightwater/`.
- `postgresql_for_beginners/` sadrži PostgreSQL parove lekcija i baze Chinook/Brightwater. SQL skripte su u `postgresql_for_beginners/sql/`, a ORM vežbe za Chinook u `sqlalchemy_postgresql_chinook/`. Za tačan sadržaj i redosled uvek proveri README konkretne oblasti.
- `sql_fundamentals_sqlite_to_postgresql/` služi za poređenje prenosivog SQL-a i razlika između dijalekata.
- Teorija i dnevna pitanja/odgovori nalaze se u odgovarajućim `pitanja_i_odgovori/` folderima. Kada je korisnik odredio Q&A fajl, dopiši odgovor u taj fajl; u chatu sažmi rezultat. Ne pravi novi Q&A fajl ako postojeći odgovarajući fajl nije jasan.

## Način objašnjavanja

- Piši detaljno i jasno, na srpskoj latinici. Definiši nov pojam kada se prvi put pojavi, objasni uzrok i posledicu, a zatim pokaži proverljive SQL/Python primere i važne rubne slučajeve. Prozne pasuse piši kao smislene, razvijene pasuse u jednoj liniji izvornog Markdown-a; nemoj prelamati svaku rečenicu u poseban red.
- Koristi Mermaid dijagrame kada pomažu da se objasne tok, poređenje ili relacija. Ne ponavljaj detaljno temu koja je namenjena kasnijoj lekciji; poveži je kratko i uputi na tu lekciju.
- Istakni šta treba temeljno savladati kao prenosivi SQL, a koje SQLite specifičnosti treba razumeti praktično bez nepotrebnog ulaženja u interne detalje. Kada je korisno, uporedi PostgreSQL sintaksu, tipove, NULL ponašanje, kolacije ili alate.
- Završi teorijsku lekciju odeljkom koji povezuje temu sa SQLAlchemy 2.0. Koristi primere prilagođene postojećim ORM modelima i API-ju u repozitorijumu.

## Bezbednost baza i izvršavanje vežbi

- Originalne SQLite baze `sqlite_for_beginners/chinook/chinook.db` i Brightwater baza iz kursnih resursa su referentne: ne menjaj ih. Za vežbe koristi odgovarajuće kopije pod `playground/databases/` ili zasebnu probnu/memorijsku bazu prema uputstvu lekcije.
- PostgreSQL Chinook primeri koriste bazu `chinook_postgresql_practice` na klasteru PostgreSQL 19, port `5433`; navedi port pri povezivanju da se ne bi slučajno koristio klaster na `5432`. `psql` je klijentski alat, odvojen od PostgreSQL servera.
- PostgreSQL Chinook kolone su u `snake_case` obliku, na primer `album_id` i `invoice_date`. Proveri stvarnu šemu i ORM modele umesto da prenosiš SQLite nazive poput `AlbumId`.
- SQLAlchemy vežbe za PostgreSQL pokreći iz korena repozitorijuma sa `.venv/bin/python` i `PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners`. Koristi postojeći `SessionLocal`; nemoj pozivati `Base.metadata.create_all()` nad kursnom bazom. Sesije za Chinook primere su read-only.
- SQL vežbe organizuj po oblasti i lekciji, koristi postojeći `-- @block` obrazac i zadrži korisne komentare. U README-ju navedi da se pojedinačni SQL pokreće sa **Run Selected Query**; ako CodeLens pokreće ceo aktivni blok, prati postojeće uputstvo o privremenom uklanjanju komentara osim `-- @block`.
- Izvrši nove ili promenjene primere nad odgovarajućom lokalnom bazom kada je dostupna. Za Python koristi `.venv`; proveri tipove i sintaksu alatima koji su već dostupni i nemoj instalirati novi alat bez potrebe.
