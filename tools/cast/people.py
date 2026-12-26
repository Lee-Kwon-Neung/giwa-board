"""동네 사람 열한 명. 바탕은 솔이와 같은 CC0 사람 모델이고 옷, 머리, 소품은 새로 만들었다. 멀리서 여럿이 나오므로 면을 아낀다."""
import copy; import sol; from sol import *; import fast_simplification as fs
FACE=[copy.deepcopy(p) for p in sol.parts[:9] if p.kind in (1,3) and p.P[:,1].min()>1.1 and p.P[:,1].max()>1.17]; WHOLE=[copy.deepcopy(p) for p in sol.whole]; SHOE=[copy.deepcopy(p) for p in sol.parts if p.kind==0 and len(p.P)>1300 and p.P[:,1].min()<.01]; SEC0=sol.SEC
QT,QB=sol.qt,next(x for x in sol.Q if 'Bottoms' in x[0]['mat'])
def deci(p,n):
    if len(p.F)<=n: return p
    inv=weld(p.P); m=inv.max()+1; Q=np.zeros((m,3)); Q[inv]=p.P; f=inv[p.F]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,2]!=f[:,0])]
    P_,F_=fs.simplify(Q.astype(np.float32),f.astype(np.int32),target_count=n); q=Part(np.asarray(P_,float),np.asarray(F_,int),*one(P_,0)); return stick(q,p,n=2)
def garment(ks,off,sx=.88,sz=None):
    sol.q,sol.P,sol.b,sol.w,_=QT; q,P,b,w,_=QT; p=trim(base(q,P,b,w,np.isin(sol.ch,ks))); n=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),3)); p.P=p.P*V(sx,1,sz or sx)+n*off; return p
def look1(k): return next(i for i,c in sol.size.items() if c==k)
SLV=[k for k,v in sol.size.items() if v==515]
def skirt(y0,y1,r0,r1,wave=.0,n=36,m=6,leg=.88,open_=None,cx=0.,k=0):
    """허리에서 퍼지는 치마나 코트 자락. 다리를 따라 반쯤 움직인다"""
    t=np.linspace(0,2*np.pi,n,endpoint=False) if open_ is None else np.linspace(open_,2*np.pi-open_,n); rows=[]
    for i in range(m):
        u=i/(m-1); r=r0+(r1-r0)*u**.85; w=1+wave*u*np.cos(t*9); rows.append(np.stack([cx+r*.86*w*np.cos(t),np.full(n,y0+(y1-y0)*u),r*1.10*w*np.sin(t)],1))
    for u in (.97,.5): r=(r0+(r1-r0)*u**.85)-.012; rows.append(np.stack([cx+r*.86*np.cos(t),np.full(n,y0+(y1-y0)*u),r*1.10*np.sin(t)],1))
    P,F=loft(rows,open_ is None,False); c=solid(P,F,HIP); X=np.zeros((len(P),17)); u=ss(y0,y1,P[:,1])*leg; s=ss(-.07,.07,P[:,2]); X[:,HIP]=1-u; X[:,TL]=u*(1-s); X[:,TR]=u*s; setw(c,X); c.extra=ss(y0,y1,P[:,1])*.9; return c
def dome(k,e0,front,col,kind=2,ne=8,nt=22,gl=True):
    t=np.arange(nt)*2*np.pi/nt; rows=[[on_scalp(np.degrees(a),e if np.cos(a)<.2 else max(e,np.interp(np.cos(a),[.2,.8,1.],front)),k) for a in t] for e in np.linspace(e0,86,ne)]
    P,F=loft(rows,True,True); c=solid(P,F,HEAD); c.sn=nrm((P-CEN)/SK); c.gloss=np.clip((P[:,1]-1.24)/.32,0,1) if gl else np.zeros(len(P)); add(c,kind,.6,flat(col),dens=.3); return c
def lk(pts,wd,tk,col,prof=(.62,.95,1.,.78,.42,.0),n=6): return lock(pts,wd,tk,out,n=n,col=col,prof=prof)
def bangs(col,L=1.,part=0.):
    for az,el,tip,wd in [(-30,66,(.130,1.283,-.078),.036),(-52,56,(.092,1.236,-.112),.034),(34,66,(.128,1.282,.080),.036),(54,56,(.090,1.234,.113),.034),(-10+part,72,(.150,1.272,-.030),.034),(14+part,70,(.148,1.274,.040),.033)]:
        r=on_scalp(az,el,.93); e=V(*tip); e[1]+=(1-L)*.05; m=lambda k,b: r*(1-k)+e*k+out(r*(1-k)+e*k)*b; lk([r,m(.38,.030)+V(0,.010,0),m(.72,.022),e],wd,wd*.42,col)
def fall(col,ends,wd=.040,front=.02):
    """옆과 뒤로 떨어지는 머리"""
    for az,yb,o,x in ends:
        r=on_scalp(az,52,.95); s=on_scalp(az,8,1.10); e=V(s[0]*o+x,yb,s[2]*o); lk([r,s,(s+e)/2+out(s)*.008,e],wd,wd*.45,col,prof=(.7,1.,1.,.95,.7,.05),n=7)
def short(col,wild=1.):
    for az,el,fl,L,wd in [(20,60,(.4,.6,.5),.085,.046),(-22,62,(.4,.6,-.5),.085,.046),(62,50,(-.2,.2,1.),.085,.046),(-62,50,(-.2,.2,-1.),.085,.046),(0,82,(-.6,.7,.1),.10,.052),(105,48,(-.6,-.1,.8),.09,.050),(-105,48,(-.6,-.1,-.8),.09,.050),(180,58,(-1.,.3,.05),.10,.056),(150,30,(-1.,-.4,.4),.09,.050),(-150,30,(-1.,-.4,-.4),.09,.050),(180,12,(-.7,-.9,.05),.09,.050),(140,-4,(-.5,-1.,.3),.075,.040),(-140,-4,(-.5,-1.,-.3),.075,.040),(82,20,(-.2,-1.,.3),.075,.032),(-82,20,(-.2,-1.,-.3),.075,.032)]: spike(az,el,fl,L*wild,wd,lift=.16,col=col,n=5)
def blob(f,lo,hi,h,tris,b,kind,col,ink=.9,paint=None): c=sdf(f,lo,hi,h,tris,b); c.gloss=np.clip((c.P[:,1]-1.24)/.32,0,1); return add(c,kind,ink,paint or flat(col))
def ring_(srcp,o,d,s0,prof,b_from,col,n=24,ref=V(1,0,0),near=.022): P_,F_=cuff(srcp.P,o,d,s0,prof,n=n,K=3,ref=ref,near=near); return add(stick(solid(P_,F_,0),b_from),0,.8,flat(col))
UPV,ZERO=V(0,1,0),V(0,0,0)
EYE=dict(brown=('2a1410','6a3a22','b0703c'),dark=('17141f','3a3448','7a708a'),green=('12241c','2f6a4c','8fd09a'),blue=('101c38','2f5a9c','8fc8f0'))
def iris2(col):
    a=sol.IRIS.copy(); l=a[...,:3]@np.array([.35,.5,.15]); A,B,C=[hx(k) for k in EYE[col]]; l=l[...,None]; m=np.where(l<.35,A+(B-A)*np.clip(l/.35,0,1),B+(C-B)*np.clip((l-.35)/.45,0,1)); a[...,:3]=np.where(l>.95,1.,m); return a
def face(d):
    sol.HAIR=d['hair'] if d['style']!='bald' else d['skin']; sol.SKIN=d['skin']; HL_=sol.HAIR; SK_=d['skin']
    for p0 in FACE:
        p=copy.deepcopy(p0); w,h=p.atlas[:2]; key=p.atlas[2:]; p.atlas=(max(16,int(w*.375)),max(16,int(h*.375)),*key); old=p.paint; keep={k:p.morph[k] for k in ('Blink','Joy') if k in p.morph}
        for k,v in {**dict(BrowJoy=.55,BrowSad=.22,BrowUp=.25,Joy=.18),**d.get('mood',{})}.items(): # 얼굴마다 타고난 표정
            if k in p.morph: p.P=p.P+p.morph[k]*v
        p.morph=keep; z=abs(p.P[:,2]); y=p.P[:,1]
        if w==384: p.P[:,1]+=-(d.get('arch',.45))*(z-.046)-6.*(z-.046)**2+.003      # 순한 눈썹
        k=ss(.030,.016,abs(y-1.172))*(p.P[:,0]>.05)*(p.kind==1) if p.kind==1 else float(w==192); p.P[:,1]+=k*np.minimum(z,.032)**2*d.get('smile',8.)   # 입꼬리
        def paint(P,N,uv,f,old=old,h_=HL_,s_=SK_):
            a=sol.HAIR,sol.SKIN; sol.HAIR,sol.SKIN=h_,s_; c=old(P,N,uv,f); sol.HAIR,sol.SKIN=a; return c
        p.paint=paint
        if p.kind==3 and w==384: # 눈썹은 머리 색
            def paint(P,N,uv,f,old=old): c=old(P,N,uv,f).copy(); c[:,:3]=hx(d.get('brow',d['hair']))*.62; return c
            p.paint=paint
        if p.kind==3 and w==512: p.paint=look(iris2(d.get('eye','brown')))
        if d.get('old') and p.kind==1 and p.P[:,0].max()>.05: # 웃음 주름
            def paint(P,N,uv,f,old=p.paint):
                c=old(P,N,uv,f); k=Paint(len(P),SK_); k.c[:]=c; y=P[:,1]; z=abs(P[:,2]); fr=P[:,0]>.03; k.on(np.where(fr,abs(np.hypot(y-1.165,z-.010)-.044)-.0010+9*((z<.030)|(y>1.205)|(y<1.165)),1),'b87a58'); k.on(np.where(fr,abs(y-1.312+.10*z)-.0010+9*(z>.045),1),'c08864'); return k.c
            p.paint=paint
        parts_().append(p)
    c=sdf(ell((.020,1.172,0),(.080,.034,.082)),(-.08,1.12,-.10),(.12,1.22,.10),.014,160,HEAD); add(c,1,0.,flat(SK_,.02),dens=.3)
def parts_(): return sol.parts
def skin_(d,arm,leg):
    """드러난 살: 목, 팔은 arm부터, 다리는 leg 아래로"""
    s=d['skin']
    for i,p0 in enumerate(WHOLE):
        p=copy.deepcopy(p0); p.morph={}
        if abs(p.P[:,2]).max()>.6: p=deci(trim(p),900); p.sn=relax(p.P,p.F,smooth_n(p.P,p.F),1); add(p,1,.8,flat(s),dens=.6); continue
        if p.P[:,1].max()<.13 or p.P[:,1].min()>1.1: continue
        p=clip(p,lambda P: np.maximum.reduce([np.maximum(along(P,1),along(P,-1))-arm,np.where(np.hypot(P[:,0],P[:,2])<.10,P[:,1]-1.06,-1),np.where(P[:,1]<.72,leg-P[:,1],-1)]))
        if len(p.F)==0: continue
        p=deci(p,900); p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),3)); p.ink=np.where((p.P[:,1]>1.10)&(np.hypot(p.P[:,0],p.P[:,2])<.12),0,p.ink); add(p,1,1.,flat(s),dens=.35)
def top(d,col,sleeve=.95,low=.70,fat=1.,off=.004,paint=None,fold=-.5):
    """몸통과 소매. sleeve는 어깨에서 손목까지 0~1"""
    B=[look1(1200)]; p=garment(B,off,.88*fat,.90*fat); FT_=sol.FT; y=p.P[:,1]; h=ss(.86,.72,y)[:,None]; p.P=p.P*(1+h*V(-.02,0,-.03)*(1 if fat<1.05 else 0)); MV=p.P-garment(B,0.,1.).P; TR0=garment(B,0.,1.).P; TR_=sol.sps.cKDTree(TR0); p=clip(p,lambda P: P[:,1]-low); p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),7))
    def tp(P,N,uv,f): c=Paint(len(P),col); fold_on(c,FT_(P,N,uv,f)[:,0],fold); return (paint(P,c) or c).c if paint else c.c
    p.extra=ss(.98,low,p.P[:,1])*.6; add(p,0,1.,tp); lim=sleeve*2-.0; arms=[]
    for k in SLV:
        a=garment([k],.0,1.,1.); s=1 if a.P[:,2].mean()>0 else -1; A,E,H=ARM[s]
        t1=along(a.P,s,0); t2=along(a.P,s,1); ax=np.where((t1<1)[:,None],A+(E-A)*np.clip(t1,-.3,1)[:,None],E+(H-E)*np.clip(t2,0,1.2)[:,None]); th=np.interp(np.where(t1<1,t1,1+t2),[0,.4,1,2],[.97*fat,.90*fat,.84,.80]); P0=a.P.copy(); dd,ii=TR_.query(P0); nr=ss(.42,.0,t1)[:,None]; q_=ax+(a.P-ax)*th[:,None]; a.P=np.where((dd<1e-4)[:,None],P0+MV[ii],q_*(1-nr)+(P0+MV[ii])*nr); a.ink=np.where(dd<1e-4,0.,a.ink)
        a=clip(a,lambda P: lim-np.where(along(P,s,0)<1,along(P,s,0),1+np.maximum(along(P,s,1),0))); a.sn=nrm(relax(a.P,a.F,smooth_n(a.P,a.F),5)); a.extra=ss(.2,1.,along(a.P,s,0))*.25
        def sp(P,N,uv,f): c=Paint(len(P),d.get('arm',col)); fold_on(c,FT_(P,N,uv,f)[:,0],fold); return c.c
        add(a,0,1.,sp); arms.append((s,a))
        i=0 if lim<=1 else 1; O=ARM[s][i]; D=ARM[s][i+1]-O; L=np.linalg.norm(D); D=D/L; h0=(lim-i)*L-.006
        ring_(a,O,D,h0,[(h0-.012,-.010),(h0-.008,.004),(h0+.004,.005),(h0+.008,-.004),(h0-.002,-.016)],a,d.get('cuff',col),n=16)
    ring_(p,ZERO,UPV,low+.004,[(low+.016,-.010),(low+.012,.004),(low-.004,.005),(low-.006,-.008),(low+.006,-.016)],p,d.get('hem',col),n=34)
    return p
def collar(col,h=.036,open_=.40,r=.0):
    n=26; th=np.linspace(open_,2*np.pi-open_,n); R_=[neck(a,b+r,th) for a,b in ((-.030,.084),(.004,.090),(h,.094),(h+.004,.100),(-.006,.112),(-.012,.106))]; P_,F_=loft(np.array(R_).transpose(1,0,2),True,True); add(solid(P_,F_,CHEST),0,.9,flat(col))
def bottom(d,col,k0=.10,k1=.10,low=.12,side=None,up=.80):
    q,P,b,w,_=QB; p=trim(base(q,P,b,w)); s=np.sign(p.P[:,2]); y=p.P[:,1]; ax=np.stack([.004+.004*ss(.71,.4,y),y,s*np.interp(y,[.1,.4,.71],[.128,.114,.088])],1); leg=ss(.76,.66,y); k=1+leg*(k0+k1*ss(.66,.34,y)); D=p.P-ax; D[:,2]=np.where(D[:,2]*s<0,D[:,2]*np.minimum(k,1.25),D[:,2]*k); D[:,0]*=k; D[:,1]=0; p.P=ax+D; p.P=np.where((y>.74)[:,None],p.P*V(.95,1,.96),p.P); p=clip(clip(p,lambda P: P[:,1]-low),lambda P: up-P[:,1]); FB_=sol.FB
    def bp(P,N,uv,f):
        c=Paint(len(P),col); fold_on(c,FB_(P,N,uv,f)[:,0],-.8)
        if side: c.on(np.where((abs(P[:,2])>.10)&(P[:,1]<.74),abs(P[:,0]+.004)-.008,1),side)
        return c.c
    p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),7)); p.extra=ss(.50,low,p.P[:,1])*.5; add(p,0,1.,bp)
    for s in SIDE:
        m=Part(p.P[p.P[:,2]*s>0],np.zeros((0,3),int),p.bones[p.P[:,2]*s>0],p.w[p.P[:,2]*s>0]); ring_(m,ZERO,UPV,low+.006,[(low+.018,-.008),(low+.012,.004),(low-.004,.004),(low-.006,-.008),(low+.010,-.020)],p,d.get('ankle',col),n=20)
    return p
def shoes(d,col,sole='f4f4fa',sock=None,boot=False):
    for p0 in SHOE:
        p=copy.deepcopy(p0); p=deci(p if sock else clip(p,lambda P: (.150 if not d.get('plain') else .125)-P[:,1]),520); p.sn=nrm(relax(p.P,p.F,smooth_n(p.P,p.F),1)); A2=p.P[:,2].mean()
        def sp(P,N,uv,f,z0=A2): c=Paint(len(P),col); x,y,z=P[:,0],P[:,1],P[:,2]-z0; c.on(np.maximum(abs(z)-.020,np.maximum(.034-x,x-.130)),d.get('lace','f4f4fa')) if not d.get('plain') else None; c.on(y-.032,sole); c.on(abs(y-.032)-.0014,'5a5470'); return c.c
        add(p,0,1.,sp,dens=.8)
    if sock:
        for s in SIDE:
            t=np.arange(16)*2*np.pi/16; O=OL if s<0 else OR; rows=[np.stack([.004+r*1.02*np.cos(t),np.full(16,yy),s*(.128-.016*(yy-.1)/.3)+r*.95*np.sin(t)],1) for yy,r in ((.150,.047),(.200,.050),(.236,.054),(.240,.047))]; P_,F_=loft(rows,caps=False); c=solid(P_,F_,0); X=np.zeros((len(P_),17)); k=ss(.13,.22,P_[:,1]); X[:,SL if s<0 else SR]=k; X[:,O]=1-k; add(setw(c,X),0,.8,flat(sock))
def pack_(col,strap,big=1.):
    c=sdf(SU(.02,box((-.165,.955,0),(.10*big,.24*big,.21*big),.035),box((-.215,.905,0),(.05,.11*big,.15*big),.022)),(-.30,.76,-.18),(-.06,1.14,.18),.012,420,CHEST)
    def pp(P,N,uv,f): c=Paint(len(P),col); c.on(abs(P[:,1]-1.02)-.004,strap); c.on(np.where(P[:,0]<-.225,abs(P[:,1]-.945)-.003,1),strap); return c.c
    add(c,0,1.,pp)
    for s in SIDE:
        q=[(-.10,1.10,.085*s,.018,.007),(.0,1.135,.092*s,.018,.007),(.095,1.06,.098*s,.018,.007),(.118,.96,.105*s,.017,.006),(.06,.86,.135*s,.014,.006),(-.09,.85,.135*s,.014,.006)]; P_,F_=loft(sweep(spline(q,12),ring(8,3),lambda c: c-V(0,c[1],0))); add(solid(P_,F_,CHEST),0,.8,flat(strap))
def capped(col,brim,back=False):
    r=lambda k: ell(CEN+V(-.004,.008,0),SK*k)
    c=sdf(both(r(1.17),lambda P: P[:,1]-(1.335 if back else 1.300)+.10*P[:,0]*(-1 if back else 1)) if 0 else both(r(1.17),lambda P: (1.330+.12*P[:,0] if back else 1.300-.10*P[:,0])-P[:,1]),(-.17,1.26,-.16),(.17,1.45,.16),.011,520,HEAD); add(c,0,1.,lambda P,N,uv,f: Paint(len(P),col).on(abs(P[:,2])-.0012,brim).on(np.where(P[:,0]>.05,np.hypot(P[:,2],P[:,1]-1.345)-.024,1),brim).c); s=-1 if back else 1
    b=sdf(both(ell((.10*s,1.302,0),(.155,.075,.118)),lambda P: abs(P[:,1]-1.304+.16*(P[:,0]*s-.10)+1.4*P[:,2]**2)-.006),(-.30,1.22,-.14),(.30,1.36,.14),.0075,360,HEAD); b=clip(b,lambda P: P[:,0]*s-.085); add(b,0,1.,flat(brim))
def person(d):
    sol.parts=[]; sol.SEC=np.array([(-1,0),(-.45,.85),(.45,.85),(1,0),(0,-.55)],float); face(d); H=d['hair']; st=d['style']; d['make'](d)
    if st=='bald': dome(1.02,-30,[-6,22,30],d['skin'],1,gl=False); [spike(az,el,(-.3,-.5,np.sign(az)*.9 if abs(az)<179 else 0),.055,.040,lift=.5,col=H,n=5) for az,el in ((78,14),(100,10),(124,6),(150,2),(-78,14),(-100,10),(-124,6),(-150,2),(179,0))]
    elif st=='perm':
        g=np.random.default_rng(3); f=[]
        for az in np.arange(0,360,30):
            for el in ((-12,14,40,64) if 60<az<300 else (44,66)): r=on_scalp(az+g.uniform(-8,8),el+g.uniform(-5,5),1.10); f.append(ell(r,V(1,1,1)*g.uniform(.040,.050)))
        f.append(ell(CEN+V(-.01,.03,0),SK*1.10)); u=SU(.006,*f); blob(both(u,sub(lambda P: P[:,0]*0-1,ell((.135,1.225,0),(.075,.078,.095)),.004)),(-.23,1.08,-.23),(.20,1.50,.23),.0115,1500,HEAD,2,H)
    elif st!='none':
        dome(1.075,-30,[-6,22,30],H)
        if st=='short': short(H,d.get('wild',1.)); bangs(H,d.get('bang',.9))
        if st in ('tail','twin'):
            bangs(H); [spike(az,el,fl,.09,.050,lift=.10,col=H,n=5) for az,el,fl in ((70,46,(-1.,.1,.3)),(-70,46,(-1.,.1,-.3)),(110,24,(-1.,.2,-.1)),(-110,24,(-1.,.2,.1)),(150,10,(-.6,.7,-.2)),(-150,10,(-.6,.7,.2)),(30,74,(-1.,.3,0)),(-30,74,(-1.,.3,0)))]; lk([on_scalp(66,40,1.),V(.052,1.20,.120),V(.046,1.13,.112)],.018,.010,H); lk([on_scalp(-66,40,1.),V(.052,1.20,-.120),V(.046,1.13,-.112)],.018,.010,H)
            for z in ((0,) if st=='tail' else (-1,1)):
                o=V(-.125,1.335,0) if z==0 else V(-.060,1.335,.105*z); q=[o,o+V(-.06,.03,.05*z),o+V(-.115,-.05,.085*z),o+V(-.11,-.17,.09*z),o+V(-.085,-.27,.075*z)]; [lk([a+b for a,b in zip(q,[V(0,0,0)]+[V(-.012*np.sin(j),0,j*.018)]*4)],.040,.024,H,prof=(.5,1.,1.05,.95,.6,.0),n=8) for j in (-1,0,1)]; blob(ell(o,(.026,.030,.030)),o-.05,o+.05,.010,90,HEAD,0,d.get('tie','ff5fa8'))
        if st=='long': bangs(H,1.,14); fall(H,[(62,1.02,1.02,-.01),(-62,1.02,1.02,-.01),(84,.98,1.05,-.03),(-84,.98,1.05,-.03),(108,.94,1.10,-.03),(-108,.94,1.10,-.03),(130,.91,1.12,-.03),(-130,.91,1.12,-.03),(152,.89,1.10,-.03),(-152,.89,1.10,-.03),(178,.88,1.08,-.03)],.046)
        if st=='bob': bangs(H,1.05); fall(H,[(60,1.14,.90,.01),(-60,1.14,.90,.01),(82,1.12,.96,0),(-82,1.12,.96,0),(106,1.11,1.0,0),(-106,1.11,1.0,0),(130,1.11,.98,0),(-130,1.11,.98,0),(155,1.11,.94,0),(-155,1.11,.94,0),(179,1.11,.92,0)],.046)
    if d.get('head'):
        for p in sol.parts:
            m=(p.w*(p.bones==HEAD)).sum(1)>.5; c=V(0,1.15,0); p.P=np.where(m[:,None],c+(p.P-c)*d['head'],p.P)
            for k in p.morph: p.morph[k]=np.where(m[:,None],p.morph[k]*d['head'],p.morph[k])
    sol.SEC=SEC0; return sol.parts
def buttons(col,xs=.12,n=4,dark='c8c0d8',y0=.80,dy=.075,two=0.):
    def f(P,c):
        fr=P[:,0]>0; c.on(np.where(fr,abs(P[:,2]-.016)-.0012,1),dark)
        for i in range(n):
            for z in ((0,) if not two else (-two,two)): c.on(np.where(fr,np.hypot(P[:,2]-z,P[:,1]-y0-i*dy)-.0075,1),col)
        return c
    return f
def specs(col):
    for s in SIDE:
        a=np.linspace(0,2*np.pi,15); q=np.stack([.128-.55*np.maximum(.047+.034*np.cos(a)-.02,0)**1.35-.0+.010,1.230+.028*np.sin(a),s*(.047+.034*np.cos(a)),np.full(15,.0038),np.full(15,.0038)],1); P_,F_=loft(sweep(q,ring(5),lambda c: c-V(.12,1.23,s*.047))); add(solid(P_,F_,HEAD),0,.3,flat(col))
        q=[(.112,1.236,s*.082,.004,.004),(.07,1.240,s*.118,.004,.004),(-.01,1.240,s*.130,.004,.004)]; P_,F_=loft(sweep(spline(q,5),ring(5),V(0,1,0))); add(solid(P_,F_,HEAD),0,.3,flat(col))
    P_,F_=loft(sweep(np.array([(.138,1.234,z,.0035,.0035) for z in (-.013,0,.013)]),ring(5),V(0,1,0))); add(solid(P_,F_,HEAD),0,.3,flat(col))
# ---------- 열한 명
SH='ffd7b4'
def student(d): # 교복 입은 여학생
    skin_(d,1.9,.60); top(d,'f8f8ff',.96,.72,paint=buttons('8a90b0',y0=.84,n=3)); c=skirt(.79,.50,.112,.178,.045); add(c,0,1.,lambda P,N,uv,f: Paint(len(P),'34447e').on(np.where(np.cos(np.arctan2(P[:,2]*.78,P[:,0])*9)<-.55,-1,1),'2a3768').on(abs(P[:,1]-.53)-.004,'e8ecff').c); collar('f8f8ff'); blob(SU(.004,ell((.128,1.055,.030),(.014,.020,.030)),ell((.128,1.055,-.030),(.014,.020,.030)),ell((.134,1.055,0),(.012,.013,.012))),(.10,1.02,-.07),(.16,1.09,.07),.006,220,CHEST,0,'e8435f'); shoes(d,'6a4038','3a2830','ffffff'); pack_('ff8ab8','d85a90',.92)
def hoodie(d): # 후드티 청년
    skin_(d,1.9,.0); top(d,'86cf62',.97,.70,1.02,.008); d2=garment([k for k,v in sol.size.items() if v in (298,164,156)],.004,.96,.96); d2.sn=nrm(relax(d2.P,d2.F,smooth_n(d2.P,d2.F),4)); add(d2,0,1.,flat('6fbb4e')); bottom(d,'474d78',.16,.22,.14); shoes(d,'f4f4fa')
def office(d): # 외근 나온 회사원
    skin_(d,1.9,.0); 
    def suit(P,c):
        x,y,z=P.T; fr=x>0; v=np.interp(y,[.86,1.10],[.004,.062]); c.on(np.where(fr&(y>.86),abs(z)-v,1),'f8f8ff'); c.on(np.where(fr&(y>.88),abs(z)-np.interp(y,[.88,.92,1.07,1.09],[.001,.013,.007,.012]),1),'c8364a'); c.on(np.where(fr&(y>.86),abs(abs(z)-v-.010)-.0014,1),'20264a'); c.on(np.where(fr,np.hypot(z,y-.83)-.007,1),'20264a'); c.on(np.where(fr&(z>.05),np.maximum(abs(y-1.00)-.003,abs(z-.085)-.022),1),'20264a'); return c
    top(d,'3c4676',.96,.66,1.,.008,suit); collar('f8f8ff',.030); bottom(d,'323a60',.10,.10,.12); shoes(dict(d,plain=1),'3a2a2c','2a2024'); specs('2a2438')
def star(d): # 노래방 앞 언니
    skin_(d,.44,.0); top(d,'ff62aa',.22,.76,paint=lambda P,c: c.on(np.where(P[:,0]>0,poly(P[:,2]/.075,(P[:,1]-.965)/.085,[(np.cos(a)*r,np.sin(a)*r) for a,r in zip(np.pi/2+np.arange(10)*np.pi/5,[1,.42]*5)])*.075,1),'ffe45a')); bottom(d,'3f3768',.12,.30,.13,'ff9ad0'); shoes(d,'ffdc4a'); capped('3f3768','ff62aa')
def granny(d): # 장 보러 나온 할머니
    skin_(d,1.9,.0); g=np.random.default_rng(8); D=[(g.uniform(-np.pi,np.pi),g.uniform(.66,1.10)) for _ in range(46)]
    def fl(P,c):
        a=np.arctan2(P[:,2],P[:,0])
        for i,(t,y) in enumerate(D): r=np.hypot(((a-t+np.pi)%(2*np.pi)-np.pi)*.13,P[:,1]-y); c.on(r-.013,['ffd0ec','ffe89a'][i%2]); c.on(r-.005,'ff7ab0')
        return c
    top(d,'b964b0',.92,.66,1.12,.010,fl); collar('8f4a8a',.02,.55); bottom(d,'7c6ca0',.24,.05,.15); shoes(dict(d,plain=1),'8a6ab8','efe6f4')
def grandpa(d): # 평상 할아버지
    skin_(d,1.9,.0); top(d,'f4ead4',.95,.70,1.02,.0); v=garment([look1(1200)],.014,.90,.93); v=clip(clip(v,lambda P: P[:,1]-.72),lambda P: np.where(P[:,0]>0,abs(P[:,2])-np.interp(P[:,1],[.80,1.10],[.004,.070]),1)); v.sn=nrm(relax(v.P,v.F,smooth_n(v.P,v.F),5)); add(v,0,1.,lambda P,N,uv,f: Paint(len(P),'6a7cbc').on(np.where((P[:,0]>0)&(P[:,1]>.80),np.maximum(abs(P[:,1]-.86)-.03,abs(abs(P[:,2])-.075)-.026),1),'56679f').c); collar('f4ead4',.024); bottom(d,'4c4c68',.16,.05,.12); shoes(dict(d,plain=1),'5c4a48','3a3038')
def baker(d): # 앞치마 두른 가게 주인
    skin_(d,.60,.0); top(d,'ffb448',.32,.72,1.06,.004); bottom(d,'4464a8',.14,.10,.12); a=garment([look1(1200)],.016,.94,.97); a=clip(clip(a,lambda P: P[:,1]-.72),lambda P: np.minimum(P[:,0]-.02,np.interp(P[:,1],[.88,.98,1.06],[.2,.085,.066])-abs(P[:,2]))); a=clip(a,lambda P: 1.055-P[:,1]); a.sn=nrm(relax(a.P,a.F,smooth_n(a.P,a.F),4)); W_='fdfdff'
    add(a,0,1.,lambda P,N,uv,f: Paint(len(P),W_).on(np.hypot(P[:,2],P[:,1]-.965)-.026,'ff8a5a').on(np.hypot(P[:,2]+.009,P[:,1]-.972)-.008,W_).c); s=skirt(.80,.47,.142,.172,.02,n=22,open_=0.,cx=.004); s=clip(s,lambda P: P[:,0]-.005); add(s,0,1.,lambda P,N,uv,f: Paint(len(P),W_).on(np.maximum(abs(P[:,1]-.66)-.045,abs(P[:,2])-.065),'eef0fa').on(abs(np.maximum(abs(P[:,1]-.66)-.045,abs(P[:,2])-.065))-.0016,'b8b8d0').c); shoes(d,'f4f4fa')
def summer(d): # 나들이 나온 언니
    skin_(d,1.9,.58); top(d,'4cc4bc',.90,.74,.98,.0,buttons('eafffb',y0=.84,n=3,dark='38a49c')); c=skirt(.80,.47,.114,.205,.030); add(c,0,1.,lambda P,N,uv,f: Paint(len(P),'fff0d4').on(abs(P[:,1]-.50)-.0035,'ffb08a').on(abs(P[:,1]-.515)-.0015,'ffb08a').c); collar('fff0d4',.022,.5); shoes(d,'ff8a8a','fff4e8')
def kid(d): # 축구하는 꼬마
    dome(1.05,-34,[-6,22,30],d['hair']); bangs(d['hair'],.9); skin_(d,.60,.58); top(d,'ffdc46',.34,.70,1.04,.006,lambda P,c: c.on(np.where(P[:,0]>0,np.minimum(np.maximum(abs(P[:,2])-.032,abs(P[:,1]-.992)-.009),np.maximum(abs(P[:,2]+.020-(P[:,1]-.992)*-.35)-.010,abs(P[:,1]-.95)-.050)),1),'3a70cc')); bottom(d,'4478d0',.34,.36,.46,'ffffff'); shoes(d,'f4f4fa','ff5a5a','ffffff'); capped('ff5656','d83a44',True)
def rider_(d): # 배달 기사
    skin_(d,1.9,.0); d['hem']='1f7a6c'; d['cuff']='1f7a6c'
    top(d,'2cb49c',.97,.72,1.04,.010,lambda P,c: c.on(np.where(P[:,0]>0,abs(P[:,2])-.004,1),'e8fff8').on(abs(P[:,1]-.90)-.014,'eafff4').on(abs(abs(P[:,1]-.90)-.017)-.0025,'1f7a6c')); d2=1; collar('1f7a6c',.040); bottom(d,'343b50',.12,.14,.13); shoes(d,'3a3450'); r=ell(CEN+V(-.010,.016,0),SK*1.30)
    f=both(r,sub(lambda P: P[:,0]*0-1,ell((.170,1.232,0),(.110,.075,.150)),.006)); c=sdf(f,(-.20,1.08,-.20),(.18,1.48,.20),.0115,1100,HEAD); add(c,0,1.,lambda P,N,uv,f: Paint(len(P),'3cdcbc').on(abs(P[:,2])-.018,'f4fffb').on(np.where(P[:,1]<1.13,-1,1),'2a3a4a').c); v=sdf(both(ell(CEN+V(-.004,.030,0),SK*1.36),both(sub(lambda P: P[:,0]*0-1,ell(CEN+V(-.004,.030,0),SK*1.31),.001),lambda P: np.maximum(abs(P[:,1]-1.345)-.032,.02-P[:,0]))),(-.05,1.29,-.20),(.20,1.40,.20),.0065,420,HEAD); add(v,5,.6,flat('9be4ff')); pack_('2cb49c','1f7a6c',1.18)
def sis(d): # 양갈래 꼬마
    skin_(d,.60,.60); top(d,'ff98c8',.30,.76,1.02,.004,lambda P,c: c.on(np.where(P[:,0]>0,np.minimum(np.hypot(P[:,2]-.016,P[:,1]-.965),np.hypot(P[:,2]+.016,P[:,1]-.965))-.017,1),'ffffff').on(np.where((P[:,0]>0)&(P[:,1]<.962),abs(P[:,2])+ (.962-P[:,1])*-1.*-.9-.034,1),'ffffff')); c=skirt(.80,.50,.118,.205,.05); add(c,0,1.,lambda P,N,uv,f: Paint(len(P),'ab86f8').on(abs(P[:,1]-.525)-.006,'d8c4ff').c); shoes(d,'f4f4fa','ff98c8','ffffff')
WHO=dict(
p0=dict(make=student,skin=SH,hair='6a4250',style='tail',eye='brown',mood=dict(BrowUp=.3)),
p1=dict(make=hoodie,skin='f8c9a0',hair='453c60',style='short',eye='dark',mood=dict(Grin=.6)),
p2=dict(make=office,skin='f6caa2',hair='40405a',style='short',wild=.6,bang=.7,eye='dark',head=.92,mood=dict(BrowSad=.3)),
p3=dict(make=star,skin=SH,hair='74cdee',style='long',eye='blue',head=.94,mood=dict(Joy=.35)),
p4=dict(make=granny,skin='f2c6a0',hair='cfc9da',style='perm',eye='dark',old=1,head=.94,mood=dict(EyeJoy=.55,Joy=.4)),
p5=dict(make=grandpa,skin='edbf98',hair='e4e0ea',style='bald',eye='dark',old=1,head=.92,mood=dict(EyeJoy=.35,BrowUp=.4)),
p6=dict(make=baker,skin='fbcfa8',hair='7a4e3c',style='bob',eye='brown',head=.94,mood=dict(Joy=.45)),
p7=dict(make=summer,skin=SH,hair='8a5842',style='long',eye='green',head=.94,mood=dict(Grin=.4)),
p8=dict(make=kid,skin='f4c094',hair='54404a',style='none',head=1.20,eye='brown',mood=dict(Joy=.6,EyeWide=.2)),
p9=dict(make=rider_,skin='f4c69c',hair='453c60',style='none',eye='dark',head=.92,arch=.2,mood=dict()),
p10=dict(make=sis,skin=SH,hair='a4643e',style='twin',head=1.20,eye='brown',tie='ffdc46',mood=dict(Joy=.3)))
def build(id): return person(dict(WHO[id]))
