# pinentry that answers gpg-agent's passphrase request from 1Password.
#
# gpg.nix prepends OP, OP_ITEM, KEYGRIPS and FALLBACK to this file.
#
# It speaks just enough of the pinentry Assuan protocol to collect gpg-agent's
# settings and, on GETPIN for one of KEYGRIPS, fetches the password field of
# the 1Password item OP_ITEM. The
# 1Password desktop app gates that behind system authentication (polkit ->
# fprintd), so the passphrase is released by a fingerprint touch.
#
# Anything else -- another key, a retry after a bad passphrase (SETERROR), a
# new-passphrase prompt (SETREPEAT), CONFIRM/MESSAGE dialogs, or `op` failing
# (app not running, auth dismissed, item missing) -- hands the session to the
# real pinentry: it is started, the recorded settings are replayed into it,
# and from then on bytes are spliced through unchanged.

import json
import os
import subprocess
import sys
import threading

stdin = sys.stdin.buffer
stdout = sys.stdout.buffer


def log(msg):
    sys.stderr.write(f"pinentry-1password: {msg}\n")
    sys.stderr.flush()


def send(line):
    stdout.write(line.encode() + b"\n")
    stdout.flush()


def assuan_escape(s):
    return s.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def op_read():
    # `op item get` by name searches every vault, so no vault name is needed
    # (unlike an op:// reference).
    try:
        r = subprocess.run(
            [OP, "item", "get", OP_ITEM, "--fields", "label=password",
             "--reveal", "--format", "json"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=120,
        )
    except (OSError, subprocess.TimeoutExpired) as e:
        log(f"op failed: {e}")
        return None
    if r.returncode != 0 or not r.stdout:
        log(f"op exited {r.returncode}: {r.stderr.strip()}")
        return None
    try:
        value = json.loads(r.stdout)["value"]
    except (ValueError, KeyError, TypeError):
        log(f"no password field in 1Password item {OP_ITEM!r}")
        return None
    return value or None


def fallback(replay, current):
    child = subprocess.Popen(
        [FALLBACK, *sys.argv[1:]], stdin=subprocess.PIPE, stdout=subprocess.PIPE
    )

    def await_reply():
        while True:
            line = child.stdout.readline()
            if not line:
                log("fallback pinentry exited early")
                os._exit(1)
            if line.startswith((b"OK", b"ERR")):
                return

    await_reply()  # greeting
    for cmd in replay:
        child.stdin.write(cmd)
        child.stdin.flush()
        await_reply()
    child.stdin.write(current)
    child.stdin.flush()

    # gpg-agent may hang up as soon as it has the reply to BYE, so a broken
    # pipe on either side just means the session is over.
    def pump_out():
        try:
            while chunk := child.stdout.read1(4096):
                stdout.write(chunk)
                stdout.flush()
        except OSError:
            pass
        os._exit(child.wait())

    threading.Thread(target=pump_out, daemon=True).start()
    try:
        while chunk := stdin.read1(4096):
            child.stdin.write(chunk)
            child.stdin.flush()
        child.stdin.close()
    except OSError:
        pass
    os._exit(child.wait())


def main():
    send("OK Pleased to meet you")
    replay = []
    grip = None
    error = repeat = False

    while raw := stdin.readline():
        line = raw.rstrip(b"\r\n").decode("utf-8", "replace")
        cmd, _, arg = line.partition(" ")
        c = cmd.upper()

        if c == "GETPIN":
            if grip in KEYGRIPS and not error and not repeat:
                pin = op_read()
                if pin is not None:
                    send("D " + assuan_escape(pin))
                    send("OK")
                    continue
            fallback(replay, raw)
        elif c in ("CONFIRM", "MESSAGE"):
            fallback(replay, raw)
        elif c == "GETINFO":
            answers = {"pid": str(os.getpid()), "version": "1.0",
                       "flavor": "1password", "ttyinfo": "- - -"}
            if arg in answers:
                send("D " + answers[arg])
                send("OK")
            else:
                send("ERR 83886355 Unknown IPC command")
        elif c == "BYE":
            send("OK closing connection")
            return
        elif c == "RESET":
            replay.clear()
            grip = None
            error = repeat = False
            send("OK")
        elif c in ("", "NOP"):
            if c:
                send("OK")
        else:
            if c == "SETKEYINFO":
                grip = None if arg == "--clear" else arg.split("/", 1)[-1]
            elif c == "SETERROR":
                error = bool(arg)
            elif c == "SETREPEAT":
                repeat = True
            replay.append(raw)
            send("OK")


main()
