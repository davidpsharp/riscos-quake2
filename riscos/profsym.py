#!/usr/bin/env python3
# RISC OS port, copyright David Sharp 2026, GPL 2 (from riscos-quake3)
"""Turns the RISC OS sampling profiler's pcs (a hex pc and lr a line) into a
flat profile, using `nm -n` output of the unstripped ELF.
    riscos/profsym.py build/syms.txt build/prof.txt [top]
Lines "mark <tag> <ms>" are Q2Prof_Mark() calls: they're listed with their times, and
PROF_FROM=<tag> / PROF_TO=<tag> keep only the samples between two marks (in each run)."""
import bisect, collections, os, sys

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
# optional: SOMStatus libraries output and nm -D of each library ("== soname" headers),
# to name samples in shared libraries (riscos/prof.sh)
libs = []
if len(sys.argv) > 5:
    import re
    for line in open(sys.argv[4]):
        m = re.match(r'\s*\d+\s+0x([0-9A-F]+)\s+0x([0-9A-F]+)\s+\S+\s+\S+\s+(\S+)', line)
        if m:
            libs.append((int(m.group(1), 16), int(m.group(2), 16), m.group(3)))
    libsyms, cur = {}, None
    for line in open(sys.argv[5]):
        if line.startswith('== '):
            cur = line[3:].strip(); libsyms[cur] = []
        elif cur:
            p = line.split()
            if len(p) == 3:
                libsyms[cur].append((int(p[0], 16), p[2]))
def libname(a):
    for lo, hi, n in libs:
        if lo <= a < hi:
            short = n.split(':')[-1].replace('/', '.')
            ss = libsyms.get(short, [])
            j = bisect.bisect_right([x for x, _ in ss], a - lo) - 1
            return f'[{short}] ' + (ss[j][1] + '+' if j >= 0 else '?')
    return None
def name(a):
    i = bisect.bisect_right(addrs, a) - 1
    if i >= 0 and a < 0x2000000:
        return syms[i][1]
    return libname(a) or '(outside the program: OS/modules)'
def samples():
    """the sample lines (split), only those between PROF_FROM and PROF_TO"""
    lo, hi = os.environ.get('PROF_FROM'), os.environ.get('PROF_TO')
    on = lo is None
    for line in open(sys.argv[2]):
        f = line.split()
        if f and f[0] == 'mark':
            if f[1] == lo: on = True
            elif f[1] == hi: on = False
            continue
        if on and f:
            yield f
marks, t0 = [], None
for line in open(sys.argv[2]):
    f = line.split()
    if f and f[0] == 'mark':
        if f[1] == 'start' or t0 is None: t0 = int(f[2]); marks.append([])
        marks[-1].append(f'{f[1]} {(int(f[2]) - t0) / 1000:.2f}')
for i, m in enumerate(marks):
    print(f'run {i + 1} marks (s):', ', '.join(m))
for f in samples():
    pc = int(f[0], 16)
    n = name(pc)
    if len(f) > 1 and 'yield' in n and name(int(f[1], 16)) == 'pthread_join':
        continue  # the main thread waiting at exit, sampled in a tight loop
    counts[n] += 1
    total += 1
    # samples in a leaf that yields: count who called it (lr), as the leaf tells nothing
    if len(f) > 1 and ('yield' in n or 'outside' in n or n in ('_kernel_swi', 'swi_call') or n.startswith('[')):
        callers[name(int(f[1], 16)) + ' -> ' + n] += 1
top = int(sys.argv[3]) if len(sys.argv) > 3 else 40
print(f'{total} samples')
for nm, n in counts.most_common(top):
    print(f'{100.0 * n / total:6.2f}%  {n:6d}  {nm}')
if callers:
    print('callers (lr) of yields, SWIs, OS and library calls:')
    for name_, n in callers.most_common(15):
        print(f'{100.0 * n / total:6.2f}%  {n:6d}  {name_}')
if libs:
    per = collections.Counter()
    for f in samples():
        pc = int(f[0], 16)
        n = name(pc)
        if len(f) > 1 and 'yield' in n and name(int(f[1], 16)) == 'pthread_join':
            continue
        per[n.split(']')[0] + ']' if n.startswith('[') else ('program' if pc < 0x2000000 else 'OS/modules')] += 1
    print('by library:')
    for n, c in per.most_common():
        print(f'{100.0 * c / total:6.2f}%  {c:6d}  {n}')
