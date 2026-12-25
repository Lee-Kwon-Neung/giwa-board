#!/usr/bin/env python3
"""주인공과 파트너의 표정 그림: python tools/faces.py  (cairocffi)
game/art/faces.png 2048x768: 256칸으로 파트너 넷의 표정 4개씩과 눈동자. game/art/hero.png: 주인공의 각도별 얼굴.
눈동자는 따로 그려 두고 셰이더가 흰자 안에서 움직인다."""
import cairocffi as cr, os, math
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art','faces.png')
sf=cr.ImageSurface(cr.FORMAT_ARGB32,2048,768); c=cr.Context(sf); c.set_line_cap(cr.LINE_CAP_ROUND); c.set_line_join(cr.LINE_JOIN_ROUND)
INK='1c1228'
def col(h,a=1.): c.set_source_rgba(*[int(h[i:i+2],16)/255 for i in (0,2,4)],a)
def path(p,close=False):
    """부드러운 곡선으로 점을 잇는다"""
    n=len(p); c.move_to(*p[0]); g=lambda i: p[i%n] if close else p[max(0,min(n-1,i))]
    for i in range(n if close else n-1):
        a,b,d,e=g(i-1),g(i),g(i+1),g(i+2); c.curve_to(b[0]+(d[0]-a[0])/6,b[1]+(d[1]-a[1])/6,d[0]-(e[0]-b[0])/6,d[1]-(e[1]-b[1])/6,*d)
    if close: c.close_path()
def fill(p,h,a=1.): path(p,True); col(h,a); c.fill()
def brush(p,w,h=INK):
    """펜촉처럼 가운데가 조금 굵고 끝이 가는 선"""; w*=.62
    q=[]; n=len(p); N=40
    def at(t):
        t*=n-1; i=min(int(t),n-2); u=t-i; g=lambda k:p[max(0,min(n-1,k))]; a,b,d,e=g(i-1),g(i),g(i+1),g(i+2); return tuple(.5*(2*b[k]+(d[k]-a[k])*u+(2*a[k]-5*b[k]+4*d[k]-e[k])*u*u+(3*b[k]-a[k]-3*d[k]+e[k])*u**3) for k in (0,1))
    P=[at(i/N) for i in range(N+1)]; L=[]; R=[]
    for i,(x,y) in enumerate(P):
        x0,y0=P[max(0,i-1)]; x1,y1=P[min(N,i+1)]; l=math.hypot(x1-x0,y1-y0) or 1; k=w*.5*(.22+.78*math.sin(math.pi*min(1,max(0,i/N)))**.55); nx,ny=-(y1-y0)/l*k,(x1-x0)/l*k; L.append((x+nx,y+ny)); R.append((x-nx,y-ny))
    c.move_to(*L[0]); [c.line_to(*q) for q in L[1:]+R[::-1]]; c.close_path(); col(h); c.fill()
def oval(x,y,a,b,h,al=1.): c.save(); c.translate(x,y); c.scale(a,b); c.arc(0,0,1,0,2*math.pi); c.restore(); col(h,al); c.fill()
def cell(i,small=False):
    c.identity_matrix(); c.reset_clip()
    s=256 if small else 512; x=(i%(8 if small else 4))*s; y=(i//8)*256 if small else (i//4)*512; c.rectangle(x,y,s,s); c.clip(); c.translate(x,y); c.scale(s,s)
# --- 주인공(game/art/hero.png 2048x2816): 보는 각도 다섯(앞, 비스듬히, 옆, 위에서, 아래에서)마다 눈매 열한 가지와 입 열 가지를 따로 그린다.
# 눈매 0 보통 1 깜빡 2 외침 3 신남 4 이 악물기 5 놀람 6 아픔 7 장난 8 집중 9 감탄 10 눈물. 입 0 미소 1 아 2 외침 3 활짝 4 이 악물기 5 오 6 물결 7 씩 8 꾹 9 으
VIEWS=[(0,0),(36,0),(80,0),(0,30),(0,-28)]   # 옆으로 돌린 각도, 위아래 각도
EO=[(.08,.10),(-.13,.10),(-.16,.10),(.08,.21),(.08,-.02)]; MO=[(.16,.60),(-.08,.60),(-.22,.60),(.16,.69),(.16,.48)]   # 칸의 왼쪽 위. cel.gdshader의 표와 같다
W=[0.,0.]
def warp(x,y):
    """앞에서 본 자리를 둥근 얼굴 위에서 돌린다. 가로로는 너무 홀쭉해지지 않게 조금 덜 돌린다."""
    a,b=[math.radians(q) for q in W]; h=(x-.5)*2; v=(.5-y)*2; d=.76-.24*h*h-.12*v*v
    h2=h*math.cos(a*.82)-d*math.sin(a); d2=d*math.cos(a)+h*math.sin(a); v2=v*math.cos(b*.9)-d2*math.sin(b)*.62
    return .5+h2*.5,.5-v2*.5
P0,B0,O0,F0=path,brush,oval,fill
def path(p,close=False): P0([warp(*q) for q in p],close)
def fill(p,h,a=1.): path(p,True); col(h,a); c.fill()
def brush(p,w,h=INK): B0([warp(*q) for q in p],w*(1. if W[0]<60 else .9),h)
def oval(x,y,a,b,h,al=1.):
    x1,y1=warp(x,y); x0,_=warp(x-a,y); x2,_=warp(x+a,y); O0(x1,y1,max(a*.50,(x2-x0)*.5),b,h,al)
def eye(s,t,b,kind,slant=0.):
    X=lambda q:.5+s*q
    lid=[(X(.070),t+.082+slant),(X(.118),t+.014+slant*.5),(X(.215),t-.016-slant*.4),(X(.312),t+.040-slant)]
    fill([(X(.082),t+.074+slant),(X(.13),t+.015+slant*.5),(X(.215),t-.005-slant*.4),(X(.296),t+.045-slant),(X(.292),b-.05),(X(.235),b-.002),(X(.15),b+.002),(X(.092),b-.05)],'ffffff')
    if kind!='wide': fill([(X(.09),t+.066+slant),(X(.13),t+.018+slant*.5),(X(.215),t-.002-slant*.4),(X(.292),t+.044-slant),(X(.288),t+.074-slant),(X(.21),t+.040-slant*.4),(X(.135),t+.054+slant*.5)],'b9c6ee')
    brush(lid,.054); brush([(X(.300),t+.048-slant),(X(.345),t+.030-slant),(X(.362),t-.004-slant)],.024); brush([(X(.135),b+.008),(X(.19),b+.015),(X(.258),b+.002)],.013)
def eyes_(k,view):
    sh=0
    for s in (-1,1):
        if s<0 and view==2: continue
        X=lambda q:.5+s*q
        if k in (0,2,4,5,7,8,9,10):
            t,b,sl={10:(.368,.612,.014),0:(.372,.606,0),2:(.352,.612,.0),4:(.402,.596,-.022),5:(.325,.632,.0),7:(.392 if s>0 else .370,.604,-.01),8:(.405,.598,-.026),9:(.336,.622,.0)}[k]; eye(s,t,b,'wide' if k in (5,9,10) else '',-sl)
        elif k==1: brush([(X(.08),.505),(X(.15),.548),(X(.23),.552),(X(.315),.512)],.036); brush([(X(.29),.53),(X(.345),.548)],.020)
        elif k==3: brush([(X(.075),.548),(X(.13),.466),(X(.2),.436),(X(.27),.462),(X(.325),.542)],.046); brush([(X(.13),.578),(X(.2),.556),(X(.26),.574)],.012)
        elif k==6: brush([(X(.31),.42),(X(.2),.48),(X(.1),.505)],.038); brush([(X(.31),.585),(X(.2),.53),(X(.1),.505)],.038)
        B={0:[(.075,.325),(.18,.272),(.32,.305)],1:[(.075,.34),(.18,.29),(.32,.32)],2:[(.055,.325),(.17,.262),(.325,.225)],3:[(.08,.29),(.19,.235),(.32,.28)],4:[(.045,.385),(.16,.325),(.325,.265)],5:[(.09,.235),(.2,.185),(.32,.23)],6:[(.07,.33),(.18,.33),(.31,.385)],7:[(.07,.33 if s>0 else .27),(.18,.285 if s>0 else .205),(.32,.32 if s>0 else .255)],8:[(.045,.38),(.17,.33),(.325,.285)],9:[(.08,.235),(.19,.20),(.32,.255)],10:[(.075,.275),(.18,.285),(.31,.345)]}[k]
        brush([(X(a),y) for a,y in B],.046,'5a3560')
        if k in (3,7,9):
            for d in (0,.03,.06): brush([(X(.25+d),.655),(X(.235+d),.69)],.010,'ff7d86')
        elif k in (0,1,2,5): oval(X(.28),.665,.05,.024,'ff9a94',.55)
    # 코는 각도마다 다르게: 앞은 점, 비스듬하면 꺾인 선
    if view in (0,3,4): brush([(.494,.655),(.506,.668),(.522,.662)],.013,'9a4a48')
    elif view==1: brush([(.500,.590),(.478,.650),(.520,.668)],.015,'9a4a48')
    if k==6: fill([(.80,.36),(.775,.43),(.80,.47),(.825,.43)],'8fe4ff')
    if k==10:
        for s in (-1,1): fill([(.5+s*.27,.618),(.5+s*.29,.655),(.5+s*.27,.70),(.5+s*.25,.655)],'9fe8ff')
def opened(w,h,y,teeth=True,tongue=True):
    fill([(.5-w,y+.005),(.5-w*.5,y-.008),(.5,y+.006),(.5+w*.5,y-.008),(.5+w,y+.005),(.5+w*.78,y+h*.68),(.5,y+h),(.5-w*.78,y+h*.68)],INK)
    if teeth: fill([(.5-w*.88,y+.012),(.5,y+.016),(.5+w*.88,y+.012),(.5+w*.8,y+.045),(.5,y+.05),(.5-w*.8,y+.045)],'ffffff')
    if tongue: fill([(.5-w*.55,y+h*.78),(.5-w*.2,y+h*.56),(.5+w*.2,y+h*.56),(.5+w*.55,y+h*.78),(.5,y+h*.93)],'f0607a')
def mouth_(k):
    if k==0: brush([(.415,.755),(.47,.785),(.54,.782),(.605,.745)],.024)
    elif k==1: opened(.075,.085,.740,False)
    elif k==2: opened(.130,.190,.720)
    elif k==3: opened(.140,.150,.725)
    elif k==4:
        fill([(.375,.735),(.5,.748),(.625,.735),(.635,.80),(.61,.858),(.5,.868),(.39,.858),(.365,.80)],INK); fill([(.39,.75),(.5,.763),(.61,.75),(.618,.80),(.597,.843),(.5,.852),(.403,.843),(.382,.80)],'ffffff'); brush([(.385,.80),(.5,.812),(.615,.80)],.014); [brush([(x,.757),(x,.848)],.011) for x in (.44,.5,.56)]
    elif k==5: oval(.5,.80,.050,.068,INK); oval(.5,.825,.034,.036,'e0566a')
    elif k==6: brush([(.40,.80),(.44,.765),(.48,.805),(.52,.765),(.56,.805),(.60,.77)],.026)
    elif k==7: fill([(.41,.745),(.52,.768),(.635,.715),(.60,.815),(.51,.845),(.44,.815)],INK); fill([(.425,.758),(.52,.782),(.62,.734),(.61,.765),(.52,.806),(.435,.785)],'ffffff')
    elif k==8: brush([(.43,.775),(.5,.768),(.575,.778)],.024)
    else: fill([(.42,.752),(.5,.744),(.58,.752),(.572,.790),(.5,.800),(.428,.790)],INK); fill([(.435,.760),(.5,.754),(.565,.760),(.56,.778),(.5,.782),(.44,.778)],'ffffff')
def iris(x,y,r,a,b,d,k=1.35):
    oval(x,y,r,r*k,INK); oval(x,y+.004,r*.84,r*k*.86,a); oval(x,y+r*.55,r*.62,r*.62,b,.8); oval(x,y-.002,r*.42,r*k*.46,INK); c.save(); oval(x,y-r*k*.5,r*.80,r*.52,d,.75); c.restore(); oval(x+r*.30,y-r*.55,r*.30,r*.38,'ffffff'); oval(x-r*.34,y+r*.62,r*.15,r*.17,'ffffff',.9)
pals_sf,pals_c=sf,c
sf=cr.ImageSurface(cr.FORMAT_ARGB32,2048,2816); c=cr.Context(sf); c.set_line_cap(cr.LINE_CAP_ROUND); c.set_line_join(cr.LINE_JOIN_ROUND)
def area(x,y,w,h,u0,v0,u1,v1):
    """얼굴 가운데 u0~u1, v0~v1만 잘라 담는다"""
    c.identity_matrix(); c.reset_clip(); c.rectangle(x+1,y+1,w-2,h-2); c.clip(); c.translate(x,y); c.scale(w/(u1-u0),h/(v1-v0)); c.translate(-u0,-v0)
# 눈매 칸 320x208(가로 여섯), 눈동자는 그 뒤에, 입 칸 160x104(가로 열둘)는 2288줄부터
for v,q in enumerate(VIEWS):
    W[:]=q
    for k in range(11): n=v*11+k; area(n%6*340,n//6*208,340,208,EO[v][0],EO[v][1],EO[v][0]+.84,EO[v][1]+.642); eyes_(k,v)
    for m in range(2):
        n=55+v*2+m; area(n%6*340,n//6*208,340,208,EO[v][0],EO[v][1],EO[v][0]+.84,EO[v][1]+.642)
        for s in (-1,1):
            if s<0 and v==2: continue
            iris(.5+s*(.190 if m else .188),.485 if m else .492,.050 if m else .079,'1f9be8','7ff0ff','15306e')
    for k in range(10): n=v*10+k; area(n%12*170,2288+n//12*96,170,96,MO[v][0],MO[v][1],MO[v][0]+.68,MO[v][1]+.33); mouth_(k)
W[:]=(0,0)
sf.write_to_png(OUT.replace('faces.png','hero.png')); sf,c=pals_sf,pals_c
path,brush,oval,fill=P0,B0,O0,F0
# --- 파트너: 0 보통 1 눈웃음 2 화남 3 놀람, 눈동자는 16~19번 칸
def pal(k,e,lash,w,h,gap,y0,mouth):
    for s in (-1,1):
        X=lambda q:.5+s*q
        if e==1: brush([(X(gap-w*.9),y0+.04),(X(gap-w*.4),y0-h*.55),(X(gap+w*.4),y0-h*.55),(X(gap+w*.95),y0+.04)],.05)
        else:
            H=h*(1.12 if e==3 else 1.); cut=.34 if e==2 or k>0 and e==0 else 0.
            oval(X(gap),y0,w+.013,H+.013,INK); oval(X(gap),y0,w,H,'ffffff')
            if cut: q=cut*(1.25 if e==2 else .8); c.save(); c.rectangle(0,0,1,1); c.clip(); fill([(X(gap-w*1.25),y0-H*(.62-q)),(X(gap),y0-H*(.80-q*.35)),(X(gap+w*1.25),y0-H*1.0),(X(gap+w*1.3),y0-H*1.35),(X(gap-w*1.25),y0-H*1.35)],lash); brush([(X(gap-w*1.2),y0-H*(.60-q)),(X(gap),y0-H*(.78-q*.35)),(X(gap+w*1.25),y0-H*.98)],.045); c.restore()
        if k<2: oval(X(gap+w*1.25),y0+h*1.18,.052,.030,'ff8fae',.8)
    y=y0+h*1.25
    if e==1 or e==3: fill([(.5-mouth,y),(.5,y+.02),(.5+mouth,y),(.5+mouth*.7,y+.11),(.5,y+.145),(.5-mouth*.7,y+.11)],INK); fill([(.5-mouth*.5,y+.10),(.5,y+.07),(.5+mouth*.5,y+.10),(.5,y+.13)],'ff6a86'); fill([(.5+mouth*.35,y+.012),(.5+mouth*.75,y+.006),(.5+mouth*.52,y+.062)],'ffffff')
    elif e==2: fill([(.5-mouth*1.1,y+.02),(.5,y),(.5+mouth*1.1,y+.02),(.5+mouth*1.0,y+.09),(.5,y+.10),(.5-mouth*1.0,y+.09)],INK); fill([(.5-mouth*.95,y+.03),(.5,y+.014),(.5+mouth*.95,y+.03),(.5+mouth*.88,y+.078),(.5,y+.086),(.5-mouth*.88,y+.078)],'ffffff'); [brush([(.5+x*mouth,y+.02),(.5+x*mouth,y+.09)],.014) for x in (-.5,0,.5)]
    else: brush([(.5-mouth,y+.012),(.5-mouth*.45,y+.05),(.5,y+.018),(.5+mouth*.45,y+.05),(.5+mouth,y+.012)],.028); fill([(.5+mouth*.2,y+.036),(.5+mouth*.62,y+.036),(.5+mouth*.4,y+.085)],'ffffff')
def sad(k,lash,w,h,gap,y0,mouth):
    for s in (-1,1):
        X=lambda q:.5+s*q
        oval(X(gap),y0,w+.013,h+.013,INK); oval(X(gap),y0,w,h,'ffffff')
        c.save(); fill([(X(gap-w*1.3),y0-h*1.05),(X(gap),y0-h*.62),(X(gap+w*1.3),y0-h*.30),(X(gap+w*1.35),y0-h*1.4),(X(gap-w*1.3),y0-h*1.4)],lash); brush([(X(gap-w*1.2),y0-h*1.0),(X(gap),y0-h*.60),(X(gap+w*1.25),y0-h*.26)],.045); c.restore()
        fill([(X(gap+w*.55),y0+h*.95),(X(gap+w*.80),y0+h*1.35),(X(gap+w*.55),y0+h*1.65),(X(gap+w*.30),y0+h*1.35)],'8fe4ff')
    y=y0+h*1.30; brush([(.5-mouth*.8,y+.05),(.5-mouth*.4,y+.012),(.5,y+.040),(.5+mouth*.4,y+.012),(.5+mouth*.8,y+.05)],.028)
P=[('3fd8bc',.118,.150,.215,.455,.10),('2ab8b4',.112,.118,.205,.46,.13),('2a6fd0',.105,.095,.195,.47,.15),('ffc83a',.118,.104,.205,.47,.12)]
for k,(lash,w,h,gap,y0,m) in enumerate(P):
    for e in range(4): cell(k*4+e,True); pal(k,e,lash,w,h,gap,y0,m)
    cell(20+k,True); sad(k,lash,w,h,gap,y0,m)
    cell(16+k,True); [iris(.5+s*gap,y0+.01,w*(.74-.06*min(2,k)),['ff5a7a','ff4a6a','ffb01a','3fd0ff'][k],['ffc0a0','ffb08a','fff0a0','e8ffff'][k],['8a1a4a','7a1240','a84a10','1a3a9a'][k],h/w*.98) for s in (-1,1)]
sf.write_to_png(OUT); print('ok')
# --- 컷인 그림: 주인공 눈매와 파트너 넷의 눈매를 크게 (game/art/cut.png 1024x1280, 256줄 다섯)
sf=cr.ImageSurface(cr.FORMAT_ARGB32,1024,1280); c=cr.Context(sf); c.set_line_cap(cr.LINE_CAP_ROUND); c.set_line_join(cr.LINE_JOIN_ROUND)
def band(i,skin,shade):
    c.identity_matrix(); c.reset_clip(); c.rectangle(0,i*256,1024,256); c.clip(); c.translate(0,i*256); c.scale(256,256); c.rectangle(0,0,4,1); col(skin); c.fill(); fill([(-.1,-.1),(4.1,-.1),(4.1,.20),(3.2,.30),(2.6,.20),(2.0,.34),(1.4,.20),(.8,.30),(-.1,.18)],shade)
def bigeye(x,s,white,a,b,lid,tilt,w=.42,h=.30,look=0.):
    X=lambda q:x+s*q
    fill([(X(-w*.92),.56-tilt*.4),(X(-w*.5),.42-tilt*.2),(X(w*.2),.36+tilt*.2),(X(w*.9),.44+tilt*.5),(X(w*.78),.70),(X(w*.2),.56+h),(X(-w*.5),.54+h*.9)],white)
    c.save(); path([(X(-w*.92),.56-tilt*.4),(X(-w*.5),.42-tilt*.2),(X(w*.2),.36+tilt*.2),(X(w*.9),.44+tilt*.5),(X(w*.78),.70),(X(w*.2),.56+h),(X(-w*.5),.54+h*.9)],True); c.clip(); iris(x+look,.60,.20,a,b,INK,1.25); fill([(x-w,.2),(x+w,.2),(x+w,.50),(x,.46),(x-w,.52)],INK,.28); c.restore()
    brush([(X(-w*1.05),.60-tilt*.5),(X(-w*.5),.41-tilt*.2),(X(w*.2),.345+tilt*.2),(X(w*1.08),.45+tilt*.6)],.105); brush([(X(-w*.45),.57+h*.92),(X(w*.1),.58+h),(X(w*.6),.80)],.035)
    fill([(X(-w*1.05),.38-tilt),(X(-w*.2),.20-tilt*.3),(X(w*1.15),.10+tilt*1.1),(X(w*1.0),.19+tilt*1.0),(X(-w*.1),.30-tilt*.3),(X(-w*.95),.47-tilt)],lid)
band(0,'ffd0a4','e8a886'); [bigeye(x,s,'ffffff','1f9be8','8fe8ff','5a3560',-.10) for x,s in ((1.28,-1),(2.72,1))]
HC_=['5b3d78','ff8a78','5b3d78','5b3d78']
for p in ([(.0,-.1),(.95,-.1),(.72,.40),(.40,.98),(.30,.45),(.10,.80)],[(1.25,-.1),(2.12,-.1),(2.02,.35),(1.86,.86),(1.70,.34),(1.45,.22)],[(2.5,-.1),(3.3,-.1),(3.25,.10),(3.02,.36),(2.9,.12)],[(3.42,-.1),(4.1,-.1),(4.1,.9),(3.80,.60),(3.62,1.02),(3.56,.4)]): fill(p,HC_.pop(0)); path(p,True); col(INK); c.set_line_width(.022); c.stroke()
for i,(sk,sh,a,b,l) in enumerate((('fff6e4','bfeee0','ff5a7a','ffc0a0','2fb8a4'),('ffeccc','8fd8d0','ff4a6a','ffb08a','14566e'),('fff0d0','8fb4e8','ffb01a','fff0a0','1b2f78'),('fff8ea','ffe7a0','3fd0ff','e8ffff','c88a1a'))): band(i+1,sk,sh); [bigeye(x,s,'ffffff',a,b,l,-.13-.03*i,.40) for x,s in ((1.32,-1),(2.68,1))]
sf.write_to_png(OUT.replace('faces','cut'))
