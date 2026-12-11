# Oblast 11 — Savremene PostgreSQL mogućnosti

Ova oblast prenosi moderni deo SQLite kursa na PostgreSQL i nadovezuje se na upite, relacije i transakcije iz ranijih oblasti. Fokus je na analitičkim upitima, JSON podacima, pretrazi teksta i indeksima, uz proveru PostgreSQL rešenja umesto pretpostavke da SQLite funkcije imaju direktan ekvivalent.

## Plan lekcija

| # | Planirana PostgreSQL tema | SQLite izvor |
| -: | --- | --- |
| 1 | Prozorske funkcije: `ROW_NUMBER()`, `RANK()` i najvećih N po grupi | [SQLite lekcija 01](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md) |
| 2 | Tekući zbirovi i pokretni proseci | [SQLite lekcija 02](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md) |
| 3 | PostgreSQL `JSON` i `JSONB` | [SQLite JSON lekcija](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md) |
| 4 | PostgreSQL full-text search | [SQLite FTS5 lekcija](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md) |
| 5 | Indeksi i plan izvršavanja upita | [SQLite indeksi i `EXPLAIN QUERY PLAN`](../../sqlite_for_beginners/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md) |

## Fokus oblasti

- Prozorska funkcija računa rezultat preko okvira redova bez njihovog sažimanja u jedan red po grupi; obradi particionisanje, redosled i okvir prozora odvojeno.
- PostgreSQL `jsonb` omogućava strukturisano pretraživanje i indekse, ali nije bajt-po-bajt čuvar izvornog JSON teksta. Uporedi ga sa `json` i SQLite JSON funkcijama.
- Poveži SQLite FTS5 sa PostgreSQL full-text search pojmovima `tsvector` i `tsquery`; objasni da se konfiguracija jezika i tokenizacija razlikuju.
- Indeks ima cenu pri izmenama podataka i ne ubrzava svaki upit. Poredi planove na poznatom upitu i koristi tipove indeksa samo u granicama onoga što lekcija može proveriti.
- `EXPLAIN ANALYZE` zaista izvršava naredbu; koristi ga samo za bezbedne `SELECT` upite nad nastavnim podacima.

## Vežbe i baza

Čitanje i analizu planova radi nad `brightwater_postgresql_practice` na portu `5433`. Vežbe koje kreiraju ili menjaju indekse, tabele ili podatke pokreći isključivo nad `sql_learning` ili drugom namenskom probnom bazom. SQL skripte će se dodavati u `../sql/11_modern_postgresql_UPDATED/`; SQLAlchemy 2.0 primere uključi kada se mogu prikazati kroz `func`, prozorske izraze ili PostgreSQL tipove bez skrivanja SQL ponašanja iza ORM-a.
