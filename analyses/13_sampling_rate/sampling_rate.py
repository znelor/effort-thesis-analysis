# Refactored from analysis/01c_sampling_rate.py
"""Grip sensor sampling rate and packet loss from raw uploads (choice+familiarisation grip trials).
Per trial: stored sensor_sample_rate_hz; rate from device timestamps (unique seq): (n_unique-1)/(t_last-t_first);
packet loss from sensor_seq gaps: missing = (seq_last-seq_first+1) - n_unique_seq."""
import csv,statistics as st
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'python'))  # effortlib (Python)
import effortlib as E
OUT=E.out_dir(__file__)
rows=[]; nonmono=[0]
for uid, run in E.iter_runs():
    stored=[];span_n=0;span_t=0;exp=0;got=0;dup=0;tot=0;intervals=[];app_iv=[]
    for t in run['trials']:
        fs=t.get('force_samples') or []
        if not fs: continue
        stored+= [s['sensor_sample_rate_hz'] for s in fs if s.get('sensor_sample_rate_hz')]
        tot+=len(fs)
        u={}
        for s in fs:
            if s.get('sensor_seq') is not None and s['sensor_seq'] not in u: u[s['sensor_seq']]=s.get('sensor_device_time_us')
        dup+=len(fs)-len(u)
        seqs=sorted(u)
        if len(seqs)<2: continue
        exp+=seqs[-1]-seqs[0]+1; got+=len(seqs)
        tt=[u[q] for q in seqs if u[q] is not None]
        dtt=(tt[-1]-tt[0])/1e6
        if dtt>0 and all(b>a for a,b in zip(tt,tt[1:])): span_n+=len(tt)-1; span_t+=dtt
        else: nonmono[0]+=1
        intervals+=[(b-a)/1000 for a,b in zip(tt,tt[1:])]
        app=[s['t_ms'] for s in fs]; app_iv+=[b-a for a,b in zip(app,app[1:])]
    q=st.quantiles(intervals,n=4)
    rows.append(dict(upload_id=uid, stored_rate_median=st.median(stored), stored_rate_min=min(stored), stored_rate_max=max(stored),
        device_rate=span_n/span_t, device_interval_median_ms=st.median(intervals), device_interval_q1=q[0], device_interval_q3=q[2],
        loss_pct=100*(exp-got)/exp, duplicate_pct=100*dup/tot, app_interval_median_ms=st.median(app_iv), n_samples=tot))
with open(OUT/'grip_sampling_rate.csv','w',newline='') as fh:
    w=csv.DictWriter(fh,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
def s(k):
    v=[r[k] for r in rows]; q=st.quantiles(v,n=4); return f'{k}: median {st.median(v):.3f}, IQR [{q[0]:.3f}, {q[2]:.3f}], range [{min(v):.3f}, {max(v):.3f}]'
for k in ['stored_rate_median','device_rate','device_interval_median_ms','loss_pct','duplicate_pct','app_interval_median_ms']: print(s(k))
print('trials with non-monotonic device clock (excluded from device_rate):', nonmono[0])
print('mean device interval -> rate:', round(1000/st.mean([r['device_interval_median_ms'] for r in rows]),2))
