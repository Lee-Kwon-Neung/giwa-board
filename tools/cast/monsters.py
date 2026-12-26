"""검은 신호에 물든 동네 물건 여섯. 앞은 +z. extra 1은 원래 물건(색이 돌아온다), 0은 풀려나면 사라지는 먹물 몸."""
from beastkit import *
Z=np.zeros(3); INKA,INKB,VEIN='46359c','2a1c66','ff4fae'
def wav(P,s,k=7.): p=P*k; return np.sin(p[:,0]*1.3+s+1.7*np.sin(p[:,1]*.9+s*2))+np.sin(p[:,1]*1.1-s+1.5*np.sin(p[:,2]*1.2+s))+np.sin(p[:,2]*1.2+s*3+1.6*np.sin(p[:,0]*1.0-s))
def ink(seed=0.,k=6.,vein=.10,lo=0.,hi=1.):
    """먹물 살: 아래로 갈수록 짙고, 물결 무늬 사이로 붉은 신호가 샌다"""
    def f(P,N,uv,_):
        c=Paint(len(P),INKA); w=wav(P,seed,k); c.on((P[:,1]-(lo+(hi-lo)*.38)-.05*w*(hi-lo))/k*4,INKB,.004); c.on((abs(w-.9)-vein*.9)/k,'6a2f9a'); c.on((abs(w-.9)-vein*.38)/k,VEIN); c.shade((abs(w+1.2)-.22)/k,.24); return c.c
    return f
def plain(col,*ops):
    def f(P,N,uv,_):
        c=Paint(len(P),col)
        for o in ops: o(c,P,N)
        return c.c
    return f
def scratch(col,seed,n,lo,hi,ax=2,w=.006,L=.10):
    g=np.random.default_rng(seed); Q=[(g.uniform(lo[0],hi[0]),g.uniform(lo[1],hi[1]),g.uniform(-1.2,1.2),g.uniform(.4,1.)) for _ in range(n)]
    def op(c,P,N):
        u,v=P[:,(ax+1)%3 if ax!=2 else 0],P[:,1]; fr=abs(N[:,ax])>.6
        for x,y,a,l in Q: X=(u-x)*np.cos(a)+(v-y)*np.sin(a); Y=-(u-x)*np.sin(a)+(v-y)*np.cos(a); c.on(np.where(fr,np.hypot(np.maximum(abs(X)-L*l,0),Y)-w*(1-np.minimum(abs(X)/(L*l),1)*.7),1),col)
    return op
def edge(col,size,cen,r,w=.018):
    """모서리의 밝은 닳은 자국"""
    s=np.asarray(size)/2; cen=np.asarray(cen)
    def op(c,P,N): q=np.sort(abs(P-cen)-s,1); c.on(np.where((q[:,1]>-w)&(q[:,2]>-.03),-1,1)+0*q[:,0],col,.5)
    return op
def rect(x,y,w,h,col,r=.0,front=True,ax=2):
    def op(c,P,N): u=P[:,0] if ax==2 else P[:,2]; fr=(N[:,ax]>.4) if front else (N[:,ax]<-.4); c.on(np.where(fr,np.maximum(abs(u-x)-w/2,abs(P[:,1]-y)-h/2),1),col)
    return op
def dot(x,y,r,col,front=True):
    def op(c,P,N): fr=(N[:,2]>.4) if front else (N[:,2]<-.4); c.on(np.where(fr,np.hypot(P[:,0]-x,P[:,1]-y)-r,1),col)
    return op
class Mon(Beast):
    def __init__(s,id,rig,size=1024): super().__init__(id); s.rig=rig; s.size=size
    def obj(s,f,lo,hi,h,tris,b,paint,kind=0,ink_=1.,stain=1.,rx=0,segs=None,soft=.05,dens=1.):
        p=sdf(f,lo,hi,h,tris,b if segs is None else 0)
        if segs: skinw(p,segs,soft)
        p=s.add(p,kind,ink_,flat(paint) if isinstance(paint,str) else paint,rx=rx,dens=dens); p.extra=np.full(len(p.P),float(stain)); return p
    def goo(s,f,lo,hi,h,tris,b,seed=0.,k=6.,segs=None,soft=.08,vein=.10,shine=None,dens=.6):
        lo,hi=np.array(lo,float),np.array(hi,float); p=s.obj(f,lo,hi,h,tris,b,ink(seed,k,vein,lo[1],hi[1]),2,1.1,0.,5,segs,soft,dens); y=p.P[:,1]; y0=shine if shine is not None else lo[1]+(hi[1]-lo[1])*.74; p.gloss=np.clip(.53+(y-y0)*.9/(hi[1]-lo[1])+.012*np.sin(np.arctan2(p.P[:,0],p.P[:,2])*9),0,1); return p
    def spikes(s,L,b,seed=1.,tip=VEIN,segs=None):
        """바깥으로 휘는 먹물 가시. 끝은 붉게 달아오른다"""
        for i,(pts,w) in enumerate(L):
            q=np.array(pts,float); up=nrm(np.cross(q[-1]-q[0],V(.3,.2,1.)))
            def col(P,N,uv,_,a=q[0],e=q[-1]): t=((P-a)@(e-a))/((e-a)@(e-a)); c=Paint(len(P),INKA); c.on(t-.30+.05*np.sin(P[:,0]*40),INKB); c.on((.66-t+.03*np.sin(P[:,1]*60))*.3,'8a2fa8'); c.on((.82-t)*.3,tip); return c.c
            p=s.lock(pts,w,w*.62,up,b,col,n=7,prof=(1.,1.05,.9,.62,.30,.0),kind=0); p.extra=np.zeros(len(p.P))
    def teeth(s,L,b,col='fffdf2'):
        for (x,y,z),(dx,dy,dz),r in L:
            a=V(x,y,z); e=a+V(dx,dy,dz); d=nrm(e-a); u=nrm(np.cross(d,V(0,0,1))); w=np.cross(d,u); t=np.arange(7)*2*np.pi/7; rows=[a+d*np.linalg.norm(e-a)*k+np.outer(np.cos(t)*r*q,u)+np.outer(np.sin(t)*r*q*.8,w)+V(0,0,1)*.10*np.linalg.norm(e-a)*k*k for k,q in ((0,1.),(.35,.92),(.7,.55),(1.,.05))]; P,F=loft(rows); p=solid(P,F,b); p=s.add(p,0,.8,(lambda P,N,uv,_,a=a,d=d,L_=np.linalg.norm(e-a): Paint(len(P),col).on(((P-a)@d-L_*.20),'d8b8d8').c),rx=0,dens=.6); p.extra=np.zeros(len(p.P))
    def hands(s,x,y,z,k,bl=2,br=3,seed=0.):
        """마디가 있는 갈퀴손"""
        for sg,b in ((-1,bl),(1,br)):
            m=lambda P: np.asarray(P,float)*V(sg,1,1); c=V(x,y,z); f=[ell(m(c),V(.15,.12,.15)*k),cone(m(c+V(-.02,-.01,-.10)*k),m(c+V(-.26,-.08,-.34)*k),.075*k,.045*k)]; cl=[]
            for i,q in enumerate((-.10,0.,.10)):
                a,b1,b2=c+V(q,.03,.10)*k,c+V(q*1.45,.05,.21)*k,c+V(q*1.6,-.05,.29)*k; f+=[cone(m(a),m(b1),.056*k,.050*k),cone(m(b1),m(b2),.052*k,.046*k)]; cl.append((m(b2+V(0,.01,0)*k),m(V(q*.25,-.14,.11)*k)))
            a=c+V(-.13,-.02,.06)*k; f+=[cone(m(a),m(a+V(-.06,-.05,.12)*k),.048*k,.042*k)]; cl.append((m(a+V(-.06,-.05,.12)*k),m(V(.02,-.10,.09)*k)))
            lo=m(c)-V(.44,.36,.46)*k; hi=m(c)+V(.44,.26,.46)*k; s.goo(SU(.022*k,*f),lo,hi,.021*k,900,b,seed+sg,6/k,vein=.09); s.teeth([(p,d,.040*k) for p,d in cl],b,'f4e8ff')
    def eye(s,f,c,d,size,b,style='mad',col=('ffe45a','ff8a2a'),mirror=False,stain=0.,off=.012):
        def dr(cc):
            path(cc,[(.03,.30),(.30,.22),(.62,.38),(.97,.62),(.80,.86),(.46,.95),(.14,.80)]); cc.set_source_rgb(*hx('140a22')); cc.fill(); path(cc,[(.09,.38),(.34,.33),(.62,.48),(.89,.66),(.74,.80),(.46,.87),(.19,.74)]); cc.save(); cc.clip(); g=cairo.LinearGradient(0,.3,0,.9); g.add_color_stop_rgb(0,*hx(col[1])); g.add_color_stop_rgb(.55,*hx(col[0])); g.add_color_stop_rgb(1,*hx('fffbe0')); cc.set_source(g); cc.paint()
            cc.save(); cc.translate(.55,.62); cc.scale(.115,.215); cc.arc(0,0,1,0,7); cc.restore(); cc.set_source_rgb(*hx('b01848')); cc.fill(); cc.save(); cc.translate(.55,.62); cc.scale(.055,.17); cc.arc(0,0,1,0,7); cc.restore(); cc.set_source_rgb(*hx('140a22')); cc.fill(); cc.arc(.50,.53,.040,0,7); cc.set_source_rgb(1,1,1); cc.fill(); cc.restore()
            brush(cc,[(.0,.30,.02),(.30,.18,.10),(.66,.34,.12),(1.,.60,.02)],'140a22')
        im=svg(256,256,dr); p=s.decal(f,c,d,(size,size),im,off,b=b,grid=(9,9),kind=3,px=(160,160),key=(s.id,style,mirror),mirror=mirror); p.extra=np.full(len(p.P),float(stain)); return p
    def pic(s,f,c,d,size,img,b,px=(160,160),kind=3,stain=1.,grid=(6,6),off=.008): p=s.decal(f,c,d,size,img,off,b=b,grid=grid,kind=kind,px=px); p.extra=np.full(len(p.P),float(stain)); return p
def boltpic(bg,fg,round_=True):
    def d(c):
        if round_: c.arc(.5,.5,.47,0,7)
        else: c.rectangle(.02,.02,.96,.96)
        c.set_source_rgb(*hx('1c1236')); c.fill(); c.arc(.5,.5,.41,0,7) if round_ else c.rectangle(.07,.07,.86,.86); c.set_source_rgb(*hx(bg)); c.fill()
        for i,(x,y) in enumerate(BOLT): (c.line_to if i else c.move_to)(.5+x*.62,.5-y*.62)
        c.close_path(); c.set_source_rgb(*hx(fg)); c.fill()
    return svg(256,256,d)
def label(): # 받는 사람 칸과 막대 부호
    def d(c):
        c.set_source_rgb(*hx('fff8e4')); c.rectangle(0,0,1,1); c.fill(); c.set_source_rgb(*hx('ff6a4a')); c.rectangle(0,0,1,.17); c.fill(); c.set_source_rgb(*hx('5a4a5a'))
        for i,w in enumerate((.62,.48,.55)): c.rectangle(.08,.27+i*.11,w,.035); c.fill()
        g=np.random.default_rng(5); x=.08
        while x<.90: w=g.uniform(.008,.03); c.rectangle(x,.66,w,.24); c.fill(); x+=w+g.uniform(.01,.025)
        c.arc(.82,.40,.10,0,7); c.set_source_rgb(*hx('ff6a4a')); c.set_line_width(.02); c.stroke()
    return svg(256,256,d)
def care(): # 이쪽이 위, 깨지는 물건
    def d(c):
        c.set_source_rgb(*hx('b84a2a'))
        for x in (.25,.62):
            for i,(a,b) in enumerate(((0,.42),(.14,.22),(.28,.42),(.19,.42),(.19,.72),(.09,.72),(.09,.42))): (c.line_to if i else c.move_to)(x+a-.07,b)
            c.close_path(); c.fill()
        c.rectangle(.12,.79,.78,.06); c.fill()
    return svg(256,256,d)
def box_():
    s=Mon('box',[(0,0,0),(0,.86,-.38),(-.70,.45,.25),(.70,.45,.25),(0,.1,0),(0,.8,.2)]); K,KD,KL='dba765','b9824a','f0c98c'
    wob=lambda f: (lambda p: f(p*(1+np.stack([.05*np.sin(p[:,1]*5+.6),0*p[:,1],.05*np.cos(p[:,1]*4)],1).astype(np.float32))))
    out_=box((0,.50,0),(.98,.72,.82),.045); body=wob(sub(out_,box((0,.86,0),(.84,.50,.68),.03),.012))
    crease=lambda c,P,N: (c.on(np.where(N[:,1]<.5,abs(P[:,1]-.30-.03*np.sin(P[:,0]*9))-.0025,1),KD),c.shade(np.where(P[:,1]<.22+.03*np.sin(P[:,0]*7+P[:,2]*6),-1,1)*.01,.24))
    tape=lambda c,P,N: (c.on(np.where(abs(N[:,2])>.4,abs(P[:,0]+.02)-.082,1),'fff0cf'),c.on(np.where(abs(N[:,2])>.4,abs(abs(P[:,0]+.02)-.070)-.0035,1),'e6c89a'))
    s.obj(body,(-.60,.06,-.52),(.60,.92,.52),.0175,3000,0,plain(K,edge(KL,(.98,.72,.82),(0,.50,0),.045),crease,scratch(KD,3,9,(-.45,.2),(.45,.8)),scratch(KL,4,6,(-.45,.2),(.45,.8)),tape)); bf=out_
    s.pic(bf,(.31,.33,.41),(0,0,1),(.27,.25),label(),0); s.pic(bf,(-.49,.42,.10),(-1,0,0),(.30,.30),care(),0); s.pic(bf,(.49,.40,-.12),(1,0,0),(.28,.28),boltpic('ffd84a','ff5a3a'),0)
    # 입안과 혀
    s.obj(both(box((0,.60,0),(.82,.44,.66),.03),lambda p:-(p[:,1]-.56)*0-1+0*p[:,0]) if 0 else box((0,.52,0),(.84,.10,.68),.02),(-.46,.44,-.38),(.46,.60,.38),.022,200,0,plain('5a123c'),0,0.,0.)
    tg=SU(.05,ell((0,.74,.08),(.30,.09,.32)),curve([(0,.78,.22,.13),(.04,.86,.46,.14),(.10,.70,.68,.13),(.16,.46,.72,.08),(.19,.34,.68,.02)],12)); p=s.obj(tg,(-.40,.28,-.3),(.40,1.02,.88),.0165,1400,5,lambda P,N,uv,_: Paint(len(P),'ff6a9c').on(np.where(N[:,2]+N[:,1]>.2,abs(P[:,0]-.04-.14*np.maximum(.8-P[:,1],0)*1.6)-.010,1),'d83a78').on(np.hypot(((P[:,0]*17)%1)-.5,((P[:,1]*17+P[:,2]*9)%1)-.5)*.05-.006,'ff9cc0').c,2,1.,0.,3); p.gloss=np.clip(.53+(p.P[:,1]-.80)*.8,0,1)
    # 네 날개 가운데 윗입: 뚜껑
    lid=U(box((0,.905,-.03),(1.02,.065,.84),.022),box((0,.845,.405),(1.02,.17,.055),.020)); s.obj(wob(lid),(-.62,.72,-.52),(.62,1.0,.50),.0155,1500,1,plain(K,edge(KL,(1.02,.065,.84),(0,.905,-.03),.02),tape,scratch(KD,7,5,(-.4,.78),(.4,.92)),lambda c,P,N: c.on(np.where(N[:,1]>.5,abs(P[:,0]+.02)-.082,1),'fff0cf')))
    for sg in (-1,1): s.obj(box((sg*.60,.90,-.02),(.30,.035,.72),.015,rot((0,0,1),sg*.75)),(sg*.60-.26,.70,-.42),(sg*.60+.26,1.12,.38),.0155,420,0,plain(KL,lambda c,P,N: c.shade(np.where(N[:,1]<0,-1,1)*.01,.22)))
    s.teeth([((-.40+i*.133,.80,.375),(.006*(i-3),-.17-.05*(i%2),.03),.052) for i in range(7)],1); s.teeth([((-.36+i*.144,.82,.36),(0,.13+.04*(i%2),.04),.048) for i in range(6) if i not in (2,3)],0)
    s.eye(bf,(-.25,.60,.41),(0,0,1),.30,0,mirror=False); s.eye(bf,(.25,.60,.41),(0,0,1),.30,0,mirror=True)
    # 먹물 다리: 상자 밑으로 흘러나와 버틴다
    legs=[]
    for i,a in enumerate((.6,1.9,2.9,3.9,5.1,6.1)): x,z=np.cos(a),np.sin(a); legs.append(curve([(x*.26,.20,z*.22,.16),(x*.50,.19,z*.44,.12),(x*.64,.06,z*.58,.10),(x*.76,.035,z*.70,.045)],8))
    s.goo(SU(.07,ell((0,.17,0),(.46,.13,.40)),*legs),(-.95,-.02,-.88),(.95,.40,.88),.022,2000,4,1.,5.); s.spikes([([(x*.40,.86,-.30),(x*.52,1.02,-.44),(x*.60,1.22,-.52)],.075) for x in (-1,1)]+[([(0,.88,-.36),(.02,1.08,-.50),(-.02,1.32,-.60)],.09)],1); s.hands(.70,.45,.25,1.,seed=2.); return s
def light_():
    s=Mon('light',[(0,0,0),(0,.95,.05),(-.52,.55,.22),(.52,.55,.22),(0,.1,0)]); G,GD='2f9a72','1f6a54'; hd=SU(.02,box((0,1.22,.02),(1.20,.48,.32),.10)); 
    s.obj(SU(.03,hd,cone((0,.62,0),(0,1.02,0),.060,.068)),(-.68,.5,-.25),(.68,1.52,.3),.0185,2400,1,plain(G,edge('6ad8a8',(1.20,.48,.32),(0,1.22,.02),.1,.03),lambda c,P,N: c.on(np.where(P[:,1]<.96,(P[:,1]*9+P[:,0]*4)%1-.5,1),'ffd23f'),lambda c,P,N: [c.on(np.hypot(abs(P[:,0])-.53,abs(P[:,1]-1.22)-.17)-.016,GD) for _ in (0,)],scratch('8af0c0',2,8,(-.5,1.05),(.5,1.4)),scratch(GD,5,8,(-.5,1.05),(.5,1.4)),lambda c,P,N: c.on(np.where(N[:,2]<-.4,np.maximum(abs(P[:,0])-.42,abs((P[:,1]*14)%1-.5)*.05-.010+9*(abs(P[:,1]-1.22)>.12)),1),GD)))
    for x,c1,c2 in ((-.38,'ff3a4a','ff9a7a'),(0,'ffb82a','fff0a0'),(.38,'3aeaa0','d0ffe0')):
        s.obj(sub(both(cone((x,1.27,.10),(x,1.25,.42),.200,.185),lambda p: p[:,2]*0-1),cone((x,1.17,.08),(x,1.13,.55),.180,.180),.008),(x-.24,1.05,.05),(x+.24,1.52,.52),.0145,700,1,plain(GD,lambda c,P,N: c.on((.40-P[:,2])*1.,'4ac090')))
        p=s.obj(ell((x,1.21,.165),(.158,.158,.085)),(x-.18,1.03,.06),(x+.18,1.39,.27),.0135,420,1,(lambda P,N,uv,_,x=x,c1=c1,c2=c2: Paint(len(P),c1).on(np.hypot(P[:,0]-x,P[:,1]-1.21)-.105,c2).on(np.hypot(P[:,0]-x,P[:,1]-1.21)-.060,'fffdf0').c),5,.8)
    lf=ell((0,1.21,.165),(9,9,.085))
    for x,m in ((-.38,False),(.38,True)): s.eye(ell((x,1.21,.165),(.158,.158,.085)),(x,1.21,.25),(0,0,1),.31,1,col=(('ff8a7a','ff2a4a') if x<0 else ('a8ffd8','20c890')),mirror=m)
    s.obj(both(box((0,.985,.15),(.62,.13,.12),.04),lambda p:p[:,0]*0-1),(-.36,.88,.05),(.36,1.09,.25),.0125,420,1,'2a0a2a',0,.6,0.); s.teeth([((-.24+i*.08,1.035,.195),(0,-.105-.03*(i%2),.03),.036) for i in range(7)],1); s.teeth([((-.20+i*.10,.935,.195),(0,.075,.03),.030) for i in range(5)],1)
    s.spikes([([(x,1.42,-.02),(x*1.12,1.60,-.10),(x*1.30,1.78,-.22)],.085) for x in (-.42,.42)]+[([(x,1.44,-.06),(x*1.3,1.66,-.16),(x*1.2,1.90,-.30)],.095) for x in (-.14,.14)],1)
    f=SU(.10,ell((0,.46,0),(.34,.34,.30)),cone((0,.70,.01),(0,.90,.02),.15,.09),*[curve([(np.cos(a)*.22,.22,np.sin(a)*.2,.16),(np.cos(a)*.48,.16,np.sin(a)*.44,.12),(np.cos(a)*.70,.045,np.sin(a)*.64,.06)],7) for a in (.4,1.45,2.6,3.6,4.7,5.7)],cone((-.18,.62,.08),(-.44,.60,.16),.12,.07),cone((.18,.62,.08),(.44,.60,.16),.12,.07)); s.goo(f,(-.85,-.02,-.8),(.85,1.02,.8),.022,2600,0,2.,5.5,segs=[(4,(0,.05,0),(0,.28,0),.34),(0,(0,.5,0),(0,.8,0),.2)],soft=.15); s.pic(ell((0,.46,0),(.34,.34,.30)),(0,.46,.30),(0,0,1),(.24,.24),boltpic('ff4fae','fff0a0'),0,stain=0.,off=.012); s.hands(.56,.55,.22,.95,seed=3.); return s
def phone_():
    s=Mon('phone',[(0,0,0),(-.26,.10,-.04),(.26,.10,-.04),(.22,-.28,.12),(0,-.2,-.2)]); R_,RD='f0486a','b82a50'; b_=SU(.02,box((0,.05,0),(.56,.72,.32),.07),box((0,.44,.02),(.42,.12,.26),.05)); W_='fff4ea'
    def bp(c,P,N): fr=N[:,2]>.4; c.on(np.where(fr,np.maximum(abs(P[:,0])-.215,abs(P[:,1]-.24)-.120),1),'241a44'); c.on(np.where(fr,abs(np.maximum(abs(P[:,0])-.215,abs(P[:,1]-.24)-.120))-.007,1),W_); c.on(np.where(fr,np.maximum(abs(P[:,0])-.18,abs(P[:,1]+.27)-.022),1),'241a44'); c.on(np.where(fr,np.maximum(abs(P[:,0]-.16)-.03,abs(P[:,1]+.17)-.05),1),'c8ccdc'); c.on(np.where(N[:,2]<-.4,abs(np.maximum(abs(P[:,0])-.19,abs(P[:,1]-.05)-.26))-.006,1),RD)
    s.obj(b_,(-.34,-.37,-.23),(.34,.56,.24),.0135,2000,0,plain(R_,edge('ff9aa8',(.56,.72,.32),(0,.05,0),.07,.03),bp,scratch(RD,3,7,(-.25,-.28),(.25,.35)),scratch('ffc0c8',8,5,(-.25,-.28),(.25,.35))))
    s.obj(U(*[box((x,y,.165),(.076,.054,.045),.014) for x in (-.105,0,.105) for y in (.045,-.040,-.125)]),(-.18,-.18,.11),(.18,.1,.21),.0085,1100,0,plain(W_,lambda c,P,N: c.on(np.where(N[:,2]>.5,np.hypot(((P[:,0]+.0525)/.105%1-.5)*.105,((P[:,1]+.0025)/.085%1-.5)*.085)-.010,1),'e8486a')),0,.6)
    for x,m in ((-.112,False),(.112,True)): s.eye(b_,(x,.255,.17),(0,0,1),.205,0,mirror=m,off=.018)
    s.obj(SU(.012,curve([(0,.15,.15,.095),(0,.13,.30,.075),(0,.02,.42,.012)],8),curve([(0,.07,.16,.07),(0,.03,.27,.045),(0,-.01,.32,.010)],7)),(-.13,-.06,.1),(.13,.27,.46),.0105,700,0,lambda P,N,uv,_: Paint(len(P),'ffb430').on(abs(P[:,1]-.075+.35*(P[:,2]-.15))-.006,'a8541a').on((.35-P[:,2]),'ff7a2a').on(np.hypot(abs(P[:,0])-.045,P[:,1]-.19)-.014+9*(P[:,2]<.18),'5a2a1a').c,0,1.,0.)
    hs=SU(.03,curve([(.20,-.08,.20,.045),(.32,-.24,.27,.040),(.33,-.42,.27,.040),(.24,-.56,.20,.045)],10),ell((.18,-.08,.17),(.082,.082,.070)),ell((.21,-.58,.17),(.082,.082,.070))); s.obj(hs,(.05,-.70,.05),(.44,.04,.38),.0125,1100,3,plain('2c2f58',lambda c,P,N: c.on(np.where(P[:,2]<.16,np.hypot((P[:,0]*42)%1-.5,(P[:,1]*42)%1-.5)*.02-.006,1),'11122c'),lambda c,P,N: c.shade(np.where(P[:,0]>.30,1,1),.3)))
    t=np.linspace(0,1,46); coil=np.stack([.18+.045*np.cos(t*60)-.10*np.sin(t*np.pi),.0-.54*t,.12+.045*np.sin(t*60),np.full(46,.013),np.full(46,.013)],1); P,F=loft(sweep(coil,ring(5),V(0,1,.3))); p=s.add(solid(P,F,3),0,.5,flat('d8dcec'),rx=0); p.extra=np.ones(len(p.P))
    # 깃털이 겹겹이 난 날개
    for sg,b in ((-1,1),(1,2)):
        for row,(n,L0,w,zz) in enumerate(((7,1.18,.085,-.10),(6,.78,.080,-.055),(4,.46,.075,-.015))):
            for j in range(n):
                a=.80-j*(1.62/n)-row*.05; L=L0*(1-.055*j); d=V(np.cos(a),np.sin(a),-.10); o=V(.20+.05*row,.12-.012*j,zz); m=lambda q: V(q[0]*sg,q[1],q[2]); q=[m(o),m(o+d*L*.35+V(0,.05,-.01)),m(o+d*L*.72+V(0,.03,-.05)),m(o+d*L+V(.0,-.06,-.12))]
                col=lambda P,N,uv,_,a=m(o),e=q[-1],row=row: (lambda t,c: c.on(abs(((P-a)-np.outer(t,e-a))[:,1]-.03)-.004,INKB).on((.74-t+.04*np.sin(P[:,0]*50))*.3,['ff4fae','8a3fc8','5a45b8'][row]).c)(((P-a)@(e-a))/((e-a)@(e-a)),Paint(len(P),['3a2b86','4b3aa6','6552c8'][row]))
                p=s.lock(q,w,.022,V(0,0,1),b,col,n=6,prof=(.6,1.,1.05,.85,.5,.0),kind=0); p.extra=np.zeros(len(p.P))
    s.spikes([([(x*.4,.44,.02),(x*.7,.62,.0),(x*1.3,.82,-.10)],.075) for x in (-.24,0.02,.24)]+[([(x*.4,-.22,-.10),(x,-.42,-.28),(x*1.6,-.52,-.56)],.085) for x in (-.18,-.06,.06,.18)],4,segs=None); return s
def kick_():
    s=Mon('kick',[(0,0,0),(-.62,.72,.50),(.62,.72,.50),(0,.20,.72),(0,.20,-.62),(0,.4,0)]); G,GD='3ad98c','1f8a60'
    deck=SU(.04,box((0,.27,.02),(.38,.12,1.12),.05),curve([(0,.27,.52,.07),(0,.42,.66,.075),(0,.54,.66,.062)],6),curve([(0,.28,-.48,.06),(0,.43,-.62,.055),(0,.40,-.82,.045)],6)); s.obj(deck,(-.27,.14,-.92),(.27,.64,.84),.0165,1700,0,plain(G,lambda c,P,N: c.on(np.where(N[:,1]>.6,np.maximum(abs(P[:,0])-.135,abs(P[:,2])-.44),1),'2a2f52'),lambda c,P,N: c.on(np.where((N[:,1]>.6)&(abs(P[:,0])<.12)&(abs(P[:,2])<.42),np.hypot((P[:,0]*16)%1-.5,(P[:,2]*16)%1-.5)*.06-.012,1),'454b7c'),lambda c,P,N: c.on(np.where(abs(N[:,0])>.6,abs(P[:,1]-.27)-.016,1),'fff0a0'),scratch(GD,4,6,(-.4,.2),(.4,.34),0)))
    bar=SU(.02,cone((0,.42,.64),(0,1.42,.40),.052,.046),curve([(-.44,1.46,.28,.034),(-.20,1.48,.38,.036),(0,1.45,.40,.040),(.20,1.48,.38,.036),(.44,1.46,.28,.034)],14)); s.obj(bar,(-.52,.36,.2),(.52,1.56,.76),.0145,1300,0,plain('dfe3f2',lambda c,P,N: c.on(abs(P[:,1]-.70)-.05,'ffb82a'),lambda c,P,N: c.on((abs((P[:,1]-.70)*20%1-.5)-.25)*.05+9*(abs(P[:,1]-.70)>.05),'2a2540')),4)
    for sg in (-1,1): s.obj(cone((sg*.29,1.474,.352),(sg*.48,1.462,.272),.050,.050),(sg*.385-.16,1.38,.2),(sg*.385+.16,1.55,.43),.0125,360,0,plain('2a2f52',lambda c,P,N: c.on((abs((P[:,0]*26)%1-.5)-.16)*.04,'141832')))
    for b,z in ((3,.72),(4,-.62)):
        a=np.arange(26)*2*np.pi/26; rows=[np.stack([np.full(12,0.)+.062*np.cos(t),.20+(.142+.062*np.sin(t))*np.cos(q),z+(.142+.062*np.sin(t))*np.sin(q)],1) for q in a for t in [np.arange(12)*2*np.pi/12]]; rows.append(rows[0]); P,F=loft(rows,True,False); p=s.add(solid(P,F,b),0,1.,(lambda P,N,uv,_,z=z: Paint(len(P),'2a2540').on(np.where(np.hypot(P[:,1]-.2,P[:,2]-z)>.19,(abs((np.arctan2(P[:,1]-.2,P[:,2]-z)*4.5)%1-.5)-.12)*.03,1),'0f0c1e').c),rx=0); p.extra=np.ones(len(p.P))
        s.obj(cone((-.055,.20,z),(.055,.20,z),.088,.088),(-.16,.08,z-.13),(.16,.32,z+.13),.0125,360,b,lambda P,N,uv,_,z=z: Paint(len(P),'dfe3f2').on(np.hypot(np.hypot(P[:,1]-.2,P[:,2]-z)-.055,(abs(np.arctan2(P[:,1]-.2,P[:,2]-z)*5/(2*np.pi)%1-.5))*.12)-.016,'3a3560').c,0,.6)
    hd=SU(.05,ell((0,1.16,.55),(.27,.22,.20)),ell((0,1.05,.62),(.20,.13,.17)),cone((0,1.10,.40),(0,1.02,.30),.13,.15)); s.goo(sub(hd,ell((0,1.045,.80),(.185,.060,.12)),.012),(-.34,.86,.10),(.34,1.44,.86),.0165,1500,0,4.,8.,shine=1.30); s.obj(ell((0,1.045,.70),(.18,.06,.06)),(-.2,.96,.6),(.2,1.12,.78),.0125,200,0,'3a0a2e',0,0.,0.)
    for x,m in ((-.125,False),(.125,True)): s.eye(hd,(x,1.215,.74),(x*1.4,.1,1),.24,0,mirror=m,col=('ffd0d8','ff2a5a'))
    s.teeth([((-.14+i*.056,1.085,.775-abs(i-2.5)*.012),(0,-.085-.02*(i%2),.02),.027) for i in range(6)],0); s.teeth([((-.11+i*.074,1.0,.765-abs(i-1.5)*.012),(0,.060,.02),.024) for i in range(4)],0)
    s.goo(SU(.10,ell((0,.62,.10),(.30,.30,.40)),ell((0,.46,-.30),(.25,.17,.34)),cone((0,.8,.2),(0,1.02,.36),.18,.14)),(-.42,.24,-.72),(.42,1.12,.62),.022,1600,5,5.,6.); s.spikes([([(0,.80,-.04+i*-.16),(0,1.02-.05*i,-.22-i*.20),(0,1.24-.13*i,-.52-i*.24)],.125-.018*i) for i in range(4)]+[([(sg*.14,.74,-.10-.16*i),(sg*.30,.90-.05*i,-.28-.18*i),(sg*.40,1.02-.10*i,-.54-.2*i)],.085) for sg in (-1,1) for i in range(2)],5)
    for sg,b in ((-1,1),(1,2)): # 번쩍이는 집게
        m=lambda q: V(q[0]*sg,q[1],q[2]); seg_=[(b,m((.56,.72,.44)),m((.66,.72,.9)),.10),(5,(0,.7,.1),m((.16,.71,.16)),.2)]; arm=curve([(*m((.18,.72,.16)),.085),(*m((.46,.88,.24)),.080),(*m((.62,.76,.44)),.105)],9); up=curve([(*m((.62,.76,.44)),.135),(*m((.80,.82,.70)),.110),(*m((.70,.80,.92)),.060),(*m((.58,.78,1.04)),.008)],10); dn=curve([(*m((.60,.70,.46)),.10),(*m((.46,.68,.68)),.070),(*m((.50,.70,.92)),.008)],9)
        lo,hi=m((.55,.75,.55))-V(.46,.30,.54),m((.55,.75,.55))+V(.46,.30,.54); s.goo(SU(.03,arm,up,dn),lo,hi,.0185,1500,b,6.+sg,7.,segs=seg_); s.teeth([(m((.69-.02*i,.775,.62+.10*i)),m((-.07,-.02,.015)),.024) for i in range(4)]+[(m((.505,.72,.66+.10*i)),m((.055,.015,.01)),.020) for i in range(2)],b)
    return s
def vend_():
    s=Mon('vend',[(0,0,0),(0,.62,.20),(-.82,.85,.30),(.82,.85,.30),(0,.1,0)]); R_,RD='e63a3a','a81e34'; hull=box((0,1.10,0),(1.16,1.88,.86),.08); body=sub(hull,U(box((0,.66,.38),(.90,.36,.44),.05),box((0,1.46,.47),(.94,.84,.16),.04)),.010)
    def wave(c,P,N): sd=abs(N[:,0])>.5; y=P[:,1]-1.0-.16*np.sin(P[:,2]*7); c.on(np.where(sd,abs(y)-.085,1),'fff6ea'); c.on(np.where(sd,abs(y+.17)-.030,1),'ffc83a')
    s.obj(body,(-.66,.1,-.5),(.66,2.1,.5),.0225,3200,0,plain(R_,edge('ff8a7a',(1.16,1.88,.86),(0,1.10,0),.08,.03),wave,lambda c,P,N: c.on(np.where(N[:,2]<-.4,np.maximum(abs(P[:,0])-.36,abs((P[:,1]*11)%1-.5)*.09-.018+9*(abs(P[:,1]-.62)>.24)),1),RD),scratch(RD,3,10,(-.5,.3),(.5,1.9)),scratch('ff9a8a',6,8,(-.5,.3),(.5,1.9)),scratch(RD,9,6,(-.35,.4),(.35,1.8),0)))
    CN=['ff8a3a','ffe14a','4ac8ff','7af0a8','ff8ac0']; pan=box((0,1.46,.40),(.92,.82,.04),.01); s.obj(pan,(-.5,1.02,.34),(.5,1.9,.46),.0185,240,0,plain('c8f0ff',rect(0,1.465,.92,.035,'8a90b0'),lambda c,P,N: c.on((abs(((P[:,0]+P[:,1]*.6)*2.2)%1-.5)-.10)*.3,'eafcff')),5,.3)
    for y in (1.76,1.17):
        for i,x in enumerate((-.35,-.175,0,.175,.35)):
            c=CN[(i+int(y))%5]; t=np.arange(12)*2*np.pi/12; P,F=loft([np.stack([x+r*np.cos(t),np.full(12,y+h),.435+r*np.sin(t)],1) for h,r in ((-.095,.052),(-.085,.064),(.070,.064),(.088,.050))]); p=s.add(solid(P,F,0),0,.6,(lambda P,N,uv,_,c=c,x=x,y=y: Paint(len(P),c).on(abs(P[:,1]-y-.0)-.034,'fffaf0').on(np.hypot(P[:,0]-x,P[:,1]-y)-.022,c).on(-(abs(P[:,1]-y)-.080),'d0d4e4').c),rx=0,dens=.7); p.extra=np.ones(len(p.P))
            s.obj(box((x,y-.150,.435),(.085,.030,.03),.008),(x-.06,y-.18,.40),(x+.06,y-.12,.47),.0125,60,0,'ff4a5a' if i%2 else 'fff6ea',5,.3)
    for x,m in ((-.225,False),(.225,True)): s.eye(box((0,1.46,.47),(3,3,.04),.01),(x,1.47,.49),(0,0,1),.44,0,mirror=m,col=('ffd8e8','ff2a7a'),off=.02)
    s.obj(box((0,.66,.18),(.90,.36,.06),.01),(-.5,.44,.12),(.5,.88,.24),.022,120,0,'3a0a2a',0,0.,0.); jaw=box((0,.515,.46),(1.02,.18,.20),.05); s.obj(jaw,(-.56,.38,.32),(.56,.65,.60),.0155,700,1,plain(RD,edge('ff7a6a',(1.02,.18,.20),(0,.515,.46),.05,.02),lambda c,P,N: c.on(np.where(N[:,2]>.4,np.maximum(abs(P[:,0])-.30,abs(P[:,1]-.515)-.030),1),'2a1430'),lambda c,P,N: c.on(np.where(N[:,2]>.4,np.maximum(abs(P[:,0])-.28,abs(P[:,1]-.515)-.012),1),'ffc83a')))
    s.teeth([((-.40+i*.115,.585,.49),(0,.17+.04*(i%2),.02),.050) for i in range(8)],1); s.teeth([((-.38+i*.127,.845,.43),(0,-.15-.05*(i%2),.03),.052) for i in range(7)],0)
    p=s.obj(SU(.05,ell((0,.61,.42),(.24,.055,.22)),curve([(0,.63,.46,.10),(-.05,.63,.72,.11),(-.12,.48,.86,.10),(-.16,.26,.84,.05),(-.17,.18,.80,.012)],12)),(-.34,.12,.18),(.34,.78,1.0),.0165,1000,1,lambda P,N,uv,_: Paint(len(P),'ff6a9c').on(np.where(N[:,2]+N[:,1]>.2,abs(P[:,0]+.06+.10*np.maximum(.6-P[:,1],0))-.010,1),'d83a78').c,2,1.,0.,3); p.gloss=np.clip(.53+(p.P[:,1]-.62)*.9,0,1)
    s.pic(hull,(.46,.98,.43),(0,0,1),(.17,.17),boltpic('ffd84a','ff4a4a'),0)
    s.goo(SU(.12,ell((0,.15,0),(.68,.16,.56)),*[curve([(np.cos(a)*.5,.20,np.sin(a)*.4,.17),(np.cos(a)*.82,.13,np.sin(a)*.72,.13),(np.cos(a)*1.02,.05,np.sin(a)*.92,.06)],7) for a in np.arange(8)*.785+.3]),(-1.2,-.02,-1.1),(1.2,.46,1.1),.0275,2200,4,6.,4.); s.goo(SU(.06,ell((0,2.02,0),(.54,.12,.40)),*[curve([(x,2.02,.30,.10),(x*1.04,1.92,.43,.075),(x*1.04,1.92-d,.455,.045)],6) for x,d in ((-.46,.14),(-.30,.06),(.10,.05),(.34,.16),(.48,.07))]),(-.68,1.66,-.5),(.68,2.2,.56),.0215,1400,4,7.,6.)
    s.spikes([([(x,2.06,z),(x*1.35,2.30,z-.06),(x*1.6+.04*np.sign(x),2.30+h,z-.18)],w) for x,z,h,w in ((-.36,.06,.34,.15),(.36,.06,.30,.15),(-.02,-.02,.44,.17),(-.20,-.22,.22,.12),(.20,-.22,.24,.12))],4); s.hands(.84,.85,.30,1.4,seed=5.); return s
def boss_():
    s=Mon('boss',[(0,0,0),(0,2.05,1.30),(-2.10,1.35,.80),(2.10,1.35,.80),(0,3.30,-.05),(0,2.2,0),(0,2.05,1.30),(-.52,2.32,1.62),(.52,2.32,1.62),(0,2.6,0),(0,2.30,1.62)],1536)
    W=lambda p: .06*np.sin(p[:,0]*4+p[:,1]*3)*np.sin(p[:,2]*4+1); b_=SU(.40,ell((0,1.75,0),(1.62,1.65,1.35)),ell((0,.42,0),(2.2,.50,2.0)),*[curve([(np.cos(a)*1.4,.55,np.sin(a)*1.2,.50),(np.cos(a)*2.2,.36,np.sin(a)*1.95,.36),(np.cos(a)*2.75,.12,np.sin(a)*2.45,.16)],7) for a in np.arange(9)*.698+.2],*[curve([(sg*.9,2.3,.3,.5),(sg*1.7,2.15,.55,.42),(sg*2.0,1.6,.75,.30)],7) for sg in (-1,1)])
    s.goo(lambda p: b_(p)+W(p),(-3.1,-.05,-2.9),(3.1,3.7,2.9),.072,5200,0,8.,1.9,vein=.12,shine=2.9,dens=.5)
    def ringspk(n,R0,R1,y0,y1,w,sd,z=0.): return [([(np.cos(a)*R0,y0+.2*np.sin(a*3+sd),np.sin(a)*R0*.85-.1),(np.cos(a)*(R0+R1)*.55,(y0+y1)*.5,np.sin(a)*(R0+R1)*.45-.15),(np.cos(a)*R1,y1+.35*np.sin(a*5+sd),np.sin(a)*R1*.8-.3)],w) for a in np.arange(n)*2*np.pi/n+sd]
    s.spikes(ringspk(7,1.1,2.0,2.2,3.4,.34,.5),0); s.spikes(ringspk(10,1.3,3.0,1.6,3.2,.32,.1),5,tip='ff8a3a'); s.spikes(ringspk(10,1.0,2.8,2.4,4.8,.32,.45),9,tip='fff0a0')
    fr=sub(box((0,2.05,1.36),(2.72,1.82,.46),.11),box((0,2.05,1.66),(2.32,1.42,.34),.06),.02)
    s.obj(fr,(-1.5,1.0,1.),(1.5,3.1,1.75),.036,2600,1,plain('8a92b8',edge('c8d0ee',(2.72,1.82,.46),(0,2.05,1.36),.11,.05),lambda c,P,N: c.on(np.hypot(abs(P[:,0])-1.24,abs(P[:,1]-2.05)-.80)-.045,'4a5078'),lambda c,P,N: c.on(np.hypot(np.maximum(abs(abs(P[:,0])-1.24+0*P[:,1])-.030,0),abs(P[:,1]-2.05)-.80)-.008,'c8d0ee'),scratch('565c88',2,12,(-1.3,1.2),(1.3,2.9),w=.016,L=.22),scratch('dfe6ff',5,9,(-1.3,1.2),(1.3,2.9),w=.012,L=.18)))
    scr=box((0,2.05,1.49),(2.36,1.46,.05),.01)
    def sp(P,N,uv,_): c=Paint(len(P),'ff2a5e'); r=np.hypot(P[:,0]/1.18,(P[:,1]-2.05)/.73); c.on((r-.98)*-.3,'8a0f3e'); c.on((abs((P[:,1]*17)%1-.5)-.12)*.05,'ff4a74'); g=abs(P[:,1]-2.62-.05*np.sign(np.sin(P[:,0]*9))); c.on(g-.018,'ffb0c0'); return c.c
    s.obj(scr,(-1.25,1.25,1.4),(1.25,2.85,1.58),.04,300,1,sp,5,0.,1.)
    s.obj(U(*[box((x,1.06+.05*(i%2),1.44),(.38,.26,.14),.04,rot((0,0,1),.12*(-1)**i)) for i,x in enumerate((-.98,-.49,0,.49,.98))]),(-1.3,.82,1.25),(1.3,1.32,1.62),.026,1200,1,lambda P,N,uv,_: Paint(len(P),'ffdc46').on((abs((P[:,0]*4.1+P[:,1]*4)%1-.5)-.25)*.2,'2a2540').c)
    flatf=box((0,2.05,1.55),(9,9,.02),.005)
    for b,x,m in ((7,-.54,False),(8,.54,True)): s.eye(flatf,(x,2.36,1.57),(0,0,1),1.0,b,mirror=m,col=('fff0a0','ff9a2a'),off=.03)
    def one_(c):
        for r,col in ((.48,'140a22'),(.43,'fffdf0'),(.29,'ff2a5e'),(.23,'8a0f3e')): c.arc(.5,.5,r,0,7); c.set_source_rgb(*hx(col)); c.fill()
        for i in range(10): a=i*.628; brush(c,[(.5+.43*np.cos(a),.5+.43*np.sin(a),.022),(.5+.36*np.cos(a+.12),.5+.36*np.sin(a+.12),.010),(.5+.31*np.cos(a),.5+.31*np.sin(a),.002)],'ff8aa8')
        c.save(); c.translate(.5,.5); c.scale(.055,.20); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*hx('140a22')); c.fill(); c.arc(.42,.40,.045,0,7); c.set_source_rgb(1,1,1); c.fill()
    s.pic(flatf,(0,2.32,1.57),(0,0,1),(1.15,1.15),svg(384,384,one_),10,(256,256),stain=0.,off=.04)
    def mouth(c): path(c,[(.02,.25),(.30,.36),(.5,.38),(.70,.36),(.98,.25),(.86,.72),(.5,.92),(.14,.72)]); c.set_source_rgb(*hx('140a22')); c.fill(); path(c,[(.16,.62),(.5,.74),(.84,.62),(.72,.80),(.5,.86),(.28,.80)]); c.set_source_rgb(*hx('ff6a9c')); c.fill()
    s.pic(flatf,(0,1.64,1.57),(0,0,1),(1.84,.66),svg(512,256,mouth),1,(300,150),stain=0.,off=.02)
    s.teeth([((-.76+i*.217,1.80-.03*abs(i-3.5)*-.5,1.60),(0,-.24-.07*(i%2),.03),.088) for i in range(8)],1); s.teeth([((-.60+i*.24,1.42+.03*abs(i-2.5),1.60),(0,.20,.03),.080) for i in range(6)],1)
    L=[((1.1,2.7),(.70,2.45)),((.70,2.45),(.82,2.20)),((.82,2.20),(.38,1.95)),((.38,1.95),(.50,1.72)),((.50,1.72),(.05,1.45)),((.70,2.45),(.20,2.62)),((.82,2.2),(1.12,2.02)),((.38,1.95),(-.15,2.02)),((-.15,2.02),(-.42,1.80)),((.20,2.62),(-.05,2.74))]
    s.obj(U(*[cone((a[0],a[1],1.61),(b[0],b[1],1.61),.026,.012) for a,b in L]),(-.6,1.35,1.55),(1.25,2.85,1.67),.0175,1400,6,'ffffff',5,0.,0.); s.hands(2.10,1.35,.80,3.9,seed=9.)
    t=np.arange(6)*np.pi/3; cr=SU(.03,both(sub(cone((0,3.0,0),(0,3.9,0),.74,.84),cone((0,2.8,0),(0,4.1,0),.62,.74),.01),lambda p: abs(p[:,1]-3.40)-.17),*[cone((np.cos(a)*.76,3.50,np.sin(a)*.76),(np.cos(a)*.92,4.10,np.sin(a)*.92),.18,.015) for a in t]); s.obj(cr,(-1.15,3.15,-1.15),(1.15,4.2,1.15),.036,2600,4,lambda P,N,uv,_: Paint(len(P),'ffc42e').on(abs(P[:,1]-3.27)-.030,'fff0a0').on(abs(P[:,1]-3.52)-.018,'c8801a').c,4,1.,0.)
    s.obj(U(*[ell((np.cos(a)*.80,3.40,np.sin(a)*.80),(.12,.13,.12)) for a in t]),(-1.,3.2,-1.),(1.,3.6,1.),.030,700,4,lambda P,N,uv,_: Paint(len(P),'ff3a8a').on((3.40-P[:,1])*1.,'ff9ac8').c,5,.6,0.); return s
def build(id): return dict(box=box_,light=light_,phone=phone_,kick=kick_,vend=vend_,boss=boss_)[id]()
