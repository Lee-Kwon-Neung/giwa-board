#!/usr/bin/env python3
"""매끈한 몸 굽기: python tools/shapes.py  (numpy, scikit-image, fast-simplification)
둥근 뼈대를 부드럽게 녹여 붙인 덩어리(거리 함수)를 면으로 바꾸고, 뼈 무게를 매겨 game/art/shapes.bin에 담는다.
사람은 앞이 +x, 위 +y, 왼쪽 -z. 파트너와 몬스터는 앞이 +z. 모양은 모두 이 게임을 위해 지은 것이다."""
import numpy as np, json, zlib, os, sys
from skimage.measure import marching_cubes
import fast_simplification as fs
f32=np.float32; V=lambda *a: np.array(a,f32); lib={}; RIGS={}; blob=[]; at=0
# --- 거리 함수: 점 (n,3)을 받아 거리를 준다
def ell(c,r,rot=None):
    c=V(*c); r=V(*r)
    def f(p):
        q=p-c
        if rot is not None: q=q@rot
        a=np.sqrt(((q/r)**2).sum(1))+1e-6; b=np.sqrt(((q/(r*r))**2).sum(1))+1e-6; return a*(a-1)/b
    return f
def cone(a,b,ra,rb=None):
    a=V(*a); b=V(*b); rb=ra if rb is None else rb; d=b-a; L=float(d@d)+1e-9
    def f(p): t=np.clip((p-a)@d/L,0,1); return np.sqrt(((p-a-t[:,None]*d)**2).sum(1))-(ra+(rb-ra)*t)
    return f
def box(c,s,r=.02,rot=None):
    c=V(*c); h=V(*s)/2-r
    def f(p):
        q=p-c
        if rot is not None: q=q@rot
        q=abs(q)-h; return np.sqrt((np.maximum(q,0)**2).sum(1))+np.minimum(q.max(1),0)-r
    return f
def torus(c,n,R,r,flat=1.):
    c=V(*c); n=V(*n); n/=np.linalg.norm(n)
    def f(p): q=p-c; h=q@n; s=np.sqrt(np.maximum((q*q).sum(1)-h*h,0)); return np.sqrt((s-R)**2+(h/flat)**2)-r
    return f
def curve(pts,rs,n=9):
    """여러 점을 지나는 굵기가 변하는 가닥"""
    P=np.array(pts,f32); m=len(P)-1; out=[]
    def cr(t):
        i=min(int(t*m),m-1); u=t*m-i; a,b,c,d=P[max(i-1,0)],P[i],P[i+1],P[min(i+2,m)]; return .5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)
    T=np.linspace(0,1,n+1); R=np.interp(T,np.linspace(0,1,len(rs)),rs); Q=[cr(t) for t in T]
    return U(*[cone(Q[i],Q[i+1],R[i],R[i+1]) for i in range(n)])
def U(*fs_):
    def f(p):
        d=fs_[0](p)
        for g in fs_[1:]: d=np.minimum(d,g(p))
        return d
    return f
def S(k,*fs_):
    def f(p):
        d=fs_[0](p)
        for g in fs_[1:]: e=g(p); h=np.maximum(k-abs(d-e),0)/k; d=np.minimum(d,e)-h*h*k*.25
        return d
    return f
def cut(a,b,k=.01):
    def f(p): d=a(p); e=-b(p); h=np.maximum(k-abs(d-e),0)/k; return np.maximum(d,e)+h*h*k*.25
    return f
def both(a,b): return lambda p: np.maximum(a(p),b(p))
def grow(a,k): return lambda p: a(p)-k
def shell(a,lo,hi): return lambda p: np.maximum(a(p)-hi,lo-a(p))
def bend(a,g): return lambda p: a(p)+g(p)          # 주름
def plane(n,o): n=V(*n)/np.linalg.norm(n); o=V(*o); return lambda p:(p-o)@n
def rot(ax,a):
    x,y,z=V(*ax)/np.linalg.norm(ax); c,s=np.cos(a),np.sin(a); C=1-c
    return np.array([[c+x*x*C,x*y*C-z*s,x*z*C+y*s],[y*x*C+z*s,c+y*y*C,y*z*C-x*s],[z*x*C-y*s,z*y*C+x*s,c+z*z*C]],f32)
def flip(a,ax=2):
    def f(p): q=p.copy(); q[:,ax]*=-1; return a(q)
    return f
def ev(f,p):
    return np.concatenate([f(p[i:i+400000]) for i in range(0,len(p),400000)])
CREASE={}
def mesh(f,lo,hi,h,tris,smooth=0.,crease=False):
    lo=np.array(lo,f32); hi=np.array(hi,f32); n=np.ceil((hi-lo)/h).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*h for i in range(3)],indexing='ij'),-1).reshape(-1,3).astype(f32)
    d=ev(f,g).reshape(n); assert d.min()<0,'빈 모양'; d=np.pad(d,1,constant_values=h*3)
    v,t,_,_=marching_cubes(d,0.); v=(v-1)*h+lo
    if len(t)>tris: v,t=fs.simplify(v.astype(f32),t.astype(np.int64),target_reduction=1-tris/len(t),agg=4)
    v=v.astype(f32); e=h*.6; N=np.stack([ev(f,v+V(*(e*(i==k) for i in range(3))))-ev(f,v-V(*(e*(i==k) for i in range(3)))) for k in range(3)],1); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
    if smooth:   # 그림자가 자잘하게 얼룩지지 않게 큰 덩어리의 방향을 섞는다
        e=smooth; M_=np.stack([ev(f,v+V(*(e*(i==k) for i in range(3))))-ev(f,v-V(*(e*(i==k) for i in range(3)))) for k in range(3)],1); M_/=np.linalg.norm(M_,axis=1,keepdims=True)+1e-9; F_=N; N=N*.22+M_; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
    if crease:   # 움푹한 자리: 주름 선을 긋는다
        e=.011; L=sum(ev(f,v+V(*(q*(i==k) for i in range(3)))) for k in range(3) for q in (e,-e))-6*ev(f,v); CREASE['v']=np.clip(-L/e,0,1).astype(f32)
    # 면 방향을 바깥으로 맞춘다
    a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]; s=(np.cross(b-a,c-a)*(F_ if smooth else N)[t[:,0]]).sum(1); t=t.copy(); q=s<0; t[q]=t[q][:,[0,2,1]]
    ok=np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-9; return v,N.astype(f32),t[ok].astype(np.int32)
def weights(v,bones,soft):
    """bones: [(번호, a, b)] 또는 한 번호"""
    B=np.zeros((len(v),4),np.int32); W=np.zeros((len(v),4),f32); W[:,0]=1
    if isinstance(bones,int): B[:]=bones; return B,W
    ids=sorted({b[0] for b in bones}); D=np.full((len(v),len(ids)),9.,f32)
    for q in bones: k=ids.index(q[0]); D[:,k]=np.minimum(D[:,k],cone(q[1],q[2],q[3] if len(q)>3 else 0.)(v))
    w=np.exp(-(D-D.min(1,keepdims=True))/soft); o=np.argsort(-w,1)[:,:4]; w=np.take_along_axis(w,o,1); w/=w.sum(1,keepdims=True); w[w<.02]=0; w/=w.sum(1,keepdims=True); m=o.shape[1]
    B[:,:m]=np.array(ids)[o]; W[:,:m]=w; return B,W
def keep(name,v,n,t,b,w,uv=None,**meta):
    global at
    q=lambda x,k: (np.round(np.asarray(x,f32)*k)/k).astype(f32)
    r=dict(v=len(v),i=t.size,at=at,**meta); parts=[q(v,2048),q(n,64),b.astype(np.int32),q(w,64),np.ascontiguousarray(t[:,[0,2,1]]).astype(np.int32)]
    if uv is not None: parts.append(q(uv,1024)); r['uv']=1
    for x in parts: s=x.tobytes(); blob.append(s); at+=len(s)
    lib[name]=r
k_free=lambda m: int(m.get('k',0))!=9
# 이름: (목의 자리, 배율, 머리에 딸린 뼈)
BIGHEAD={'pal2':((0,1.18,.0),1.26,(1,8,9,10)),'pal3':((0,2.02,.02),1.24,(1,10,11,12)),'pal4':((0,1.66,.0),1.22,(1,9,10,11,12))}
def part(name,f,lo,hi,h,tris,bones,soft=.03,uv=None,wf=None,small=None,**meta):
    # 솔이와 파트너의 몸은 tools/cast가 만든다.
    if name.startswith('pal') or name in ('hjacket', 'hroll', 'hcollar', 'htrim', 'hbolt', 'hscarf', 'harms', 'hglove', 'hplate', 'hbaggy', 'hhem', 'hstripe', 'hlegs', 'hshoe', 'htoe', 'hsole', 'hair_hero', 'streak'): return
   
    beast='/' in name; pal=name[:3]=='pal' and k_free(meta); person=not beast and not name.startswith('head')
    big=max(np.array(hi)-np.array(lo)); crease=uv is None and (pal and big>.5 or name in ('jacket','cargo','tee','hood','hjacket','hbaggy'))
    v,n,t=mesh(f,lo,hi,h,tris,(.040 if person else min(.09,.035*big)) if (person or pal) else 0.,crease); b,w=weights(v,bones,soft)
    if wf is not None: b,w=wf(v,b,w)
    u=uv(v) if uv else None
    if (person or pal) and not isinstance(bones,int):   # 뼈를 둘러싼 둥근 통의 방향으로 그림자를 정리한다
        ids=[q[0] for q in bones]; Dd=np.stack([cone(q[1],q[2],q[3] if len(q)>3 else 0.)(v) for q in bones],1); C_=[]
        for q in bones: a_=V(*q[1]); d_=V(*q[2])-a_; tt=np.clip((v-a_)@d_/(float(d_@d_)+1e-9),0,1); C_.append(v-a_-tt[:,None]*d_)
        W_=np.exp(-(Dd-Dd.min(1,keepdims=True))/(.05 if person else .08)); W_/=W_.sum(1,keepdims=True); P_=sum(W_[:,k:k+1]*C_[k]/(np.linalg.norm(C_[k],axis=1,keepdims=True)+1e-6) for k in range(len(bones)))
        P_/=np.linalg.norm(P_,axis=1,keepdims=True)+1e-9; ok_=((P_*n).sum(1)>.15)[:,None]; Q_=n*.45+P_; Q_/=np.linalg.norm(Q_,axis=1,keepdims=True)+1e-9; n=np.where(ok_,Q_,n).astype(f32)
    if name[:4] in BIGHEAD:   # 만화답게 머리만 키운다 (머리 뼈에 붙은 만큼)
        O_,k_,ids_=BIGHEAD[name[:4]]; s_=(w*np.isin(b,ids_)).sum(1,keepdims=True); v=(v+(v-V(*O_))*(k_-1)*s_).astype(f32)
    if crease: u=np.stack([CREASE['v'],np.zeros(len(v),f32)],1)
    if small: v=(small[0]+(v-small[0])*small[1]).astype(f32)
    keep(name,v,n,t,b,w,u,**meta); print(f'{name:16s} {len(v):5d}점 {len(t):5d}면',flush=True)
def save(out):
    raw=b''.join(blob); h=json.dumps(dict(parts=lib,size=len(raw),rigs=RIGS,bind=[[round(float(x),4) for x in j] for j in BIND]),separators=(',',':')).encode(); z=zlib.compress(raw,9)
    open(out,'wb').write(len(h).to_bytes(4,'little')+h+z); print('합계',len(raw)//1024,'KB ->',len(z)//1024,'KB, 점',sum(p['v'] for p in lib.values()))

# ===== 사람: 4~5등신, 큰 손과 큰 신발 =====
HIP,CHEST,HEAD,AL,FL,HL,AR,FR,HR,TL,SL,OL,TR,SR,OR,SWING,COAT=range(17)
A=V(0,-.56,.83); A/=np.linalg.norm(A); M=lambda p:V(p[0],p[1],-p[2])
pel=V(0,.74,0); neck=V(0,1.13,0); hd=V(0,1.17,0); sh=V(0,1.085,.15); el=sh+.235*A; wr=el+.22*A; hj=V(0,.71,.085); kn=V(.012,.40,.112); an=V(0,.10,.128); bl=V(.13,.04,.128)
BIND=[pel,(pel+neck)/2,neck,hd,M(sh),M(el),M(wr),sh,el,wr,M(hj),M(kn),M(an),M(bl),hj,kn,an,bl]
def sym(f): g=flip(f); return lambda p: np.minimum(f(p),g(p))
def ssym(k,f): return S(k,f,flip(f))
# --- 머리
HC=V(.018,1.335,0); HR_=V(.172,.180,.176)
def headf():
    skull=ell(HC+V(-.006,.02,0),(.172,.168,.176)); jaw=S(.05,ell(HC+V(.03,-.070,0),(.124,.098,.120)),ell(HC+V(.062,-.128,0),(.066,.050,.056))); cheek=ssym(.03,ell(HC+V(.072,-.045,.074),(.070,.066,.066)))
    ear=ssym(.001,cut(ell(HC+V(-.012,-.015,.178),(.032,.046,.024),rot((0,1,0),.35)),ell(HC+V(.006,-.013,.2),(.016,.027,.018)),.012)); nose=ell(HC+V(.170,-.050,0),(.019,.010,.010)); nk=cone((0,1.06,0),(.004,1.22,0),.052,.058)
    return S(.02,S(.06,skull,jaw,cheek),nose,ear,nk)
faceuv=lambda v: np.stack([.5+(v[:,2]-HC[2])/HR_[2]*.5/1.02,.5-(v[:,1]-HC[1])/HR_[1]*.5/1.02],1)
def facing(v): return v
SM=(hd,.90)
def humans():
    for lod,k in (('',1.),('_lo',.34)):
        T=lambda n: int(n*k); H=lambda h: h if k==1 else h*1.35
        part('head'+lod,headf(),(-.2,1.04,-.23),(.23,1.54,.23),H(.007),T(3000),HEAD,uv=faceuv,small=SM)
        # --- 손: 손가락이 살짝 굽은 큰 손 (장갑은 손등만)
        fx=V(1,0,0); up=np.cross(A,fx)            # 손등 바깥쪽
        side=fx                                    # 엄지가 앞
        def hand():
            o=wr+A*.055; palm=ell(o,(.046,.056,.030),np.stack([fx,A,up],1)); fs_=[]
            for i,x in enumerate((.034,.012,-.011,-.032)):
                a=o+A*.038+fx*x; b=a+A*(.037-.004*abs(i-1.3))-up*.007; c=b+A*.026-up*.020; fs_.append(S(.004,cone(a,b,.0148,.0138),cone(b,c,.0138,.0108)))
            th=S(.006,cone(o+fx*.034-A*.01,o+fx*.066+A*.018-up*.008,.017,.0155),cone(o+fx*.066+A*.018-up*.008,o+fx*.070+A*.045-up*.018,.0155,.0125)); return S(.010,palm,U(*fs_),th,cone(wr-A*.03,wr+A*.03,.031,.034))
        hf=hand(); lo,hi=wr-.12,wr+V(.12,.1,.14)
        lo=wr+V(-.1,-.17,-.06); hi=wr+V(.12,.06,.15)
        part('hand'+lod,sym(hf),M(hi)*V(1,1,1)*V(0,0,1)+V(lo[0],lo[1],0),hi,H(.0055),T(3000),[(HL,M(wr),M(wr+A*.1)),(HR,wr,wr+A*.1)],.02)
        glove=both(grow(hf,.005),plane(A,wr+A*.082)); part('glove'+lod,sym(glove),V(lo[0],lo[1],-hi[2]),hi,H(.0055),T(1800),[(HL,M(wr),M(wr+A*.1)),(HR,wr,wr+A*.1)],.02)
        # --- 바지: 통 넓은 조거. 무릎과 발목에 주름
        def pants(w=1.,end=None):
            leg=S(.05,cone(hj+V(0,-.02,.006),kn,.088*w,.074*w),cone(kn,an+V(-.004,.055,0),.074*w,.062*w)); leg=S(.03,leg,torus(an+V(-.002,.078,0),(0,1,0),.044*w,.028*w)); f=S(.028,leg,flip(leg)); f=S(.05,f,ell((0,.745,0),(.112*w,.062,.142*w)))
            wrk=lambda p: .0050*np.sin(p[:,1]*95+p[:,0]*22)*np.exp(-((p[:,1]-.19)/.055)**2)+.0045*np.sin(p[:,1]*80+p[:,2]*30-p[:,0]*18)*np.exp(-((p[:,1]-.41)/.05)**2)*(p[:,0]<.05)+.004*np.sin(p[:,1]*70+abs(p[:,2])*60)*np.exp(-((p[:,1]-.655)/.045)**2)
            return bend(f,wrk)
        PB=[(HIP,(0,.82,0),(0,.75,0),.11),(HIP,(0,.755,-.06),(0,.755,.06),.08),(TL,M(hj)-V(0,.05,0),M(kn),.07),(SL,M(kn),M(an),.07),(TR,hj-V(0,.05,0),kn,.07),(SR,kn,an,.07)]
        part('pants'+lod,pants(),(-.2,.09,-.25),(.2,.87,.25),H(.0085),T(3000),PB,.03)
        part('cuffleg'+lod,sym(S(.01,torus(an+V(-.002,.044,0),(0,1,0),.050,.017,1.5),torus(an+V(-.002,.066,0),(0,1,0),.050,.014))),(-.09,.09,-.18),(.09,.20,.18),H(.0065),T(800),[(SL,M(kn),M(an)),(SR,kn,an)],.02)
        if lod=='':
            cg=pants(.97); part('cargo',cg,(-.2,.09,-.25),(.2,.87,.25),H(.0080),T(3600),PB,.03)
            pk=sym(S(.012,both(shell(cg,.0,.020),box((-.005,.500,.205),(.120,.130,.16),.022,rot((1,0,0),-.08))),both(shell(cg,.012,.030),box((-.005,.553,.205),(.128,.036,.16),.012,rot((1,0,0),-.08))))); part('pocket',pk,(-.2,.36,-.28),(.2,.64,.28),.0065,1600,PB,.03)
        slim=pants(.88); part('slacks'+lod,bend(both(slim,plane((0,-1,0),(0,.115,0))),lambda p:0*p[:,0]),(-.2,.09,-.25),(.2,.87,.25),H(.0085),T(2200),PB,.03)
        short=both(pants(1.06),plane((0,-1,0),(0,.47,0))); part('shorts'+lod,short,(-.2,.4,-.25),(.2,.87,.25),H(.0085),T(1800),PB,.03)
        lg=sym(S(.03,cone(hj,kn,.062,.052),cone(kn,an,.055,.040))); part('legs'+lod,lg,(-.15,.06,-.2),(.15,.82,.2),H(.008),T(1500),PB,.03)
        sock=sym(cone(an+V(0,.17,0),an,.057,.050)); part('sock'+lod,sock,(-.09,.05,-.17),(.09,.34,.17),H(.0075),T(700),PB[3:4]+PB[5:],.03)
        sk=cut(both(cone((0,.90,0),(0,.42,0),.115,.262),plane((0,-1,0),(0,.50,0))),cone((0,.86,0),(0,.36,0),.10,.245),.004); sk=bend(sk,lambda p:.010*np.cos(np.arctan2(p[:,2],p[:,0])*11)*np.clip((.86-p[:,1])/.3,0,1)); part('skirt'+lod,sk,(-.33,.44,-.33),(.33,.95,.33),H(.0085),T(2400),[(HIP,(0,.86,0),(0,.62,0)),(TL,M(hj)+V(.03,-.1,-.06),M(kn)+V(.03,0,-.1)),(TR,hj+V(.03,-.1,.06),kn+V(.03,0,.1))],.09)
        # --- 신발: 두툼한 운동화
        s0=an+V(.03,-.045,0)
        up_=S(.03,ell(an+V(-.012,-.005,0),(.070,.070,.058)),ell(an+V(.115,-.032,0),(.092,.058,.068)),cone(an+V(.0,.0,0),an+V(.09,-.018,0),.052,.048)); up_=both(up_,plane((0,-1,0),an+V(0,-.068,0)))
        def shoe(f): return sym(f)
        BO=[(OL,M(an),M(bl)),(OR,an,bl)]
        part('shoe'+lod,shoe(up_),(-.1,.01,-.17),(.23,.2,.17),H(.0065),T(1800),BO,.02)
        sole=S(.02,box(an+V(.012,-.083,0),(.18,.050,.128),.024),ell(an+V(.115,-.083,0),(.100,.030,.076))); sole=both(sole,plane((0,1,0),an+V(0,-.056,0))); part('sole'+lod,shoe(sole),(-.12,-.02,-.18),(.24,.07,.18),H(.0065),T(1200),BO,.02)
        trim=S(.008,both(shell(up_,.001,.010),box(an+V(.150,-.05,0),(.14,.040,.2),.004)),both(shell(up_,.001,.009),box(an+V(.055,-.02,0),(.022,.2,.2),.004,rot((0,0,1),-.35))),both(shell(up_,.001,.009),box(an+V(.088,-.02,0),(.022,.2,.2),.004,rot((0,0,1),-.35))),torus(an+V(-.006,.055,0),(.1,1,0),.050,.013)); part('trim'+lod,shoe(trim),(-.1,.01,-.17),(.23,.2,.17),H(.0055),T(1600),BO,.02)
        # --- 윗옷
        CB=[(CHEST,(0,.95,0),(0,1.10,0),.13),(CHEST,(0,1.04,-.09),(0,1.04,.09),.09),(HIP,(0,.80,0),(0,.74,0),.13),(AL,M(sh+A*.05),M(el),.06),(FL,M(el),M(wr),.06),(AR,sh+A*.05,el,.06),(FR,el,wr,.06)]
        if lod=='':
            nl=S(.006,curve([(-.06,1.150,.075),(.055,1.120,.085),(.125,1.02,.040),(.150,.945,.0),(.125,1.02,-.040),(.055,1.120,-.085),(-.06,1.150,-.075)],[.0055]*7,26),box((.158,.912,0),(.026,.075,.050),.012)); part('mp3',nl,(-.12,.82,-.14),(.22,1.2,.14),.0055,1500,CB[:3],.04); part('mp3face',box((.173,.920,0),(.006,.034,.034),.003),(.14,.88,-.04),(.2,.96,.04),.004,200,CB[:3],.04)
            wb=sym(cone(wr-A*.018,wr+A*.012,.037,.038)); part('band',wb,(-.1,.62,-.62),(.1,.98,.62),.0055,700,[(FL,M(el),M(wr)),(FR,el,wr)],.02)
        def top(w,sl,flare,bot,folds=1.):
            arm=S(.03,cone(sh+V(0,-.012,-.012),el,sl*1.06,sl),cone(el,wr-A*.045,sl,sl*.94)); f=S(.055,cone((0,bot+.06,0),(0,1.0,0),.135*w*flare,.148*w),ell((0,1.02,0),(.122*w,.115,.170*w)),arm,flip(arm))
            f=S(.03,f,ell((0,bot+.05,0),(.142*w*flare,.052,.165*w*flare)))
            def wr_(p):
                q=np.stack([p[:,0],p[:,1],abs(p[:,2])],1); s=(q-sh)@A; r=np.sqrt(((q-sh-s[:,None]*A)**2).sum(1)); arm_=np.exp(-(r/.12)**4)
                return folds*(.0058*np.sin(s*85+q[:,0]*30)*np.exp(-((s-.23)/.055)**2)*arm_+.0050*np.sin(s*95-q[:,0]*20)*np.exp(-((s-.375)/.045)**2)*arm_+.0052*np.sin(q[:,1]*80+q[:,2]*26*np.sign(q[:,0]))*np.exp(-((q[:,1]-bot-.10)/.055)**2)*np.exp(-(q[:,2]/.17)**4))
            return bend(f,wr_)
        coat=top(1.07,.074,1.02,.790); open_=cut(coat,box((.18,.98,0),(.24,.56,.086),.02,None),.012)      # 앞이 열린 점퍼
        lo,hi=(-.27,.58,-.62),(.27,1.23,.62)
        part('jacket'+lod,open_,lo,hi,H(.0075),T(7000),CB,.028)
        rib=cut(both(S(.012,*[torus((0,y,0),(0,1,0),.118,.030,1.25) for y in (.772,.800)]),lambda p:0*p[:,0]-1),box((.16,.8,0),(.2,.2,.092),.01),.006)
        def ribf(p): q=p.copy(); q[:,2]*=.80; return rib(q)
        rib2=bend(ribf,lambda p:.0022*np.cos(np.arctan2(p[:,2],p[:,0])*34)); part('hem'+lod,rib2,(-.2,.7,-.25),(.2,.87,.25),H(.0065),T(1600),[(HIP,(0,.80,0),(0,.70,0)),(CHEST,(0,.95,0),(0,1.0,0))],.05)
        cu=sym(U(cone(wr-A*.052,wr-A*.008,.056,.050))); part('cuff'+lod,cu,(-.1,.62,-.62),(.1,.98,.62),H(.0065),T(1000),[(FL,M(el),M(wr)),(FR,el,wr)],.02)
        tee=S(.03,cone((0,.80,0),(0,1.0,0),.112,.118),ell((.004,1.02,0),(.112,.10,.12)),torus((.004,1.115,0),(.25,1,0),.062,.016)); part('tee'+lod,tee,(-.2,.7,-.2),(.2,1.2,.2),H(.0085),T(1200),CB[:3],.04)
        hood=S(.02,curve([(.105,1.085,.075),(.03,1.135,.135),(-.10,1.13,.105),(-.150,1.105,0),(-.10,1.13,-.105),(.03,1.135,-.135),(.105,1.085,-.075)],[.030,.042,.055,.062,.055,.042,.030],18),ell((-.115,1.075,0),(.052,.075,.105))); part('hood'+lod,hood,(-.25,.95,-.23),(.18,1.24,.23),H(.0075),T(1800),CHEST)
        if lod=='':
            # 빛나는 선과 등판 번개
            g=grow(coat,.003); st=lambda c,n,w: both(shell(coat,-.002,.0145),lambda p:abs((p-V(*c))@(V(*n)/np.linalg.norm(n)))-w)
            def sleeve(p):
                q=np.stack([p[:,0],p[:,1],abs(p[:,2])],1); s=(q-sh)@A; u=np.cross(A,V(1,0,0)); return np.maximum.reduce([coat(p)-.0165,-.002-coat(p),abs(abs(q[:,0]+.004)-.020)-.0085,-(q-sh)@np.cross(V(1,0,0),A)*np.sign(np.cross(V(1,0,0),A)[1]),.105-s,s-.385])
            def ring(p): return np.maximum.reduce([coat(p)-.0165,-.002-coat(p),abs(p[:,1]-.862)-.0095,p[:,0]+.02,abs(p[:,2])-.21])
            part('neon',lambda p: np.minimum(sleeve(p),ring(p)),lo,hi,.0052,6000,CB,.028)
            bolt=np.array([(.10,1.115),(-.055,.985),(.005,.985),(-.075,.845),(.085,1.005),(.025,1.005),(.075,1.115)],f32)
            def poly(p):
                x,y=p[:,2],p[:,1]; ins=np.zeros(len(p),bool); d=np.full(len(p),9.,f32)
                for i in range(len(bolt)):
                    a,b=bolt[i],bolt[i-1]; e=b-a; w0=x-a[0]; w1=y-a[1]; t=np.clip((w0*e[0]+w1*e[1])/(e@e),0,1); d=np.minimum(d,(w0-e[0]*t)**2+(w1-e[1]*t)**2); c=((a[1]>y)!=(b[1]>y))&(x<(b[0]-a[0])*(y-a[1])/(b[1]-a[1]+1e-9)+a[0]); ins^=c
                return np.where(ins,-1,1)*np.sqrt(d)
            em=lambda p: np.maximum.reduce([coat(p)-.013,-.004-coat(p),poly(p),p[:,0]+.02]); part('emblem',em,(-.29,.8,-.15),(0,1.17,.15),.0045,2600,CB[:3],.04)
            ph=S(.012,curve([(-.02,1.135,.118),(-.095,1.165,.085),(-.118,1.175,0),(-.095,1.165,-.085),(-.02,1.135,-.118)],[.013,.014,.015,.014,.013],14),sym(ell((.018,1.128,.122),(.050,.050,.030),rot((1,0,0),.35)))); part('phones',ph,(-.2,1.03,-.2),(.12,1.24,.2),.0065,1800,CHEST)
            pad=sym(ell((.026,1.12,.146),(.030,.030,.018),rot((1,0,0),.35))); part('phonelight',pad,(-.04,1.06,-.2),(.09,1.18,.2),.006,500,CHEST)
        plain=top(1.0,.068,1.0,.775,.8); part('shirt'+lod,plain,lo,hi,H(.0085),T(3600),CB,.028)
        def shortf(p): q=np.stack([p[:,0],p[:,1],abs(p[:,2])],1); return np.maximum(plain(p),(q-sh)@A-.155)
        part('tshirt'+lod,shortf,lo,hi,H(.0085),T(2600),CB,.028)
        ar=sym(S(.02,cone(sh+A*.08,el,.045,.040),cone(el,wr,.041,.032))); part('arms'+lod,ar,(-.09,.6,-.62),(.09,1.14,.62),H(.0075),T(1200),CB[3:],.028)
        lc=top(1.10,.076,1.24,.60,1.); lc=cut(lc,box((.2,.85,0),(.24,.7,.05),.01),.01); part('coat'+lod,lc,(-.3,.5,-.62),(.3,1.23,.62),H(.0095),T(4000),CB+[(TL,M(hj)+V(0,-.09,0),M(kn)),(TR,hj+V(0,-.09,0),kn)],.05)
        ap=both(shell(plain,.002,.012),box((.2,.86,0),(.4,.42,.20),.02)); ap=S(.01,ap,both(box((.13,.66,0),(.030,.26,.25),.012),lambda p:0*p[:,0]-1)); part('apron'+lod,ap,(0,.5,-.2),(.25,1.12,.2),H(.0075),T(1500),CB[:3]+[(TL,M(hj)+V(.1,-.09,0),M(kn)),(TR,hj+V(.1,-.09,0),kn)],.05)
        bag=S(.03,box((-.215,.955,0),(.15,.30,.25),.05),box((-.295,.90,0),(.06,.14,.19),.028)); part('bag'+lod,bag,(-.36,.75,-.17),(-.1,1.15,.17),H(.0085),T(1200),CHEST)
        # --- 머리 모양 (머리끝은 SWING 뼈를 따라 찰랑인다)
        if lod=='':
            # 솔이의 점퍼: 소매를 걷어 올리고 깃을 세웠다
            body_=top(1.13,.086,1.10,.800,.9); cut_=lambda p: (np.stack([p[:,0],p[:,1],abs(p[:,2])],1)-sh)@A-.205
            jk=cut(both(body_,cut_),box((.20,.98,0),(.30,.60,.135),.03),.012); part('hjacket',jk,lo,hi,.0075,6000,CB,.028)
            roll=sym(S(.012,torus(sh+A*.200,A,.080,.026,1.),torus(sh+A*.225,A,.078,.020,1.))); part('hroll',roll,lo,hi,.0070,1500,CB,.028)
            def cf(p): q=p-V(-.025,1.165,0); r_=np.sqrt(q[:,0]**2+(q[:,2]*.88)**2); lean=.125+(q[:,1]+.06)*.34; return np.maximum.reduce([abs(r_-lean)-.014,q[:,1]-.058+q[:,0]*.25,-.085-q[:,1],q[:,0]-.055])
            part('hcollar',cf,(-.3,1.0,-.3),(.2,1.34,.3),.0065,1800,CB[:3],.04)
            st=lambda p: np.minimum(np.maximum.reduce([body_(p)-.0125,-.002-body_(p),abs(abs(p[:,2])-.112)-.014,p[:,1]-1.09,.815-p[:,1],-p[:,0]-.02]),np.maximum.reduce([body_(p)-.0125,-.002-body_(p),abs(p[:,1]-.845)-.018,abs(p[:,2])-.24,p[:,0]-.10]))
            part('htrim',st,lo,hi,.0058,2600,CB,.028)
            bk=np.array([(.12,1.10),(-.075,.965),(.005,.965),(-.095,.845),(.105,1.000),(.025,1.000),(.095,1.10)],f32)
            def bf(p):
                x,y=p[:,2],p[:,1]; ins=np.zeros(len(p),bool); d=np.full(len(p),9.,f32)
                for q in range(7):
                    a_,b_=bk[q],bk[q-1]; e=b_-a_; w0=x-a_[0]; w1=y-a_[1]; t_=np.clip((w0*e[0]+w1*e[1])/(e@e),0,1); d=np.minimum(d,(w0-e[0]*t_)**2+(w1-e[1]*t_)**2); ins^=((a_[1]>y)!=(b_[1]>y))&(x<(b_[0]-a_[0])*(y-a_[1])/(b_[1]-a_[1]+1e-9)+a_[0])
                return np.maximum.reduce([body_(p)-.014,-.004-body_(p),np.where(ins,-1,1)*np.sqrt(d),p[:,0]+.02])
            part('hbolt',bf,(-.30,.80,-.16),(0,1.16,.16),.0045,2400,CB[:3],.04)
            # 빨간 목도리: 두 번 감고 매듭
            sc=S(.018,torus((-.005,1.135,0),(.22,1,.05),.098,.046),torus((-.010,1.178,0),(.10,1,-.10),.086,.040),ell((-.105,1.150,.055),(.045,.050,.045))); part('hscarf',bend(sc,lambda p:.0035*np.sin(np.arctan2(p[:,2],p[:,0])*9+p[:,1]*60)),(-.22,1.02,-.2),(.18,1.27,.2),.0065,2200,CB[:3],.04)
            # 탄탄한 팔, 손목까지 오는 반장갑
            arm_=sym(S(.03,cone(sh+A*.10,el,.047,.043),ell(sh+A*.115,(.052,.060,.052)),ell(el+A*.075,(.046,.052,.046)),cone(el,wr,.042,.032))); part('harms',arm_,(-.09,.6,-.62),(.09,1.14,.62),.0068,1800,CB[3:],.028)
            gl=sym(S(.012,both(grow(hf,.010),plane(A,wr+A*.070)),cone(wr-A*.075,wr+A*.010,.056,.043),torus(wr-A*.075,A,.052,.013))); part('hglove',gl,V(lo[0],.60,-.66),V(.13,.95,.66),.0060,2400,[(FL,M(wr-A*.12),M(wr-A*.02)),(FR,wr-A*.12,wr-A*.02),(HL,M(wr),M(wr+A*.1)),(HR,wr,wr+A*.1)],.02)
            pl=sym(both(shell(S(.012,grow(hf,.010),cone(wr-A*.075,wr+A*.010,.056,.043)),-.002,.010),box(wr+A*.045+np.cross(A,V(1,0,0))*.03,(.062,.060,.10),.010))); part('hplate',pl,V(-.13,.60,-.66),V(.13,.95,.66),.0055,900,[(HL,M(wr),M(wr+A*.1)),(HR,wr,wr+A*.1)],.02)
            # 무릎 아래까지 오는 통 넓은 반바지와 옆 줄
            bg=both(pants(1.20),plane((0,-1,0),(0,.305,0))); part('hbaggy',bg,(-.24,.27,-.30),(.24,.89,.30),.0080,3600,PB,.03)
            bh=sym(torus(kn+V(-.004,-.085,.010),(0,1,0),.086,.020,1.6)); part('hhem',bh,(-.24,.24,-.30),(.24,.40,.30),.0070,1100,PB,.03)
            bs=lambda p: np.maximum.reduce([bg(p)-.010,-.002-bg(p),abs(p[:,0]-.004)-.020,.10-abs(p[:,2])]); part('hstripe',bs,(-.24,.30,-.30),(.24,.80,.30),.0058,1500,PB,.03)
            leg_=sym(S(.03,cone(kn+V(0,.03,0),an+V(0,.02,0),.052,.038),ell(kn+V(-.030,-.12,.004),(.044,.085,.042)))); part('hlegs',leg_,(-.15,.06,-.22),(.15,.50,.22),.0070,1400,PB[3:4]+PB[5:],.03)
            # 발목을 감싸는 큼직한 운동화
            hi_=S(.022,grow(up_,.010),cone(an+V(-.012,.0,0),an+V(-.016,.115,0),.066,.064)); hi_=both(hi_,plane((0,-1,0),an+V(0,-.068,0))); part('hshoe',sym(hi_),(-.13,.0,-.21),(.26,.28,.21),.0066,2600,BO+[(SL,M(an)+V(0,.12,0),M(an)+V(0,.20,0)),(SR,an+V(0,.12,0),an+V(0,.20,0))],.02)
            tr_=S(.008,torus(an+V(-.016,.118,0),(0,1,0),.058,.021),both(shell(hi_,.0,.012),ell(an+V(.200,-.050,0),(.080,.060,.090))),both(shell(hi_,.0,.012),box(an+V(-.012,.050,0),(.30,.030,.3),.006)),*[both(shell(hi_,.0,.013),box(an+V(x_,-.005,0),(.022,.2,.075),.005,rot((0,0,1),-.55))) for x_ in (.062,.095)]); part('htoe',sym(tr_),(-.13,.0,-.21),(.27,.28,.21),.0056,2600,BO+[(SL,M(an)+V(0,.12,0),M(an)+V(0,.20,0)),(SR,an+V(0,.12,0),an+V(0,.20,0))],.02)
            so_=S(.02,box(an+V(.014,-.090,0),(.215,.060,.155),.026),ell(an+V(.125,-.090,0),(.112,.036,.092))); part('hsole',sym(both(so_,plane((0,1,0),an+V(0,-.056,0)))),(-.14,-.04,-.21),(.27,.07,.21),.0066,1300,BO,.02)
        def swing(v,b,w):
            d=np.sqrt((((v-HC)/HR_)**2).sum(1)); s=np.clip((d-1.14)/.75,0,1)*.9; b=np.zeros((len(v),4),np.int32); b[:,0]=HEAD; b[:,1]=SWING; w=np.zeros((len(v),4),f32); w[:,0]=1-s; w[:,1]=s; return b,w
        X=lambda x,y,z: HC+V(x,y,z)
        cap=both(ell(X(-.018,.030,0),(.186,.180,.190)),U(plane((.94,.20,0),X(.060,.075,0)),plane((.55,-1,0),X(.03,.115,0)))); cap=both(ell(X(-.018,.028,0),(.187,.182,.191)),lambda p: np.maximum((p[:,0]-HC[0])*.8-(p[:,1]-HC[1])*.9-.012+.0*p[:,2],(HC[1]-.115)-p[:,1]))
        def style(n,locks,k=.014,tr=4200,base=cap):
            f=S(k,base,*locks); part('hair_'+n+lod,f,(-.52,.86,-.40),(.42,1.78,.40),H(.0085),T(tr),HEAD,wf=swing,small=SM)
        L=curve
        # 솔이: 한쪽으로 치솟는 번개 머리. 이마와 눈썹이 드러나고, 큰 가닥 몇 개가 뒤로 갈수록 꺾여 오른다.
        def tip(p,rs): return L(p,rs+[.003],14)
        crest=[tip([X(.035,.135,-.055),X(.095,.265,-.050),X(.045,.385,.015),X(-.080,.470,.130)],[.060,.066,.046]),
               tip([X(.00,.13,.055),X(.030,.270,.120),X(-.050,.350,.225),X(-.170,.350,.360)],[.082,.080,.052]),
               tip([X(-.06,.13,-.05),X(-.110,.275,-.055),X(-.210,.350,.010),X(-.350,.375,.110)],[.084,.082,.052]),
               tip([X(-.09,.09,.04),X(-.205,.200,.090),X(-.320,.225,.165),X(-.455,.180,.260)],[.086,.080,.050]),
               tip([X(-.02,.07,.13),X(-.040,.140,.235),X(-.110,.150,.340),X(-.215,.095,.445)],[.070,.066,.042]),
               tip([X(-.10,.02,-.04),X(-.200,.075,-.060),X(-.295,.070,-.045),X(-.400,.010,-.005)],[.076,.064,.038]),
               tip([X(-.09,.00,.10),X(-.185,.020,.175),X(-.280,-.010,.245),X(-.365,-.090,.305)],[.068,.060,.038]),
               tip([X(-.01,.09,-.135),X(-.065,.125,-.185),X(-.135,.110,-.200),X(-.200,.060,-.195)],[.052,.044,.026])]
        nape=[tip([X(-.10,-.03,z),X(-.175,-.095,z*1.2),X(-.225,-.165,z*1.5),X(-.300,-.215,z*1.9)],[.066,.054,.032]) for z in (-.085,0.,.085)]
        fringe=[tip([X(.055,.150,-.045),X(.150,.170,-.090),X(.196,.120,-.128),X(.180,.040,-.162)],[.044,.038,.024]),tip([X(.060,.155,.000),X(.165,.178,-.010),X(.206,.136,-.022),X(.206,.092,-.040)],[.040,.032,.018]),tip([X(.050,.145,.065),X(.145,.172,.095),X(.186,.120,.128),X(.166,.030,.166)],[.046,.040,.026])]
        side=[tip([X(.0,.05,s_*.150),X(.025,-.015,s_*.186),X(.030,-.085,s_*.180),X(.060,-.140,s_*.158)],[.040,.034,.020]) for s_ in (-1,1)]
        f=S(.006,cap,*crest,*nape,*fringe,*side)
        if lod=='':
            part('hair_hero',f,(-.52,.96,-.46),(.42,1.90,.50),.0082,9000,HEAD,wf=swing,small=SM)
            part('streak',S(.003,grow(crest[0],.0035),grow(fringe[1],.003)),(-.2,1.38,-.2),(.42,1.90,.25),.0070,2400,HEAD,wf=swing,small=SM)
        bang=[L([X(.03,.14,z*.5),X(.125,.150,z),X(.176,.088,z*1.25),X(.184,.036,z*1.4)],[.05,.050,.036,.010]) for z in (-.105,-.055,0,.05,.10)]
        sideb=[L([X(0,.06,s*.14),X(.05,.0,s*.182),X(.055,-.09,s*.18),X(.045,-.15,s*.165)],[.04,.038,.028,.005]) for s in (-1,1)]
        style('short',bang[:4]+sideb+[L([X(.03,.15,.03),X(-.04,.198,.03),X(-.13,.17,.04)],[.05,.055,.02]),L([X(-.1,-.04,0),X(-.18,-.09,0),X(-.19,-.17,0)],[.09,.075,.02])],.02,3000)
        style('under',sideb+[L([X(-.1,-.04,0),X(-.18,-.09,0),X(-.19,-.17,0)],[.09,.075,.02])],.02,2000,both(ell(X(-.018,.02,0),(.184,.176,.188)),lambda p: np.maximum(p[:,1]-HC[1]-.05,(p[:,0]-HC[0])*.8-(p[:,1]-HC[1])*.9-.012)))
        style('long',bang[1:]+sideb+[S(.03,ell(X(-.10,-.16,0),(.095,.26,.165)),ell(X(-.13,-.34,0),(.06,.11,.13)))],.022,3200)
        style('tail',bang[1:]+sideb+[L([X(-.14,.11,0),X(-.25,.16,0),X(-.34,.03,0),X(-.33,-.20,0)],[.05,.062,.075,.012])],.02,3200)
        style('bob',[S(.04,*[ell(X(-.03,-.075,s*.13),(.125,.135,.06)) for s in (-1,1)],ell(X(-.11,-.06,0),(.085,.145,.15))),box(X(.118,.085,0),(.10,.085,.26),.035)],.03,2600)
        style('perm',[ell(X(-.05+np.cos(i*2.4)*(.05+.0085*i),.165-.0125*i,np.sin(i*2.4)*(.05+.0098*i)),(.066,.062,.066)) for i in range(16)],.012,3400)
        style('bald',[],.02,900,U(*[ell(X(-.075,-.02,s*.13),(.09,.075,.052)) for s in (-1,1)],ell(X(-.14,-.02,0),(.045,.07,.12))))
        cp=S(.012,both(ell(X(-.012,.035,0),(.196,.178,.198)),plane((-.12,-1,0),X(0,.055,0))),both(ell(X(.17,.062,0),(.150,.030,.125)),plane((-1,0,0),X(.10,0,0)))); part('cap'+lod,cp,(-.26,1.3,-.25),(.36,1.58,.25),H(.0085),T(1700),HEAD,small=SM)
        hm=cut(ell(X(-.012,.035,0),(.212,.205,.212)),box(X(.20,-.06,0),(.30,.26,.30),.05),.02); part('helmet'+lod,hm,(-.26,1.1,-.25),(.24,1.62,.25),H(.0085),T(1800),HEAD,small=SM); vz=both(shell(ell(X(-.012,.035,0),(.206,.200,.206)),0.,.012),box(X(.16,.045,0),(.20,.09,.33),.02)); part('visor'+lod,vz,(0,1.3,-.25),(.24,1.45,.25),H(.007),T(800),HEAD,small=SM)
        gl=sym(S(.004,torus(X(.180,-.012,.068),(1,0,.25),.040,.0065),cone(X(.182,-.005,.0),X(.182,-.005,.03),.005),cone(X(.166,-.005,.108),X(.02,-.005,.186),.005))); part('glasses'+lod,gl,(-.02,1.25,-.23),(.24,1.40,.23),.0052 if k==1 else .006,1300 if k==1 else 700,HEAD,small=SM)
if __name__=='__main__':
    humans()
    import creatures; creatures.build(sys.modules['__main__'])
    save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art','shapes.bin'))
