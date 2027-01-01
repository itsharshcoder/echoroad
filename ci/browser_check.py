from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from playwright.sync_api import sync_playwright
from pathlib import Path
import base64
import struct
import zlib
import os
import shutil
import time


class Preview(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()


def handler(*args, **kwargs):
    return Preview(*args, directory="browser-test", **kwargs)


# Reproduce the local server's versioned resource URLs on a clean page.
site = Path("browser-test")
site.mkdir()
version = os.environ["GITHUB_SHA"]
(site / version).symlink_to(Path("web").resolve(), target_is_directory=True)
html = Path("web/index.html").read_text()
# Exercise the private mesh bridge without uploading third-party geometry.
triangle = struct.pack("<II18f3I", 3, 3, 0,0,0, 1,0,0, 0,1,0, *([0,0,1]*3), 0,1,2)
probe = base64.b64encode(zlib.compress(triangle*6)).decode()
html = html.replace("</head>", '<script>window.roadModels={suv0:"'+probe+'"}</script></head>', 1)
(site / "index.html").write_text(html.replace("<head>", f'<head><base href="/{version}/">', 1))

with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    browser = pw.chromium.launch(executable_path=shutil.which("google-chrome"),
        args=["--enable-unsafe-swiftshader", "--use-gl=angle", "--use-angle=swiftshader",
              "--disable-dev-shm-usage", "--autoplay-policy=no-user-gesture-required"])
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    messages = []
    errors = []
    def log(msg):
        print(msg.text[:500])
        messages.append(msg.text)
        if "ERROR:" in msg.text or "cannot be sampled" in msg.text:
            errors.append(msg.text)
    page.on("console", log)
    page.on("pageerror", lambda e: (print(e), errors.append(str(e))))
    page.goto("http://127.0.0.1:%d/" % server.server_port, timeout=120000)
    assert page.evaluate("crossOriginIsolated")
    end = time.monotonic()+300
    while time.monotonic()<end and not any("Echo Roads driving" in m for m in messages):
        page.keyboard.down("w")
        page.wait_for_timeout(2000)
        page.keyboard.up("w")
    page.wait_for_timeout(2500)
    page.screenshot(path="checks/driving.png", timeout=90000)
    page.keyboard.press("m")
    page.wait_for_timeout(3500)
    page.screenshot(path="checks/map.png", timeout=90000)
    page.keyboard.press("m")
    page.keyboard.down("w")
    for key in ("d", "a"):
        page.keyboard.down(key)
        page.wait_for_timeout(1700)
        page.keyboard.up(key)
    page.keyboard.up("w")
    page.screenshot(path="checks/turn.png", timeout=90000)
    browser.close()
    server.shutdown()
    assert any("Echo Roads driving" in m for m in messages), "No motion"
    assert any("Local coachwork loaded suv0" in m for m in messages), "Local model bridge failed"
    assert not errors, errors[:3]
