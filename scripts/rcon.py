#!/usr/bin/env python3
"""عميل RCON بسيط (بدون مكتبات خارجية) — للتحدث مع سيرفر Minecraft.

الاستخدام:
    rcon.py <host> <port> <password> <command> [command2 ...]
"""
import socket
import struct
import sys


class Rcon:
    def __init__(self, host: str, port: int, password: str, timeout: float = 5.0):
        self.sock = socket.create_connection((host, port), timeout=timeout)
        self.req_id = 0
        self._send(3, password)
        rid, _ = self._recv()
        if rid == -1:
            raise RuntimeError("كلمة مرور RCON خاطئة")
        self.req_id = 1

    def _send(self, ptype: int, body: str):
        payload = struct.pack("<ii", self.req_id, ptype) + body.encode("utf-8") + b"\x00\x00"
        self.sock.sendall(struct.pack("<i", len(payload)) + payload)
        self.req_id += 1

    def _recv(self):
        raw_len = self._read_exact(4)
        (length,) = struct.unpack("<i", raw_len)
        data = self._read_exact(length)
        rid, _ptype = struct.unpack("<ii", data[:8])
        body = data[8:-2].decode("utf-8", "replace")
        return rid, body

    def _read_exact(self, n: int) -> bytes:
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise ConnectionError("انقطع الاتصال بـ RCON")
            buf += chunk
        return buf

    def command(self, cmd: str) -> str:
        self._send(2, cmd)
        _rid, body = self._recv()
        return body

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass


def main() -> int:
    if len(sys.argv) < 5:
        print(__doc__)
        return 2
    host, port, password = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    commands = sys.argv[4:]
    try:
        rcon = Rcon(host, port, password)
    except Exception as exc:  # noqa: BLE001
        print(f"RCON error: {exc}", file=sys.stderr)
        return 1
    try:
        for cmd in commands:
            print(rcon.command(cmd), end="")
    finally:
        rcon.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
