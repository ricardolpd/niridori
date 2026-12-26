#!/usr/bin/env python3
"""answer.py LOG COMMAND...   run COMMAND in a terminal, answer its questions, and save the output in LOG"""
import os
import pty
import re
import sys
import time

QUESTIONS = [(rb"\[Y/n\]\s*$", b"y\n"), (rb"git projects in\?[^\n]*\]\s*$", b"\n"), (rb"Enter a (number|selection)[^\n]*:\s*$", b"\n")]

pid, fd = pty.fork()
if pid == 0:
    os.execvp(sys.argv[2], sys.argv[2:])
tail, last = b"", time.time()
with open(sys.argv[1], "wb") as log:
    while True:
        try:
            data = os.read(fd, 65536)
        except OSError:
            break
        if not data:
            break
        log.write(data)
        tail = (tail + data)[-2000:]
        if time.time() - last > 30:
            print("        still installing", flush=True)
            last = time.time()
        for question, answer in QUESTIONS:
            if re.search(question, re.sub(rb"\x1b\[[0-9;?]*[a-zA-Z]", b"", tail)):
                os.write(fd, answer)
                tail = b""
                break
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
