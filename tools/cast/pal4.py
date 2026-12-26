"""4단계 온누리깨비: 흰 범 수호신. 금빛 갈기, 빛의 날개, 청금 갑주."""
from warrior import *
WHITE,STR,GOLD,NAVY,EDGE,GEM,HAIR_='fbf9ff','3d52c8','ffcf3c','2a3a9c','8a5410','49ecff','ffd24a'
def build():
    s=Beast('pal4'); H=V(0,1.90,.10); K=1.10; g=.86
    o=dict(H=H,K=K,g=g,sh=(.335,1.55,-.01),el=(.47,1.22,-.05),wr=(.52,.93,.09),hp=(.13,.90,0),kn=(.165,.55,.05),an=(.18,.17,-.03),cy=1.42,wy=1.14,py=.95,bend=(16,17,18,19),h=.0225,tri=8500,tail=[(0,.92,-.15,.045),(.06,.76,-.34,.045),(.20,.66,-.50,.043),(.36,.72,-.60,.040),(.42,.88,-.60,.034)])
    s.rig=[(0,1.10,0),(0,1.68,.05),(-.335,1.55,-.01),(.335,1.55,-.01),(-.13,.88,0),(.13,.88,0),(0,.92,-.15),(-.14,1.55,-.20),(.14,1.55,-.20),(0,2.46,.0),(0,2.10,.14),(-.18,2.10,.08),(.18,2.10,.08),(-.50,.98,.12),(.50,.98,.12),(0,1.86,-.30),(-.47,1.22,-.05),(.47,1.22,-.05),(-.165,.55,.05),(.165,.55,.05)]
    p,head,inn,skin,fist=body_(s,o); m=lambda f: sym(f,0)
    st=stripes_face(H,K)+[[(.27,1.28,.05,.003),(.21,1.26,.14,.022),(.12,1.25,.18,0)],[(.26,1.16,.05,.003),(.20,1.14,.13,.020),(.11,1.13,.16,0)],[(.49,1.40,-.08,.003),(.49,1.36,.03,.022),(.42,1.34,.08,0)],[(.53,1.26,-.08,.003),(.52,1.23,.02,.020),(.45,1.21,.05,0)]]
    stripes=stripeset(skin,st); inr=m(inn)
    def paint(P,N,uv,_):
        x,y,z=P.T; a=abs(x); Pf=P.astype(np.float32); c=Paint(len(P),WHITE); c.on(stripes(Pf),STR); [c.on(np.where((z>.08),d_,1),'b9b4e4') for d_ in (np.maximum(abs(a-.0)-.004,np.maximum(1.12-y,y-1.50)),np.maximum(abs(y-1.335-.5*(a-.11)**2*6)-.004,np.maximum(a-.24,.02-a)),np.maximum(abs(y-1.20)-.0035,a-.10),np.maximum(abs(y-1.12)-.0035,a-.10))]; c.on(np.where(y>1.62,white_face(P,H,K)+.03,1),'ffffff'); c.on(inr(Pf)-.005,'ffc9d4'); c.on(np.where((z<H[2]-.06*K)&(y>1.66),-1,1),HAIR_); c.on(np.where(a>.06,np.maximum(y-.52,.22-y),1),NAVY); u=np.linalg.norm(P-V(0,.92,-.15),axis=1); c.on(np.where((z<-.28)&(y<1.1),np.min([abs(u-.30)-.022,abs(u-.44)-.022,abs(u-.57)-.020],0),1),STR); return c.c
    # 옷 밑에 숨는 살은 안으로 넣어 삐져나오지 않게 한다
    n0=smooth_n(p.P,p.F); a=abs(np.arctan2(p.P[:,0]/1.3,p.P[:,2])); arm=ss(.36,.42,abs(p.P[:,0])); k=ss(.52,.75,a)*ss(1.00,1.08,p.P[:,1])*ss(1.63,1.55,p.P[:,1])*(1-arm); p.P-=n0*(.045*k)[:,None]
    bd=s.add(p,6,1.,paint,rx=7); hd=ss(1.66,1.78,p.P[:,1]); bl=nrm((p.P-H)*V(1,1.1,1)); bd.sn=nrm(bd.sn*(1-.6*hd)[:,None]+bl*(.6*hd)[:,None])
    cheek_fur(s,H,K,'ffffff',rows=6,L_=.95); CM=H+V(0,-.10,-.14); f=lambda c: nrm(c-CM)
    s.lock([H+V(0,-.16,.18)*K,H+V(0,-.25,.20)*K,H+V(0,-.36,.13)*K],.065,.035,lambda c:V(0,0,1),1,'ffffff',cen=H)
    # 물결치는 금빛 갈기
    for r_,(z0,y0,n,L,up) in enumerate([(.06,.20,4,.42,.85),(-.03,.20,6,.60,.55),(-.12,.13,7,.78,.18),(-.16,.0,7,.92,-.18),(-.15,-.12,6,.86,-.55)]):
        for i in range(n):
            t=(i/(n-1)-.5)*2; a=t*(1.0+.16*r_); base=H+V(np.sin(a)*(.15+.02*r_),y0*np.cos(a*.8)+.02,z0)*K; d=nrm(V(np.sin(a)*1.0,up*np.cos(a)+.05,-.66)); l=L*(1.+.14*np.sin(i*2.3+r_*1.7)); n_=nrm(V(np.sin(a)*.3,1,0)); w=.060*(1 if i%2 else -1); PN=nrm(np.cross(d,n_)); PN=-PN if PN@(base-CM)<0 else PN; n_=np.cross(PN,d)
            s.lock([base-d*.05,base+d*l*.28+n_*w,base+d*l*.56-n_*w*.8,base+d*l*.80+n_*w*.7,base+d*l+n_*.10],.088,.034,lambda c,PN=PN: -PN if False else PN,1,HAIR_ if (i+r_)%3 else 'ffe788',cen=CM,gloss=True,n=10,sh=.3)
    for x,w,L in ((-.17,.10,.60),(.17,.10,.60),(0,.12,.74),(-.09,.10,.50),(.09,.10,.50)): b0=H+V(x*.8,.02,-.17)*K; s.lock([b0,b0+V(x*.4,-.08,-.10),b0+V(x*1.1,-L*.45,-.10),b0+V(x*.6,-L*.75,-.17),b0+V(x*1.3,-L,-.14)],w,.036,f,1,HAIR_,cen=CM,gloss=True,n=9,sh=.3)
    # 관
    P_,F_=lathe(H+V(0,.135,-.01)*K,(0,1,.22),[(-.02,.205*K),(-.02,.222*K),(.035,.226*K),(.035,.205*K)],n=30); s.add(solid(P_,F_,10),4,1.,flat(GOLD),rx=0)
    for x,h,w,z in ((0,.42,.050,.215),(.115,.27,.036,.180),(-.115,.27,.036,.180),(.19,.20,.028,.085),(-.19,.20,.028,.085)):
        c0=H+V(x,.17 if x==0 else .165,z)*K; crook(s,[c0+V(0,-.03,0),c0+V(x*.25,h*.30,-.02)*K,c0+V(x*.55,h*.42,-.03)*K,c0+V(x*.7,h,-.06)*K],[w*.9,w,w*.75,.001],10,GOLD,4)
    P_,F_=loft([H+V(0,.215,.255)*K+V(np.cos(a_)*0,0,0)+np.stack([np.cos(np.arange(6)*np.pi/3)*.030*k,np.sin(np.arange(6)*np.pi/3)*.048*k,np.full(6,h_)],1) for h_,k,a_ in ((-.01,.8,0),(.01,1.,0),(.03,.4,0))]); s.add(solid(P_,F_,10),5,.8,flat(GEM),rx=0)
    # 겉옷: 청금 조끼와 긴 자락, 세운 깃
    vest=[(1.665,.170,.140),(1.60,.318,.226),(1.50,.412,.272),(1.40,.412,.286),(1.28,.325,.236),(1.14,.245,.178),(1.03,.250,.186),(.99,.262,.196)]; t=np.linspace(.42,2*np.pi-.42,34); R=[]
    for y,rx,rz in vest: R.append(np.stack([np.sin(t)*rx*1.06,np.full(len(t),y),np.cos(t)*rz*1.10-.005],1))
    R2=[r*V(.95,1,.94) for r in R]; g_=np.concatenate([np.array(R),np.array(R2)[::-1]],0); P_,F_=loft(g_.transpose(1,0,2),True,True); q=solid(P_,F_,0); s.add(stick(q,p),0,1.,lambda P,N,uv,_: Paint(len(P),NAVY).on(np.where(P[:,2]>.0,.46-abs(np.arctan2(P[:,0],P[:,2]))-.0,1)*-1 if False else np.where(P[:,2]>0,abs(np.arctan2(P[:,0]/1.3,P[:,2]))-.50,1),GOLD).on(np.where(P[:,2]>0,abs(abs(np.arctan2(P[:,0]/1.3,P[:,2]))-.50)-.012,1),EDGE).on(np.where(P[:,2]<0,poly(P[:,0]/.20,(P[:,1]-1.36)/.26,BOLT)*.20,1),GOLD).c,rx=2)
    t=np.linspace(.55,2*np.pi-.55,30); R=[np.stack([np.sin(t)*r,1.56+h*(1.1-.25*np.cos(t)),np.cos(t)*r*.95-.02-h*.25],1) for h,r in ((-.03,.165),(.06,.185),(.15,.215),(.22,.262),(.235,.27),(.225,.255),(.14,.205),(.04,.172),(-.03,.155))]; P_,F_=loft(np.array(R).transpose(1,0,2),True,True); s.add(solid(P_,F_,0),0,1.,lambda P,N,uv,_: Paint(len(P),NAVY).on(1.755-.20*0-P[:,1]+.055*np.cos(np.arctan2(P[:,0],P[:,2])),GOLD).c,rx=1)
    def skirt(a0,a1,L,b,n=9):
        t=np.linspace(a0,a1,n); G=[]
        for v in np.linspace(0,1,10): r=1+.75*v**1.2; G.append(np.stack([np.sin(t)*.268*r,np.full(n,1.02)-L*v-.05*np.sin(np.linspace(0,np.pi,n))*v,np.cos(t)*.200*r*(1.1)+.016*np.sin(t*11)*v],1))
        G=np.array(G); I=G*V(.96,1,.94); P_,F_=loft(np.concatenate([G,I[:,::-1]],1)); q=solid(P_,F_,0); W=np.zeros((len(P_),20)); k=ss(1.0,.55,P_[:,1])*.55; W[:,0]=1-k; W[:,b]=k; setw(q,W)
        def pp(P,N,uv,_): c=Paint(len(P),NAVY); th=np.arctan2(P[:,0]/.268,P[:,2]/.220)%(2*np.pi); lo,hi=a0%(2*np.pi),a1%(2*np.pi); d=np.minimum(abs((th-lo+np.pi)%(2*np.pi)-np.pi),abs((th-hi+np.pi)%(2*np.pi)-np.pi))*np.hypot(P[:,0],P[:,2]); d=np.minimum(d,P[:,1]-(1.02-L)+.04); c.on(d-.028,GOLD); c.on(abs(d-.028)-.004,EDGE); return c.c
        s.add(q,0,1.,pp,rx=1)
    skirt(.75,1.75,.62,5); skirt(-1.75,-.75,.62,4); skirt(1.80,3.10,.74,5); skirt(3.18,4.48,.74,4)
    P_,F_=lathe((0,1.03,0),(0,1,0),[(-.045,.20),(-.04,.225),(.04,.225),(.045,.19)],rx=.84,n=28,ref=V(0,0,1)); s.add(solid(P_,F_,0),4,1.,flat(GOLD),rx=0)
    for y,r in ((1.38,1.),(1.03,.8)): P_,F_=loft([V(0,y,.0)+np.stack([np.cos(np.arange(4)*np.pi/2)*.060*k*r,np.sin(np.arange(4)*np.pi/2)*.110*k*r,np.full(4,h_)],1) for h_,k in ((.18,1.),(.255,1.),(.285,.45))]); s.add(solid(P_,F_,0),5,1.,lambda P,N,uv,_,y=y: Paint(len(P),GEM).on(np.where(P[:,0]<0,-1,1),'8af6ff').c,rx=0)
    for sd in (-1,1):
        X=V(sd,1,1); A=2+(sd>0); FA=16+(sd>0); SH=18+(sd>0); sh=V(*o['sh'])
        for i in range(3): # 날개처럼 뻗은 어깨 갑옷
            c0=sh+V(.02+.03*i,.075-.055*i,0); q=np.array([(*(c0+V(-.10,.02,0)),.150-.012*i,.030),(*(c0+V(.06,.060,0)),.165-.012*i,.036),(*(c0+V(.21,.085-.06*i,-.02)),.125-.01*i,.030),(*(c0+V(.40-.03*i,.170-.095*i,-.06)),.002,.002)]); P_,F_=loft(sweep(spline(q,9),SECP,V(-.25,1,0))); r=solid(P_*X,F_,A)
            s.add(r,0,1.,lambda P,N,uv,_,c0=c0,X=X,i=i: Paint(len(P),NAVY).on(-(.150-.012*i-abs(P[:,2])-.75*np.maximum(P[:,0]*X[0]-c0[0]-.06,0)*.55-.034)*-1*-1,GOLD).c,rx=0)
        el,wr=V(*o['el']),V(*o['wr']); d=nrm(wr-el); L_=np.linalg.norm(wr-el); P_,F_=lathe(el*X,d*X,[(L_*.22,.02),(L_*.20,.115),(L_*.28,.128),(L_*.34,.120),(L_*.60,.122),(L_*.88,.100),(L_*.96,.118),(L_*1.02,.112),(L_*1.03,.06)],n=18); s.add(solid(P_,F_,FA),0,1.,lambda P,N,uv,_,el=el*X,d=d*X: Paint(len(P),GOLD).on(abs(((P-el)@d)/L_-.63)-.24,NAVY).on(abs(abs(((P-el)@d)/L_-.63)-.24)-.012,EDGE).c,rx=0)
        kn,an=V(*o['kn']),V(*o['an']); d=nrm(an-kn); Ls=np.linalg.norm(an-kn); P_,F_=lathe(kn*X,d*X,[(-.06,.02),(-.055,.122),(-.01,.138),(.04,.132),(.06,.118),(Ls*.35,.136),(Ls*.60,.126),(Ls*.92,.092),(Ls*.97,.104),(Ls*1.05,.104),(Ls*1.06,.06)],n=18); s.add(solid(P_,F_,SH),0,1.,lambda P,N,uv,_,k=kn*X,d=d*X: Paint(len(P),NAVY).on(np.minimum(((P-k)@d)-.052,Ls*.94-((P-k)@d)),GOLD).on(np.minimum(abs(((P-k)@d)-.052),abs(Ls*.94-((P-k)@d)))-.004,EDGE).c,rx=0)
        # 빛의 날개
        for j in range(8):
            u=j/7; an_=1.02-1.35*u; L=1.75*(1-.52*u); r0=V(.16+.05*u,1.52-.07*u,-.24-.014*j); dr=V(np.cos(an_)*.92,np.sin(an_),-.22); bow=nrm(V(-dr[1],dr[0],0))*.10; q=np.array([(*r0,.040,.012),(*(r0+dr*L*.35+bow*.8),.105-.02*u,.016),(*(r0+dr*L*.72+bow),.100-.02*u,.012),(*(r0+dr*L),.002,.002)]); P_,F_=loft(sweep(spline(q,9),ring(6,2.),V(0,0,1))); w=solid(P_*X,F_,7+(sd>0)); s.add(w,5,.8,lambda P,N,uv,_,r0=r0*X,dr=dr*X,L=L: Paint(len(P),'9ff3ff').on(.62-((P-r0)@dr)/L/1.0,'e9fdff').on(np.where((((P-r0)@dr)*7)%1<.07,-1,1),'5fd0f2').c,rx=0)
        for j in range(3): r0=V(.13,1.50-.03*j,-.20); dr=V(np.cos(.95-.55*j),np.sin(.95-.55*j),-.2); q=np.array([(*r0,.050,.030),(*(r0+dr*.22),.062,.034),(*(r0+dr*(.46-.06*j)),.002,.002)]); s.add(solid(*(lambda PF:(PF[0]*X,PF[1]))(loft(sweep(spline(q,7),ring(6),V(0,0,1)))),7+(sd>0)),4,1.,flat(GOLD),rx=0)
        # 힘센 갈래에서만 나타나는 떠 있는 주먹
        c0=V(.56,.86,.14); 
        for G_,n_,cl in [(SU(.02,box(c0,(.30,.27,.27),.06),box(c0+V(-.01,.17,0),(.34,.11,.32),.035)),900,NAVY)]+[(U(box(c0+V(-.108+.072*j,-.03,.145),(.066,.15,.09),.02),box(c0+V(-.108+.072*j,-.13,.09),(.066,.09,.13),.02)),340,GOLD) for j in range(4)]+[(cone(c0+V(-.155,.03,.05),c0+V(-.11,-.06,.17),.045,.040),240,GOLD)]:
            q=sdf(G_,c0-.33,c0+.33,.017,n_,13+(sd>0)); q.P*=X; q.F=q.F if sd>0 else q.F[:,::-1]; s.add(q,4 if cl==GOLD else 0,1.,flat(cl),rx=0)
        P_,F_=lathe(c0+V(-.01,.17,0),(0,1,0),[(-.07,.18),(-.065,.205),(-.035,.205),(-.03,.17)],n=20); s.add(solid(P_*X,F_,13+(sd>0)),4,1.,flat(GOLD),rx=0)
    for i in range(16): # 등 뒤의 빛살 고리
        a=np.pi*2*i/16; R1=.60; c0=lambda r: V(np.sin(a)*r,1.86+np.cos(a)*r,-.36); big=i%2==0; q=np.array([(*c0(R1+.05),.034 if big else .022,.016),(*c0(R1+.10),.040 if big else .026,.018),(*c0(R1+(.26 if big else .15)),.001,.001)]); s.add(solid(*loft(sweep(spline(q,6),ring(4),V(0,0,1))),15),4,.9,flat(GOLD if big else 'fff0a0'),rx=0)
    for r,w,k,c in ((.60,.024,4,GOLD),(.53,.009,5,'8af6ff')): q=np.array([(np.sin(x)*r,1.86+np.cos(x)*r,-.36,w,w) for x in np.linspace(0,2*np.pi,49)[:-1]]); R=sweep(q,ring(6),V(0,0,1)); P_,F_=loft(np.concatenate([R,R[:1]]),True,False); s.add(solid(P_,F_,15),k,.8,flat(c),rx=0)
    scarf(s,V(0,1.60,.04),.170,.165,.045,.036,V(0,.98,-.15),0,6,1.3,(-1,1),brooch=False)
    P_,F_=loft([V(0,2.62,0)+np.stack([np.cos(np.arange(6)*np.pi/3)*.075*k,np.full(6,h_),np.sin(np.arange(6)*np.pi/3)*.075*k],1) for h_,k in ((-.12,.02),(0,1.),(.14,.02))]); s.add(solid(P_,F_,9),5,1.,lambda P,N,uv,_: Paint(len(P),GEM).on(np.where(N[:,0]>.1,-1,1),'c4fbff').c,rx=0)
    P_,F_=bolt3(V(.42,1.03,-.60),.36,.026,rot((0,1,0),.6)); s.add(solid(P_,F_,6),4,1.,flat(GOLD),rx=0)
    face_parts(s,head,H,K,WHITE,('0b2a4a','0f8fc4','35dff2','c8fff6'),calm=True,nose='3b4a9a'); return s
SECP=np.array([(-1,0),(-.75,.7),(0,1.4),(.75,.7),(1,0),(.7,-.5),(0,-.8),(-.7,-.5)],float)
def body_(s,o): return body(s,o)
