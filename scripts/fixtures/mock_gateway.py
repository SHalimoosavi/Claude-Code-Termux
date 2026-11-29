#!/usr/bin/env python3
"""Ephemeral loopback mock gateway for credential-free shell regression tests."""
import json, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

port_file = sys.argv[1]
fixture_file = sys.argv[2]
class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass
    def auth_ok(self):
        return self.headers.get("Authorization") == "Bearer TEST_SENTINEL_DO_NOT_PRINT_9f6c2d" and self.headers.get("anthropic-version") == "2023-06-01"
    def send_json(self, code, value, raw=False):
        body = value if raw else json.dumps(value)
        if isinstance(body, str):
            body = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path == '/__ready__':
            self.send_response(204)
            self.send_header('Content-Length', '0')
            self.end_headers()
            return
        if not self.auth_ok():
            self.send_json(401, {"error":"missing or incorrect auth/version headers"})
            return
        scenario = self.path.split("/", 2)[1] if self.path.count("/") >= 2 else ""
        if self.path.endswith("/v1/models"):
            if scenario == "models-invalid-json":
                self.send_json(200, "not-json", raw=True)
            elif scenario == "models-fixture":
                with open(fixture_file, encoding='utf-8') as fixture:
                    self.send_json(200, json.load(fixture))
            elif scenario == "models-available":
                self.send_json(200, {"data":[{"id":"available-chat-model","available":True,"unavailable_reason":None,"execution_status":"ready"},{"id":"locked-model","available":False,"unavailable_reason":"no_key","execution_status":"needsKey"}]})
            elif scenario == "models-none":
                self.send_json(200, {"data":[{"id":"locked-a","available":False,"unavailable_reason":"no_key","execution_status":"needsKey"},{"id":"locked-b","available":False,"unavailable_reason":"needsKey","execution_status":"needsKey"}]})
            elif scenario == "models-empty":
                self.send_json(200, {"data":[]})
            elif scenario == "models-field-absent":
                self.send_json(200, {"data":[{"id":"unknown-model"}]})
            elif scenario == "models-reason-absent":
                self.send_json(200, {"data":[{"id":"model-a","available":True}]})
            elif scenario == "models-execution-absent":
                self.send_json(200, {"data":[{"id":"model-a","available":True,"unavailable_reason":None}]})
            elif scenario == "models-unauthorized":
                self.send_json(401, {"error":"unauthorized"})
            elif scenario == "models-forbidden":
                self.send_json(403, {"error":"forbidden"})
            else:
                self.send_json(200, {"data":[{"id":"mock-model","available":True,"unavailable_reason":None,"execution_status":"ready"}]})
        else:
            self.send_json(404, {"error":"not found"})
    def do_POST(self):
        if not self.auth_ok():
            self.send_json(401, {"error":"missing or incorrect auth/version headers"})
            return
        scenario = self.path.split("/", 2)[1] if self.path.count("/") >= 2 else ""
        length = int(self.headers.get("Content-Length", "0"))
        self.rfile.read(length)
        if scenario == "timeout":
            time.sleep(4)
            try: self.send_json(200, {"type":"message","content":[]})
            except (BrokenPipeError, ConnectionResetError): pass
        elif scenario == "valid-200":
            self.send_json(200, {"type":"message","content":[{"type":"text","text":"OK"}]})
        elif scenario == "invalid-200":
            self.send_json(200, "not-json", raw=True)
        elif scenario == "wrong-shape-200":
            self.send_json(200, {"type":"error","content":[]})
        elif scenario == "route-200":
            self.send_json(200, {"type":"message","content":[]})
        elif scenario == "route-401":
            self.send_json(401, {"error":"unauthorized"})
        elif scenario == "route-403":
            self.send_json(403, {"error":"forbidden"})
        elif scenario == "401":
            self.send_json(401, {"error":"unauthorized"})
        elif scenario == "403":
            self.send_json(403, {"error":"forbidden"})
        elif scenario == "404":
            self.send_json(404, {"error":"model not found"})
        elif scenario == "429":
            self.send_json(429, {"error":"rate limited"})
        elif scenario == "500":
            self.send_json(500, {"error":"provider error"})
        else:
            self.send_json(400, {"error":"invalid request"})
server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(port_file, "w") as f:
    f.write(str(server.server_address[1]))
server.serve_forever()
