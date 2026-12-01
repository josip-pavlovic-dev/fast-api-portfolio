# Lokalne baze za vežbanje

Ovaj folder sadrži lokalne, ignorisane fajlove baza:

- `chinook_practice.db` — kopija kursne Chinook baze za upite iz lekcija.
- `brightwater_practice.db` — radna kopija Brightwater baze za ažurirani deo kursa.
- `sandbox.db` — prazna baza za samostalne eksperimente i buduće vežbe koje menjaju šemu ili podatke.

Kreiraj baze iz root-a repozitorijuma pomoću komandi iz [README-a za playground](../README.md#priprema-baza). Originalne Chinook i Brightwater baze ne menjaj. Za čitanje radnih kopija koristi read-only konekciju; izmene i zamenu radnih baza radi samo kada su izričito dogovorene.

Ako Brightwater radna kopija ne postoji, može se napraviti konzistentna kopija izvora iz root-a repozitorijuma:

```bash
sqlite3 -readonly 'fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db' \
  "VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db';"
```

Pre pokretanja proveri da odredišni fajl **ne postoji**. Ne koristi ovu komandu za prepisivanje ili reset postojeće radne kopije. Za čitanje je zatim otvori sa `sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db`.

**SQLite baze su lokalni binarni fajlovi** i ne čuvaju se u Git-u. Zato se ovaj README fajl čuva u repozitorijumu, dok baze možeš u svakom trenutku ponovo da kreiraš prema uputstvima iz [README-a za playground](../README.md#priprema-baza).
