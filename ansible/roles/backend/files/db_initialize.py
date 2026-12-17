from app_wrapper import connect
with connect() as db:
    with db.cursor() as cur:
        cur.execute("CREATE TABLE IF NOT EXISTS app_probe (id INT PRIMARY KEY, message VARCHAR(80) NOT NULL)")
        cur.execute("INSERT IGNORE INTO app_probe VALUES (1, 'korolev-mysql-connected')")
print('Application schema initialized')
