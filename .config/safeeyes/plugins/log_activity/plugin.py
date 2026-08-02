#!/usr/bin/env python
# Safe Eyes is a utility to remind you to take break frequently
# to protect your eyes from eye strain.

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.

# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
"""Count the number of keystrokes and minutes spent in front of the computer.

This plugin only tallies aggregate statistics (keystroke count and active
time). It does NOT record the content of any keystroke.
"""

import datetime
import logging
import threading

from safeeyes.translations import translate as _

_logger = logging.getLogger("safeeyes.log_activity")

_session = None
_thread = None
_stop_event = threading.Event()
_running = False


def init(ctx, safeeyes_config, plugin_config):
    """Initialize the plugin."""
    global _session

    defaults = {
        "keys": 0,
        "total_keys": 0,
        "active_seconds": 0,
        "total_active_seconds": 0,
        "resets": 0,
        "day": datetime.date.today().isoformat(),
        "started_at": None,
    }
    _session = ctx["session"]["plugin"].get("log_activity", {}).copy()
    _session.update(defaults)
    ctx["session"]["plugin"]["log_activity"] = _session

    # Reset per-day counters if the day changed.
    if _session["day"] != datetime.date.today().isoformat():
        _session["total_keys"] += _session["keys"]
        _session["total_active_seconds"] += _session["active_seconds"]
        _session["resets"] += 1
        _session["keys"] = 0
        _session["active_seconds"] = 0
        _session["day"] = datetime.date.today().isoformat()
        _session["started_at"] = None


def enable():
    """Start the input listening thread."""
    global _thread, _stop_event
    if _thread is not None and _thread.is_alive():
        return
    _stop_event = threading.Event()
    _thread = threading.Thread(target=_listen, daemon=True)
    _thread.start()


def disable():
    """Stop the input listening thread."""
    _stop_event.set()


def on_start():
    """Begin recording activity."""
    global _running, _session
    _running = True
    if _session is not None:
        _session["started_at"] = datetime.datetime.now()


def on_stop():
    """Pause activity accounting."""
    global _running, _session
    if _running and _session is not None and _session["started_at"]:
        delta = datetime.datetime.now() - _session["started_at"]
        _session["active_seconds"] += delta.total_seconds()
        _session["started_at"] = None
    _running = False


def on_start_break(break_obj):
    """Stop counting while a break runs."""
    on_stop()


def on_stop_break():
    """Resume counting after a break."""
    on_start()


def on_exit():
    """Clean up."""
    on_stop()
    disable()


def get_widget_title(break_obj):
    """Return the widget title."""
    return _("Log Activity")


def get_widget_content(break_obj):
    """Return the statistics."""
    _refresh_active_time()
    keys = _session["keys"]
    total_keys = _session["total_keys"]
    active = _session["active_seconds"]
    total_active = _session["total_active_seconds"]
    resets = _session["resets"]

    content = [
        f"KEYSTROKES: {keys}",
        f"ACTIVE TIME: {_format_interval(active)}",
    ]

    if resets:
        content[0] += f" [{round(total_keys / resets, 1)}]"
        content[1] += f" [{_format_interval(total_active / resets)}]"

    content = "\t".join(content)
    if resets:
        content += f"\n\t[] = average of {resets} day(s)"
    return content


def _refresh_active_time():
    """Flush the in-progress active time into the session counter."""
    global _session
    if _running and _session is not None and _session["started_at"]:
        delta = datetime.datetime.now() - _session["started_at"]
        _session["active_seconds"] += delta.total_seconds()
        _session["started_at"] = datetime.datetime.now()


def _format_interval(seconds):
    seconds = int(round(seconds))
    minutes, s = divmod(seconds, 60)
    hours, minutes = divmod(minutes, 60)
    return "{:02d}:{:02d}:{:02d}".format(hours, minutes, s)


def _listen():
    """Read raw input events and tally keystrokes in the current session."""
    global _session
    try:
        from evdev import InputDevice, ecodes, list_devices
    except ImportError as exc:
        _logger.error("Plugin requires python-evdev: %s", exc)
        return

    devices = {}
    while not _stop_event.is_set():
        try:
            for path in list_devices():
                if path in devices:
                    continue
                try:
                    dev = InputDevice(path)
                    caps = dev.capabilities(verbose=False)
                    if ecodes.EV_KEY in caps and _is_keyboard(caps):
                        devices[path] = dev
                except Exception:
                    pass
        except Exception:
            pass

        for path in list(devices.keys()):
            dev = devices[path]
            try:
                for event in dev.read():
                    if event.type == ecodes.EV_KEY and event.value == 1:
                        if _running:
                            _session["keys"] += 1
                        else:
                            _session["total_keys"] += 1
            except (OSError, PermissionError):
                try:
                    dev.close()
                except Exception:
                    pass
                devices.pop(path, None)
            except Exception:
                pass

    for dev in devices.values():
        try:
            dev.close()
        except Exception:
            pass


def _is_keyboard(caps):
    """True if the device has letter keys (avoid mice/joysticks)."""
    keys = caps.get(1, ())
    return any(ord("a") <= k <= ord("z") for k in keys)