"""Check the AppRouter policy and a disposable loopback backend with authentication on."""
from http.client import HTTPConnection
import json
import os
from pathlib import Path
import re
import socket
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
TARGETS = {'threats': '/web/catalog?section=threats', 'risk': '/web'}
routes = json.loads((ROOT / "approuter/xs-app.json").read_text())["routes"]


def get(path):
    client = HTTPConnection("127.0.0.1", port, timeout=4)
    try:
        client.request("GET", path)
        response = client.getresponse()
        return response.status, response.getheader("Location")
    finally:
        client.close()


with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    port = sock.getsockname()[1]

with tempfile.TemporaryDirectory() as work:
    env = {"PATH": os.environ["PATH"], "PORT": str(port),
           "GS_HOST": "127.0.0.1", "GS_AUTH": "true"}
    server = subprocess.Popen([ROOT / "backend/build/bin/grundschutz", "serve", "--memory"],
                              cwd=work, env=env, stdout=subprocess.DEVNULL)
    try:
        for _ in range(100):
            if server.poll() is not None:
                raise RuntimeError("Server exited during startup")
            try:
                if get("/health")[0] == 200:
                    break
            except OSError:
                pass
            time.sleep(.1)
        else:
            raise TimeoutError("Backend not ready")
        for slug, target in TARGETS.items():
            for suffix in ("", "/"):
                path = "/apps/" + slug + suffix
                route = next(r for r in routes if re.search(r["source"], path))
                assert route["authenticationType"] == "xsuaa"
                assert route["scope"] == ["$XSAPPNAME.Viewer"]
                assert route["httpMethods"] == ["GET"] and route["csrfProtection"]
                assert route["destination"] == "grundschutz-backend"
                assert route["target"] == "/apps/$1"
                assert re.fullmatch(route["source"], path)[1] == slug
                assert get(path + "?next=/other") == (302, target)
                assert get(target.split("#")[0])[0] == 401
            assert get("/apps/" + slug + "/extra")[0] == 404
    finally:
        server.terminate()
        server.wait(timeout=10)
print("Application links, router policy and unauthenticated access checks passed")
