"""영웅 기술: python anh.py <폴더들…>"""
import sys,glob,json,numpy as np,cv2
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from an import *
def go(ds,out):
    res=[]
    for d in ds:
        for jp in sorted(glob.glob(d+'/**/h_*.jsonl',recursive=True)):
            ls=[json.loads(x) for x in open(jp,encoding='utf8') if x.strip()]; head,rows=ls[0],ls[1:]
            b=jp[:-6]; A,B=Seq(b+'_A.mp4'),Seq(b+'_B.mp4'); best=None; ar=[]
            for r in rows:
                f=r['f']; a,bb=A[f],B[f]; m=cv2.morphologyEx((diff(a,bb)>TH).astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8)); m=clean(m); n=int(m.sum()); ar.append(n)
                bo=body(m,abs(r['xf'][0]))
                y,x=np.where(m); 
                if len(x)>60:
                    wx,wy=world(r,x+.5,y+.5); dx=wx-r['p'][0]; dy=wy-r['p'][1]; bo.update(reach=float(np.percentile(np.hypot(dx,dy),98)),wide=float(np.percentile(dx,98)-np.percentile(dx,2)),tall=float(np.percentile(dy,98)-np.percentile(dy,2)),dY=float(np.abs(Y(a)-Y(bb))[m].mean()))
                if best is None or n>best[0]: best=(n,r['n'],bo,a.copy())
                A.drop(f);B.drop(f)
            nm,slot,spec,props,cards=head['tag'].split('|')[:5]; o=dict(id=head['id'],name=nm,slot=slot,spec=spec,props=json.loads(props),cards=cards,peak_n=best[1],**best[2]); res.append(o)
            cv2.imencode('.jpg',cv2.resize(best[3],None,fx=.33,fy=.33,interpolation=cv2.INTER_AREA))[1].tofile(f"{PIC}/h_{head['id']}.jpg")
            z=o['sc'] or 1; print(nm,spec,'정점틀',best[1],'넓이(세계)',round(o['area']/z/z),'두께',round(o['thick']/z),'긴',round(o['long']/z),'짧',round(o['short']/z),'끝',round(o.get('reach',0)),'배율',round(z,3),cards[-90:],{k:v for k,v in o['props'].items() if v})
    json.dump(res,open(out,'w',encoding='utf8'),ensure_ascii=False)
PIC=sys.argv[3]; go([sys.argv[2]],sys.argv[1])
