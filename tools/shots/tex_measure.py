import sys, numpy as np, colorsys
from PIL import Image
from scipy import ndimage as ndi
def stats(p):
    im=np.asarray(Image.open(p).convert('RGBA')).astype(float)/255
    a=im[...,3]; rgb=im[...,:3]; H,W=a.shape
    vis=a>0.05; cov=vis.mean()
    part=((a>0.05)&(a<0.9)).sum()/max(vis.sum(),1)   # soft-edge share
    L=(rgb*[0.299,0.587,0.114]).sum(-1)
    lv=L[a>0.5]
    if lv.size==0: lv=L[vis]
    dark=(lv<0.25).mean(); mid=((lv>=0.25)&(lv<0.6)).mean(); light=(lv>=0.6).mean()
    mx=rgb.max(-1); mn=rgb.min(-1); sat=np.where(mx>0,(mx-mn)/np.maximum(mx,1e-6),0)
    sv=sat[a>0.5]; sat_m=float(np.median(sv)) if sv.size else 0
    # hue count among saturated pixels
    hs=[]
    m=(a>0.5)&(sat>0.25)&(mx>0.15)
    if m.sum()>0:
        r,g,b=rgb[m].T
        idx=np.random.RandomState(0).choice(len(r),min(4000,len(r)),replace=False)
        hs=[colorsys.rgb_to_hsv(r[i],g[i],b[i])[0]*360 for i in idx]
    hist=np.histogram(hs,bins=12,range=(0,360))[0] if hs else np.zeros(12)
    hues=int((hist>0.08*max(hist.sum(),1)).sum())
    # components
    lab,n=ndi.label(a>0.3); sizes=ndi.sum(np.ones_like(a),lab,range(1,n+1)) if n else []
    big=int((np.array(sizes)>0.002*H*W).sum()) if n else 0
    # empty-centre/negative space within bbox
    ys,xs=np.where(vis); bb=(ys.max()-ys.min()+1)*(xs.max()-xs.min()+1); fill=vis.sum()/bb
    # dry-brush: holes inside strokes (alpha<0.3 pixels surrounded) ratio
    closed=ndi.binary_closing(a>0.3,iterations=3); holes=(closed&~(a>0.3)).sum()/max(closed.sum(),1)
    # thickness variation via distance transform on skeleton approx
    dt=ndi.distance_transform_edt(a>0.3)
    loc=(dt==ndi.maximum_filter(dt,size=5))&(dt>1.5)
    tv=dt[loc]; tcv=float(tv.std()/tv.mean()) if tv.size>10 else 0
    return dict(f=p.split('assets/vfx/')[-1],wh=f"{W}x{H}",cov=round(cov,2),fill=round(fill,2),soft=round(part,2),dark=round(dark,2),mid=round(mid,2),light=round(light,2),sat=round(sat_m,2),hues=hues,parts=big,dry=round(holes,3),thickCV=round(tcv,2))
for p in sys.argv[1:]:
    try: print(stats(p))
    except Exception as e: print(p,e)
