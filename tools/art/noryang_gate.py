"""노량 좌초 대장선 배경(37): 널다리 폭만큼 난간을 연다. 새로 그리지 않고 같은 원화의 널과 기둥만 옮겨 쓴다.
쓰기: git show 781f38140:assets/backgrounds/noryang_stranded_flagship.png > 원본.png; python noryang_gate.py 원본.png 나온것.png"""
import sys, numpy as np
from PIL import Image,ImageDraw,ImageFilter
f,out=sys.argv[1:3]; im=Image.open(f); src=im.convert('RGB'); A=np.asarray(src).astype(np.float32); O=A.copy()
X0,Y0,WW,HH=600,2260,680,460; W=(slice(Y0,Y0+HH),slice(X0,X0+WW)); gy,gx=np.mgrid[Y0:Y0+HH,X0:X0+WW]
def draw(fn,blur=0):
    aa=4; m=Image.new('L',(WW*aa,HH*aa)); fn(ImageDraw.Draw(m),lambda p:[((x-X0+.5)*aa,(y-Y0+.5)*aa) for x,y in p]); m=m.resize((WW,HH),Image.LANCZOS)
    if blur: m=m.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(m).astype(np.float32)/255.
poly=lambda pts,blur=0: draw(lambda d,t:d.polygon(t(pts),fill=255),blur)
top=lambda x:2367+.2167*(x-740)
bot=lambda x:2517+.208*(x-785)
P=O[W].copy(); S=A[W]
# 1 널: 위 갑판을 널 줄의 기울기를 따라 내려 잇는다
D=150; sl=np.interp(gx,[785,850,890,930,970,1010,1060,1100],[.235,.222,.215,.2,.18,.152,.146,.115])
sx=gx+sl*D; x0=np.floor(sx).astype(int); fr=(sx-x0)[...,None]; F=A[gy-D,x0]*(1-fr)+A[gy-D,x0+1]*fr
def band(img_at,xs): return np.array([img_at(x) for x in xs])
xs=np.arange(790,1096,6)
near=band(lambda x:A[int(top(x))-46:int(top(x))-8,int(x)-14:int(x)+15].mean((0,1)),xs)
cop=band(lambda x:F[int(top(x))-Y0-8:int(top(x))-Y0+34,int(x)-X0-14:int(x)-X0+15].mean((0,1)),xs)
far=np.mean([A[int(bot(x))-60:int(bot(x))-44,x].mean(0) for a,b in ((808,836),(842,872),(968,992),(1000,1022)) for x in range(a,b,4)],0)
g0=np.stack([np.interp(gx,xs,np.convolve(np.pad((near/cop)[:,c],3,'edge'),np.ones(7)/7,'valid')) for c in range(3)],-1)
t=np.clip((gy-top(gx))/(bot(gx)-top(gx)),0,1)[...,None]; dim=1-t*(1-far/near.mean(0))*.6
F=F*g0*dim
soft=poly([(700,top(700)-9),(1200,top(1200)-9),(1200,2700),(700,2700)],2.2)
hard=poly([(765,top(765)-14),(1100,top(1100)-14),(1072,2557),(1037,2550),(1037,bot(1037)),(804,bot(804)),(804,2498),(770,2490)])
m=np.minimum(hard,np.where(gy<top(gx)+6,soft,1))
def contact(cx,cy,rx,ry,k): return 1-k*np.exp(-(np.abs((gx-cx)/rx)**2.2+np.abs((gy-cy-.208*(gx-cx))/ry)**2.2))
F=F*(contact(786,2488,30,13,.55)*contact(1060,2540,30,13,.55)*contact(800,2440,24,60,.22)*contact(1066,2500,24,60,.22))[...,None]
P=P*(1-m[...,None])+F*m[...,None]
# 2 기둥: 큰 기둥을 크기 그대로. 발치에 걸리는 고리는 같은 기둥의 나무결로 덮는다
T=A.copy(); yy,xx=np.mgrid[2588:2624,1276:1318]; r=np.clip(1.6-np.hypot(xx-1296.5,yy-2605)/11.5,0,1)[...,None]; T[2588:2624,1276:1318]=T[2588:2624,1276:1318]*(1-r)+A[2588-34:2624-34,1276+9:1318+9]*r
body=[(1286,2434),(1292,2434),(1364,2449),(1369,2455),(1372,2503),(1367,2509),(1356,2558),(1351,2562),(1322,2664),(1238,2664),(1259,2590),(1272,2541),(1279,2500),(1281,2476)]
left=[(1241,2475),(1280,2481),(1280,2536),(1266,2590),(1254,2612),(1207,2604),(1206,2584),(1220,2577),(1256,2584),(1266,2538),(1241,2519)]
right=[(1364,2496),(1386,2499),(1392,2524),(1386,2531),(1362,2526),(1352,2560),(1342,2597),(1372,2602),(1377,2616),(1372,2628),(1334,2622),(1340,2597),(1352,2550)]
for ox,oy,side,(cy,cx) in ((-552,-119,left,(2489,755)),(-208,-37,right,(2552,1058))):
    q=lambda p:[(x+ox,y+oy) for x,y in p]
    cut=np.clip(cy+.208*(gx-cx)-gy+.5,0,1); pm=np.maximum(poly(q(body))*cut,poly(q(side)))[...,None]
    P=P*(1-pm)+T[Y0-oy:Y0-oy+HH,X0-ox:X0-ox+WW]*pm
    e=q(body); xl,xr=(706,784) if ox<-300 else (1054,1132)
    L=draw(lambda d,t:d.line(t([(xl,cy+.208*(xl-cx)),(xr,cy+.208*(xr-cx))]),fill=230,width=9))[...,None]; P=P*(1-L)+np.array([24,15,12],np.float32)*L
# 3 턱: 또렷한 먹선 하나
pts=[(803,bot(803)+1),(850,bot(850)+.3),(930,bot(930)+1.2),(1000,bot(1000)+.5),(1038,bot(1038)+1)]
L=draw(lambda d,t:d.line(t(pts),fill=255,width=13,joint='curve'))[...,None]; P=P*(1-L)+np.array([26,15,11],np.float32)*L
O[W]=P; r=Image.fromarray(np.clip(np.rint(O),0,255).astype(np.uint8))
r.save(out,optimize=True); df=np.abs(np.asarray(r).astype(int)-A).sum(2)>0; yy,xx=np.where(df); print(im.mode,'바뀐 네모',xx.min(),yy.min(),xx.max(),yy.max(),df.mean())
