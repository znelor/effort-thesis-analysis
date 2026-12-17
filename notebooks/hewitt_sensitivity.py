"""Figure A.14 and the separate paired comparison in Section 3.4.

The two predictors are signed so positive differences favour the chosen side.
Only ordinary choices enter the likelihood. See thesis notebook 17 for details.
"""
from pathlib import Path

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from scipy.special import expit
from scipy.stats import rankdata, norm


def study_design(trials):
    """Collapse identical choices within person and modality. Keep execution failures."""
    t = pd.read_csv(trials)
    d = t.loc[t.offer_category.eq("core")].copy()
    identity = "participant_alias" if "participant_alias" in d else "upload_id"
    if d.empty or d[identity].isna().any() or not d.selected_side.isin(["left","right"]).all():
        raise ValueError("Expected complete choices with participant identifiers.")
    ids = list(d[identity].unique())
    if set(ids) == {f"Run {i+1}" for i in range(len(ids))}:
        ids = [f"Run {i+1}" for i in range(len(ids))]
    else:
        ids = sorted(ids)
    sign = np.where(d.selected_side=="right", 1, -1)
    d["reward"] = sign * (d.right_reward_coins - d.left_reward_coins)
    d["cost"] = sign * (d.left_effort_pct - d.right_effort_pct)
    if not (d.reward*d.cost < 0).all() or set(d.modality) != {"tap","grip"}:
        raise ValueError("Expected two modalities with higher rewards for higher effort.")
    m = d.groupby(["reward","cost",identity,"modality"]).size().unstack([identity,"modality"], fill_value=0)
    m = m.reindex(columns=pd.MultiIndex.from_product([ids,["tap","grip"]]), fill_value=0)
    counts = m.to_numpy(float).T.reshape(len(ids),2,-1)
    if not (counts.sum(axis=2)==60).all():
        raise ValueError("Expected exactly 60 choices per participant and modality.")
    return m.index.to_frame(index=False).to_numpy(float), counts


def hewitt_design(folder):
    folder = Path(folder)
    h = pd.read_csv(folder/'long_data_exclCatch_anon.csv')
    s = pd.read_csv(folder/'behavioural_data_CFA_anon.csv')
    h = h.merge(s[['user_id','sess']].dropna(),on=['user_id','sess'],validate='many_to_one')
    assert (len(h),h.user_id.nunique(),h.groupby(['user_id','sess']).ngroups)==(18814,120,818)
    dr = h.trialReward1-h.trialReward2
    de = h.trialEffortPropMax1-h.trialEffortPropMax2
    direction = np.where(h.choice=='route 1',1,-1)
    assert h.choice.isin(['route 1','route 2']).all()
    assert ((de*direction>0)==h.higherEffChosen).all()
    h['r'] = dr*direction
    h['e'] = (-de*direction*100).round()
    matrix = h.groupby(["r","e","user_id"]).size().unstack(fill_value=0)
    return matrix.index.to_frame(index=False).to_numpy(float), matrix.to_numpy(float).T


def one_task(A, counts, seed, N=8000):
    """Single-task fit. Independent HMC transitions by person, Gibbs updates for both SDs."""
    rng = np.random.default_rng(seed)
    n = len(counts)
    scale = np.array([1.,.1])
    variance = np.ones((4,1,2))
    aux = 1/scale**2
    b = rng.normal([1,.3],[.3,.15],(4,n,2))
    def target(x):
        t = x @ A.T
        L = -(counts*np.logaddexp(0,-t)).sum(-1)-.5*(x*x/variance).sum(-1)
        return L,(counts*expit(-t))@A-x/variance
    draws, accepted = [], []
    for i in range(N+1000):
        # Half-Cauchy scales via two inverse-gamma conditional distributions.
        variance = (.5*(b*b).sum(1,keepdims=True)+1/aux)/rng.gamma((n+1)/2,size=(4,1,2))
        aux = (1/variance+1/scale**2)/rng.exponential(size=(4,1,2))
        step = rng.uniform(.47,.86)/np.sqrt(.25*counts@(A*A)+1/variance)
        x = b.copy()
        p = rng.normal(size=b.shape)
        L,g = target(x)
        initial = L-.5*(p*p).sum(-1)
        for _ in range(rng.integers(4,14)):
            p += .5*step*g
            x += step*p
            L,g = target(x)
            p += .5*step*g
        ok = np.log(rng.random((4,n))) < L-.5*(p*p).sum(-1)-initial
        b[ok] = x[ok]
        if i>=1000:
            draws.append(b.mean(1))
            accepted.append(ok.mean())
    return dict(means=np.array(draws),acceptance=np.mean(accepted))

def paired(design, mode, seed=169, N=10000):
    rng = np.random.default_rng(seed)
    A, counts = design
    n = len(counts)
    A = A.copy()
    A[:,1] /= 100
    if mode == "bias":
        A = np.column_stack([A, -np.sign(A[:,1])])
    elif mode != "core":
        raise ValueError(mode)
    K = A.shape[1]
    C = 4
    free = mode == 'bias'
    A[:, 1] *= 10
    prior = np.array([1, 0.1, 1][:K])[None, None, :, None]

    def unpack(q):
        # Non-centred paired effects using the Cholesky factor of a 2 x 2 correlation matrix.
        u = q[:, :n]
        l = q[:, n:n+1]
        z = q[:, n+1:n+2, :, :1]
        m = q[:, n+2:n+3] if free else 0
        s = np.exp(l)
        h = np.tanh(z)
        v = 1 / np.cosh(z)
        b = np.concatenate([u[..., :1], h * u[..., :1] + v * u[..., 1:]], axis=-1) * s + m
        return (b, u, l, z, m, s, h, v)

    def logp(q):
        # Log posterior with scale and correlation Jacobians, then analytic gradient.
        b, u, l, z, m, s, h, v = unpack(q)
        t = b.transpose(0, 1, 3, 2) @ A.T
        ll = -np.sum(counts * np.logaddexp(0, -t), axis=(1, 2, 3))
        L = ll - 0.5 * (u * u).sum((1, 2, 3)) + (l - np.log1p((s / prior) ** 2)).sum((1, 2, 3)) + 2 * np.log(v).sum((1, 2, 3))
        G = np.zeros_like(q)
        g = (counts * expit(-t) @ A).transpose(0, 1, 3, 2)
        w = g * s
        G[:, :n, :, :1] = w[..., :1] + h * w[..., 1:] - u[..., :1]
        G[:, :n, :, 1:] = v * w[..., 1:] - u[..., 1:]
        G[:, n:n+1] = (g * (b - m)).sum(1, keepdims=True) + 1 - 2 * expit(2 * (l - np.log(prior)))
        G[:, n+1:n+2, :, :1] = -2 * h + (w[..., 1:] * v * (v * u[..., :1] - h * u[..., 1:])).sum(1, keepdims=True)
        if free:
            L -= 0.5 * ((m / 2) ** 2).sum((1, 2, 3))
            G[:, n+2:n+3] = g.sum(1, keepdims=True) - m / 4
        return (L, G)
    # The first n coordinates are participants. The last three hold log SD, atanh(rho) and mean.
    q = rng.normal(0, 0.15, (C, n+3, K, 2))
    q[:, :n, 0] += 1
    q[:, :n, 1] += 0.35
    q[:, n, 1] -= 0.6
    # Diagonal step multipliers. Unused coordinates stay fixed.
    mass = np.ones_like(q)
    mass[:, :n, 0] = 0.37
    mass[:, :n, 1] = 0.46
    mass[:, n:] = 0.055
    mass[:, n:, 1] = 0.083
    mass[:, n+2, 1] = 0.025
    mass[:, n+1, :, 1] = 0
    if mode == 'core':
        mass[:, n+1, :, 0] = 0.24
    if not free:
        mass[:, n+2] = 0
    L, G = logp(q)
    step = 0.18
    draws = []
    acc = []
    bad = 0
    with np.errstate(over='ignore', invalid='ignore', divide='ignore'):
        # Leapfrog integration and Metropolis correction for four parallel chains.
        for i in range(N + 1000):
            p = rng.normal(size=q.shape)
            H = L - 0.5 * (p * p).sum((1, 2, 3))
            a = q
            f = G
            eps = step * mass * rng.uniform(0.8, 1.2)
            for _ in range(rng.integers(25, 70) if mode == 'bias' else rng.integers(12, 38)):
                p += 0.5 * eps * f
                a = a + eps * p
                U, f = logp(a)
                p += 0.5 * eps * f
            diff = U - 0.5 * (p * p).sum((1, 2, 3)) - H
            prob = np.nan_to_num(np.exp(np.minimum(0, diff)))
            ok = rng.random(C) < prob
            q[ok] = a[ok]
            L[ok] = U[ok]
            G[ok] = f[ok]
            if i < 1000:
                step *= np.exp((prob.mean() - 0.93) * (0.08 if i < 600 else 0.03))
            else:
                draws.append(q.copy())
                acc.extend(ok)
                bad += sum(~np.isfinite(diff) | (diff < -100))
    # Paired contrasts are computed before summarising across draws.
    Q = np.array(draws)
    B = unpack(Q.reshape(-1, n+3, K, 2))[0].reshape(N, C, n, K, 2)
    M = B.mean(2)

    def max_rhat(x):
        a = x.reshape(2, -1, C, *x.shape[2:]).swapaxes(0, 1).reshape(N // 2, 8, -1)
        W = a.var(0, ddof=1).mean(0)
        return np.sqrt(1 - 2 / N + a.mean(0).var(0, ddof=1) / W).max()
    pred = []
    for coins in [1, 2, 3]:
        for points in [20, 30, 40, 50, 60]:
            logits = B[:, :, :, 0] * coins - B[:, :, :, 1] * (points / 10)
            if free:
                logits += B[:, :, :, 2]
            pred.append(expit(logits).mean(axis=(0, 1, 2)))
    return dict(means=M, person=B.mean((0, 1)), limits=np.quantile(B, [0.025, 0.975], axis=(0, 1)), diff_limits=np.quantile(B[..., 1] - B[..., 0], [0.025, 0.975], axis=(0, 1)), predicted=np.array(pred), diagnostics=np.array([np.mean(acc), bad, max_rhat(B), max_rhat(Q[:, :, n]), max_rhat(Q[:, :, n+1, :, 0])]))
def diag(x):
 a=np.concatenate(np.split(x,2),1)
 def z(a): return norm.ppf((rankdata(a).reshape(a.shape)-.375)/(a.size+.25))
 def r(a):
  n=len(a)
  return np.sqrt(1-1/n+a.mean(0).var(ddof=1)/a.var(0,ddof=1).mean())
 R=max(r(z(a)),r(z(abs(a-np.median(a)))))
 a=z(a);n=len(a);W=a.var(0,ddof=1).mean();V=(1-1/n)*W+a.mean(0).var(ddof=1)
 ac=np.fft.irfft(abs(np.fft.rfft(a-a.mean(0),n=2*n,axis=0))**2,axis=0)[:n].mean(1)/n
 rho=1-(W-ac)/V;rho[0]=1
 pairs=rho.reshape(-1,2).sum(1);p=np.minimum.accumulate(pairs)
 return R,a.size/(2*p[p>0].sum()-1)

def summarize(draws):
    lo, hi = np.quantile(draws,[.025,.975])
    rhat, ess = diag(draws)
    return dict(mean=draws.mean(), lower=lo, upper=hi, rhat=rhat, bulk_ess=ess)


def refit(trials, hewitt_folder, draws=8000, paired_draws=10000):
    study = study_design(trials)
    a, count = study
    designs = [hewitt_design(hewitt_folder), (a,count[:,0]), (a,count[:,1])]
    rows = {}
    for i, (name, (x, y)) in enumerate(zip(["Hewitt","Tapping","Gripping"], designs)):
        x = x.copy()
        if name == "Hewitt":
            x[:,1] /= 10
        else:
            # Convert percentage points to fractions, then to the 10-point reporting scale.
            x[:,1] /= 100
            x[:,1] *= 10
        fit = one_task(x, y, 740+i, draws)
        rows[name] = summarize(fit["means"][:,:,1])
    for mode in ("core","bias"):
        fit = paired(study, mode, N=paired_draws)
        e = fit["means"][:,:,1]
        rows[mode] = summarize(e[:,:,1] - e[:,:,0])
    return pd.DataFrame.from_dict(rows, orient="index")


def plot(df, out):
    """Plot separate estimates only. Paired contrasts have a different estimand."""
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    with plt.rc_context({'font.family':'DejaVu Sans','font.size':10,'pdf.fonttype':42,'axes.edgecolor':'#A6B0BC','text.color':'#142F44','xtick.color':'#334E62','ytick.color':'#21394E'}):
        fig,ax=plt.subplots(figsize=(7.1,2.95))
        fig.subplots_adjust(left=.30,right=.96,bottom=.245,top=.93)
        ax.spines[['left','right','top']].set_visible(False)
        ax.set(xlim=(-.023,.43),ylim=(-.48,2.57),xticks=[0,.1,.2,.3,.4],yticks=[2,1,0],yticklabels=['Hewitt et al. · Tapping','Present study · Tapping','Present study · Gripping'])
        ax.grid(axis='x',color='#DDE4EB',lw=.7)
        ax.axvline(0,color='#687D8B',linestyle='--',linewidth=1)
        ax.tick_params(length=0,pad=6)
        ax.set_axisbelow(True)
        for i,label,c in zip([2,1,0],['Hewitt','Tapping','Gripping'],['#203F56','#156BA9','#BE500C']):
         v,lo,hi=df.loc[label,["mean","lower","upper"]]
         ax.plot([lo,hi],[i,i],color=c,lw=2.3,solid_capstyle='round')
         ax.scatter(v,i,color=c,s=56,edgecolor='white',linewidth=.9,zorder=3)
         ax.text(v,i+.16,f'{v:.3f}',color=c,ha='center',fontsize=10,weight='bold')
        ax.set_xlabel('Log-odds cost per 10 percentage points of effort',labelpad=9,color='#21394E')
        for ext in ("pdf","png"):
            fig.savefig(out / ("Figure_A14."+ext), dpi=300, facecolor="white")
        return fig
