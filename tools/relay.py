#!/usr/bin/env python3
"""The co-op relay (docs/COOP.md): passes each line a player sends on to every other player.

usage: python3 tools/relay.py [--port 7777] [--selftest]

Players connect over plain TCP (the desktop game: one line of text per message) or a WebSocket (the browser: one text
message per line) on the same port. Each gets "welcome <n>" (its player number, from 1, in the order they joined) and
the others get "join <n>"; when a player leaves, the others get "leave <n>". Standard library only. It never looks into
the lines: the games run the same simulation and only swap their commands (lockstep).
"""
import argparse
import asyncio
import base64
import hashlib
import struct

GUID = b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


class Player:
    def __init__(self, number, reader, writer, websocket):
        self.number, self.reader, self.writer, self.websocket = number, reader, writer, websocket

    async def send(self, line):
        data = line.encode()
        if self.websocket:  # one unmasked text frame
            n = len(data)
            head = bytes([0x81, n]) if n < 126 else bytes([0x81, 126]) + struct.pack(">H", n) if n < 65536 \
                else bytes([0x81, 127]) + struct.pack(">Q", n)
            self.writer.write(head + data)
        else:
            self.writer.write(data + b"\n")
        await self.writer.drain()

    async def lines(self):
        if not self.websocket:
            while True:
                line = await self.reader.readline()
                if not line:
                    return
                yield line.decode(errors="replace").rstrip("\r\n")
        while True:
            head = await self.reader.readexactly(2)
            opcode, n = head[0] & 0x0F, head[1] & 0x7F
            if n == 126:
                n = struct.unpack(">H", await self.reader.readexactly(2))[0]
            elif n == 127:
                n = struct.unpack(">Q", await self.reader.readexactly(8))[0]
            mask = await self.reader.readexactly(4) if head[1] & 0x80 else b"\0\0\0\0"
            payload = bytes(b ^ mask[i % 4] for i, b in enumerate(await self.reader.readexactly(n)))
            if opcode == 8:  # close
                return
            if opcode == 1:
                yield payload.decode(errors="replace")


class Relay:
    def __init__(self):
        self.players, self.next = [], 1

    async def handle(self, reader, writer):
        first = await reader.readline()
        websocket = first.startswith(b"GET ")
        if websocket:  # the HTTP upgrade
            key = None
            while True:
                header = await reader.readline()
                if header in (b"\r\n", b"\n", b""):
                    break
                name, _, value = header.decode(errors="replace").partition(":")
                if name.strip().lower() == "sec-websocket-key":
                    key = value.strip().encode()
            if not key:
                writer.close()
                return
            accept = base64.b64encode(hashlib.sha1(key + GUID).digest()).decode()
            writer.write(("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                          "Sec-WebSocket-Accept: " + accept + "\r\n\r\n").encode())
            await writer.drain()
        player = Player(self.next, reader, writer, websocket)
        self.next += 1
        others = list(self.players)
        self.players.append(player)
        await player.send("welcome %d" % player.number)
        for p in others:
            await p.send("join %d" % player.number)
            await player.send("join %d" % p.number)
        try:
            if not websocket and first.strip():  # (a TCP player's first line was a message already)
                await self.broadcast(player, first.decode(errors="replace").rstrip("\r\n"))
            async for line in player.lines():
                await self.broadcast(player, line)
        except (asyncio.IncompleteReadError, ConnectionError):
            pass
        finally:
            self.players.remove(player)
            for p in self.players:
                await p.send("leave %d" % player.number)
            writer.close()

    async def broadcast(self, sender, line):
        for p in list(self.players):
            if p is not sender:
                try:
                    await p.send(line)
                except ConnectionError:
                    pass


async def selftest():
    relay = Relay()
    server = await asyncio.start_server(relay.handle, "127.0.0.1", 0)
    port = server.sockets[0].getsockname()[1]
    r1, w1 = await asyncio.open_connection("127.0.0.1", port)  # a desktop player (TCP lines)
    w1.write(b"\n")  # (an empty first line: nothing to pass on)
    assert (await r1.readline()) == b"welcome 1\n"
    r2, w2 = await asyncio.open_connection("127.0.0.1", port)  # a browser player (WebSocket)
    key = base64.b64encode(b"0123456789abcdef").decode()
    w2.write(("GET / HTTP/1.1\r\nHost: x\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: %s\r\n"
              "Sec-WebSocket-Version: 13\r\n\r\n" % key).encode())
    status = await r2.readline()
    assert status.startswith(b"HTTP/1.1 101"), status
    while (await r2.readline()) not in (b"\r\n", b""):
        pass

    async def frame():
        head = await r2.readexactly(2)
        return (await r2.readexactly(head[1] & 0x7F)).decode()

    assert await frame() == "welcome 2"
    assert await frame() == "join 1"
    assert (await r1.readline()) == b"join 2\n"
    w1.write(b"t 5 1 hello\n")  # TCP -> WebSocket
    assert await frame() == "t 5 1 hello"
    data, mask = b"t 5 2 there", b"\x01\x02\x03\x04"  # WebSocket (masked, as browsers send) -> TCP
    w2.write(bytes([0x81, 0x80 | len(data)]) + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))
    assert (await r1.readline()) == b"t 5 2 there\n"
    w2.write(bytes([0x88, 0x80]) + mask)  # the browser leaves
    assert (await r1.readline()) == b"leave 2\n"
    w1.close()
    server.close()
    await server.wait_closed()
    print("relay selftest passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--port", type=int, default=7777)
    parser.add_argument("--selftest", action="store_true")
    args = parser.parse_args()
    if args.selftest:
        asyncio.run(selftest())
        return

    async def serve():
        server = await asyncio.start_server(Relay().handle, "0.0.0.0", args.port)
        print("relay on port %d" % args.port)
        async with server:
            await server.serve_forever()

    asyncio.run(serve())


if __name__ == "__main__":
    main()
