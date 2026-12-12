from alembic import context
from sqlalchemy import text
from sqlalchemy.engine import Connection

config = context.config
connection = config.attributes.get("connection")
version_table_schema = config.attributes.get("version_table_schema")

if not isinstance(connection, Connection):
    raise RuntimeError(
        "Ovaj kursni Alembic demo zahteva proverenu spoljašnju konekciju."
    )
if not isinstance(version_table_schema, str):
    raise RuntimeError("Nedostaje izolovana šema za Alembic version table.")

current_schema = connection.execute(text("SELECT current_schema()")).scalar_one()
if current_schema != version_table_schema:
    raise RuntimeError(
        "Alembic konekcija nije postavljena na očekivanu probnu šemu: "
        f"{current_schema!r}."
    )

context.configure(
    connection=connection,
    target_metadata=None,
    version_table="alembic_version",
    version_table_schema=version_table_schema,
)

with context.begin_transaction():
    context.run_migrations()
