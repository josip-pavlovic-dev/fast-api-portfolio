# Chinook: odnosi tabela i redosled kreiranja

## Svrha vodiča

Ovaj vodič objašnjava kako se 11 tabela u Chinook bazi povezuju, kako da čitaš
njihov dijagram i kojim redosledom je praktično napraviti šemu kada tabela
zavisi od stranih ključeva drugih tabela. Namenjen je učenju relacionih baza
na juniorskom nivou; nije potrebno pratiti video-kurs da bi se koristio.

Vodič se oslanja na SQLite bazu [`chinook.db`](./chinook.db) i njen
[uređivi ER dijagram](./ERD.drawio). Baza je izvor istine za postojeće kolone
i ograničenja; dijagram je vizuelni pregled. Za PostgreSQL postoji zasebna
radna kopija sa imenima kolona u `snake_case` i
[PostgreSQL šemom](../../postgresql_for_beginners/chinook/schema.sql) i
[PostgreSQL ER dijagramom](../../postgresql_for_beginners/chinook/ERD.drawio).

**Referentne baze su za čitanje.** Ako želiš da probaš drugačiji model ili da
izvršavaš `CREATE TABLE`, koristi SQLite
[radnu kopiju](../playground/databases/chinook_practice.db) ili PostgreSQL
[Chinook bazu za vežbanje](../../postgresql_for_beginners/chinook/README.md).
Nemoj menjati `chinook.db` da bi pratio ovaj vodič.

---

## 1. Prvo razumi osnovne pojmove

### Tabela, red i primarni ključ

Tabela čuva zapise o jednoj vrsti stvari: na primer, `artists` čuva izvođače,
a `albums` albume. Svaki red predstavlja jedan konkretan zapis. Primarni ključ
(`PRIMARY KEY`, PK) daje tom redu jedinstven identifikator:

- `artists.ArtistId` identifikuje izvođača.
- `albums.AlbumId` identifikuje album.
- `tracks.TrackId` identifikuje numeru.

Identifikator je stabilnija veza od imena ili naslova: nazivi mogu da se
promene, ponove ili da sadrže pravopisne varijante, dok ID povezuje tačno
odabrani zapis.

### Strani ključ i roditeljska tabela

Strani ključ (`FOREIGN KEY`, FK) je kolona koja pokazuje na primarni ili drugi
jedinstveni ključ u drugoj tabeli. Tabela koja sadrži FK naziva se dete, a
tabela na koju FK pokazuje roditelj.

U paru `artists` → `albums`:

- roditelj je `artists`, sa PK `ArtistId`;
- dete je `albums`, sa FK `ArtistId`;
- vrednost `albums.ArtistId` mora da odgovara postojećem
  `artists.ArtistId`, kada se strani ključevi proveravaju.

Ime kolone samo po sebi ne stvara vezu. Vezu čini deklarisani strani ključ.
Takođe, FK ne kopira ime izvođača u album; on čuva referencu na red izvođača.

### Obavezna i opciona veza

Kombinacija `FOREIGN KEY` i `NOT NULL` znači da svaki red deteta mora da
referencira tačno jednog postojećeg roditelja. Ako FK dozvoljava `NULL`, red
deteta može biti bez roditeljske veze; kada FK ipak ima vrednost, ona i dalje
mora da pokazuje na postojeći roditeljski red.

Važno: strani ključ obezbeđuje pravilo sa strane deteta. Sam po sebi **ne
zahteva** da svaki roditelj ima dete. Zato izvođač može da ima nula albuma, a
kupac može da ima nula računa.

### Kardinalnost veze

- **1:N (jedan-prema-više):** jedan roditelj može da se poveže sa mnogo redova
  deteta; FK je u tabeli deteta.
- **1:1 (jedan-prema-jedan):** FK u tabeli deteta mora dodatno da bude jedinstven
  (`UNIQUE`, često i `NOT NULL`). Sam FK bez `UNIQUE` obično dozvoljava da
  mnogo redova deteta pokaže na istog roditelja.
- **M:N (više-prema-više):** više redova sa obe strane mogu da budu povezani.
  Modeluje se posrednom, odnosno spojnom tabelom koja ima FK ka obe strane.
- **Self-reference:** tabela sadrži FK koji pokazuje nazad na istu tabelu.
  Primer je zaposleni koji izveštava drugog zaposlenog.

Opcionost (`NULL` ili `NOT NULL`) je dodatno pravilo i ne menja samu vrstu
veze. Na primer, `tracks.AlbumId` je opcion FK, iako album može da ima mnogo
numera.

---

## 2. Uloga svake Chinook tabele

Nazivi kolona u ovoj tabeli su iz SQLite baze. PostgreSQL kopija zadržava
imena tabela, ali koristi mala slova i `snake_case`: `ArtistId` postaje
`artist_id`, a `InvoiceDate` postaje `invoice_date`.

| Tabela | Šta predstavlja | Ključna veza i pravilo |
| --- | --- | --- |
| `artists` | Izvođače | `ArtistId` je PK. Jedan izvođač može imati mnogo albuma. `Name` je nullable u postojećoj šemi. |
| `albums` | Albume | `AlbumId` je PK. `ArtistId` je obavezan FK ka `artists`: svaki album ima jednog izvođača. |
| `tracks` | Numere | `TrackId` je PK. `AlbumId` je opcioni FK ka `albums`; `GenreId` je opcioni FK ka `genres`; `MediaTypeId` je obavezan FK ka `media_types`. `UnitPrice` je trenutna kataloška cena. |
| `genres` | Žanrove | `GenreId` je PK. Jedan žanr može biti dodeljen mnogim numerama. |
| `media_types` | Tipove medija/formata | `MediaTypeId` je PK. Jedan tip medija može koristiti mnogo numera; svaka numera mora navesti jedan tip. |
| `playlists` | Liste numera | `PlaylistId` je PK. Numere su povezane preko `playlist_track`, a ne direktno ovom tabelom. |
| `playlist_track` | Članstvo numere u listi | Sadrži FK `PlaylistId` i `TrackId`; kombinacija oba čini složeni PK. |
| `employees` | Zaposlene | `EmployeeId` je PK. `ReportsTo` je opcioni FK ka drugom redu u `employees`. |
| `customers` | Kupce | `CustomerId` je PK. `SupportRepId` je opcioni FK ka zaposlenom koji je predstavnik podrške. |
| `invoices` | Račune kupaca | `InvoiceId` je PK. `CustomerId` je obavezan FK ka `customers`. |
| `invoice_items` | Stavke računa | `InvoiceLineId` je PK. `InvoiceId` i `TrackId` su obavezni FK-jevi; red sadrži cenu i količinu prodate numere. |

### Muzički katalog: izvođač, album i numera

Veza `artists` → `albums` → `tracks` opisuje glavni put kroz muzički katalog:

1. Jedan izvođač može imati nijedan, jedan ili više albuma.
2. Svaki album mora imati jednog izvođača, jer `albums.ArtistId` nije `NULL`.
3. Jedan album može imati više numera.
4. `tracks.AlbumId` je nullable, pa šema dozvoljava numeru bez albuma. U
   trenutno proverenoj referentnoj bazi sve numere imaju album; to je osobina
   ovih podataka, ne obaveza koju nameće šema.
5. Izvođač numere se u ovoj šemi dobija spajanjem numere sa albumom, pa
   albumom sa izvođačem. `tracks` nema sopstveni `ArtistId`.

Ovaj model podrazumeva jedan glavni izvođač po albumu. Ako album može da ima
više izvođača, kasnije u vodiču je prikazana posredna tabela kao alternativa.

### Žanr i tip medija

`genres` i `media_types` su referentne tabele: umesto da se tekstualni žanr ili
format ponavlja u svakoj numeri, `tracks` čuva ID-jeve. Tako, na primer,
promena naziva žanra može da se uradi na jednom mestu.

Trenutna šema dozvoljava `tracks.GenreId` da bude `NULL`, ali zahteva
`tracks.MediaTypeId`. To su različita poslovna pravila:

- za žanr može biti prihvatljivo da još nije poznat ili da nije dodeljen;
- po ovom modelu svaka numera mora imati klasifikovan tip medija.

### Liste pesama: zašto postoji `playlist_track`

Jedna lista može da sadrži mnogo numera, a ista numera može da se pojavi u
više lista. To je M:N veza:

```text
playlists 1 ──< playlist_track >── 1 tracks
```

Svaki red u `playlist_track` povezuje tačno jednu listu sa tačno jednom
numerom. Složeni primarni ključ `(PlaylistId, TrackId)` sprečava da se isti
par liste i numere unese dvaput. Bez posredne tabele ne bi bilo dobro čuvati
više `TrackId` vrednosti u jednoj koloni ili ponavljati celu listu u `tracks`.

### Računi: zaglavlje i stavke

`invoices` je zaglavlje računa: kupac, datum, adresa za naplatu i ukupni iznos.
`invoice_items` su pojedinačni redovi računa: koja je numera prodata, po kojoj
ceni i u kojoj količini.

- Jedan kupac može imati nula ili više računa; svaki račun pripada tačno
  jednom kupcu.
- Jedan račun može imati nula ili više stavki; svaka stavka pripada tačno
  jednom računu.
- Jedna numera može se pojaviti u mnogo stavki računa; svaka stavka se odnosi
  na tačno jednu numeru.

`invoice_items` nije samo spojna tabela. U njoj su i poslovni podaci:
`UnitPrice` i `Quantity`. Cena stavke predstavlja cenu u trenutku prodaje.
Ako se `tracks.UnitPrice` kasnije promeni, cena istorijskog računa ne treba
automatski da se promeni.

Adresa za naplatu je takođe sačuvana na računu, iako kupac ima adresu u
`customers`. To može biti namerni istorijski snimak adrese koja je korišćena
za konkretnu kupovinu; ako bi se uvek čitala samo trenutna adresa kupca,
promena profila mogla bi da promeni prikaz starog računa.

`invoices.Total` čuva zbir na nivou računa. To olakšava čitanje iznosa, ali
znači da taj zbir treba održavati u skladu sa stavkama. Šema sama ne garantuje
da je `Total` jednak zbiru `UnitPrice * Quantity`; aplikacija, transakcija ili
druga logika mora da održava tu doslednost.

### Kupci i zaposleni

`customers.SupportRepId` pravi opcionu vezu od kupca ka zaposlenom:

- kupac može trenutno da nema dodeljenog predstavnika (`SupportRepId IS NULL`);
- jedan zaposleni može biti predstavnik za više kupaca.

`employees.ReportsTo` pravi self-reference:

- jedan zaposleni može da izveštava najviše jednog rukovodioca;
- jedan rukovodilac može imati mnogo neposredno podređenih zaposlenih;
- `ReportsTo IS NULL` može označiti najvišeg rukovodioca.

Strani ključ proverava da rukovodilac postoji, ali sam po sebi ne sprečava da
zaposleni bude postavljen za sopstvenog rukovodioca ili da se napravi ciklus u
hijerarhiji. Za takva pravila treba dodatna validacija.

---

## 3. Veze u jednoj preglednoj listi

U tabeli strelica ide od roditelja ka detetu; FK je uvek naveden na strani
deteta.

| Roditelj → dete | FK u detetu | Šta važi za svaki red deteta |
| --- | --- | --- |
| `artists` → `albums` | `albums.ArtistId` (`NOT NULL`) | Svaki album ima tačno jednog postojećeg izvođača. |
| `albums` → `tracks` | `tracks.AlbumId` (nullable) | Numera ima nula ili jedan album; album može imati više numera. |
| `genres` → `tracks` | `tracks.GenreId` (nullable) | Numera ima nula ili jedan žanr; žanr može imati više numera. |
| `media_types` → `tracks` | `tracks.MediaTypeId` (`NOT NULL`) | Svaka numera ima tačno jedan postojeći tip medija. |
| `employees` → `customers` | `customers.SupportRepId` (nullable) | Kupac ima nula ili jednog predstavnika; zaposleni može biti dodeljen mnogim kupcima. |
| `employees` → `employees` | `employees.ReportsTo` (nullable) | Zaposleni ima nula ili jednog rukovodioca; rukovodilac može imati više podređenih. |
| `customers` → `invoices` | `invoices.CustomerId` (`NOT NULL`) | Svaki račun ima tačno jednog kupca; kupac može imati više računa. |
| `invoices` → `invoice_items` | `invoice_items.InvoiceId` (`NOT NULL`) | Svaka stavka je na jednom računu; račun može imati više stavki. |
| `tracks` → `invoice_items` | `invoice_items.TrackId` (`NOT NULL`) | Svaka stavka navodi jednu numeru; numera može biti prodata mnogo puta. |
| `playlists` → `playlist_track` | `playlist_track.PlaylistId` (`NOT NULL`) | Svaki red posredne tabele pripada jednoj listi. |
| `tracks` → `playlist_track` | `playlist_track.TrackId` (`NOT NULL`) | Svaki red posredne tabele povezuje jednu numeru sa listom. |

Poslednja dva reda zajedno čine M:N vezu `playlists` ↔ `tracks`.

---

## 4. Kako čitati dijagram

U [ER dijagramu](./ERD.drawio) pronađi tabelu i prati liniju FK veze:

1. Potraži PK u roditeljskoj tabeli i odgovarajući FK u detetu.
2. Proveri da li je FK nullable ili `NOT NULL`.
3. Pročitaj oznaku kardinalnosti sa obe strane, ne samo „jedan-prema-više“.
4. Za M:N vezu pronađi posrednu tabelu; u Chinook-u je to
   `playlist_track`.

Oznaka poput `1 : 0..N` znači da roditelj može imati nula do mnogo dece.
Ona **ne** znači da dete mora da postoji. Da li dete mora imati roditelja
proverava se na strani FK: nullable kolona dopušta nula roditelja, a `NOT
NULL` zahteva jedan.

Dijagram pokazuje model, a ne redosled kojim je neko nekada napravio tabelu.
Ni izlaz `.schema` ne treba tumačiti kao jedini ispravan redosled. Prikaz
postojeće šeme ne beleži pouzdano nameravani nastavni redosled; redosled treba
izvesti iz zavisnosti FK-jeva.

---

## 5. Kojim redosledom kreirati tabele?

### Ako tek učiš: počni sa `artists` pa `albums`

Kao prvu vežbu uzmi `artists`, pa dodaj `albums`:

1. `artists` nema FK ka drugoj tabeli, pa je dobar roditeljski početak.
2. `albums` dodaje obavezni `ArtistId` FK ka `artists`.
3. Veza jasno pokazuje osnovni obrazac 1:N: jedan roditelj, više mogućih
   redova deteta.

To je dobar početak za razumevanje PK/FK, ali nije jedini validan redosled za
celu Chinook šemu.

### Jedan ispravan redosled za svih 11 tabela

Pravilo je: **napravi tabelu na koju se FK poziva pre tabele koja sadrži taj
FK**. Jedan praktičan redosled, isti kao u PostgreSQL fajlu
[`schema.sql`](../../postgresql_for_beginners/chinook/schema.sql), jeste:

| Korak | Tabele | Zašto sada? |
| ---: | --- | --- |
| 1 | `artists`, `employees`, `genres`, `media_types`, `playlists` | To su početne tabele bez FK-ja ka drugoj tabeli. `employees` ima self-FK `ReportsTo`, koji može da se definiše u istoj tabeli. |
| 2 | `albums`, `customers` | `albums` zahteva `artists`; `customers` može da referencira `employees`. |
| 3 | `tracks`, `invoices` | `tracks` zahteva `albums`, `genres` i `media_types`; `invoices` zahteva `customers`. Ove dve grane su nezavisne jedna od druge. |
| 4 | `invoice_items`, `playlist_track` | `invoice_items` zahteva `invoices` i `tracks`; `playlist_track` zahteva `playlists` i `tracks`. |
| 5 | Indeksi na FK kolonama | Tabele već postoje; indeks može da podrži spajanja, pretragu i provere veza. |

Zavisnosti se mogu čitati i ovako:

```text
artists ──> albums ──> tracks <── genres
                              <── media_types

employees ──> customers ──> invoices ──> invoice_items <── tracks
     ^
     └── ReportsTo (self-reference)

playlists ──> playlist_track <── tracks
```

Ovo je **jedan** topološki redosled, ne jedini. Na primer, `genres`,
`media_types`, `playlists` i `artists` mogu međusobno da se kreiraju bilo
kojim redom. `albums` i `customers` mogu da se zamene kada su njihovi roditelji
već kreirani. `tracks` i `invoices` takođe mogu da se zamene kada su njihove
zavisnosti spremne. Posredne tabele čekaju da postoje obe njihove roditeljske
tabele.

U PostgreSQL-u ciljana tabela mora postojati kada se dodaje FK ograničenje.
SQLite može dozvoliti da se prvo deklariše FK ka tabeli koja još nije kreirana,
ali takav redosled je manje jasan i ne prenosi se direktno na PostgreSQL.
Za učenje i prenosivu proceduru koristi roditelj-prvo.

### Kreiranje šeme nije isto što i unos redova

`CREATE TABLE` pravi praznu strukturu; `INSERT` unosi podatke. I pri unosu
redova uglavnom važi roditelj-prvo:

1. Unesi izvođača pre albuma koji ga navodi.
2. Unesi žanrove i tipove medija pre numera koje ih koriste.
3. Unesi kupca pre njegovog računa.
4. Unesi račun i numeru pre stavke koja povezuje oba.
5. Unesi listu i numeru pre reda u `playlist_track`.

Kod zaposlenih prvo unesi rukovodioca, zatim zaposlenog koji ga referencira.
Prvi zaposleni u hijerarhiji može imati `ReportsTo = NULL`. Ako su podaci
raspoređeni drugim redom, moguće je prvo uneti dozvoljenu `NULL` vrednost pa
kasnije postaviti rukovodioca, ali samo kada poslovno pravilo i ograničenja to
dopuštaju.

SQLite proverava FK-jeve samo kada je FK provera uključena za konekciju
(`PRAGMA foreign_keys = ON`). PostgreSQL ih proverava standardno. U oba
slučaja postojeća šema može sadržati definiciju FK-ja iako alat ili konekcija
trenutno ne sprovodi proveru.

### Brisanje i indeksi

Sva FK pravila u ovoj Chinook šemi koriste `ON DELETE NO ACTION` i
`ON UPDATE NO ACTION`. Zbog toga brisanje roditelja koji ima povezanu decu
može biti odbijeno dok se zavisni redovi ne uklone ili prevežu. Za brisanje
redova polazi se uglavnom obrnutim smerom: najpre zavisne stavke, zatim račun,
pa tek onda roditelj. Ne koristi `CASCADE` olako — na primer, automatsko
brisanje stavki računa može ukloniti istoriju prodaje.

Primarni i jedinstveni ključevi imaju indeks koji podržava njihovu jedinstvenost,
ali strani ključ sam po sebi ne garantuje da postoji indeks na koloni deteta.
Chinook šema zato eksplicitno pravi indekse poput `IFK_AlbumArtistId` i
`IFK_InvoiceCustomerId`. Indeksi mogu ubrzati spajanja i pronalaženje dece, ali
zauzimaju prostor i dodaju posao pri upisima. Oni ne zamenjuju FK ograničenje:
indeks ubrzava pristup, FK štiti ispravnost veze.

---

## 6. Koje druge varijante modela postoje?

Model zavisi od poslovnih pravila. Nemoj menjati odnos samo zato što je druga
struktura moguća; prvo odluči šta podaci treba da dozvole.

### Više izvođača po albumu

Sada `albums.ArtistId` znači da album ima jednog glavnog izvođača. Ako album
može imati više izvođača, dodaje se spojna tabela, na primer
`album_artists(AlbumId, ArtistId, Role)`, sa FK-jima ka `albums` i `artists`.
Primarni ključ može biti `(AlbumId, ArtistId)`.

**Dobitak:** kompilacije i saradnje modeluju se direktno, bez niza imena u
jednoj koloni ili dupliranja albuma. **Cena:** upiti za prikaz izvođača albuma
koriste dodatni JOIN, a aplikacija mora odlučiti šta znači primarni izvođač.
Ako saradnja važi samo za pojedinačnu numeru, slična tabela `track_artists`
može biti preciznija od `album_artists`.

### Više žanrova ili formata po numeri

`tracks.GenreId` dozvoljava najviše jedan žanr. Ako je dozvoljeno više žanrova
po numeri, koristi spojnu tabelu `track_genres(TrackId, GenreId)`. Time se
dodaje fleksibilnost, ali i dodatni JOIN i tabela veza.

`tracks.MediaTypeId` trenutno zahteva jedan tip medija po numeri. Ako ista
snimljena numera postoji u više formata, možeš odvojiti logičku numeru od
fajlova/izdanja i držati dostupne formate u posebnoj tabeli. Time se izbegava
ponavljanje naslova, kompozitora i trajanja za svaki format, ali model postaje
složeniji.

### Redosled i ponavljanje numera u plejlisti

Trenutni PK `(PlaylistId, TrackId)` sprečava ponavljanje iste numere u istoj
listi, a tabela nema kolonu za redosled. Ako plejlista ima uređen sled,
dodaj `Position` i ograničenje poput `UNIQUE(PlaylistId, Position)`.

Ako ista numera može da se pojavi više puta u jednoj listi, složeni ključ
`(PlaylistId, TrackId)` više nije odgovarajući identitet zapisa. Može se
koristiti `PlaylistTrackId` kao PK ili `(PlaylistId, Position)` kao PK, uz FK
ka listi i numeri. **Dobitak:** možeš sačuvati redosled i ponovljena
pojavljivanja; **cena:** aplikacija mora održavati pozicije pri premeštanju
stavki.

### Više predstavnika podrške ili istorija dodela

`customers.SupportRepId` opisuje jednog trenutnog predstavnika po kupcu.
Ako kupac može imati više predstavnika ili je potrebna istorija ko je bio
zadužen tokom kog perioda, napravi spojnu tabelu kao
`customer_support_reps(CustomerId, EmployeeId, AssignedFrom, AssignedTo)`.
To je fleksibilnije i čuva istoriju, ali zahteva dodatna pravila da se ne
dodele preklapajući intervali ako to nije dozvoljeno.

### Jedan-prema-jedan

Chinook nema očiglednu 1:1 vezu. Na primer, odvojena tabela
`customer_profiles` mogla bi imati `CustomerId` kao FK i istovremeno PK.
Kombinacija PK/FK (ili FK sa `UNIQUE`) ograničava svaki profil na jednog
kupca, a svakog kupca na najviše jedan profil. To ima smisla kada su podaci
opciono dostupni ili posebno zaštićeni; ako profil uvek postoji i koristi se
zajedno sa kupcem, zasebna tabela može biti nepotrebna.

### Ograničenja za kvalitet podataka

Ograničenja sprovode poslovna pravila u bazi, tako da ih ne može zaobići drugi
program koji upisuje u iste tabele:

- `NOT NULL` zahteva vrednost.
- `UNIQUE` sprečava duplikate u jednoj koloni ili kombinaciji kolona.
- `CHECK (Quantity > 0)` može zabraniti nultu ili negativnu količinu.
- `CHECK (UnitPrice >= 0)` može zabraniti negativnu cenu.
- FK sprečava vezu ka nepostojećem roditelju, kada se FK proverava.

Dodavanje `UNIQUE(Email)` bi sprečilo duplirane email adrese samo ako to zaista
predstavlja pravilo aplikacije; trenutna referentna šema `Email` označava kao
`NOT NULL`, ali ga ne označava kao `UNIQUE`. Isto tako, kolona ne treba da
postane `NOT NULL` samo zato što trenutno nema `NULL` redova.

U trenutnoj referentnoj bazi `tracks.Composer` ima 978 `NULL` vrednosti, a
jedan zaposleni nema rukovodioca (`ReportsTo IS NULL`). `SupportRepId`,
`AlbumId` i `GenreId` dozvoljavaju `NULL` po šemi, iako nijedan red u ovoj
kopiji trenutno nema te vrednosti. Zato bi postavljanje
`Composer NOT NULL` ili `ReportsTo NOT NULL` pokvarilo značenje postojećih
podataka. Nasuprot tome, `tracks.AlbumId` i `tracks.GenreId` su nullable u
šemi, iako trenutno nema numera bez albuma ili žanra. To pokazuje razliku
između **pravila šeme** i **trenutnog sadržaja tabele**. Pre dodavanja
ograničenja proveri podatke i potvrdi poslovno pravilo.

### Brisanje sa `CASCADE` ili zaštita istorije

U trenutnoj šemi je `NO ACTION`: baza neće automatski obrisati zavisne redove.
Za čistu spojnu tabelu poput `playlist_track`, `ON DELETE CASCADE` može biti
praktičan — brisanje plej liste automatski ukloni njene veze ka numerama.
Međutim, brisanje numere koja se pojavljuje u `invoice_items` ne bi trebalo
automatski da ukloni istorijske stavke računa. Tu su zaštita (`NO ACTION`) ili
poslovni obrazac kao što je „povuci iz prodaje“ često bolji od kaskadnog
brisanja.

### Denormalizacija i istorijski snimci

Normalizacija smanjuje ponavljanje podataka: žanr ili ime izvođača čuva se na
jednom mestu i referencira preko ID-ja. Ipak, neke namerne kopije imaju
poslovni smisao. Cena u `invoice_items` i adresa za naplatu u `invoices` mogu
biti istorijski snimci; menjanje trenutne cene ili adrese kupca ne treba
prepisati prošlu prodaju.

`invoices.Total` je izvediv iz stavki, ali je sačuvan na računu. To može
pojednostaviti prikaz računa, ali se total mora ažurirati u istoj transakciji
kao i stavke ili proveravati kontrolnim upitom. Ako se total uvek računa iz
stavki, izbegava se dupliranje, ali se računanje ponavlja pri čitanju.

---

## 7. Kako veze koriste SQL upiti

Ovo je SQLite verzija upita za album i izvođača:

```sql
SELECT
    al.AlbumId,
    al.Title,
    ar.Name AS ArtistName
FROM albums AS al
JOIN artists AS ar
    ON ar.ArtistId = al.ArtistId
ORDER BY al.AlbumId
LIMIT 5;
```

FK je `albums.ArtistId`, zato je uslov `ar.ArtistId = al.ArtistId`. Rezultat
ima po jedan red za svaki album koji se spaja sa svojim izvođačem.

U PostgreSQL kopiji su nazivi kolona `snake_case`:

```sql
SELECT
    al.album_id,
    al.title,
    ar.name AS artist_name
FROM albums AS al
JOIN artists AS ar
    ON ar.artist_id = al.artist_id
ORDER BY al.album_id
LIMIT 5;
```

Za putanju od numere do izvođača spoji `tracks` sa `albums`, pa sa `artists`.
Pošto je `tracks.AlbumId` opcion, `LEFT JOIN` čuva i numeru bez albuma,
ako takva postoji:

```sql
SELECT
    t.TrackId,
    t.Name AS TrackName,
    al.Title AS AlbumTitle,
    ar.Name AS ArtistName
FROM tracks AS t
LEFT JOIN albums AS al
    ON al.AlbumId = t.AlbumId
LEFT JOIN artists AS ar
    ON ar.ArtistId = al.ArtistId
ORDER BY t.TrackId
LIMIT 5;
```

Za M:N vezu `playlists` ↔ `tracks` neophodno je proći kroz `playlist_track`:

```sql
SELECT
    p.Name AS PlaylistName,
    t.Name AS TrackName
FROM playlists AS p
JOIN playlist_track AS pt
    ON pt.PlaylistId = p.PlaylistId
JOIN tracks AS t
    ON t.TrackId = pt.TrackId
WHERE p.PlaylistId = 1
ORDER BY t.TrackId;
```

`JOIN` ne menja tabele; on sastavlja rezultat prema FK vrednostima. Ako
roditelj ima mnogo dece, rezultat može imati više redova za tog roditelja —
to je očekivano kod 1:N i M:N veza.

---

## 8. Bezbedan plan vežbanja

1. Pogledaj [ERD.drawio](./ERD.drawio) i pronađi `artists` i `albums`.
2. Za svaku vezu naglas reci: koja tabela sadrži FK, da li FK može biti
   `NULL`, i koliko roditelja/dece jedan red može imati.
3. Proveri SQLite definiciju bez menjanja baze:

   ```sql
   PRAGMA table_info(albums);
   PRAGMA foreign_key_list(albums);
   ```

4. Izvrši upit za `albums` i `artists` nad read-only referentnom bazom.
5. Napravi svoju prvu probnu verziju `artists` i `albums` u zasebnoj
   memorijskoj ili radnoj bazi, pa proveri ponašanje FK-ja.
6. Dodaj `genres`, `media_types` i `tracks`, zatim `playlists` i
   `playlist_track`.
7. Napravi prodajnu granu `employees` → `customers` → `invoices` →
   `invoice_items` i proveri koji redosled FK-jevi zahtevaju.
8. Tek potom eksperimentiši sa `CHECK`, `UNIQUE`, nullable kolonama,
   indeksima ili `ON DELETE` pravilima.

Kada dodaješ promenu postojećoj bazi, prvo proveri da li postojeći redovi
zadovoljavaju novo pravilo. Napravi posebnu kopiju, migraciju testiraj na njoj,
i tek onda razmatraj primenu na podatke koje želiš da sačuvaš. Uputstvo za
SQLite ključeve i ograničenja nalazi se u
[lekciji 03/01](../03_creating_database_tables_updating_data_deleting_records/01_sqlite_constraints.md).

## Najvažnije za sada

- Počni od roditeljske tabele; FK se nalazi u tabeli deteta.
- `NOT NULL` uz FK znači da svaki red deteta mora imati roditelja; FK ne
  zahteva da roditelj ima dete.
- Za M:N koristi spojnu tabelu; `playlist_track` je konkretan primer.
- `invoice_items` je spoj između računa i numere, ali nosi i cenu i količinu.
- Ne postoji samo jedan pravilan redosled: poštuj zavisnosti i permutuj
  nezavisne tabele.
- Šema određuje šta je dozvoljeno; trenutni podaci ne moraju pokazivati sve
  slučajeve koje šema dozvoljava.
- Promena ograničenja, kardinalnosti ili brisanja je poslovna odluka sa
  posledicama po upise, istoriju, upite i održavanje.

## Veza sa SQLAlchemy 2.0

U SQLAlchemy modelu `ForeignKey` opisuje vezu na nivou šeme, a
`relationship()` olakšava kretanje između Python objekata. `relationship()`
sam po sebi ne zamenjuje FK ograničenje u bazi:

```python
artist_id: Mapped[int] = mapped_column(
    "ArtistId",
    ForeignKey("artists.ArtistId"),
)
artist: Mapped[Artist] = relationship(back_populates="albums")
```

SQLite ORM model mapira Python atribut `artist_id` na fizičku kolonu
`ArtistId`; PostgreSQL model može koristiti fizički naziv `artist_id`.
Pogledaj [SQLite `sqlalchemy_chinook`](../sqlalchemy_chinook/README.md) i
[SQLAlchemy PostgreSQL Chinook](../../postgresql_for_beginners/sqlalchemy_postgresql_chinook/README.md).
Ovi modeli opisuju postojeću šemu; nemoj pozivati `create_all()` nad
referentnom bazom kao način da je menjaš ili „sinhronizuješ“.
