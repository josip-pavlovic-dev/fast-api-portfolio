# Lokalne baze za vežbanje

Ovaj folder sadrži lokalne, ignorisane fajlove baza:

- `chinook_practice.db` — kopija kursne Chinook baze za upite iz lekcija.
- `brightwater_practice.db` — radna kopija Brightwater baze za ažurirani deo kursa.
- `sandbox.db` — lokalna probna baza za eksperimente; može već sadržati podatke i ne treba pretpostaviti da je prazna.

Kreiraj baze iz korena repozitorijuma pomoću komandi iz [README-a za playground](../README.md#priprema-baza), tek pošto proveriš da ciljni fajlovi ne postoje. Originalne baze [Chinook](../../chinook/chinook.db) i [Brightwater](../../07_course_updates_intro/SQLite_course_lesson_files/brightwater.db) su referentni fajlovi i ne služe za vežbe koje menjaju podatke.

Za čitanje radnih kopija koristi read-only konekciju; izmene i zamenu postojećih radnih ili probnih baza radi samo kada su izričito dogovorene.

Stari deo kursa koristi Chinook, a ažurirani deo prvenstveno Brightwater; Chinook je sekundaran za poređenje. SQLAlchemy paketi [Chinook](../../sqlalchemy_chinook/README.md) i [Brightwater](../../sqlalchemy_brightwater/README.md) podrazumevano otvaraju svoje radne kopije read-only.

Za izolovanu vežbu koja menja tabele ili podatke koristi novu `sqlite3 :memory:` konekciju kada je lekcija predviđa. Ta baza je vezana za konekciju i nestaje njenim zatvaranjem; nije isto što i `sandbox.db`.

Pre upotrebe bilo koje trajne probne baze proveri njen sadržaj i uputstvo vežbe. `-readonly` štiti glavnu bazu otvorene konekcije, ali ne sprečava CLI komande poput `.output` da pišu u drugi fajl.

Ako Brightwater radna kopija ne postoji, može se napraviti konzistentna kopija izvora iz root-a repozitorijuma:

```bash
sqlite3 -readonly 'fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db' \
  "VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db';"
```

Pre pokretanja proveri da odredišni fajl **ne postoji**.

Ne koristi ovu komandu za prepisivanje ili reset postojeće radne kopije. Za čitanje je zatim otvori sa `sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db`.

**Baze u ovom playground folderu**, kao i njihovi journal/WAL prateći fajlovi, ignorisane su u Git-u. Referentne kursne baze nalaze se na drugim putanjama i prate se u repozitorijumu.

**NAPOMENA:** Ovaj README je verzionisan; ponovno kreiranje radnih kopija ne čuva eventualne izmene i ne sme prepisati postojeće fajlove.

---
