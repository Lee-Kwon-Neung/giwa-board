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
BIG=[False]   # 눈매만 크게 그린다
def warp(x,y):
    """앞에서 본 자리를 둥근 얼굴 위에서 돌린다. 가로로는 너무 홀쭉해지지 않게 조금 덜 돌린다."""
    if BIG[0]: x=.5+(x-.5)*1.10; y=.495+(y-.495)*1.24
    a,b=[math.radians(q) for q in W]; h=(x-.5)*2; v=(.5-y)*2; d=.76-.24*h*h-.12*v*v
    h2=h*math.cos(a*.82)-d*math.sin(a); d2=d*math.cos(a)+h*math.sin(a); v2=v*math.cos(b*.9)-d2*math.sin(b)*.62
    return .5+h2*.5,.5-v2*.5
P0,B0,O0,F0=path,brush,oval,fill
def path(p,close=False): P0([warp(*q) for q in p],close)
def fill(p,h,a=1.): path(p,True); col(h,a); c.fill()
def brush(p,w,h=INK): B0([warp(*q) for q in p],w*(1. if W[0]<60 else .9),h)
def oval(x,y,a,b,h,al=1.):
    x1,y1=warp(x,y); x0,_=warp(x-a,y); x2,_=warp(x+a,y); O0(x1,y1,max(a*.50,(x2-x0)*.5),b,h,al)
HAIR='1c2350'
def eye(s,t,b,kind,slant=0.):
    """굵고 각진 눈매: 안쪽은 낮고 바깥은 살짝 치켜 올라간다"""
    X=lambda q:.5+s*q; sl=slant
    top=[(X(.072),t+.092+sl),(X(.112),t+.030+sl*.6),(X(.205),t-.010-sl*.3),(X(.300),t+.012-sl*.9),(X(.338),t+.052-sl)]
    fill([(X(.080),t+.090+sl),(X(.118),t+.030+sl*.6),(X(.205),t-.004-sl*.3),(X(.298),t+.018-sl*.9),(X(.322),t+.060-sl),(X(.300),b-.055),(X(.240),b),(X(.155),b+.004),(X(.098),b-.050)],'ffffff')
    if kind!='wide': fill([(X(.084),t+.084+sl),(X(.120),t+.032+sl*.6),(X(.205),t-.002-sl*.3),(X(.298),t+.018-sl*.9),(X(.318),t+.074-sl),(X(.215),t+.046-sl*.4),(X(.130),t+.076+sl*.6)],'b4c0ea')
    brush(top,.080); fill([(X(.300),t+.002-sl*.9),(X(.352),t+.012-sl),(X(.338),t+.078-sl),(X(.318),t+.050-sl)],INK); brush([(X(.150),b+.010),(X(.200),b+.016),(X(.262),b+.002)],.018)
def eyes_(k,view):
    BIG[0]=True
    for s in (-1,1):
        if s<0 and view==2: continue
        X=lambda q:.5+s*q
        if k in (0,2,4,5,7,8,9,10):
            t,b,sl={0:(.372,.612,.006),2:(.350,.618,.012),4:(.405,.602,.028),5:(.318,.640,-.004),7:(.394 if s>0 else .368,.608,.012),8:(.408,.604,.030),9:(.330,.628,-.004),10:(.368,.614,-.020)}[k]; eye(s,t,b,'wide' if k in (5,9,10) else '',sl)
        elif k==1: brush([(X(.075),.520),(X(.15),.556),(X(.24),.552),(X(.33),.505)],.050)
        elif k==3: brush([(X(.070),.555),(X(.13),.470),(X(.205),.440),(X(.28),.462),(X(.338),.545)],.060)
        elif k==6: brush([(X(.32),.42),(X(.2),.48),(X(.09),.510)],.048); brush([(X(.32),.590),(X(.2),.535),(X(.09),.510)],.048)
        # 굵은 눈썹: 바깥으로 갈수록 뾰족하다
        B={0:(.052,.340,.190,.285,.350,.275),1:(.055,.350,.190,.305,.345,.310),2:(.045,.335,.180,.255,.350,.200),3:(.065,.300,.195,.235,.345,.262),4:(.038,.400,.175,.320,.350,.235),5:(.075,.225,.200,.165,.345,.205),6:(.060,.325,.190,.330,.335,.385),7:(.052,.350 if s>0 else .275,.190,.300 if s>0 else .190,.350,.310 if s>0 else .215),8:(.038,.398,.175,.330,.350,.262),9:(.070,.225,.200,.170,.345,.212),10:(.062,.262,.190,.290,.335,.352)}[k]
        a,ay,m,my,o,oy=B; fill([(X(a-.012),ay-.018),(X(a+.004),ay+.034),(X(m),my+.034),(X(o),oy+.004),(X(m-.010),my-.034)],HAIR)
        if k in (3,9): [brush([(X(.27+d),.650),(X(.252+d),.690)],.013,'ff7d6a') for d in (0,.032,.064)]
    BIG[0]=False
    # 볼에 붙인 반창고: 늘 어딘가 다쳐 온다
    X=lambda q:.5+q; c.save(); fill([(X(.215),.690),(X(.355),.655),(X(.370),.715),(X(.230),.750)],INK); fill([(X(.224),.696),(X(.350),.664),(X(.361),.709),(X(.235),.742)],'fff1d8'); fill([(X(.268),.684),(X(.308),.674),(X(.318),.720),(X(.278),.731)],'f0c9a0'); c.restore()
    if view in (0,3,4): brush([(.492,.660),(.506,.676),(.524,.668)],.016,'8a4436')
    elif view==1: brush([(.500,.590),(.476,.655),(.522,.674)],.018,'8a4436')
    if k==6: fill([(.12,.36),(.095,.43),(.12,.47),(.145,.43)],'8fe4ff')
    if k==10:
        for s in (-1,1): fill([(.5+s*.27,.628),(.5+s*.29,.665),(.5+s*.27,.71),(.5+s*.25,.665)],'9fe8ff')
def opened(w,h,y,teeth=True,tongue=True):
    fill([(.5-w,y+.005),(.5-w*.5,y-.008),(.5,y+.006),(.5+w*.5,y-.008),(.5+w,y+.005),(.5+w*.78,y+h*.68),(.5,y+h),(.5-w*.78,y+h*.68)],INK)
    if teeth: fill([(.5-w*.88,y+.012),(.5,y+.016),(.5+w*.88,y+.012),(.5+w*.8,y+.045),(.5,y+.05),(.5-w*.8,y+.045)],'ffffff')
    if teeth and w>.1: fill([(.5+w*.42,y+.040),(.5+w*.78,y+.032),(.5+w*.62,y+.088)],'ffffff'); fill([(.5-w*.42,y+.040),(.5-w*.78,y+.032),(.5-w*.62,y+.088)],'ffffff')
    if tongue: fill([(.5-w*.55,y+h*.78),(.5-w*.2,y+h*.56),(.5+w*.2,y+h*.56),(.5+w*.55,y+h*.78),(.5,y+h*.93)],'f0607a')
def mouth_(k):
    if k==0: brush([(.400,.770),(.460,.792),(.545,.785),(.628,.735)],.030); fill([(.560,.782),(.592,.766),(.584,.812)],INK); fill([(.565,.782),(.588,.771),(.582,.803)],'ffffff')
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
            BIG[0]=True; iris(.5+s*(.200 if m else .202),.480 if m else .498,.056 if m else .094,'ff9d1a','ffe678','a8400c'); BIG[0]=False
    for k in range(10): n=v*10+k; area(n%12*170,2288+n//12*96,170,96,MO[v][0],MO[v][1],MO[v][0]+.68,MO[v][1]+.33); mouth_(k)
W[:]=(0,0)
sf.write_to_png(OUT.replace('faces.png','hero.png')); sf,c=pals_sf,pals_c
path,brush,oval,fill=P0,B0,O0,F0
# --- 파트너: 0 보통 1 눈웃음 2 화남 3 놀람, 눈동자는 16~19번 칸
def pal(k,e,D_,w,h,gap,y0,mw,my):
    """호랑이 얼굴. 0단계는 크고 동그란 눈, 다음부터는 치켜뜬 눈"""
    baby=k==0
    for s in (-1,1):
        X=lambda q:.5+s*q
        # 눈 위의 흰 점: 호랑이 눈썹
        if e!=2: oval(X(gap*.92),y0-h*(1.42 if baby else 1.62)-(.03 if e==3 else 0),.058,.036,'fff6e4')
        if e==1: brush([(X(gap-w*1.05),y0+h*.30),(X(gap-w*.45),y0-h*.55),(X(gap+w*.35),y0-h*.62),(X(gap+w*1.15),y0+h*.18)],.062)
        elif e==4:
            fill([(X(gap-w),y0-h*.55),(X(gap),y0-h*.30),(X(gap+w),y0+h*.05),(X(gap+w*.7),y0+h*.85),(X(gap-w*.3),y0+h),(X(gap-w),y0+h*.5)],'ffffff'); brush([(X(gap-w*1.1),y0-h*.72),(X(gap),y0-h*.40),(X(gap+w*1.2),y0+h*.06)],.056); fill([(X(gap+w*.45),y0+h*.95),(X(gap+w*.75),y0+h*1.40),(X(gap+w*.45),y0+h*1.75),(X(gap+w*.15),y0+h*1.40)],'8fe4ff')
        else:
            q=(-.06 if baby else .22)+(.46 if e==2 else 0)-(.12 if e==3 else 0); H=h*(1.14 if e==3 else 1.)
            top=[(X(gap-w*1.02),y0-H*(.42-q)),(X(gap-w*.45),y0-H*(.92-q*.7)),(X(gap+w*.35),y0-H*1.0),(X(gap+w*1.08),y0-H*(.55+q*.35))]
            fill(top+[(X(gap+w*.95),y0+H*.42),(X(gap+w*.30),y0+H*.98),(X(gap-w*.45),y0+H*.92),(X(gap-w*.98),y0+H*.35)],'ffffff')
            fill(top+[(X(gap+w*.9),y0-H*.38),(X(gap),y0-H*.66+H*q*.2),(X(gap-w*.9),y0-H*(.22-q*.6))],'b4c0ea')
            brush([(X(gap-w*1.12),y0-H*(.34-q))]+top[1:3]+[(X(gap+w*1.22),y0-H*((.50 if baby else .72)+q*.4))],.056 if baby else .066); brush([(X(gap-w*.35),y0+H*1.02),(X(gap+w*.2),y0+H*1.06),(X(gap+w*.65),y0+H*.86)],.020)
            if e==2: brush([(X(.055),y0-H*.95),(X(.030),y0-H*1.35)],.022,D_)
        if baby and e in (0,1,3): oval(X(gap+w*1.15),y0+h*1.28,.050,.030,'ff9ab0',.75)
        # 수염 점
        [oval(X(.095+a),my+.012+q*.026,.0085,.0085,D_) for a,q in ((.0,0),(.034,-.6),(.030,.8))]
    y=my+.020
    if e in (1,3):
        fill([(.5-mw,y-.004),(.5-mw*.5,y+.020),(.5,y),(.5+mw*.5,y+.020),(.5+mw,y-.004),(.5+mw*.72,y+.105),(.5,y+.140),(.5-mw*.72,y+.105)],INK); fill([(.5-mw*.5,y+.095),(.5,y+.066),(.5+mw*.5,y+.095),(.5,y+.126)],'ff6a7a')
        for s in (-1,1): fill([(.5+s*mw*.40,y+.018),(.5+s*mw*.78,y+.008),(.5+s*mw*.60,y+.066)],'ffffff')
    elif e==2:
        fill([(.5-mw*1.15,y-.002),(.5,y+.004),(.5+mw*1.15,y-.002),(.5+mw*1.02,y+.092),(.5,y+.104),(.5-mw*1.02,y+.092)],INK); fill([(.5-mw*1.0,y+.012),(.5,y+.018),(.5+mw*1.0,y+.012),(.5+mw*.90,y+.078),(.5,y+.088),(.5-mw*.90,y+.078)],'ffffff'); brush([(.5-mw*1.0,y+.046),(.5,y+.054),(.5+mw*1.0,y+.046)],.014); [brush([(.5+x*mw,y+.012),(.5+x*mw,y+.084)],.012) for x in (-.6,-.2,.2,.6)]
        for s in (-1,1): fill([(.5+s*mw*.66,y+.012),(.5+s*mw*.98,y+.010),(.5+s*mw*.82,y+.070)],'ffffff'); brush([(.5+s*mw*.66,y+.014),(.5+s*mw*.82,y+.072),(.5+s*mw*.96,y+.014)],.010)
    elif e==4: brush([(.5-mw*.8,y+.050),(.5-mw*.4,y+.012),(.5,y+.036),(.5+mw*.4,y+.012),(.5+mw*.8,y+.050)],.026)
    else:
        brush([(.5-mw,y+.004),(.5-mw*.48,y+.040),(.5,y+.006),(.5+mw*.48,y+.040),(.5+mw,y+.004)],.030); brush([(.5,y-.022),(.5,y+.010)],.018)
        for s in ((1,) if baby else (-1,1)): fill([(.5+s*mw*.34,y+.034),(.5+s*mw*.72,y+.030),(.5+s*mw*.54,y+.082)],INK); fill([(.5+s*mw*.40,y+.036),(.5+s*mw*.67,y+.034),(.5+s*mw*.54,y+.070)],'ffffff')
P=[('1c2350',.124,.160,.212,.455,.120,.705),('1c2350',.134,.116,.212,.440,.135,.715),('1c2350',.130,.110,.212,.430,.170,.715),('1c2350',.134,.114,.212,.440,.135,.715)]
for k,(D_,w,h,gap,y0,mw,my) in enumerate(P):
    for e in range(4): cell(k*4+e,True); pal(k,e,D_,w,h,gap,y0,mw,my)
    cell(20+k,True); pal(k,4,D_,w,h,gap,y0,mw,my)
    cell(16+k,True); [iris(.5+s*gap,y0+.012,w*(.86 if k==0 else .62),['ffa51f','ffb01a','ffb01a','2fc8ff'][k],['ffe98a','fff0a0','fff0a0','d8fbff'][k],['a8400c','a84a10','a83a10','123a9a'][k],h/w*(1.0 if k==0 else 1.12)) for s in (-1,1)]
sf.write_to_png(OUT); print('ok')
# --- 컷인 그림: 주인공 눈매와 파트너 넷의 눈매를 크게 (game/art/cut.png 1024x1280, 256줄 다섯, 뒤의 셋은 힘센 갈래의 주황빛)
sf=cr.ImageSurface(cr.FORMAT_ARGB32,1024,1280); c=cr.Context(sf); c.set_line_cap(cr.LINE_CAP_ROUND); c.set_line_join(cr.LINE_JOIN_ROUND)
def band(i,skin,shade):
    c.identity_matrix(); c.reset_clip(); c.rectangle(0,i*256,1024,256); c.clip(); c.translate(0,i*256); c.scale(256,256); c.rectangle(0,0,4,1); col(skin); c.fill(); fill([(-.1,-.1),(4.1,-.1),(4.1,.20),(3.2,.30),(2.6,.20),(2.0,.34),(1.4,.20),(.8,.30),(-.1,.18)],shade)
def bigeye(x,s,white,a,b,lid,tilt,w=.42,h=.30,look=0.):
    X=lambda q:x+s*q
    fill([(X(-w*.92),.56-tilt*.4),(X(-w*.5),.42-tilt*.2),(X(w*.2),.36+tilt*.2),(X(w*.9),.44+tilt*.5),(X(w*.78),.70),(X(w*.2),.56+h),(X(-w*.5),.54+h*.9)],white)
    c.save(); path([(X(-w*.92),.56-tilt*.4),(X(-w*.5),.42-tilt*.2),(X(w*.2),.36+tilt*.2),(X(w*.9),.44+tilt*.5),(X(w*.78),.70),(X(w*.2),.56+h),(X(-w*.5),.54+h*.9)],True); c.clip(); iris(x+look,.60,.20,a,b,INK,1.25); fill([(x-w,.2),(x+w,.2),(x+w,.50),(x,.46),(x-w,.52)],INK,.28); c.restore()
    brush([(X(-w*1.05),.60-tilt*.5),(X(-w*.5),.41-tilt*.2),(X(w*.2),.345+tilt*.2),(X(w*1.08),.45+tilt*.6)],.105); brush([(X(-w*.45),.57+h*.92),(X(w*.1),.58+h),(X(w*.6),.80)],.035)
    fill([(X(-w*1.05),.38-tilt),(X(-w*.2),.20-tilt*.3),(X(w*1.15),.10+tilt*1.1),(X(w*1.0),.19+tilt*1.0),(X(-w*.1),.30-tilt*.3),(X(-w*.95),.47-tilt)],lid)
band(0,'f6bd8e','d9926a'); [bigeye(x,s,'ffffff','ff9d1a','ffe678','1c2350',-.15) for x,s in ((1.28,-1),(2.72,1))]
HC_=['1c2350','ffd23f','1c2350','1c2350']
for p in ([(.0,-.1),(.95,-.1),(.72,.40),(.40,.98),(.30,.45),(.10,.80)],[(1.25,-.1),(2.12,-.1),(2.02,.35),(1.86,.86),(1.70,.34),(1.45,.22)],[(2.5,-.1),(3.3,-.1),(3.25,.10),(3.02,.36),(2.9,.12)],[(3.42,-.1),(4.1,-.1),(4.1,.9),(3.80,.60),(3.62,1.02),(3.56,.4)]): fill(p,HC_.pop(0)); path(p,True); col(INK); c.set_line_width(.022); c.stroke()
for i,(sk,sh,a,b,l) in enumerate((('5ec4f8','2f8fd8','ffa51f','ffe98a','1c2350'),('3fa8f4','1f6fc0','ffb01a','fff0a0','1c2350'),('3f78e8','1f48a8','ffb01a','fff0a0','1c2350'),('f4f7ff','c8d4f0','2fc8ff','d8fbff','1c2350'))): band(i+1,sk,sh); [fill(q,'1c2350') for q in ([(-.1,.10),(.42,.20),(.66,.30),(.40,.31),(-.1,.27)],[(-.1,.50),(.40,.56),(.60,.62),(.38,.68),(-.1,.68)],[(4.1,.10),(3.58,.20),(3.34,.30),(3.60,.31),(4.1,.27)],[(4.1,.50),(3.60,.56),(3.40,.62),(3.62,.68),(4.1,.68)],[(1.93,-.1),(2.07,-.1),(2.03,.42),(1.97,.42)])]; [bigeye(x,s,'ffffff',a,b,l,-.13-.03*i,.40) for x,s in ((1.32,-1),(2.68,1))]
sf.write_to_png(OUT.replace('faces','cut'))
# 푸른 털만 주황으로 바꾼 세 줄을 덧붙인다 (cel.gdshader의 hue와 같은 셈)
import numpy as np
from PIL import Image
A=np.asarray(Image.open(OUT.replace('faces','cut')).convert('RGB')).astype(np.float32)/255.; L=np.where(A<.04045,A/12.92,((A+.055)/1.055)**2.4); L=L[512:1280]; t=np.clip((L[...,2]-L[...,0]-.06)/.14,0,1); t=(t*t*(3-2*t))[...,None]
M=L*(1-t)+np.stack([L[...,2],L[...,1]*.6,L[...,0]],-1)*t; M=np.where(M<.0031308,M*12.92,1.055*np.maximum(M,1e-6)**(1/2.4)-.055)
Image.fromarray((np.concatenate([A,M])*255+.5).astype(np.uint8)).save(OUT.replace('faces','cut'))
