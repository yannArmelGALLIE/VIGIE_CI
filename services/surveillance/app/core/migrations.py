from app.models.base import SURVEILLANCE_SCHEMA

VERSION_TABLE = "alembic_version_surveillance"


def include_name(name, type_, parent_names):
    if type_ == "schema":
        return name == SURVEILLANCE_SCHEMA
    if type_ == "table":
        return parent_names.get("schema_name") == SURVEILLANCE_SCHEMA and name != VERSION_TABLE
    return True


def include_object(obj, name, type_, reflected, compare_to):
    table = obj if type_ == "table" else getattr(obj, "table", None)
    if table is not None:
        return table.schema == SURVEILLANCE_SCHEMA and table.name != VERSION_TABLE
    return True
