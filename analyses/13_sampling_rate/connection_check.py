"""Per-trial grip transport diagnostics for one or more runs, to check experimenter notes about connection changes
(e.g. 'switched to Bluetooth mid-run'). There is no explicit connection-type field in the raw uploads, so the check
looks for a change in the sample stream: stored sampling rate, duplicate share (re-sent packets), sequence-number
loss, arrival-interval median/IQR (sensor_received_at), and time gaps between grip trials. Also lists event-log types.
Usage: python connection_check.py <upload_id> [reference upload ids ...]  -> out/connection_check_<id>.csv"""
import sys, pathlib, statistics as st, collections, datetime as dt
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'python'))
import effortlib as E
OUT = E.out_dir(__file__)
ts = lambda s: dt.datetime.fromisoformat(s) if s else None
def per_trial(uid):
    u = E.read_upload(uid); run = list(u['payload']['participants'].values())[0]['study_runs'][0]
    ev = collections.Counter((e.get('event_type') or e.get('type') or e.get('name') or '?') for e in (u['payload'].get('event_log') or []))
    rows = []
    for t in run['trials']:
        fs = t.get('force_samples') or []
        if not fs: continue
        seqs = [s['sensor_seq'] for s in fs if s.get('sensor_seq') is not None]; us = sorted(set(seqs))
        rec = [ts(s.get('sensor_received_at')) for s in fs if s.get('sensor_received_at')]
        iv = [(b - a).total_seconds() * 1000 for a, b in zip(rec, rec[1:])]
        q = st.quantiles(iv, n=4) if len(iv) > 3 else [None] * 3
        rows.append(dict(upload_id=uid, kind=t['trial_kind'], trial_index=t['trial_index'], started_at=t.get('started_at'),
                         rate_stored=st.median([s['sensor_sample_rate_hz'] for s in fs if s.get('sensor_sample_rate_hz')] or [float('nan')]),
                         dup_pct=100 * (len(seqs) - len(us)) / max(len(seqs), 1),
                         loss_pct=100 * ((us[-1] - us[0] + 1) - len(us)) / (us[-1] - us[0] + 1) if len(us) > 1 else None,
                         arr_med_ms=st.median(iv) if iv else None, arr_iqr_ms=(q[2] - q[0]) if q[0] is not None else None,
                         arr_zero_pct=100 * sum(1 for x in iv if x < 1) / len(iv) if iv else None))
    return rows, ev
if __name__ == '__main__':
    import csv
    for uid in [int(a) for a in sys.argv[1:]]:
        rows, ev = per_trial(uid)
        with open(OUT / f'connection_check_{uid}.csv', 'w', newline='') as fh:
            w = csv.DictWriter(fh, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
        print(f'== {uid}: {len(rows)} grip trials; event types: {dict(ev.most_common(12))}')
        n = len(rows); h = n // 2
        for lab, part in (('first half', rows[:h]), ('second half', rows[h:])):
            f = lambda k: round(st.median([r[k] for r in part if r[k] is not None]), 2)
            print(f'  {lab}: rate {f("rate_stored")} Hz, dup {f("dup_pct")}%, loss {f("loss_pct")}%, arrival median {f("arr_med_ms")} ms, IQR {f("arr_iqr_ms")} ms, <1ms arrivals {f("arr_zero_pct")}%')
        # largest step in rolling arrival median / dup share
        for k in ('arr_med_ms', 'dup_pct', 'arr_zero_pct'):
            v = [r[k] for r in rows]; best = max(range(5, n - 5), key=lambda i: abs(st.median(v[i:i + 5]) - st.median(v[i - 5:i])))
            print(f'  largest 5-trial step in {k}: before trial #{best} ({rows[best]["kind"]} {rows[best]["trial_index"]}, {rows[best]["started_at"]}): {st.median(v[best-5:best]):.2f} -> {st.median(v[best:best+5]):.2f}')
