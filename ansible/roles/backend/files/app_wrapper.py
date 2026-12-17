from app import app
import os, ssl, socket
import pymysql

def connect():
    tls_required = os.getenv('DB_TLS_REQUIRED', 'true').lower() == 'true'
    ca = os.getenv('DB_SSL_CA') or None
    ctx = ssl.create_default_context(cafile=ca) if tls_required else None
    return pymysql.connect(
        host=os.environ['DB_HOST'], port=int(os.getenv('DB_PORT', '3306')),
        user=os.environ['DB_USER'], password=os.environ['DB_PASSWORD'],
        database=os.environ['DB_NAME'], ssl=ctx, connect_timeout=3,
        read_timeout=3, write_timeout=3, autocommit=True,
    )

@app.get('/healthz')
def health():
    try:
        with connect() as db:
            with db.cursor() as cur:
                cur.execute('SELECT 1')
                assert cur.fetchone()[0] == 1
                if os.getenv('DB_TLS_REQUIRED', 'true').lower() == 'true':
                    cur.execute("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
                    if not cur.fetchone()[1]:
                        raise RuntimeError('TLS required')
        return {'status': 'ok', 'backend': os.getenv('BACKEND_ID', socket.gethostname())}
    except Exception:
        return {'status': 'database_unavailable'}, 503

@app.get('/db-check')
def database_check():
    try:
        with connect() as db:
            with db.cursor() as cur:
                cur.execute('SELECT DATABASE(), VERSION()')
                database, version = cur.fetchone()
                cur.execute('SELECT message FROM app_probe WHERE id=1')
                message = cur.fetchone()[0]
        return {'database': database, 'mysql_version': version, 'message': message,
                'backend': os.getenv('BACKEND_ID', socket.gethostname())}
    except Exception:
        return {'status': 'database_unavailable'}, 503
