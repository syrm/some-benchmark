#!/usr/bin/env python3
"""Share of the CPU time of a program spent in libraries not written in its language.

    foreign.py LABEL PERF_DATA EXE     prints one JSON object (used by bench.sh foreign)
    foreign.py merge FILE              writes the objects of standard input into FILE, and a summary

The samples of `perf record` (all threads and child processes) are attributed by the code they
hit (self time: a library that calls back into the program does not get the time of the call):
  - lang: the program and the runtime of its language (JVM and its JIT code, CLR, CPython
    interpreter, Go runtime...), counted as the language;
  - foreign: a library written in another language, dynamic (libc, libgmp, libzstd...) or linked
    statically into the program (recognized by its symbols: ZSTD_*, __gmpz_*, pcre2_*, mi_*...);
  - kernel: system calls, page faults and the launchers of the harness (timeout, taskset, mise):
    neither the language nor a library;
  - unknown: user code that perf cannot name (no symbol): shown apart, as a margin of error. In a
    program without symbols (stripped), the unnamed code counts as the language when the binary
    holds none of the fingerprints of the C libraries above (their error messages).
foreign is a percentage of all the samples. The C libraries are not foreign to a C program.
"""
import json
import re
import subprocess
import sys

# Runtimes, counted as their language (dso name prefixes; JIT code has its own names).
RUNTIME = {
    'java': ('libjvm', 'libjava', 'libjimage', 'libnio', 'libnet', 'libverify', 'libmanagement',
             'libjsvml', '[JIT]', 'perf-', 'jitted-'),
    'csharp': ('libcoreclr', 'libclrjit', 'libSystem.', 'libhostfxr', 'libhostpolicy', 'dotnet',
               'memfd:doublemapper', 'perf-', 'jitted-'),
    'python': ('libpython', 'python3', 'python'),
}
# Languages whose JIT code perf sees as [unknown] user code.
JIT = {'java', 'csharp'}
# Symbols of C libraries linked statically into programs of other languages.
STATIC_FOREIGN = [
    ('libzstd', re.compile(r'^(ZSTD|ZSTDMT|HUF|FSE|HIST|POOL|ZDICT|COVER|ERR)_')),
    ('libgmp', re.compile(r'^(__gmp|__mpn|__mpz|__mpq|mpn_|mpz_)')),
    ('mpfr', re.compile(r'^mpfr_')),
    ('pcre2', re.compile(r'^_?pcre2_')),
    ('mimalloc', re.compile(r'^_?mi_')),
]
# Text that a C library linked statically leaves in a binary, found even without symbols.
FINGERPRINTS = {
    'libzstd': (b'Corrupted block detected', b'Restored data doesn', b'Frame requires too much memory'),
    'libgmp': (b'gmp: overflow in mpz type', b'GNU MP: Cannot allocate memory'),
    'pcre2': (b'PCRE2', b'pcre2_'),
    'mimalloc': (b'mimalloc',),
}
# Launchers of the harness, counted with the kernel.
HARNESS = ('timeout', 'taskset', 'mise')
# Libraries in C++ (foreign to C as well).
CXX = ('libstdc++', 'libc++')

LINE = re.compile(r'^\s*([\d.]+)%\s+(.*?)\s+\[([.kgu])\]\s+(.*)$')


def lib_name(dso):
    """libzstd.so.1.6.0 -> libzstd, [JIT] tid 12 -> [JIT]."""
    if dso.startswith('[JIT]'):
        return 'PCRE (code JIT)'   # machine code that PCRE compiles the regexes into (STUDY_JIT_COMPILE)
    base = dso.rsplit('/', 1)[-1]
    return re.sub(r'\.so(\.[\d.]+)?$', '', base.split(' ')[0])


def stripped_clean(path):
    """True when the program at path has no symbols and none of FINGERPRINTS."""
    try:
        nm = subprocess.run(['nm', path], capture_output=True, text=True)
        if 'no symbols' not in nm.stderr:
            return False
        data = open(path, 'rb').read()
    except OSError:
        return False
    return not any(f in data for prints in FINGERPRINTS.values() for f in prints)


def classify(lang, exe, dso, mode, sym, clean=False):
    """(kind, library) of one sample group: kind is lang, foreign, kernel or unknown."""
    if mode == 'k' or dso in ('[kernel.kallsyms]', '[vdso]', '[vsyscall]') or dso in HARNESS:
        return 'kernel', None
    if dso == '[unknown]':
        return ('lang', None) if lang in JIT else ('unknown', None)
    base = dso.rsplit('/', 1)[-1]
    if base.startswith(RUNTIME.get(lang, ())) or (lang == 'csharp' and base.endswith('.dll')):
        return 'lang', None
    if base == exe or base.startswith(exe + ' '):
        for lib, pattern in STATIC_FOREIGN:
            if lang != 'c' and pattern.match(sym):
                return 'foreign', lib
        return ('unknown', None) if sym.startswith('0x') and not clean else ('lang', None)
    if lang == 'c' and not base.startswith(CXX):
        return 'lang', None   # C libraries (libc, libgmp, libpcre2...) are C
    if lang == 'python' and '.cpython-' in base:
        return 'foreign', base.split('.')[0]   # extension module written in C
    return 'foreign', lib_name(dso)


def merge(path):
    shares = {}
    for line in sys.stdin:
        if line.strip():
            shares.update(json.loads(line))
    with open(path, 'w') as f:
        json.dump(dict(sorted(shares.items())), f, indent=1)   # libs stay by decreasing share
    for label, v in sorted(shares.items(), key=lambda kv: -kv[1]['foreign']):
        libs = ', '.join(f'{k} {p} %' for k, p in v['libs'].items())
        print(f"  {label:20} étranger {v['foreign']:5.1f} %  inconnu {v['unknown']:4.1f} %"
              f"  noyau {v['kernel']:4.1f} %  {libs}", file=sys.stderr)


def main():
    if sys.argv[1] == 'merge':
        return merge(sys.argv[2])
    label, data, path = sys.argv[1:4]
    exe = path.rsplit('/', 1)[-1]
    lang = label.split('-')[0]
    clean = stripped_clean(path)
    out = subprocess.run(['perf', 'report', '-i', data, '--stdio', '-q', '--no-children',
                          '--sort', 'dso,sym', '--percent-limit', '0'],
                         capture_output=True, text=True, check=True).stdout
    shares = {'lang': 0.0, 'foreign': 0.0, 'kernel': 0.0, 'unknown': 0.0}
    libs = {}
    for line in out.splitlines():
        m = LINE.match(line)
        if not m:
            continue
        pct, dso, mode, sym = float(m.group(1)), m.group(2).strip(), m.group(3), m.group(4).strip()
        kind, lib = classify(lang, exe, dso, mode, sym, clean)
        shares[kind] += pct
        if lib:
            libs[lib] = libs.get(lib, 0.0) + pct
    result = {k: round(v, 1) for k, v in shares.items()}
    result['stripped'] = clean
    result['libs'] = {k: round(v, 1) for k, v in sorted(libs.items(), key=lambda kv: -kv[1]) if v >= 0.1}
    print(json.dumps({label: result}))


if __name__ == '__main__':
    main()
