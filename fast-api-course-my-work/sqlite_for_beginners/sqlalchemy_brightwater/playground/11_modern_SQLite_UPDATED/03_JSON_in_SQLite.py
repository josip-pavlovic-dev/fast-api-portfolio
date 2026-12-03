from sqlalchemy import text
from sqlalchemy_brightwater.db.database import SessionLocal


def main() -> None:
    with SessionLocal() as session:
        valid_json = session.execute(
            text("""
                SELECT
                    product_id,
                    product_name,
                    json_valid(attributes) AS valid_json,
                    json_extract(attributes, :material_path) AS material
                FROM products
                LIMIT 10
                """),
            {"material_path": "$.material"},
        ).all()
        print("Validnost i materijal:")
        for row in valid_json:
            print(tuple(row))

        copper_products = session.execute(
            text("""
                SELECT product_name
                FROM products
                WHERE attributes ->> :material_path = :material
                ORDER BY product_name
                """),
            {
                "material_path": "$.material",
                "material": "copper",
            },
        ).all()
        print("Copper proizvodi:")
        for row in copper_products:
            print(row.product_name)

        sand_products = session.execute(
            text("""
                SELECT product_name
                FROM products
                WHERE attributes ->> :color_path = :color
                ORDER BY product_name
                """),
            {
                "color_path": "$.color",
                "color": "sand",
            },
        ).all()
        print("Sand proizvodi:")
        for row in sand_products:
            print(row.product_name)

        materials = session.execute(text("""
                SELECT
                    j.value AS material,
                    COUNT(*) AS products
                FROM products AS p,
                     json_each(p.attributes) AS j
                WHERE j.key = 'material'
                GROUP BY j.value
                ORDER BY products DESC, material
                """)).all()
        print("Materijali:")
        for row in materials:
            print(tuple(row))

        json_details = session.execute(
            text("""
                SELECT
                    p.product_name,
                    j.key,
                    j.value,
                    j.type
                FROM products AS p,
                     json_each(p.attributes) AS j
                WHERE p.product_id <= :limit
                ORDER BY p.product_id, j.key
                """),
            {"limit": 4},
        ).all()
        print("JSON atributi prvih 4 proizvoda:")
        for row in json_details:
            print(tuple(row))


if __name__ == "__main__":
    main()
