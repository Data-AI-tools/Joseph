"""A small service to fetch from, for the tests: it answers in the many ways real ones do.

Usage: python3 tests/service.py <port>
"""
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

KEY = "s3cret-key"
CALLS = {"busy": 0}


def students(year):
    names = ["Ana", "Bob", "Eve", "Luc", "Zoe", "Tom", "Max"]
    return [{"id": i + 1, "name": n, "year": int(year), "city": {"name": "Lyon" if i % 2 else "Paris"},
             "tags": ["a", "b"], "active": i % 2 == 0, "note": None} for i, n in enumerate(names)]


def logtimes(year):
    return [{"student_id": s, "month": f"{year}-{m:02}", "logtime": 100 + 10 * s + m} for s in range(1, 8) for m in (1, 2, 3)]


class Service(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def give(self, body, status=200, kind="application/json", **headers):
        data = (body if isinstance(body, str) else json.dumps(body)).encode()
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        for name, value in headers.items():
            self.send_header(name.replace("_", "-"), value)
        self.end_headers()
        self.wfile.write(data)

    def pieces(self, rows, asked, path, size=3):
        page = int(asked.get("page", ["1"])[0])
        part = rows[(page - 1) * size:page * size]
        rest = "&".join(f"{k}={v[0]}" for k, v in asked.items() if k != "page")
        more = {"Link": f"<{path}?{rest}&page={page + 1}>; rel=\"next\", <{path}?{rest}&page=1>; rel=\"first\""} if page * size < len(rows) else {}
        self.give(part, X_Total=str(len(rows)), **more)

    def do_GET(self):
        url = urlsplit(self.path)
        asked = parse_qs(url.query)
        year = asked.get("year", ["2026"])[0]
        host = f"http://{self.headers['Host']}"
        bearer = self.headers.get("Authorization") == f"Bearer {KEY}"
        path = url.path
        if path == "/students":
            self.pieces(students(year), asked, path)
        elif path == "/logtimes":
            self.give(logtimes(year))
        elif path == "/private/students":
            self.give(students(year)) if bearer else self.give({"error": "unauthorized"}, 401)
        elif path == "/named":
            self.give(students(year)) if self.headers.get("X-API-Key") == KEY else self.give({}, 403)
        elif path == "/in-address":
            self.give(students(year)) if asked.get("api_key") == [KEY] else self.give({}, 401)
        elif path == "/staff":
            self.give({}, 403 if bearer else 401)
        elif path.startswith("/clients/"):
            self.give({"data": {"cases": [{"id": 1, "client": path.split("/")[2], "opened": "2026-01-05"}]}})
        elif path == "/wrapped":
            page = int(asked.get("page", ["1"])[0])
            self.give({"count": 4, "next": f"{host}/wrapped?page=2" if page == 1 else None, "results": [{"id": page * 10 + i, "steps": [{"x": 1}]} for i in range(2)]})
        elif path == "/short":
            self.give({"total": 50, "items": [{"id": 1}, {"id": 2}]})
        elif path == "/halfway":
            self.give([{"id": 1}], Link="</broken?page=2>; rel=\"next\"") if "page" not in asked else self.give({}, 500)
        elif path == "/stray":
            self.give([{"id": 1}], Link="<http://elsewhere.example/more>; rel=\"next\"")
        elif path == "/days":
            self.give({"2026-01-05": "07:30:00", "2026-01-06": "04:10:00"})
        elif path == "/long":
            self.give('[{"id": 12345678901234567890, "price": 10.50, "text": "1234567890123456789 \\" 12345678901234567"}]')
        elif path == "/table.csv":
            self.give("id;name\n1;Ana\n2;Bob\n", kind="text/csv")
        elif path == "/busy":
            CALLS["busy"] += 1
            self.give([{"id": 1}]) if CALLS["busy"] % 2 == 0 else self.give({}, 429, Retry_After="1")
        elif path == "/moved":
            self.give("", 302, Location="/logtimes")
        elif path == "/away":
            self.give("", 302, Location="http://elsewhere.example/logtimes")
        elif path == "/loop":
            self.give("", 302, Location="/loop")
        elif path == "/people":
            self.give("<html><body>Hello</body></html>", kind="text/html")
        elif path == "/words":
            self.give("hello", kind="text/plain")
        elif path == "/nothing":
            self.give([])
        elif path == "/broken":
            self.give({}, 500)
        else:
            self.give({"error": "not found"}, 404)


ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Service).serve_forever()
