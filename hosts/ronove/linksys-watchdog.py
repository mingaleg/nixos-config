"""Put the Linksys Velop's 2.4 GHz radio back on its channel when it wanders off.

Every night around 03:00 the Velop (firmware 1.0.2.21x) picks a new 2.4 GHz
channel by itself, even with a fixed one configured, and the radio comes out
of that switch broken: 2.4-only clients (the Ring devices) can no longer get
replies through it. Rewriting the radio settings is what revives it, so when
the channel no longer matches, write the settings back with the wanted
channel. At most once per MIN_INTERVAL_SECONDS, so a router that keeps
changing its mind isn't hammered.

Configuration comes from the environment (see linksys-watchdog.nix); the admin
password from the systemd credential "password". Never print the radio
settings: they include the Wi-Fi passphrase.
"""

import base64
import json
import os
import sys
import time
import urllib.request
from pathlib import Path

URL = os.environ["LINKSYS_JNAP_URL"]
WANT_CHANNEL = int(os.environ["WANT_CHANNEL_24GHZ"])
MIN_INTERVAL = int(os.environ["MIN_INTERVAL_SECONDS"])
PASSWORD = Path(os.environ["CREDENTIALS_DIRECTORY"], "password").read_text().strip()
LAST_FIX = Path(os.environ["STATE_DIRECTORY"], "last-fix")


def jnap(action, body=None):
    auth = base64.b64encode(f"admin:{PASSWORD}".encode()).decode()
    request = urllib.request.Request(
        URL,
        data=json.dumps(body or {}).encode(),
        headers={
            "X-JNAP-Action": "http://linksys.com/jnap/" + action,
            "X-JNAP-Authorization": "Basic " + auth,
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        reply = json.load(response)
    if reply.get("result") != "OK":
        sys.exit(f"{action} failed: {reply.get('result')} {reply.get('error', '')}")
    return reply


def main():
    radios = jnap("wirelessap/GetRadioInfo3")["output"]["radios"]
    radio = next(r for r in radios if r["radioID"] == "RADIO_2.4GHz")
    channel = radio["settings"]["channel"]
    if channel == WANT_CHANNEL:
        print(f"2.4 GHz is on channel {channel}, as it should be")
        return

    since = time.time() - float(LAST_FIX.read_text()) if LAST_FIX.exists() else None
    if since is not None and since < MIN_INTERVAL:
        print(f"2.4 GHz moved to channel {channel}, but was fixed {since / 60:.0f} min ago; waiting")
        return

    settings = [
        {
            "radioID": r["radioID"],
            "settings": dict(r["settings"], channel=WANT_CHANNEL) if r is radio else r["settings"],
        }
        for r in radios
    ]
    jnap("wirelessap/SetRadioSettings3", {"radios": settings})
    LAST_FIX.write_text(str(time.time()))
    print(f"2.4 GHz had moved to channel {channel}: rewrote the radio settings with channel {WANT_CHANNEL}")


main()
