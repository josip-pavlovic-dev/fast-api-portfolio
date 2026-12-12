# 10 — Čišćenje i normalizacija podataka u PostgreSQL-u

Ova lekcija je PostgreSQL par SQLite lekcije [12/10 — Data cleaning](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md). Koristi isti kursni [CSV fajl](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/new_signups.csv) i njegov [transkript](../../sqlite_for_beginners/transcripts/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning_transcript.txt), ali pokazuje šta se menja kada je baza PostgreSQL server, a ne SQLite datoteka.

## Ciljevi lekcije

- Razlikovati sirovi ulaz, normalizovane vrednosti, validaciju, deduplikaciju i red spreman za učitavanje.
- Uvesti CSV preko PostgreSQL `\copy` u privremenu staging tabelu i profilisati ulaz pre čišćenja.
- Sačuvati originalne vrednosti dok se očišćene vrednosti i statusi računaju odvojeno.
- Koristiti PostgreSQL `btrim`, `lower`, `upper`, `initcap`, `regexp_replace`, regex operator i `pg_input_is_valid`.
- Obeležiti, a ne nepažljivo obrisati duplikate pomoću `ROW_NUMBER()`.
- Uporediti email adrese sa postojećim Brightwater kupcima bez pretpostavke da PostgreSQL može običnim SQL-om da spoji dve baze.
- Izraditi pregled redova `READY` bez upisivanja u trajnu Brightwater ili `sql_learning` tabelu.
- Ponoviti isti SQL pipeline kroz `psql` i SQLAlchemy 2.0 uz proveru servera, baze, porta i read-only režima.

## 1. Bezbedan cilj i granica PostgreSQL baze

**Staging tabela** je privremena ili izdvojena radna tabela u kojoj se ulazni redovi čuvaju dok se proveravaju. U ovoj vežbi sirovi CSV i svi međurezultati postoje samo u `TEMP` tabelama baze `sql_learning` na portu `5433`; Brightwater se čita u eksplicitnoj `READ ONLY` transakciji, a scratch transakcija se na kraju poništava. Nijedan primer ne izvršava `INSERT`, `UPDATE` ili `DELETE` nad trajnim `customers` tabelama.

PostgreSQL konekcija je povezana sa jednom izabranom bazom. `brightwater_postgresql_practice.public.customers` nije način da upit iz `sql_learning` dohvati Brightwater: `public` imenuje šemu unutar tekuće baze, a ne drugu bazu. CLI i Python primer zato prvo izdvoje samo normalizovane email vrednosti iz Brightwater-a u read-only sesiji, a zatim ih prenesu u privremenu tabelu u `sql_learning`. To je prenos između dve odvojene konekcije, a ne međubazni `JOIN`.

```mermaid
flowchart LR
    CSV["new_signups.csv"] -->|psql \copy / Python csv| RAW["sql_learning: TEMP sirovi staging"]
    BR["Brightwater: read-only SELECT"] --> SNAP["email snapshot u klijentu"]
    SNAP --> EXT["sql_learning: TEMP email referenca"]
    RAW --> CLEAN["normalizacija i validacija"]
    EXT --> CLEAN
    CLEAN --> DEDUPE["rank duplikata i load status"]
    DEDUPE --> PREVIEW["TEMP READY pregled"]
    PREVIEW --> ROLLBACK["ROLLBACK; nema trajnog upisa"]
```

Za manji kursni fajl preneti email snapshot može da stane u jednu psql promenljivu, što je prikazano u CLI vežbi. Velik produkcioni skup ne treba neograničeno pakovati u promenljivu ili aplikacionu memoriju; za veće tokove koristi odobren ETL/staging mehanizam ili administrativno podešen `postgres_fdw`. Ova vežba ne instalira ekstenziju i ne menja konfiguraciju klastera.

## 2. Uvoz i sirovi staging

`COPY` je SQL komanda koju izvršava PostgreSQL server; kada čita fajl, putanja mora biti dostupna serverskom procesu i server role mora imati odgovarajuće privilegije. `\copy` je `psql` meta-komanda koja čita lokalni fajl na računaru gde radi klijent i šalje redove serveru, pa je pogodna za kursni CSV. `\copy` nije SQL i ne može se izvršiti kroz SQLAlchemy `Session.execute()` ili SQLTools.

CLI skripta koristi `\copy ... WITH (FORMAT csv, HEADER MATCH, ENCODING 'UTF8')`. `HEADER MATCH` zahteva da imena CSV zaglavlja odgovaraju navedenoj listi kolona. Kolona `source_row_number` dobija se iz PostgreSQL `IDENTITY` kolone i nije deo CSV-a. Ona beleži redosled u ovom učitavanju, ali nije poslovni identifikator i ne treba je koristiti kao trajni ključ.

Sirove vrednosti se čuvaju bez `UPDATE`-ovanja. Očišćena tabela sadrži, na primer, i `email_raw` i `email_clean`; time možeš da objasniš kako je dobijen rezultat i da ponoviš pravilo bez gubitka originalnog ulaza. U dugotrajnom produkcionom staging-u dodali bi se najmanje `import_id`, ime i hash izvornog fajla, broj reda u fajlu, vreme importa, status i razlog odbijanja.

Profilisanje je merenje stanja ulaza pre transformacije. `COUNT(*) FILTER (WHERE ...)` broji uslovne kategorije u jednom upitu, a `NULLIF(btrim(value), '')` razdvaja vrednost koja sadrži samo razmake od stvarnog podatka:

```sql
SELECT
    count(*) AS raw_rows,
    count(*) FILTER (
        WHERE NULLIF(btrim(first_name), '') IS NULL
    ) AS first_name_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(email), '') IS NULL
    ) AS email_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(phone), '') IS NULL
    ) AS phone_blank
FROM lesson_12_10_raw_signups;
```

`btrim(text)` bez drugog argumenta uklanja obične razmake sa početka i kraja; ne treba ga predstavljati kao univerzalno uklanjanje svih Unicode whitespace znakova. Ako izvor može da sadrži tabove, prelome reda ili neprelomive razmake, pravilo čišćenja mora to izričito da obradi i da bude testirano na konkretnom ulazu. `NULL`, prazan string i string sastavljen od razmaka jesu različita stanja, čak i kada poslovna provera odluči da ih sve označi kao nedostajuće.

## 3. Kursni CSV i očekivani nalazi

`new_signups.csv` ima 14 redova podataka i kolone `first_name`, `last_name`, `email`, `phone`, `state` i `signed_up_on`. Ulaz prikazuje dodatne razmake, neujednačena velika i mala slova, duplirane email adrese, više formata telefona, jednu email adresu bez znaka `@` i ISO datume. To je namerno mali primer za prikaz pipeline-a, ne model svih mogućih grešaka u kontakt podacima.

Posle pravila iz skripte očekuje se 14 sirovih redova, tri email grupe sa duplikatima, tri dodatna reda označena za preskakanje i 11 prvih pojavljivanja email-a. Među tim prvim pojavljivanjima ima jedna osnovno neispravna email adresa, jedan email koji već postoji među Brightwater kupcima i dva telefona za ručnu proveru; preostaje sedam redova sa statusom `READY`. Ovo su rezultati izričito definisane stroge vežbe, a ne univerzalna politika importa.

## 4. Normalizacija teksta nije isto što i validacija

**Normalizacija** preslikava različite zapise u izabrani kanonski oblik; **validacija** odlučuje da li rezultat zadovoljava pravilo; **rešavanje identiteta** procenjuje da li dva zapisa predstavljaju istu osobu. To su tri različita zadatka. Na primer, `lower(btrim(email))` može da podrži poslovno pravilo da se email adresa poredi bez razlikovanja velikih i malih slova, ali sama po sebi ne dokazuje da adresa postoji ili pripada osobi.

Za imena `initcap(btrim(name))` pretvara početak svake reči u veliko slovo i ostala slova u mala. To daje koristan kursni prikaz kao `john` → `John` i `O'Neil` → `O'Neil`, ali nije pouzdano pravilo za svako lično ime, brend, inicijal ili kulturni obrazac. Produkcioni tok čuva sirovo ime, primenjuje samo odobrena pravila i ostavlja nejasne slučajeve za pregled umesto da tvrdi da SQL može da utvrdi ispravno pisanje imena.

Email se u ovoj vežbi normalizuje kao `lower(btrim(email))`. Regex proverava samo osnovni oblik bez razmaka i sa jednim vidljivim separatorom `@` i tačkom u domenskom delu:

```sql
email_clean ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
```

Regex je praktičan filter, a ne potpuna implementacija svih dozvoljenih email sintaksi. Ne proverava DNS, postojanje poštanskog sandučeta, vlasništvo ili isporučivost, i može da odbaci neuobičajenu, ali standardima dozvoljenu adresu. Proizvodni tok obično radi sintaksnu proveru u aplikacionom sloju i potvrdu vlasništva preko verifikacionog linka. Poređenje ne treba automatski da ignoriše razliku u lokalnom delu email-a ako poslovna politika to nije odobrila.

## 5. Telefoni i geografske oznake

`regexp_replace(phone, '[^0-9]', '', 'g')` uklanja sve što nije ASCII cifra, a `g` znači da se zamena radi za sva pojavljivanja. Samo uklanjanje znakova nije dovoljno: vrednost `5559876543x` bi takođe postala deset cifara. Zato skripta prvo proverava da li sirovi telefon sadrži samo očekivane znakove za formatiranje (`+`, cifre, razmak, zagrade, tačka i crtica); neočekivani tekst, uključujući `x`, dobija `REVIEW` i ne postaje automatski `VALID`.

Za ovu američku demonstraciju jedanaest cifara koje počinju sa `1` tretiraju se kao `+1` country code, a zatim se zahteva tačno deset preostalih cifara. To je provera oblika, ne dokaz da je broj dodeljen, aktivan ili da pripada osobi. Aplikacija koja prihvata brojeve iz više država treba da dokumentuje E.164 pravilo i koristi proverenu telefonsku biblioteku, umesto da globalno odbacuje sve što nije deset cifara.

`state_clean` se dobija pomoću `upper(btrim(state))`, a status `VALID` znači samo da rezultat ima dva ASCII velika slova. To ne potvrđuje da je kod stvarno važeća američka savezna država; za tu proveru potreban je odobren referentni skup šifara. Sintaksno validan oblik i validan poslovni domen nisu isto.

## 6. Datumi i bezbedna konverzija

CSV vrednost datuma prvo ostaje tekst, jer parser CSV-a ne zna poslovni tip kolone. Skripta prihvata samo tačan oblik `YYYY-MM-DD` i koristi PostgreSQL `pg_input_is_valid(value, 'date')` da odbaci nemogući datum pre konverzije. `pg_input_is_valid` je PostgreSQL funkcija za proveru da li tip prima tekstualni ulaz; funkcija postoji u podržanim verzijama od PostgreSQL 16, a kursno okruženje koristi PostgreSQL 19.

```sql
CASE
    WHEN signed_up_on_trimmed ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
     AND pg_input_is_valid(signed_up_on_trimmed, 'date')
    THEN signed_up_on_trimmed::date
    ELSE NULL
END AS signed_up_on_date
```

Regex potvrđuje dogovoreni zapis, dok `pg_input_is_valid` proverava da li PostgreSQL može da ga pretvori u `date`; nijedna provera sama ne određuje poslovnu vremensku zonu. Ako izvor šalje lokalne formate kao `11/01/2026`, pre konverzije mora da se zna da li je mesec ili dan prvi, da bi se izbeglo tiho tumačenje pogrešnog datuma. Za timestamp sa zonom koristi se drugačiji, eksplicitan ugovor o vremenu.

## 7. Duplikati, postojeći kupci i status reda

`GROUP BY email_clean HAVING count(*) > 1` pronalazi duplirane grupe, ali ne govori koji red treba zadržati. `ROW_NUMBER()` numeriše redove unutar svake email grupe:

```sql
row_number() OVER (
    PARTITION BY email_clean
    ORDER BY source_row_number
) AS duplicate_rank
```

Red sa `duplicate_rank = 1` je prvo pojavljivanje u ovom CSV-u; svaki sledeći red dobija `DUPLICATE_IN_FILE`. Skripta ne izvršava `DELETE`, jer čuvanje svih ulaznih redova i razloga odbijanja olakšava audit i ručnu proveru. Redosled zasnovan na `source_row_number` važi samo za ovaj import; produkcioni job treba da čuva stabilan `import_id` i `source_row_number`, a ne da zavisi od fizičkog redosleda tabela ili PostgreSQL `ctid`.

Brightwater se proverava u odvojenoj read-only sesiji i njegove normalizovane adrese se privremeno prenose kao `lesson_12_10_brightwater_customer_emails`. Tada je običan lokalni `EXISTS` ili `LEFT JOIN` dovoljan za poređenje, jer su te vrednosti već stigle u istu bazu i konekciju; to ne znači da je SQL izvršio međubazni join. U ovoj vežbi jedan email već postoji u Brightwater-u. To je identifikator za pravilo upisa, ne nepogrešiv dokaz da zapisi pripadaju istoj osobi.

`load_status` bira prvi razlog zbog kog red ne može biti spreman: `INVALID_EMAIL`, `NAME_REVIEW`, `DUPLICATE_IN_FILE`, `EXISTING_CUSTOMER`, `PHONE_REVIEW`, `STATE_REVIEW`, `DATE_REVIEW` ili `READY`. Prioritet je važan jer jedan red može istovremeno imati više problema, dok pregled statusa obično prikazuje jedan glavni razlog. Sve pojedinačne kolone statusa ostaju sačuvane da se ostale greške ne bi izgubile.

Pravila stroge vežbe su:

```text
email sintaksa prolazi
+ ime i prezime nisu prazni
+ ovo je prvo pojavljivanje email-a u CSV-u
+ email još nije u Brightwater snapshot-u
+ telefon, state i datum prolaze izabrana pravila
= READY load preview
```

Ako je telefon opcion, poslovno pravilo može dozvoliti red bez validnog telefona i ostaviti ga u posebnom review izveštaju. Takvu promenu treba izričito odobriti i testirati; nemoj samo ukloniti proveru da bi broj `READY` redova porastao.

## 8. Pregled i transakcija

Posle čišćenja skripta pravi `lesson_12_10_load_preview`, još jednu `TEMP` tabelu koja sadrži samo `READY` redove. Ona nije `customers` tabela i nije trajna kopija. Pre bilo kakvog produkcionog importa pregledali bi se statusi, email konflikti, ukupni brojevi, referentni ključevi i dogovorena politika `skip`/`merge`/`reject`.

`ON COMMIT DROP` uklanja privremeni objekat na uspešnom `COMMIT`-u. Kursni CLI i SQLAlchemy primeri umesto toga eksplicitno izvršavaju `ROLLBACK`, čime se poništavaju kreiranje i punjenje svih staging objekata; posle rollback-a proverava se da temp tabele više ne postoje. `TEMP` ograničava vidljivost na sesiju, a `ROLLBACK` ograničava trajnost transakcije; nijedna mera ne zamenjuje proveru da je konekcija zaista na `sql_learning`.

U stvarnoj aplikaciji konačni insert bi radio nad odobrenom ciljnom bazom unutar transakcije sa unique constraint-ima i izabranom merge politikom. Idempotentnost znači da se isti import može bezbedno ponoviti bez kreiranja novih duplikata; stabilan `import_id`/broj reda i jedinstveni constraint su jači oslonac od pretpostavke da se isti fajl neće ponovo pokrenuti. Ova vežba ne izvodi taj trajni insert jer je Brightwater izvor samo za čitanje i ne postoji odobrena ciljna tabela za nove prijave.

## 9. SQLAlchemy 2.0

Python primer koristi `csv` za čitanje lokalnog fajla, postojeći Brightwater `SessionLocal` za `REPEATABLE READ READ ONLY` upit i poseban `NullPool` engine za scratch bazu `sql_learning`. Pre čitanja i staging upisa proverava se `current_database()`, PostgreSQL major verzija, port i `transaction_read_only`; sve CSV vrednosti prenose se SQLAlchemy bind parametrima, a ne konkatenacijom SQL stringa.

SQLAlchemy skripta pravi iste dve `TEMP` ulazne tabele, izvršava imenovane `-- @block` SQL blokove iz pratećeg SQL fajla i proverava iste rezultate. SQL transformacija je tako na jednom mestu umesto da se ručno kopira u Python upite. Spoljašnja scratch transakcija se uvek vraća, čak i kada neka provera ne uspe; nakon rollback-a kod proverava da staging tabele ne postoje. Primer ne poziva `Base.metadata.create_all()` i ne menja nijednu trajnu Brightwater ili `sql_learning` tabelu.

## 10. Pokretanje materijala

Kompletni [psql primer](../playground/cli/21_postgresql_data_cleaning.txt) povezuje se na Brightwater samo za read-only snapshot, zatim prelazi na `sql_learning`, učitava isti SQLite kursni CSV u `TEMP` staging i učitava [SQL blokove](../sql/12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.sql). Pokreni ga iz korena repozitorijuma, jer su putanje do CSV-a i SQL fajla relativne prema trenutnom direktorijumu:

```bash
psql -X -v ON_ERROR_STOP=1 \
  -h /var/run/postgresql -p 5433 -d sql_learning \
  -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/21_postgresql_data_cleaning.txt
```

SQLAlchemy verziju pokreni iz korena repozitorijuma sa `.venv` interpreterom i putanjom kursnog paketa:

```bash
PYTHONPATH=fast-api-course-my-work/postgresql_for_beginners \
  .venv/bin/python \
  fast-api-course-my-work/postgresql_for_beginners/sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/10_postgresql_data_cleaning.py
```

SQL fajl očekuje da `lesson_12_10_raw_signups` i `lesson_12_10_brightwater_customer_emails` već postoje u istoj PostgreSQL sesiji; zato je psql `.txt` fajl kompletan CLI ulazni tok, a ne samo lista meta-komandi. Za SQLTools pokreći pojedinačne SQL blokove samo u konekciji u kojoj su te `TEMP` tabele prethodno pripremljene. PostgreSQL `\copy` i `\connect` ostaju u `psql` fajlu, ne u SQLTools upitniku.

## 11. Vežbe za samostalni rad

1. Uporedi `raw_rows`, broj dupliranih redova i broj redova `READY`; objasni zašto duplikatna grupa od dva reda daje jedan red koji treba preskočiti, a ne dva.
2. Pronađi sve email redove koji ne prolaze osnovni regex i navedi šta regex ne može da potvrdi.
3. Pronađi telefonske redove za `REVIEW`; objasni zašto je uklanjanje svih nedigitnih znakova bez prethodne provere pretvorilo `5559876543x` u varljivo validan broj.
4. Promeni pravilo tako da telefon bude opcion, ali i dalje sačuvaj `phone_status` i izdvoj `PHONE_REVIEW` u poseban rezultat.
5. Napravi datum `2026-02-31` kao izolovani primer i proveri razliku između regex oblika i `pg_input_is_valid(..., 'date')`.
6. Objasni zašto `brightwater_postgresql_practice.public.customers` ne može da se doda kao obična treća komponenta tabele u upit nad `sql_learning`.
7. Proveri `ROLLBACK` i odsustvo TEMP tabela posle oba primera; Brightwater fajl/baza mora ostati neizmenjen.

## Sažetak

- Sirove vrednosti idu u staging, a normalizovane vrednosti i statusi čuvaju se odvojeno radi audit-a i ponovljivosti.
- `\copy` čita lokalni CSV kroz psql klijent; serverski `COPY` ima drugačiji kontekst putanje i privilegija.
- `btrim`, `lower`, `initcap`, regex i `regexp_replace` su pravila čišćenja, a ne potpuna validacija identiteta, email-a ili telefona.
- `pg_input_is_valid` pomaže da se neispravan tekst odbaci pre cast-a; datum se dodatno ograničava na dogovoreni ISO oblik.
- `ROW_NUMBER()` označava dodatna pojavljivanja bez brisanja audit podataka; cross-check drugom bazom zahteva odvojenu konekciju ili odobren prenos.
- Vežba čita Brightwater read-only, koristi isključivo `TEMP` tabele u `sql_learning` i završava `ROLLBACK`-om; ne izvodi trajni customer insert.

## Zvanična dokumentacija

- [PostgreSQL 19 — `COPY`](https://www.postgresql.org/docs/19/sql-copy.html)
- [PostgreSQL 19 — `psql` meta-komande, `\copy`, `\connect` i `\gset`](https://www.postgresql.org/docs/19/app-psql.html)
- [PostgreSQL 19 — funkcije za formatiranje i tekst](https://www.postgresql.org/docs/19/functions-string.html)
- [PostgreSQL 19 — regex operatori i pattern matching](https://www.postgresql.org/docs/19/functions-matching.html)
- [PostgreSQL 19 — provera unosa tipa sa `pg_input_is_valid`](https://www.postgresql.org/docs/19/functions-info.html)
- [PostgreSQL 19 — privremene tabele i `ON COMMIT`](https://www.postgresql.org/docs/19/sql-createtable.html)
- [SQLAlchemy 2.0 — `Session` i transakcije](https://docs.sqlalchemy.org/en/20/orm/session_transaction.html)
