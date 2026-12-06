"""Serve deterministic update fixtures and run the real Godot updater headlessly."""
import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import zipfile
from collections import Counter
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

engine = Path(sys.argv[1]).resolve()
dist = Path(sys.argv[2]).resolve()
platform = sys.argv[3]
name = f"cursed-watch-{platform}-x86_64.zip"
exe = "CursedWatch.exe" if platform == "windows" else "CursedWatch.x86_64"

with tempfile.TemporaryDirectory(prefix="cw-update-") as directory:
    tmp = Path(directory)
    old = tmp / "old"
    old.mkdir()
    (old / "build-number.txt").write_text("5\n")
    (old / "save.fixture").write_text("preserve")
    good = tmp / "good.zip"
    with zipfile.ZipFile(good, "w", zipfile.ZIP_DEFLATED) as z:
        for path in dist.rglob("*"):
            if path.is_file() and path.name != "build-number.txt":
                z.write(path, path.relative_to(dist).as_posix())
        z.writestr("build-number.txt", "6\n")
    crash = tmp / "crash.zip"
    with zipfile.ZipFile(crash, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr(exe, b"not an executable")
        z.writestr("build-number.txt", "7\n")
    traversal = tmp / "traversal.zip"
    with zipfile.ZipFile(traversal, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("../escape.txt", "unsafe")
        z.writestr("build-number.txt", "8\n")
    files = {"good": (good, 6), "bad": (good, 6), "crash": (crash, 7),
             "traversal": (traversal, 8), "slow": (good, 6)}
    digests = {key: hashlib.sha256(path.read_bytes()).hexdigest() for key, (path, _) in files.items()}
    downloads = Counter()

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            parts = self.path.strip("/").split("/")
            scenario = parts[0]
            if scenario not in files:
                self.send_error(404)
                return
            path, number = files[scenario]
            if parts[1:] == ["latest"]:
                if scenario == "slow":
                    time.sleep(2)
                digest = "0" * 64 if scenario == "bad" else digests[scenario]
                body = json.dumps({
                    "tag_name": f"build-{number}", "draft": False, "prerelease": False,
                    "assets": [{"name": name, "size": path.stat().st_size,
                                "digest": "sha256:" + digest,
                                "browser_download_url": f"{base}/{scenario}/download/build-{number}/{name}"}]
                }).encode()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                try:
                    self.wfile.write(body)
                except (BrokenPipeError, ConnectionResetError):
                    pass
            elif parts[1:] == ["download", f"build-{number}", name]:
                downloads[scenario] += 1
                self.send_response(200)
                self.send_header("Content-Type", "application/zip")
                self.send_header("Content-Length", str(path.stat().st_size))
                self.end_headers()
                try:
                    with path.open("rb") as src:
                        shutil.copyfileobj(src, self.wfile)
                except (BrokenPipeError, ConnectionResetError):
                    pass
            else:
                self.send_error(404)

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    base = f"http://127.0.0.1:{server.server_port}"
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        proc = subprocess.run(
            [str(engine), "--headless", "--path", str(Path("godot").resolve()),
             "--script", "res://tests/update_test.gd", "--",
             "--fixture-url=" + base, "--fixture-root=" + str(tmp / "installs"),
             "--fixture-old=" + str(old)],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
            encoding="utf-8", errors="replace", timeout=150)
        print(proc.stdout)
        if proc.returncode != 0 or "Updater transaction:" not in proc.stdout or "SCRIPT ERROR" in proc.stdout or "Parse Error" in proc.stdout:
            raise SystemExit("Updater fixture failed")
        if downloads["good"] != 1 or downloads["crash"] != 1:
            raise SystemExit(f"Unexpected repeated downloads: {downloads}")
    finally:
        server.shutdown()
        server.server_close()
