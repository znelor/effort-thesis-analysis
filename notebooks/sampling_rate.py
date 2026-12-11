"""Sampling rate of the gripper (thesis Section 2.3.1), from the JSON uploads of the app.

    python sampling_rate.py PATH/TO/UPLOADS [--min-id 344] [--exclude 365 366]

The interval between stored samples comes from the device time stamps, after dropping duplicates (the same running
number twice). The thesis reports the median over all intervals of all runs (12.5 ms, the nominal 80 samples per
second). Per run, the script also gives the median interval, the share of samples lost (gaps in the running number)
and the share of duplicates. Runs are kept as in the main analysis: recorded in study mode, all trials there. Writes
one row per run to sampling_rate.csv next to the data folder (or --out).
"""
import argparse
import gzip
import json
import statistics as st
from pathlib import Path

import pandas as pd


def runs(folder, min_id=None, exclude=()):
    for file in sorted(f for f in Path(folder).rglob('*') if f.name.endswith(('.json', '.json.gz'))):
        opener = gzip.open if file.name.endswith('.gz') else open
        with opener(file, 'rt', encoding='utf-8') as fh:
            up = json.load(fh)
        participants = (up.get('payload') or {}).get('participants') if isinstance(up, dict) else None
        if not isinstance(participants, dict):
            continue
        uid = up['id']
        if (min_id is not None and uid < min_id) or uid in exclude:
            continue
        for person in participants.values():
            for run in person.get('study_runs', []):
                trials = run.get('trials', [])
                if run.get('protocol_mode') == 'study' and trials and len(trials) == run.get('total_trials'):
                    yield uid, trials


def one_run(trials, pooled):
    intervals, expected, got, total, dup = [], 0, 0, 0, 0
    for t in trials:
        samples = t.get('force_samples') or []
        if not samples:
            continue
        total += len(samples)
        first = {}
        for s in samples:
            if s.get('sensor_seq') is not None and s['sensor_seq'] not in first:
                first[s['sensor_seq']] = s.get('sensor_device_time_us')
        dup += len(samples) - len(first)
        seq = sorted(first)
        if len(seq) < 2:
            continue
        expected += seq[-1] - seq[0] + 1; got += len(seq)
        times = [first[q] for q in seq if first[q] is not None]
        intervals += [(b - a) / 1000 for a, b in zip(times, times[1:])]
    pooled += intervals
    if not intervals:
        return None
    median = st.median(intervals)
    return {'interval_median_ms': median, 'rate_hz': 1000 / median, 'loss_pct': 100 * (expected - got) / expected,
            'duplicate_pct': 100 * dup / total, 'n_samples': total}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('folder'); ap.add_argument('--min-id', type=int); ap.add_argument('--exclude', type=int, nargs='*', default=[])
    ap.add_argument('--out')
    a = ap.parse_args()
    pooled = []
    rows = [{'upload_id': uid, **r} for uid, trials in runs(a.folder, a.min_id, set(a.exclude)) if (r := one_run(trials, pooled))]
    if not rows:
        raise SystemExit('No run with force samples found (the tables have no samples; use the JSON uploads).')
    d = pd.DataFrame(rows)
    out = Path(a.out) if a.out else Path(a.folder).resolve().parent / 'sampling_rate.csv'
    d.to_csv(out, index=False)
    print(f'{len(d)} runs. Interval between stored samples, median over all {len(pooled)} intervals: {st.median(pooled):.2f} ms '
          f'({1000 / st.median(pooled):.1f} samples per second).')
    print('Per run:')
    for c in ('interval_median_ms', 'rate_hz', 'loss_pct', 'duplicate_pct'):
        print(f'  {c}: median {d[c].median():.2f} (range {d[c].min():.2f} to {d[c].max():.2f})')
    print(f'Written: {out}')


if __name__ == '__main__':
    main()
