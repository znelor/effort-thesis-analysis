"""Loaders: tables, analysis cohort (pilots excluded), raw uploads, force samples (dedup by sequence number)."""
import json, gzip
import pandas as pd
from .config import tables_dir, export_dir, upload_files

def load_cohort(dir=None) -> pd.DataFrame:
    j = json.load(open(export_dir(dir) / 'analysis-cohort.json'))
    r = pd.DataFrame(j['runs']); r['pilot'] = r.upload_id.isin(j['pilot_upload_ids']); return r

def cohort_ids(dir=None) -> list:
    r = load_cohort(dir)
    return sorted(r.loc[r.include_in_main_trial_analysis & ~r.pilot, 'upload_id'].astype(int).tolist())

def load_table(name, cohort_only=True, dir=None) -> pd.DataFrame:
    x = pd.read_csv(tables_dir(dir) / f'{name}.csv')
    return x[x.upload_id.isin(cohort_ids(dir))].copy() if cohort_only and 'upload_id' in x else x

def read_upload(upload_id, dir=None) -> dict:
    return json.load(gzip.open(upload_files(dir)[int(upload_id)]))

def upload_run(upload_id, dir=None) -> dict:
    return list(read_upload(upload_id, dir)['payload']['participants'].values())[0]['study_runs'][0]

def iter_runs(dir=None):
    """Yield (upload_id, run) for the analysis cohort."""
    for uid in cohort_ids(dir): yield uid, upload_run(uid, dir)

def force_samples(trial, dedup=True) -> list:
    """Force samples of one raw trial; dedup keeps the first sample per sensor sequence number."""
    fs = trial.get('force_samples') or []
    if not dedup: return fs
    seen, out = set(), []
    for s in fs:
        q = s.get('sensor_seq')
        if q is None or q not in seen: out.append(s); seen.add(q)
    return out

def core_for_models(dir=None) -> pd.DataFrame:
    """Core choices for the subjective-value models: id, modality, y, Eh, Ee, Rh, Re, prog, period (as effortlib::core_for_models in R)."""
    t = load_table('trials', dir=dir); rs = load_table('run_summary', dir=dir)[['upload_id', 'task_order']]
    t = t[t.offer_category == 'core'].merge(rs, on='upload_id')
    period = ((t.modality == 'grip') == (t.task_order == 'tap_first')).astype(int)
    hc = t.hard_chosen.astype(str).str.lower().isin(['true', '1'])
    return pd.DataFrame(dict(id=t.upload_id, modality=t.modality, y=hc.astype(int), Eh=t.hard_effort_pct.astype(int), Ee=t.easy_effort_pct.astype(int),
                             Rh=t.hard_reward_coins.astype(int), Re=t.easy_reward_coins.astype(int), prog=(t.trial_index - 38.5) / 76, period=period)).reset_index(drop=True)
