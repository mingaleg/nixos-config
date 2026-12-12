"""Control the Google dLight desk lamp over its local protocol.

Usage:
  dlight state
  dlight on
  dlight off
  dlight bright <0-100>
  dlight warmth <2600-6000>     # color temperature in Kelvin
  dlight blink [N]              # flash N times (default 1), restores prior state
  dlight info                   # firmware/hardware details

The lamp's address comes from home-network/layout.nix and its deviceId from an
agenix secret (see dlight.nix); DLIGHT_IP / DLIGHT_ID override them.

Based on dlight.py from github.com/newz2000/dlight-hermes (MIT), on top of
github.com/irishsmurf/dlight-client (MIT).
"""

import asyncio
import json
import os
import sys
from pathlib import Path

from dlightclient import AsyncDLightClient, DLightDevice, DLightError

USAGE = __doc__


def config():
    lamp_ip = os.environ.get("DLIGHT_IP") or "@lampIp@"
    device_id = os.environ.get("DLIGHT_ID")
    if not device_id:
        try:
            device_id = Path("@deviceIdFile@").read_text().strip()
        except OSError as e:
            sys.exit(f"error: can't read the lamp's deviceId: {e}")
    return lamp_ip, device_id


async def run(argv):
    if not argv or argv[0] in ("-h", "--help", "help"):
        print(USAGE)
        return 0 if argv else 2

    lamp_ip, device_id = config()
    cmd, *rest = argv
    client = AsyncDLightClient(default_timeout=5.0)
    try:
        if cmd == "on":
            await client.set_light_state(lamp_ip, device_id, True)
        elif cmd == "off":
            await client.set_light_state(lamp_ip, device_id, False)
        elif cmd == "bright" and rest:
            await client.set_brightness(lamp_ip, device_id, int(rest[0]))
        elif cmd == "warmth" and rest:
            await client.set_color_temperature(lamp_ip, device_id, int(rest[0]))
        elif cmd == "blink":
            times = int(rest[0]) if rest else 1
            device = DLightDevice(ip_address=lamp_ip, device_id=device_id, client=client)
            await device.flash(flashes=times, on_duration=0.3, off_duration=0.3)
        elif cmd == "state":
            states = (await client.query_device_state(lamp_ip, device_id)).get("states", {})
            temperature = (states.get("color") or {}).get("temperature")
            print(f"on={states.get('on')} brightness={states.get('brightness')} color_temp={temperature}K")
        elif cmd == "info":
            print(json.dumps(await client.query_device_info(lamp_ip, device_id), indent=2))
        else:
            print(USAGE, file=sys.stderr)
            return 2
    except DLightError as e:
        print(f"error: {e}", file=sys.stderr)
        return 1
    finally:
        await client.close()
    return 0


sys.exit(asyncio.run(run(sys.argv[1:])))
