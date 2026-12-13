# Dan 01 — Šta je PostgreSQL i kako funkcioniše serverski model

## Pitanje korisnika

> Da li je tačno da PostgreSQL server znači jedan proces i da `psql` automatski pokreće server?

---

## Odgovor

Osnovna zamisao lekcije je ispravna: PostgreSQL je DBMS čiji serverski deo upravlja bazama, dok se `psql` i aplikacije povezuju kao klijenti. `PostgreSQL` se u tipičnom radu ne koristi otvaranjem jednog lokalnog `.db` fajla kao `SQLite`.

`psql --version` prikazuje verziju klijentskog programa, a `SELECT version()` prikazuje verziju servera na koji je sesija povezana. Ovo jasno ilustruje razliku između klijenta i servera, jer oni mogu imati različite verzije i nezavisno se ažurirati.

**ZAKLJUČAK:** `PostgreSQL` server nije jedan proces i `psql` ne pokreće automatski server. Server se **pokreće nezavisno**, a `psql` se povezuje na već aktivnu instancu pokrenutog servera preko odgovarajuće mrežne konekcije ili lokalnog socket-a.

---

### PostgreSQL je objektno-relacioni sistem

Zvanična dokumentacija klasifikuje PostgreSQL kao **objektno-relacioni sistem za upravljanje bazom podataka** (ORDBMS). Njegov osnovni model za potrebe ovog kursa ostaje relacioni: tabele, redovi, kolone, ključevi i veze. Reč „objektno-relacioni“ ukazuje da PostgreSQL pored toga podržava proširenja, na primer korisnički definisane tipove. Zato nije pogrešno naglašavati relacioni model, ali je preciznije nazvati ceo sistem objektno-relacionim.

---

### Serverska instanca nije jedan operativni sistemski proces

Najbitnija ispravka odnosi se na tvrdnju da PostgreSQL serverska instanca znači jedan `postgres` proces. PostgreSQL koristi **procesni model po konekciji**: glavni serverski proces, često nazvan `postmaster`, prihvata zahteve i pokreće zaseban _backend_ proces za svaku klijentsku konekciju. Server koristi i dodatne pozadinske procese. Ti procesi sarađuju nad istim klasterom baza, pa je i dalje smisleno govoriti o jednoj pokrenutoj serverskoj instanci, ali ne i o jednom jedinom procesu.

U PostgreSQL dokumentaciji, **klaster baza podataka** (_database cluster_) znači skup baza kojima upravlja jedna serverska instanca. To nije isto značenje kao „klaster“ u distribuiranoj arhitekturi sa više čvorova. Na primer, `Citus` je PostgreSQL proširenje koje može rasporediti rad na više čvorova; `CockroachDB` je distribuirani relacioni sistem. Oba primera koriste termin klaster u širem, distribuiranom smislu, što treba razlikovati od lokalnog PostgreSQL klastera baza.

Procesni model možeš posmatrati kroz sistemski prikaz aktivnosti. Ovaj upit je samo za čitanje; dostupni redovi i detalji zavise od privilegija i od toga koji su procesi aktivni:

```sql
SELECT pid, application_name, state
FROM pg_stat_activity
ORDER BY pid;
```

Pogled `pg_stat_activity` daje po jedan red za svaki serverski proces; klijentske konekcije se obrađuju u svojim _backend_ procesima, a prikaz može obuhvatiti i pozadinske procese. Upit je praktična ilustracija procesnog modela, ali nije zamena za zvanični opis arhitekture.

---

### Dodatna preciziranja o PostgreSQL serveru i klijentu

- **SQL i prenosivost:** SQL je standardizovan jezik, ali PostgreSQL podržava veliki deo standarda i dodaje sopstvena proširenja. Zbog toga SQL upit iz jednog sistema nije nužno potpuno prenosiv u drugi.

- **Šema `public`:** Putanja pretrage (`search_path`) je redosled šema kroz koji se razrešavaju imena objekata napisana bez prefiksa šeme. `public` je uobičajeno uključena u početnu putanju, ali ona može biti promenjena; zato `public` nije bezuslovno podrazumevana šema u svakom podešavanju.

- **Direktorijum podataka:** PostgreSQL server upravlja direktorijumom podataka klastera. _Tablespace_ je objekat koji određuje lokaciju za fizičke fajlove baze; tabele i indeksi zato mogu biti smešteni i izvan glavnog direktorijuma, pa nije tačno da su svi fajlovi uvek unutar jednog `PGDATA` direktorijuma.

- **Udaljeni server:** To znači da je PostgreSQL instanca dostupna klijentu preko mreže; server može biti na fizičkoj mašini, virtuelnoj mašini, VPS-u ili u upravljanom cloud servisu. TCP/IP se koristi za mrežno povezivanje, dok je Unix socket lokalni način konekcije na Unix-sličnim sistemima.

- **Bezbednost konekcije:** Server može da kontroliše više istovremenih klijenata i da primenjuje autentifikaciju, privilegije i pravila baze, ali udaljena konekcija nije automatski bezbedna. Potrebna je odgovarajuća konfiguracija rola, autentifikacije, mrežnog pristupa i enkripcije.

---

### Provera servera kome si povezan

U `psql` promptu možeš proveriti aktivnu bazu, rolu i verziju servera bez menjanja podataka:

```sql
SELECT current_database() AS database_name,
       current_user AS database_role,
       version() AS server_version;
```

`psql --version` i ovaj upit proveravaju različite komponente: prvi proverava lokalni klijentski alat, a drugi server preko već uspostavljene konekcije. U lokalnim vežbama navedi port `5433` kako se sesija ne bi slučajno povezala sa drugim klasterom na portu `5432`.

---

### Zvanični izvori

- [PostgreSQL 19 — What Is PostgreSQL?](https://www.postgresql.org/docs/19/intro-whatis.html)
- [PostgreSQL 19 — Tutorial: Concepts](https://www.postgresql.org/docs/19/tutorial-concepts.html)
- [PostgreSQL 19 — Architectural Fundamentals](https://www.postgresql.org/docs/19/tutorial-arch.html)
- [PostgreSQL 19 — How Connections Are Established](https://www.postgresql.org/docs/19/connect-estab.html)
- [PostgreSQL 19 — Monitoring Database Activity](https://www.postgresql.org/docs/19/monitoring-stats.html)
- [PostgreSQL 19 — Schemas and the Search Path](https://www.postgresql.org/docs/19/ddl-schemas.html#DDL-SCHEMAS-PATH)
- [PostgreSQL 19 — Tablespaces](https://www.postgresql.org/docs/19/manage-ag-tablespaces.html)

---
