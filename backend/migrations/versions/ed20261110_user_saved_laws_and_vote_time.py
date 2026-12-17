"""Store private saved-law choices and real citizen vote timestamps."""

from alembic import op
import sqlalchemy as sa

revision = "ed20261110"
down_revision = "ed20261006g"
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Historical votes retain NULL: their actual dates cannot be reconstructed.
    op.add_column("uservote", sa.Column("voted_at", sa.DateTime(), nullable=True))
    op.create_table(
        "usersavedlaw",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("law_id", sa.Integer(), nullable=False),
        sa.Column("favorite", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("archived", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("updated_at", sa.DateTime(), nullable=False, server_default=sa.func.now()),
        sa.ForeignKeyConstraint(["user_id"], ["user.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["law_id"], ["law.id"], ondelete="CASCADE"),
        sa.UniqueConstraint("user_id", "law_id", name="uq_usersavedlaw_user_law"),
    )
    op.create_index("ix_usersavedlaw_user_id", "usersavedlaw", ["user_id"])
    op.create_index("ix_usersavedlaw_law_id", "usersavedlaw", ["law_id"])


def downgrade() -> None:
    op.drop_index("ix_usersavedlaw_law_id", table_name="usersavedlaw")
    op.drop_index("ix_usersavedlaw_user_id", table_name="usersavedlaw")
    op.drop_table("usersavedlaw")
    op.drop_column("uservote", "voted_at")
