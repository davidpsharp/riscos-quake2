#!/usr/bin/env python3
# RISC OS port, copyright David Sharp 2026, GPL 2 (from riscos-quake3)
"""Turns the RISC OS sampling profiler's pcs (a hex pc and lr a line) into a
flat profile, using `nm -n` output of the unstripped ELF.
    riscos/profsym.py build/syms.txt build/prof.txt [top]"""
import bisect, collections, sys

syms = []
for line in open(sys.argv[1]):
    parts = line.split(None, 2)
    if len(parts) == 3:
        syms.append((int(parts[0], 16), parts[2].strip()))
syms.sort()
addrs = [a for a, _ in syms]
counts = collections.Counter()
total = 0
callers = collections.Counter()
def name(a):
    i = bisect.bisect_right(addrs, a) - 1
    return syms[i][1] if i >= 0 and a < 0x2000000 else '(outside the program: OS/modules)'
for line in open(sys.argv[2]):
    f = line.split()
    pc = int(f[0], 16)
    n = name(pc)
    if len(f) > 1 and 'yield' in n and name(int(f[1], 16)) == 'pthread_join':
        continue  # the main thread waiting at exit, sampled in a tight loop
    counts[n] += 1
    total += 1
    # samples in a leaf that yields: count who called it (lr), as the leaf tells nothing
    if len(f) > 1 and ('yield' in n or 'outside' in n):
        callers[name(int(f[1], 16)) + ' -> ' + n] += 1
top = int(sys.argv[3]) if len(sys.argv) > 3 else 40
print(f'{total} samples')
for name, n in counts.most_common(top):
    print(f'{100.0 * n / total:6.2f}%  {n:6d}  {name}')
if callers:
    print('callers (lr) of yields and OS calls:')
    for name_, n in callers.most_common(15):
        print(f'{100.0 * n / total:6.2f}%  {n:6d}  {name_}')
