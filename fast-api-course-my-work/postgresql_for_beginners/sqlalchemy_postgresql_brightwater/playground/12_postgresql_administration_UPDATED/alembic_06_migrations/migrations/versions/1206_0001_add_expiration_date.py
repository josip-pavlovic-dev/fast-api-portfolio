import sqlalchemy as sa
from alembic import op

revision = "1206_0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "gift_cards_demo",
        sa.Column("expires_on", sa.Date(), nullable=True),
    )
    op.execute("""
        UPDATE gift_cards_demo
        SET expires_on = (issued_on + INTERVAL '2 years')::date
        """)
    op.alter_column(
        "gift_cards_demo",
        "expires_on",
        existing_type=sa.Date(),
        nullable=False,
    )


def downgrade() -> None:
    op.drop_column("gift_cards_demo", "expires_on")
