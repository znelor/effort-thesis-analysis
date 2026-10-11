# Refactored from analysis/17c_sv_permutation.py
"""Permutation test of the grip-tap difference in the population effort-cost parameter (mu log k) for the
hierarchical SV models: within each participant, task labels are swapped at random (sign-flip of the paired design),
both tasks are refitted, and the difference mu_grip - mu_tap is recorded."""
import numpy as np, pandas as pd, sys, importlib.util
import pathlib
from multiprocessing import Pool
spec = importlib.util.spec_from_file_location('m', str(pathlib.Path(__file__).resolve().parent / 'sv_models.py')); M = importlib.util.module_from_spec(spec); spec.loader.exec_module(M)
d = M.d; ids = sorted(d.id.unique())
X = {(i, mo): d[(d.id == i) & (d.modality == mo)][['Rh', 'eh', 'Re', 'ee', 'y']].to_numpy(float) for i in ids for mo in ('tap', 'grip')}
def diff_for(args):
    model, seed = args
    rng = np.random.default_rng(seed); sw = rng.random(len(ids)) < .5 if seed > 0 else np.zeros(len(ids), bool)
    g = [X[(i, 'tap')] if s else X[(i, 'grip')] for i, s in zip(ids, sw)]; t = [X[(i, 'grip')] if s else X[(i, 'tap')] for i, s in zip(ids, sw)]
    return model, seed, M.em_fit(model, g)['mu'][0] - M.em_fit(model, t)['mu'][0]
if __name__ == '__main__':
    B = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    jobs = [(m, s) for m in ('parabolic+bias', 'linear+bias') for s in range(B + 1)]
    with Pool(8) as p: r = p.map(diff_for, jobs)
    df = pd.DataFrame(r, columns=['model', 'seed', 'diff']); df.to_csv(M.OUT / 'sv_permutation.csv', index=False)
    for m, g in df.groupby('model'):
        obs = g[g.seed == 0]['diff'].iloc[0]; null = g[g.seed > 0]['diff'].to_numpy()
        p = (1 + np.sum(np.abs(null) >= abs(obs))) / (1 + len(null))
        print(f'{m}: observed mu_grip - mu_tap = {obs:.3f} (ratio {np.exp(obs):.2f}); permutation p = {p:.4f} (B = {len(null)}); null 95% range [{np.quantile(null,.025):.3f}, {np.quantile(null,.975):.3f}]')
