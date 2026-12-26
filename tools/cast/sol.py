"""솔이. 몸과 얼굴의 바탕은 CC0로 공개된 VRoid 견본(HairSample_Male)이고 비례, 눈, 머리, 옷, 색은 새로 만들었다."""
import sys; from frame import *; from make import *; import cairocffi as cairo
SKIN,HAIR,YEL,NAVY,CREAM,RED,GOLD,WHITE='ffd3a6','2b3578','ffc81e','262f63','fff3da','e0303a','ffbe2a','f7f7ff'
Q=[(q,*bring(q)) for q in src.prims() if 'Hair001' not in q['mesh'] and 'EyeExtra' not in q['mat']]
SIDE=(-1,1); parts=[]
def add(p,kind=0,ink=1.,paint=None,dens=1.,**k):
    p.kind=kind; p.ink=p.ink*ink; p.dens=dens
    if paint is not None: p.paint=paint
    for a,v in k.items(): setattr(p,a,v)
    if p.sn is None: p.sn=smooth_n(p.P,p.F)
    if p.inkn is None: p.inkn=smooth_n(p.P,p.F)
    parts.append(p); return p
# ---------- 얼굴: 눈을 크게, 턱을 짧게
YE,ZE=1.2335,.046
def shape(P):
    P=P.copy(); y,z=P[:,1]-YE,abs(P[:,2])-ZE; g=np.exp(-((z/.060)**2+(y/.052)**2)**1.6); front=ss(.02,.07,P[:,0]); g*=front
    P[:,1]+=y*.72*g-.007*g; P[:,2]+=np.sign(P[:,2])*z*.20*g*ss(0,.03,abs(P[:,2]))
    low=ss(1.20,1.11,P[:,1])*ss(-.02,.05,P[:,0]); P[:,1]+=.020*low; P[:,2]*=1+.05*ss(1.23,1.15,P[:,1])*front   # 턱
    return P
def base(q,P,b,w,sel=None):
    F=q['F'] if sel is None else q['F'][sel]; return Part(P,F,b,w,None,q['UV'].astype(float))
KEY=dict(Blink=10,EyeJoy=13,EyeAngry=16,EyeWide=18,BrowAngry=7,BrowSad=6,BrowUp=9,BrowJoy=8,A=23,I=24,U=25,E=26,O=27,Grin=29,Joy=30,Sad=31,Growl=28)
def tex(q): return np.asarray(src.img(q['img'])).astype(np.float32)/255
import cv2
def draw(w,h,f,k=1):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); c=cairo.Context(s); f(c); a=np.frombuffer(s.get_data(),np.uint8).reshape(h,w,4).astype(np.float32)/255; al=np.maximum(a[...,3:],1e-4); return np.concatenate([a[...,2::-1]/al,a[...,3:]],2)
def look(im):
    def f(P,N,uv,_):
        h,w=im.shape[:2]; n=len(uv); W=1024; H=(n+W-1)//W; m=np.zeros((H*W,2),np.float32); m[:n]=np.stack([uv[:,0]*w-.5,uv[:,1]*h-.5],1); m=m.reshape(H,W,2); return cv2.remap(im.astype(np.float32),m,None,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(-1,4)[:n]
    return f
def grow_alpha(im,k,col,thr=.35,blur=4.):
    a=im[...,3]*(1-ss(.55,.9,im[...,:3].mean(2))) ; a=cv2.resize(a,None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC); im=np.zeros((*a.shape,4),np.float32); a=cv2.dilate(a,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k-1,2*k-1))); a=cv2.GaussianBlur(a,(0,0),blur); o=np.zeros_like(im); o[...,:3]=hx(col); o[...,3]=np.clip((a-thr)*4+.5,0,1); return o
def band(im,col,cut=.4,deg=5,up=0.,thin=1.):
    """원래 속눈썹 그림의 위아래 가장자리를 매끈한 붓 자국으로 다시 그린다"""
    a=im[...,3]*(1-ss(.55,.9,im[...,:3].mean(2))); h,w=a.shape; K=4; o=np.zeros((h*K,w*K),np.float32); Y=np.arange(h*K)[:,None]
    for x0,x1 in ((0,w//2),(w//2,w)):
        m=a[:,x0:x1]>cut; c=np.where(m.sum(0)>1)[0]
        if len(c)<8: continue
        t=(c-c[0])/(c[-1]-c[0]); top=np.array([np.where(m[:,i])[0][0] for i in c]); bot=np.array([np.where(m[:,i])[0][-1] for i in c])+1.; pt=np.polyfit(t,top,deg); pb=np.polyfit(t,bot,deg); X=np.arange(c[0]*K,(c[-1]+1)*K); u=np.clip((X/K-c[0])/(c[-1]-c[0]),0,1); A=np.polyval(pt,u); B=np.polyval(pb,u); mid=(A+B)/2; H=np.maximum((B-A)/2,0)*thin; o[:,X+x0*K]=((Y>=(mid-H-up)*K)&(Y<=(mid+H)*K))
    o=cv2.GaussianBlur(o,(0,0),2.); r=np.zeros((*o.shape,4),np.float32); r[...,:3]=hx(col); r[...,3]=o; return r
def iris(c):
    for cx,s in ((248,1),(776,-1)):
        c.save(); c.translate(cx,256); c.scale(s,1); rx,ry=118,142
        def el(x,y,a,b): c.save(); c.translate(x,y); c.scale(a,b); c.arc(0,0,1,0,7); c.restore()
        el(0,0,rx,ry); c.set_source_rgb(*hx('3a1608')); c.fill(); el(0,4,rx-13,ry-15); c.clip(); g=cairo.LinearGradient(0,-ry,0,ry); [g.add_color_stop_rgb(o,*hx(k)) for o,k in ((0,'7a2c06'),(.36,'c65c08'),(.62,'ffb01c'),(1,'ffe36a'))]; c.set_source(g); c.paint()
        el(0,78,74,48); c.set_source_rgba(1,.96,.62,.75); c.fill(); c.reset_clip()
        el(0,-4,42,64); c.set_source_rgb(*hx('260b08')); c.fill(); el(0,4,26,36); c.set_source_rgb(*hx('5a2208')); c.fill()
        c.rectangle(-rx,-ry,2*rx,62); c.save(); c.clip(); el(0,4,rx-6,ry-8); c.set_source_rgba(.12,.03,.05,.55); c.fill(); c.restore()
        c.restore()
    for cx in (248,776): # 빛은 두 눈 모두 같은 쪽
        c.save(); c.translate(cx-40,256-52); c.scale(34,42); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(1,1,1); c.fill(); c.save(); c.translate(cx+44,256+58); c.scale(15,19); c.arc(0,0,1,0,7); c.restore(); c.fill()
IRIS=draw(1024,512,iris)
EYEHOLE=[]
def lids(p):
    inv=weld(p.P); f=inv[p.F]; e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); k=np.sort(e,1); u,i,c=np.unique(k,axis=0,return_index=True,return_counts=True); b=u[c==1]; Q=np.zeros((inv.max()+1,3)); Q[inv]=p.P; m=(Q[b[:,0],1]<YE+.004)&(Q[b[:,1],1]<YE+.004)&(Q[b[:,0],1]>YE-.05)&(abs(Q[b[:,0],2])<.085)&(abs(Q[b[:,0],2])>.012)&(Q[b[:,0],0]>.06); return Q[b[m,0]][:,[2,1]],Q[b[m,1]][:,[2,1]]
def seg(x,y,A,B):
    d=np.full(len(x),9.)
    for a,b in zip(A,B): e=b-a; t=np.clip(((x-a[0])*e[0]+(y-a[1])*e[1])/(e@e+1e-12),0,1); d=np.minimum(d,np.hypot(x-a[0]-e[0]*t,y-a[1]-e[1]*t))
    return d
def facepaint(P,N,uv,f,im=None):
    p=Paint(len(P),SKIN); x,y,z=P.T; a=im(P,N,uv,f)[:,:3]; lum=a.mean(1)
    front=x>.03
    # 입술 선과 콧방울만 남긴다
    m=(abs(z)<.03)&(y<1.19)&front; p.on(np.where(m&(lum<.80),-1,1),'8f3d30')
    p.on(np.where(front,poly(z,y,[(.002,1.1955),(.0075,1.1905),(.0005,1.1895)]),1),'c47a58')
    D=(P-V(-.004,1.272,0))/V(.118,.128,.108); ca=D[:,0]/np.maximum(np.hypot(D[:,0],D[:,2]),1e-6); el=np.degrees(np.arctan2(D[:,1],np.hypot(D[:,0],D[:,2]))); p.on((np.interp(ca,[-1,.2,.5,.8,1.],[-60,0,16,29,38])-el)*.002,HAIR)   # 머리카락 밑은 머리색
    A,B=lids(EYEHOLE[0]); k=front&(y<YE+.01)&(y>YE-.05); d=np.full(len(P),1.); d[k]=seg(z[k],y[k],A,B); far=ss(.030,.016,abs(abs(z)-ZE-.004)); p.on(d-.0004-.0022*ss(YE,YE-.02,y)*far,'5a2a30'); return p.c
for q,P0,b,w,_ in Q:
    if 'Face' not in q['mesh']: continue
    n=q['mat']; P=shape(P0); T={}
    if '_00_SKIN' in n or 'FaceMouth' in n or 'EyeIris' in n or 'EyeWhite' in n or 'Brow' in n or 'line' in n or 'lash' in n:
        for k,i in KEY.items(): T[k]=shape(P0+R(q['T'][i])*HEADK)-P
    if 'Highlight' in n: continue
    p=base(q,P,b,w); p.morph=T; skin='SKIN' in n
    if 'EyeIris' in n:
        e=ss(.0,.01,P[:,0])[:,None]; p.morph['LookX']=V(0,0,.0085)*e; p.morph['LookY']=V(0,.0065,0)*e
    trim(p); front=ss(.0,.05,p.P[:,0])[:,None]
    if skin:
        rn=smooth_n(p.P,p.F); bal=nrm(p.P*V(1,.35,1.25)-V(-.03,1.24*.35,0)); p.sn=nrm(rn*(1-.85*front)+bal*.85*front); im=look(tex(q))
        key='ear' if p.P[:,0].max()<.04 else 'skin'; ear=key=='ear'
        def paint(P,N,uv,f,im=im,ear=ear):
            if not ear: return facepaint(P,N,uv,f,im)
            c=Paint(len(P),SKIN); l=im(P,N,uv,f)[:,:3].mean(1); c.on(np.where(l<.80,-1,1),'e09a78'); return c.c
        nose=ss(.045,.015,abs(p.P[:,2]))*ss(.05,.09,p.P[:,0])*ss(1.165,1.18,p.P[:,1]); p.ink=(1-nose)*(1-.45*ss(1.17,1.14,p.P[:,1])); under=(rn[:,1]<-.02)&(p.P[:,1]<1.21)&(p.P[:,0]<.098); p.ink=np.where(under|(p.ink<.02),0,p.ink); add(p,1,1.,paint,atlas=(768,768,'face'))
        if not ear: EYEHOLE.append(p)
    else:
        p.sn=nrm(np.tile(V(1,.2,0),(len(p.P),1)))
        if 'Brow' in n: im=grow_alpha(tex(q),27,'1c1f48',.22); at=(384,96)
        elif 'Mouth' in n: im=tex(q).copy(); im[...,3]=1; at=(192,192)
        elif 'Iris' in n: im=IRIS; at=(512,256)
        elif 'White' in n: im=np.ones((8,8,4),np.float32); im[...,:3]=hx('fffaf5'); im[0:3,:,:3]=hx('cfc4dc'); at=(64,64)
        else: im=band(tex(q),'120d22',up=2. if 'line' in n else 0.) if 'line' in n else grow_alpha(tex(q),5,'120d22',.36,3.); at=(640,160) if 'line' in n else (128,128)
        if 'Mouth' in n:
            t=im[...,:3]; l=t.mean(2); o=np.where((l>.75)[...,None],hx('ffffff'),np.where((t[...,0]>.75)[...,None],hx('f2837c'),hx('7a1f30'))); im[...,:3]=o
        add(p,3,0.,look(im),atlas=at)
# ---------- 살: 목, 팔, 종아리, 손
body=[]
ARM={s:(V(0,1.085,.15*s),V(0,.9536,.3448*s),V(0,.8305,.5272*s)) for s in SIDE}
def along(P,s,i=0): a,b=ARM[s][i],ARM[s][i+1]; d=b-a; L=np.linalg.norm(d); return ((P-a)@(d/L))/L
def fist(q):
    """손가락 마디를 굽혀 주먹 쥔 모양과의 차이를 구한다"""
    P=q['P'].astype(float); nd=np.array(q['jt'])[q['J']]; out={}
    for side,sg,H_ in (('left',1,HL),('right',-1,HR)):
        M={}
        for f in ('Thumb','Index','Middle','Ring','Little'):
            M_=np.eye(4)
            for k,seg_ in enumerate(('Proximal','Intermediate','Distal')):
                n=side+f+seg_; j=R0[n]
                if f=='Thumb': a=[.35,.55,.75][k]; Q=rot((0,1,0),-sg*a*.9)@rot((0,0,1),sg*[.35,.15,.1][k])
                else: Q=rot((0,0,1),sg*[1.25,1.55,1.15][k])
                T=np.eye(4); T[:3,:3]=Q; T[:3,3]=j-Q@j; M_=M_@T; M[n]=M_
        D=np.zeros_like(P)
        for c in range(4):
            names=np.array([own[i] for i in nd[:,c]])
            for n,m_ in M.items():
                k=names==n
                if k.any(): D[k]+=q['W'][k,c:c+1]*((P[k]@m_[:3,:3].T+m_[:3,3])-P[k])
        out['Fist'+('L' if side=='left' else 'R')]=R(D)@X[H_][0].T
    return out
whole=[]
for q,P,b,w,_ in Q:
    if 'Body_00_SKIN' in q['mat']: w0=Part(P,q['F'],b,w); w0.morph=fist(q); whole.append(trim(w0))
for i,p in enumerate(whole):
    hands=abs(p.P[:,2]).max()>.6; feet=p.P[:,1].max()<.13
    if feet or (p.P[:,1].min()>1.1): continue
    if hands:
        def paint(P,N,uv,f):
            s=np.sign(P[:,2]); t=np.where(s>0,along(P,1,1),along(P,-1,1)); L=np.linalg.norm(ARM[1][2]-ARM[1][1]); d=(t-1)*L; c=Paint(len(P),SKIN); up=N[:,1]
            c.on(d-.088-.006*np.cos(P[:,0]*150),NAVY); c.on(abs(d-.080)-.0035,'4a5596'); c.on(np.where(up>.25,np.hypot(d-.042,P[:,0]-.01)-.021,1),GOLD); c.on(np.where(up>.25,abs(np.hypot(d-.042,P[:,0]-.01)-.021)-.003,1),'8a4a12'); return c.c
        p=trim(p); p.sn=relax(p.P,p.F,smooth_n(p.P,p.F),1); add(p,1,.8,paint,dens=1.1); body.append(p); continue
    p=clip(p,lambda P: np.maximum.reduce([np.maximum(along(P,1),along(P,-1))-.45,np.where((np.hypot(P[:,0],P[:,2])<.10),P[:,1]-1.06,-1),np.where(P[:,1]<.5,.40-P[:,1],-1)])); p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),4)); p.ink=np.where((p.P[:,1]>1.10)&(np.hypot(p.P[:,0],p.P[:,2])<.12),0,p.ink); add(p,1,1.,flat(SKIN),dens=.35); body.append(p)
allbody=Part(np.concatenate([p.P for p in whole]),np.zeros((0,3)),np.concatenate([p.bones for p in whole]),np.concatenate([p.w for p in whole]))
def folds(q,k=9.,cut=.035,rough=1.):
    """원래 그림의 주름을 또렷한 그늘 조각으로 바꾼다"""
    im=tex(q)[...,:3].mean(2); im=cv2.GaussianBlur(cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA),(0,0),3.2); d=im-cv2.GaussianBlur(im,(0,0),k*4); s=d.std(); m=(d/s).astype(np.float32); return look(np.repeat(m[...,None],4,2))
def fold_on(c,v,lo=-.42,deep=-1.6): c.shade(np.where(v<lo,-1,1),.24); return c
c=sdf(ell((.020,1.172,0),(.080,.034,.082)),(-.08,1.12,-.10),(.12,1.22,.10),.010,300,HEAD); add(c,1,0.,flat(SKIN,.02),dens=.3)   # 턱 밑 그늘
# ---------- 재킷과 티셔츠
qt=next(x for x in Q if 'Tops' in x[0]['mat']); q,P,b,w,_=qt; ch=parts_of(q['F'],np.arange(len(P))); size={k:(ch==k).sum() for k in set(ch)}; tor=max(size,key=size.get); slv=[k for k,v in size.items() if v==515]; FT=folds(q)
wide=lambda y: .038+.030*ss(.80,1.08,y)
def torso(off,sx):
    p=trim(base(q,P,b,w,ch==tor)); n=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),3)); y=p.P[:,1]; p.P[:,0]=p.P[:,0]*sx; p.P[:,2]=p.P[:,2]*sx; p.P+=n*off; return p
T0=trim(base(q,P,b,w,ch==tor)); T1=torso(.004,.90); TREE=__import__('scipy.spatial',fromlist=['x']).cKDTree(T0.P)
tee=clip(clip(torso(-.004,.86),lambda P: P[:,1]-.735),lambda P: np.maximum(.79-P[:,1],np.where(P[:,0]>0,wide(P[:,1])+.022-abs(P[:,2]),-1)))
def tpaint(P,N,uv,f):
    c=Paint(len(P),CREAM); fold_on(c,FT(P,N,uv,f)[:,0],-.9); c.shade(np.where(P[:,0]>0,wide(P[:,1])-.013-abs(P[:,2]-.004),1)*-1+.0,.2) if False else None; c.on(abs(P[:,1]-.747)-.0016,'d8b98c'); c.shade(np.where((P[:,0]>0)&(P[:,2]<0),wide(P[:,1])*.62+P[:,2],1),.22); return c.c
tee.sn=nrm(relax(tee.P,tee.F,smooth_n(tee.P,tee.F),6)); add(tee,0,.8,tpaint)
jac=torso(.004,.90); y=jac.P[:,1]; bag=np.exp(-((y-.86)/.05)**2)*.012; r=nrm(jac.P*V(1,0,1)); jac.P+=r*bag[:,None]; jac=clip(clip(jac,lambda P: P[:,1]-.800),lambda P: np.where(P[:,0]>0,abs(P[:,2])-wide(P[:,1]),1))
def jpaint(P,N,uv,f):
    c=Paint(len(P),YEL); x,y,z=P.T; back=x<0
    c.on(np.where(back,poly(-z/.155,(y-.945)/.205,BOLT)*.16,1),'1f2447'); c.on(np.where(back,abs(poly(-z/.155,(y-.945)/.205,BOLT)*.16-.004)-.0018,1),'fff0a0')
    for s in SIDE: # 주머니
        u=(z*s-.105); v=(y-.862); a=.35; X=u*np.cos(a)+v*np.sin(a); Y=-u*np.sin(a)+v*np.cos(a); d=np.maximum(abs(X)-.008,abs(Y)-.034); c.on(np.where(~back,d-.003,1),NAVY); c.on(np.where(~back,d,1),WHITE)
    fold_on(c,FT(P,N,uv,f)[:,0]); c.shade(np.where(back,1,1),.2); return c.c
jac.sn=nrm(relax(jac.P,jac.F,smooth_n(jac.P,jac.F),7)); add(jac,0,1.,jpaint)
sleeves=[]
for k in slv:
    p=trim(base(q,P,b,w,ch==k)); s=1 if p.P[:,2].mean()>0 else -1; a,e=ARM[s][0],ARM[s][1]; d=nrm(e-a); t=along(p.P,s); ax=a+d*(t*np.linalg.norm(e-a))[:,None]; dd,ii=TREE.query(p.P); near_=ss(.45,.0,t)[:,None]; mv=(T1.P-T0.P)[ii]; p.P=np.where((dd<1e-4)[:,None],p.P+mv,p.P+mv*near_); p.P=ax+(p.P-ax)*(1.+.20*np.exp(-((t-.50)/.22)**2))[:,None]; p=clip(p,lambda P: .74-along(P,s)); p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),6))
    def spaint(P,N,uv,f,s=s): c=Paint(len(P),YEL); fold_on(c,FT(P,N,uv,f)[:,0]); t=along(P,s); return c.c
    add(p,0,1.,spaint); sleeves.append((s,p,a,d,np.linalg.norm(e-a)))
def cuff(srcp,o,d,s0,prof,n=40,K=3,ref=V(1,0,0),like=None,near=.02,rib=0,ribd=.0):
    """옷 끝을 감싸는 고리. prof: [(축 방향 자리, 겉으로 나온 정도), ...]"""
    x=nrm(ref-d*(ref@d)); z=np.cross(d,x); rel=srcp-o; h=rel@d; k=abs(h-s0)<near; X,Z=rel[k]@x,rel[k]@z; cx,cz=X.mean(),Z.mean(); th=np.arctan2(Z-cz,X-cx); r=np.hypot(X-cx,Z-cz); A=np.stack([np.ones_like(th)]+[g(th*i) for i in range(1,K+1) for g in (np.cos,np.sin)],1); co=np.linalg.lstsq(A,r,rcond=None)[0]; t=np.arange(n)*2*np.pi/n; rr=np.stack([np.ones_like(t)]+[g(t*i) for i in range(1,K+1) for g in (np.cos,np.sin)],1)@co
    rows=[]
    for a,off in prof: q=rr+off+(ribd*np.where(np.arange(n)%2,1,0) if off>0 else 0); rows.append(o+d*a+np.outer(cx+q*np.cos(t),x)+np.outer(cz+q*np.sin(t),z))
    return loft(rows,caps=False)
def ribs(P,o,d,n,ref=V(1,0,0)): x=nrm(ref-d*(ref@d)); z=np.cross(d,x); r=P-o; return (np.arctan2(r@z,r@x)*n/(2*np.pi))%1
def ribpaint(col,o,d,n,dark='161c42'):
    def f(P,N,uv,_): c=Paint(len(P),col); c.on(np.where(ribs(P,o,d,n)<.22,-1,1),dark); return c.c
    return f
for s,p,a,d,L in sleeves:
    h0=.72*L; P_,F_=cuff(p.P,a,d,h0,[(h0-.010,-.012),(h0-.004,.003),(h0+.006,.008),(h0+.030,.007),(h0+.038,.001),(h0+.034,-.010),(h0+.020,-.024),(h0+.012,-.043)]); c=stick(solid(P_,F_,0),p); add(c,0,.9,ribpaint(NAVY,a,d,34))
    # 장갑 손목
    a2,e2=ARM[s][1],ARM[s][2]; d2=nrm(e2-a2); L2=np.linalg.norm(e2-a2); B=allbody.P[(allbody.P[:,2]*s>.3)]; P_,F_=cuff(B,a2,d2,L2*.93,[(L2-.062,-.006),(L2-.060,.007),(L2-.050,.0125),(L2-.012,.0125),(L2+.002,.009),(L2+.008,.000)],near=.03); c=solid(P_,F_,FL if s<0 else FR)
    def gp(P,N,uv,f,a2=a2,d2=d2,L2=L2): h=(P-a2)@d2-L2; c=Paint(len(P),NAVY); c.on(abs(h+.031)-.0075,RED); c.on(np.where(N[:,1]>.2,np.maximum(abs(h+.031)-.011,abs(P[:,0])-.012),1),GOLD); return c.c
    add(c,0,.9,gp)
# 밑단
HO=V(0,0,0); UP=V(0,1,0); P_,F_=cuff(jac.P,HO,UP,.812,[(.822,-.012),(.816,.004),(.806,.009),(.782,.009),(.770,.003),(.768,-.009),(.782,-.014)],n=56,K=4,near=.016); hem=clip(stick(solid(P_,F_,0),jac),lambda P: np.where(P[:,0]>0,abs(P[:,2])-wide(P[:,1]),1)); hem.sn=smooth_n(hem.P,hem.F); add(hem,0,.9,ribpaint(NAVY,HO,UP,70))
# 지퍼 선: 열린 앞섶을 따라가는 도톰한 띠
import scipy.spatial as sps
for s in SIDE:
    ys=np.linspace(.772,1.085,22); fr=np.concatenate([jac.P[jac.P[:,0]>0],hem.P[hem.P[:,0]>0]]); pts=[]
    for yy in ys: zz=s*wide(yy); i=np.argsort(np.hypot((fr[:,1]-yy)*.7,fr[:,2]-zz))[:6]; pts.append((np.percentile(fr[i,0],70)+.001,yy,zz,.0085,.0055))
    pth=np.array(pts); pth[:,0]=np.convolve(np.r_[[pth[0,0]]*2,pth[:,0],[pth[-1,0]]*2],np.ones(5)/5,'valid'); P_,F_=loft(sweep(pth,ring(8,3),V(1,0,0))); c=stick(solid(P_,F_,0),jac,hem)
    add(c,0,.6,lambda P,N,uv,f: Paint(len(P),'e9ecff').on(np.where((P[:,1]/.0085)%1<.38,-1,1),'5a6294').c)
# ---------- 바지: 품이 넓은 칠부
q,P,b,w,_=next(x for x in Q if 'Bottoms' in x[0]['mat']); FB=folds(q); p=trim(base(q,P,b,w)); s=np.sign(p.P[:,2]); y=p.P[:,1]; ax=np.stack([.004+.004*ss(.71,.4,y),y,s*np.interp(y,[.1,.4,.71],[.128,.114,.088])],1); leg=ss(.76,.66,y); k=1+leg*(.16+.42*ss(.66,.34,y)); d=p.P-ax; d[:,2]=np.where(d[:,2]*s<0,d[:,2]*np.minimum(k,1.30),d[:,2]*k); d[:,0]*=k; d[:,1]=0; p.P=ax+d; p.P=np.where((y>.74)[:,None],p.P*V(.96,1,.98),p.P); p=clip(p,lambda P: P[:,1]-.325); PANT='303b78'
def bpaint(P,N,uv,f):
    c=Paint(len(P),PANT); x,y,z=P.T; sd=(abs(z)>.12)&(y<.74); c.on(np.where(sd,abs(x+.004)-.0085,1),'8fb4f0'); fold_on(c,FB(P,N,uv,f)[:,0],-.7); c.on(np.where((x>0)&(y>.62)&(abs(z)<.05),abs(z-.0)-.0014,1),'171d44'); return c.c
p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),7)); pants=add(p,0,1.,bpaint)
def box_part(c,size,R,b,p=5.,bulge=.35,n=20):
    """모서리가 둥근 주머니"""
    r=ring(n,p); rows=[]
    for u,k in ((0.,.96),(.0,1.),(.55,1.),(.85,.95),(1.,.80)): rows.append(np.stack([r[:,0]*size[0]*k,r[:,1]*size[1]*k,np.full(n,u*size[2])],1))
    P,F=loft(rows); return P@np.asarray(R).T+c,F
for s in SIDE:
    tb=TL if s<0 else TR; near=p.P[(p.P[:,2]*s>0)&(abs(p.P[:,1]-.52)<.05)&(abs(p.P[:,0])<.03)]; zo=(near[:,2]*s).max(); R_=np.stack([V(1,0,0),V(0,1,.10*s),V(0,-.10,s)],1)
    P_,F_=box_part(V(-.004,.515,s*(zo-.012)),(.052,.058,.034),R_,tb); add(stick(solid(P_,F_,tb),p),0,.8,lambda P,N,uv,f: Paint(len(P),'2a346c').c)
    P_,F_=box_part(V(-.004,.560,s*(zo-.012)),(.057,.024,.042),R_,tb); add(stick(solid(P_,F_,tb),p),0,.8,lambda P,N,uv,f,z0=s*(zo+.03): Paint(len(P),PANT).on(np.hypot(P[:,0]+.004,P[:,1]-.556)-.0095,'fff0c0').on(abs(np.hypot(P[:,0]+.004,P[:,1]-.556)-.0095)-.0018,'141a3e').c)
    m=p.P[(p.P[:,2]*s>0)]; P_,F_=cuff(m,HO,UP,.345,[(.352,-.004),(.366,.006),(.356,.0115),(.324,.0125),(.314,.006),(.318,-.008),(.330,-.026),(.336,-.056)],n=36,near=.022); add(stick(solid(P_,F_,0),p),0,.9,lambda P,N,uv,f: Paint(len(P),'3d4a92').on(abs(P[:,1]-.330)-.0014,'1d2454').c)
    # ---------- 양말과 신발
    O=OL if s<0 else OR; A=V(0,.1,.128*s); rows=[]
    for yy,r in ((.150,.047),(.170,.050),(.180,.053),(.188,.050),(.198,.054),(.208,.0505),(.220,.0545),(.232,.0530),(.238,.0470),(.232,.040)): t=np.arange(28)*2*np.pi/28; tz=.128-.016*(yy-.1)/.3; rows.append(np.stack([.004+r*1.02*np.cos(t),np.full(28,yy)+.003*np.sin(t*2+yy*90),s*tz+r*.95*np.sin(t)],1))
    P_,F_=loft(rows,caps=False); c=solid(P_,F_,0); X=np.zeros((len(P_),17)); k=ss(.13,.22,P_[:,1]); X[:,SL if s<0 else SR]=k; X[:,O]=1-k; add(setw(c,X),0,.8,lambda P,N,uv,f: Paint(len(P),WHITE).on(abs(P[:,1]-.226)-.0035,RED).c)
    out=V(.02,0,.004*s)
    def st(P): # 밑창 모양: 앞이 넓은 타원
        x=P[:,0]-.055; z=(P[:,2]-A[2]-.004*s); hw=.046+.013*ss(-.08,.08,x); L=.137; return (np.sqrt((x/L)**2+(z/hw)**2+1e-9)-1)*.05 if False else np.maximum(np.hypot(np.maximum(abs(x)-(L-.055),0),z*.055/hw)-.055,-1)
    sole=lambda P: np.maximum(st(P)-.004,abs(P[:,1]-.010)-.0215)
    upper=SU(.022,ell(A+V(.125,-.046,.004*s),(.070,.060,.057)),ell(A+V(.045,-.030,.002*s),(.085,.062,.050)),ell(A+V(-.030,-.035,0),(.052,.062,.049)),cone(A+V(-.012,-.02,0),A+V(-.010,.066,0),.052,.055))
    up=both(upper,lambda P: np.maximum(-P[:,1]+.012,P[:,1]-.178)); tongue=ell(A+V(.052,.062,0),(.020,.052,.037),rot((0,0,1),-.30)); collar_=lambda P: np.hypot(np.hypot(P[:,0]+.012,(P[:,2]-A[2])*1.05)-.050,P[:,1]-.172)-.013
    toe=sub(ell(A+V(.128,-.052,.004*s),(.076,.050,.061)),lambda P: P[:,0]-.120,.004) if False else both(ell(A+V(.120,-.054,.004*s),(.084,.054,.0625)),lambda P: .138-P[:,0]+.25*(P[:,1]-.05))
    f=SU(.004,lambda P: sole(P)-.0,SU(.006,up,tongue,collar_),toe); lo,hi=A-V(.13,.125,.09),A+V(.23,.15,.09)
    def shoe(P,N,uv,f_,A=A,s=s):
        c=Paint(len(P),RED); x=P[:,0]; y=P[:,1]; z=(P[:,2]-A[2])*s
        c.on(np.maximum(abs(z)-.026+.05*(x-.10),np.maximum(.040-x,x-.140)) if False else np.maximum(abs(z)-.024,np.maximum(.030-x,x-.137)),WHITE)           # 끈 자리
        for i in range(4): xx=.052+i*.024; yy=.150-i*.024; c.on(np.maximum(abs((x-xx)*.75+(y-yy)*.0)-.0052,np.maximum(abs(z)-.036,.05-y)) ,'dfe4ff'); c.on(np.maximum(abs(abs((x-xx)*.75)-.0052)-.0012,np.maximum(abs(z)-.036,.05-y)),'7a80a8')
        c.on(tongue(P)-.0025,WHITE); c.on(collar_(P)-.002,'b01f30'); c.on(toe(P)-.0015,WHITE); c.on(abs(toe(P)-.003)-.0013,'8d1626')
        c.on(np.where(abs(z)>.03,poly((x+.012)/.085,(y-.092)/.11,BOLT*V(1,1))*.09,1),'ffd23f')
        c.on(np.maximum(-x-.075,0)+np.maximum(y-.12,0)-.001 if False else np.where(x<-.058,abs(z)-.020,1),WHITE)
        c.on(np.where(y<.0315,-1,1),WHITE); c.on(abs(y-.0315)-.0012,'8a8fb5'); c.on(np.where(y<.012,-1,1),'ff8a2a') ; c.on(abs(y-.012)-.0010,'8a8fb5'); return c.c
    c=sdf(f,lo,hi,.0052,3400,O); c.sn=nrm(relax(c.P,c.F,c.sn,2)); add(c,0,1.,shoe)
# ---------- 세운 깃
rows=[]; n=46; th=np.linspace(.44,2*np.pi-.44,n)
def neck(h,r,th): return np.stack([-.012+r*1.0*np.cos(th)-.02*h*2,1.075+h*(1.05-.35*np.cos(th))-.035*np.maximum(np.cos(th),0)**1.5,r*1.10*np.sin(th)],1)
R_=[neck(h,r,th) for h,r in ((-.030,.086),(.0,.096),(.030,.105),(.062,.120),(.092,.140),(.098,.143),(.094,.136),(.060,.113),(.028,.097),(-.02,.082))]; P_,F_=loft(np.array(R_).transpose(1,0,2),True,True); c=solid(P_,F_,CHEST)
add(c,0,1.,lambda P,N,uv,f: Paint(len(P),'2c3770').on(np.where((np.arctan2(P[:,2],P[:,0]+.012)*9.5)%1<.16,-1,1),'171d45').c)
# ---------- 목도리
def wrap(y0,tilt,r,wd,tk,ph,n=44):
    t=np.linspace(0,2*np.pi,n,endpoint=False); C=np.stack([-.012+r*1.02*np.cos(t),y0+tilt*np.cos(t)+.006*np.sin(3*t+ph),r*1.12*np.sin(t)],1); m=12; a=np.arange(m)*2*np.pi/m; rows=[]
    for i in range(n):
        o=nrm(V(np.cos(t[i]),.42,np.sin(t[i])*1.0)); u=np.cross(o,nrm(V(-np.sin(t[i]),0,np.cos(t[i])))); w=wd*(1+.16*np.sin(2*t[i]+ph)); crease=1-.30*np.exp(-((((a-.9-.5*np.sin(t[i]+ph)+np.pi)%(2*np.pi))-np.pi)/.35)**2); rows.append(C[i]+np.outer(np.cos(a)*tk*crease,o)+np.outer(np.sin(a)*w*crease,u))
    R=np.array(rows); return R
def ringmesh(R): R=np.concatenate([R,R[:1]]); return loft(R,True,False)
scarf=[]
for y0,tilt,r,wd,tk,ph in ((1.088,-.026,.104,.034,.021,0.),(1.112,-.016,.094,.026,.018,2.1)):
    P_,F_=ringmesh(wrap(y0,tilt,r,wd,tk,ph)); c=solid(P_,F_,CHEST); scarf.append(add(c,0,1.,flat(RED)))
def drape(u,v): # 앞으로 늘어진 세모
    z=(u-.5)*2*(1-v)*.115+.012*v; y=1.090-.135*v+.03*abs(u-.5)*2*(1-v); x=.112+.040*np.sin(np.pi*min(1,v*1.15+.1))*(1-.45*abs(u-.5)*2)+.007*np.sin(u*14+v*3)*(1-v*.6); return V(x,y,z)
g=[[drape(u,v) for u in np.linspace(0,1,20)] for v in np.linspace(0,.985,14)]; g=np.array(g); bk=g[:,::-1]-V(.012,0,0); P_,F_=loft(np.concatenate([g,bk],1),True,True); c=solid(P_,F_,CHEST)
add(c,0,1.,lambda P,N,uv,f: Paint(len(P),RED).shade(np.where(((P[:,2]*7+(P[:,1]-1.0)*9)%1)<.26,-1,1),.24).c)
def disc(c,n_,r,prof,b,m=26): # 둥근 단추
    n_=nrm(V(*n_)); x=nrm(np.cross(n_,V(0,1,.01))); y=np.cross(n_,x); t=np.arange(m)*2*np.pi/m; return solid(*loft([c+n_*h+np.outer(np.cos(t)*r*k,x)+np.outer(np.sin(t)*r*k,y) for h,k in prof]),b)
c=disc(V(.128,1.080,-.062),(1.,.12,-.42),.027,[(-.008,.96),(.002,1.),(.007,1.),(.010,.80),(.008,.74),(.016,.55),(.019,.2)],CHEST); add(c,4,.8,flat(GOLD))
# ---------- 머리카락
CEN=V(-.004,1.272,0); SK=V(.118,.128,.108)
def on_scalp(az,el,k=1.): a,e=np.radians(az),np.radians(el); return CEN+SK*k*V(np.cos(a)*np.cos(e),np.sin(e),np.sin(a)*np.cos(e))
SEC=np.array([(-1,0),(-.62,.50),(-.10,.92),(.10,.92),(.62,.50),(1,0),(.55,-.42),(0,-.55),(-.55,-.42)],float)
def lock(pts,wd,tk,up,n=9,col=HAIR,prof=(.62,.95,1.,.78,.42,.0),tipsw=1.,bias=0.,ink=1.,kind=2):
    q=spline(np.array(pts,float),n); u=np.linspace(0,1,n); pr=np.interp(u,np.linspace(0,1,len(prof)),prof); pth=np.concatenate([q[:,:3],(pr*wd)[:,None],(pr**.8*tk)[:,None]],1); pth[-1,3:]=.0006; sec=SEC.copy(); sec[:,0]+=bias*np.maximum(sec[:,1],0); P,F=loft(sweep(pth,sec,up)); c=solid(P,F,HEAD); k=np.repeat(u,len(SEC)); k=np.r_[k,0,1]; X=np.zeros((len(P),17)); s=ss(.35,1.,k)*.85*tipsw; X[:,HEAD]=1-s; X[:,SWING]=s; setw(c,X); ball=nrm((P-CEN)/SK); c.sn=nrm(c.sn*.85+ball*.45); m=np.r_[np.tile(SEC[:,1],n),0,0]; c.gloss=np.clip(.53+.62*(GL-k)+.05*np.maximum(m,-.2),0,1); c.ink=c.ink*(1-.55*k**2)
    def pt(P,N,uv,f,col=col): return Paint(len(P),col).c
    return add(c,kind,ink,pt,dens=.30)
# 두피
t=np.arange(30)*2*np.pi/30; rows=[]
for e in np.linspace(-30,86,13): rows.append([on_scalp(np.degrees(a),e if np.cos(a)<.2 else max(e,np.interp(np.cos(a),[.2,.8,1.],[-6,22,30])),1.075) for a in t])
P_,F_=loft(rows,True,True); c=solid(P_,F_,HEAD); c.sn=nrm((P_-CEN)/SK); c.gloss=np.zeros(len(P_)); add(c,2,.5,flat(HAIR),dens=.3)
out=lambda c: nrm((c-CEN)/SK); GL=.40
def spike(az,el,flow,L,wd,tk=None,lift=.35,drop=0.,col=HAIR,**k):
    """두피에서 솟아 flow 쪽으로 휘는 머리 다발"""
    r=on_scalp(az,el,.90); o=out(r); f=nrm(V(*flow)); a=r+o*L*lift*.55+f*L*.18; b_=r+o*L*lift*.85+f*L*.55+V(0,drop*.3*L,0); e=r+o*L*lift*.70+f*L+V(0,drop*L,0); return lock([r,a,b_,e],wd,tk or wd*.55,out,col=col,**k)
# ---------- 바람을 받는 천: 재킷 자락, 소매 끝, 바지 밑단, 세모 자락
i0,i1=[next(i for i,p in enumerate(parts) if p is q) for q in (tee,pants)]
for i,p in enumerate(parts):
    x,y,z=p.P.T; e=np.zeros(len(y))
    if p.kind!=0: continue
    if i0<i<i1:
        arm=np.maximum(along(p.P,1),along(p.P,-1)); body_=abs(z)<.17; e=np.where(body_,ss(1.02,.78,y),ss(.30,.75,arm)*(arm<1.02)*.55)
    elif i>=i1 and y.max()<.80: e=ss(.52,.32,y)*(y>.27)*.9
    elif p.P[:,0].min()>.05 and y.max()<1.13: e=ss(1.09,.95,y)*1.1
    p.extra=np.clip(e,0,1)
hair0=len(parts)
rng=np.random.default_rng(4)
# 뒤로 뻗친 큰 가시: 위
for az,el,fl,L,wd in [(20,58,(.10,1.,.35),.150,.050),(-22,60,(.05,1.,-.45),.165,.052),(62,52,(-.10,.85,.75),.170,.052),(-62,52,(-.10,.85,-.80),.175,.054),(0,84,(-.55,1.,.10),.190,.056),(100,56,(-.50,.62,.70),.180,.054),(-100,56,(-.50,.66,-.72),.185,.054),(180,66,(-1.,.72,.05),.200,.060),(145,52,(-1.,.42,.45),.190,.056),(-145,52,(-1.,.46,-.45),.195,.056)]: spike(az,el,fl,L,wd,lift=.40)
# 옆과 뒤
for az,el,fl,L,wd in [(180,34,(-1.,.20,.0),.185,.058),(152,24,(-1.,.05,.35),.170,.052),(-152,24,(-1.,.05,-.35),.175,.052),(122,30,(-.80,.18,.62),.165,.050),(-122,30,(-.80,.18,-.62),.165,.050),(180,4,(-.75,-.45,.05),.135,.050),(155,-6,(-.60,-.62,.22),.120,.044),(-155,-6,(-.60,-.62,-.22),.120,.044),(130,-4,(-.55,-.60,.36),.105,.038),(-130,-4,(-.55,-.60,-.36),.105,.038),(180,-20,(-.40,-.95,.10),.085,.036),(160,-22,(-.35,-.95,.2),.075,.032),(-160,-22,(-.35,-.95,-.2),.075,.032)]: spike(az,el,fl,L,wd,lift=.30)
# 앞머리: 이마로 내려오는 갈래
def bang(az,el,tip,wd,bow=.030,col=HAIR,tk=None,**k):
    r=on_scalp(az,el,.93); e=V(*tip); m=(r+e)/2; o=out(m); return lock([r,r*.62+e*.38+out(r*.62+e*.38)*bow+V(0,.012,0),r*.28+e*.72+out(r*.28+e*.72)*bow*.72,e],wd,tk or wd*.42,out,col=col,**k)
bang(-30,66,(.128,1.276,-.078),.036); bang(-48,56,(.095,1.228,-.108),.034); bang(34,66,(.126,1.274,.080),.036); bang(50,56,(.094,1.226,.110),.034); bang(-10,72,(.150,1.262,-.028),.034); bang(16,70,(.148,1.270,.046),.032)
bang(-70,40,(.048,1.176,-.116),.028); bang(70,40,(.048,1.172,.117),.028)
bang(4,72,(.158,1.248,.012),.024,.044,col='ffd83a',tk=.016,prof=(.5,.9,1.,.95,.6,0)); bang(0,74,(.150,1.300,-.040),.020,.056,col='ffd83a',tk=.012)
spike(6,70,(.55,.80,.10),.10,.022,lift=.5,col='ffd83a')
# ---------- 헤드폰
hp=[]
for a in np.linspace(-1.62,1.62,30): hp.append((-.030-.006*np.cos(a),1.262+.166*np.cos(a),.143*np.sin(a),.017,.0075))
P_,F_=loft(sweep(np.array(hp),ring(12,3.),lambda c: c-V(-.03,1.262,0))); add(solid(P_,F_,HEAD),0,1.,lambda P,N,uv,f: Paint(len(P),RED).on(abs(P[:,0]+.034)-.0045,WHITE).c)
for s in SIDE:
    o=V(-.026,1.238,s*.112); d=V(.03,.02,s)
    c=disc(o,d,.056,[(.0,.86),(.004,1.),(.016,1.02),(.022,.94)],HEAD,30); add(c,0,1.,flat('1d2350'))
    c=disc(o+nrm(d)*.020,d,.052,[(.0,1.),(.004,1.06),(.020,1.06),(.026,.98),(.0262,.80),(.022,.76),(.026,.5),(.0275,.2)],HEAD,32)
    def cp(P,N,uv,f,o=o): r=np.hypot(P[:,0]-o[0],P[:,1]-o[1]); c=Paint(len(P),RED); c.on(r-.0395,NAVY); c.on(abs(r-.0405)-.0022,'5a0d1a'); c.on(poly((P[:,0]-o[0])/.062,(P[:,1]-o[1])/.066,BOLT)*.064,'ffd83a'); return c.c
    add(c,0,1.,cp)
