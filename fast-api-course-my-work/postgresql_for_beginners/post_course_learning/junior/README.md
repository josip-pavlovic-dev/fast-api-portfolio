# Junior putanja — praktičan PostgreSQL

Junior putanja gradi pouzdanu svakodnevnu praksu nakon osnovnog SQL/PostgreSQL kursa. Naglasak je na dobrim odlukama pri dizajnu, bezbednom menjanju podataka, čitljivim upitima i osnovnoj proveri ponašanja servera — ne na pamćenju svake napredne interne pojedinosti.

Koristi bazu `junior_learning` i SQLTools konekciju `PostgreSQL Junior Learning`. Pre vežbe potvrdi kontekst:

```sql
SELECT current_database(), current_user, current_setting('server_version');
```

## Roadmap

| #   | Tema                                                   | Materijal                                                                                                                                             | Status                  |
| --- | ------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| 01  | Relacioni model, ključevi, veze i ograničenja          | [01_data_modeling_and_schema_design.md](./01_data_modeling_and_schema_design.md) · [SQL vežba](./sql/01_data_modeling_and_schema_design.sql)          | Pregledano              |
| 02  | Transakcije, izolacija i bezbedna promena podataka     | [02_transactions_and_safe_data_changes.md](./02_transactions_and_safe_data_changes.md) · [SQL vežba](./sql/02_transactions_and_safe_data_changes.sql) | Pripremljeno za pregled |
| 03  | PostgreSQL tipovi, `NULL`, datum/vreme i `JSONB`       | Nije kreirano                                                                                                                                         | Planirano               |
| 04  | Uloge, privilegije i konekcija aplikacije              | Nije kreirano                                                                                                                                         | Planirano               |
| 05  | Osnove indeksa, `EXPLAIN` i čitanje jednostavnog plana | Nije kreirano                                                                                                                                         | Planirano               |
| 06  | Migracije, backup, restore i svakodnevno održavanje    | Nije kreirano                                                                                                                                         | Planirano               |

Roadmap označava predloženi redosled, ne gotov sadržaj. Dodajemo module jedan po jedan i tek nakon provere nastavljamo dalje.

## SQL praksa

SQL vežbe se nalaze u [sql/](./sql/). Svaki blok nosi `-- @block` oznaku; pokreni samo izabrani upit sa **Run Selected Query**, uz aktivnu konekciju `PostgreSQL Junior Learning`. Fajlovi prave objekte samo u šemi `junior_lab` unutar `junior_learning`; početni podaci se dodaju bez prepisivanja postojećih vrednosti. `CREATE TABLE IF NOT EXISTS` ne menja već postojeću definiciju tabele.

Modul 02 sadrži višekoračne transakcije i vežbe sa dve sesije. Za njih koristi isti backend tokom čitave transakcije i drži eksplicitnu transakciju kratko; kada SQLTools ne zadržava istu sesiju između pokretanja blokova, koristi dva `psql` terminala povezana na `junior_learning`.
