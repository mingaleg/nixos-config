"""Web UI and JSON API for the Google dLight desk lamp.

Serves dlight-web.html at / and a small API under /api/:

  GET  /api/state    -> {"on": bool, "brightness": 0-100, "temperature": 2600-6000}
  POST /api/state    <- any of those fields; sets them, returns the new state
  POST /api/toggle   -> flips on/off, returns the new state
  POST /api/blink    <- {"times": N} (optional, default 1, max 10); restores the state
  GET  /api/info     -> the lamp's own device info (firmware, model)

Note: the lamp's firmware switches it on whenever brightness or temperature
is set. Send "on": false in the same request to keep it off (it then lights
up for a moment).

Errors come back as {"error": "..."} with 400 (bad request), 404/405 (no such
route or method) or 502 (the lamp didn't answer). The lamp takes one command
at a time, so requests are serialised. Configuration comes from the
environment (see dlight.nix), the deviceId from the systemd credential
"device-id".
"""

import asyncio
import json
import os
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from dlightclient import AsyncDLightClient, DLightDevice, DLightError

LAMP_IP = os.environ["DLIGHT_IP"]
DEVICE_ID = Path(os.environ["CREDENTIALS_DIRECTORY"], "device-id").read_text().strip()
INDEX = Path(os.environ["DLIGHT_WEB_INDEX"]).read_bytes()
LISTEN = (os.environ["LISTEN_ADDRESS"], int(os.environ["LISTEN_PORT"]))

BRIGHTNESS = range(0, 101)
TEMPERATURE = range(2600, 6001)
LAMP = threading.Lock()


class BadRequest(Exception):
    pass


def with_lamp(action):
    """Run `action(client)` against the lamp, one request at a time."""
    async def go():
        client = AsyncDLightClient(default_timeout=5.0)
        try:
            return await action(client)
        finally:
            await client.close()
    with LAMP:
        return asyncio.run(go())


async def read_state(client):
    states = (await client.query_device_state(LAMP_IP, DEVICE_ID)).get("states", {})
    return {
        "on": states.get("on"),
        "brightness": states.get("brightness"),
        "temperature": (states.get("color") or {}).get("temperature"),
    }


def parse_state(body):
    if not isinstance(body, dict) or not body.keys() <= {"on", "brightness", "temperature"}:
        raise BadRequest('expected an object with any of "on", "brightness", "temperature"')
    if "on" in body and not isinstance(body["on"], bool):
        raise BadRequest('"on" must be true or false')
    for key, allowed in (("brightness", BRIGHTNESS), ("temperature", TEMPERATURE)):
        if key in body and (isinstance(body[key], bool) or body[key] not in allowed):
            raise BadRequest(f'"{key}" must be an integer in {allowed.start}..{allowed.stop - 1}')
    return body


async def set_state(client, wanted):
    if "brightness" in wanted:
        await client.set_brightness(LAMP_IP, DEVICE_ID, wanted["brightness"])
    if "temperature" in wanted:
        await client.set_color_temperature(LAMP_IP, DEVICE_ID, wanted["temperature"])
    if "on" in wanted:
        await client.set_light_state(LAMP_IP, DEVICE_ID, wanted["on"])
    return await read_state(client)


async def toggle(client):
    state = await read_state(client)
    await client.set_light_state(LAMP_IP, DEVICE_ID, not state["on"])
    return await read_state(client)


def blink(body):
    times = (body or {}).get("times", 1)
    if isinstance(times, bool) or times not in range(1, 11):
        raise BadRequest('"times" must be an integer in 1..10')

    async def go(client):
        device = DLightDevice(ip_address=LAMP_IP, device_id=DEVICE_ID, client=client)
        await device.flash(flashes=times, on_duration=0.3, off_duration=0.3)
        return {"blinked": times}
    return go


class Handler(BaseHTTPRequestHandler):
    server_version = "dlight-web"

    def send(self, status, body, content_type="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def body(self):
        length = int(self.headers.get("Content-Length") or 0)
        if not length:
            return None
        try:
            return json.loads(self.rfile.read(length))
        except ValueError as e:
            raise BadRequest(f"invalid JSON: {e}") from e

    def handle_api(self, method):
        routes = {
            ("GET", "/api/state"): lambda: with_lamp(read_state),
            ("POST", "/api/state"): lambda: with_lamp(lambda c: set_state(c, parse_state(self.body()))),
            ("POST", "/api/toggle"): lambda: with_lamp(toggle),
            ("POST", "/api/blink"): lambda: with_lamp(blink(self.body())),
            ("GET", "/api/info"): lambda: with_lamp(lambda c: c.query_device_info(LAMP_IP, DEVICE_ID)),
        }
        path = self.path.split("?", 1)[0].rstrip("/") or "/"
        if path in ("/", "/index.html") and method == "GET":
            return self.send(200, INDEX, "text/html; charset=utf-8")
        route = routes.get((method, path))
        if route is None:
            known = {p for _, p in routes}
            return self.send(405 if path in known else 404, {"error": f"no route for {method} {path}"})
        try:
            self.send(200, route())
        except BadRequest as e:
            self.send(400, {"error": str(e)})
        except (DLightError, OSError, asyncio.TimeoutError) as e:
            self.send(502, {"error": f"the lamp didn't answer: {type(e).__name__}: {e}"})

    def do_GET(self):  # noqa: N802 - http.server's naming
        self.handle_api("GET")

    def do_POST(self):  # noqa: N802 - http.server's naming
        self.handle_api("POST")

    # Answered with a JSON 405/404 rather than http.server's HTML 501 page.
    def do_PUT(self):  # noqa: N802 - http.server's naming
        self.handle_api("PUT")

    def do_PATCH(self):  # noqa: N802 - http.server's naming
        self.handle_api("PATCH")

    def do_DELETE(self):  # noqa: N802 - http.server's naming
        self.handle_api("DELETE")


ThreadingHTTPServer(LISTEN, Handler).serve_forever()
