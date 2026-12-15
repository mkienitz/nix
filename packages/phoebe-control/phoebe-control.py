"""Wake Phoebe, inspect its boot stage, start an OS, or power off NixOS."""

from __future__ import annotations

import argparse
import errno
import os
import socket
import struct
import subprocess
import sys
import termios
import time
from typing import NamedTuple


# Set by the Nix wrapper from the flake's host registry.
HOST = os.environ["PHOEBE_HOST"]
MAC = os.environ["PHOEBE_MAC"]
WOL_RELAY = os.environ["PHOEBE_WOL_RELAY"]
WOL_BROADCAST = os.environ["PHOEBE_WOL_BROADCAST"]
WINDOWS_NAME = "PHOEBE-WIN"
SSH_OPTIONS = [
    "ssh",
    "-o", "RemoteCommand=none",
    "-o", "ControlPath=none",
    "-o", "ConnectTimeout=10",
    "-o", "ConnectionAttempts=1",
    "-o", "ServerAliveInterval=5",
    "-o", "ServerAliveCountMax=3",
]


class Status(NamedTuple):
    stage: str
    reason: str
    port: int | None = None


def probe_timeout(deadline):
    return max(0, min(2, deadline - time.monotonic()))


def tcp_probe(port, deadline):
    """Return (port open, host replied); a refusal also proves reachability."""
    timeout = probe_timeout(deadline)
    if not timeout:
        return False, False
    try:
        with socket.create_connection((HOST, port), timeout=timeout):
            return True, True
    except OSError as error:
        return False, error.errno == errno.ECONNREFUSED


def skip_dns_name(packet, offset):
    while offset < len(packet):
        size = packet[offset]
        offset += 1
        if size == 0:
            return offset
        if size & 0xC0 == 0xC0 and offset < len(packet):
            return offset + 1
        if size > 63 or offset + size > len(packet):
            break
        offset += size
    raise ValueError("Truncated or invalid NetBIOS name")


def parse_netbios_names(packet, transaction):
    """Read unique workstation names from a NetBIOS node-status response."""
    ident, flags, questions, answers, _, _ = struct.unpack_from("!6H", packet)
    if ident != transaction or not flags & 0x8000 or flags & 0xF:
        return []
    offset = 12
    for _ in range(questions):
        offset = skip_dns_name(packet, offset) + 4
    names = []
    for _ in range(answers):
        offset = skip_dns_name(packet, offset)
        kind, cls, _, length = struct.unpack_from("!HHIH", packet, offset)
        offset += 10
        data = packet[offset:offset + length]
        if len(data) != length:
            raise ValueError("Truncated NetBIOS response")
        offset += length
        if kind != 0x21 or cls != 1 or not data:
            continue
        count = data[0]
        if len(data) < 1 + 18 * count:
            raise ValueError("Truncated NetBIOS name table")
        for index in range(count):
            entry = data[1 + 18 * index:1 + 18 * (index + 1)]
            name_flags = struct.unpack_from("!H", entry, 16)[0]
            if entry[15] == 0 and not name_flags & 0x8000:
                names.append(entry[:15].decode(
                    "ascii", errors="replace").rstrip().upper())
    return names


def netbios_names(deadline):
    # Query the host itself, not cached DNS: Windows may retain its DNS name
    # after rebooting into Linux. NetBIOS requires UDP 137 to be allowed.
    timeout = probe_timeout(deadline)
    if not timeout:
        return []
    transaction = int.from_bytes(os.urandom(2), "big")
    wildcard = b"*" + bytes(15)
    encoded = bytes(
        nibble + 65 for byte in wildcard for nibble in (byte >> 4, byte & 15))
    query = struct.pack("!6H", transaction, 0, 1, 0, 0, 0)
    query += b"\x20" + encoded + b"\x00" + struct.pack("!HH", 0x21, 1)
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as connection:
            connection.settimeout(timeout)
            connection.connect((HOST, 137))
            connection.send(query)
            return parse_netbios_names(connection.recv(4096), transaction)
    except (OSError, ValueError, struct.error):
        return []


def detect_status(deadline=None):
    if deadline is None:
        deadline = time.monotonic() + 8
    reachable = False
    for port, stage in [(22, "fully unlocked"), (4, "initrd stage")]:
        opened, replied = tcp_probe(port, deadline)
        reachable |= replied
        if opened:
            return Status(stage, f"SSH port {port} is open", port)

    names = netbios_names(deadline)
    if WINDOWS_NAME in names:
        return Status(
            "already in windows", f"live NetBIOS hostname is {WINDOWS_NAME}"
        )
    opened, replied = tcp_probe(445, deadline)
    if opened:
        return Status(
            "already in windows",
            "best guess: SMB port 445 is open, Linux SSH is unavailable",
        )
    if reachable or replied or names:
        return Status(
            "online, stage unknown",
            "host responds, but no Linux SSH or Windows service "
            "was identified",
        )
    return Status(
        "offline",
        "best guess: no replies; booting or filtered traffic "
        "can look the same",
    )


def run_ssh(arguments, action, *, interactive=False, timeout=60):
    command = [SSH_OPTIONS[0], "-t" if interactive else "-T",
               *SSH_OPTIONS[1:], *arguments]
    terminal = None
    if interactive and sys.stdin.isatty():
        terminal = (sys.stdin.fileno(), termios.tcgetattr(sys.stdin.fileno()))
    try:
        return subprocess.run(command, timeout=timeout, check=False).returncode
    except subprocess.TimeoutExpired:
        print(f"{action} timed out after {timeout} seconds.", file=sys.stderr)
        return 124
    finally:
        # A timeout kills SSH before it can restore the local terminal itself.
        if terminal is not None:
            termios.tcsetattr(terminal[0], termios.TCSADRAIN, terminal[1])


def wake():
    print(f"Sending Wake-on-LAN via {WOL_RELAY}...", flush=True)
    return run_ssh([
        WOL_RELAY, "wakeonlan", "-i", WOL_BROADCAST, "-p", "9", MAC,
    ], "Wake-on-LAN")


def poweroff():
    status = detect_status()
    if status.stage == "already in windows":
        print("Phoebe is running Windows 11; nothing to do.")
        return 0
    if status.stage == "offline":
        print("Phoebe appears to be off; nothing to do.")
        return 0
    if status.stage not in ("initrd stage", "fully unlocked"):
        print(
            "Phoebe responds, but its OS is unknown; "
            "no poweroff command was sent.", file=sys.stderr,
        )
        return 1

    print(f"Requesting poweroff from NixOS ({status.stage})...", flush=True)
    result = run_ssh(
        ["-p", str(status.port), "phoebe", "systemctl", "poweroff"],
        "Poweroff request",
    )
    if result:
        print(
            f"SSH failed or disconnected (exit {result}). "
            "Phoebe may already be shutting down; "
            "the poweroff request was not retried.", file=sys.stderr,
        )
    else:
        print("NixOS poweroff requested.")
    return result


def switch_to_windows(status):
    print(
        f"Phoebe is in {status.stage}; requesting Windows boot...", flush=True)
    result = run_ssh(["-p", str(status.port), "phoebe",
                     "switch-to-windows"], "Windows boot request")
    if result:
        print(
            f"SSH failed or disconnected (exit {result}). "
            "Phoebe may already be rebooting; "
            "the switch was not retried.", file=sys.stderr,
        )
    else:
        print(
            "Windows reboot requested. "
            "Windows may take a while to finish starting."
        )
    return result


def unlock_linux(boot_timeout, unlock_timeout):
    if not sys.stdin.isatty():
        print(
            "Run 'phoebe-control start linux' in a terminal "
            "to enter the LUKS passphrase.", file=sys.stderr,
        )
        return 2
    print("Phoebe is in initrd; opening the LUKS unlock prompt...", flush=True)
    # Match phoebe-unlock: root SSH on port 4 with a TTY for password entry.
    # Watch also catches later prompts and passphrase retries.
    result = run_ssh(
        ["-p", "4", "phoebe", "systemd-tty-ask-password-agent", "--watch"],
        "LUKS unlock", interactive=True, timeout=unlock_timeout,
    )
    if result not in (0, 255):
        print(
            f"LUKS unlock failed (exit {result}); no retry was attempted.",
            file=sys.stderr,
        )
        return result

    # Switching root can close initrd SSH before it reports a successful exit.
    # A disconnect alone is not proof that the disk was successfully unlocked.
    print(
        f"Waiting up to {boot_timeout} seconds for unlocked NixOS SSH...",
        flush=True,
    )
    deadline = time.monotonic() + boot_timeout
    while time.monotonic() < deadline:
        opened, _ = tcp_probe(22, deadline)
        if opened:
            print("Phoebe is fully unlocked.")
            return 0
        time.sleep(max(0, min(3, deadline - time.monotonic())))
    print(
        "Timed out waiting for unlocked NixOS SSH; unlock was not confirmed.",
        file=sys.stderr,
    )
    return result or 1


def positive_timeout(name, default):
    try:
        value = int(os.environ.get(name, str(default)))
        if value <= 0:
            raise ValueError
        return value
    except ValueError:
        raise ValueError(
            f"{name} must be a positive number of seconds.") from None


def start(target):
    try:
        boot_timeout = positive_timeout("PHOEBE_BOOT_TIMEOUT", 180)
        unlock_timeout = positive_timeout(
            "PHOEBE_UNLOCK_TIMEOUT", 300) if target == "linux" else None
    except ValueError as error:
        print(error, file=sys.stderr)
        return 2

    def handle_ready(status):
        if status.stage == "already in windows" or (
            target == "linux" and status.stage == "fully unlocked"
        ):
            print(f"{status.stage} ({status.reason}); nothing to do.")
            return 0
        if status.port:
            if target == "windows":
                return switch_to_windows(status)
            return unlock_linux(boot_timeout, unlock_timeout)
        return None

    status = detect_status()
    result = handle_ready(status)
    if result is not None:
        return result
    if status.stage == "offline":
        result = wake()
        if result:
            print("Wake-on-LAN failed; no further action was attempted.",
                  file=sys.stderr)
            return result

    print(
        f"Waiting up to {boot_timeout} seconds "
        "to identify Phoebe's boot stage...",
        flush=True,
    )
    deadline = time.monotonic() + boot_timeout
    while time.monotonic() < deadline:
        status = detect_status(deadline)
        result = handle_ready(status)
        if result is not None:
            return result
        time.sleep(max(0, min(3, deadline - time.monotonic())))
    print(
        f"Timed out identifying Phoebe's boot stage: "
        f"{status.stage} ({status.reason}). "
        "No unlock or boot switch was attempted.", file=sys.stderr,
    )
    return 1


def main():
    parser = argparse.ArgumentParser(
        prog="phoebe-control", description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("wake", help="send Wake-on-LAN via Iapetus")
    commands.add_parser(
        "poweroff", help="power off NixOS in initrd or normal boot")
    commands.add_parser("status", help="inspect the boot stage")
    start_parser = commands.add_parser(
        "start", help="wake and start Linux or Windows")
    start_parser.add_argument("target", choices=["windows", "linux"])
    args = parser.parse_args()
    if args.command == "wake":
        return wake()
    if args.command == "poweroff":
        return poweroff()
    if args.command == "start":
        return start(args.target)
    status = detect_status()
    label = {
        "fully unlocked": "NixOS: fully unlocked",
        "initrd stage": "NixOS: initrd stage",
        "already in windows": "Windows 11: already running",
        "online, stage unknown": "Online: OS unknown (NixOS or Windows 11)",
        "offline": "Offline: neither NixOS nor Windows 11 detected",
    }[status.stage]
    if status.stage in ("fully unlocked", "initrd stage"):
        print(label)
    else:
        print(f"{label} ({status.reason})")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
