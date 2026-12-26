"""3, 4단계가 함께 쓰는 두 발로 선 몸과 갑옷."""
from tiger import *; from pal2 import scarf
def lathe(o,ax,prof,rx=1.,n=22,ref=V(0,0,1),a0=0.,a1=2*np.pi,caps=False):
    """축을 따라 돌린 겉면. prof: (축 자리, 반지름)"""
    ax=nrm(V(*ax)); ref=V(1,0,0) if abs(nrm(np.asarray(ref,float))@ax)>.95 else ref; x=nrm(np.asarray(ref,float)-ax*(np.asarray(ref,float)@ax)); y=np.cross(ax,x); full=a1-a0>6.2; t=np.linspace(a0,a1,n,endpoint=not full); rows=[np.asarray(o,float)+ax*h+np.outer(np.cos(t)*r*rx,x)+np.outer(np.sin(t)*r,y) for h,r in prof]
    if full: return loft(rows,True,caps)
    return loft(np.array(rows).transpose(1,0,2),True,True)
def rim_paint(base,rim,d,w=.012,edge='7a4210'):
    def f(P,N,uv,_): c=Paint(len(P),base); q=d(P); c.on(q-w,rim); c.on(abs(q-w)-.0035,edge); return c.c
    return f
def horn(s,pts,r,b,col='ffc526',n=10,m=6):
    q=spline(np.array([(*p,w,w) for p,w in zip(pts,r)],float),n); s.add(solid(*loft(sweep(q,ring(m),V(0,0,1))),b),4,1.,flat(col),rx=0)
def crook(s,P,R,b,col='ffc526',m=5):
    """꺾인 번개 뿔: 마디를 곧은 선으로 잇는다"""
    P=np.array(P,float); rows=[]
    for i,(p,r) in enumerate(zip(P,R)):
        t=nrm(P[min(i+1,len(P)-1)]-P[max(i-1,0)]); x=nrm(np.cross(t,V(0,0,1))); y=np.cross(x,t); a=np.arange(m)*2*np.pi/m; rows.append(p+np.outer(np.cos(a)*r,x)+np.outer(np.sin(a)*r*.8,y))
    P_,F_=loft(rows); p=solid(P_,F_,b); F=p.F; p.P=p.P[F].reshape(-1,3); p.F=np.arange(len(p.P)).reshape(-1,3); p.bones,p.w=one(p.P,b); p.ink=np.ones(len(p.P)); a,b_,c=p.P[0::3],p.P[1::3],p.P[2::3]; p.sn=np.repeat(nrm(np.cross(b_-a,c-a)),3,0); p.keepn=True; s.add(p,4,1.,flat(col),rx=0)
def body(s,o):
    """o: 자리와 굵기. 키 큰 전사의 이음새 없는 몸"""
    H,K=o['H'],o['K']; g=o['g']; m=lambda f: sym(f,0); sh=V(*o['sh']); el=V(*o['el']); wr=V(*o['wr']); hp=V(*o['hp']); kn=V(*o['kn']); an=V(*o['an']); cy,wy,py=o['cy'],o['wy'],o['py']
    head=head_sdf(H,K); ears,inn=ears_sdf(H,K)
    torso=SU(.10*g,ell((0,cy,.0),(.40*g,.28*g,.25*g)),m(ell((.165*g,cy+.03*g,.17*g),(.20*g,.15*g,.105*g))),ell((0,wy,.0),(.265*g,.25*g,.185*g)),ell((0,py,0),(.275*g,.17*g,.205*g)),m(cone((.10*g,cy+.27*g,-.02),(sh[0]*.72,sh[1]+.05*g,-.02),.13*g,.15*g)),cone((0,cy+.15*g,0),H+V(0,-.16*K,-.06*K),.19*g,.165*K))
    arm=SU(.05*g,ell(sh+V(.02*g,0,0),(.175*g,.170*g,.170*g)),cone(sh,el,.140*g,.100*g),ell(sh*.45+el*.55+V(.0,0,.035*g),(.115*g,.17*g,.115*g)),cone(el,el*.55+wr*.45,.108*g,.118*g),cone(el*.55+wr*.45,wr,.118*g,.075*g))
    fd=nrm(wr-el); fist=wr+fd*.115*g; hand=SU(.03*g,ell(fist,(.085*g,.110*g,.105*g)),*[cone(fist+V(-.03*g,-.03*g+0*q,.0)+V(0,.055*g-q*.042*g,.085*g),fist+V(-.075*g,.045*g-q*.042*g,.06*g),.030*g,.028*g) for q in range(4)],cone(fist+V(-.05*g,.06*g,.04*g),fist+V(-.085*g,.0,.095*g),.033*g,.028*g))
    leg=SU(.06*g,cone(hp,kn,.185*g,.120*g),cone(kn,kn*.55+an*.45+V(0,0,-.035*g),.115*g,.125*g),cone(kn*.55+an*.45+V(0,0,-.02*g),an,.110*g,.075*g),ell(an+V(.01*g,-.065*g,.09*g),(.120*g,.085*g,.205*g)))
    skin=SU(.05*K,SU(.055,head,torso),m(ears)); skin=SU(.055*g,skin,m(arm),m(leg)); skin=SU(.03,skin,m(hand))
    if 'tail' in o: skin=SU(.05,skin,curve(o['tail'],16))
    lo=(-o['wr'][0]-.32*g,-.03,o.get('zb',-1.1)); hi=(o['wr'][0]+.32*g,H[1]+.42*K,H[2]+.42*K); p=sdf(skin,lo,hi,o.get('h',.027),o.get('tri',9500))
    seg=[(0,(0,cy,0),(0,py,0),.24*g),(1,H,H+V(0,.05,.1),.22*K),(0,(0,cy+.2*g,0),(0,cy+.28*g,0),.15*g)]
    for i,sd in enumerate((-1,1)):
        X=V(sd,1,1); B=o['bend']; seg+=[(2+i,(sh+V(.06*g,0,0))*X,(sh*.12+el*.88)*X,.13*g),(B[0]+i,(el*.85+wr*.15)*X,(wr+fd*.2*g)*X,.11*g),(4+i,(hp*.8+kn*.2)*X,(hp*.08+kn*.92)*X,.15*g),(B[2]+i,(kn*.88+an*.12)*X,(an+V(0,-.05*g,.2*g))*X,.11*g),(11+i,(H+V(.165,.19,-.02)*K)*X,(H+V(.225,.285,-.03)*K)*X,.045*K)]
    if 'tail' in o: q=o['tail']; seg+=[(6,q[1][:3],q[2][:3],.05),(6,q[2][:3],q[-1][:3],.05)]
    skinw(p,seg,.075*g,21); return p,head,inn,skin,fist
