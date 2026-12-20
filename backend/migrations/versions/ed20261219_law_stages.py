"""Keep legislative progress and confirmed appointments separate from votes."""
from alembic import op
import sqlalchemy as sa

revision = "ed20261219"
down_revision = "ed20261218"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column("law", sa.Column("stage", sa.String(), nullable=True))
    op.add_column("law", sa.Column("stage_date", sa.Date(), nullable=True))
    op.add_column("law", sa.Column("scheduled_event", sa.String(), nullable=True))
    op.add_column("law", sa.Column("scheduled_date", sa.Date(), nullable=True))


def downgrade():
    for column in ("scheduled_date", "scheduled_event", "stage_date", "stage"):
        op.drop_column("law", column)
