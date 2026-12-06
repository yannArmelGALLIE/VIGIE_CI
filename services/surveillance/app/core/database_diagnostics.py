"""Diagnostics sur liste blanche : ne jamais publier l'exception DB brute."""
import json
import os
import re
import sys
from pathlib import Path

import psycopg
from psycopg import pq
from sqlalchemy.exc import TimeoutError as PoolTimeout


def error_category(exc):
    original = getattr(exc, 'orig', exc)
    state = getattr(original, 'sqlstate', None)
    # Le texte est examiné en mémoire, jamais renvoyé, journalisé ou interpolé.
    message = str(original).lower()
    if state in {'28P01', '28000'} or 'authentication failed' in message:
        return 'PG_AUTHENTICATION_FAILED'
    if state == '42501' or 'permission denied' in message:
        return 'PG_PERMISSION_DENIED'
    if state == '53300' or 'too many connections' in message or 'remaining connection slots' in message:
        return 'PG_TOO_MANY_CONNECTIONS'
    if any(pattern in message for pattern in ('quota exceeded', 'exceeded the compute time quota', 'exceeded the data transfer quota', 'exceeded the limit of concurrently active endpoints')):
        return 'NEON_QUOTA_EXCEEDED'
    if 'root certificate file' in message or 'could not load ssl certificate' in message:
        return 'TLS_CERTIFICATE_UNAVAILABLE'
    if any(pattern in message for pattern in ('certificate verify failed', 'server certificate', 'certificate has expired', 'unable to get local issuer certificate')):
        return 'TLS_CERTIFICATE_INVALID'
    if any(pattern in message for pattern in ('could not translate host name', 'getaddrinfo', 'name or service not known', 'temporary failure in name resolution', 'nodename nor servname')):
        return 'DNS_RESOLUTION_FAILED'
    if isinstance(exc, PoolTimeout):
        return 'POOL_WAIT_TIMEOUT'
    if 'timeout' in message or 'timed out' in message:
        return 'QUERY_TIMEOUT' if state == '57014' else 'CONNECTION_TIMEOUT'
    if state == '57014':
        return 'QUERY_CANCELLED'
    if any(pattern in message for pattern in ('endpoint is disabled', 'endpoint is not active', 'endpoint not found', 'could not connect to compute', "couldn't connect to compute", 'compute is suspended')) or state == '57P03':
        return 'NEON_ENDPOINT_UNAVAILABLE'
    if state in {'57P01', '57P02', '08003', '08006'} or any(pattern in message for pattern in ('server closed the connection', 'connection has been closed', 'connection is closed', 'ssl syscall error', 'ssl connection has been closed')):
        return 'CONNECTION_INTERRUPTED'
    if state in {'42P01', '3F000'}:
        return 'DATABASE_DEPENDENCY_MISSING'
    if state == '53400':
        return 'PG_RESOURCE_LIMIT'  # Pas une preuve de quota Neon.
    if 'connection refused' in message or 'network is unreachable' in message:
        return 'NETWORK_UNREACHABLE'  # Ne prouve pas une panne du fournisseur.
    if isinstance(exc, (ValueError, OSError)):
        return 'CONFIGURATION_OR_GUARD_FAILED'
    return 'DATABASE_FAILURE_UNCLASSIFIED'


def safe_failure(exc):
    original = getattr(exc, 'orig', exc)
    state = getattr(original, 'sqlstate', None)
    return dict(category=error_category(exc),
                sqlstate=state if isinstance(state, str) and re.fullmatch(r'[A-Z0-9]{5}', state) else None,
                connection_invalidated=bool(getattr(exc, 'connection_invalidated', False)))


def emit(event, **fields):
    """Réservé aux constantes internes, catégories et valeurs explicitement sûres.

    Ne jamais transmettre exc, URL, DSN, paramètres SQL ou contenu de Settings.
    Sortie séparée du SafeFormatter qui supprimerait ces champs structurés.
    """
    print(json.dumps(dict(event=event, **fields), ensure_ascii=False), file=sys.stderr, flush=True)


def runtime_info(settings, engine):
    root = engine.url.query.get('sslrootcert') or os.environ.get('PGSSLROOTCERT')
    mode = engine.url.query.get('sslmode') or os.environ.get('PGSSLMODE')
    return dict(psycopg_version=psycopg.__version__, psycopg_impl=pq.__impl__,
                libpq_runtime=pq.version(), libpq_build=getattr(pq, '__build_version__', None),
                libpq_supports_system_roots=pq.version() >= 160000,
                sslmode=mode if mode in {'disable', 'allow', 'prefer', 'require', 'verify-ca', 'verify-full'} else 'default_or_invalid',
                sslrootcert_mode='system' if root == 'system' else ('file' if root else 'default'),
                rootcert_file_exists=Path(root).is_file() if isinstance(root, str) and root and root != 'system' else None,
                ssl_cert_file_env_present=bool(os.environ.get('SSL_CERT_FILE')),
                ssl_cert_file_exists=Path(os.environ['SSL_CERT_FILE']).is_file() if os.environ.get('SSL_CERT_FILE') else None,
                connect_timeout_seconds=settings.db_connect_timeout,
                url_connect_timeout_overridden='connect_timeout' in engine.url.query,
                pool_timeout_seconds=settings.db_pool_timeout,
                statement_timeout_ms=settings.db_statement_timeout_ms,
                pool_pre_ping=True)
