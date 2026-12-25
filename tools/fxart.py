#!/usr/bin/env python3
"""손으로 그린 듯한 효과 그림: python tools/fxart.py  (cairocffi). game/art/fx.png 2048x1024, 256칸.
0줄 연기 8장, 1줄 부딪힘 8장, 2줄 조각(별 반짝 번개 물방울 마름모 하트 세모 고리), 3줄 먹물 8장. 흰 곳은 게임에서 색을 입힌다."""
import cairocffi as cr, math, random, os
sf=cr.ImageSurface(cr.FORMAT_ARGB32,2048,1024); c=cr.Context(sf); c.set_line_join(cr.LINE_JOIN_ROUND); c.set_line_cap(cr.LINE_CAP_ROUND); INK=(.09,.055,.15)
def cell(x,y): c.identity_matrix(); c.reset_clip(); c.rectangle(x*256,y*256,256,256); c.clip(); c.translate(x*256+128,y*256+128); c.scale(118,118)
def paint(col=(1,1,1),w=.075,fill=True):
    if fill: c.set_source_rgb(*col); c.fill_preserve()
    c.set_source_rgb(*INK); c.set_line_width(w); c.stroke()
def poly(p): c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
def lumps(R,n,seed,k=.34,sq=1.):
    r=random.Random(seed); P=[(math.cos(a)*R*r.uniform(.86,1.1),math.sin(a)*R*sq*r.uniform(.86,1.1)) for a in [math.tau*(i+r.uniform(-.18,.18))/n for i in range(n)]]
    c.move_to(*P[0])
    for i in range(n):
        a,b=P[i],P[(i+1)%n]; mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; l=math.hypot(mx,my) or 1; q=math.hypot(b[0]-a[0],b[1]-a[1])*k*2.1; ox,oy=mx/l*q,my/l*q; c.curve_to(a[0]+ox,a[1]+oy,b[0]+ox,b[1]+oy,*b)
    c.close_path()
for f in range(8):
    # 연기: 뭉게뭉게 커졌다가 안에서부터 비어 간다
    cell(f,0); R=[.42,.58,.68,.72,.74,.75,.75,.74][f]; lumps(R,7,3); paint()
    c.save(); lumps(R,7,3); c.clip(); c.set_source_rgb(.74,.76,.92); c.arc(-.16,-.20,R*1.02,0,math.tau); c.rectangle(1.4,-1.4,-2.8,2.8); c.set_fill_rule(cr.FILL_RULE_EVEN_ODD); c.fill(); c.restore()
    if f<4: c.set_source_rgb(*INK); c.set_line_width(.05); c.arc(-.06,.0,R*.42,-2.6,.9); c.stroke()
    else:
        h=[.25,.42,.56,.66][f-4]; c.set_operator(cr.OPERATOR_DEST_OUT); lumps(h,6,9); c.fill_preserve(); c.fill(); 
        if f>5: c.move_to(0,0); c.arc(0,0,1.3,-.5 if f==6 else -1.,1.0 if f==6 else 1.5); c.fill(); c.move_to(0,0); c.arc(0,0,1.3,2.6,3.4 if f==6 else 4.0); c.fill()
        c.set_operator(cr.OPERATOR_OVER)
    # 부딪힘: 뾰족한 별이 터지고 줄기만 남는다
    cell(f,1); r=random.Random(5); n=11
    if f<5:
        k=[.55,.86,.96,.98,.98][f]; P=[]
        for i in range(n*2): a=math.tau*i/(n*2)+.1; q=k*(r.uniform(.8,1.) if i%2==0 else .46*r.uniform(.9,1.1)); P.append((math.cos(a)*q,math.sin(a)*q))
        poly(P); paint(); poly([(x*.62,y*.62) for x,y in P]); c.set_source_rgb(1,.96,.72) if f<3 else c.set_source_rgb(*INK); c.fill()
        if f>=3: c.set_operator(cr.OPERATOR_DEST_OUT); poly([(x*[.56,.70][f-3],y*[.56,.70][f-3]) for x,y in P]); c.fill(); c.set_operator(cr.OPERATOR_OVER)
    else:
        for i in range(n):
            a=math.tau*i/n+.1; q0=[.55,.70,.82][f-5]; q1=[.97,.98,.98][f-5]; w=[.075,.055,.035][f-5]; x,y=math.cos(a),math.sin(a); poly([(x*q0-y*w,y*q0+x*w),(x*q1,y*q1),(x*q0+y*w,y*q0-x*w)]); paint(w=.035)
    # 먹물: 철퍽 튀었다가 방울로 흩어진다
    cell(f,3); r=random.Random(8); k=[.35,.62,.74,.70,.58,.42,.26,.12][f]; lumps(k,9,12,.42); c.set_source_rgb(1,1,1); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(.06); c.stroke()
    for i in range(10): a=math.tau*i/10+r.uniform(-.2,.2); q=min(.92,.25+f*.12+r.uniform(0,.15)); s=r.uniform(.05,.12)*(1-.09*f); c.arc(math.cos(a)*q,math.sin(a)*q,s,0,math.tau); paint(w=.04)
star=lambda n,a,b,o=0: [(math.sin(math.pi*i/n+o)*(a if i%2==0 else b),-math.cos(math.pi*i/n+o)*(a if i%2==0 else b)) for i in range(2*n)]
cell(0,2); poly(star(5,.86,.42)); paint(w=.11); cell(1,2); poly(star(4,.92,.20)); paint(w=.08); cell(2,2); poly([(.16,-.88),(-.48,.10),(-.08,.10),(-.24,.88),(.50,-.18),(.10,-.18),(.40,-.88)]); paint(w=.10)
cell(3,2); c.move_to(0,-.85); c.curve_to(.15,-.4,.55,-.05,.5,.35); c.curve_to(.45,.85,-.45,.85,-.5,.35); c.curve_to(-.55,-.05,-.15,-.4,0,-.85); c.close_path(); paint(w=.10); cell(4,2); poly([(0,-.82),(.45,0),(0,.82),(-.45,0)]); paint(w=.10)
cell(5,2); c.move_to(0,.75); c.curve_to(-1.1,0,-.75,-.85,0,-.35); c.curve_to(.75,-.85,1.1,0,0,.75); c.close_path(); paint(w=.10); cell(6,2); poly([(-.6,.55),(.1,-.75),(.6,.4)]); paint(w=.10); cell(7,2); c.arc(0,0,.68,0,math.tau); c.set_source_rgb(*INK); c.set_line_width(.34); c.stroke(); c.arc(0,0,.68,0,math.tau); c.set_source_rgb(1,1,1); c.set_line_width(.19); c.stroke()
sf.write_to_png(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art','fx.png'))
