# 02 — `CREATE TABLE`, ključevi, ograničenja i strani ključevi

## Cilj lekcije

U prethodnoj lekciji upoređeni su SQLite afinitet tipa i PostgreSQL tipovi; sada se ta odluka primenjuje na tabelu koja mora da sprovodi poslovna pravila. Brightwater želi poklon-kartice: svaka kartica pripada postojećem kupcu, ima jedinstveni kod, ne može imati negativan saldo i podrazumevano dobija datum izdavanja. Cilj nije samo napisati sintaksno ispravan `CREATE TABLE`, već prevesti svako pravilo u odgovarajući PostgreSQL tip ili ograničenje i proveriti da ono zaista odbija neispravne redove.

SQLite polazna tačka je [lekcija 02 o `CREATE TABLE`](../../sqlite_for_beginners/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md), a izvorni [transkript](../../sqlite_for_beginners/transcripts/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK_transcript.txt) i kursni [SQL primer `25_create_table.sql`](../../sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/2%20SQL%20from%20each%20lesson/3%20Building%20and%20changing%20data/25_create_table.sql) pomažu da se sačuva isti poslovni problem. PostgreSQL primeri, međutim, koriste PostgreSQL tipove i serverska ograničenja, ne SQLite `PRAGMA` podešavanja.

## 1. Od poslovnog pravila do tabele

Pre pisanja DDL-a — **Data Definition Language**, jezika za definisanje objekata šeme — utvrdi šta predstavlja jedan red, kako se taj red identifikuje, koje vrednosti su obavezne, koja pravila ograničavaju sadržaj i prema kojim drugim redovima može da se uspostavi veza. Ograničenje (`constraint`) je pravilo koje PostgreSQL proverava pri upisu ili promeni reda; ako naredba prekrši pravilo, baza odbija tu naredbu umesto da prihvati neispravnu vrednost.

Za poklon-karticu to znači da `card_id` identifikuje red, `customer_id` pokazuje na kupca, `code` mora postojati i biti jedinstven, `balance` mora biti nenegativan, a `issued_on` dobija današnji datum kada upis ne zada datum.

```mermaid
flowchart LR
    B["Poslovno pravilo"] --> T["PostgreSQL tip kolone"]
    B --> C["Constraint"]
    T --> D["CREATE TABLE"]
    C --> D
    D --> S["Server proverava svaki INSERT/UPDATE"]
    S -->|"pravila važe"| OK["red je prihvaćen"]
    S -->|"pravilo prekršeno"| ERR["naredba završava greškom"]
```

Ograničenje u bazi važno je i kada podaci ne dolaze kroz jednu aplikaciju. Pydantic može odbiti pogrešan API zahtev, a SQLAlchemy može sastaviti SQL, ali druga aplikacija, administratorski skript ili direktan `psql` upit može zaobići te slojeve. Ograničenje u PostgreSQL-u zato je poslednja zajednička zaštita integriteta.

## 2. Osnovni oblik `CREATE TABLE`

Pojednostavljena sintaksa izgleda ovako:

```sql
CREATE TABLE schema_name.table_name (
    column_name data_type [column_constraint ...],
    another_column data_type [column_constraint ...],
    [table_constraint ...]
);
```

Šema (`schema`) je PostgreSQL namespace, odnosno prostor imena koji grupiše tabele i druge objekte unutar baze; ona nije isto što i zasebna baza. `public` je uobičajena podrazumevana šema, ali za vežbanje koristimo `sql_learning` bazu i privremene tabele sa prefiksom `lesson02_`. Tako se testni objekti ne mešaju sa tabelama baze `brightwater_postgresql_practice`.

Ograničenje može da se napiše uz jednu kolonu ili kao ograničenje cele tabele. Kolonski oblik je kratak za pravilo nad jednom kolonom, dok tabelski oblik omogućava da se ograničenje imenuje i da obuhvati više kolona. Ograničenja dajemo imenima, na primer `pk_gift_cards` ili `fk_gift_cards_customer`, da bi dijagnostika i kasnije migracije bile razumljivije.

```sql
CREATE TEMP TABLE lesson02_example (
    example_id integer GENERATED ALWAYS AS IDENTITY,
    code text NOT NULL,
    CONSTRAINT pk_lesson02_example PRIMARY KEY (example_id),
    CONSTRAINT uq_lesson02_example_code UNIQUE (code)
);
```

`CREATE TABLE` definiše objekat i pravila, ali ne dodaje poslovne redove. Za unos se koristi naredba `INSERT`, koja dolazi u sledećoj lekciji. U ovoj vežbi ipak unosimo nekoliko kontrolisanih testnih vrednosti da bismo proverili kako definisana ograničenja postupaju sa ispravnim i neispravnim redom.

## 3. Tip kolone mora odgovarati domenu

PostgreSQL kolone imaju stvarne serverske tipove. Za ovaj primer koristimo `bigint` za identifikatore, `text` ili `varchar(254)` za tekst, `numeric(12,2)` za novčani saldo i `date` za datum izdavanja. Izbor `numeric` umesto `real` je nameran: poklon-kartica je novčani iznos, pa decimalna preciznost treba da bude tačna, a ne približna binarna vrednost. Tipovi obrađeni u [lekciji 01](./01_postgresql_data_types_type_affinity_and_strict_tables.md) utiču na kolonu nezavisno od ograničenja.

Nemoj mešati SQL tip sa Python tipom ili API tipom. `numeric(12,2)` je tip kolone u PostgreSQL-u, SQLAlchemy `Numeric(12, 2)` ga opisuje u modelu, a Python `Decimal` je odgovarajuća vrednost za tačan decimalni iznos. `Mapped[Decimal]` ne menja postojeću bazu; definicija tabele i migracija ostaju zasebne radnje.

## 4. Primarni ključ i `IDENTITY`

Primarni ključ (`PRIMARY KEY`, PK) identifikuje red u okviru tabele. PostgreSQL dozvoljava jedan primarni ključ po tabeli; taj ključ može imati jednu kolonu ili više kolona. PostgreSQL automatski obezbeđuje da vrednosti PK-a budu jedinstvene i da nijedna ne bude `NULL`, pa dodatni `UNIQUE` ili `NOT NULL` nad istim PK kolonama obično nije potreban.

Za jednostavan identifikator:

```sql
card_id bigint GENERATED ALWAYS AS IDENTITY,
CONSTRAINT pk_gift_cards PRIMARY KEY (card_id)
```

`IDENTITY` traži od PostgreSQL-a da generiše vrednost pomoću pridružene sekvence kada se kolona izostavi iz `INSERT` liste. `GENERATED ALWAYS` znači da se ručna vrednost ne prihvata u običnom unosu; `OVERRIDING SYSTEM VALUE` postoji za izuzetne kontrolisane slučajeve, kao što je prenos podataka. `GENERATED BY DEFAULT` takođe generiše vrednost kada je izostavljena, ali dozvoljava da običan unos navede sopstvenu vrednost.

`IDENTITY` i PK rešavaju različite probleme. `IDENTITY` generiše kandidat vrednost; `PRIMARY KEY` garantuje da ta vrednost neće duplirati identitet reda. ID vrednosti nisu obećanje neprekinutog niza: neuspele ili vraćene transakcije mogu ostaviti praznine, pa nemoj koristiti ID sekvencu kao poslovni broj koji mora biti bez rupa.

SQLite `INTEGER PRIMARY KEY` u običnoj rowid tabeli ima posebno ponašanje aliasa za `rowid`. To nije PostgreSQL pravilo. U PostgreSQL-u eksplicitno biraš `GENERATED ... AS IDENTITY` (ili stariji `SERIAL` obrazac) za generisanje, a PK constraint posebno definiše identitet i jedinstvenost.

### 4.1 Složeni primarni ključ

Složeni PK sadrži više kolona i jedinstveno identifikuje njihovu kombinaciju. Poveznička tabela za kartice i ponude može dozvoliti da ista kartica ima više ponuda i da ista ponuda važi za više kartica, ali ne sme dvaput da zabeleži isti par:

```sql
CREATE TEMP TABLE lesson02_gift_card_offers (
    card_id bigint NOT NULL,
    offer_id bigint NOT NULL,
    CONSTRAINT pk_lesson02_gift_card_offers
        PRIMARY KEY (card_id, offer_id)
);
```

Ovaj PK ne čini `card_id` samostalno jedinstvenim niti čini `offer_id` samostalno jedinstvenim. Jedinstven je samo uređeni par. U punom modelu obe kolone dodatno postaju strani ključevi ka odgovarajućim roditeljskim tabelama.

## 5. `NOT NULL` i `DEFAULT` imaju različite zadatke

`NOT NULL` odbija red kada je vrednost kolone eksplicitno `NULL` ili kada je obavezna kolona izostavljena bez podrazumevane vrednosti. Ono ne odbija prazan tekst `''` niti tekst sastavljen samo od razmaka; za takvo poslovno pravilo potreban je i `CHECK`.

`DEFAULT` daje vrednost ako `INSERT` izostavi kolonu ili izričito zatraži `DEFAULT`. Ne zamenjuje eksplicitno prosleđeni `NULL`. Na primer, `balance numeric(12,2) NOT NULL DEFAULT 0` daje saldo nula kada unos izostavi `balance`, ali odbija `NULL`, a `CHECK (balance >= 0)` zasebno odbija negativan iznos.

```sql
issued_on date NOT NULL DEFAULT CURRENT_DATE
```

`CURRENT_DATE` je serverski izraz koji vraća datum PostgreSQL sesije. `DEFAULT CURRENT_DATE` nije isto što i Python `date.today()` ili SQLAlchemy parametar: serverski podrazumevani izraz se primenjuje u bazi, dok se Python-side default obrađuje u SQLAlchemy pozivu i ne štiti upise koji zaobiđu SQLAlchemy.

## 6. `UNIQUE` ograničenje

`UNIQUE` zabranjuje dupliranje vrednosti ili kombinacije vrednosti. Za kod kartice koristimo tabelski constraint:

```sql
CONSTRAINT uq_gift_cards_code UNIQUE (code)
```

Jedinstveno ograničenje je često i poslovna zaštita i indeks koji omogućava brzo pronalaženje po jedinstvenoj vrednosti. PK je već jedinstven, ali svaka dodatna poslovna jedinstvenost — kao što je `email`, `sku` ili kod poklon-kartice — mora se definisati zasebno.

`UNIQUE` podrazumevano tretira `NULL` vrednosti kao međusobno različite. Zbog toga nullable jedinstvena kolona može sadržati više `NULL` vrednosti, dok ponovljena stvarna vrednost i dalje biva odbijena. Ako je kolona obavezna i jedinstvena, idiom `NOT NULL UNIQUE` čini oba pravila eksplicitnim. PostgreSQL 15 i noviji podržava `UNIQUE NULLS NOT DISTINCT` kada poslovno pravilo zahteva da se i više `NULL` vrednosti računa kao duplikat; tu sintaksu koristi samo kada je to zaista željeno.

Jedinstvenost složenog constraint-a proverava kombinaciju:

```sql
CONSTRAINT uq_customer_card_code UNIQUE (customer_id, code)
```

To nije ekvivalentno odvojenim `UNIQUE (customer_id)` i `UNIQUE (code)` ograničenjima. Prvo dopušta da se `customer_id` ponavlja ako se razlikuje `code`; druga dva bi zabranila da bilo koja pojedinačna kolona ima duplikat.

## 7. `CHECK` ograničenje

`CHECK` zahteva da uslov za dati red bude tačan. Za saldo:

```sql
CONSTRAINT ck_gift_cards_balance_nonnegative
    CHECK (balance >= 0)
```

PostgreSQL prihvata red ako je izraz `TRUE` ili `NULL`; constraint ga odbija kada je izraz `FALSE`. To je važna posledica trovalentne logike SQL-a: `NULL >= 0` nije `FALSE`, nego `NULL`, pa sam `CHECK` ne čini kolonu obaveznom. Ako saldo ne sme da nedostaje, kombinuj ga sa `NOT NULL`.

Za ne-prazan kod može se napisati:

```sql
CONSTRAINT ck_gift_cards_code_nonblank
    CHECK (btrim(code) <> '')
```

`btrim()` uklanja razmake sa početka i kraja teksta. Provera odbija prazan string i string sastavljen samo od običnih rubnih razmaka; ako domen uključuje druge vrste whitespace znakova ili posebnu Unicode normalizaciju, to pravilo treba precizirati odvojeno.

`CHECK` treba da proverava pravilo nad vrednostima istog reda. Nemoj pomoću `CHECK` pokušavati da proveriš da li red postoji u drugoj tabeli; za međutabelsku referencu koristi `FOREIGN KEY`. Pravilo koje zavisi od drugih redova ili trenutnog vremena takođe zahteva pažljiviji model, jer `CHECK` nije zamena za trigger, jedinstveni constraint ili kontrolisanu transakciju.

## 8. Strani ključ

Strani ključ (`FOREIGN KEY`, FK) zahteva da vrednost u detetu odgovara ključu u roditeljskoj tabeli. Poklon-kartica je dete, a kupac je roditelj:

```sql
customer_id bigint NOT NULL,
CONSTRAINT fk_gift_cards_customer
    FOREIGN KEY (customer_id)
    REFERENCES lesson02_customers (customer_id)
```

Kolona roditelja mora biti PK ili imati odgovarajuće jedinstveno ograničenje/jedinstveni indeks. Tipovi FK kolone i referencirane kolone moraju biti međusobno kompatibilni; u modelu je najbolje koristiti isti tip i isti raspon. FK ne čini kolonu deteta jedinstvenom: jedan kupac može imati više poklon-kartica.

`NOT NULL` i `FOREIGN KEY` takođe rade različite poslove. Nullable strani ključ može biti `NULL`, što znači da dete trenutno nema roditelja; FK ne proverava tu vrednost kao referencu. Ako svaki gift card mora pripadati kupcu, napiši i `customer_id NOT NULL`. Ako veza zaista može biti opcionalna, izostavi `NOT NULL` i dokumentuj poslovni razlog.

Složeni FK upućuje na složeni PK ili jedinstveni ključ, sa istim brojem i odgovarajućim redosledom kolona:

```sql
FOREIGN KEY (card_id, offer_id)
    REFERENCES lesson02_card_offer_keys (card_id, offer_id)
```

U ovom kursnom primeru `gift_card_offers` umesto toga ima dva odvojena FK-a, jedan ka `gift_cards`, drugi ka `offers`, dok složeni PK sprečava dupliranje para.

PostgreSQL kreira indeks za PK ili jedinstveni ključ koji je meta reference. Ne kreira automatski indeks na kolonama koje sadrže strani ključ u detetu. Ako se po `customer_id` često traži ili briše roditeljski red, proceni potrebu za indeksom na strani deteta; indeks je fizički objekat za upite, a ne obavezni deo referencijalnog integriteta.

### 8.1 Akcije pri izmeni ili brisanju roditelja

FK može opisati posledicu promene roditeljskog ključa ili brisanja roditeljskog reda. PostgreSQL podrazumeva `NO ACTION`, što odbija operaciju ako bi na kraju provere ostale nevažeće reference. `RESTRICT` takođe odbija brisanje/izmenu dok deca postoje, ali ne može odložiti proveru kao `NO ACTION` kada se koristi odloživi constraint.

| Akcija        | Efekat nad redovima deteta                                                                 |
| ------------- | ------------------------------------------------------------------------------------------ |
| `NO ACTION`   | Odbija promenu koja ostavlja nevažeći FK; podrazumevana akcija.                            |
| `RESTRICT`    | Odbija roditeljsku promenu čim postoje zavisni redovi.                                     |
| `CASCADE`     | Briše dete uz brisanje roditelja ili ažurira FK uz promenu ključa roditelja.               |
| `SET NULL`    | Postavlja FK kolonu deteta na `NULL`; zato ta kolona ne sme biti `NOT NULL`.               |
| `SET DEFAULT` | Postavlja FK kolonu na njen `DEFAULT`, koji i dalje mora referencirati postojeći roditelj. |

Izbor akcije je poslovno pravilo, a ne stil pisanja. `CASCADE` može obrisati više zavisnih redova nego što pozivalac očekuje, zato ga ne biraj samo zato što je zgodan. Za gift card smo odabrali `ON DELETE RESTRICT` da se kartica ne uklanja automatski brisanjem kupca; za povezni red ponude i kartice primer može izabrati `ON DELETE CASCADE` jer taj red nema samostalno značenje bez roditelja.

### 8.2 Odloživa ograničenja

PK, `UNIQUE` i FK ograničenja mogu se definisati kao `DEFERRABLE`, tako da PostgreSQL može odložiti proveru do kraja transakcije. Podrazumevano su proveravana neposredno po naredbi. Odloživa provera je korisna za privremeno kružne zavisnosti koje moraju biti ispravne do `COMMIT`, ali komplikuje redosled grešaka i nije potrebno uključivati je za obične odnose roditelj–dete. `NOT NULL` i `CHECK` nisu odloživi constraint-i.

## 9. Puna šema za vežbu

Poklon-kartica zahteva da roditeljska tabela postoji pre deteta. Zbog toga se `customers`, `stores` i `offers` kreiraju pre `gift_cards`, `store_events` i `gift_card_offers`. SQLAlchemy takođe može da sortira tabele prema poznatim FK zavisnostima, ali za ručni SQL redosled ostaje važan.

```mermaid
erDiagram
    lesson02_customers ||--o{ lesson02_gift_cards : owns
    lesson02_stores ||--o{ lesson02_store_events : hosts
    lesson02_gift_cards ||--o{ lesson02_gift_card_offers : receives
    lesson02_offers ||--o{ lesson02_gift_card_offers : applies
```

Skripta [lekcije 02](../sql/10_building_and_changing_data_UPDATED/02_postgresql_create_table_keys_constraints_and_foreign_keys.sql) kreira ove objekte kao privremene tabele u `sql_learning`. Sledeći primer prikazuje osnovnu definiciju poklon-kartice; u skripti se nalazi cela povezana šema i testovi:

```sql
CREATE TEMP TABLE lesson02_gift_cards (
    card_id bigint GENERATED ALWAYS AS IDENTITY,
    customer_id bigint NOT NULL,
    code text NOT NULL,
    balance numeric(12, 2) NOT NULL DEFAULT 0.00,
    issued_on date NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_lesson02_gift_cards PRIMARY KEY (card_id),
    CONSTRAINT fk_lesson02_gift_cards_customer
        FOREIGN KEY (customer_id)
        REFERENCES lesson02_customers (customer_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT uq_lesson02_gift_cards_code UNIQUE (code),
    CONSTRAINT ck_lesson02_gift_cards_balance_nonnegative
        CHECK (balance >= 0),
    CONSTRAINT ck_lesson02_gift_cards_code_nonblank
        CHECK (btrim(code) <> '')
);
```

`TEMP`/`TEMPORARY` tabela postoji samo u PostgreSQL sesiji koja ju je napravila i automatski nestaje kada se ta konekcija zatvori. Ona je pravi PostgreSQL tabelarni objekat tokom sesije i njeni `PRIMARY KEY`, `UNIQUE`, `CHECK`, `DEFAULT` i FK constraint-i ponašaju se kao u običnoj tabeli. Ovaj izolovani oblik je prikladan za DDL vežbu; produkciona tabela bila bi običan `CREATE TABLE`, upravljana planiranom migracijom.

## 10. `IF NOT EXISTS` nije migracija

`CREATE TABLE IF NOT EXISTS` potiskuje grešku ako objekat sa tim imenom već postoji, ali ne proverava da li postojeća tabela ima iste kolone, tipove ili constraint-e. Ako se postojeća tabela razlikuje od željene definicije, `IF NOT EXISTS` je neće popraviti niti dodati nedostajuće ograničenje.

Ponovljivo pravljenje testnih objekata zato treba da ima jasan životni ciklus: koristi svežu PostgreSQL sesiju ili pažljivo ukloni samo objekte napravljene za test. Za promenu trajne tabele koristi migraciju i eksplicitni `ALTER TABLE`; za uklanjanje tabele razumi zavisnosti i podrazumevani `RESTRICT`. `DROP TABLE ... CASCADE` uklanja zavisne objekte, pa ne sme biti nasumična komanda za „resetovanje“ kursne ili aplikacione baze.

## 11. Provera šeme i ograničenja

`information_schema.columns` prikazuje kolone, tipove, nullability, podrazumevane vrednosti i identity svojstva. `pg_catalog.pg_constraint` i `pg_get_constraintdef()` prikazuju PostgreSQL-ove definicije PK, FK, `UNIQUE` i `CHECK` constraint-a. PostgreSQL-specific katalogi su korisni za administraciju i dijagnostiku; za prenosivu aplikacionu logiku ne treba se vezati za njihov interni oblik.

Skripta prikazuje oba tipa provere. Za `NOT NULL` proveri `information_schema.columns.is_nullable`, jer sama FK lista ne opisuje to pravilo. Za FK cilj i sastav constraint-a pregledaj `pg_constraint` ili `information_schema` odgovarajuće sistemske poglede.

Testiraj i pozitivne i negativne slučajeve: dobar kupac i kartica treba da prođu; nepostojeći kupac treba da izazove FK grešku; negativan saldo treba da izazove `CHECK` grešku; ponovljen kod treba da izazove jedinstvenost; izostavljeni saldo treba da dobije `DEFAULT`; izričiti `NULL` u obaveznoj koloni treba da izazove `NOT NULL` grešku. Negativan test dokazuje constraint samo ako njegova greška zaista potiče od očekivanog pravila.

## 12. Veza sa SQLAlchemy 2.0

SQLAlchemy koristi `mapped_column()` za kolone i `__table_args__` za constraint-e cele tabele. `Identity` mapira serversko generisanje ID-ja, `ForeignKey` mapira referencu iz jedne kolone, `ForeignKeyConstraint` je koristan za složeni FK, a `UniqueConstraint` i `CheckConstraint` daju imenovane tabelske provere.

```python
class GiftCard(Base):
    __tablename__ = "lesson02_gift_cards"
    __table_args__ = (
        UniqueConstraint("code", name="uq_lesson02_gift_cards_code"),
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson02_gift_cards_balance_nonnegative",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    card_id: Mapped[int] = mapped_column(
        BigInteger, Identity(always=True), primary_key=True
    )
    customer_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey(
            "lesson02_customers.customer_id",
            ondelete="RESTRICT",
            onupdate="CASCADE",
        ),
        nullable=False,
    )
    code: Mapped[str] = mapped_column(Text, nullable=False)
    balance: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        nullable=False,
        server_default=text("0.00"),
    )
    issued_on: Mapped[date] = mapped_column(
        Date,
        nullable=False,
        server_default=text("CURRENT_DATE"),
    )
```

`ForeignKey` doprinosi DDL definiciji i omogućava SQLAlchemy-u da razume tabelsku zavisnost. ORM `relationship()` je odvojena navigaciona veza između Python objekata; sama po sebi ne pravi FK constraint niti zamenjuje `ForeignKey`. U [izvršivom SQLAlchemy primeru](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/02_create_table_keys_constraints_and_foreign_keys.py) oba sloja su povezana, a tabela se kreira preko `Base.metadata.create_all()` samo u istoj sesiji sa `sql_learning` bazom.

Python-side `default=...` i serverski `server_default=...` nisu isto. Python default SQLAlchemy primenjuje pri svojoj izradi upita; server default se generiše u DDL-u i PostgreSQL ga koristi i za direktne SQL upise koji izostave kolonu. Za `CURRENT_DATE` u ovoj vežbi koristi se serverski `server_default`.

`Base.metadata.create_all()` kreira nedostajuće tabele, ali ne poredi kompletnu šemu i ne migrira već postojeću tabelu. Primer namerno koristi privremene tabele i `NullPool`, tako da se testni PostgreSQL connection zatvara i objekti nestaju; isti `create_all()` ne sme se pokretati nad postojećom Brightwater ili Chinook bazom.

## 13. SQLite i PostgreSQL: isti cilj, različiti mehanizmi

| Pravilo                | SQLite                                                                                        | PostgreSQL                                                                                                  |
| ---------------------- | --------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Generisani ID          | `INTEGER PRIMARY KEY` ima poseban rowid tretman u običnoj tabeli.                             | `GENERATED ALWAYS/BY DEFAULT AS IDENTITY` generiše vrednosti; PK constraint definiše jedinstveni identitet. |
| Decimalni novac        | `REAL` je približan; `NUMERIC` afinitet ne znači isti tip kao PostgreSQL.                     | `numeric(p,s)` je tačan decimalni tip sa preciznošću i skalom.                                              |
| Strani ključevi        | Deklaracija ostaje u šemi, a provera se uključuje po konekciji sa `PRAGMA foreign_keys = ON`. | Proveru sprovodi PostgreSQL server; nema per-connection `PRAGMA` prekidača.                                 |
| Jedinstvenost `NULL`   | Više `NULL` vrednosti obično prolazi jedinstveni constraint.                                  | Više `NULL` vrednosti prolazi podrazumevani `UNIQUE`; `NULLS NOT DISTINCT` menja ovo ponašanje.             |
| `CHECK` i `NULL`       | `CHECK` rezultat `NULL` ne znači da je constraint prekršen.                                   | I PostgreSQL `CHECK` prihvata `TRUE` ili `NULL`; obaveznost se zasebno izražava sa `NOT NULL`.              |
| Tipovi i dužina teksta | Afinitet i storage class utiču na konverzije, a `STRICT` menja skup dozvoljenih tipova.       | Kolona ima definisani PostgreSQL tip; `varchar(n)` proverava maksimalnu dužinu.                             |

Prenosivi deo koji treba temeljno savladati jeste značenje PK, FK, `NOT NULL`, `UNIQUE`, `CHECK` i `DEFAULT`, kao i veza između roditeljskih i dečjih redova. SQLite-specifične detalje `rowid`, `PRAGMA foreign_keys` i `STRICT` treba umeti da prepoznaš i primeniš u SQLite-u; ne treba ih prenositi kao da su PostgreSQL sintaksa ili PostgreSQL pravilo.

## 14. Vežbe i samoprovera

Prvo pokreni [SQL skriptu](../sql/10_building_and_changing_data_UPDATED/02_postgresql_create_table_keys_constraints_and_foreign_keys.sql), zatim uporedi deklaracije sa [SQLAlchemy primerom](../sqlalchemy_postgresql_brightwater/playground/10_building_and_changing_data_UPDATED/02_create_table_keys_constraints_and_foreign_keys.py). Obe vežbe kreiraju isključivo privremene tabele u `sql_learning`; nemoj ih usmeravati ka `brightwater_postgresql_practice`, `chinook_postgresql_practice` ili bazi aplikacije.

Proveri da li možeš svojim rečima da objasniš zašto `IDENTITY` nije zamena za PK, zašto `NOT NULL` i `CHECK` rešavaju različite probleme, zašto `DEFAULT` ne zamenjuje eksplicitni `NULL`, zašto FK ne čini detetovu kolonu jedinstvenom i zašto `CREATE TABLE IF NOT EXISTS` nije migracija. Zatim predvidi koje će ograničenje odbiti karticu sa nepostojećim kupcem, negativnim saldom, praznim kodom i ponovljenim kodom.

Za kontrolisano testiranje SQLAlchemy constraint grešaka, primer koristi savepoint i očekivani `IntegrityError`. Posle neuspelog upisa baza odbija samo testni red, a sesija ostaje upotrebljiva nakon povratka savepoint-a. Ne hvataj sve izuzetke kao da su očekivana greška integriteta: druge greške treba da ostanu vidljive.

## 15. Šta treba savladati i česte greške

- **Temeljno savladaj** izbor PK-a, `IDENTITY`, razliku između kolonskog i tabelskog constraint-a, nullable ponašanje, jedinstvenost i proveru FK zavisnosti.
- **Temeljno savladaj** razliku između `DEFAULT`, `NOT NULL` i `CHECK`; svako pravilo ima zasebnu odgovornost i ne zamenjuje drugo.
- **Razumi praktično** `ON DELETE` akcije i posledice `CASCADE`; izaberi ih iz poslovnog pravila, ne kao podrazumevani pogodak.
- Nemoj zaključiti da `IDENTITY` garantuje jedinstvenost ili ID vrednosti bez rupa; PK i sekvenca su različite komponente.
- Nemoj pretpostaviti da `UNIQUE` zabranjuje više `NULL` vrednosti; u PostgreSQL-u je podrazumevano obrnuto.
- Nemoj očekivati da `CHECK (balance >= 0)` sam odbije `NULL`; dodaj `NOT NULL` ako saldo mora postojati.
- Nemoj verovati da `CREATE TABLE IF NOT EXISTS` popravlja neusklađenu tabelu; koristi planiranu migraciju za trajne promene.
- Nemoj koristiti `DROP ... CASCADE` kao opšti reset; najpre proveri zavisnosti i ciljnu bazu.

---
