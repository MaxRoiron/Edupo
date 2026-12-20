"""Record explicit choices without assuming consent for any existing user."""
from alembic import op
import sqlalchemy as sa

revision = "ed20261218"
down_revision = "ed20261217"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "consentevent",
        sa.Column("id", sa.Integer, primary_key=True),
        sa.Column("user_id", sa.Integer, sa.ForeignKey("user.id", ondelete="CASCADE"), nullable=False),
        sa.Column("purpose", sa.String, nullable=False),
        sa.Column("version", sa.String, nullable=False),
        sa.Column("granted", sa.Boolean, nullable=False),
        sa.Column("recorded_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_consent_history", "consentevent", ["user_id", "purpose", "id"])


def downgrade():
    op.drop_table("consentevent")
