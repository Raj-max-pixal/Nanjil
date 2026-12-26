"""Answers the test phone with one alert. Used by phone.sh only."""

import json
from datetime import UTC, datetime
from http.server import BaseHTTPRequestHandler, HTTPServer


class Alerts(BaseHTTPRequestHandler):
    def do_GET(self):
        item = {"id": "a1", "title": "Blood needed", "body": "O+ at Asaripallam. Can you give?", "go": "alerts"}
        body = json.dumps({"now": datetime.now(UTC).isoformat(), "items": [item]}).encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        print("asked", self.path, self.headers.get("X-Phone-Key"), flush=True)


HTTPServer(("127.0.0.1", 9009), Alerts).serve_forever()
