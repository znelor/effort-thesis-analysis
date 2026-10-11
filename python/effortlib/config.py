"""Configuration. Data folder precedence: `dir` argument > env EFFORT_DATA_DIR > config.yml > default 'data'.
Relative paths resolve against the repository root (parent of python/), never the working directory."""
import os, re, glob, sys
from pathlib import Path

DEFAULTS = dict(data_dir='data', tables_subdir='thesis_data_main/31-participants-2026-09-06/tables',
                export_subdir='thesis_data_main/vps-export-2026-09-28',
                uploads_glob='thesis_data_uploads*/upload-*.json.gz', cache_dir='cache')

def repo_root() -> Path:
    if os.environ.get('EFFORT_REPO'): return Path(os.environ['EFFORT_REPO']).resolve()
    return Path(__file__).resolve().parents[2]

def _read_yml(f: Path) -> dict:
    out = {}
    if f.exists():
        for line in f.read_text(encoding='utf-8').splitlines():
            line = re.sub(r'\s+#.*$', '', line)
            m = re.match(r'^([A-Za-z_]+)\s*:\s*(.*)$', line)
            if m: out[m.group(1)] = m.group(2).strip().strip('"')
    return out

def config() -> dict:
    cfg = dict(DEFAULTS); cfg.update(_read_yml(repo_root() / 'config.yml'))
    for k in cfg:
        if os.environ.get('EFFORT_' + k.upper()): cfg[k] = os.environ['EFFORT_' + k.upper()]
    return cfg

def _abs(p) -> Path:
    p = Path(p).expanduser(); return p if p.is_absolute() else repo_root() / p

def data_dir(dir=None) -> Path:
    d = _abs(dir or config()['data_dir'])
    if not d.is_dir():
        raise FileNotFoundError(f'Data folder not found: {d}. Copy the study data into <repo>/data/ (layout: data/README.md), '
                                'or set EFFORT_DATA_DIR, config.yml, or the dir argument.')
    return d.resolve()

def _sub(key, dir=None) -> Path:
    p = data_dir(dir) / config()[key]
    if not p.is_dir(): raise FileNotFoundError(f'{p} not found - see data/README.md for the expected layout.')
    return p

def tables_dir(dir=None) -> Path: return _sub('tables_subdir', dir)
def export_dir(dir=None) -> Path: return _sub('export_subdir', dir)

def upload_files(dir=None) -> dict:
    fs = glob.glob(str(data_dir(dir) / config()['uploads_glob']))
    if not fs: raise FileNotFoundError(f"No raw uploads matching {config()['uploads_glob']} in {data_dir(dir)}")
    return {int(re.search(r'upload-0*(\d+)\.json\.gz$', f).group(1)): f for f in fs}

def out_dir(script=None, sub=None) -> Path:
    """<folder of the running script>/out[/sub], created if needed."""
    base = Path(script or sys.argv[0]).resolve().parent / 'out'
    d = base / sub if sub else base; d.mkdir(parents=True, exist_ok=True); return d

def fig_dir(script=None, sub=None) -> Path:
    """<repo>/output/<same path as below analyses/>[/sub] for figures (tracked in git), created if needed."""
    here = Path(script or sys.argv[0]).resolve().parent; root = Path(repo_root()).resolve()
    try: rel = here.relative_to(root / 'analyses')
    except ValueError: rel = Path(here.name)
    d = root / 'output' / rel
    if sub: d = d / sub
    d.mkdir(parents=True, exist_ok=True); return d
