# Refactored from analysis/17_sv_models.py
"""v5 item 4: subjective-value models of effort discounting (linear, parabolic, exponential, hyperbolic),
softmax choice rule, hierarchical fitting per modality by EM with Laplace approximation (Huys et al., 2011 style),
model comparison by integrated BIC and 5-fold cross-validated log-likelihood, parameter and model recovery."""
import numpy as np, pandas as pd, json, sys, time
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'python'))  # effortlib (Python)
import effortlib as E
from scipy.optimize import minimize
from multiprocessing import Pool
rng = np.random.default_rng(20261009)
OUT = E.out_dir(__file__)
d = E.core_for_models()
if __name__ == '__main__': d.to_csv(OUT / 'core_for_models.csv', index=False)  # participant-level data: stays in git-ignored out/
d['eh'] = d.Eh / 100; d['ee'] = d.Ee / 100
MODELS = ['linear', 'parabolic', 'exponential', 'hyperbolic', 'linear+bias', 'parabolic+bias', 'exponential+bias', 'hyperbolic+bias']
NP = lambda m: 3 if m.endswith('+bias') else 2
def sv(m, R, e, k):
    m = m.replace('+bias', '')
    if m == 'linear': return R - k * e
    if m == 'parabolic': return R - k * e ** 2
    if m == 'exponential': return R * np.exp(-k * e)
    if m == 'hyperbolic': return R / (1 + k * e)
def nll(th, m, X):
    k, b = np.exp(th[0]), np.exp(th[1])
    z = b * (sv(m, X[:, 0], X[:, 1], k) - sv(m, X[:, 2], X[:, 3], k)) + (th[2] if len(th) > 2 else 0.0)
    y = X[:, 4]
    return np.sum(np.logaddexp(0, z) - y * z)   # -loglik of Bernoulli(sigmoid(z))
def obj(th, m, X, mu, s2): return nll(th, m, X) + 0.5 * np.sum((th - mu) ** 2 / s2)
def hess(f, th, h=1e-4):
    n = len(th); H = np.zeros((n, n))
    for i in range(n):
        for j in range(n):
            e_i = np.eye(n)[i] * h; e_j = np.eye(n)[j] * h
            H[i, j] = (f(th + e_i + e_j) - f(th + e_i - e_j) - f(th - e_i + e_j) + f(th - e_i - e_j)) / (4 * h * h)
    return H
BND = [(-8, 8), (-8, 6), (-10, 10)]
def map_fit(m, X, mu, s2, starts):
    best = None
    for st in starts:
        r = minimize(obj, st, args=(m, X, mu, s2), method='L-BFGS-B', bounds=BND[:len(st)])
        if best is None or r.fun < best.fun: best = r
    return best
def em_fit(m, data, maxit=80, tol=1e-4):
    """data: list of X arrays (one per subject). returns dict with mu, s2, theta (n x 2), logev per subject, iBIC"""
    q = NP(m); n = len(data); mu = np.zeros(q); s2 = np.full(q, 4.0); th = np.zeros((n, q))
    starts0 = [np.array([a, b] + ([0.0] if q == 3 else [])) for a in (-1, 1, 2.5) for b in (-1, 0.5, 1.5)]
    for it in range(maxit):
        Hinv = np.zeros((n, q)); ths = []
        for i, X in enumerate(data):
            r = map_fit(m, X, mu, s2, [th[i]] + (starts0 if it == 0 else []))
            th[i] = r.x
            H = hess(lambda t: obj(t, m, X, mu, s2), r.x)
            Hinv[i] = np.diag(np.linalg.inv(H))
        mu_new = th.mean(0); s2_new = np.maximum((th ** 2 + Hinv).mean(0) - mu_new ** 2, 1e-3)
        conv = np.max(np.abs(mu_new - mu)) < tol and np.max(np.abs(s2_new - s2)) < tol
        mu, s2 = mu_new, s2_new
        if conv: break
    logev = []; lls = []
    for i, X in enumerate(data):
        r = map_fit(m, X, mu, s2, [th[i]]); th[i] = r.x
        H = hess(lambda t: obj(t, m, X, mu, s2), r.x)
        _, ld = np.linalg.slogdet(H)
        logev.append(-r.fun - 0.5 * np.sum(np.log(2 * np.pi * s2)) + 0.5 * q * np.log(2 * np.pi) - 0.5 * ld)
        lls.append(-nll(r.x, m, X))
    ntr = sum(len(X) for X in data)
    ibic = -2 * np.sum(logev) + 2 * q * np.log(ntr)
    return dict(mu=mu, s2=s2, theta=th.copy(), logev=np.array(logev), ll=np.array(lls), ibic=ibic, iters=it + 1)
def split(df):
    ids = sorted(df.id.unique()); return ids, [df[df.id == i][['Rh', 'eh', 'Re', 'ee', 'y']].to_numpy(float) for i in ids]
def cv_ll(m, data, mu, s2, K=5):
    tot = 0.0
    for X in data:
        idx = rng.permutation(len(X)); folds = np.array_split(idx, K)
        for f in folds:
            tr = np.setdiff1d(idx, f); r = map_fit(m, X[tr], mu, s2, [mu])
            tot += -nll(r.x, m, X[f])
    return tot
def simulate(m, data, theta):
    out = []
    for X, th in zip(data, theta):
        k, b = np.exp(th[:2])
        z = b * (sv(m, X[:, 0], X[:, 1], k) - sv(m, X[:, 2], X[:, 3], k)) + (th[2] if len(th) > 2 else 0.0)
        Y = X.copy(); Y[:, 4] = (rng.random(len(X)) < 1 / (1 + np.exp(-z))).astype(float); out.append(Y)
    return out
def job_fitall(args):
    gen, mod, rep, seed, Xs = args
    global rng; rng = np.random.default_rng(seed)
    return gen, mod, rep, {m: em_fit(m, Xs)['ibic'] for m in MODELS}
if __name__ == '__main__':
    t0 = time.time(); res = {}; rows = []
    for mod in ['tap', 'grip']:
        ids, data = split(d[d.modality == mod])
        for m in MODELS:
            f = em_fit(m, data); f['cv'] = cv_ll(m, data, f['mu'], f['s2']); res[(mod, m)] = f
            print(f'{mod:5s} {m:12s} iBIC {f["ibic"]:8.1f}  sumLL {f["ll"].sum():8.1f}  CV-LL {f["cv"]:8.1f}  mu {np.round(f["mu"],3)}  sd {np.round(np.sqrt(f["s2"]),3)}  it {f["iters"]}', flush=True)
            for i, uid in enumerate(ids):
                rows.append(dict(id=uid, modality=mod, model=m, logk=f['theta'][i, 0], logbeta=f['theta'][i, 1], bias=f['theta'][i, 2] if NP(m) == 3 else 0.0, logev=f['logev'][i], ll=f['ll'][i]))
    pd.DataFrame(rows).to_csv(f'{OUT}/sv_fits.csv', index=False)
    summ = pd.DataFrame([dict(modality=a, model=b, iBIC=v['ibic'], sumLL=v['ll'].sum(), cvLL=v['cv'], mu_bias=v['mu'][2] if len(v['mu']) > 2 else np.nan, mu_logk=v['mu'][0], sd_logk=np.sqrt(v['s2'][0]),
                              mu_logbeta=v['mu'][1], sd_logbeta=np.sqrt(v['s2'][1])) for (a, b), v in res.items()])
    summ.to_csv(f'{OUT}/sv_model_comparison.csv', index=False); print(summ.round(2).to_string())
    print('fit time', round(time.time() - t0), 's', flush=True)
    ## parameter recovery for every model (one simulated dataset per modality from the fitted MAP parameters)
    prow = []
    for mod in ['tap', 'grip']:
        ids, data = split(d[d.modality == mod])
        for m in MODELS:
            th = res[(mod, m)]['theta']
            for rep in range(3):
                sim = simulate(m, data, th); f = em_fit(m, sim)
                for i in range(len(ids)): prow.append(dict(modality=mod, model=m, rep=rep, id=ids[i], true_logk=th[i, 0], rec_logk=f['theta'][i, 0], true_logbeta=th[i, 1], rec_logbeta=f['theta'][i, 1], true_bias=th[i, 2] if NP(m) == 3 else np.nan, rec_bias=f['theta'][i, 2] if NP(m) == 3 else np.nan))
    pr = pd.DataFrame(prow); pr.to_csv(f'{OUT}/sv_param_recovery.csv', index=False)
    print(pr.groupby(['modality', 'model']).apply(lambda g: pd.Series(dict(r_logk=np.corrcoef(g.true_logk, g.rec_logk)[0, 1], r_logbeta=np.corrcoef(g.true_logbeta, g.rec_logbeta)[0, 1], r_bias=np.corrcoef(g.true_bias, g.rec_bias)[0, 1] if g.true_bias.notna().all() else np.nan))).round(3).to_string())
    print('param recovery time', round(time.time() - t0), 's', flush=True)
    ## model recovery: simulate from each model's fitted parameters, fit all four, count iBIC winners
    jobs = []; s = 1000
    for mod in ['tap', 'grip']:
        ids, data = split(d[d.modality == mod])
        for gen in MODELS:
            for rep in range(int(sys.argv[1]) if len(sys.argv) > 1 else 5):
                s += 1; rng = np.random.default_rng(s); jobs.append((gen, mod, rep, s + 50000, simulate(gen, data, res[(mod, gen)]['theta'])))
    with Pool(8) as p: mr = p.map(job_fitall, jobs)
    mrr = pd.DataFrame([dict(gen=g, modality=mo, rep=r, **{f'iBIC_{k}': v for k, v in ib.items()}, winner=min(ib, key=ib.get)) for g, mo, r, ib in mr])
    mrr.to_csv(f'{OUT}/sv_model_recovery.csv', index=False)
    print(pd.crosstab([mrr.modality, mrr.gen], mrr.winner).to_string())
    print('total time', round(time.time() - t0), 's')
