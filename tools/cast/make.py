"""모양 만드는 연장들"""
from lib import *
import scipy.spatial as sps
V=lambda *a: np.array(a,float)
def clip(p,f):
    """f(P)>0인 쪽만 남기고 경계에서 삼각형을 자른다"""
    d=f(p.P); d=np.where(abs(d)<1e-6,1e-6,d); A={k:getattr(p,k) for k in ('P','uv','ink','sn','inkn') if getattr(p,k) is not None}; W=np.zeros((len(p.P),17 if p.bones.max()<17 else p.bones.max()+1)); np.put_along_axis(W,p.bones,0,1); np.add.at(W,(np.arange(len(W))[:,None],p.bones),p.w); A['W']=W; n=len(p.P); ex={k:[] for k in A}; mk={k:[] for k in p.morph}; memo={}; F=[]
    def cut(a,b):
        k=(min(a,b),max(a,b))
        if k not in memo:
            t=d[a]/(d[a]-d[b]); memo[k]=n+len(memo)
            for q in A: ex[q].append(A[q][a]*(1-t)+A[q][b]*t)
            for q in mk: mk[q].append(p.morph[q][a]*(1-t)+p.morph[q][b]*t)
        return memo[k]
    for t in p.F:
        s=d[t]>0; c=s.sum()
        if c==3: F.append(t)
        elif c:
            i=int(np.argmax(s)) if c==1 else int(np.argmin(s)); a,b,e=t[i],t[(i+1)%3],t[(i+2)%3]; x,y=cut(a,b),cut(a,e)
            if c==1: F.append([a,x,y])
            else: F+= [[x,b,e],[x,e,y]]
    for k in A: A[k]=np.concatenate([A[k],np.array(ex[k]).reshape(-1,*A[k].shape[1:])]) if ex[k] else A[k]
    for k in mk: p.morph[k]=np.concatenate([p.morph[k],np.array(mk[k]).reshape(-1,3)]) if mk[k] else p.morph[k]
    W=A.pop('W'); o=np.argsort(-W,1)[:,:4]; p.bones=o; p.w=np.take_along_axis(W,o,1)
    for k in A: setattr(p,k,A[k])
    p.F=np.array(F,int).reshape(-1,3); return trim(p)
def parts_of(F,inv):
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
    f=inv[F]; m=inv.max()+1; return connected_components(sp.coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(m,m)),False)[1][f[:,0]]
def loft(rows,closed=True,caps=True):
    """고리들을 이어 겉면을 만든다. rows: (고리, 점, 3)"""
    R=np.asarray(rows,float); m,n=R.shape[:2]; P=R.reshape(-1,3); F=[]
    for i in range(m-1):
        for j in range(n if closed else n-1):
            a=i*n+j; b=i*n+(j+1)%n; F+=[[a,a+n,b+n],[a,b+n,b]]
    P=list(P)
    if caps and closed:
        for r,o in ((0,1),(m-1,0)):
            c=len(P); P.append(R[r].mean(0))
            for j in range(n):
                a=r*n+j; b=r*n+(j+1)%n; F.append([c,a,b] if o else [c,b,a])
    P=np.array(P); F=np.array(F); inv=weld(P,1e-6); k=(inv[F[:,0]]!=inv[F[:,1]])&(inv[F[:,1]]!=inv[F[:,2]])&(inv[F[:,2]]!=inv[F[:,0]]); return P,F[k]
def face_out(P,F):
    """겉이 바깥을 보게 뒤집는다(부피가 양수)"""
    P=P-P.mean(0); a,b,c=P[F[:,0]],P[F[:,1]],P[F[:,2]]; return F if (np.cross(a,b)*c).sum()>0 else F[:,::-1]
def spline(pts,n):
    from scipy.interpolate import CubicSpline,PchipInterpolator
    p=np.array(pts,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p[:,:3],axis=0),axis=1))]; t/=t[-1]; u=np.linspace(0,1,n); return np.concatenate([CubicSpline(t,p[:,:3])(u) if len(p)>2 else np.stack([np.interp(u,t,p[:,i]) for i in range(3)],1),PchipInterpolator(t,p[:,3:])(u)],1) if p.shape[1]>3 else CubicSpline(t,p)(u)
def sweep(path,sec,up,n=None,twist=None):
    """길 path=(x,y,z,너비,두께)을 따라 단면 sec(각 점의 (너비쪽, 두께쪽))을 끈다. up: 두께가 향하는 쪽(점 또는 함수)"""
    C=path[:,:3]; T=nrm(np.gradient(C,axis=0)); rows=[]
    for i,c in enumerate(C):
        u=up(c) if callable(up) else np.asarray(up,float); u=u-T[i]*(u@T[i]); u/=max(1e-9,np.linalg.norm(u)); s=np.cross(T[i],u)
        if twist is not None: a=twist[i]; u,s=u*np.cos(a)+s*np.sin(a),s*np.cos(a)-u*np.sin(a)
        rows.append(c+s*sec[:,:1]*path[i,3]+u*sec[:,1:]*path[i,4])
    return np.array(rows)
def ring(n,p=2.): a=np.arange(n)*2*np.pi/n; c,s=np.cos(a),np.sin(a); return np.stack([np.sign(c)*abs(c)**(2/p),np.sign(s)*abs(s)**(2/p)],1)
def solid(P,F,b,w=None,**k):
    F=face_out(P,F); B,W=one(P,b) if w is None else (b,w); p=Part(P,F,B,W,**k); p.sn=smooth_n(p.P,p.F); return p
def sdf(f,lo,hi,h,tris,b=0,**k):
    from skimage.measure import marching_cubes; import fast_simplification as fs
    lo,hi=np.array(lo,float),np.array(hi,float); n=np.ceil((hi-lo)/h).astype(int)+1; g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*h for i in range(3)],indexing='ij'),-1).reshape(-1,3).astype(np.float32); D=np.concatenate([f(g[i:i+400000]) for i in range(0,len(g),400000)]).reshape(n)
    P,F,_,_=marching_cubes(D,0.,spacing=(h,)*3); P=P+lo
    if tris and len(F)>tris: P,F=fs.simplify(P.astype(np.float32),F.astype(np.int32),target_count=tris)
    P=np.asarray(P,float); e=1e-3
    for _ in range(2): # 겉면에 다시 붙인다
        G=np.stack([f((P+np.eye(3)[i]*e).astype(np.float32))-f((P-np.eye(3)[i]*e).astype(np.float32)) for i in range(3)],1)/(2*e); d=f(P.astype(np.float32)); P=P-nrm(G)*np.clip(d,-h,h)[:,None]
    return solid(P,np.asarray(F,int),b,**k)
# 거리 함수
def ell(c,r,R=None):
    c=np.asarray(c,np.float32); r=np.asarray(r,np.float32)
    def f(p): q=p-c; q=q if R is None else q@R.astype(np.float32); a=np.linalg.norm(q/r,axis=1); b=np.linalg.norm(q/(r*r),axis=1); return a*(a-1)/np.maximum(b,1e-6)
    return f
def cone(a,b,r0,r1):
    a=np.asarray(a,np.float32); b=np.asarray(b,np.float32); d=b-a; L=d@d
    def f(p): t=np.clip(((p-a)@d)/L,0,1); return np.linalg.norm(p-a-t[:,None]*d,axis=1)-(r0+(r1-r0)*t)
    return f
def curve(pts,n=12):
    q=spline(np.array(pts,float),n); return U(*[cone(q[i,:3],q[i+1,:3],q[i,3],q[i+1,3]) for i in range(n-1)])
def box(c,s,r=.01,R=None):
    c=np.asarray(c,np.float32); s=np.asarray(s,np.float32)/2-r
    def f(p): q=p-c; q=q if R is None else q@R.astype(np.float32); q=abs(q)-s; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
    return f
def U(*f): return lambda p: np.min([g(p) for g in f],0)
def SU(k,*f):
    def g(p):
        d=f[0](p)
        for q in f[1:]: e=q(p); h=np.clip(.5+.5*(e-d)/k,0,1); d=e*(1-h)+d*h-k*h*(1-h)
        return d
    return g
def sub(a,b,k=.01):
    def g(p): d=a(p); e=-b(p); h=np.clip(.5-.5*(d-e)/k,0,1); return d*(1-h)+e*h+k*h*(1-h)
    return g
def both(a,b): return lambda p: np.maximum(a(p),b(p))
def flip(f,ax): 
    s=np.ones(3,np.float32); s[ax]=-1; return lambda p: f(p*s)
def sym(f,ax=0): return lambda p: f(np.concatenate([p[:,:ax],abs(p[:,ax:ax+1]),p[:,ax+1:]],1))
def rot(ax,a):
    x,y,z=np.asarray(ax,float)/np.linalg.norm(ax); c,s=np.cos(a),np.sin(a); t=1-c; return np.array([[t*x*x+c,t*x*y-s*z,t*x*z+s*y],[t*x*y+s*z,t*y*y+c,t*y*z-s*x],[t*x*z-s*y,t*y*z+s*x,t*z*z+c]])
def stick(p,*src,n=3):
    """가까운 몸의 뼈 무게를 옮겨 붙인다"""
    Q=np.concatenate([s.P for s in src]); B=np.concatenate([s.bones for s in src]); W=np.concatenate([s.w for s in src]); d,i=sps.cKDTree(Q).query(p.P,k=n); k=1/(d+1e-4); k/=k.sum(1,keepdims=True); m=max(17,B.max()+1); X=np.zeros((len(p.P),m))
    for j in range(n): np.add.at(X,(np.arange(len(X))[:,None],B[i[:,j]]),W[i[:,j]]*k[:,j:j+1])
    o=np.argsort(-X,1)[:,:4]; p.bones=o; p.w=np.take_along_axis(X,o,1); return p
def setw(p,X): o=np.argsort(-X,1)[:,:4]; p.bones=o; p.w=np.take_along_axis(X,o,1); return p
# 칠하기
def hx(s): return np.array([int(s[i:i+2],16)/255 for i in (0,2,4)])
def flat(c,a=.5): c=np.r_[hx(c),a]; return lambda P,N,uv,f: np.tile(c,(len(P),1))
class Paint:
    def __init__(s,n,c): s.c=np.zeros((n,4)); s.c[:,:3]=hx(c); s.c[:,3]=.5
    def on(s,d,c,aa=.0016,a=None):
        """d<0인 곳을 칠한다"""
        m=np.clip(.5-d/aa,0,1)[:,None]; s.c[:,:3]=s.c[:,:3]*(1-m)+hx(c)*m
        if a is not None: s.c[:,3:]=s.c[:,3:]*(1-m)+a*m
        return s
    def shade(s,d,a=.30,aa=.0016): m=np.clip(.5-d/aa,0,1); s.c[:,3]=np.minimum(s.c[:,3],s.c[:,3]*(1-m)+a*m); return s
def poly(x,y,pts):
    """다각형까지의 거리(안쪽이 음수)"""
    P=np.array(pts,float); ins=np.zeros(len(x),bool); d=np.full(len(x),9.)
    for i in range(len(P)): a,b=P[i],P[i-1]; e=b-a; w0=x-a[0]; w1=y-a[1]; t=np.clip((w0*e[0]+w1*e[1])/(e@e),0,1); d=np.minimum(d,(w0-e[0]*t)**2+(w1-e[1]*t)**2); ins^=((a[1]>y)!=(b[1]>y))&(x<(b[0]-a[0])*(y-a[1])/(b[1]-a[1]+1e-12)+a[0])
    return np.where(ins,-1,1)*np.sqrt(d)
BOLT=np.array([(.16,.5),(-.34,-.08),(-.05,-.08),(-.16,-.5),(.34,.12),(.06,.12),(.34,.5)])
