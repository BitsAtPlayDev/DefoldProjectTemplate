#!/usr/bin/env python3
"""Helpers for the running Defold game.

Usage: python3 dev/tools/defold.py stop
       python3 dev/tools/defold.py screenshot [output.png]
       python3 dev/tools/defold.py test
       python3 dev/tools/defold.py place_window
"""

import configparser
import json
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
# game.project lines for the real game and for the tests
MAIN_LINE = b"main_collection = /main/main.collectionc"
TEST_LINE = b"main_collection = /dev/test/test.collectionc"
# heights on macOS, for placing the game window
TITLE_BAR = 32
MENU_BAR = 31


def fetch(url, data=None, headers={}, timeout=5):
    request = urllib.request.Request(url, data=data, headers=headers)
    with urllib.request.urlopen(request, timeout=timeout) as response:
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

def repair_project():
    """Put game.project back if an interrupted test run left it pointing at the tests."""
    project = ROOT / "game.project"
    text = project.read_bytes()
    if TEST_LINE in text:
        project.write_bytes(text.replace(TEST_LINE, MAIN_LINE))
        print("Repaired game.project: it still pointed at the tests.")


def test():
    """Run the unit tests: build once with the test collection as the main one."""
    project = ROOT / "game.project"
    original = project.read_bytes()
    changed, count = re.subn(rb"(?m)^main_collection *=.*$", TEST_LINE, original)
    if count != 1:
        sys.exit("No main_collection line found in game.project.")
    try:
        port = (ROOT / ".internal" / "editor.port").read_text().strip()
        editor = f"http://127.0.0.1:{port}"
        fetch(editor + "/console")  # fail early if the editor is not open
    except (urllib.error.URLError, OSError):
        sys.exit("Cannot reach the editor. Is it open with this project?")
    # Closing the terminal or a plain kill would skip "finally"; exit properly instead.
    for name in ("SIGHUP", "SIGTERM"):
        if hasattr(signal, name):  # Windows has no SIGHUP
            signal.signal(getattr(signal, name), lambda *_: sys.exit(1))
    try:
        project.write_bytes(changed)
        result = json.loads(fetch(editor + "/command/run?focus=false",
                                  data=b"", timeout=300))
    finally:
        project.write_bytes(original)  # always put the real game back
    if not result["success"]:
        sys.exit(f"Build failed: {result['issues']}")
    # The game closes itself when the tests finish.
    for _ in range(100):
        time.sleep(0.2)
        if not reachable(result["target"]["url"] + "/ping"):
            break
    else:
        stop()
    time.sleep(0.5)  # let the last lines reach the console
    output = "\n".join(json.loads(fetch(editor + "/console"))["lines"])
    start = output.rfind("--- SUMMARY")
    if start < 0:
        print("\n".join(output.splitlines()[-20:]))
        sys.exit("The tests did not finish.")
    report = output[start:]
    print(report)
    # a failed assertion counts as "failed", a script error as "errors"; both must be 0
    if "0 failed 0 errors" not in report:
        sys.exit("Tests FAILED.")
    print("Tests passed.")


def main_screen_size():
    """Width and height of the main screen, in the units DefOS uses (macOS only)."""
    if sys.platform != "darwin":
        sys.exit("place_window only works on macOS so far.")
    script = ('ObjC.import("AppKit"); const size = $.NSScreen.screens.js[0].frame.size;'
              'size.width + " " + size.height')
    result = subprocess.run(["osascript", "-l", "JavaScript", "-e", script],
                            capture_output=True, text=True, check=True)
    width, height = result.stdout.split()
    return int(float(width)), int(float(height))


def place_window():
    """Make editor runs open the game at the right edge of the main screen, centered vertically.

    Writes the position to this project's Engine Arguments in the editor's preferences. Bundles
    don't use those, so they still open centered.
    """
    project = configparser.ConfigParser(interpolation=None)
    project.read(ROOT / "game.project", encoding="utf-8")
    width = project.getint("defos", "view_width")
    height = project.getint("defos", "view_height")
    screen_width, screen_height = main_screen_size()
    # DefOS places the game view, which is the window without its title bar
    x = max(0, screen_width - width)
    y = max(MENU_BAR + TITLE_BAR, (screen_height - height + TITLE_BAR) // 2)
    try:
        port = (ROOT / ".internal" / "editor.port").read_text().strip()
        preference = f"http://127.0.0.1:{port}/prefs/run/engine-arguments"
        arguments = json.loads(fetch(preference)) or ""
        # keep any other arguments
        lines = [line for line in arguments.splitlines()
                 if not re.match(r"\s*--config=defos\.view_[xy]=", line)]
        lines += [f"--config=defos.view_x={x}", f"--config=defos.view_y={y}"]
        fetch(preference, data=json.dumps("\n".join(lines)).encode(),
              headers={"Content-Type": "application/json"})
    except (urllib.error.URLError, OSError) as error:
        sys.exit(f"Cannot set the editor's Engine Arguments. Is it open with this project? ({error})")
    print(f"The game window will open at {x}, {y} when run from the editor.")


if __name__ == "__main__":
    args = sys.argv[1:]
    repair_project()
    if args == ["stop"]:
        stop()
    elif args[:1] == ["screenshot"] and len(args) <= 2:
        screenshot(*args[1:])
    elif args == ["test"]:
        test()
    elif args == ["place_window"]:
        place_window()
    else:
        sys.exit(__doc__)
