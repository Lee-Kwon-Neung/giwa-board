"""2, 3, 4단계가 함께 쓰는 범의 얼굴. 머리 크기 1을 기준으로 적고 k배로 옮긴다."""
from beastkit import *
INK='17122e'
def head_sdf(H,k,jaw=0.):
    """얼굴 바탕: 넓은 이마, 볼, 각진 주둥이"""
    L=lambda x,y,z: H+V(x,y,z)*k; r=lambda a,b,c:(a*k,b*k,c*k); m=lambda f: sym(f,0)
    skull=SU(.05*k,ell(L(0,.01,0),r(.215,.195,.215)),m(ell(L(.115,-.055,.085),r(.115,.105,.115))),m(cone(L(.035,.075,.185),L(.150,.090,.120),.040*k,.045*k)))
    muz=SU(.035*k,cone(L(0,.020,.17),L(0,-.045,.285),.055*k,.045*k),m(ell(L(.052,-.095,.240),r(.072,.058,.085))),ell(L(0,-.150,.195),r(.075,.045,.090)))
    return SU(.045*k,skull,muz)
def ears_sdf(H,k): L=lambda x,y,z: H+V(x,y,z)*k; e=SU(.02*k,ell(L(.165,.185,-.02),(.075*k,.090*k,.045*k),rot((0,0,1),-.5)),cone(L(.150,.15,-.01),L(.225,.285,-.03),.055*k,.012*k)); inn=ell(L(.172,.190,.028),(.048*k,.066*k,.040*k),rot((0,0,1),-.5)); return sub(e,inn,.01*k),inn
def stripes_face(H,k): 
    q=lambda *a: [(H[0]+x*k,H[1]+y*k,H[2]+z*k,r*k) for x,y,z,r in a]
    return [q((0,.215,.0,.018),(0,.185,.12,.015),(0,.13,.19,.0)),q((.045,.20,.05,.003),(.085,.165,.13,.016),(.055,.115,.195,.0)),q((.10,.18,.02,.003),(.145,.145,.10,.016),(.125,.10,.165,.0)),q((.215,.035,.04,.004),(.185,.02,.12,.019),(.135,-.015,.18,.0)),q((.22,-.03,.03,.004),(.195,-.045,.11,.020),(.14,-.075,.18,.0)),q((.205,-.10,.03,.004),(.185,-.11,.09,.016),(.14,-.13,.15,.0)),q((0,.17,-.14,.02),(.10,.15,-.14,.014),(.18,.12,-.09,0)),q((0,.08,-.20,.02),(.11,.06,-.18,.015),(.19,.03,-.11,0))]
def white_face(P,H,k):
    """하얀 털: 주둥이, 볼, 눈 위"""
    Q=(P-H)/k; x,y,z=abs(Q[:,0]),Q[:,1],Q[:,2]; f=np.float32; j=.012*tri_wave(np.arctan2(y+.08,x+.01)*4+z*3); S=np.stack([x,y,z],1).astype(f)
    d=np.minimum(ell((0,-.13,.19),(.150,.085,.18))(S),ell((.13,-.115,.09),(.10,.085,.14))(S))+j; e=ell((.088,.105,.18),(.050,.026,.08),rot((0,0,1),.35))(S)+j*.4; return np.where(z>-.06,np.minimum(d,e),1)*k
def face_parts(s,f,H,k,fur,cols,fang=0.,calm=False,brow=None,nose='2b2142',b=1):
    """눈, 코, 입. 표정 이름은 1단계와 같다"""
    L=lambda x,y,z: H+V(x,y,z)*k; EC=V(.088,.030,.20); ED=V(.32,.05,1); es=(.128,.098)
    sh=[(.03,.52),(.18,.26),(.50,.16),(.82,.10),(.985,.05),(.93,.50),(.72,.82),(.42,.90),(.16,.78)]
    if calm: sh=[(.02,.50),(.20,.24),(.50,.14),(.80,.16),(.985,.20),(.92,.56),(.70,.80),(.42,.86),(.16,.74)]
    white=svg(192,144,lambda c:(path(c,sh),c.set_source_rgb(*hx('ffffff')),c.fill()))
    def iris(c):
        def e(x,y,a,b_,col): c.save(); c.translate(x,y); c.scale(a,b_); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*hx(col)); c.fill()
        e(.5,.5,.47,.47,cols[0]); c.save(); c.translate(.5,.5); c.scale(.40,.40); c.arc(0,0,1,0,7); c.restore(); g=cairo.LinearGradient(0,.1,0,.9); [g.add_color_stop_rgb(o,*hx(q)) for o,q in zip((0,.5,1),cols[1:4])]; c.set_source(g); c.fill(); e(.5,.48,.12,.26,'140a12'); e(.36,.30,.11,.12,'ffffff')
    IR=svg(144,144,iris)
    def lids(kind):
        def g(c):
            u=[sh[0],sh[1],sh[2],sh[3],sh[4]]
            if kind in ('open','wide'):
                d=-.03 if kind=='wide' else 0.
                c.move_to(-.1,-.2); [c.line_to(x,y+.02+d) for x,y in u]; c.line_to(1.1,-.2); c.close_path(); c.set_source_rgb(*hx(fur)); c.fill()
                brush(c,[(-.0,.60,.03),(.18,.27+d,.15),(.50,.15+d,.16),(.82,.09+d,.13),(1.02,.0,.02)],INK); brush(c,[(.02,.54,.05),(.16,.79,.06),(.42,.91,.07),(.72,.83,.06),(.95,.48,.03)],INK)
            if kind=='angry': c.move_to(-.1,-.2); c.line_to(1.1,-.2); c.line_to(1.1,.0); c.line_to(0,.62); c.line_to(-.1,.62); c.close_path(); c.set_source_rgb(*hx(fur)); c.fill(); brush(c,[(-.02,.66,.05),(.25,.44,.20),(.60,.23,.20),(.92,.05,.12),(1.05,-.03,.02)],INK); brush(c,[(.02,.60,.05),(.18,.80,.07),(.44,.92,.08),(.72,.84,.07),(.95,.42,.04)],INK)
            if kind in ('shut','joy'):
                path(c,[(-.05,.45),(.2,.05),(.6,.0),(1.05,-.02),(1.03,.55),(.75,.98),(.4,1.0),(.1,.88)]); c.set_source_rgb(*hx(fur)); c.fill()
                brush(c,[(.02,.52,.03),(.25,.72,.13),(.55,.78,.14),(.84,.62,.10),(1.,.42,.01)] if kind=='shut' else [(.02,.74,.03),(.24,.46,.13),(.52,.34,.15),(.80,.42,.12),(1.,.64,.01)],INK)
        return svg(224,168,g)
    for sd in (-1,1):
        X=V(sd,1,1); mi=sd<0; c=(L(*EC)-H)*X+H
        s.decal(f,c,ED*X,(es[0]*k,es[1]*k),white,.003*k,key='w',px=(96,72),mirror=mi,b=b); s.decal(f,c+V(-.004*sd,-.002,0)*k,ED*X,(.074*k,.074*k),IR,.0065*k,key='ir',px=(144,144),shift=(.014*k,.009*k),grid=(7,7),b=b)
        for kd,mo in (('open','-Lid'),('wide','Wide'),('angry','Angry'),('shut','Shut'),('joy','Smile')): s.decal(f,c,ED*X,(es[0]*1.08*k,es[1]*1.08*k),lids(kd),.010*k,mo,key='l'+kd,px=(224,168),mirror=mi,kind=7,b=b,grid=(12,9))
    n=sdf(SU(.012*k,ell(L(0,-.030,.322),(.036*k,.022*k,.022*k)),ell(L(0,-.050,.318),(.017*k,.020*k,.018*k))),L(-.06,-.09,.27),L(.06,.02,.36),.0055*k,260,b); s.add(n,0,.6,flat(nose),rx=1)
    def mouth(kind):
        def g(c):
            if kind=='cat': brush(c,[(.04,.62,.02),(.20,.58,.05),(.38,.52,.06),(.5,.26,.05),(.62,.52,.06),(.80,.58,.05),(.96,.62,.02)],INK); brush(c,[(.5,.0,.03),(.5,.28,.05)],INK)
            else:
                P_=[(.10,.26),(.30,.24),(.5,.17),(.70,.24),(.90,.26),(.86,.62),(.68,.92),(.5,.97),(.32,.92),(.14,.62)] if kind=='open' else [(.04,.40),(.28,.26),(.5,.30),(.72,.26),(.96,.40),(.90,.72),(.68,.80),(.5,.77),(.32,.80),(.10,.72)]
                path(c,P_); c.set_source_rgb(*hx('6a1328')); c.fill_preserve(); c.save(); c.clip(); T=[(.20,.11),(.33,.05),(.42,.045),(.5,.045),(.58,.045),(.67,.05),(.80,.11)]
                if kind=='open': c.save(); c.translate(.5,.93); c.scale(.24,.27); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*hx('ff7f8c')); c.fill()
                lo=.86 if kind=='open' else .80
                for x,w in T:
                    h=.34 if w>.1 else .13
                    c.move_to(x-w*.75,.18); c.line_to(x+w*.75,.18); c.line_to(x,.24+h); c.close_path(); c.set_source_rgb(1,1,1); c.fill(); c.move_to(x-w*.65,lo+.08); c.line_to(x+w*.65,lo+.08); c.line_to(x,lo-h*.72); c.close_path(); c.fill()
                c.restore(); path(c,P_); c.set_source_rgb(*hx(INK)); c.set_line_width(.045); c.stroke(); brush(c,[(.5,.0,.03),(.5,.20,.05)],INK)
        return svg(256,224,g)
    for kd,mo,sz,dy in (('cat','-Mouth',(.170,.075),-.105),('open','Open',(.170,.150),-.140),('growl','Growl',(.180,.105),-.122)): s.decal(f,L(0,dy,.31),V(0,-.10,1),(sz[0]*k,sz[1]*k),mouth(kd),.005*k,mo,key='m'+kd,px=(224,192),kind=3,b=b)
    if fang:
        for sd in (-1,1): X=V(sd,1,1); q=lambda x,y,z: (L(x,y,z)-H)*X+H; P_,F_=loft(sweep(spline(np.array([(*q(.062,-.095,.295),.022*k,.022*k),(*q(.068,-.095-fang*.5,.318),.018*k,.018*k),(*q(.064,-.095-fang,.300),.001,.001)]),8),ring(8),V(0,0,1))); s.add(solid(P_,F_,b),0,.8,flat('fffdf0'),rx=0)
def cheek_fur(s,H,k,col,b=1,L_=1.,rows=5,col2=None,ink=.9):
    f=lambda c: nrm(c-H)
    for sd in (-1,1):
        X=V(sd,1,1); q=lambda x,y,z: H+V(x,y,z)*k*X
        for i in range(rows):
            t=i/(rows-1); y=.03-.20*t; a=.215-.055*t; e=.36+.03*np.sin(i*2.3); ty=y+.045-.19*t
            s.lock([q(a*.78,y,.075+.05*t),q((a+e)*.52,(y+ty)/2+.012,.02+.05*t),q(a+(e-a)*L_,ty,-.10+.10*t)],.052*k,.026*k,f,b,col2 if col2 and i==0 else col,cen=H,ink=ink)
