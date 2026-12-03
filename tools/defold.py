#!/usr/bin/env python3
"""Helpers for the running Defold game.

Usage: python3 tools/defold.py stop
       python3 tools/defold.py screenshot [output.png]
"""

import json
import pathlib
import re
import shutil
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent


def fetch(url, data=None, headers={}):
    request = urllib.request.Request(url, data=data, headers=headers)
    with urllib.request.urlopen(request, timeout=5) as response:
        return response.read().decode()


def reachable(url):
    try:
        fetch(url)
        return True
    except (urllib.error.URLError, OSError):
        return False


def engine_url():
    """Address of the last game the editor launched, taken from its console."""
    try:
        port = (ROOT / ".internal" / "editor.port").read_text().strip()
        console = fetch(f"http://127.0.0.1:{port}/console")
    except (urllib.error.URLError, OSError):
        sys.exit("Cannot reach the editor. Is it open with this project?")
    ports = re.findall(r"Engine service started on port (\d+)", console)
    return f"http://127.0.0.1:{ports[-1]}" if ports else None


def stop():
    url = engine_url()
    if not url or not reachable(url + "/ping"):
        print("No running game found.")
        return
    # dmSystemDDF.Exit with code = 0, encoded as protobuf.
    fetch(url + "/post/@system/exit", data=b"\x08\x00",
          headers={"Content-Type": "application/octet-stream"})
    # A 200 reply does not confirm the exit, so wait for the game to go away.
    for _ in range(25):
        time.sleep(0.2)
        if not reachable(url + "/ping"):
            print("Game stopped.")
            return
    sys.exit("Sent exit, but the game is still running.")


def screenshot(output=None):
    """Capture the game window through the Automation Bridge (debug builds)."""
    url = engine_url()
    if not url or not reachable(url + "/ping"):
        sys.exit("No running game found.")
    bridge = url + "/automation-bridge/v2/screenshot"
    try:
        capture = json.loads(fetch(bridge))["data"]
        # The capture is asynchronous: wait until it is no longer pending.
        for _ in range(50):
            status = json.loads(fetch(
                f"{bridge}/status?capture_id={capture['capture_id']}"))["data"]
            if status["state"] != "pending":
                break
            time.sleep(0.2)
    except (urllib.error.URLError, OSError) as error:
        sys.exit(f"Screenshot request failed: {error}")
    if status["state"] != "complete":
        sys.exit(f"Screenshot {status['state']}: {status.get('failure_reason')}")
    path = status["path"]
    if output:
        path = shutil.copy(path, output)
    print(path)


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["stop"]:
        stop()
    elif args[:1] == ["screenshot"] and len(args) <= 2:
        screenshot(*args[1:])
    else:
        sys.exit(__doc__)
