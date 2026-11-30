"""OpenSSH askpass adapter for Pinentry's Assuan protocol.

GUI first; use the controlling terminal only when the GUI is unavailable.
Cancellation/denial must never trigger fallback or produce successful output.
"""

import os
import re
import signal
import subprocess
import sys
import termios
from contextlib import contextmanager, suppress
from urllib.parse import unquote_to_bytes


PINENTRY = "/opt/homebrew/bin/pinentry-mac"
# libgpg-error codes, without the error-source bits.
DENIED = {99, 114, 198}  # Canceled, Not confirmed, Fully canceled


class Unavailable(Exception):
    pass


class Denied(Exception):
    pass


def escape(value):
    return (
        value.replace(b"%", b"%25")
        .replace(b"\r", b"%0D")
        .replace(b"\n", b"%0A")
    )


def response(stream):
    """Read one transaction, retaining only data records, never status text."""
    data = bytearray()
    while True:
        line = stream.readline(65537)
        if not line.endswith(b"\n") or len(line) > 65536:
            raise Unavailable("incomplete Pinentry response")
        line = line.rstrip(b"\r\n")
        if line == b"OK" or line.startswith(b"OK "):
            return bytes(data)
        if line.startswith(b"ERR "):
            try:
                code = int(line.split()[1]) & 0xFFFF
            except (ValueError, IndexError):
                raise Unavailable("invalid Pinentry error") from None
            if code in DENIED:
                raise Denied()
            # Do not log the raw reply: it may contain sensitive data.
            raise Unavailable("Pinentry returned error %d" % code)
        if line == b"D" or line.startswith(b"D "):
            part = line[2:]
            if re.search(rb"%(?![0-9A-Fa-f]{2})", part):
                raise Unavailable("invalid Pinentry escaping")
            data.extend(unquote_to_bytes(part))
            if len(data) > 65536:
                raise Unavailable("oversized Pinentry response")
        elif line and not line.startswith((b"S ", b"#")):
            raise Unavailable("unexpected Pinentry response")


@contextmanager
def pinentry_process():
    try:
        process = subprocess.Popen(
            [PINENTRY], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            # Raw diagnostics could contain prompt/response data.
            stderr=subprocess.DEVNULL,
        )
    except OSError:
        raise Unavailable("pinentry-mac could not be started") from None
    try:
        yield process
    finally:
        with suppress(OSError):
            process.stdin.close()
        try:
            process.wait(timeout=1)
        except subprocess.TimeoutExpired:
            process.terminate()
            try:
                process.wait(timeout=1)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
        process.stdout.close()


def gui_prompt(prompt, confirm):
    try:
        with pinentry_process() as process:
            response(process.stdout)  # Greeting

            def command(value):
                process.stdin.write(value + b"\n")
                process.stdin.flush()
                return response(process.stdout)

            command(b"SETTITLE SSH authentication")
            command(b"SETDESC " + escape(prompt))
            if confirm:
                command(b"SETOK Allow")
                command(b"SETCANCEL Deny")
                command(b"CONFIRM")
                result = b"yes"
            else:
                fingerprint = re.search(
                    rb"\bSHA256:([A-Za-z0-9+/]+={0,2})", prompt)
                if fingerprint:
                    command(b"OPTION allow-external-password-cache")
                    # s/ selects SSH caching. pinentry-mac deliberately skips
                    # keychain lookup and storage for u/ (symmetric secrets).
                    command(b"SETKEYINFO s/ssh/SHA256:" + fingerprint[1])
                command(b"SETPROMPT PIN or passphrase:")
                result = command(b"GETPIN")
            command(b"BYE")
            if process.wait(timeout=1) != 0:
                raise Unavailable("pinentry-mac exited unsuccessfully")
            return result
    except (OSError, subprocess.TimeoutExpired):
        raise Unavailable("pinentry-mac stopped responding") from None


def terminal_prompt(prompt, confirm):
    # The launchd agent has no controlling terminal. Never read its stdin or
    # guess the client's terminal; a direct ssh invocation can use /dev/tty.
    try:
        terminal = open("/dev/tty", "r+b", buffering=0)
    except OSError:
        raise Unavailable(
            "GUI unavailable and no controlling terminal; retry interactively "
            "with SSH_ASKPASS_REQUIRE=never ssh -o IdentityAgent=none HOST"
        ) from None
    with terminal:
        terminal.write(b"ssh-askpass: GUI unavailable; using terminal.\n")
        previous = termios.tcgetattr(terminal.fileno())
        try:
            if not confirm:
                hidden = previous.copy()
                hidden[3] &= ~(termios.ECHO | termios.ECHONL)
                termios.tcsetattr(terminal.fileno(), termios.TCSAFLUSH, hidden)
            terminal.write(prompt + (b" [yes/no]: " if confirm else b" "))
            value = terminal.readline()
        finally:
            termios.tcsetattr(terminal.fileno(), termios.TCSANOW, previous)
            if not confirm:
                terminal.write(b"\n")
        if not value.endswith(b"\n"):
            raise Denied()
        value = value[:-1]
        if confirm:
            if value.strip().lower() != b"yes":
                raise Denied()
            return b"yes"
        return value


def interrupted(signum, frame):
    raise KeyboardInterrupt()


def main():
    # Ensure terminal echo is restored if a prompt is interrupted.
    signal.signal(signal.SIGTERM, interrupted)
    signal.signal(signal.SIGHUP, interrupted)
    hint = os.environ.get("SSH_ASKPASS_PROMPT", "")
    if hint == "none":
        # Presence notification only; the hardware still requires touch.
        return 0
    if hint not in ("", "confirm") or len(sys.argv) != 2:
        print("ssh-askpass: unsupported invocation", file=sys.stderr)
        return 1
    try:
        prompt = os.fsencode(sys.argv[1])
        try:
            result = gui_prompt(prompt, hint == "confirm")
        except Unavailable as error:
            print("ssh-askpass: " + str(error), file=sys.stderr)
            result = terminal_prompt(prompt, hint == "confirm")
        # OpenSSH's askpass interface is line-oriented and cannot carry these.
        if any(char in result for char in (b"\0", b"\r", b"\n")):
            raise Unavailable(
                "response contains characters unsupported by SSH")
        sys.stdout.buffer.write(result + b"\n")
        return 0
    except (Denied, KeyboardInterrupt):
        return 1
    except (Unavailable, OSError, termios.error) as error:
        print("ssh-askpass: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
