"""One persistent manual refresh request, shared by the API and the worker."""
from alembic import op
import sqlalchemy as sa

revision = "ed20261220"
down_revision = "ed20261219"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "lawrefresh",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=False),
        sa.Column("status", sa.String(), nullable=False),
        sa.Column("requested_at", sa.DateTime(), nullable=False),
        sa.Column("started_at", sa.DateTime()),
        sa.Column("finished_at", sa.DateTime()),
    )


def downgrade():
    op.drop_table("lawrefresh")
