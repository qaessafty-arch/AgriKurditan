#!/usr/bin/env python3
"""A bad network between two processes on this computer.

net_delay.py LISTEN TARGET [--ms=80] [--jitter=20] [--loss=2]

Passes UDP from 127.0.0.1:LISTEN to 127.0.0.1:TARGET and back, each packet
late by ms +/- jitter each way, and loses some (per cent). For the smokes.
"""
import heapq
import random
import select
import socket
import sys
import time

opts = dict(a[2:].split("=") for a in sys.argv[3:])
MS, JITTER, LOSS = (float(opts.get(k, d)) for k, d in (("ms", 80), ("jitter", 20), ("loss", 2)))
random.seed(1)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", int(sys.argv[1])))
target = ("127.0.0.1", int(sys.argv[2]))
backs, queue, count = {}, [], 0
while True:
    now = time.monotonic()
    while queue and queue[0][0] <= now:
        _, _, sock, data, to = heapq.heappop(queue)
        try:
            sock.sendto(data, to)
        except OSError:
            pass
    wait = max(0.0, queue[0][0] - now) if queue else 1.0
    for sock in select.select([front, *backs.values()], [], [], wait)[0]:
        try:
            data, who = sock.recvfrom(65535)
        except OSError:
            continue
        if sock is front:
            if who not in backs:
                backs[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            out, to = backs[who], target
        else:
            out, to = front, next(k for k, v in backs.items() if v is sock)
        if random.uniform(0, 100) >= LOSS:
            count += 1
            late = max(0.0, MS + random.uniform(-JITTER, JITTER)) / 1000.0
            heapq.heappush(queue, (time.monotonic() + late, count, out, data, to))
