# Dan 11 — Čitanje i manipulisanje podacima

## Cilj dana

Danas ponavljamo čitanje rezultata u SQLite CLI-ju i razliku između običnog `SELECT` upita i `SELECT DISTINCT`. Važno je da razlikuješ prikaz reda po redu iz tabele od prikaza jedinstvenih vrednosti i da znaš kako da očistiš ekran terminala dok radiš u SQLite CLI-ju.

Ovaj dnevnik prati [oblast 02 — čitanje i manipulisanje podacima](../02_retriving_data_and_manipulating_data/README.md) i dopunjuje [prethodni vodič za vežbe](./dan_06_retriving_data_and_manipulating_data_vezbe.md). Radne upite čuvaj u odgovarajućim `.sql` fajlovima u [playground/sql/](../playground/sql/).

---

## 1. Bezbedan način rada

Primeri nad `albums` koriste lokalnu Chinook kopiju. Otvori je iz korena repozitorijuma u read-only režimu:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

Komande koje počinju tačkom, kao što su `.shell` i `.read`, unose se u SQLite CLI prompt, a ne u Bash prompt. Ako nisi siguran u dostupne komande, prikaži pomoć pomoću `.help`.

---

---

## 2. Pitanja i odgovori

### Pitanje 1 — Da li se u SQLite CLI-ju može očistiti sadržaj terminala?

**Odgovor:** Da. Na Linuxu, uključujući WSL, u SQLite CLI promptu unesi:

```text
.shell clear
```

SQLite CLI pokreće `clear` kao komandu sistemske ljuske. Ovo očisti samo trenutno vidljiv prikaz terminala — **ne briše bazu, istoriju upita niti rezultate sačuvane u fajlu**.

U mnogim terminalima radi i prečica `Ctrl+k` i `Ctrl+L`. To je prečica terminala ili readline-a, a ne SQL naredba; ponašanje može zavisiti od terminala i podešavanja.

`sqlite3` pokrenut u `bash` terminalu poštuje prečicu `Ctrl+k` **koja inače čisti ekran terminala i kada nije u SQLite CLI-ju**. Na Windows komandnom promptu odgovarajuća komanda je `cls`, dok je u WSL-u uobičajeno `clear`.

Ako `.shell clear` ne radi, proveri da li je komanda `clear` dostupna u okruženju i da li SQLite CLI radi u interaktivnom terminalu. Komanda zavisi od operativnog sistema i okruženja.

---

### Pitanje 2 — Zašto `SELECT ArtistId FROM albums;` i `SELECT DISTINCT ArtistId FROM albums;` ne vraćaju isti broj redova?

**Odgovor:** U trenutnoj Chinook kopiji **ne vraćaju isti broj redova**:

```sql
SELECT ArtistId
FROM albums;
```

Vraća **347 redova**, po jedan za svaki album.

```sql
SELECT DISTINCT ArtistId
FROM albums;
```

Vraća **204 reda**, po jedan za svakog različitog izvođača koji ima album. Jedan izvođač može imati više albuma, pa se njegov `ArtistId` ponavlja u prvom upitu. `DISTINCT` uklanja te ponovljene vrednosti iz rezultata; ne menja podatke u tabeli.

Brojeve možeš proveriti jednim upitom:

```sql
SELECT
    COUNT(*) AS album_rows,
    COUNT(DISTINCT ArtistId) AS distinct_artist_ids
FROM albums;
```

Očekivani rezultat u ovoj kopiji je:

| album_rows | distinct_artist_ids |
| ---------: | ------------------: |
|        347 |                 204 |

Prethodno objašnjenje u lekciji tvrdilo je da su svi `ArtistId`-ovi jedinstveni i da zato upiti vraćaju isti broj redova. To nije tačno za ovu tabelu: `albums.ArtistId` povezuje album sa izvođačem i može se ponoviti za više albuma istog izvođača. Objašnjenje je ispravljeno u [lekciji `SELECT`](../02_retriving_data_and_manipulating_data/01_sqlite_select_statement.md).

---

### Pitanje 3 — Kada bi `SELECT` i `SELECT DISTINCT` mogli da vrate isti broj redova?

**Odgovor:** Kada se vrednost izabrane kolone već ne ponavlja u ulaznim redovima, `DISTINCT` nema duplikate koje bi uklonio, pa broj redova može ostati isti. To nije slučaj sa `albums.ArtistId` u Chinook kopiji.

Imaj na umu da isti broj redova ne mora značiti i isti **redosled**. Bez `ORDER BY`, SQL ne garantuje redosled izlaznih redova — ni za običan `SELECT`, ni za `SELECT DISTINCT`.

---

### Pitanje 4 — Na koje kolone se odnosi `DISTINCT` kada izaberem više od jedne?

**Odgovor:** `DISTINCT` poredi celu kombinaciju izabranih kolona. Na primer:

```sql
SELECT DISTINCT ArtistId, Title
FROM albums;
```

Uklanja samo ponovljene parove `(ArtistId, Title)`. Ne znači „izaberi jedinstven `ArtistId`, pa proizvoljno prikaži jedan naslov“. Ako se isti `ArtistId` pojavi uz različite naslove, svaki par ostaje u rezultatu. Ako ti trebaju samo izvođači, izaberi samo `ArtistId`.

---

### Pitanje 5 — Kako se `NULL` ponaša u `SELECT DISTINCT` u odnosu na `COUNT(DISTINCT ...)`?

**Odgovor:** `SELECT DISTINCT kolona` zadržava najviše jedan red sa `NULL`, jer uklanja ponovljene vrednosti u rezultatu. `COUNT(DISTINCT kolona)` broji samo različite vrednosti koje nisu `NULL`, pa `NULL` ne doprinosi broju.

U trenutnoj Chinook kopiji nema nijednog `NULL` u `albums.ArtistId`, zato je broj redova koji vraća `SELECT DISTINCT ArtistId` jednak vrednosti `COUNT(DISTINCT ArtistId)`, odnosno 204. U drugim tabelama ili podacima proveri `NULL` posebno:

```sql
SELECT
    COUNT(*) AS album_rows,
    COUNT(ArtistId) AS non_null_artist_ids,
    COUNT(DISTINCT ArtistId) AS distinct_non_null_artist_ids
FROM albums;
```

Izlaz narednog upita prikazuje ukupan broj redova u tabeli `albums`, broj redova sa ne-NULL vrednostima u koloni `ArtistId` i broj različitih ne-NULL vrednosti u koloni `ArtistId`.

```sql
╭────────────┬─────────────────────┬──────────────────────╮
│ album_rows │ non_null_artist_ids │ distinct_non_null... │
╞════════════╪═════════════════════╪══════════════════════╡
│        347 │                 347 │                  204 │
╰────────────┴─────────────────────┴──────────────────────╯
```

Pošto ovde nema `NULL` vrednosti u `ArtistId`, ovaj rezultat ne pokazuje razliku u njihovom prisustvu. Kada bi ih bilo, `SELECT DISTINCT ArtistId` vratio bi i jedan red sa `NULL`, dok bi `COUNT(DISTINCT ArtistId)` brojio samo različite vrednosti koje nisu `NULL`.

U izrazu `COUNT(*)`, `*` ne znači da se pojedinačno broje sve kolone ili sve njihove vrednosti: ovaj oblik broji ulazne redove, uključujući redove sa `NULL` vrednostima. Nasuprot tome, `COUNT(kolona)` broji samo redove gde vrednost te kolone nije `NULL`, pa je ovde jednak ukupnom broju redova jer u `ArtistId` nema `NULL` vrednosti. Detaljnije poređenje sa primerom nalazi se u pitanju 13.

---

### Pitanje 6 — Da li su nazivi kolona u SQLite-u osetljivi na velika i mala slova?

**Odgovor:** SQLite ne razlikuje velika i mala ASCII slova u nazivima identifikatora, kao što su imena kolona i tabela. To nije posebno pravilo za nazive od jedne reči: `Name`, `name` i `NAME` upućuju na istu kolonu bez obzira na to da li je ime kratko, dugo ili navodnicima ograničeno.

Zato sledeći izbori čitaju istu kolonu `tracks.Name`:

```sql
SELECT Name, name, NAME, "Name"
FROM tracks
ORDER BY TrackId
LIMIT 1;
```

U rezultatima ćeš videti istu vrednost u svakoj od četiri kolone. SQLite CLI može prikazati `Name` kao naziv zaglavlja i kada si upisao `name`, jer se kolona u šemi zove `Name`. Ako želiš drugačije zaglavlje rezultata, daj izrazu alias, na primer `name AS lowercase_name`.

Dupli navodnici označavaju identifikator — korisni su kada naziv sadrži razmake ili je rezervisana reč — ali ne čine poređenje naziva osetljivim na velika i mala slova. To je nezavisno od vrednosti tekstualnih podataka: poređenje stringova, poput `'Rock' = 'rock'`, po podrazumevanoj `BINARY` kolaciji je osetljivo na velika i mala slova. Kolacija `NOCASE` menja to ponašanje za ASCII slova:

```sql
SELECT
    'Rock' = 'rock' AS binary_comparison,
    'Rock' COLLATE NOCASE = 'rock' AS nocase_comparison;
```

Rezultat je `0 | 1`. Dakle, razlikuj **ime kolone** (`Name`) od **vrednosti u koloni** (`'Rock'`): pravilo koje važi za identifikatore ne znači da su tekstualni podaci automatski neosetljivi na veličinu slova.

---

### Pitanje 7 — Kako obrisati sve tabele iz `sandbox.db` u SQLite CLI-ju?

**Odgovor:** `DELETE FROM tabela;` briše redove, ali ostavlja tabelu i njenu strukturu. Za uklanjanje same tabele i svih njenih podataka koristi se `DROP TABLE`.

U proveri tekuće `sandbox.db` kopije pronađene su dve korisničke tabele: `reading_notes` i `user`. Njihovo postojanje možeš proveriti u SQLite CLI-ju pomoću `.tables` ili `PRAGMA table_list;`. Imena se mogu razlikovati ako si u međuvremenu dodao ili uklonio tabele.

Ako CLI još nije otvoren, iz korena repozitorijuma otvori **upravo sandbox bazu**, bez opcije `-readonly`:

```bash
sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/databases/sandbox.db
```

U SQLite CLI promptu prvo proveri aktivnu bazu i tabele:

```text
.databases
.tables
```

Proveri da putanja pod `main` zaista pokazuje na `sandbox.db`, a ne na Chinook ili bazu aplikacije. Brisanje tabele uklanja njene podatke i strukturu, zajedno sa indeksima i triggerima koji pripadaju toj tabeli. Napravi rezervnu kopiju ako ti podaci mogu zatrebati.

Za trenutno zatečene dve tabele unesi:

```sql
BEGIN;
DROP TABLE main.reading_notes;
DROP TABLE main."user";
```

Zatim proveri `.tables`. Ako želiš da poništiš promene pre potvrde, unesi `ROLLBACK;`. Ako si siguran da želiš da ih trajno ukloniš, unesi `COMMIT;` i ponovo proveri `.tables`. Posle `COMMIT`-a `ROLLBACK` više ne može da vrati tabele.

Ovaj primer uklanja navedene dve tabele, ne automatski sve buduće tabele. SQLite nema opštu CLI komandu `.drop-all-tables`; za druge tabele potrebne su odgovarajuće `DROP TABLE` naredbe. Sistemske tabele čija imena počinju sa `sqlite_` nisu obične korisničke tabele i ne treba ih ručno brisati. Pogledi su zasebni objekti i uklanjaju se sa `DROP VIEW`, ako to zaista želiš.

Ako postoje strani ključevi, zavisnosti ili virtuelne tabele, redosled i postupak mogu biti drugačiji; pregledaj šemu i zavisnosti pre brisanja. U ovoj proveri nijedna od navedene dve tabele nema definisan strani ključ.

---

### Pitanje 8 — Kako `ASC` i `DESC` sortiraju tekst i koja Python funkcija pokazuje kod znaka?

**Odgovor:** `ASC` znači rastući, a `DESC` opadajući redosled. Kod teksta „manje“ i „veće“ određuju pravila poređenja, odnosno **kolacija**. U SQLite-u, ako izraz ili kolona ne određuju drugačiju kolaciju, koristi se `BINARY`: za sledeća ASCII slova velika dolaze pre malih.

```sql
WITH slova(vrednost) AS (
    VALUES ('a'), ('Z'), ('A'), ('z')
)
SELECT vrednost
FROM slova
ORDER BY vrednost COLLATE BINARY ASC;
```

Rezultat je `A`, `Z`, `a`, `z`. Ako u istom upitu promeniš `ASC` u `DESC`, redosled je `z`, `a`, `Z`, `A`. `ASC` je podrazumevan kada ne navedeš smer.

Python poredi stringove leksikografski, po Unicode kodnim tačkama: poredi znakove sleva nadesno, do prve razlike; ako je jedan string prefiks drugog, kraći ide prvi. Funkcija koju tražiš verovatno je **`ord()`**, koja vraća kodnu tačku jednog znaka; `chr()` vraća znak za zadatu kodnu tačku:

```python
print(ord("A"), ord("Z"), ord("a"), ord("z"))
# 65 90 97 122

print(chr(65))  # A
print(sorted(["a", "Z", "A", "z"]))
# ['A', 'Z', 'a', 'z']
print(sorted(["a", "Z", "A", "z"], reverse=True))
# ['z', 'a', 'Z', 'A']
```

Na primer, `"Bob" < "alice"` je `True` jer se najpre porede `B` i `a`, a `ord("B")` je manji od `ord("a")`. `"ab" < "abc"` je takođe `True`: prvi string je prefiks drugog.

SQLite nudi i `unicode()` za kodnu tačku **prvog** znaka stringa:

```sql
SELECT unicode('A'), unicode('Z'), unicode('a'), unicode('z');
-- 65 | 90 | 97 | 122
```

Rezultat `ord()` pomaže da razumeš redosled ovog ASCII primera, ali Python i SQLite ne moraju uvek dati isti redosled: SQLite `BINARY` poredi prema bajtovima, dok Python poredi Unicode kodne tačke; SQLite može koristiti i drugačiju kolaciju.

Za sortiranje koje zanemaruje veličinu ASCII slova koristi `COLLATE NOCASE`:

```sql
SELECT TrackId, Name
FROM tracks
ORDER BY Name COLLATE NOCASE ASC, TrackId ASC
LIMIT 10;
```

Ovde `NOCASE` tretira ASCII velika i mala slova kao jednaka pri poređenju; `TrackId` daje stabilan redosled kada su nazivi jednaki prema toj kolaciji. `NOCASE` nije potpuna Unicode kolacija ni srpski rečnički redosled. `NULL` je takođe poseban slučaj: SQLite ga podrazumevano stavlja na početak za `ASC`, a na kraj za `DESC`.

Više o sortiranju i `NULLS FIRST`/`NULLS LAST` nalazi se u [lekciji `ORDER BY`](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md).

---

### Pitanje 9 — Da li svaka kolacija poredi Unicode kodne tačke?

**Odgovor:** Ne nužno. **Unicode kodna tačka** je broj dodeljen znaku, dok je **kolacija** pravilo koje određuje kako se dve tekstualne vrednosti porede. Pravilo može uzeti u obzir i druga svojstva, kao što su velika i mala slova ili jezička pravila.

U Pythonu se stringovi podrazumevano porede leksikografski prema Unicode kodnim tačkama. U SQLite-u ugrađena kolacija `BINARY` poredi tekst po bajtovima, dok `NOCASE` zanemaruje razliku između velikih i malih ASCII slova. To nisu ista pravila:

```sql
SELECT
    unicode('B') AS kod_B,
    unicode('a') AS kod_a,
    'B' < 'a' COLLATE BINARY AS binary_poredjenje,
    'B' < 'a' COLLATE NOCASE AS nocase_poredjenje;
```

Rezultat je `66 | 97 | 1 | 0`, gde `1` znači tačno, a `0` netačno. Uz `BINARY`, `B` dolazi pre `a`. Uz `NOCASE`, porede se kao `b` i `a`, pa `B` ne dolazi pre `a`. Funkcija `unicode()` ovde samo prikazuje kodne tačke; ne određuje automatski koju kolaciju upit koristi.

Dakle, za prethodni ASCII primer vrednosti iz `ord()` korisne su za razumevanje rezultata `BINARY` sortiranja, ali nemoj ih smatrati opštim pravilom za sve kolacije. `ASC` i `DESC` određuju smer sortiranja, a kolacija određuje redosled tekstualnih vrednosti.

---

### Pitanje 10 — Kako da proverim koliko bajtova zauzima znak?

Broj bajtova zavisi od **kodiranja**: isto slovo može imati različit broj bajtova u UTF-8 i UTF-16. Najpre odredi kodiranje koje želiš da ispitaš.

U Pythonu eksplicitno kodiraj string u UTF-8, pa izmeri rezultat:

```python
for znak in ["A", "č", "Ж", "😀"]:
    bajtovi = znak.encode("utf-8")
    print(znak, len(bajtovi), bajtovi.hex().upper())
```

| Znak | Broj bajtova u UTF-8 | Bajtovi u heksadecimalnom zapisu |
| ---- | -------------------: | -------------------------------- |
| `A`  |                    1 | `41`                             |
| `č`  |                    2 | `C4 8D`                          |
| `Ж`  |                    2 | `D0 96`                          |
| `😀` |                    4 | `F0 9F 98 80`                    |

Python ispisuje heksadecimalne cifre spojeno, na primer `C48D`; u tabeli su bajtovi razdvojeni radi čitljivosti. Jedan bajt predstavljaju dve heksadecimalne cifre.

`len("č")` je `1`, jer meri broj kodnih tačaka u Python stringu, dok je `len("č".encode("utf-8"))` `2`, jer meri broj bajtova nakon kodiranja. `ord("č")` vraća kodnu tačku `269`, ne broj bajtova. Jedan vizuelni znak ponekad može biti zapisan pomoću više kodnih tačaka, pa ni broj vidljivih znakova ne mora biti isti kao `len()` stringa.

U SQLite CLI-ju prvo proveri kodiranje baze:

```sql
PRAGMA encoding;
```

Trenutna Chinook kopija koristi `UTF-8`. Zatim možeš proveriti znak:

```sql
SELECT
    unicode('č') AS kodna_tacka,
    length('č') AS broj_kodnih_tacaka,
    length(CAST('č' AS BLOB)) AS broj_bajtova,
    hex(CAST('č' AS BLOB)) AS bajtovi_hex;
```

U UTF-8 bazi rezultat je `269 | 1 | 2 | C48D`. `length()` nad tekstom broji kodne tačke do prvog NUL znaka, dok `length()` nad BLOB vrednošću broji bajtove. Pretvaranje teksta u BLOB koristi kodiranje baze, pa za drugačije kodiranje ne pretpostavljaj iste bajtove ili isti broj.

**Važno za sortiranje:** `BINARY` ne sortira po broju bajtova u tekstu, već poredi njihove vrednosti prema pravilima te kolacije. Na primer, `z` u UTF-8 ima bajt `7A`, a `č` počinje bajtom `C4`; uz `BINARY ASC` zato `z` dolazi pre `č`. Broj bajtova nije isto što i redosled teksta.

---

### Pitanje 11 — Da li su odgovori u proveri razumevanja za `ORDER BY` ispravni?

U [proveri razumevanja lekcije `ORDER BY`](../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md#provera-razumevanja) odgovori **1, 2 i 3 su ispravni**: bez `ORDER BY` nema garantovanog redosleda, podrazumevani smer je `ASC`, a `ORDER BY AlbumId ASC, TrackId DESC` najpre sortira po albumu rastuće, pa unutar istog albuma po numeri opadajuće.

Preostale odgovore treba precizirati ili ispraviti:

4. **Kolona van `SELECT` liste:** u običnom jednostavnom upitu moguće je sortirati po koloni izvora koja nije prikazana. Međutim, tvrdnja da se to može raditi sa **bilo kojom** kolonom u svakom SQL upitu je preširoka: složeni upiti, na primer `UNION`, imaju dodatna pravila za izraze u `ORDER BY`.

5. **Jedinstveni završni ključ:** to je dobar način da se razreše veze između redova koji su jednaki po prethodnim kriterijumima, ako taj ključ zaista jednoznačno razlikuje rezultatne redove. Ne garantuje nepromenjene stranice ako se podaci menjaju između zahteva; nakon `JOIN`-a ključ jedne tabele može se ponavljati u više rezultatnih redova.

6. **Trajni redosled i `NULLS FIRST/LAST`:** `ORDER BY` uređuje rezultat upita, ne uspostavlja garantovan trajni redosled redova u tabeli. Ni `CREATE TABLE ... AS SELECT ... ORDER BY ...` ne garantuje redosled budućih upita bez sopstvenog `ORDER BY`. SQLite podržava `NULLS FIRST` i `NULLS LAST` od verzije **3.30.0**; dodatni izrazi sa `IS NULL` jesu moguća alternativa, ali nisu obavezni u novijim verzijama.

7. **Položaj `NULL`:** podrazumevano se u SQLite-u `NULL` prikazuje **prvi za `ASC`**, a **poslednji za `DESC`**, ne kao najveća vrednost za rastuće sortiranje. Prazan tekst `''` nije `NULL`: kod `BINARY` poređenja dolazi pre nepraznog teksta, ali tekstualni redosled uopšte zavisi od kolacije.

Proveri u SQLite CLI-ju bez menjanja baze:

```sql
WITH vrednosti(v) AS (VALUES (NULL), (''), ('A'))
SELECT quote(v) AS vrednost
FROM vrednosti
ORDER BY v ASC;
```

Očekivani redosled je `NULL`, `''`, `'A'`. Sa `ORDER BY v DESC` je `'A'`, `''`, `NULL`; sa `ORDER BY v ASC NULLS LAST` je `''`, `'A'`, `NULL`. Funkcija `quote()` čini prazan tekst i `NULL` lakše razlikovanim u prikazu.

---

## 3. Kratka provera razumevanja

1. **Šta radi `.shell clear` u SQLite CLI-ju?** Pokreće sistemsku komandu `clear`, koja čisti vidljivi terminalski prikaz; ne menja bazu niti briše istoriju upita.

- `.shell clear` je SQLite CLI dot-komanda koja čisti terminalski prikaz. Može se koristiti kada želimo da osvežimo ekran i uklonimo prethodne rezultate upita iz vidljivog dela terminala. Ova komanda je korisna kada radimo sa velikim brojem upita i želimo čist prikaz za nove rezultate.

2. **Da li je `.shell clear` SQL naredba?**

- **Ne**. To je SQLite CLI dot-komanda. Ne radi ništa sa samom bazom podataka, već samo utiče na prikaz u terminalu.

3. **Koliko redova vraća običan `SELECT ArtistId FROM albums` u trenutnoj kopiji?**

- **347**, po jedan za svaki album. To uključuje sve redove, bez obzira na to da li se `ArtistId` ponavlja ili ne.

4. **Koliko različitih nenultih `ArtistId` vrednosti ima?**

- **204**. To je broj različitih izvođača koji imaju albume u tabeli `albums`, bez obzira na to koliko albuma svaki izvođač ima.

5. **Zašto se `ArtistId` ponavlja u `albums`?**

- **Jedan izvođač može imati više albuma**, pa se `ArtistId` ponavlja u tabeli `albums`.

6. **Da li `DISTINCT` menja tabelu?**

- **Ne menja tabelu**; menja samo redove vraćene u rezultatu upita. Dakle, `DISTINCT` utiče samo na prikaz rezultata, a ne na stvarne podatke u bazi. Ako želimo da trajno uklonimo duplikate, moramo koristiti `DELETE` sa odgovarajućim uslovom ili kreirati novu tabelu sa jedinstvenim redovima.

7. **Šta poredi `SELECT DISTINCT ArtistId, Title`?**

- Poredi cele kombinacije vrednosti `ArtistId` i `Title`, tako da uklanja samo redove koji imaju identične vrednosti u obe kolone. Redovi koji dele isti `ArtistId`, ali imaju različite `Title` vrednosti, neće biti uklonjeni.

8. **Da li je redosled rezultata zagarantovan bez `ORDER BY`?**

- **Ne**. Bez `ORDER BY`, redosled rezultata nije garantovan i može se razlikovati između različitih izvršenja upita. Ako želimo da dobijemo rezultate u određenom redosledu, uvek treba koristiti `ORDER BY`.

9. **Da li `COUNT(DISTINCT ArtistId)` broji `NULL`?**

- **Ne**. `COUNT(DISTINCT ArtistId)` broji samo različite nenulte vrednosti `ArtistId`. Ako postoji `NULL` vrednost u koloni `ArtistId`, ona se neće uračunati u rezultat. Dakle, `NULL` vrednosti se ignorišu prilikom brojanja različitih vrednosti.

10. **Da li je `Name` druga kolona od `name` u SQLite-u?**

- **Ne**. Nazivi identifikatora se ne razlikuju po velikim i malim ASCII slovima. Poređenje tekstualnih vrednosti je zasebno i zavisi od kolacije.

---

## 4. Vežba

U `read-only` Chinook konekciji pokreni:

```sql
SELECT ArtistId
FROM albums
ORDER BY ArtistId;

SELECT DISTINCT ArtistId
FROM albums
ORDER BY ArtistId;
```

**Uporedi broj prikazanih redova i uoči izvođače čiji se ID ponavlja u prvom rezultatu**. Zatim proveri da li višekolonski `DISTINCT` daje isti broj redova:

```sql
SELECT DISTINCT ArtistId, Title
FROM albums
ORDER BY ArtistId, Title;
```

Objasni zašto ovaj poslednji upit uklanja samo identične parove, a ne sve redove koji dele isti `ArtistId`.

**Odgovor:** Poslednji upit uklanja samo identične parove `ArtistId` i `Title`, jer `DISTINCT` funkcioniše na kombinaciji svih kolona navedenih u upitu. Ako dva reda imaju isti `ArtistId`, ali različite `Title` vrednosti, oni se smatraju različitim i neće biti uklonjeni. Dakle, `DISTINCT` ne uklanja sve redove sa istim `ArtistId`, već samo one koji su potpuno identični u svim navedenim kolonama.

---

### Pitanje 12 — Kako umesto `AlbumId` prikazati naziv albuma uz svaku numeru?

U tabeli `tracks` nalazi se `AlbumId`, ali naziv albuma je u tabeli `albums`, u koloni `Title`. Da bi se prikazao uz naziv numere, spoji tabele preko stranog ključa `tracks.AlbumId` i primarnog ključa `albums.AlbumId`:

```sql
SELECT
    t.Name AS "IME PESME",
    t.Composer AS KOMPOZITOR,
    a.Title AS "IME ALBUMA",
    t.TrackId AS "ID PESME"
FROM tracks AS t
LEFT JOIN albums AS a
    ON a.AlbumId = t.AlbumId
ORDER BY t.AlbumId, t.TrackId DESC
LIMIT 40;
```

U `SELECT` listi prikazujemo `a.Title` umesto `t.AlbumId`. `ORDER BY t.AlbumId, t.TrackId DESC` zadržava isto sortiranje kao u prvobitnom upitu: prvo po ID-u albuma, a unutar albuma po ID-u numere opadajuće. Kolona za sortiranje ne mora biti prikazana u rezultatu.

Koristimo `LEFT JOIN` zato što `tracks.AlbumId` dozvoljava `NULL`. Tako bi numera bez pridruženog albuma i dalje ostala u rezultatu, a `IME ALBUMA` bi za nju bilo `NULL`. `INNER JOIN` bi takve numere izostavio. U trenutnoj Chinook kopiji sve numere imaju album, ali `LEFT JOIN` čuva redove ako se podaci kasnije razlikuju.

`t` i `a` su alias-i za tabele `tracks` i `albums`; oni čine jasnim iz koje tabele dolazi svaka kolona. Rezultati i brojevi zavise od podataka, pa je primer prikazan uz `LIMIT 40` radi lakšeg pregleda.

---

### Pitanje 13 — Da li je odgovor na pitanje 5 tačan i da li `COUNT(*)` broji `NULL`?

Suština odgovora na pitanje 5 je tačna: **`SELECT DISTINCT kolona` može vratiti jedan red sa `NULL`, dok `COUNT(DISTINCT kolona)` ne broji `NULL`**. Prethodni primer nad `albums.ArtistId`, međutim, nema `NULL` vrednosti, pa sam po sebi ne prikazuje tu razliku. Takođe je važno precizirati značenje `COUNT(*)`.

**`COUNT(*)` broji redove, a ne pojedinačne vrednosti `NULL`.** Red se broji jednom i kada jedna, više ili čak sve njegove izabrane vrednosti imaju `NULL`. `COUNT(kolona)` broji samo redove u kojima vrednost te kolone nije `NULL`. `COUNT(DISTINCT kolona)` broji različite vrednosti te kolone koje nisu `NULL`.

Primer koji ne menja bazu:

```sql
WITH vrednosti(v) AS (
    VALUES (NULL), (NULL), (0), (0), ('')
)
SELECT
    COUNT(*) AS svi_redovi,
    COUNT(v) AS vrednosti_koje_nisu_null,
    COUNT(DISTINCT v) AS razlicite_vrednosti_koje_nisu_null,
    COUNT(*) - COUNT(v) AS broj_null_vrednosti
FROM vrednosti;
```

Izlaz na prethodni upit je:

```text
| svi_redovi | vrednosti_koje_nisu_null | razlicite_vrednosti_koje_nisu_null | broj_null_vrednosti |
| ---------: | -----------------------: | ---------------------------------: | ------------------: |
|          5 |                        3 |                                  2 |                   2 |
```

- `COUNT(*)` daje **5**: broji svih pet redova, uključujući oba reda sa `NULL`.
- `COUNT(v)` daje **3**: broji dve nule i jedan prazan tekst. Ni `0` ni `''` nisu `NULL`.
- `COUNT(DISTINCT v)` daje **2**: različite vrednosti koje nisu `NULL` su `0` i `''`; ponovljena nula se broji jednom.

- `COUNT(*) - COUNT(v)` daje **2**: razlika je broj redova u kojima je `v` jednak `NULL`.

Za poređenje, sledeći upit vraća **tri reda**: jedan `NULL`, jednu nulu i jedan prazan tekst. Njihov redosled nije garantovan bez `ORDER BY`.

```sql
WITH vrednosti(v) AS (
    VALUES (NULL), (NULL), (0), (0), ('')
)
SELECT DISTINCT v
FROM vrednosti;
```

Brojanje važi za redove koji stignu do agregata, nakon filtriranja uslovom `WHERE`, a ne nužno za celu tabelu. Ako nijedan red ne zadovolji uslov, sva tri oblika `COUNT` u ovom primeru vraćaju `0`. Kod `JOIN`-a se broje redovi rezultata spoja, koji mogu ponoviti isti izvorni red; kod `LEFT JOIN`-a `COUNT(*)` broji i red bez desnog poklapanja, dok `COUNT(desni_kljuc)` ne broji njegovu `NULL` vrednost.

---

### Pitanje 14 — Zašto se `NULL` ne vidi u rezultatu `SELECT DISTINCT`?

U [primeru sa kolacijom i `NULL`](../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md) `NULL` **jeste prisutan**: rezultat sadrži četiri reda, ali su prvi i drugi prikazani kao prazna polja. Prvi je `NULL`, a drugi prazan tekst `''`. U prikazanom primeru SQLite CLI ne ispisuje poseban znak za `NULL`, pa izgledaju isto; to je osobina prikaza, ne dokaz da su vrednosti jednake.

Upit sadrži `ORDER BY city`, tj. podrazumevano `ASC`. SQLite zato u ovom primeru sortira `NULL` prvi, prazan tekst drugi, a zatim `PARIS` i `Paris` prema `BINARY` kolaciji. `DISTINCT` zadržava po jednu od dve `NULL` vrednosti i jednu od dve identične vrednosti `Paris`.

U SQLite CLI-ju možeš promeniti oznaku kojom se `NULL` prikazuje u trenutnoj sesiji:

```text
.nullvalue [NULL]
```

Ovo je **CLI dot-komanda**, ne SQL naredba. Kada zatim ponovo izvršiš prvobitni upit, dobićeš jedan red prikazan kao `[NULL]`, jedan prazan red, pa `PARIS` i `Paris`. Podešavanje ne menja rezultat ni podatke i ne utiče na druge klijente; ni oznaka sama po sebi ne dokazuje tip, jer tekst može sadržati iste znakove.

Za proveru koja radi kao SQL upit i u drugim SQLite klijentima, prvo izdvoji originalne različite vrednosti, a zatim ih u spoljašnjem upitu prikaži pomoću `quote()` i `typeof()`:

```sql
WITH sample(city) AS (
    VALUES ('Paris'), ('PARIS'), ('Paris'), (NULL), (NULL), ('')
)
SELECT quote(city) AS prikaz, typeof(city) AS tip
FROM (
    SELECT DISTINCT city
    FROM sample
)
ORDER BY city;
```

```text
|  prikaz   | tip    |
|  -------  |   ---  |
|   `NULL`  | `null` |
|    `''`   | `text` |
| `'PARIS'` | `text` |
| `'Paris'` | `text` |
```

`quote()` prikazuje `NULL` i tekst u obliku koji ih u ovom primeru jasno razlikuje; `typeof()` potvrđuje SQLite klasu vrednosti. `DISTINCT` se ovde primenjuje na izvornu vrednost u podupitu, pre formatiranja prikaza. Upit koristi samo vrednosti u `WITH` izrazu i ne menja bazu.

---

### Pitanje 15 — Da li SQLAlchemy primer sa `collate()` ispravno uklanja duplikate bez obzira na veličinu slova?

Raniji primer u [lekciji o `DISTINCT`](../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md) bio je sintaksno ispravan, ali **nije nužno radio ono što je prateći tekst obećavao**. Koristio je:

```python
select(Customer.city).distinct().order_by(collate(Customer.city, "NOCASE"))
```

To odgovara SQLite upitu:

```sql
SELECT DISTINCT customers.city
FROM customers
ORDER BY customers.city COLLATE "NOCASE";
```

`NOCASE` se ovde odnosi samo na `ORDER BY`. Ako izabrana kolona koristi podrazumevanu `BINARY` kolaciju, `DISTINCT` i dalje smatra `Paris` i `PARIS` različitim vrednostima. Ako je koloni već deklarisana `NOCASE` kolacija, `DISTINCT` je može naslediti; zato odgovor zavisi i od definicije kolone.

Da bi se `NOCASE` **izričito** koristio i pri određivanju jedinstvenosti i pri sortiranju, primeni ga na oba mesta:

```python
from sqlalchemy import select
from sqlalchemy.sql import collate

city_nocase = collate(Customer.city, "NOCASE")
statement = (
    select(city_nocase.label("city"))
    .distinct()
    .order_by(city_nocase)
)
```

Generisani SQLite SQL:

```sql
SELECT DISTINCT customers.city COLLATE "NOCASE" AS city
FROM customers
ORDER BY customers.city COLLATE "NOCASE";
```

`.label("city")` određuje naziv izlazne kolone; nije neophodan za samu kolaciju. Izraz ne menja vrednosti u bazi, već pravilo poređenja u upitu.

Provera sa SQLAlchemy 2.0 i privremenom SQLite bazom, sa `BINARY` kolonom i vrednostima `Paris`, `PARIS`, `NULL` i `''`, pokazala je:

| Oblik                              | Rezultat                                          |
| ---------------------------------- | ------------------------------------------------- |
| `NOCASE` samo u `ORDER BY`         | `NULL`, `''`, `Paris`, `PARIS` — četiri reda      |
| `NOCASE` u `SELECT`-u i `ORDER BY` | `NULL`, `''`, jedna od varijanti grada — tri reda |

Prikazana varijanta grada može biti `Paris` ili `PARIS`; ne treba se oslanjati na određeni zapis kao predstavnika grupe. `NULL` i `''` ostaju različiti. Ugrađeni SQLite `NOCASE` pokriva ASCII velika i mala slova, ne potpuno Unicode poređenje. I drugi DBMS-ovi mogu imati drugačija imena i pravila kolacija.

---

### Pitanje 16 — Ko deklariše tip kolone i kako se to povezuje sa Python i SQLAlchemy tipovima?

U pravu si da deklarisani tip kolone predstavlja **tip naveden u definiciji šeme**, na primer u `CREATE TABLE`. Ali nije samo komentar ili preporuka: značenje i jačina pravila zavise od DBMS-a. U SQLite običnim tabelama deklarisani tip prvenstveno određuje afinitet i konverzije, dok strože tipizirani DBMS-ovi, poput PostgreSQL-a, proveravaju vrednosti prema tipu kolone strože.

Deklaraciju napravi autor šeme, na jedan od dva česta načina:

1. Napiše je direktno u SQL-u, na primer `CREATE TABLE items (name VARCHAR(120) NOT NULL)`.
2. Opiše model u SQLAlchemy-ju, a zatim zatraži od SQLAlchemy-ja da generiše DDL ili primeni migraciju.

Model aplikacije nije sam SQL naredba. SQLAlchemy-jev ORM povezuje Python atribute sa kolonama; SQLAlchemy tipovi i dijalekt baze prevode tu mapu u SQL za odabrani DBMS.

---

#### Kako čitati `app/models.py`

U trenutnom [modelu `Item`](../../../app/models.py) imamo, između ostalog:

```python
id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
name: Mapped[str] = mapped_column(String(120), nullable=False)
description: Mapped[str | None] = mapped_column(String(500), nullable=True)
```

- `Mapped[...]` je SQLAlchemy ORM anotacija koja označava mapirani atribut. Tip unutar nje (`int`, `str` ili `str | None`) je Python tip koji opisuje vrednosti atributa, a Pylance/mypy mogu ga koristiti za statičku proveru. Python anotacija sama po sebi ne prisiljava Python da proverava svaku dodeljenu vrednost u runtime-u.

- `Integer` i `String(120)` su SQLAlchemy tipovi kolona. Oni opisuju nameravani tip baze i pomažu SQLAlchemy-ju da generiše DDL i da obrađuje vrednosti za odgovarajući dijalekt. Ako izričiti SQLAlchemy tip izostane, SQLAlchemy može često da ga zaključi iz `Mapped[int]` ili `Mapped[str]`.

- `mapped_column(...)` gradi SQLAlchemy metapodatke kolone; nije izvršavanje SQL-a u tom trenutku.

- `primary_key=True` i `nullable=False` opisuju ograničenja/pravila šeme. U SQLAlchemy 2, `Mapped[str]` bez `| None` obično podrazumeva `NOT NULL`, dok `Mapped[str | None]` obično podrazumeva da je `NULL` dozvoljen. Eksplicitni `nullable=` može definisati to ponašanje direktno.

Za ovaj konkretan model SQLAlchemy je kompajlirao sledeći oblik SQLite DDL-a:

```sql
CREATE TABLE items (
    id INTEGER NOT NULL,
    name VARCHAR(120) NOT NULL,
    description VARCHAR(500),
    PRIMARY KEY (id)
);
```

Za `PostgreSQL` isti model je kompajliran kao `id SERIAL NOT NULL`, `name VARCHAR(120) NOT NULL` i `description VARCHAR(500)`. To pokazuje da SQLAlchemy dijalekt može da prilagodi izlazni SQL bazi koja se koristi. To **ne** znači da ponašanje tipova u svim bazama postaje identično.

---

#### Šta se dešava u SQLite-u posle generisanja šeme?

Kada se DDL izvrši, SQLite sačuva definiciju kolona u šemi. U običnoj SQLite tabeli, deklaracija `VARCHAR(120)` daje `TEXT` afinitet. Broj `120` sam po sebi ne ograničava dužinu teksta u SQLite-u. Pri upisu SQLite primenjuje afinitet i može konvertovati vrednost ako je to moguće, ali obična tabela i dalje može prihvatiti vrednost druge storage klase kada konverzija nije moguća. `typeof(kolona)` pokazuje klasu stvarne vrednosti, a `PRAGMA table_info(tabela)` prikazuje deklarisani tip.

Pojednostavljen tok je:

```text
Python objekat i njegovi atributi
    -> SQLAlchemy ORM mapiranje i SQLAlchemy tipovi
    -> SQLAlchemy dijalekt sastavlja SQL i prilagođava tipove
    -> DBAPI drajver prosleđuje SQL i vrednosti bazi
    -> DBMS primenjuje pravila svoje šeme i čuva/proverava vrednosti
    -> rezultati se mapiraju nazad na Python objekte/vrednosti
```

`ORM` mapira `Python objekte` na redove i atribute na kolone; nije samo prevodilac anotacija. Ni model ne menja automatski postojeću bazu: `Base.metadata.create_all()` može napraviti tabele koje nedostaju, ali ne usklađuje postojeće tabele sa svakom izmenom modela.

Za promene postojeće šeme koriste se `migracije`. Takođe, Python tipovi ne zamenjuju validaciju ulaza u FastAPI/Pydantic sloju niti ograničenja baze.

---

#### Koliko detaljno treba da naučim SQLite tipove?

Za sada je dovoljno da sigurno razumeš:

1. Pet SQLite storage klasa: `NULL`, `INTEGER`, `REAL`, `TEXT` i `BLOB`.
2. Deklarisani tip je deo šeme; SQLite iz njegovog naziva određuje afinitet kolone.
3. Afinitet može konvertovati upisanu vrednost, ali obična tabela nije strogo tipizirana i stvarnu vrednost možeš proveriti sa `typeof()`.

4. `STRICT` tabela pooštrava proveru tipova, ali sama ne dodaje `NOT NULL`, `UNIQUE` ili druga ograničenja.

5. Praktične posledice za `BOOLEAN`, datume i decimalni novac, naročito zašto naziv `DATE` ili `NUMERIC(10,2)` sam po sebi ne garantuje namenski tip ili preciznu decimalnu aritmetiku.

Ne moraš napamet pamtiti sve SQLite interne detalje niti svaki naziv koji utiče na afinitet. Važno je da umeš da proveriš deklaraciju, da utvrdiš šta je stvarno sačuvano i da prepoznaš kada SQLite ponašanje nije prenosivo. Kada pređeš na PostgreSQL ili MySQL, proučićemo tipove, provere, datume, numeričku preciznost i migracije za baš taj DBMS. SQLAlchemy ujednačava deo API-ja, ali ne uklanja razlike u pravilima baza.

---

### Pitanje 17 — Zašto piše `FLOA` i kako mogu deklarisati `CHAR` ako SQLite ima pet klasa?

U [tabeli pravila za afinitet](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md#deklarisani-tip-i-afinitet-kolone) `FLOA` je **ispravno**. To nije preporuka da kolonu moraš deklarisati kao `FLOA`, već deo teksta koji SQLite traži unutar naziva deklarisanog tipa. Uobičajen naziv je `FLOAT`; pošto sadrži `FLOA`, dobija `REAL` afinitet u običnoj SQLite tabeli.

Ključ je razlikovati tri nivoa:

1. **Deklarisani tip kolone** — naziv koji je autor šeme napisao u `CREATE TABLE`, npr. `CHAR(2)` ili `FLOAT`. Možeš ga videti pomoću `PRAGMA table_info(...)`.

2. **Afinitet kolone** — SQLite pravilo/preferencija izvedena iz deklarisanog tipa, npr. `CHAR(2)` daje `TEXT`, a `FLOAT` daje `REAL` afinitet. Afinitet može uticati na konverzije pri upisu i poređenju.

3. **Klasa konkretne vrednosti** — `NULL`, `INTEGER`, `REAL`, `TEXT` ili `BLOB`. Proveravaš je sa `typeof(kolona)` za pojedinačni red.

Zato `CHAR` može biti deklaracija čak iako **nije posebna storage klasa**. Na primer:

```text
deklaracija kolone CHAR(2) -> TEXT afinitet
upisana vrednost 'abc'     -> storage klasa TEXT
upisana vrednost NULL      -> storage klasa NULL
```

Prvi red tabele pokazuje pravilo kolone, a druga dva vrednosti koje mogu biti u različitim redovima te kolone. U običnoj SQLite tabeli sama deklaracija `CHAR(2)` ne ograničava dužinu na dva znaka. Broj unet u kolonu sa `TEXT` afinitetom može se konvertovati u tekst, dok `NULL` ostaje `NULL` i BLOB može ostati `BLOB`. Ograničenja poput `NOT NULL` su posebna pravila koja takođe treba uzeti u obzir.

---

#### Proveri u izolovanoj memorijskoj bazi

U Bash-u pokreni `sqlite3 :memory:`, a sledeće unesi u SQLite CLI:

```sql
CREATE TABLE demo (
    code CHAR(2),
    amount FLOAT
);
INSERT INTO demo VALUES ('abc', '42'), (42, NULL);

PRAGMA table_info(demo);

SELECT quote(code) AS code, typeof(code) AS code_type,
       quote(amount) AS amount, typeof(amount) AS amount_type
FROM demo
ORDER BY code;
```

`PRAGMA` pokazuje `CHAR(2)` i `FLOAT` kao deklaracije. Drugi upit vraća dva reda:

| code    | code_type | amount | amount_type |
| ------- | --------- | ------ | ----------- |
| `'42'`  | `text`    | `NULL` | `null`      |
| `'abc'` | `text`    | `42.0` | `real`      |

SQLite je u `code` pretvorio broj `42` u tekst jer kolona ima `TEXT` afinitet. U `amount` je tekstualni broj `'42'` pretvorio u realni broj zbog `REAL` afiniteta. Tekst `'abc'` je duži od dva znaka, ali je ipak prihvaćen. Primer radi samo u memoriji i ne menja Chinook baze.

**Rubni slučajevi:** pravila za afinitet primenjuju se redom. `FLOATING POINT` sadrži i `FLOA` i `INT` (na kraju reči `POINT`), ali prvo pravilo za `INT` ima prednost, pa je afinitet `INTEGER`, ne `REAL`. U `STRICT` tabeli `CHAR(2)` i `FLOAT` nisu dozvoljeni nazivi tipova; za strožu proveru koriste se podržane deklaracije poput `TEXT` i `REAL`.

Zvaničan opis: [SQLite — određivanje afiniteta kolone](https://www.sqlite.org/datatype3.html#determination_of_column_affinity).

---

### Pitanje 18 — Gde tačno unosim deklaraciju tipa kolone u SQLite-u?

**Deklaraciju tipa najčešće pišeš u naredbi `CREATE TABLE`, kada definišeš novu tabelu.** Pišeš je odmah iza imena kolone, unutar zagrada:

```sql
CREATE TABLE demo (
    id INTEGER PRIMARY KEY,
    code CHAR(2)
);
```

Čitaj redove ovako:

- `CREATE TABLE demo` — napravi tabelu sa imenom `demo`.
- `id INTEGER PRIMARY KEY` — definiši kolonu `id`; njen deklarisani tip je `INTEGER`, a `PRIMARY KEY` je ograničenje primarnog ključa.

- `code CHAR(2)` — definiši kolonu `code`; njen deklarisani tip je `CHAR(2)`. U običnoj SQLite tabeli ta deklaracija daje koloni `TEXT` afinitet.

**`INTEGER` i `CHAR(2)` nisu vrednosti jednog konkretnog reda.** Oni su deo definicije kolona, odnosno šeme tabele. `CREATE TABLE` u ovom primeru pravi praznu tabelu; podatke dodaješ naknadno.

---

#### Razlika između `CREATE TABLE`, `INSERT` i `SELECT`

| Naredba        | Čemu služi                          | Šta pišem?                                                |
| -------------- | ----------------------------------- | --------------------------------------------------------- |
| `CREATE TABLE` | Definiše novu tabelu i njene kolone | Imena kolona, deklarisane tipove i eventualna ograničenja |
| `INSERT INTO`  | Dodaje redove u postojeću tabelu    | Imena postojećih kolona i vrednosti redova                |
| `SELECT`       | Čita postojeće podatke ili izraze   | Kolone i izraze koje želim u rezultatu                    |

Na primer:

```sql
INSERT INTO demo (id, code)
VALUES (1, 'abc');

SELECT id, code
FROM demo;
```

U `INSERT`-u pišemo **vrednosti**, ne ponavljamo deklaraciju `CHAR(2)`. U `SELECT`-u biramo šta želimo da pročitamo; ni tu ne deklarišemo tip postojeće kolone. SQLite već ima deklaraciju u šemi i koristi je pri obradi podataka.

---

#### Bezbedna vežba — sve u memoriji

1. U **Bash terminalu**, ne u SQLite promptu, pokreni:

   ```bash
   sqlite3 :memory:
   ```

   Ovo otvara novu praznu bazu u memoriji. Primer neće menjati Chinook ni tvoje radne baze.

2. U otvorenom **SQLite CLI promptu** napravi tabelu i unesi tri reda:

   ```sql
   CREATE TABLE demo (
       id INTEGER PRIMARY KEY,
       code CHAR(2)
   );

   INSERT INTO demo (id, code)
   VALUES (1, 'abc'), (2, 42), (3, NULL);
   ```

3. I dalje u SQLite CLI promptu proveri najpre **deklaraciju**, a zatim **stvarne vrednosti**:

   ```sql
   PRAGMA table_info(demo);

   SELECT id, quote(code) AS code, typeof(code) AS type
   FROM demo
   ORDER BY id;
   ```

   U izlazu komande `PRAGMA table_info(demo)`, red za `code` prikazuje `CHAR(2)` u koloni `type`. To je deklaracija iz šeme, ne vrednost pojedinačnog reda.

   Drugi upit prikazuje:

   |  id | code    | type   |
   | --: | ------- | ------ |
   |   1 | `'abc'` | `text` |
   |   2 | `'42'`  | `text` |
   |   3 | `NULL`  | `null` |

   Kod prvog reda `CHAR(2)` u običnoj SQLite tabeli ne ograničava dužinu teksta, pa je `'abc'` prihvaćen. Kod drugog reda `TEXT` afinitet pretvara uneti broj `42` u tekst `'42'`. U trećem redu je stvarna vrednost `NULL`, ne tekst.

4. Kada završiš, unesi `.quit` u SQLite CLI. Zatvaranjem konekcije nestaje ova memorijska baza.

`PRAGMA table_info(...)` je SQL upit za pregled metapodataka; `typeof(...)` je SQL funkcija koja proverava vrednost izraza. Ako koristiš SQLite CLI, i dot-komanda `.schema demo` može prikazati definiciju tabele. Dot-komande pripadaju CLI-ju i ne unose se u Bash prompt.

---

#### Šta ako tabela već postoji?

Kod postojećih Chinook tabela ne moraš ponovo unositi deklaracije: već ih je definisao autor baze i možeš ih pročitati, na primer sa `PRAGMA table_info(tracks);` u read-only konekciji. Ako želiš da promeniš postojeću šemu, to je posebna tema oblasti 03 i zahteva odgovarajuću probnu bazu i pažljivo planiranje. `CREATE TABLE IF NOT EXISTS` ne menja postojeću tabelu da bi odgovarala novoj definiciji.

SQLAlchemy model može opisati kolone u Python-u i pomoći pri generisanju `CREATE TABLE`, ali sam `models.py` ne menja postojeću bazu. Modeli u `sqlalchemy_chinook` paketu mapiraju već postojeću Chinook šemu.

---

### Pitanje 19 — Da li su odgovori o SQLite tipovima u lekciji 08 ispravni?

Odgovori su uglavnom bili tačni, ali su dopunjeni važnim razlikama i izuzecima u [proveri razumevanja lekcije 08](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md#provera-razumevanja):

- Afinitet može uticati na konverziju pri upisu i na poređenja; klasa pripada konkretnoj vrednosti. `INTEGER PRIMARY KEY` ima posebna pravila.

- `STRICT` može prihvatiti vrednost posle konverzije bez gubitka; `ANY` čuva primljenu klasu. Obična kolona može primiti `NULL`, ali kolone primarnog ključa imaju posebna pravila.

- `BOOLEAN` sam ne ograničava vrednosti na `0` i `1`, a `NUMERIC(10,2)` u SQLite-u ne garantuje dve decimale niti tačnu decimalnu aritmetiku.

Primeri konverzija provereni su u memorijskoj bazi; postojeće baze nisu menjane.

---

### Pitanje 20 — Kako pronaći dostupne `PRAGMA` naredbe u SQLite CLI-ju?

**Odgovor:** Da, SQLite CLI ima pomoć, ali treba razlikovati **dot-komande CLI-ja** od SQL naredbi:

- U SQLite CLI promptu unesi `.help` da prikažeš pomoć za komande koje počinju tačkom, kao što su `.tables`, `.schema` i `.read`. Za pomoć o određenoj CLI komandi možeš probati, na primer, `.help tables`.

- `PRAGMA` nije dot-komanda, već SQLite SQL naredba. Zato je `.help` ne prikazuje kao listu.

- U dovoljno novoj SQLite verziji izvrši `PRAGMA pragma_list;` da dobiješ spisak `PRAGMA` naziva koje podržava ta SQLite biblioteka. Ova naredba prikazuje imena, ne potpunu dokumentaciju o argumentima ili tome da li je konkretna pragma samo za čitanje ili može menjati podešavanje.

- Za sintaksu, argumente, podrazumevane vrednosti i posledice proveri zvaničnu [SQLite PRAGMA dokumentaciju](https://sqlite.org/pragma.html). Podrška može zavisiti od SQLite verzije, zato proveri okruženje u kom izvršavaš upit.

Primer bez izmene baze, u SQLite CLI promptu:

```sql
PRAGMA pragma_list;
PRAGMA table_info(tracks);
```

Prvi upit izlista podržane PRAGMA nazive; drugi je konkretna pragma za pregled kolona tabele. Za pregled verzije biblioteke u toj konekciji možeš izvršiti:

```sql
SELECT sqlite_version();
```

U Bash promptu možeš proveriti verziju samostalnog CLI programa pomoću `sqlite3 --version`. Python, SQLite ekstenzija u editoru i CLI mogu biti povezani sa različitim SQLite verzijama, pa rezultat jednog alata ne mora opisivati sve ostale.

Napomena: `PRAGMA pragma_list;` služi za **otkrivanje naziva**, ne za nasumično izvršavanje svih pronađenih pragma. Neke PRAGMA naredbe menjaju podešavanja ili stanje baze; pre upotrebe pročitaj dokumentaciju i koristi read-only ili probnu bazu kad je prikladno.

---

### Pitanje 21 — Kada treba pisati `FROM temp.strict_demo`, a kada je dovoljno `FROM strict_demo`?

**Odgovor:** U primeru iz lekcije oba zapisa daju isti rezultat: tabela `strict_demo` je kreirana kao privremena tabela, a SQLite kod nekvalifikovanog imena prvo traži objekat u šemi `temp`. Kvalifikovani oblik `temp.strict_demo` izričito kaže iz koje šeme treba čitati.

Razlika postaje važna kada postoji tabela istog imena i u `temp` i u `main`:

```sql
-- Pokreni samo u svežoj sqlite3 :memory: konekciji.
CREATE TABLE main.strict_demo (source TEXT);
INSERT INTO main.strict_demo VALUES ('main');

CREATE TEMP TABLE strict_demo (source TEXT);
INSERT INTO temp.strict_demo VALUES ('temp');

SELECT source FROM strict_demo;       -- temp
SELECT source FROM temp.strict_demo;  -- temp
SELECT source FROM main.strict_demo;  -- main
```

Dakle:

- `FROM temp.strict_demo` uvek cilja tabelu u privremenoj šemi.
- `FROM main.strict_demo` uvek cilja tabelu u glavnoj bazi.
- `FROM strict_demo` bira privremenu tabelu ako postoji; u suprotnom pretražuje `main`, pa priključene baze redom kojim su priključene. Zbog toga ne treba pretpostaviti da će nekvalifikovano ime čitati iz `main` kada postoji privremena tabela istog imena.

- Privremena tabela važi samo u konekciji u kojoj je napravljena i nestaje kada se ta konekcija zatvori. Kvalifikacija je korisna za jasnoću i izbegavanje slučajnog čitanja pogrešnog objekta.

Ovaj primer sam proverio u memorijskoj SQLite konekciji; postojeće baze nisu menjane.

Više detalja: zvanična SQLite dokumentacija o [rezoluciji imena objekata](https://sqlite.org/lang_naming.html).

---

### Pitanje 22 — Zašto `quote(X'41')` može da se prikaže kao `'X''41'''`?

**Odgovor:** Moja ranija tvrdnja bila je greška: pomešao sam vrednost koju vraća SQL funkcija `quote()` sa načinom na koji je SQLite CLI prikazuje. `quote(X'41')` vraća **TEXT vrednost** `X'41'` — tekstualni SQL zapis BLOB literala. Ne vraća sam BLOB, niti je spoljašnji par apostrofa deo te tekstualne vrednosti.

`X'41'` kao SQL literal predstavlja BLOB od jednog bajta, `0x41` (ASCII `A`). Kada proslediš taj BLOB funkciji `quote()`, ona vrati tekst `X'41'`, koji bi mogao da se upotrebi kao SQL zapis za isti BLOB. To su dve različite vrednosti: ulazni BLOB i tekstualni zapis koji funkcija proizvede.

Primer koji prikazuje ulaz, izlaz funkcije i tipove:

```sql
.headers off
.mode quote
SELECT
    X'41' AS raw_blob,
    quote(X'41') AS blob_as_sql,
    typeof(quote(X'41')) AS result_type,
    hex(quote(X'41')) AS result_bytes;
```

U `.mode quote` rezultat je prikazan približno ovako:

```text
x'41','X''41''','text','5827343127'
```

Prvi element `x'41'` je prikaz sirovog BLOB-a. Drugi element `'X''41'''` je tekstualni rezultat `X'41'`, formatiran kao SQL tekstualni literal: spoljašnji apostrofi omeđuju tekst, a unutrašnji apostrof se udvostručuje. To je escaping u izlaznom prikazu, ne promena vrednosti koju je vratila funkcija. `typeof(quote(X'41'))` vraća `text`.

`hex(quote(X'41'))` vraća tekst `5827343127`: to su heksadecimalne cifre bajtova teksta `X'41'` (`58` je `X`, `27` apostrof, `34` znak `4`, `31` znak `1`, pa `27` završni apostrof). Funkcija `hex()` vraća te cifre kao tekst; prefiks `X'...'` nije deo njenog rezultata.

U `.mode list`, uz podrazumevani separator `|`, isti upit prikazuje:

```text
A|X'41'|text|5827343127
```

U tom režimu CLI prikazuje sirovi bajt `0x41` kao ASCII znak `A`, a rezultat `quote()` kao tekst `X'41'`. Sam prikaz ne pretvara BLOB u tekst: `typeof(X'41')` vraća `blob`, dok `typeof(quote(X'41'))` vraća `text`.

Slično, `quote(NULL)` vraća tekst `NULL`, ali stvarna SQL vrednost `NULL` ima tip `null`. U `.mode quote` tekstualni rezultat se prikazuje kao `'NULL'`, a sirovi `NULL` kao `NULL`. Za proveru tipa koristi `typeof()`; za proveru bajtova možeš koristiti `hex()`. CLI-jev trenutni režim prikaza možeš proveriti komandom `.show`.

Funkcija `quote()` služi za prikazivanje vrednosti kao SQL literala, ali ima ograničenje: tekst koji sadrži ugrađeni NUL (`U+0000`) skraćuje se pre prvog takvog znaka. Više detalja nalazi se u zvaničnoj SQLite dokumentaciji o [`quote(X)`](https://sqlite.org/lang_corefunc.html#quote).

Povezano objašnjenje nalazi se u [lekciji o tipovima podataka](../02_retriving_data_and_manipulating_data/08_sqllite_data_types.md).

Alias poput `AS BLOOB` samo imenuje kolonu rezultata i ne menja vrednost. Primeri su provereni u svežoj `:memory:` konekciji; postojeće baze nisu menjane.

---

### Pitanje 23 — Zašto SQLTools prikazuje `SQLITE_MISUSE: not an error` kada pokrenem blok?

**Greška i stranica „Query with errors“ predstavljaju jedan neuspešan pokušaj izvršavanja.** U konkretnom slučaju uzrok nije bila neispravna `SELECT` naredba niti Chinook baza: naslov prikazanog rezultata počinjao je sa `-- Lekcija`, što pokazuje da je SQLTools poslao tekst zaglavlja, a ne upit.

SQLTools 0.28.6 pravi CodeLens blokove deleći ceo fajl na `-- @block` markere. Tekst pre prvog markera takođe postaje zaseban blok. U verziji ove skripte koja je izazvala grešku, zaglavlje sa `-- Lekcija` stajalo je pre prvog `-- @block`, pa je CodeLens iznad zaglavlja pokušao da izvrši samo komentare bez SQL naredbe. SQLTools je u logu prijavio neuspešan `executeQuery`, a SQLite drajver vratio `SQLITE_MISUSE: not an error`.

Ovo objašnjava razliku u korišćenju `00_intro`: fajl `01_what_is_sqlite.sql` počinje sa `-- @block`, pa nema zaseban komentarski blok pre prve vežbe. Nije reč o posebnom ponašanju baze ili konekcije za taj folder. U drugim fajlovima CodeLens iznad zaglavlja može da predstavlja samo tekst pre prvog markera.

### Ispravan način pokretanja

1. Za ručno pokretanje jednog upita označi samo SQL, na primer `SELECT 7 + 7 AS zbir;`.
2. Otvori Command Palette (`Ctrl+Shift+P`) i izaberi **SQLTools Connection: Run Selected Query**. Nemoj posle označavanja kliknuti CodeLens **Run on active connection**: taj CodeLens šalje svoj ceo blok, nezavisno od tvoje selekcije.
3. CodeLens **Select block** takođe bira ceo blok između `-- @block` markera, uključujući komentare. Za ručno pokretanje zato selektuj samo SQL naredbu.
4. Ako želiš da pokreneš CodeLens, privremeno ukloni sve komentare iz bloka osim odgovarajućeg `-- @block` markera, pa klikni **Run on active connection** iznad tog markera. CodeLens šalje ceo blok, bez obzira na selekciju. Komentare možeš vratiti posle izvršavanja.
5. Nemoj praviti zaseban `-- @block` samo za objašnjenje, tekstualni zadatak ili komentarisane primere očekivanih grešaka — takav blok nema SQL naredbu za izvršavanje.
6. Komentare nije potrebno brisati da bi se fajl pokrenuo iz SQLite CLI-ja. Za celu read-only skriptu koristi:

```bash
sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db
```

Zatim u SQLite CLI promptu:

```text
.read fast-api-course-my-work/sqlite_for_beginners/playground/sql/02_retriving_data_and_manipulating_data/01_sqlite_select_statement.sql
```

Proverio sam celu skriptu nad `chinook_practice.db` u read-only režimu: svi upiti se izvršavaju. Takođe sam proverio da `SELECT 7 + 7 AS zbir;` vraća `14`. SQLTools i SQLite drajver su već instalirani (verzije 0.28.6 i 0.5.4), a log potvrđuje da se `ChinookPractice` konekcija pokreće; instalacija ili promena baze nije potrebna.

Ranije pomenuti otvoreni SQLTools izveštaji [#1324 — greška pri „Run on active connection“ kada fajl sadrži komentare](https://github.com/mtxr/vscode-sqltools/issues/1324) i [#1082 — greška kada komentar sledi iza naredbe](https://github.com/mtxr/vscode-sqltools/issues/1082) odnose se na slične probleme sa komentarima, ali konkretan rezultat koji počinje sa `-- Lekcija` objašnjava komentarski blok pre prvog markera.

U prvom testu korisnik je potvrdio da i CodeLens **Run on active connection** i komanda **SQLTools Connection: Run Selected Query** vraćaju `14` u SELECT skripti. Kasniji kontrolisani test pokazao je da CodeLens može da padne kada blok sadrži završne komentare; zato je preporuka ispod zasnovana na tom novijem nalazu. Isti raspored blokova sada je primenjen na sve `.sql` fajlove u tri foldera navedena u [playground README-u](../playground/README.md#sqltools-codelens-za-sql-fajlove).

#### Naknadna provera — komentari posle SQL naredbe u CodeLens bloku

U `02_querying_data_from_all_columns_in_a_table.sql` korisnik je kontrolisanim testom potvrdio da CodeLens **Run on active connection** radi za Vežbu 2 kada se uklone komentari posle naredbe `SELECT * FROM albums ORDER BY AlbumId LIMIT 5;`, a vraća `SQLITE_MISUSE: not an error` kada se ti komentari vrate. Isti SQL može da se pokrene i preko **SQLTools Connection: Run Selected Query** kada se označi samo naredba.

Problem je, dakle, u obradi sadržaja CodeLens bloka sa komentarima, ne u sintaksi SQL-a, tabeli ili broju vraćenih redova. U konačnoj verziji objašnjenja su sačuvana kao obični komentari u skripti. Preporučeni način je da se označi samo SQL naredba i izabere **Run Selected Query**. Ako se koristi CodeLens, privremeno ukloni sve komentare iz njegovog bloka osim `-- @block` markera; posle izvršavanja vrati komentare. Naredbe SQL-a nisu menjane, a upit koji prikazuje celu tabelu ostaje bez `LIMIT`.

---
