"""분석: python -X utf8 an.py <받은 폴더> <낼 json> [그림 폴더]"""
import cv2,numpy as np,json,sys,glob,os,math
K=["내려찍기","쏘기","고리","부채꼴","돌진","당김","찌르기"]
TH=14
class Seq:
    """앞으로만 읽고 창 안의 틀만 쥔다 (메모리)"""
    def __init__(q,p): q.c=cv2.VideoCapture(p) if os.path.exists(p) else None; q.k=0; q.d={}
    def __getitem__(q,i):
        while q.k<=i and q.c is not None:
            ok,f=q.c.read()
            if not ok: raise IndexError(i)
            q.d[q.k]=f; q.k+=1
        return q.d[i]
    def drop(q,i):
        for k in [k for k in q.d if k<i]: del q.d[k]
    def skip(q,i):
        while q.k<i and q.c is not None: q.c.grab(); q.k+=1
Y=lambda f:(f[...,0]*.114+f[...,1]*.587+f[...,2]*.299)
def diff(a,b): return cv2.absdiff(a,b).max(2)
def grid(sh):
    y,x=np.mgrid[0:sh[0],0:sh[1]]; return (x+.5).astype(np.float32),(y+.5).astype(np.float32)
GX,GY=grid((1680,720))
def world(r,x=GX,y=GY):
    a,b,c,d,tx,ty=r['xf']; det=a*d-b*c; X=x-tx; Yy=y-ty
    return (d*X-c*Yy)/det,(-b*X+a*Yy)/det
def shapes(r):
    """[(이름, 꼴, 매개)] 예고 모양들 (세계 좌표)"""
    o=np.array(r['org']); a=np.array(r['aim']); t=np.array(r['tgt']); k=r['kind']; out=[]
    if k==3: out.append(('부채',o,a,r['r'],r['ang']))
    elif k in(4,5,6):
        if 'strips' in r:
            for s in r['strips']: out.append(('띠',np.array(s[0]),np.array(s[1]),s[2],0))
        else: out.append(('띠',o-a*r['back'],o+a*r['len'],r['w'],0))
    elif k==2: out.append(('원',o,a,r['r'],r['inner']))
    elif k==0 and r['r']>0: out.append(('원',t,a,r['r'],0))
    for m in r.get('marks',[]):
        p=np.array(m[0]); d=np.array(m[1])
        if m[2]==0: out.append(('원',p,d,m[3],0))
        else: out.append(('띠',p-d*m[4]/2,p+d*m[4]/2,m[5],0))
    return out
def local(s,wx,wy):
    """길이 방향 u, 폭 방향 v 와 안쪽 가림"""
    n=s[0]
    if n=='띠':
        a,b=s[1],s[2]; L=np.hypot(*(b-a)); d=(b-a)/max(L,1e-6)
        u=(wx-a[0])*d[0]+(wy-a[1])*d[1]; v=-(wx-a[0])*d[1]+(wy-a[1])*d[0]
        return u,v,(u>=0)&(u<=L)&(abs(v)<=s[3]/2),L,s[3]
    c,d,r=s[1],s[2],s[3]
    x=wx-c[0]; y=wy-c[1]; u=x*d[0]+y*d[1]; v=-x*d[1]+y*d[0]
    if n=='원':
        q=np.hypot(x,y); return u,v,(q<=r)&(q>=s[4]),2*r,2*r
    q=np.hypot(u,v); th=np.degrees(np.arctan2(v,u)); return q,th,(q<=r)&(abs(th)<=s[4]/2),r,s[4]
def clean(m):
    m=cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((7,7),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(m)
    if n<=1: return m>0
    big=st[1:,4].max(); keep=np.zeros(n,bool); keep[1:]=st[1:,4]>=max(60,big*.06)
    return keep[l]
def size(s,wx,wy,m,vis):
    """폭 비, 길이 비 (보이는 예고 몫과 견줌)"""
    u,v,ins,L,W=local(s,wx,wy); T=ins&vis
    if T.sum()<50: return None
    pad=1.6
    if s[0]=='띠': near=(u>=-.3*L)&(u<=1.3*L)&(abs(v)<=W*pad/1.0)
    elif s[0]=='원': near=np.hypot(u,v)<=L/2*pad
    else: near=(u<=L*pad)&(abs(v)<=min(W*.5+35,180))
    a=m&near
    cov=(m&T).sum()/T.sum()
    if a.sum()<60: return dict(w=0,l=0,cov=float(cov),tpx=int(T.sum()))
    # 길이: 길이 방향 2~98%
    q=lambda z:np.percentile(z,[2,98])
    ta=q(u[T]); aa=q(u[a]); l=(aa[1]-aa[0])/max(ta[1]-ta[0],1)
    # 폭: 길이를 12칸으로 나눠 칸마다 그림이 걸친 폭 ÷ 예고 폭, 그림이 있는 칸의 가운데값
    e=np.linspace(ta[0],ta[1],13); rs=[]; hit=0
    iu=np.digitize(u[a],e)-1; it=np.digitize(u[T],e)-1; va=v[a]; vt=v[T]
    for i in range(12):
        x=va[iu==i]; y=vt[it==i]
        if len(y)<10: continue
        ty=np.percentile(y,[2,98])
        if len(x)<8: rs.append(0); continue
        ax=np.percentile(x,[2,98]); rs.append((ax[1]-ax[0])/max(ty[1]-ty[0],1)); hit+=1
    nz=sorted([x for x in rs if x>0]); w=np.median(nz) if nz else 0
    if s[0]=='원':  # 원은 지름 둘
        tv=q(v[T]); av=q(v[a]); w=(av[1]-av[0])/max(tv[1]-tv[0],1)
    elif s[0]=='부채':  # 부채: 폭 = 가로로 걸친 폭, 길이 = 닿는 끝
        lat=u*np.sin(np.radians(v)); tv=q(lat[T]); av=q(lat[a]); w=(av[1]-av[0])/max(tv[1]-tv[0],1); l=np.percentile(u[a],98)/max(np.percentile(u[T],98),1)
    return dict(w=float(w),l=float(l),cov=float(cov),tpx=int(T.sum()),slices=hit/12)
def body(m,sc):
    """보이는 그림 몸통: 넓이·가장 두꺼운 곳·긴 길이 (화면 px), sc = 화면/세계"""
    n=int(m.sum())
    if n<60: return dict(area=n,thick=0,long=0,short=0,sc=sc)
    d=cv2.distanceTransform(m.astype(np.uint8),cv2.DIST_L2,3); pts=cv2.findNonZero(m.astype(np.uint8)); (_,(a,b),_)=cv2.minAreaRect(pts)
    return dict(area=n,thick=float(2*d.max()),long=float(max(a,b)),short=float(min(a,b)),sc=sc)
def sh(img,dx,dy): return np.roll(img,(dy,dx),(0,1)) if dx or dy else img
def run(d,out,pic):
    res=[]
    for jp in sorted(glob.glob(d+'/**/*.jsonl',recursive=True)):
        ls=[json.loads(x) for x in open(jp,encoding='utf8') if x.strip()]
        head,rows=ls[0],ls[1:]
        if not rows: continue
        b=jp[:-6]; A,B,C,D,E=[Seq(f'{b}_{k}.mp4') for k in 'ABCDE']
        vi={}; 
        for r in rows:
            if r['veil']>0: vi[r['f']]=len(vi)
        hits=[i for i,r in enumerate(rows) if r['hit']]
        for hn,h in enumerate(hits):
            g=None
            for j in range(h-1,-1,-1):
                if rows[j]['st']==1: g=rows[j]; break
            if g is None or rows[h]['n']-g['n']>4: g=rows[h]
            r0=rows[h]; S=shapes(g)
            lo=max([0]+[hits[hn-1]+6] if hn else [0]); lo=max(lo,h-19)
            hi=min(len(rows)-1,h+45)
            for j in range(h+2,hi+1):
                if rows[j]['st']==1 and rows[j]['sl']<.13 or (rows[j]['hit']): hi=j-1; break
            idx=[j for j in range(lo,hi+1) if abs(rows[j]['n']-r0['n'])<=60]
            f0=rows[idx[0]]['f']; [(z.drop(f0),z.skip(f0)) for z in (A,B)]
            c0=min([vi[rows[j]['f']] for j in idx if rows[j]['f'] in vi],default=None)
            if c0 is not None: [(z.drop(c0),z.skip(c0)) for z in (C,D,E)]
            wx,wy=world(r0)
            vis=np.zeros((1680,720),bool); vis[4:-4,4:-4]=True
            T=np.zeros_like(vis)
            for s in S: T|=local(s,wx,wy)[2]
            T&=vis
            zone=T
            if T.any():
                k=int(min(90,max(25,.25*math.sqrt(T.sum())))); zone=cv2.dilate(T.astype(np.uint8),np.ones((k,k)))>0
            else: zone=vis
            area=[];en=[];tm=[];ms=[];seen=[];lift=[]
            old=None  # 맞기 10틀 넘게 앞서 이미 떠 있던 것 (앞 타가 남긴 장판·마르는 획): 그대로인 만큼은 이 타의 그림이 아니다
            ob=[j for j in idx if rows[j]['n']-r0['n']<=-10]
            if ob:
                j=ob[-1]; f=rows[j]['f']; a,bb=(C[vi[f]],D[vi[f]]) if f in vi else (A[f],B[f])
                old=sh(diff(a,bb),round(r0['xf'][4]-rows[j]['xf'][4]),round(r0['xf'][5]-rows[j]['xf'][5])).astype(np.float32)
            for j in idx:
                f=rows[j]['f']
                a,bb=(C[vi[f]],D[vi[f]]) if f in vi else (A[f],B[f])
                dx=round(r0['xf'][4]-rows[j]['xf'][4]); dy=round(r0['xf'][5]-rows[j]['xf'][5])
                q=sh(diff(a,bb),dx,dy); m=(q>TH)
                if old is not None: m&=~((old>TH)&(np.abs(q.astype(np.float32)-old)<=np.maximum(TH,.25*old)))
                m=cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8))>0
                ms.append(m); mz=m&zone; area.append(int(mz.sum()))
                if f in vi:
                    clear=float(np.abs(Y(a)-Y(bb))[sh(mz,-dx,-dy)].mean()) if mz.any() else 0; s1=float(np.abs(Y(A[f])-Y(B[f]))[sh(mz,-dx,-dy)].mean()) if mz.any() else 0
                    s2=float(np.abs(Y(E[vi[f]])-Y(D[vi[f]])*0-Y(B[f]))[sh(mz,-dx,-dy)].mean()) if mz.any() else 0
                    seen.append((round(clear,1),round(s1,1),round(s2,1)))
                else: seen.append(None)
                en.append(float(q[mz].sum())); tm.append(rows[j]['n']-r0['n'])
            area=np.array(area);en=np.array(en);tm=np.array(tm)
            pk=area.max() if len(area) else 0
            o=dict(clip=head['id'],tag=head['tag'],boss=head['boss'],hit=hn,name=g['name'],path=g['path'],kind=K[g['kind']],leap=g['leap'],r=g['r'],len=g['len'],w=g['w'],ang=g['ang'],inner=g['inner'],marks=len(g.get('marks',[])),pil=g.get('pil'),wind=g['wind'],
                   hurt=max(rows[j].get('hurt',0) for j in idx if 0<=tm[idx.index(j)]<=2) if idx else 0,mv=r0.get('mv'),live=r0.get('live'),tr=[rows[j]['tr'] for j in idx],ts=[rows[j]['ts'] for j in idx],tm=tm.tolist(),area=area.tolist(),en=en.tolist(),
                   veil=[rows[j]['veil'] for j in idx],seen=seen,miss=r0.get('miss'),every=r0.get('every'),dc=[(rows[j].get('dcA'),rows[j].get('dcB'),rows[j].get('dcE'),rows[j].get('up')) for j in idx if rows[j]['veil']>0],art=r0['art'],cnt=[rows[j]['cnt'] for j in idx],arts=sorted(set(k for j in idx for k in rows[j]['art'])),state0=g['st'],nshape=len(S))
            if pic and idx:  # 눈으로 볼 화면 (도구의 답은 안 적음): 맞는 순간 실제 화면+예고 줄, 막 걷은 화면, 0.1초 뒤 막 걷은 화면. 그림이 없다고 답한 것도 남긴다
                os.makedirs(pic+'/eye',exist_ok=True); tiles=[]
                j0=min(idx,key=lambda j:abs(rows[j]['n']-r0['n']-1)); j6=min(idx,key=lambda j:abs(rows[j]['n']-r0['n']-7)); jb=min(idx,key=lambda j:abs(rows[j]['n']-r0['n']+12))
                for q,(j,cl,ln) in enumerate([(jb,1,0),(j0,0,1),(j0,1,0),(j6,1,0)]):
                    f=rows[j]['f']; z=(C[vi[f]] if cl and f in vi else A[f]).copy()
                    if ln:
                        dx=round(r0['xf'][4]-rows[j]['xf'][4]); dy=round(r0['xf'][5]-rows[j]['xf'][5]); cs,_=cv2.findContours(sh(T.astype(np.uint8),-dx,-dy),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); cv2.drawContours(z,cs,-1,(0,255,255),2)
                    tiles.append(z[200:1480])
                cv2.imencode('.jpg',cv2.resize(np.hstack(tiles),None,fx=.4,fy=.4,interpolation=cv2.INTER_AREA))[1].tofile(f"{pic}/eye/{head['boss']}_{head['id']}_{hn}.jpg")
            if pic and idx and os.path.isdir(pic):  # 맞는 순간 실제 화면 그대로 (720x1680): 0·1·4틀
                os.makedirs(pic+'/hit',exist_ok=True)
                for w in (0,1,4):
                    j=min(idx,key=lambda j:abs(rows[j]['n']-r0['n']-w)); cv2.imencode('.jpg',A[rows[j]['f']],[1,95])[1].tofile(f"{pic}/hit/{head['boss']}_{head['id']}_{hn}_{w}.jpg")
            if pk>=80:
                at=[i for i in range(len(tm)) if 0<=tm[i]<=2]
                b0=max(at,key=lambda i:area[i]) if at else int(area.argmax())
                o['on']=int(tm[np.argmax(area>=.1*pk)]); o['peak_t']=int(tm[int(area.argmax())]); o['hit_frac']=float(area[b0]/pk)
                o['t85']=int(tm[np.argmax(area>=.85*pk)])
                after=[i for i in range(len(tm)) if i>=int(area.argmax())]
                o['half_t']=int(next((tm[i] for i in after if area[i]<.5*pk),tm[-1])); o['gone_t']=int(next((tm[i] for i in after if area[i]<.1*pk),99))
                st=np.array([m&zone for m in ms]); u=st.any(0); first=np.where(u,st.argmax(0),0)[u]; last=np.where(u,len(st)-1-st[::-1].argmax(0),0)[u]
                o['fills']=[round(float((m&T).sum()/max(T.sum(),1)),3) for m in ms]; p=st[b0][u]; f1=tm[first][p]; l1=tm[last][p]
                if len(f1)>200:
                    o['draw_spread']=float(np.percentile(f1,90)-np.percentile(f1,10)); o['dry_spread']=float(np.percentile(l1,90)-np.percentile(l1,10))
                    o['dry_corr']=float(np.corrcoef(f1,l1)[0,1]) if f1.std()>0 and l1.std()>0 else 0.
                    yy,xx=np.where(u); yy=yy[p]; xx=xx[p]; k=slice(None,None,max(1,len(xx)//4000)); M=np.c_[xx[k]-xx.mean(),yy[k]-yy.mean(),np.ones(len(xx[k]))]
                    def lin(t):
                        t=t[k].astype(float)
                        if t.std()<1e-6: return 0.,0.,0.
                        c=np.linalg.lstsq(M,t,rcond=None)[0]; return float(1-((t-M@c)**2).sum()/((t-t.mean())**2).sum()),float(c[0]),float(c[1])
                    o['draw_dir']=lin(f1); o['dry_dir']=lin(l1)
                # 맞는 순간 그림
                j=idx[b0]; f=rows[j]['f']; dx=round(r0['xf'][4]-rows[j]['xf'][4]); dy=round(r0['xf'][5]-rows[j]['xf'][5])
                def solid(i):  # 몸통: 둘레로 번진 옅은 빛은 채움·크기에서 뺀다 (가장 진한 데의 35%부터)
                    g=rows[idx[i]]['f']; z=sh(diff(*((C[vi[g]],D[vi[g]]) if g in vi else (A[g],B[g]))),round(r0['xf'][4]-rows[idx[i]]['xf'][4]),round(r0['xf'][5]-rows[idx[i]]['xf'][5])); w=ms[i]&zone
                    return ms[i]&(z>=.35*np.percentile(z[w],90)) if w.any() else ms[i]
                sc=abs(r0['xf'][0]); m=clean(solid(b0)); o['body']=body(m,sc)
                aft=[i for i in range(len(tm)) if 0<=tm[i]<=15]; b1=max(aft,key=lambda i:area[i]) if aft else b0; m1=clean(solid(b1)); o['body_pk']=body(m1,sc); o['pk_after']=int(tm[b1])
                o['sizes_pk']=[size(s,wx,wy,m1,vis) for s in S]; o['tell_px']=int(T.sum()); o['fill']=float((m&T).sum()/max(T.sum(),1)); o['fill_pk']=float((m1&T).sum()/max(T.sum(),1)); o['spill']=float((m1&~T).sum()/max(m1.sum(),1))
                sz=[size(s,wx,wy,m,vis) for s in S]; o['sizes']=sz; o['shape']=[s[0] for s in S]
                mz=m&zone
                if mz.sum()>60:
                    a,bb=A[f],B[f]; ya,yb=[sh(Y(z),dx,dy) for z in(a,bb)]; dv=np.abs(ya-yb)[mz]; o['dY_seen']=float(dv.mean()); o['dY_seen_top']=float(np.percentile(dv,75)); o['dC_seen']=float(sh(diff(a,bb),dx,dy)[mz].mean()); o['bgY_seen']=float(yb[mz].mean()); o['sign']=float((ya-yb)[mz].mean())
                    if f in vi:
                        a,bb=C[vi[f]],D[vi[f]]; ya,yb=[sh(Y(z),dx,dy) for z in(a,bb)]
                    dv=np.abs(ya-yb)[mz]; o['dY_clear']=float(dv.mean()); o['dY_clear_top']=float(np.percentile(dv,75)); o['dC_clear']=float(sh(diff(a,bb),dx,dy)[mz].mean()); o['bgY']=float(yb[mz].mean())
                    wp,kp=f'{b}_w_{f:04d}.png',f'{b}_k_{f:04d}.png'
                    if not os.path.exists(wp):
                        c=[q for q in rows[h:h+4] if q.get('still')]; 
                        if c: f=c[0]['f']; wp,kp=f'{b}_w_{f:04d}.png',f'{b}_k_{f:04d}.png'
                    if os.path.exists(wp):
                        w=cv2.imdecode(np.fromfile(wp,np.uint8),1).astype(float); kk=cv2.imdecode(np.fromfile(kp,np.uint8),1).astype(float)
                        al=sh(np.clip(1-(w-kk).mean(2)/255,0,1),dx,dy); am=al>.08
                        o['alpha']=float(al[mz&am].mean()) if (mz&am).any() else 0.; o['alpha_top']=float(np.percentile(al[mz&am],75)) if (mz&am).any() else 0.
                        o['hid']=float(1-(ms[b0]&am&zone).sum()/max((am&zone).sum(),1))
                    if pic:
                        os.makedirs(pic,exist_ok=True); im=A[rows[j]['f']].copy(); cs,_=cv2.findContours(sh(T.astype(np.uint8),-dx,-dy),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); cv2.drawContours(im,cs,-1,(0,255,255),2)
                        im2=im if f not in vi else C[vi[rows[j]['f']]].copy() if rows[j]['f'] in vi else im
                        mm=np.where(sh(mz,-dx,-dy)[...,None],np.array([80,220,80],np.uint8),(B[rows[j]['f']]*.5).astype(np.uint8)).astype(np.uint8)
                        cv2.imencode('.jpg',cv2.resize(np.hstack([im,im2,mm]),None,fx=.33,fy=.33,interpolation=cv2.INTER_AREA))[1].tofile(f"{pic}/{head['boss']}_{head['id']}_{hn}.jpg")
            res.append(o)
            print(head['id'],hn,o['name'],o['kind'],'넓이',pk,'켜짐',o.get('on'),'정점',o.get('peak_t'),'맞는몫',round(o.get('hit_frac',0),2),'크기',[(round(x['w'],2),round(x['l'],2),round(x['cov'],2)) if x else None for x in o.get('sizes',[])],'dY',round(o.get('dY_seen',0)),round(o.get('dY_clear',0)),'a',round(o.get('alpha',0),2))
    json.dump(res,open(out,'w',encoding='utf8'),ensure_ascii=False)
if __name__=='__main__': run(sys.argv[1],sys.argv[2],sys.argv[3] if len(sys.argv)>3 else None)
