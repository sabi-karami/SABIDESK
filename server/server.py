#!/usr/bin/env python3
"""SABIDESK account server: invite-only sign-up, sign-in and each user's saved computers."""
import hashlib, hmac, json, os, re, secrets, sqlite3, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DB = os.path.join(os.environ.get("STATE_DIRECTORY", "."), "accounts.db")
MAX_BODY = 1024 * 1024
TOKEN_DAYS = 180
NAME = re.compile(r"[A-Za-z0-9_.-]{3,32}")
hash_slots = threading.Semaphore(4)
attempts, attempts_lock = {}, threading.Lock()


def db():
    c = sqlite3.connect(DB, timeout=10)
    c.execute("PRAGMA foreign_keys=ON")
    return c


def init():
    c = db()
    c.executescript("""
    PRAGMA journal_mode=WAL;
    CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, name TEXT UNIQUE COLLATE NOCASE NOT NULL,
      salt BLOB NOT NULL, hash BLOB NOT NULL, book TEXT, created INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS tokens(hash TEXT PRIMARY KEY, user INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      device TEXT, expires INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS invites(hash TEXT PRIMARY KEY, created INTEGER NOT NULL, used_by TEXT);
    """)
    c.close()


def sha(s):
    return hashlib.sha256(s.encode()).hexdigest()


def pw_hash(password, salt):
    with hash_slots:
        return hashlib.scrypt(password.encode(), salt=salt, n=2**15, r=8, p=1, maxmem=64 * 2**20)


def limited(key, limit=10, window=600):
    now = time.time()
    with attempts_lock:
        if len(attempts) > 10000:
            for k in [k for k, v in attempts.items() if v[-1] < now - window]:
                del attempts[k]
        hits = [t for t in attempts.get(key, []) if t > now - window]
        if len(hits) >= limit:
            attempts[key] = hits
            return True
        attempts[key] = hits + [now]
        return False


class Error(Exception):
    def __init__(self, status, text):
        self.status, self.text = status, text


class Handler(BaseHTTPRequestHandler):
    server_version, sys_version = "SABIDESK", ""
    timeout = 20

    def log_message(self, *a):
        pass

    def reply(self, status, value):
        body = json.dumps(value, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def body(self):
        try:
            n = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            raise Error(400, "Bad request")
        if n < 0 or n > MAX_BODY:
            self.close_connection = True
            raise Error(413, "Too large")
        try:
            v = json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            raise Error(400, "Bad request")
        if not isinstance(v, dict):
            raise Error(400, "Bad request")
        return v

    def user(self, c):
        auth = self.headers.get("Authorization", "")
        row = auth.startswith("Bearer ") and c.execute(
            "SELECT u.id,u.name FROM tokens t JOIN users u ON u.id=t.user WHERE t.hash=? AND t.expires>?",
            (sha(auth[7:]), int(time.time()))).fetchone()
        if not row:
            raise Error(401, "Please sign in again")
        return row

    def session(self, c, uid, name, device):
        token = secrets.token_urlsafe(32)
        now = int(time.time())
        c.execute("DELETE FROM tokens WHERE expires<?", (now,))
        c.execute("INSERT INTO tokens VALUES(?,?,?,?)", (sha(token), uid, str(device or "")[:64], now + TOKEN_DAYS * 86400))
        return {"type": "access_token", "access_token": token, "user": payload(name)}

    def handle_request(self):
        path = self.path.split("?")[0]
        route = (self.command, path)
        data = self.body() if self.command == "POST" else {}
        c = db()
        try:
            with c:
                if route == ("GET", "/api/health"):
                    return 200, {"ok": True}
                if route == ("GET", "/api/login-options"):
                    return 200, []
                if route == ("POST", "/api/login"):
                    return self.login(c, data)
                if route == ("POST", "/api/register"):
                    return self.register(c, data)
                if route == ("POST", "/api/currentUser"):
                    return 200, payload(self.user(c)[1])
                if route == ("POST", "/api/logout"):
                    self.user(c)
                    c.execute("DELETE FROM tokens WHERE hash=?", (sha(self.headers["Authorization"][7:]),))
                    return 200, {}
                if route == ("GET", "/api/ab"):
                    book = c.execute("SELECT book FROM users WHERE id=?", (self.user(c)[0],)).fetchone()[0]
                    return 200, {"data": book} if book else None
                if route == ("POST", "/api/ab"):
                    uid = self.user(c)[0]
                    book = data.get("data")
                    try:
                        ok = isinstance(book, str) and isinstance(json.loads(book), dict)
                    except ValueError:
                        ok = False
                    if not ok:
                        raise Error(400, "Bad request")
                    c.execute("UPDATE users SET book=? WHERE id=?", (book, uid))
                    return 200, None
            return 404, {"error": "Not found"}
        finally:
            c.close()

    def credentials(self, data):
        name, password = data.get("username"), data.get("password")
        if not isinstance(name, str) or not isinstance(password, str) or len(password) > 256:
            raise Error(400, "Bad request")
        return name.strip(), password

    def login(self, c, data):
        name, password = self.credentials(data)
        if limited("login:" + name.lower()[:64]) or limited("login", 300):
            raise Error(429, "Too many attempts, try again in 10 minutes")
        row = c.execute("SELECT id,name,salt,hash FROM users WHERE name=?", (name,)).fetchone()
        got = pw_hash(password, row[2] if row else b"0" * 16)
        if not row or not hmac.compare_digest(got, row[3]):
            raise Error(401, "Wrong username or password")
        return 200, self.session(c, row[0], row[1], data.get("id"))

    def register(self, c, data):
        name, password = self.credentials(data)
        code = str(data.get("invite") or "").strip().upper()
        if limited("register", 60):
            raise Error(429, "Too many attempts, try again in 10 minutes")
        if not NAME.fullmatch(name):
            raise Error(400, "Username needs 3 to 32 English letters or digits")
        if len(password) < 8:
            raise Error(400, "Password needs at least 8 characters")
        if not c.execute("SELECT 1 FROM invites WHERE hash=? AND used_by IS NULL", (sha(code),)).fetchone():
            raise Error(403, "Invite code is wrong or already used")
        salt = secrets.token_bytes(16)
        digest = pw_hash(password, salt)
        if c.execute("UPDATE invites SET used_by=? WHERE hash=? AND used_by IS NULL", (name, sha(code))).rowcount != 1:
            raise Error(403, "Invite code is wrong or already used")
        try:
            uid = c.execute("INSERT INTO users(name,salt,hash,created) VALUES(?,?,?,?)",
                            (name, salt, digest, int(time.time()))).lastrowid
        except sqlite3.IntegrityError:
            raise Error(409, "Username is taken")
        return 200, self.session(c, uid, name, data.get("id"))

    def do(self):
        try:
            self.reply(*self.handle_request())
        except Error as e:
            self.reply(e.status, {"error": e.text})
        except (BrokenPipeError, ConnectionResetError, TimeoutError):
            pass
        except Exception as e:
            print("error", self.command, self.path.split("?")[0], repr(e), file=sys.stderr, flush=True)
            self.reply(500, {"error": "Server error"})

    do_GET = do_POST = do


def payload(name):
    return {"name": name, "display_name": "", "avatar": "", "email": "", "note": "", "status": 1, "is_admin": False}


if __name__ == "__main__":
    init()
    if sys.argv[1:2] == ["invite"]:
        c = db()
        for _ in range(int(sys.argv[2]) if len(sys.argv) > 2 else 1):
            raw = "".join(secrets.choice("ABCDEFGHJKMNPQRSTUVWXYZ23456789") for _ in range(12))
            code = "-".join(raw[i:i + 4] for i in (0, 4, 8))
            with c:
                c.execute("INSERT INTO invites VALUES(?,?,NULL)", (sha(code), int(time.time())))
            print(code)
    else:
        ThreadingHTTPServer(("127.0.0.1", int(os.environ.get("PORT", 8795))), Handler).serve_forever()
