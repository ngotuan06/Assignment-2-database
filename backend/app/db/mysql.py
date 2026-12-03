"""Parameterized MySQL 8.0 client for Stored Procedures and Cursor Functions."""
from __future__ import annotations

import re
from contextlib import contextmanager
from decimal import Decimal
from datetime import date, datetime
from typing import Any, Iterator

import pymysql
from pymysql.cursors import DictCursor

from app.core.config import Settings, get_settings
from app.core.errors import translate_mysql_error

_IDENTIFIER_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]{0,63}$")


def validate_sql_identifier(name: str) -> str:
    """Allowlist validation for SQL routine identifiers."""
    if not _IDENTIFIER_RE.match(name):
        raise ValueError(f"Unsafe SQL identifier rejected: {name!r}")
    return name


def serialize_row(row: dict[str, Any]) -> dict[str, Any]:
    """Convert Decimal and datetime values into JSON-safe primitives."""
    out: dict[str, Any] = {}
    for key, val in row.items():
        if isinstance(val, Decimal):
            out[key] = float(val)
        elif isinstance(val, (datetime, date)):
            out[key] = val.isoformat()
        else:
            out[key] = val
    return out


class DatabaseClient:
    """Thin, SQL-injection-safe PyMySQL wrapper for recruitment_db."""

    def __init__(self, settings: Settings | None = None) -> None:
        self._settings = settings or get_settings()

    @contextmanager
    def _connection(self) -> Iterator[pymysql.connections.Connection]:
        conn = pymysql.connect(
            host=self._settings.mysql_host,
            port=self._settings.mysql_port,
            user=self._settings.mysql_user,
            password=self._settings.mysql_password,
            database=self._settings.mysql_database,
            charset="utf8mb4",
            cursorclass=DictCursor,
            autocommit=False,
        )
        try:
            yield conn
        finally:
            conn.close()

    def call_procedure(
        self,
        proc_name: str,
        params: tuple[Any, ...] = (),
        *,
        commit: bool = False,
    ) -> list[dict[str, Any]]:
        """Invoke CALL proc_name(%s, ...) using parameterized placeholders."""
        safe_name = validate_sql_identifier(proc_name)
        placeholders = ", ".join(["%s"] * len(params))
        sql = f"CALL {safe_name}({placeholders})"
        try:
            with self._connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, params)
                    rows = list(cur.fetchall() or [])
                    while cur.nextset():
                        pass
                if commit:
                    conn.commit()
                return [serialize_row(r) for r in rows]
        except pymysql.MySQLError as exc:
            raise translate_mysql_error(exc) from exc

    def call_scalar_function(self, fn_name: str, params: tuple[Any, ...] = ()) -> Any:
        """Invoke SELECT fn_name(%s, ...) AS result using parameterized placeholders."""
        safe_name = validate_sql_identifier(fn_name)
        placeholders = ", ".join(["%s"] * len(params))
        sql = f"SELECT {safe_name}({placeholders}) AS result"
        try:
            with self._connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, params)
                    row = cur.fetchone()
                    if not row:
                        return None
                    return serialize_row(row)["result"]
        except pymysql.MySQLError as exc:
            raise translate_mysql_error(exc) from exc

    def query_all(self, sql: str, params: tuple[Any, ...] = ()) -> list[dict[str, Any]]:
        """Execute a read-only parameterized SELECT returning all rows."""
        try:
            with self._connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, params)
                    return [serialize_row(r) for r in (cur.fetchall() or [])]
        except pymysql.MySQLError as exc:
            raise translate_mysql_error(exc) from exc

    def query_one(self, sql: str, params: tuple[Any, ...] = ()) -> dict[str, Any] | None:
        """Execute a read-only parameterized SELECT returning one row or None."""
        rows = self.query_all(sql, params)
        return rows[0] if rows else None

    def execute(self, sql: str, params: tuple[Any, ...] = (), *, commit: bool = True) -> int:
        """Execute a parameterized DML statement and return lastrowid or affected rowcount."""
        try:
            with self._connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, params)
                    last_id = cur.lastrowid
                    affected = cur.rowcount
                if commit:
                    conn.commit()
                return int(last_id) if last_id else int(affected)
        except pymysql.MySQLError as exc:
            raise translate_mysql_error(exc) from exc
