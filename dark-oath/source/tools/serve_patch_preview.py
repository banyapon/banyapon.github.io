"""Local preview of the exported base game and separately downloaded DLC."""
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

class Handler(SimpleHTTPRequestHandler):
    def translate_path(self, path):
        clean = path.split('?', 1)[0].lstrip('/')
        base = ROOT if clean.startswith('bundle/') else ROOT / 'build' / 'patch-ready-web'
        target = (base / clean).resolve()
        if not target.is_relative_to(base.resolve()):
            return str(base / 'missing')
        return str(target)

    def end_headers(self):
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()

ThreadingHTTPServer(('127.0.0.1', 8765), Handler).serve_forever()
