# Refactored from analysis/17c_sv_common_prior.py
"""Conservative test of the grip-tap difference in k: refit parabolic+bias and linear+bias with ONE population
distribution shared by both tasks (62 participant x task data sets), so shrinkage pulls both tasks towards the
same mean; then compare participant-level log k between tasks (paired Wilcoxon and t)."""
import numpy as np, pandas as pd, importlib.util
import pathlib
from scipy import stats
spec = importlib.util.spec_from_file_location('m', str(pathlib.Path(__file__).resolve().parent / 'sv_models.py')); M = importlib.util.module_from_spec(spec); spec.loader.exec_module(M)
d = M.d; ids = sorted(d.id.unique()); rows = []
for model in ['parabolic+bias', 'linear+bias']:
    keys = [(i, mo) for mo in ('tap', 'grip') for i in ids]
    data = [d[(d.id == i) & (d.modality == mo)][['Rh', 'eh', 'Re', 'ee', 'y']].to_numpy(float) for i, mo in keys]
    f = M.em_fit(model, data)
    th = pd.DataFrame(f['theta'][:, :2], columns=['logk', 'logbeta']); th['id'] = [k[0] for k in keys]; th['modality'] = [k[1] for k in keys]
    w = th.pivot(index='id', columns='modality', values='logk'); dif = w.grip - w.tap
    t = stats.ttest_1samp(dif, 0); wx = stats.wilcoxon(w.grip, w.tap)
    ci = t.confidence_interval()
    print(f"{model} (common prior, iters {f['iters']}): mean log ratio {dif.mean():.3f} [{ci.low:.3f}, {ci.high:.3f}] -> ratio {np.exp(dif.mean()):.2f} [{np.exp(ci.low):.2f}, {np.exp(ci.high):.2f}]; t p = {t.pvalue:.3g}; Wilcoxon p = {wx.pvalue:.3g}; grip > tap in {(dif > 0).sum()}/31; median ratio {np.exp(dif.median()):.2f}", flush=True)
    th['model'] = model; rows.append(th)
pd.concat(rows).to_csv(M.OUT / 'sv_common_prior.csv', index=False)
