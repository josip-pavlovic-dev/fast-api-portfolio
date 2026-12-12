# 01 — Arhitektura PostgreSQL-a, MVCC i WAL

Ovaj modul uspostavlja mentalni model koji pomaže da se objasne tri pitanja: šta se dešava između SQL klijenta i servera, kako PostgreSQL omogućava da čitaoci i pisci rade istovremeno i kako potvrđena transakcija preživi pad servera. Fokus je na uzročno-posledičnim vezama i proverenim posmatranjima, ne na memorisanju svih unutrašnjih struktura.

## Ciljevi i bezbedan kontekst

Po završetku modula moći ćeš da opišeš tipičan tok konekcije i upita, razlikuješ shared buffers od WAL-a i trajnih heap/index fajlova, objasniš zašto `UPDATE` stvara novu verziju reda, povežeš snapshot-e sa konkurentnim čitanjem i objasniš zašto su vacuum i WAL bitni za dugoročan rad. SQL vežba koristi samo `senior_learning` u lokalnom PostgreSQL 19 klasteru na portu `5433`; nijedan primer ne menja kursne baze.

## 1. Server, backend procesi i deljena memorija

U tipičnom PostgreSQL okruženju server je skup procesa koji upravljaju jednim klasterom. Glavni server proces prima zahteve za konekciju, a za svaku prihvaćenu klijentsku konekciju pokreće backend proces koji obrađuje SQL tog klijenta; klijent i backend komuniciraju protokolom PostgreSQL. Pozadinski procesi obavljaju poslove koji nisu vezani samo za jedan klijent, na primer upis WAL-a, checkpoint i autovacuum. Tačan skup procesa zavisi od verzije, konfiguracije i uključenih funkcija.

Backend-i i pozadinski procesi razmenjuju podatke kroz deljene memorijske strukture. `shared_buffers` je PostgreSQL-ov zajednički keš stranica tabela i indeksa; operativni sistem ima i svoj keš fajlova. Zato „podatak nije upisan u heap fajl u istom trenutku kada je transakcija potvrđena” ne znači da PostgreSQL zanemaruje trajnost — potvrda se oslanja na WAL protokol opisan niže.

```mermaid
flowchart LR
    C[SQL klijent] -->|konekcija i SQL| P[Glavni PostgreSQL proces]
    P --> B[Backend procesa za konekciju]
    B <--> S[Deljena memorija: shared buffers i WAL buffers]
    S -->|izmenjene stranice kasnije| D[Heap i index fajlovi]
    B -->|WAL zapisi| W[WAL fajlovi]
    W -->|flush pre potvrde po podrazumevanom režimu| B
    CP[Checkpointer] -->|checkpoint: flush izmenjenih stranica| D
    W -->|replay posle pada| D
```

Dijagram prikazuje logički tok, ne precizan raspored svakog sistemskog poziva. Backend može da čita i menja keširane stranice, dok checkpointer i drugi procesi upravljaju njihovim upisom na disk; WAL je odvojen niz zapisa potreban za oporavak i druge funkcije.

## 2. WAL i trajnost potvrđene transakcije

**Write-Ahead Log** (`WAL`, dnevnik unapred upisanih zapisa) beleži promene koje se mogu ponoviti tokom oporavka. Osnovno pravilo je „log pre podataka”: odgovarajući WAL zapis mora biti sačuvan pre nego što se izmenjena stranica tabele ili indeksa smatra trajno upisanom. Kada je `synchronous_commit` podrazumevani `on`, server u uobičajenoj lokalnoj konfiguraciji sačekuje da WAL zapis transakcije bude ispražnjen na trajno skladište pre nego što klijentu potvrdi commit; ako je konfigurisana sinhrona replika, detalji čekanja uključuju i podešenu replikaciju.

Zbog toga commit ne zahteva da baš svaka promenjena stranica tabele i indeksa bude odmah upisana na svoje konačno mesto. WAL čuva dovoljno informacija da oporavak nakon pada ponovi potrebne promene. Ovo objašnjava zašto je WAL ključan za crash recovery, arhiviranje i replikaciju, ali **WAL sam po sebi nije backup**: oporavak do ranijeg vremena zahteva odgovarajuću osnovnu backup kopiju i potrebne WAL segmente.

WAL trajnost zavisi od podešavanja i pouzdanog skladišta. `synchronous_commit = off` može dozvoliti gubitak najskorije potvrđenih transakcija nakon pada, a isključivanje `fsync` uklanja važne zaštite od pada sistema; ne menjaj ova podešavanja radi kratkog benchmark-a na bazi koja treba da bude pouzdana. Mehanizmi servera ne mogu popraviti uređaj koji pogrešno prijavi da je podatak trajno zapisan.

**LSN** (Log Sequence Number) je pozicija u WAL nizu i može se koristiti za poređenje napretka WAL-a, oporavka ili replikacije. Ne moraš ručno parsirati WAL da bi razumeo osnovni tok; za početnu proveru koristi zvanične server statistike i kontrolisane demonstracije.

## 3. Checkpoint i oporavak posle pada

**Checkpoint** je kontrolna tačka oporavka: PostgreSQL upisuje izmenjene stranice iz memorije i checkpoint zapis u WAL, tako da pri sledećem pokretanju može da počne redo oporavak od poznate tačke. Checkpoint nije backup. Njegova učestalost i raspoređivanje upisa utiču na količinu WAL-a potrebnu za crash recovery, trajanje oporavka i I/O opterećenje; podešavanje se radi na osnovu merenja i zahteva sistema, ne napamet.

Tok pojednostavljeno izgleda ovako: backend izmeni podatak i generiše WAL; commit potvrdi odgovarajuće WAL zapise prema izabranom režimu; dirty stranice mogu biti zapisane kasnije; checkpoint obezbedi tačku od koje će se oporavak nastaviti; nakon neočekivanog pada server ponavlja WAL zapise potrebne da baza vrati konzistentno stanje. Iz toga sledi razlika između **trajnosti commita** i **trenutnog upisa heap stranice** — to nisu ista operacija.

## 4. MVCC: verzije redova i snapshot-i

**MVCC** (Multi-Version Concurrency Control, kontrola konkurentnosti sa više verzija) omogućava čitanjima da vide konzistentan skup podataka bez blokiranja svakog pisca i omogućava kontrolisanu konkurentnost pisaca. Upit radi nad **snapshot-om** — pogledom na to koje verzije redova su vidljive transakciji u određenom trenutku. U PostgreSQL-u `READ COMMITTED` podrazumevano pravi novi snapshot za svaki SQL iskaz, dok `REPEATABLE READ` čuva stabilniji snapshot tokom transakcije.

Pri `UPDATE`-u PostgreSQL tipično stvara novu verziju reda umesto da prepiše staru verziju na mestu. `DELETE` čini verziju nevidljivom za buduće snapshot-e, ali prostor ne može odmah biti ponovo korišćen dok neki aktivni snapshot još može da vidi staru verziju. Interna polja kao `xmin` i `xmax` pomažu PostgreSQL-u da prati vidljivost verzija; za uobičajenu aplikacionu logiku koristi zvanične transakcione i SQL funkcije, a ne oslanjanje na te interne vrednosti kao stabilan API.

### Kontrolisana demonstracija sa dve sesije

Pokreni blok „Postavi MVCC laboratoriju” iz [SQL vežbe](./sql/01_architecture_mvcc_and_wal.sql) jednom nad `senior_learning`. Otvori dve SQLTools konekcije ka istoj bazi i potvrdi `current_database()` u obe.

1. U **Sesiji A** pokreni transakciju i izmenu, ali još nemoj `COMMIT`:

   ```sql
   BEGIN;
   UPDATE senior_lab.mvcc_demo
   SET note = 'uncommitted from session A'
   WHERE demo_key = 1;
   ```

2. Dok je A još otvorena, u **Sesiji B** pokreni običan `SELECT`:

   ```sql
   SELECT note
   FROM senior_lab.mvcc_demo
   WHERE demo_key = 1;
   ```

   Pri podrazumevanom `READ COMMITTED` B vidi prethodnu potvrđenu vrednost, a ne nepotvrđenu izmenu iz A. Ovo je primer izolacije nepotvrđenih promena, ne dokaz da PostgreSQL nema konkurentna zaključavanja.

3. U A pokreni `COMMIT`, zatim ponovi isti `SELECT` u B kao novi iskaz. Uz `READ COMMITTED`, B sada vidi potvrđenu novu vrednost. Ako je B unutar `REPEATABLE READ` transakcije, rezultat ostaje vezan za njen snapshot; prvo završi tu transakciju pa ponovi proveru.

4. Vrati laboratorijski red na početnu vrednost kada završiš:

   ```sql
   UPDATE senior_lab.mvcc_demo
   SET note = 'committed original'
   WHERE demo_key = 1;
   ```

   Ova demonstracija menja samo red u `senior_learning.senior_lab.mvcc_demo`.

## 5. Vacuum, dead tuples i granice čišćenja

Stare verzije redova koje više nisu vidljive nijednoj transakciji nazivaju se **dead tuples**. `VACUUM` pronalazi prostor koji je bezbedno ponovo upotrebiti i obavlja važne poslove održavanja vidljivosti i transakcionih ID-jeva; uobičajeni vacuum uglavnom ne smanjuje fizički fajl tabele nazad operativnom sistemu. **Autovacuum** je skup pozadinskih procesa koji automatski pokreću vacuum i analizu kada pragovi i uslovi to zahtevaju.

Dugo otvorena transakcija može zadržati stari snapshot i sprečiti da se neke verzije smatraju mrtvima; u produkcionom sistemu replication slot-ovi i drugi horizon-i mogu takođe zadržavati WAL ili ograničavati čišćenje. Zato ne treba zaključiti „autovacuum ne radi” samo zato što fajl nije manji: proveri sesije, starost transakcija, statistike tabela, konfiguraciju i stvarni disk prostor. `VACUUM FULL` nije rutinski ekvivalent običnom `VACUUM`-u — prepisuje tabelu i traži snažno zaključavanje, pa se primenjuje tek uz jasan plan.

Statistički prikazi kao `pg_stat_user_tables.n_dead_tup` su korisni signali, ne uvek tačan broj fizički uklonjivih redova. U ovom modulu upit nad njima je samo za čitanje i može vratiti nula redova dok se laboratorijska tabela ne napravi.

## 6. Posmatranje sesije i laboratorije

Najpre potvrdi gde si povezan i identifikuj svoj backend:

```sql
SELECT
    current_database() AS database_name,
    current_user AS role_name,
    current_setting('server_version') AS server_version,
    pg_backend_pid() AS backend_pid;
```

Upit iz SQL vežbe nad `pg_stat_activity` prikazuje metapodatke sesija u istoj bazi, ali namerno ne čita tekst upita drugih korisnika. Uobičajenoj ulozi vidljivost nekih tuđih podataka može biti ograničena; za ovu vežbu koristi samo svoje konekcije.

## 7. Česta pogrešna shvatanja

- „Commit znači da se svaka tabela/indeks stranica već nalazi na svom konačnom heap/index fajlu”: ne; commit trajnost se uobičajeno postiže WAL flush-om, a data stranice se mogu upisati kasnije.
- „MVCC znači da čitaoci i pisci nikad ne čekaju”: snapshot-i smanjuju potrebu za međusobnim blokiranjem, ali pisci, DDL, zaključavanja redova i resursi i dalje mogu napraviti čekanja.
- „WAL je backup”: WAL može učestvovati u PITR-u ili replikaciji, ali bez odgovarajuće osnovne kopije i ispravnog lanca WAL-a ne predstavlja samostalni restore plan.
- „VACUUM mora da smanji veličinu fajla”: običan vacuum prvenstveno čini prostor ponovo dostupnim za reuse unutar relacije; fizičko smanjenje je druga operacija sa drugačijim troškovima.
- „Interna polja tuple-a su aplikacioni identifikatori”: `xmin`, `xmax` i `ctid` imaju internu namenu i nisu zamena za stabilan primarni ključ.

## Šta treba razumeti na Senior nivou

Temeljno razumi redosled WAL → potvrda → kasniji upis stranica i kako snapshot-i utiču na vidljivost; to znanje omogućava da ispravno tumačiš commit, crash recovery i konkurentne upite. Za svaki produkcioni zaključak dodaj dokaz: posmatranje aktivne sesije, plan, statistiku, konfiguraciju i kontrolisano merenje. Interni format svakog WAL zapisa ili implementacioni detalji svake sistemske strukture nisu cilj ovog uvodnog modula.

## Veza sa SQLAlchemy 2.0

SQLAlchemy `Session` mapira na aplikacionu jedinicu rada i drži transakcioni kontekst, ali ne zamenjuje PostgreSQL MVCC, WAL ili isolation level. Poziv `Session.commit()` traži commit na serveru; ponašanje vidljivosti i trajnosti zatim određuju PostgreSQL konfiguracija, izolacija i okruženje skladišta. Duga ORM sesija ili transakcija može zadržavati snapshot, zato aplikacija treba da ograniči trajanje transakcija i zatvara sesije prema svom životnom ciklusu.

## Zvanični izvori

- [PostgreSQL 19 — Architectural Fundamentals](https://www.postgresql.org/docs/19/tutorial-arch.html)
- [PostgreSQL 19 — Concurrency Control / MVCC](https://www.postgresql.org/docs/19/mvcc.html)
- [PostgreSQL 19 — Reliability and the Write-Ahead Log](https://www.postgresql.org/docs/19/wal.html)
- [PostgreSQL 19 — WAL Configuration](https://www.postgresql.org/docs/19/wal-configuration.html)
- [PostgreSQL 19 — Routine Database Maintenance Tasks](https://www.postgresql.org/docs/19/maintenance.html)
- [PostgreSQL 19 — Vacuuming](https://www.postgresql.org/docs/19/runtime-config-vacuum.html)
