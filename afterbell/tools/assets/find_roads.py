"""Finds the gentlest way for each new road over the dumped land (0.15.0zzb, F113).

  find_roads.py DUMPS PLACES ROADS
DUMPS: the folder with h.f32 (768 x 768 heights over 6,144 m, as dump_heights.gd writes);
PLACES: a Python list of (name, (x, z), radius): the flattest spot near each is printed;
ROADS: a Python list of ((x, z), (x, z)): each road's points are printed.
"""
import ast
import numpy as np,heapq,math,sys
S=sys.argv[1]; n=256; half=3072; m=2*half/n
h=np.fromfile(S+'/h.f32','f4').reshape(768,768)[1::3,1::3]
def bl(a):
    p=np.pad(a,1,'edge');return (p[:-2,1:-1]+p[2:,1:-1]+p[1:-1,:-2]+p[1:-1,2:]+2*a)/6
for _ in range(3): h=bl(h)
def c(p): return (int((p[1]+half)/m),int((p[0]+half)/m))
def w(q): return ((q[1]+.5)*m-half,(q[0]+.5)*m-half)
RIV=[(-1800,-1300),(-1250,-900),(-700,-250),(-260,120),(120,260),(600,620),(1200,1180),(1800,1700)]
wet=np.zeros((n,n),bool)
zz,xx=np.mgrid[0:n,0:n]; X=(xx+.5)*m-half; Z=(zz+.5)*m-half
for a,b in zip(RIV,RIV[1:]):
    a=np.array(a,float);b=np.array(b,float);d=b-a;t=np.clip(((X-a[0])*d[0]+(Z-a[1])*d[1])/(d@d),0,1)
    wet|=np.hypot(X-a[0]-t*d[0],Z-a[1]-t*d[1])<60
used=np.zeros((n,n),bool)
def route(a,b):
    a,b=c(a),c(b); D={a:0};P={};Q=[(0,a)]
    N=[(i,j) for i in range(-2,3) for j in range(-2,3) if math.gcd(i,j)==1]
    while Q:
        d,q=heapq.heappop(Q)
        if q==b: break
        if d>D[q]: continue
        for i,j in N:
            r=(q[0]+i,q[1]+j)
            if not(6<r[0]<n-6 and 6<r[1]<n-6): continue
            L=math.hypot(i,j)*m; g=abs(h[r]-h[q])/L
            k=L*(1+ 1.2*(g/.3)**4 + (40*(g-.42) if g>.42 else 0))
            if wet[r]: k*=30
            if used[r]: k*=.35
            v=d+k
            if v<D.get(r,1e18): D[r]=v;P[r]=q;heapq.heappush(Q,(v,r))
    o=[b]
    while o[-1]!=a:o.append(P[o[-1]])
    o=o[::-1]
    for q in o: used[q]=True
    return o
def simp(o,eps):
    pts=[w(q) for q in o]
    def rec(i,j):
        a,b=np.array(pts[i]),np.array(pts[j]);best=0;k=0
        for t in range(i+1,j):
            p=np.array(pts[t]);d=b-a;u=np.clip((p-a)@d/(d@d),0,1);e=np.hypot(*(p-a-u*d))
            if e>best:best,k=e,t
        return rec(i,k)[:-1]+rec(k,j) if best>eps else [pts[i],pts[j]]
    return rec(0,len(pts)-1)
def spot(near,r,rad):
    best=None
    for z in range(max(30,c((0,near[1]-rad))[0]),min(n-30,c((0,near[1]+rad))[0])):
        for x in range(max(30,c((near[0]-rad,0))[1]),min(n-30,c((near[0]+rad,0))[1])):
            k=int(r*1.5/m); a=h[z-k:z+k+1,x-k:x+k+1]; s=a.std()+abs(math.hypot(*(np.array(w((z,x)))-near)))*.004
            if best is None or s<best[0]: best=(s,w((z,x)),float(h[z,x]),float(a.max()-a.min()))
    return best
for name,near,r in ast.literal_eval(sys.argv[2]): print(name,spot(near,r,220))
for a,b in ast.literal_eval(sys.argv[3]):
    o=route(a,b); s=simp(o,13); H=[h[q] for q in o]
    g=[abs(H[i+1]-H[i])/(math.hypot(o[i+1][0]-o[i][0],o[i+1][1]-o[i][1])*m) for i in range(len(o)-1)]
    print(a,b,'len',round(len(o)*m),'bends',len(s),'maxgrade',round(max(g),2),'over.45',sum(x>.45 for x in g),'|',", ".join(f"Vector2({x:.0f}, {z:.0f})" for x,z in s[1:-1]))
