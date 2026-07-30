#!/usr/bin/env python3
"""Toggle Fn/Fx swap on Logitech K380 keyboard via raw HID++.

No dependencies beyond Python stdlib + optional pyudev for auto-discovery.

Usage:
  sudo ./k380-fn-swap.py                  # toggle
  sudo ./k380-fn-swap.py --on             # enable (special functions by default)
  sudo ./k380-fn-swap.py --off            # disable (standard F1-F12)
  sudo ./k380-fn-swap.py --status         # read current state
  sudo ./k380-fn-swap.py --device /dev/hidrawX
"""

import os
import struct
import sys
import time
from select import select

LOGITECH_VID = 0x046D
K380_PID = 0xB342
DEVICE_TIMEOUT = 3.0
NEW_FN_INVERSION = 0x40A2


def find_device():
    try:
        import pyudev
        ctx = pyudev.Context()
        for dev in ctx.list_devices(subsystem="hidraw"):
            hid = dev.find_parent("hid")
            if hid is None:
                continue
            hid_id = hid.get("HID_ID", "")
            if not hid_id:
                continue
            try:
                bus, vid, pid = hid_id.split(":")
                if int(vid, 16) == LOGITECH_VID and int(pid, 16) == K380_PID:
                    return dev.device_node
            except (ValueError, IndexError):
                continue
    except ImportError:
        pass
    return None


def _drain(fd):
    r, _, _ = select([fd], [], [], 0.2)
    while r:
        os.read(fd, 32)
        r, _, _ = select([fd], [], [], 0.05)


def _send_short(fd, feature_idx, function, params=b"", sw_id=0x00):
    request_id = (feature_idx << 8) | function | sw_id
    data = struct.pack("!H", request_id) + params
    msg = struct.pack("!BB5s", 0x10, 0xFF, data)
    os.write(fd, msg)


def _read_reply(fd, expected_rid, timeout=DEVICE_TIMEOUT):
    deadline = time.time() + timeout
    while time.time() < deadline:
        r, _, _ = select([fd], [], [], 0.5)
        if not r:
            continue
        data = os.read(fd, 32)
        while data and len(data) >= 4:
            rep_id = data[0]
            rid_echo = struct.unpack("!H", data[2:4])[0]
            if rep_id in (0x10, 0x11) and rid_echo == expected_rid:
                return rep_id, data[4:]
            if rep_id == 0x10:
                data = data[7:]
            elif rep_id == 0x11:
                data = data[20:]
            else:
                data = b""
    return None, None


def get_feature_index(fd, feature_id):
    _drain(fd)
    _send_short(fd, 0x00, 0x00, struct.pack("!H", feature_id))
    time.sleep(0.5)
    rep_id, payload = _read_reply(fd, 0x0000)
    if rep_id and len(payload) >= 1 and payload[0] != 0:
        return payload[0]
    return None


def set_fn_swap(dev_path, enable):
    for attempt in range(5):
        try:
            fd = os.open(dev_path, os.O_RDWR | os.O_SYNC)
        except PermissionError:
            print("Permission denied. Use sudo.", file=sys.stderr)
            return False
        except OSError:
            time.sleep(1)
            continue

        try:
            idx = get_feature_index(fd, NEW_FN_INVERSION)
            if not idx:
                time.sleep(1)
                continue

            _drain(fd)
            _send_short(fd, idx, 0x00)
            time.sleep(0.5)
            rep_id, payload = _read_reply(fd, (idx << 8) | 0x00)
            if not rep_id or len(payload) < 2:
                time.sleep(1)
                continue

            current = payload[0] & 0x01
            new_val = 1 if enable else 0
            if new_val == current:
                return True  # already in desired state

            _drain(fd)
            _send_short(fd, idx, 0x10, bytes([new_val]))
            time.sleep(1.0)
            rep_id, _ = _read_reply(fd, (idx << 8) | 0x10)
            return rep_id is not None
        finally:
            try:
                os.close(fd)
            except Exception:
                pass
        time.sleep(1)
    return False


def main():
    dev_path = None
    cmd = "toggle"

    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--device" and i + 1 < len(args):
            dev_path = args[i + 1]
            i += 2
        elif args[i] == "--on":
            cmd = "on"
            i += 1
        elif args[i] == "--off":
            cmd = "off"
            i += 1
        elif args[i] == "--status":
            cmd = "status"
            i += 1
        elif args[i] in ("--help", "-h"):
            print(__doc__)
            return
        else:
            print(f"Unknown option: {args[i]}", file=sys.stderr)
            sys.exit(1)

    if not dev_path:
        dev_path = find_device()
        if not dev_path:
            print("K380 not found. Try --device /dev/hidrawX", file=sys.stderr)
            try:
                import pyudev  # noqa: F401
            except ImportError:
                print("  Also missing: python-pyudev (install it, or use --device)", file=sys.stderr)
            sys.exit(1)

    if cmd == "status":
        fd = os.open(dev_path, os.O_RDWR | os.O_SYNC)
        try:
            idx = get_feature_index(fd, NEW_FN_INVERSION)
            if not idx:
                print("NEW_FN_INVERSION not found on this device.", file=sys.stderr)
                sys.exit(1)
            _drain(fd)
            _send_short(fd, idx, 0x00)
            time.sleep(0.5)
            _, payload = _read_reply(fd, (idx << 8) | 0x00)
            if not payload or len(payload) < 2:
                print("Failed to read state.", file=sys.stderr)
                sys.exit(1)
            state = payload[0] & 0x01
            print(f"Fn swap: {'enabled' if state else 'disabled'}")
        finally:
            os.close(fd)
        return

    enable = cmd == "on"
    ok = set_fn_swap(dev_path, enable)
    if not ok:
        print("Failed to set Fn swap.", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
