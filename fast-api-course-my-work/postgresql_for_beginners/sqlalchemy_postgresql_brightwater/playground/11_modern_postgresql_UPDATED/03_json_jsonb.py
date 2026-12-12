from sqlalchemy import func, select, true
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Product


def main() -> None:
    material_text = Product.attributes["material"].as_string()
    copper_by_extraction = (
        select(
            Product.product_name,
            material_text.label("material"),
        )
        .where(material_text == "copper")
        .order_by(Product.product_name)
    )
    copper_by_containment = (
        select(Product.product_name)
        .where(Product.attributes.contains({"material": "copper"}))
        .order_by(Product.product_name)
    )
    products_with_color = (
        select(Product.product_name)
        .where(Product.attributes.has_key("color"))
        .order_by(Product.product_name)
    )

    attribute_rows = (
        func.jsonb_each_text(Product.attributes).table_valued("key", "value").lateral()
    )
    material_counts = (
        select(
            attribute_rows.c.value.label("material"),
            func.count().label("products"),
        )
        .select_from(Product)
        .join(attribute_rows, true())
        .where(attribute_rows.c.key == "material")
        .group_by(attribute_rows.c.value)
        .order_by(func.count().desc(), attribute_rows.c.value)
    )
    first_product_attributes = select(
        Product.product_name,
        Product.attributes,
        func.jsonb_typeof(Product.attributes).label("attributes_type"),
    ).where(Product.product_id == 1)

    with SessionLocal() as session:
        copper_rows = session.execute(copper_by_extraction).all()
        print("Copper preko JSONB izdvajanja (->>):")
        for row in copper_rows:
            print(tuple(row))

        contained_rows = session.execute(copper_by_containment).all()
        print("Copper preko JSONB sadržavanja (@>):")
        for row in contained_rows:
            print(row.product_name)

        color_rows = session.execute(products_with_color).all()
        print("Proizvodi koji imaju color ključ (?):", len(color_rows))
        for row in color_rows:
            print(row.product_name)

        counts = session.execute(material_counts).all()
        print("Proizvodi po materijalu (jsonb_each_text):")
        for row in counts:
            print(tuple(row))

        sample = session.execute(first_product_attributes).one()
        print("Prvi proizvod:", sample.product_name)
        print("JSONB root tip:", sample.attributes_type)
        print(
            "Python vrednost:",
            type(sample.attributes).__name__,
            sample.attributes,
        )


if __name__ == "__main__":
    main()
