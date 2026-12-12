from alembic import op

revision = "1206_0002"
down_revision = "1206_0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("""
        ALTER TABLE gift_cards_demo
            ADD CONSTRAINT ck_gift_cards_demo_status
            CHECK (status IN ('Active', 'Frozen', 'Expired')) NOT VALID
        """)
    op.execute("""
        ALTER TABLE gift_cards_demo
            VALIDATE CONSTRAINT ck_gift_cards_demo_status
        """)


def downgrade() -> None:
    op.drop_constraint(
        "ck_gift_cards_demo_status",
        "gift_cards_demo",
        type_="check",
    )
