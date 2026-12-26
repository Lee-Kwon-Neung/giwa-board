"""파트너를 빚는 연장: 이음새 없는 몸, 3차원으로 칠하는 무늬, 얼굴에 붙는 눈과 입 그림."""
from make import *; from pack import pack; import cairocffi as cairo, cv2
def capsule(p,a,b):
    a=np.asarray(a,float); b=np.asarray(b,float); d=b-a; L=max(d@d,1e-9); t=np.clip(((p-a)@d)/L,0,1); return np.linalg.norm(p-a-t[:,None]*d,axis=1)
def skinw(p,segs,soft=.05,n=17):
    """segs: [(뼈, a, b, 굵기)] 가까운 뼈일수록 세게"""
    D=np.full((len(p.P),n),9.)
    for b,a,c,r in segs: D[:,b]=np.minimum(D[:,b],capsule(p.P,a,c)-r)
    m=D.min(1,keepdims=True); W=np.exp(-((D-m)/soft)**1.5); W[W<.02]=0; W/=W.sum(1,keepdims=True); W=relax(p.P,p.F,W,3); return setw(p,W/W.sum(1,keepdims=True))
def grad(f,P,e=2e-3): I=np.eye(3); return nrm(np.stack([f((P+I[i]*e).astype(np.float32))-f((P-I[i]*e).astype(np.float32)) for i in range(3)],1))
def cast_to(f,o,d,far=2.):
    """점 o에서 d 쪽으로 가다 겉면을 만나는 자리"""
    t=np.zeros(len(o))
    for _ in range(80): t+=np.clip(f((o+d*t[:,None]).astype(np.float32)),-.05,.1)*.8
    return o+d*t[:,None],t<far
def mark(pts,n=10):
    """끝이 뾰족한 줄무늬: (x,y,z,굵기)를 잇는다"""
    return curve(pts,n)
def snap(f,pts,it=6):
    """무늬의 뼈대를 겉면에 붙인다"""
    q=np.array(pts,float)
    for _ in range(it): q[:,:3]-=grad(f,q[:,:3])*f(q[:,:3].astype(np.float32))[:,None]*.9
    return q
def stripeset(f,L,n=10):
    """줄무늬 여럿을 겉면에 붙여 좌우로 칠한다. 가까운 것만 재서 빠르다"""
    C=[]
    for q in L:
        q=spline(np.array(q,float),n); q=snap(f,q); q=np.concatenate([q[:,:3],np.maximum(q[:,3:],0)],1); C.append(q)
    return msym(U(*[U(*[cone(q[i,:3],q[i+1,:3],q[i,3],q[i+1,3]) for i in range(n-1)]) for q in C]))
def msym(f): return lambda P: f(np.concatenate([abs(P[:,:1]),P[:,1:]],1).astype(np.float32))
def tri_wave(t): return abs((t%1)-.5)*4-1
class Beast:
    def __init__(s,id): s.id=id; s.parts=[]; s.rig=None
    def add(s,p,kind=6,ink=1.,paint=None,dens=1.,ball=0,ballc=None,rx=3,**k):
        p.kind=kind; p.ink=p.ink*ink; p.dens=dens; p.paint=paint or p.paint; n=smooth_n(p.P,p.F); p.inkn=n
        if p.sn is None or not getattr(p,'keepn',False): p.sn=nrm(relax(p.P,p.F,n,rx)) if rx else n
        if ball: p.sn=nrm(p.sn*(1-ball)+nrm(p.P-np.asarray(ballc))*ball)
        for a,v in k.items(): setattr(p,a,v)
        s.parts.append(p); return p
    def decal(s,f,c,d,size,img,off,morph=None,b=1,up=(0,1,0),grid=(14,14),kind=3,key=None,px=(256,256),mirror=False,extra=None,shift=None):
        """겉면에 붙는 그림. morph를 주면 평소에는 숨어 있다가 그 이름이 1이 되면 나타난다('-이름'이면 반대)"""
        c=np.asarray(c,float); d=nrm(np.asarray(d,float)); x=nrm(np.cross(np.asarray(up,float),d)); y=np.cross(d,x); u,v=np.meshgrid(np.linspace(-.5,.5,grid[0]),np.linspace(-.5,.5,grid[1])); u=u.ravel(); v=v.ravel(); O=c+d*.6+np.outer(u*size[0],x)+np.outer(v*size[1],y); P,_=cast_to(f,O,-np.tile(d,(len(O),1))); n=grad(f,P); P=P+n*off
        F=[]; W=grid[0]
        for j in range(grid[1]-1):
            for i in range(W-1): a=j*W+i; F+=[[a,a+1,a+W+1],[a,a+W+1,a+W]]
        uv=np.stack([.5+(u if not mirror else -u),.5-v],1); B,w=one(P,b); p=Part(P,F,B,w,None,uv); p.sn=nrm(n*.4+nrm(P-(c-d*.3))*.6); p.keepn=True; p.inkn=n
        hide=(c-d*.12)-P
        if morph:
            if morph[0]=='-': p.morph[morph[1:]]=hide
            else: p.morph[morph]=-hide; p.P=np.tile(c-d*.12,(len(P),1)).astype(float); p.P+=0
        if shift: # 눈동자가 움직이는 방향
            p.morph['LookX']=np.tile(x*shift[0],(len(P),1)); p.morph['LookY']=np.tile(y*shift[1],(len(P),1))
        def paint(P_,N,uv_,_):
            h,w_=img.shape[:2]; n_=len(uv_); H=(n_+1023)//1024; m=np.zeros((H*1024,2),np.float32); m[:n_]=np.stack([uv_[:,0]*w_-.5,uv_[:,1]*h-.5],1); return cv2.remap(img.astype(np.float32),m.reshape(H,1024,2),None,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(-1,4)[:n_]
        p.paint=paint; p.atlas=(px[0],px[1],key or id(img)); p.kind=kind; p.ink[:]=0; p.nohit=True
        s.parts.append(p); return p
    def lock(s,pts,wd,tk,up,b,col,b2=None,n=7,prof=(.75,1.,.95,.7,.38,0),kind=6,ink=1.,cen=None,fade=None,gloss=False,sh=.45,sec=None):
        SEC=np.array([(-1,0),(-.6,.55),(0,.95),(.6,.55),(1,0),(.5,-.45),(-.5,-.45)],float) if sec is None else sec
        q=spline(np.array(pts,float),n); u=np.linspace(0,1,n); pr=np.interp(u,np.linspace(0,1,len(prof)),prof); pth=np.concatenate([q[:,:3],(pr*wd)[:,None],(pr**.8*tk)[:,None]],1); pth[-1,3:]=.0006; P,F=loft(sweep(pth,SEC,up)); p=solid(P,F,b); k=np.r_[np.repeat(u,len(SEC)),0,1]
        if b2 is not None: X=np.zeros((len(P),17)); t=ss(.2,1.,k)*.9; X[:,b]=1-t; X[:,b2]+=t; setw(p,X)
        if cen is not None: p.sn=nrm(p.sn*(1-sh)+nrm(P-np.asarray(cen))*sh)
        p.keepn=True; m=np.r_[np.tile(SEC[:,1],n),0,0]; p.gloss=np.clip(.53+.62*(.42-k)+.05*np.maximum(m,-.2),0,1) if gloss else np.zeros(len(P)); p.ink=p.ink*(1-.5*k**2)
        paint=col if callable(col) else flat(col); p2=s.add(p,2 if gloss else kind,ink,paint,dens=.35); return p2
    def done(s,S=2048):
        T=sum(len(p.F) for p in s.parts); print(s.id,'부품',len(s.parts),'면',T); return pack(s.parts,S)
def svg(w,h,f):
    a=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); c=cairo.Context(a); c.scale(w,h); f(c); b=np.frombuffer(a.get_data(),np.uint8).reshape(h,w,4).astype(np.float32)/255; al=b[...,3:]; rgb=b[...,2::-1]/np.maximum(al,1e-3)
    # 투명한 곳에도 가장자리 색을 번지게 해서 줄였을 때 테두리가 희지 않게 한다
    m=(al[...,0]>.5).astype(np.uint8); _,lab=cv2.distanceTransformWithLabels(1-m,cv2.DIST_L2,3,labelType=cv2.DIST_LABEL_PIXEL); idx=np.zeros((lab.max()+1,3),np.float32); idx[lab[m>0]]=rgb[m>0]; return np.concatenate([np.where((al>.5),rgb,idx[lab]),al],2)
def path(c,pts,close=True):
    """부드러운 곡선"""
    p=np.array(pts,float); n=len(p); c.move_to(*p[0]); R=range(n) if close else range(n-1)
    for i in R:
        a,b=p[i],p[(i+1)%n]; z=p[(i-1)%n] if close or i>0 else a; d=p[(i+2)%n] if close or i<n-2 else b; t1=a+(b-z)/6; t2=b-(d-a)/6; c.curve_to(*t1,*t2,*b)
    if close: c.close_path()
def brush(c,pts,col,w0=.0,w1=1.):
    """붓 선: 점마다 (x,y,굵기)"""
    q=spline(np.array([(x,y,0,w,w) for x,y,w in pts],float),40); T=np.gradient(q[:,:2],axis=0); N=np.stack([-T[:,1],T[:,0]],1); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); L=q[:,:2]+N*q[:,3:4]/2; R=q[:,:2]-N*q[:,3:4]/2; c.new_path(); [c.line_to(*p) for p in np.concatenate([L,R[::-1]])]; c.close_path(); c.set_source_rgb(*hx(col)); c.fill()
def bolt3(o,s,th,R=np.eye(3),pts=None):
    """모서리를 깎은 번개 덩어리"""
    B=np.array(pts if pts is not None else BOLT,float)[::-1]; cen=np.zeros(2); rows=[]
    for z,k in ((-1,.72),(-.35,1.),(.35,1.),(1,.72)): rows.append(np.stack([cen[0]+B[:,0]*(1 if abs(z)<.5 else k),B[:,1]*(1 if abs(z)<.5 else .5+.5*k),np.full(len(B),z*th/s)],1)*s)
    R_=np.array(rows); P=R_.reshape(-1,3); n=len(B); F=[]
    for i in range(3):
        for j in range(n): a=i*n+j; b=i*n+(j+1)%n; F+=[[a,b,b+n],[a,b+n,a+n]]
    # 뚜껑: 오목한 다각형을 귀 자르기로 나눈다
    def ears(pl):
        idx=list(range(n)); T=[]; ar=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); sg=np.sign(sum(pl[i][0]*pl[(i+1)%n][1]-pl[(i+1)%n][0]*pl[i][1] for i in range(n)))
        while len(idx)>3:
            for k in range(len(idx)):
                a,b,c_=idx[k-1],idx[k],idx[(k+1)%len(idx)]
                if ar(pl[a],pl[b],pl[c_])*sg<=0: continue
                if any(all(ar(*t,pl[q])*sg>=0 for t in ((pl[a],pl[b]),(pl[b],pl[c_]),(pl[c_],pl[a]))) for q in idx if q not in (a,b,c_)): continue
                T.append((a,b,c_)); idx.pop(k); break
            else: break
        return T+[tuple(idx)]
    for a,b,c_ in ears(B): F+=[[a,c_,b],[a+3*n,b+3*n,c_+3*n]]
    F=np.array(F); return P@np.asarray(R).T+np.asarray(o),face_out(P,F)
