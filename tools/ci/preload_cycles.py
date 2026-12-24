# scc.py <저장소> [--edges]: "읽는 동안 물리는 고리" 찾기.
# 스크립트가 preload한 자료(.tres/.tscn)가, 그 자료가 읽히는 데 필요한 스크립트를 거쳐 다시 preload한 스크립트로 돌아오는 것.
# 두 가지 이음: 이름(class_name)으로 부름 = 약함(스크립트끼리는 엔진이 견딤), preload한 자료 = 셈(자료는 스크립트가 다 읽혀 있어야 함).
import re,os,sys,collections
os.chdir(sys.argv[1]); files={}; cls={}; auto=re.findall(r'^(\w+)="\*?res://([^"]+)"',open('project.godot',encoding='utf8').read(),re.M)
for d in('scripts','addons'):
    for p,_,fs in os.walk(d):
        for f in fs:
            if f.endswith('.gd'):
                q=(p+'/'+f).replace('\\','/'); t=open(q,encoding='utf8',errors='replace').read(); files[q]=re.sub(r'"""[\s\S]*?"""','','\n'.join(re.sub(r'(?<!["\w&])#.*$','',l) for l in t.split('\n')))
                m=re.search(r'^class_name (\w+)',t,re.M)
                if m: cls[m[1]]=q
for n,p in auto: cls.setdefault(n,p)
resc={}
def res(q):
    if q not in resc:
        resc[q]=[r for r in re.findall(r'path="res://([^"]+\.(?:gd|tres|tscn))"',open(q,encoding='utf8',errors='replace').read())] if os.path.exists(q) else []
    return resc[q]
dep={}
def deps(q):
    if q in dep: return dep[q]
    o={}
    if q.endswith('.gd') and q in files:
        t=re.sub(r'"[^"\n]*"',lambda m:m[0] if m[0].startswith('"res://') else '""',files[q])
        for w in set(re.findall(r'\b[A-Z]\w+\b',t)):
            if w in cls and cls[w]!=q: o[cls[w]]='이름'
        for r in re.findall(r'preload\("res://([^"]+)"\)',t):
            if r.endswith(('.gd','.tres','.tscn')): o[r]='preload'
        m=re.search(r'^extends "res://([^"]+)"',t,re.M)
        if m: o[m[1]]='이름'
    elif q.endswith(('.tres','.tscn')):
        for r in res(q): o[r]='자료'
    dep[q]=o; return o
# 강한 이음 요소
sys.setrecursionlimit(100000); idx={};low={};st=[];on=set();comp={};n=[0]
def run(v):
    work=[(v,iter(deps(v)))]; idx[v]=low[v]=n[0]; n[0]+=1; st.append(v); on.add(v)
    while work:
        x,it=work[-1]; go=False
        for y in it:
            if y not in idx: idx[y]=low[y]=n[0]; n[0]+=1; st.append(y); on.add(y); work.append((y,iter(deps(y)))); go=True; break
            elif y in on: low[x]=min(low[x],idx[y])
        if go: continue
        work.pop()
        if work: low[work[-1][0]]=min(low[work[-1][0]],low[x])
        if low[x]==idx[x]:
            c=[]
            while True:
                y=st.pop(); on.discard(y); c.append(y)
                if y==x: break
            for y in c: comp[y]=x
            sizes[x]=c
sizes={}
for q in list(files):
    if q not in idx: run(q)
big=max(sizes.values(),key=len); print('가장 큰 덩어리:',len(big),'파일')
bad=[(q,r) for q in files for r,k in deps(q).items() if k=='preload' and r.endswith(('.tres','.tscn')) and comp.get(r)==comp.get(q)]
print('고리 안의 자료 preload:',len(bad))
for q,r in sorted(bad): print(' ',q,'->',r)
