# 04 — PostgreSQL `SELF JOIN`

## Cilj lekcije

U ovoj lekciji naučićeš kako da upotrebiš istu tabelu u više uloga, zašto svakoj pojavi treba dati poseban alias i kako da povežeš zaposlenog sa njegovim rukovodiocem. Videćeš i kako izbor između `INNER JOIN`-a i `LEFT JOIN`-a utiče na to da li se u rezultatu nalazi zaposleni bez rukovodioca, kao i kako se isti obrazac izražava u SQLAlchemy 2.0.

Primeri koriste PostgreSQL bazu `chinook_postgresql_practice` na portu `5433` i tabelu `public.employees`. Sve SQL i SQLAlchemy vežbe su samo za čitanje.

Prethodne lekcije: [`LEFT JOIN`](./01_postgresql_LEFT_join.md), [`INNER JOIN`](./02_postgresql_INNER_join.md) i [`CROSS JOIN`](./03_postgresql_CROSS_join.md). Izvorni SQLite primer je [SQLite `SELF JOIN`](../../sqlite_for_beginners/05_table_joins/04_sqlite_SELF_join.md).

---

## Šta znači `SELF JOIN`

**Self join** je obrazac upita, a ne zasebna vrsta SQL operatora: ista tabela se navodi više puta u `FROM` delu, a svaka pojava dobija svoj **alias** — privremeno ime koje joj daje posebnu ulogu u tom upitu. Na te pojave zatim primenjuješ uobičajenu vrstu spoja, kao što su `INNER JOIN` ili `LEFT JOIN`.

U tabeli `employees` jedan red predstavlja zaposlenog. Kolona `reports_to` sadrži `employee_id` rukovodioca iz drugog reda iste tabele; za najvišeg rukovodioca ta kolona može biti `NULL`.

```mermaid
flowchart LR
    E["employees AS e<br>zaposleni: e.reports_to"] -->|"e.reports_to = m.employee_id"| M["employees AS m<br>rukovodilac: m.employee_id"]
```

U ovom primeru `e` predstavlja zaposlenog koji podnosi izveštaj, a `m` osobu kojoj se izveštava. Alias-i su različiti jer kolone `employee_id`, `first_name` i `last_name` postoje u obe pojave tabele, ali sada imaju različito značenje.

---

## Veza tabele sa samom sobom

`employees.employee_id` je primarni ključ, a `employees.reports_to` strani ključ ka `employees.employee_id`. To je **samoreferentni strani ključ**: vrednost jedne kolone u redu upućuje na ključ drugog reda iste tabele. Kolona `reports_to` je opciona, pa zaposleni može imati nula ili jednog neposrednog rukovodioca; jedan rukovodilac može imati više direktnih izveštaja.

Uslov treba da poveže ID rukovodioca sa `reports_to` vrednošću zaposlenog:

```sql
m.employee_id = e.reports_to
```

Leva ili desna strana `ON` uslova mogu se zapisati obrnutim redom uz `=`, ali uloge alias-a i dalje moraju biti dosledne. U sledećem upitu `m` je red rukovodioca, a `e` red zaposlenog:

```sql
SELECT
    m.employee_id AS manager_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name,
    e.employee_id AS direct_report_id,
    e.first_name AS direct_report_first_name,
    e.last_name AS direct_report_last_name,
    e.title AS direct_report_title
FROM public.employees AS e
INNER JOIN public.employees AS m
    ON m.employee_id = e.reports_to
ORDER BY m.employee_id, e.employee_id;
```

---

## Rezultat `INNER JOIN`-a

U trenutnoj Chinook kopiji ovaj spoj vraća **7 parova** zaposlenog i njegovog neposrednog rukovodioca:

| `manager_id` | Rukovodilac      | `direct_report_id` | Zaposleni        | Titula zaposlenog   |
| -----------: | ---------------- | -----------------: | ---------------- | ------------------- |
|            1 | Andrew Adams     |                  2 | Nancy Edwards    | Sales Manager       |
|            1 | Andrew Adams     |                  6 | Michael Mitchell | IT Manager          |
|            2 | Nancy Edwards    |                  3 | Jane Peacock     | Sales Support Agent |
|            2 | Nancy Edwards    |                  4 | Margaret Park    | Sales Support Agent |
|            2 | Nancy Edwards    |                  5 | Steve Johnson    | Sales Support Agent |
|            6 | Michael Mitchell |                  7 | Robert King      | IT Staff            |
|            6 | Michael Mitchell |                  8 | Laura Callahan   | IT Staff            |

Jedan rukovodilac se pojavljuje uz svaki svoj direktni izveštaj. To nije ponavljanje istog odnosa: svaki red predstavlja poseban par rukovodilac–zaposleni.

Broj parova i broj jedinstvenih zaposlenih koji imaju rukovodioca možeš proveriti ovako:

```sql
SELECT
    COUNT(*) AS manager_report_pairs,
    COUNT(DISTINCT e.employee_id) AS employees_with_manager,
    COUNT(DISTINCT m.employee_id) AS managers_with_reports
FROM public.employees AS e
INNER JOIN public.employees AS m
    ON m.employee_id = e.reports_to;
```

Rezultat trenutne kopije je `7 | 7 | 3`: ima sedam veza, sedam zaposlenih sa rukovodiocem i tri različita rukovodioca koji imaju bar jednog direktnog izveštaja. Ovaj broj nije nužno ukupan broj zaposlenih; on zavisi od toga koliko redova ima poklapanje sa drugim redom iste tabele.

---

## Zašto `INNER JOIN` ne prikazuje svakog zaposlenog

Tabela ima **8 zaposlenih**, ali Andrew Adams nema rukovodioca i zato mu je `reports_to` `NULL`. Uslov `m.employee_id = e.reports_to` ne može da bude `TRUE` za taj red, pa `INNER JOIN` nema par koji bi vratio za njega. Tako u ovom primeru osam zaposlenih postaje sedam redova parova.

Ako želiš da sačuvaš svakog zaposlenog i prikažeš rukovodioca samo kada postoji, postavi zaposlenog na levu stranu i koristi `LEFT JOIN`:

```sql
SELECT
    e.employee_id,
    e.first_name AS employee_first_name,
    e.last_name AS employee_last_name,
    m.employee_id AS manager_id,
    m.first_name AS manager_first_name,
    m.last_name AS manager_last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.reports_to
ORDER BY e.employee_id;
```

Ovaj upit vraća svih 8 zaposlenih. Za Andrewa su kolone `m.*` `NULL`, jer nije pronađen red rukovodioca. Da dobiješ samo zaposlene bez rukovodioca, proveri ključ desnog reda koji ne može biti `NULL` kada taj red postoji:

```sql
SELECT
    e.employee_id,
    e.first_name,
    e.last_name
FROM public.employees AS e
LEFT JOIN public.employees AS m
    ON m.employee_id = e.reports_to
WHERE m.employee_id IS NULL
ORDER BY e.employee_id;
```

U trenutnoj bazi ovaj upit vraća samo `Andrew Adams`. Proveravaj primarni ključ `m.employee_id`, a ne opcionu kolonu kao što je `m.title`, jer stvarni red rukovodioca može postojati čak i kada je neka njegova opciona kolona `NULL`.

| Vrsta spoja                                     | Rezultat u ovom primeru                                   |
| ----------------------------------------------- | --------------------------------------------------------- |
| `e INNER JOIN m`                                | Vraća 7 zaposlenih koji imaju rukovodioca.                |
| `e LEFT JOIN m`                                 | Čuva svih 8 zaposlenih; rukovodilac je `NULL` za Andrewa. |
| `e LEFT JOIN m ... WHERE m.employee_id IS NULL` | Vraća zaposlenog bez rukovodioca.                         |

Strana koju staviš levo određuje čije redove `LEFT JOIN` čuva. Ako umesto toga staviš rukovodioca levo i spojiš zaposlene sa `e.reports_to = m.employee_id`, dobijaš drugu perspektivu — sve rukovodioce, uključujući one bez direktnih izveštaja ako koristiš `LEFT JOIN`.

---

## Alias-i i oblik rezultata

Kada istu tabelu koristiš dvaput, alias ne služi samo da skrati ime. On određuje na koju pojavu tabele se odnosi svaka kolona i čini nameru vidljivom:

- `e.employee_id` je identifikator zaposlenog;
- `m.employee_id` je identifikator rukovodioca;
- `e.reports_to` je vrednost iz reda zaposlenog koja identifikuje rukovodioca.

Alias tabele i alias izlazne kolone su različite stvari. `employees AS e` daje alias tabeli, dok `e.first_name AS direct_report_first_name` preimenuje samo kolonu prikazanu u rezultatu. Alias-i izlaznih kolona su naročito korisni kada rezultat sadrži iste izvorne nazive za obe uloge.

Stari implicitni oblik može da navede tabelu dvaput, a uslov da stavi u `WHERE`:

```sql
SELECT
    m.employee_id AS manager_id,
    e.employee_id AS direct_report_id
FROM public.employees AS e, public.employees AS m
WHERE m.employee_id = e.reports_to;
```

Ovaj primer takođe izražava unutrašnje spajanje, ali meša spajanje i filtriranje u `WHERE`. Prednost daj eksplicitnom `JOIN ... ON`: vidi se kako su uloge povezane, a dodatni filteri se lakše razlikuju od samog uslova spajanja.

---

## Granice jednog self join-a

Ovaj upit prikazuje samo **neposrednog** rukovodioca svakog zaposlenog. Ako rukovodilac ima svog rukovodioca, ovaj jedan spoj ne nastavlja automatski kroz sledeći nivo. Za proizvoljno duboke hijerarhije koristi se rekurzivni CTE, što je naprednija tema i nije potrebno da bi se razumeli osnovni self join-i.

Ista tehnika može da poredi dva reda iste tabele, na primer pronađe parove zaposlenih u istom gradu. Pre takvog upita odluči da li želiš parove u oba smera i da li red sme da se poredi sam sa sobom; po potrebi dodaj uslov poput `e.employee_id < other_employee.employee_id`. To su dodatni uslovi konkretnog zadatka, a ne osobine posebnog `SELF JOIN` operatora.

---

## Veza sa SQLAlchemy 2.0

SQLAlchemy koristi `aliased()` da napravi više SQL referenci na istu ORM klasu. Alias nije kopija objekata ni tabela; to je nova uloga te klase u jednom upitu:

```python
from sqlalchemy import select
from sqlalchemy.orm import aliased

manager = aliased(Employee, name="manager")
direct_report = aliased(Employee, name="direct_report")

statement = (
    select(
        manager.employee_id.label("manager_id"),
        manager.first_name.label("manager_first_name"),
        manager.last_name.label("manager_last_name"),
        direct_report.employee_id.label("direct_report_id"),
        direct_report.first_name.label("direct_report_first_name"),
        direct_report.last_name.label("direct_report_last_name"),
    )
    .select_from(direct_report)
    .join(manager, manager.employee_id == direct_report.reports_to)
    .order_by(manager.employee_id, direct_report.employee_id)
)
```

U ORM modelu postoji i samoreferentna relacija `Employee.manager`. Kada želiš da se osloniš na mapiranu relaciju umesto da ponoviš uslov ručno, možeš je prilagoditi alias-u pomoću `of_type()`:

```python
.select_from(direct_report)
.join(direct_report.manager.of_type(manager))
```

Za prikaz zaposlenih bez rukovodioca zameni `.join(...)` metodom `.outerjoin(...)`. Izvršivi [SQLAlchemy primer](../sqlalchemy_postgresql_chinook/playground/05_table_joins/04_self_join.py) demonstrira obe varijante, a [SQL skripta](../sql/05_table_joins/04_postgresql_SELF_join.sql) sadrži iste read-only provere. Postojeći `SessionLocal` otvara read-only transakciju; ne pozivaj `Base.metadata.create_all()` nad kursnom bazom.

---

## Vežbe

1. Spoji tabelu `public.employees` sa samom sobom i prikaži ID i ime rukovodioca uz ID, ime i titulu zaposlenog.
2. Koristi jasne alias-e `e` i `m`, pa objasni značenje uslova `m.employee_id = e.reports_to`.
3. Sortiraj po ID-u rukovodioca, pa po ID-u zaposlenog. Objasni zašto jedan rukovodilac ima više redova.
4. Prebroj parove, jedinstvene zaposlene sa rukovodiocem i rukovodioce sa direktnim izveštajima; proveri vrednosti `7`, `7` i `3`.
5. Promeni `INNER JOIN` u `LEFT JOIN` i proveri da rezultat sada obuhvata svih osam zaposlenih.
6. Filtriraj `WHERE m.employee_id IS NULL` i pronađi zaposlenog bez rukovodioca.
7. Pokaži kako bi `aliased()` razdvojio uloge klase `Employee` u SQLAlchemy 2.0.
8. Objasni zašto jedan self join prikazuje neposrednu vezu, ali ne i celu organizacionu hijerarhiju.

Temeljno savladaj da self join koristi istu tabelu kroz različite alias-e, da `ON` povezuje uloge i da izbor između unutrašnjeg i levog spoja određuje šta se dešava sa zaposlenim čiji je `reports_to` `NULL`. Rekurzivno obilazak hijerarhije ostavi za kasniju temu.

---

## Izvori za dalje čitanje

- [PostgreSQL 19: Joined Tables](https://www.postgresql.org/docs/19/queries-table-expressions.html#QUERIES-JOIN)
- [SQLAlchemy 2.0: Adjacency List Relationships](https://docs.sqlalchemy.org/en/20/orm/self_referential.html)
- [SQLite: SELECT — JOIN syntax and processing](https://www.sqlite.org/lang_select.html)

---
