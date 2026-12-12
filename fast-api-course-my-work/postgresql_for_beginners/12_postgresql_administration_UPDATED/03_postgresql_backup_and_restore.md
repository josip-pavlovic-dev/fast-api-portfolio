# 03 — Backup i restore PostgreSQL baze

Ova lekcija je PostgreSQL par SQLite lekcije [12/03 — Backup i restore baze](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md). SQLite lekcija pravi konzistentnu kopiju baze, čitljiv dump i dve probne obnove; ovde ćemo iste ciljeve ostvariti PostgreSQL alatima, ali bez kopiranja ili prepisivanja fizičkih fajlova servera.

Prethodna lekcija: [12/02 — Automatizacija izveštaja](./02_postgresql_automate_reports_and_run_saved_sql_scripts.md). Osnovni postupak za `pg_dump` i `pg_restore` već je prikazan u [oblasti 01, lekciji 03](../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md); ova lekcija ga povezuje sa RPO/RTO planom, proverom i periodičnim testom obnove.

Primeri koriste postojeću `brightwater_postgresql_practice` bazu na PostgreSQL 19 portu `5433` samo kao izvor za čitanje. Dump fajlovi se čuvaju lokalno u ignorisanoj fascikli `playground/backups/12_03/`, a restore se radi isključivo u novu bazu sa imenom koje počinje sa `brightwater_restore_`; nijedan primer ne briše niti menja Brightwater, Chinook, `sql_learning` ili bazu aplikacije.

## Ciljevi lekcije

- Razlikovati backup, dump, restore, RPO i RTO.
- Objasniti šta čuva logički dump jedne PostgreSQL baze, a šta ostaje izvan njega.
- Napraviti i pregledati custom arhivu i plain SQL dump koji potiču iz istog logičkog snimka.
- Vratiti oba formata u nove, prazne probne baze bez `--clean` i bez povezivanja na izvor kao cilj.
- Proveriti checksum, sadržaj arhive, broj redova i ključne osobine obnovljene baze.
- Razlikovati `pg_dump` od fizičkog backup-a pomoću `pg_basebackup` i oporavka iz WAL arhive.
- Osmisliti jednostavnu politiku učestalosti, čuvanja, odvojene lokacije i redovnog testa obnove.

## 1. Backup, dump i restore

**Backup** ili rezervna kopija jeste sačuvano stanje iz kojeg je moguće oporaviti podatke posle brisanja, greške ili kvara. **Dump** je jedan način pravljenja logičkog backup-a: PostgreSQL objekti i podaci izvoze se u format koji alati mogu kasnije ponovo da obrade. **Restore** je postupak vraćanja takve kopije u ciljnu bazu ili klaster; postojanje fajla na disku samo po sebi ne dokazuje da restore radi.

Kvalitetan backup treba da bude konzistentan, čitljiv ili proverljiv odgovarajućim alatom, zaštićen od neovlašćenog pristupa, odvojen od aktivnog izvora i dovoljno nov da ispunjava dogovoreni cilj oporavka. CSV izveštaj ili izvoz jedne tabele nije potpuni backup baze: može izostaviti šemu, indekse, ograničenja, sekvence, funkcije, poglede i relacije.

```mermaid
flowchart LR
    source[("brightwater_postgresql_practice<br/>read-only izvor")] --> dump["pg_dump<br/>jedan logički snapshot"]
    dump --> custom["custom arhiva"]
    custom --> toc["pg_restore --list"]
    custom --> plain["pg_restore --file<br/>čitljiv SQL"]
    custom --> target1[("Nova baza<br/>pg_restore")]
    plain --> target2[("Druga nova baza<br/>psql")]
    target1 --> check["Brojanje redova<br/>i SQL provere"]
    target2 --> check
    check --> result["Restore test potvrđen"]
    base["pg_basebackup + WAL"] -. "fizički nivo klastera" .-> pitr["Oporavak do tačke u vremenu"]
```

PostgreSQL je serverski sistem sa više baza u jednom klasteru. Za razliku od SQLite-a, aktivna PostgreSQL baza nije jedan samostalan `.db` fajl koji korisnik treba da kopira u File Explorer-u; server upravlja svojim direktorijumom podataka, transakcijama i WAL fajlovima. PostgreSQL dump se zato pravi i vraća namenskim klijentskim programima, a ne ručnim kopiranjem fajlova iz direktorijuma servera.

## 2. RPO i RTO određuju plan

**RPO** — Recovery Point Objective — označava najveći prihvatljiv gubitak podataka izražen vremenom. Ako je RPO 24 sata, organizacija prihvata da posle kvara možda mora ponovo da unese najviše približno jedan dan promena; to utiče na to koliko često se prave backup-i i da li su potrebni kontinuirano arhiviranje WAL-a ili replikacija.

**RTO** — Recovery Time Objective — označava najduže prihvatljivo vreme do povratka usluge. RTO od četiri sata znači da procedura, osoblje i računski resursi moraju omogućiti proverenu obnovu unutar tog roka; velika arhiva koju niko nikada nije restore-ovao ne dokazuje da je ovaj cilj ostvariv.

Učestalost backup-a, vreme zadržavanja, druga lokacija, enkripcija, privilegije i redovna restore vežba zajedno čine politiku backup-a. Jedan dnevni dump može biti sasvim dovoljan za mali kursni skup, ali ne može sam ispuniti RPO od nekoliko minuta niti zameniti plan oporavka celog servera.

## 3. PostgreSQL vrste backup-a

| Metod                               | Obuhvat                                                | Tipičan alat                      | Šta treba zapamtiti                                                                                                |
| ----------------------------------- | ------------------------------------------------------ | --------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Logički dump jedne baze             | Objekti i podaci jedne izabrane baze                   | `pg_dump`                         | Prenosiv je i vraća se kao SQL ili kroz `pg_restore`; ne obuhvata globalne role klastera.                          |
| Dump svih baza i globalnih objekata | Više baza, role i drugi globalni objekti               | `pg_dumpall`                      | Veći je i često sadrži osetljive podatke o rolama; nije potreban za ovu Brightwater vežbu.                         |
| Fizički backup klastera             | Fizičke datoteke PostgreSQL klastera i, po izboru, WAL | `pg_basebackup` i WAL arhiviranje | Pripada administratorskom planu za ceo klaster; za point-in-time recovery potrebni su i upotrebljivi WAL segmenti. |

`pg_dump` pravi međusobno konzistentan logički snapshot jedne baze koristeći PostgreSQL-ov MVCC mehanizam, čak i dok druge konekcije rade. Ne kopira fizički direktorijum podataka, ne vraća ulogu servera i ne pravi istorijski niz promena koji omogućava izbor bilo kog trenutka za restore.

`pg_dumpall` je zaseban alat za dump celog klastera u obliku SQL teksta. Opcija `--globals-only` može izdvojiti globalne objekte kao što su role i tablespaces, ali dump rola može sadržati osetljive informacije, uključujući password verifikatore. Ne pravi se nad ovim kursnim klasterom kao deo vežbe.

`pg_basebackup` pravi fizički backup klastera, a ne samo `brightwater_postgresql_practice`. **WAL** — Write-Ahead Log — zapisuje promene pre nego što se trajno primene na stranice podataka; kontinuirano arhiviranje WAL-a uz odgovarajući base backup omogućava **PITR** — Point-in-Time Recovery, odnosno obnovu do određenog trenutka. Ovaj put zahteva administratorsku konfiguraciju, privilegiju `REPLICATION`, dodatni prostor i plan nadzora; nije ekvivalent jednostavnom `.backup` fajlu.

Primer fizičkog postupka je samo orijentacioni, jer zahteva namensku rolu i nepostojeći ili prazan izlazni direktorijum; nemoj ga pokretati bez serverskih privilegija i potvrđene lokacije:

```bash
/usr/lib/postgresql/19/bin/pg_basebackup \
  -h /var/run/postgresql \
  -p 5433 \
  -U backup_role \
  -D /putanja/do/nove/prazne/base_backup_lokacije \
  --format=plain \
  --wal-method=stream \
  --progress

/usr/lib/postgresql/19/bin/pg_verifybackup \
  /putanja/do/nove/prazne/base_backup_lokacije
```

`pg_verifybackup` proverava manifest fizičkog backup-a koji je napravio `pg_basebackup`; nije alat za proveru custom `pg_dump` arhive. Za ovu lekciju fizički backup se objašnjava i poredi, ali se ne pravi niti zahteva izmena PostgreSQL konfiguracije.

## 4. Poređenje sa SQLite metodama

| SQLite metoda iz lekcije 12/03              | PostgreSQL analog                                                                                                               | Važna razlika                                                                                                                 |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| `.backup` ili `sqlite3.Connection.backup()` | Nema isti per-database fajl API; `pg_dump` pravi logički dump, a `pg_basebackup` je fizička kopija klastera.                    | SQLite backup je samostalna kopija baze; PostgreSQL fizički backup obuhvata serverski klaster i traži WAL/recovery proceduru. |
| `VACUUM INTO`                               | Ne postoji neposredna PostgreSQL komanda koja napravi drugi `.db` fajl; logički klon pravi se dump-om i restore-om u novu bazu. | Ne mešaj `VACUUM` održavanje PostgreSQL-a sa backup-om ili `VACUUM INTO` SQLite-a.                                            |
| `.dump` i `.read`                           | `pg_dump --format=plain` i restore preko `psql -f`                                                                              | Oba daju SQL tekst, ali PostgreSQL dump sadrži PostgreSQL-specifične naredbe i treba ga vratiti odgovarajućim klijentom.      |
| Binary `.backup` i `.restore`               | `pg_dump --format=custom` i `pg_restore`                                                                                        | Custom arhiva je logički arhivski format, a ne fizički direktorijum baze; mora se restore-ovati u PostgreSQL bazu.            |
| `PRAGMA integrity_check`                    | Pregled dump-a, restore provera, SQL poređenja i namenski alati za fizičke kopije                                               | Nema jednog SQL upita koji potvrđuje svaki aspekt PostgreSQL backup-a; test restore-a je obavezan.                            |

Osnovna uputstva za verziju alata, plain format, custom format i prvi `pg_restore` primer nalaze se u [oblasti 01, lekciji 03](../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md). Ovde se isti alati primenjuju na Brightwater kao deo plana backup-a i proverljivog restore testa, uz izdvojene pomoćne skripte.

## 5. Bezbedan kursni izvor i izlaz

Izvor za vežbu je `brightwater_postgresql_practice` u PostgreSQL 19 klasteru na portu `5433`. `pg_dump` samo čita tu bazu; izlazni dump zapisuje lokalni klijentski proces. Ne koristi port `5432`, ne pravi dump nad nepoznatom aplikacionom bazom i nikada ne postavljaj restore cilj na Brightwater, Chinook ili `sql_learning`.

Backup fajl može sadržati skoro sve podatke iz baze i zato se tretira kao osetljiv. Skripta za pravljenje kopije koristi `umask 077`, pravi jedinstven direktorijum ispod `fast-api-course-my-work/postgresql_for_beginners/playground/backups/12_03/` i ne prepisuje ranije pokretanje. Root `.gitignore` izuzima taj direktorijum iz Git-a; ne dodaj dump, checksum ili manifest u repozitorijum niti ih javno deli.

Alati se pozivaju iz `/usr/lib/postgresql/19/bin/`, jer `pg_dump` mora biti iste ili novije glavne verzije od servera. Proveri verzije alata i servera pre rada; opširnije objašnjenje verzijske razlike već je u [uvodnoj lekciji o dump-u](../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md).

## 6. Napravi i proveri backup

Iz korena repozitorijuma pokreni [skriptu za Brightwater backup](../playground/cli/13_postgresql_create_brightwater_backup.sh):

```bash
bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/13_postgresql_create_brightwater_backup.sh
```

Skripta prvo proverava da li klijent može da se poveže baš na `brightwater_postgresql_practice`, port `5433` i PostgreSQL 19. Zatim poziva `pg_dump --format=custom`, čuva izlaznu custom arhivu, pregleda njen sadržaj sa `pg_restore --list` i iz iste arhive generiše čitljiv plain SQL fajl. Tako oba izlaza predstavljaju isti snapshot, umesto dva dump-a pokrenuta u različitim trenucima.

Skripta takođe pravi `SHA256SUMS`, proverava checksum-e i upisuje `COMPLETE` tek kada svi prethodni koraci uspeju. Izlaz ispisuje apsolutnu putanju do backup direktorijuma i fajlova; zabeleži tu putanju jer će ti trebati za restore. Ako komanda stane greškom, direktorijum bez `COMPLETE` nije potvrđen backup i mora se pregledati pre daljeg korišćenja.

Očekivani fajlovi jednog uspešnog pokretanja su:

```text
brightwater.custom
brightwater.sql
archive_contents.txt
SHA256SUMS
COMPLETE
```

Custom arhiva koristi PostgreSQL format i nije običan tekst, iako joj ime ili ekstenzija mogu biti proizvoljni. `archive_contents.txt` je samo pregled sadržaja, `SHA256SUMS` detektuje promenu bajtova, a `COMPLETE` potvrđuje da je backup skripta završila svoje korake; nijedan od tih fajlova sam za sebe ne dokazuje da je baza uspešno obnovljena.

Isti osnovni postupak možeš razumeti i direktno kroz alate:

```bash
/usr/lib/postgresql/19/bin/pg_dump \
  -h /var/run/postgresql \
  -p 5433 \
  -d brightwater_postgresql_practice \
  --format=custom \
  --file=/putanja/do/novog/brightwater.custom

/usr/lib/postgresql/19/bin/pg_restore \
  --list \
  /putanja/do/novog/brightwater.custom

/usr/lib/postgresql/19/bin/pg_restore \
  --no-owner \
  --no-privileges \
  --file=/putanja/do/novog/brightwater.sql \
  /putanja/do/novog/brightwater.custom
```

U tim komandama zameni placeholder putanje stvarnim, novim putanjama. Nemoj izostaviti proveru da ciljni fajl ne postoji; alati za običan fajl ne treba da prepišu postojeći backup. `pg_restore --list` proverava da arhiva može da se pročita i navodi objekte, ali ne izvršava restore.

## 7. Restore samo u novu bazu

Restore menja bazu koja mu je izabrana kao cilj. [Restore skripta](../playground/cli/14_postgresql_restore_brightwater_backup.sh) zbog toga traži format, putanju dump-a i eksplicitno ime cilja sa prefiksom `brightwater_restore_`. Poziva `createdb` bez `--drop` i bez `--clean`; ako baza tog imena već postoji, komanda se zaustavlja umesto da je prepiše.

Posle prethodnog backup pokretanja kopiraj stvarnu putanju do fajla iz njegovog izlaza i izaberi jedinstveno ime odredišne baze:

```bash
backup_file="/apsolutna/putanja/izlaza/brightwater.custom"
target_db="brightwater_restore_custom_$(date -u +%Y%m%dT%H%M%SZ)"

bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/14_postgresql_restore_brightwater_backup.sh \
  custom "$backup_file" "$target_db"
```

Za plain SQL dump pokreni istu skriptu sa formatom `plain`, stvarnom putanjom do `brightwater.sql` i drugim, jedinstvenim ciljnim imenom:

```bash
backup_file="/apsolutna/putanja/izlaza/brightwater.sql"
target_db="brightwater_restore_plain_$(date -u +%Y%m%dT%H%M%SZ)"

bash fast-api-course-my-work/postgresql_for_beginners/playground/cli/14_postgresql_restore_brightwater_backup.sh \
  plain "$backup_file" "$target_db"
```

Custom format vraća `pg_restore`; plain SQL izvršava `psql` sa `ON_ERROR_STOP` i jednom transakcijom. Obe putanje prave novu praznu bazu iz `template0`, preskaču vlasnike i privilegije iz dump-a radi lokalnog probnog restore-a, a zatim pokreću [read-only SQL provere](../sql/12_postgresql_administration_UPDATED/03_backup_restore_verification.sql).

Skripta odbija ime koje ne počinje sa `brightwater_restore_` i `createdb` odbija već postojeće ime. Ona namerno **ne briše ni ciljnu bazu ako restore ne uspe**; pročitaj grešku, proveri bazu i za sledeći pokušaj koristi novo jedinstveno ime. Ne dodaj `--clean`, `--create` ili `dropdb` u ovaj postupak. Restore ne testira se nad aktivnom izvornom bazom.

Plain SQL i custom arhive izvršavaju naredbe definicija i sadržaja baze. Zato restore-uj ih samo ako znaš izvor dump-a i imaš poverenja u njegov sadržaj; dump nepoznatog autora može da sadrži SQL kod koji se izvršava pod privilegijama korisnika koji ga vraća.

## 8. Provera posle restore-a

Provera ide u nekoliko koraka, jer svaki odgovara na drugo pitanje:

1. `pg_restore --list` potvrđuje da se custom arhiva može parsirati i prikazuje njen sadržaj.
2. `sha256sum -c SHA256SUMS` potvrđuje da se fajlovi nisu izmenili posle izračunavanja kontrolnih suma.
3. Uspeli `pg_restore` ili `psql` potvrđuje da je alat mogao da izvrši restore tok u praznoj bazi.
4. `03_backup_restore_verification.sql` prikazuje ime baze, stvarne brojeve redova, poređenje sa poznatim Brightwater uzorkom, poslednji datum porudžbine i eventualne nevalidirane ograničavajuće ključeve.
5. Za produkcionu aplikaciju dodatno bi sledili aplikacioni smoke test, provera privilegija i odobrenje pre preusmeravanja korisnika na obnovljenu bazu.

Trenutni Brightwater uzorak ima 14 kategorija, 500 kupaca, 41 zaposlenog, 6.826 stavki porudžbina, 3.413 porudžbina, 60 proizvoda, 6 prodavnica i 6 dobavljača; najnoviji datum porudžbine je `2026-10-31`. Te vrednosti su referenca za ovu kopiju, ne univerzalne konstante. Ako se kursni podaci legitimno promene, uporedi izvor i obnovljeni cilj umesto da razliku automatski proglasiš kvarom.

PostgreSQL nema direktnu SQLite `PRAGMA integrity_check` komandu koja u jednom rezultatu potvrđuje sve. `pg_restore --list` ne čita obnovljene tabele, checksum ne proverava semantičku ispravnost podataka, a jednaki brojevi redova ne dokazuju jednakost svake vrednosti. Kombinuj proveru arhive, uspešan test restore-a, upite nad obnovljenom bazom i redovne zdravstvene provere; napredna dijagnostika nije cilj ove lekcije.

## 9. Backup plan, čuvanje i česte greške

Jednostavan plan za malu organizaciju može početi sa jednim dnevnim logičkim backup-om, sedam dnevnih kopija i četiri nedeljne kopije, najmanje jednom odvojenom ili off-site kopijom i mesečnim restore testom. To je samo polazna politika: učestalost mora da odgovara RPO-u, vreme obnove mora da odgovara RTO-u, a trošak prostora i zaštita ličnih ili poslovnih podataka moraju biti razmotreni zajedno.

Backup skripta ove lekcije pravi novi lokalni izlaz, ali ne automatizuje brisanje starih fajlova, enkripciju, slanje na cloud ili promenu produkcione konfiguracije. Retention pravilo treba jasno da kaže ko uklanja stare kopije, kako se proverava neuspeh posla i gde se čuva kopija ako se pokvari ceo računar ili WSL okruženje.

| Simptom ili greška                                 | Šta proveriti                                                                                                              |
| -------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `pg_dump` prijavljuje nepodržanu verziju servera   | Uporedi glavnu verziju servera sa verzijom `pg_dump`; koristi PostgreSQL 19 klijent za ovaj port.                          |
| Backup fajl postoji, ali nema `COMPLETE`           | Pokretanje je prekinuto ili je neka provera pala; ne predstavljaj ga kao potvrđen backup.                                  |
| `pg_restore --list` uspe, ali restore ne uspe      | Proveri ciljni DB, poruku greške, dozvole i tip arhive; ne ponavljaj preko delimično obnovljene baze.                      |
| `createdb` javlja da ime već postoji               | Izaberi drugo jedinstveno `brightwater_restore_...` ime; nikad ne briši postojeći DB da bi oslobodio ime.                  |
| Restore uspe, ali brojevi ne odgovaraju očekivanim | Uporedi izvor i cilj; moguće je da je izvorni uzorak promenjen ili da koristiš drugi dump.                                 |
| Backup kopija je samo na istom disku kao izvor     | Ona ne štiti od kvara tog diska ili celog hosta; planiraj kontrolisanu zasebnu lokaciju.                                   |
| Pokušavaš da kopiraš serverov data directory       | Nemoj ručno kopirati aktivne PostgreSQL datoteke; koristi `pg_basebackup`/WAL proceduru uz administratorsku konfiguraciju. |

`pg_dumpall --globals-only` može biti potreban kada se oporavlja ceo klaster, ali njegov sadržaj treba zaštititi kao privilegovani backup, a ne slati u Git ili deliti u chatu. `pg_basebackup`, WAL archiving i point-in-time recovery zahtevaju koordinisan plan i nisu komande koje treba isprobavati nad portom `5433` bez dogovorenog odredišta i privilegija.

## 10. Veza sa SQLAlchemy 2.0

SQLAlchemy 2.0 upravlja konekcijama, transakcijama, SQL izrazima i ORM mapiranjima; ne pruža ekvivalent PostgreSQL `pg_dump`, `pg_restore` ili `pg_basebackup` alata. Backup je administratorski proces koji mora da upravlja formatom arhive, verzijom klijenta, lokalnim skladištem, privilegijama, restore ciljem i politikom zadržavanja, pa ga ne treba predstavljati kao običan `Session` ili `Engine` upit.

SQLAlchemy aplikacija može posle obnove koristiti normalne konekcije za aplikacione smoke testove i provere poslovnih pravila, ali šema, privilegije i podaci vraćaju se namenskim PostgreSQL alatima. Zato ova lekcija nema zaseban SQLAlchemy `.py` backup fajl: takav wrapper bi samo pokretao spoljašnje procese i zamaglio razliku između ORM-a i administratorskog alata. Provere za vežbu su zato u read-only SQL fajlu.

## 11. Vežbe

1. U terminalu iz korena repozitorijuma proveri verzije `psql`, `pg_dump`, `pg_restore` i `pg_basebackup`; proveri da server na portu `5433` jeste PostgreSQL 19.
2. Pokreni [backup skriptu](../playground/cli/13_postgresql_create_brightwater_backup.sh) i zabeleži izlazni direktorijum, putanju do custom arhive i plain SQL dump-a.
3. Pregledaj `archive_contents.txt`, proveri `SHA256SUMS` i objasni zašto ni uspešan checksum ni `pg_restore --list` ne zamenjuju restore test.
4. Vrati custom arhivu u novo ime `brightwater_restore_custom_<jedinstveni_sufiks>` pomoću [restore skripte](../playground/cli/14_postgresql_restore_brightwater_backup.sh); ne koristi postojeću bazu.
5. Ponovi restore plain SQL fajla u drugu novu bazu `brightwater_restore_plain_<jedinstveni_sufiks>`.
6. Uporedi izlaz [SQL provere](../sql/12_postgresql_administration_UPDATED/03_backup_restore_verification.sql) nad izvorom i oba cilja.
7. Napiši kratku politiku sa RPO, RTO, brojem dnevnih/nedeljnih kopija, off-site lokacijom i učestalošću test restore-a.
8. Objasni na visokom nivou kada je potreban `pg_basebackup` i WAL, a zašto ih ova vežba ne pokreće.

## 12. Samoprovera

1. Koja je razlika između logičkog `pg_dump` fajla i fizičkog PostgreSQL backup-a?
2. Šta RPO meri, a šta RTO?
3. Zašto se plain SQL vraća pomoću `psql`, a custom arhiva pomoću `pg_restore`?
4. Šta potvrđuje `pg_restore --list`, a šta ne potvrđuje?
5. Zašto backup skripta generiše custom i plain fajl iz iste arhive?
6. Zašto se svaki restore radi u novoj bazi i zašto restore skripta ne briše cilj ako nešto pođe po zlu?
7. Zašto `pg_dump` ne sadrži definicije svih rola i tablespaces celog klastera?
8. Zašto SHA-256 checksum nije dokaz da dump može uspešno da se restore-uje?
9. Zašto SQLite `.backup` nije isto što i `pg_dump --format=custom`?
10. Kada su potrebni `pg_basebackup`, WAL arhiviranje i `pg_verifybackup`?
11. Zašto SQLAlchemy ORM nije zamena za `pg_dump` i `pg_restore`?
12. Kako čuvanje backup-a samo na istom računaru utiče na plan oporavka?

## Izvori za dalje čitanje

- [PostgreSQL 19 — `pg_dump`](https://www.postgresql.org/docs/19/app-pgdump.html)
- [PostgreSQL 19 — `pg_restore`](https://www.postgresql.org/docs/19/app-pgrestore.html)
- [PostgreSQL 19 — `pg_dumpall`](https://www.postgresql.org/docs/19/app-pg-dumpall.html)
- [PostgreSQL 19 — `pg_basebackup`](https://www.postgresql.org/docs/19/app-pgbasebackup.html)
- [PostgreSQL 19 — `pg_verifybackup`](https://www.postgresql.org/docs/19/app-pgverifybackup.html)
- [PostgreSQL 19 — Backup i restore](https://www.postgresql.org/docs/19/backup.html)
- [PostgreSQL dump i restore, oblast 01](../01_some_basic_sql_commands/03_postgresql_dump_and_restore.md)
- [SQLite izvorna lekcija 12/03](../../sqlite_for_beginners/12_DB_administration_looking_after_a_DB_UPDATED/03_back_up_and_restore.md)
- [PostgreSQL CLI vežbe](../playground/cli/README.md)
