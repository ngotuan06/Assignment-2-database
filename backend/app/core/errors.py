"""Structured application exceptions and MySQL 8.0 error translation."""
from __future__ import annotations

import pymysql


class AppError(Exception):
    """Base application error mapped to HTTP JSON responses."""

    def __init__(self, status_code: int, code: str, message: str) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message


def translate_mysql_error(exc: pymysql.MySQLError) -> AppError:
    """Translate MySQL SIGNAL SQLSTATE '45000' and InnoDB constraint errors into AppError."""
    errno = exc.args[0] if exc.args else 0
    raw_msg = str(exc.args[1]) if len(exc.args) > 1 else str(exc)

    if errno == 1644:
        if raw_msg.startswith("[VALIDATION]"):
            return AppError(400, "VALIDATION_ERROR", raw_msg)
        if raw_msg.startswith("[FORBIDDEN]"):
            return AppError(403, "FORBIDDEN", raw_msg)
        if raw_msg.startswith("[NOT_FOUND]"):
            return AppError(404, "NOT_FOUND", raw_msg)
        if raw_msg.startswith("[CONFLICT]"):
            return AppError(409, "CONFLICT", raw_msg)
        return AppError(400, "BUSINESS_RULE_VIOLATION", raw_msg)

    if errno == 1062:
        return AppError(409, "DUPLICATE_ENTRY", f"[CONFLICT] Duplicate record violates unique constraint: {raw_msg}")
    if errno in (1451, 1452):
        return AppError(409, "FOREIGN_KEY_VIOLATION", f"[CONFLICT] Referential integrity constraint violated: {raw_msg}")
    if errno in (3819, 1265, 1048):
        return AppError(400, "DATA_CONSTRAINT_VIOLATION", f"[VALIDATION] Database constraint check failed: {raw_msg}")

    return AppError(500, "DATABASE_ERROR", f"Database operation failed (MySQL {errno}): {raw_msg}")
