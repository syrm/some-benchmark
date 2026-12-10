#!/usr/bin/env python3
"""make report: gathers the last `make bench` results (bin/results*-cpuN.json, .size, .slow) of
every algorithm into one self-contained HTML page, report.html: one row per benchmark, one column
per language, each cell the best program of that language, ranked in its row. The data of the
report.html of every git tag is embedded too, so that the page can show the earlier versions."""
import json, pathlib, platform, re, subprocess, sys, time

ROOT = pathlib.Path(__file__).resolve().parent
# Version of the report, shown on the page.
VERSION = '1.1'
CPU = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else ''
OUT = ROOT / (sys.argv[2] if len(sys.argv) > 2 else 'report.html')
SUFFIX = f'-cpu{CPU}' if CPU else ''
LANGS = [('tenor', 'Tenor'), ('c', 'C'), ('rust', 'Rust'), ('zig', 'Zig'), ('nim', 'Nim'),
         ('go', 'Go'), ('java', 'Java'), ('csharp', 'C#'), ('python', 'Python')]
ORDER = ['fannkuchredux', 'nbody', 'mandelbrot', 'fasta', 'knucleotide', 'revcomp', 'binarytrees',
         'pidigits', 'regexredux', 'virtualthreads', 'threadring', 'jsonparse', 'jsonserialize',
         'bignums', 'spectralnorm', 'zstd']


def read(path, default=''):
    return path.read_text().strip() if path.exists() else default


def table_rows(table):
    rows, newest = [], 0
    for algo in ORDER + sorted(p.name for p in ROOT.iterdir() if p.is_dir() and p.name not in ORDER):
        bins = ROOT / algo / 'bin'
        names = ['results-single'] if table == 'single' else ['results-multi', 'results']
        for name in names:
            f = bins / f'{name}{SUFFIX}.json'
            if not f.exists():
                continue
            newest = max(newest, f.stat().st_mtime)
            d = json.loads(f.read_text())
            progs = []
            for r in d['results']:
                s, runs = r['summary'], r['measurements']
                progs.append({'name': r['name'], 'lang': r['name'].split('-')[0],
                              'wall': s['time_wall_clock']['median'], 'cpu': s['time_cpu']['median'],
                              'mem': s['memory_peak_resident']['median'] / 2**20, 'runs': len(runs),
                              'failed': sum(1 for x in runs if x.get('exit_code', 0) != 0)})
            base = bins / f'{name}{SUFFIX}'
            slow = read(base.with_suffix('.slow')).split()
            rows.append({'algo': algo, 'size': read(base.with_suffix('.size')), 'programs': progs,
                         'slow': [{'name': n, 'lang': n.split('-')[0]} for n in slow]})
            break
    return rows, newest


def git(*args):
    """Output of a git command run in ROOT, or None outside a repository or on failure."""
    try:
        r = subprocess.run(['git', '-C', str(ROOT), *args], capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.SubprocessError):
        return None
    return r.stdout if r.returncode == 0 else None


def tagged_reports():
    """The data of report.html at each git tag that has one, most recent tag first."""
    tags = git('tag', '--list', '--sort=-creatordate', '--format=%(refname:short)\t%(creatordate:short)')
    prefix = (git('rev-parse', '--show-prefix') or '').strip()
    out = []
    for line in (tags or '').splitlines():
        tag, _, date = line.partition('\t')
        page = git('show', f'{tag}:{prefix}report.html')
        m = page and re.search(r'<script type="application/json" id="data">(.*?)</script>', page, re.S)
        if not m:
            continue
        try:
            d = json.loads(m.group(1).replace('<\\/', '</'))
        except ValueError:
            continue
        if not isinstance(d, dict) or 'tables' not in d:
            continue
        d.pop('history', None)
        out.append({'tag': tag, 'tagDate': date, 'data': d})
    return out


multi, t1 = table_rows('multi')
single, t2 = table_rows('single')
if not multi and not single:
    sys.exit(f'no results{SUFFIX}.json found: run make bench first')
model = next((l.split(':', 1)[1].strip() for l in open('/proc/cpuinfo') if l.startswith('model name')),
             platform.processor())
data = {'version': VERSION, 'cpu': CPU, 'model': model, 'date': time.strftime('%Y-%m-%d', time.localtime(max(t1, t2))),
        'maxTime': 5, 'langs': LANGS, 'tables': {'multi': multi, 'single': single}}
data['history'] = tagged_reports()
payload = json.dumps(data, separators=(',', ':')).replace('</', '<\\/')
OUT.write_text((ROOT / 'report.template.html').read_text().replace('/*DATA*/null', payload))
print(OUT)
