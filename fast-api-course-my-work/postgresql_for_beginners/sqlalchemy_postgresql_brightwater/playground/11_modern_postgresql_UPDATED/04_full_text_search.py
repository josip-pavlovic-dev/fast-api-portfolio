from sqlalchemy import func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Product


def main() -> None:
    document = func.to_tsvector("english", Product.product_name)

    search_text = "copper OR teak"
    search_query = func.websearch_to_tsquery("english", search_text)
    relevance = func.ts_rank(document, search_query).label("relevance")
    headline = func.ts_headline(
        "english",
        Product.product_name,
        search_query,
        "StartSel=<mark>, StopSel=</mark>",
    ).label("headline")
    ranked_search = (
        select(Product.product_id, Product.product_name, relevance, headline)
        .where(document.bool_op("@@")(search_query))
        .order_by(relevance.desc(), Product.product_name, Product.product_id)
        .limit(10)
    )

    phrase_query = func.phraseto_tsquery("english", "dinner set")
    phrase_search = (
        select(Product.product_name)
        .where(document.bool_op("@@")(phrase_query))
        .order_by(Product.product_name)
    )

    prefix_query = func.to_tsquery("english", "copp:*")
    prefix_search = (
        select(Product.product_name)
        .where(document.bool_op("@@")(prefix_query))
        .order_by(Product.product_name)
    )

    stemmed_query = func.plainto_tsquery("english", "lamps")
    stemmed_search = (
        select(Product.product_name)
        .where(document.bool_op("@@")(stemmed_query))
        .order_by(Product.product_name)
    )

    substring_search = (
        select(Product.product_name)
        .where(Product.product_name.ilike("%copper%"))
        .order_by(Product.product_name)
    )

    with SessionLocal() as session:
        print("Web search: copper OR teak")
        for row in session.execute(ranked_search):
            print(tuple(row))

        print("Fraza: dinner set")
        for row in session.execute(phrase_search):
            print(row.product_name)

        print("Prefiks: copp:*")
        for row in session.execute(prefix_search):
            print(row.product_name)

        print("Stemming: lamps")
        for row in session.execute(stemmed_search):
            print(row.product_name)

        print("ILIKE substring: copper")
        for row in session.execute(substring_search):
            print(row.product_name)


if __name__ == "__main__":
    main()
