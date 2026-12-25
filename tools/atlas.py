#!/usr/bin/env python3
"""간판과 얼굴 그림 한 장: python tools/atlas.py (Pillow). 상호는 모두 지어낸 것이다. 자리는 game/signs.gd에 적는다."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os, math
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game'); W=2048; S=2
A=Image.new('RGBA',(W,W)); INK=(26,18,40,255); at={}
F=lambda n,s: ImageFont.truetype(f'{R}/fonts/{n}.ttf',s)
def hexc(s,a=255): return tuple(int(s[i:i+2],16) for i in (0,2,4))+(a,)
# --- 얼굴 (256칸): 0 주인공 보통 1 깜빡 2 외침 3 신남 / 4,5 사람 6,7 사람(눈웃음 어른) 8,9 어르신 10,11 아이
def face(k,kind):
    Z=1024; im=Image.new('RGBA',(Z,Z)); d=ImageDraw.Draw(im); P=lambda p:[(x*Z,y*Z) for x,y in p]
    def line(p,w,c=INK):
        q=P(p); d.line(q,fill=c,width=int(w*Z),joint='curve')
        for x,y in q: r=w*Z/2; d.ellipse([x-r,y-r,x+r,y+r],fill=c)
    def poly(p,c): d.polygon(P(p),fill=c)
    def ell(x,y,a,b,c): d.ellipse([(x-a)*Z,(y-b)*Z,(x+a)*Z,(y+b)*Z],fill=c)
    hero=kind=='hero'; shut=(k==1); iris={'hero':(46,150,214,255),'a':(110,70,50,255),'b':(70,60,70,255),'c':(90,70,60,255),'d':(70,120,90,255)}[kind]; brow={'hero':(70,44,40,255)}.get(kind,(60,46,50,255))
    for s in (-1,1):
        X=lambda q:.5+s*q
        if shut or kind=='c': line([(X(.11),.5),(X(.19),.475 if kind=='c' else .52),(X(.29),.505)],.02)
        elif k==3: line([(X(.1),.51),(X(.195),.445),(X(.3),.505)],.025)
        else:
            t=.375 if k!=2 else .35; b=.58 if k!=2 else .6
            if kind=='d': t-=.01; b+=.02
            poly([(X(.1),t+.05),(X(.15),t+.01),(X(.25),t),(X(.3),t+.04),(X(.3),b-.05),(X(.24),b),(X(.15),b),(X(.105),b-.04)],(255,255,255,255)); cx=X(.198); r=.066 if k!=2 else .05
            ell(cx,.485,r,r*1.42,INK); ell(cx,.49,r*.84,r*1.24,iris); ell(cx,.535,r*.62,r*.6,tuple(min(255,int(c*1.45)) for c in iris[:3])+(255,)); ell(cx,.475,r*.42,r*.62,INK); ell(cx+.022,.435,.021,.026,(255,255,255,255)); ell(cx-.026,.545,.011,.013,(255,255,255,255))
            line([(X(.085),t+.065),(X(.15),t+.004),(X(.25),t-.006),(X(.315),t+.045)],.024); line([(X(.15),b+.004),(X(.24),b+.002)],.008)
        y=.0 if k!=2 else -.03; line({'hero':[(X(.09),.325+y),(X(.2),.275+y),(X(.32),.3+y)],'c':[(X(.1),.37),(X(.2),.345),(X(.3),.375)]}.get(kind,[(X(.1),.31),(X(.2),.285),(X(.3),.305)]),.026 if hero else .016,brow)
        if kind in 'cd' or k==3: ell(X(.31),.62,.055,.028,(255,140,130,120))
    line([(.495,.615),(.508,.625)],.011)
    if kind=='c': line([(.3,.66),(.33,.7)],.007,(150,100,80,255)); line([(.7,.66),(.67,.7)],.007,(150,100,80,255))
    if k==2: poly([(.4,.7),(.6,.7),(.575,.85),(.5,.88),(.425,.85)],INK); poly([(.44,.83),(.5,.79),(.56,.83),(.5,.865)],(236,104,104,255)); poly([(.415,.71),(.585,.71),(.575,.74),(.425,.74)],(255,255,255,255))
    elif k==3 or kind=='d': poly([(.38,.69),(.5,.715),(.62,.69),(.585,.8),(.5,.835),(.415,.8)],INK); poly([(.396,.7),(.5,.724),(.604,.7),(.594,.74),(.5,.757),(.406,.74)],(255,255,255,255)); poly([(.45,.8),(.5,.78),(.55,.8),(.5,.822)],(236,104,104,255))
    else: line([(.42,.715),(.48,.735),(.55,.728),(.6,.7)],.014)
    return im.resize((256,256),Image.LANCZOS)
for i,(k,kind) in enumerate([(0,'hero'),(1,'hero'),(2,'hero'),(3,'hero'),(0,'a'),(1,'a'),(0,'b'),(1,'b'),(0,'c'),(1,'c'),(0,'d'),(1,'d')]): A.paste(face(k,kind),(i%8*256,i//8*256))
# --- 간판
def fit(d,t,f,w,h):
    s=int(h)
    while s>8:
        q=F(f,s); b=d.textbbox((0,0),t,font=q)
        if b[2]-b[0]<=w and b[3]-b[1]<=h: return q,b
        s-=2
    return q,b
def put(im,t,box,col,f='BlackHanSans',edge=None,glow=None):
    d=ImageDraw.Draw(im); x0,y0,x1,y1=box; q,b=fit(d,t,f,x1-x0,y1-y0); p=((x0+x1-b[0]-b[2])/2,(y0+y1-b[1]-b[3])/2)
    if glow:
        g=Image.new('RGBA',im.size); ImageDraw.Draw(g).text(p,t,font=q,fill=hexc(glow),stroke_width=10,stroke_fill=hexc(glow)); im.alpha_composite(g.filter(ImageFilter.GaussianBlur(14)))
    d.text(p,t,font=q,fill=hexc(col),stroke_width=5 if edge else 0,stroke_fill=hexc(edge) if edge else None)
def icon(im,k,c,r,col,ink='20162e'):
    d=ImageDraw.Draw(im); x,y=c; L=max(3,int(r*.12)); C=hexc(col); I=hexc(ink)
    if k=='bolt': d.polygon([(x-.1*r,y-r),(x+.6*r,y-r),(x+.15*r,y-.15*r),(x+.6*r,y-.15*r),(x-.35*r,y+r),(x-.05*r,y+.1*r),(x-.55*r,y+.1*r)],fill=C,outline=I,width=L)
    elif k=='mic': d.rounded_rectangle([x-.16*r,y-.1*r,x+.16*r,y+r],.1*r,fill=I); d.ellipse([x-.5*r,y-r,x+.5*r,y],fill=C,outline=I,width=L)
    elif k=='pad': d.rounded_rectangle([x-r,y-.55*r,x+r,y+.55*r],.4*r,fill=C,outline=I,width=L); d.rectangle([x-.65*r,y-.08*r,x-.25*r,y+.08*r],fill=I); d.rectangle([x-.53*r,y-.2*r,x-.37*r,y+.2*r],fill=I); [d.ellipse([x+q*r-.1*r,y+w*r-.1*r,x+q*r+.1*r,y+w*r+.1*r],fill=I) for q,w in ((.35,.1),(.6,-.1))]
    elif k=='leg': d.ellipse([x-.7*r,y-.9*r,x+.6*r,y+.4*r],fill=C,outline=I,width=L); d.line([(x+.3*r,y+.2*r),(x+.8*r,y+.8*r)],fill=hexc('fff4dc'),width=int(.24*r))
    elif k=='cat': d.polygon([(x-.7*r,y-r),(x-.2*r,y-.5*r),(x-.8*r,y-.2*r)],fill=C,outline=I); d.polygon([(x+.7*r,y-r),(x+.2*r,y-.5*r),(x+.8*r,y-.2*r)],fill=C,outline=I); d.ellipse([x-.85*r,y-.65*r,x+.85*r,y+.8*r],fill=C,outline=I,width=L); [d.ellipse([x+q*r-.1*r,y-.1*r,x+q*r+.1*r,y+.14*r],fill=I) for q in (-.35,.35)]
    elif k=='star': d.polygon([(x+math.sin(i*math.pi/5)*r*(1 if i%2==0 else .45),y-math.cos(i*math.pi/5)*r*(1 if i%2==0 else .45)) for i in range(10)],fill=C,outline=I,width=L)
    elif k=='bun': d.pieslice([x-r,y-.8*r,x+r,y+1.2*r],180,360,fill=C,outline=I,width=L); d.rectangle([x-r,y+.15*r,x+r,y+.4*r],fill=I)
    elif k=='ice': d.polygon([(x-.4*r,y),(x+.4*r,y),(x,y+r)],fill=hexc('e8b46a'),outline=I); d.ellipse([x-.55*r,y-r,x+.55*r,y+.15*r],fill=C,outline=I,width=L)
X=Y=0
class Pack: x,y,h=0,512,0
def add(name,im,w,h):
    if Pack.x+w>W: Pack.x=0; Pack.y+=Pack.h+4; Pack.h=0
    assert Pack.y+h<=W,name; A.paste(im.resize((w,h),Image.LANCZOS),(Pack.x,Pack.y)); at[name]=(Pack.x,Pack.y,w,h); Pack.x+=w+4; Pack.h=max(Pack.h,h)
def sign(name,t,bg,col,ic=None,ick='ffd84a',edge=None,glow=None,sub=None,w=400,h=96,f='BlackHanSans',border=None):
    im=Image.new('RGBA',(w*S,h*S),hexc(bg)); d=ImageDraw.Draw(im)
    if border: d.rounded_rectangle([10,10,w*S-11,h*S-11],18,outline=hexc(border),width=8)
    x=20*S if not ic else h*S*.98
    if ic: icon(im,ic,(h*S*.52,h*S*.5),h*S*.34,ick)
    put(im,t,(x,h*S*(.14 if not sub else .1),w*S-18*S,h*S*(.86 if not sub else .64)),col,f,edge,glow)
    if sub: put(im,sub,(x,h*S*.68,w*S-18*S,h*S*.92),col)
    add(name,im,w,h)
B=[('conv','번개편의점','1fa87a','ffffff','bolt','ffe14a',None,None,'24시간 열려 있어요'),('pc','달려라 PC방','2a1f6a','7ff4ff','pad','ff5fa8',None,'2f7fff',None),('sing','목청 노래방','5a1a5e','ffd0f4','mic','ffe14a',None,'ff3fb0',None),('chick','바삭치킨','e8472e','fff2c8','leg','ffb23f',None,None,None),('mandu','왕왕만두','f5efe0','d23a2e','bun','ffffff',None,None,None),('toy','별별문방구','3f7fe8','ffffff','star','ffe14a',None,None,None),('tteok','한입떡볶이','ff5a3a','ffffff',None,'',None,None,'어묵 국물 공짜'),('wash','폰나라 휴대폰','ffe14a','d2342e',None,'',None,None,None),('hair','반짝미용실','ffc4dc','8a2f6a','star','ffffff',None,None,None),('land','만화 대여점','f2e24a','2b5a34',None,'',None,None,'1박 2일 삼백 원'),('ping','비디오 천국','2443a8','ffe14a',None,'',None,None,None),('cat','스티커사진관','ff8ac0','ffffff','star','ffe14a','a82a6a',None,None),('ice','소리샘 레코드','3a2c4e','8ff0ff','mic','ffa8c8',None,None,None),('kwon','번개태권도','f8f8f4','2443a8','bolt','e8472e',None,None,None),('beer','우주호프','241a4a','ffcf4a','star','7ff4ff',None,'c8782a',None),('pork','불꽃삼겹살','2a1414','ff8a4a',None,'',None,'ff3f1f','2인분부터'),('game','동전오락실','141430','8affb0','pad','ff5fa8',None,'2fdf7f',None),('flower','골목꽃집','e4f4d8','4a7a3a',None,'',None,None,None),('book','만화책방','ffd84a','3a2448',None,'',None,None,None),('nood','후루룩국수','8a3a24','ffe8b8','bun','ffe8b8',None,None,None)]
for n,t,bg,c,ic,ick,e,g,sub in B: sign(n,t,bg,c,ic,ick or 'ffffff',e,g,sub)
def tall(name,t,bg,col,glow=None,border=None):
    w,h=84,300; im=Image.new('RGBA',(w*S,h*S),hexc(bg)); d=ImageDraw.Draw(im)
    if border: d.rounded_rectangle([8,8,w*S-9,h*S-9],16,outline=hexc(border),width=8)
    n=len(t); u=(h-24)/n
    for i,ch in enumerate(t): put(im,ch,(12*S,(12+u*i+3)*S,(w-12)*S,(12+u*(i+1)-3)*S),col,glow=glow)
    add(name,im,w,h)
for q in [('t_pc','PC방','1c1450','7ff4ff','2f7fff','7ff4ff'),('t_sing','노래방','4a1450','ffb8ec','ff3fb0','ff7fd0'),('t_chick','치킨','c8321e','fff2c8',None,None),('t_go','고시원','f2ecd8','2b4a8a',None,None),('t_kwon','태권도','2443a8','ffffff',None,None),('t_beer','호프','141030','ffcf4a','c8782a','ffcf4a'),('t_cafe','비디오','2443a8','ffe8c8',None,None),('t_game','오락실','0c1a28','8affb0','2fdf7f','8affb0'),('t_nail','문방구','ff9ac4','ffffff',None,None),('t_moon','레코드','14204a','ffe89a','c8a02a','ffe89a')]: tall(*q)
def misc():
    im=Image.new('RGBA',(520*S,130*S),hexc('1f3f8f')); d=ImageDraw.Draw(im); d.ellipse([20*S,25*S,100*S,105*S],fill=hexc('ffffff')); d.ellipse([28*S,33*S,92*S,97*S],fill=hexc('2fb870')); put(im,'2',(40*S,42*S,80*S,88*S),'ffffff'); put(im,'번개역',(120*S,18*S,500*S,82*S),'ffffff'); put(im,'Beongae  다음 역은 구름동',(120*S,88*S,500*S,114*S),'c8d8ff'); add('station',im,520,130)
    # 접는 전화기와 콩알 MP3 광고 (지어낸 상표)
    im=Image.new('RGBA',(300*S,300*S),hexc('8fd0f0')); d=ImageDraw.Draw(im); [d.ellipse([-120+i*150,330-40*(i%2),90+i*150,520],fill=hexc('ffffff')) for i in range(6)]
    d.rounded_rectangle([215,60,385,235],26,fill=hexc('f4f0f8'),outline=INK,width=7); d.rounded_rectangle([237,84,363,196],8,fill=hexc('9ad8b0'),outline=INK,width=5); put(im,'문자왔숑',(243,118,357,164),'2a4a3a')
    d.rounded_rectangle([215,240,385,420],26,fill=hexc('e4dcf0'),outline=INK,width=7); [d.rounded_rectangle([240+c*44,272+r*34,272+c*44,296+r*34],8,fill=hexc('ff7a4a' if r==0 and c==1 else 'ffffff'),outline=INK,width=3) for r in range(4) for c in range(3)]
    put(im,'접으면 찰칵! 조개폰',(16*S,216*S,284*S,270*S),'ffffff',edge='23486e'); add('ad1',im,300,300)
    im=Image.new('RGBA',(300*S,300*S),hexc('ff9a4a')); d=ImageDraw.Draw(im); [d.pieslice([-200,-250,800,750],a,a+15,fill=hexc('ffb86a')) for a in range(0,360,30)]
    d.rounded_rectangle([180,130,420,330],44,fill=hexc('ff5fa0'),outline=INK,width=8); d.rounded_rectangle([210,160,330,250],10,fill=hexc('9affb0'),outline=INK,width=5); put(im,'♪',(230,166,310,244),'2a4a3a') if False else d.polygon([(255,180),(255,236),(305,208)],fill=hexc('2a4a3a')); d.ellipse([345,175,405,235],fill=hexc('ffffff'),outline=INK,width=5); d.arc([90,40,300,300],120,300,fill=INK,width=7)
    put(im,'노래 백 곡이 쏙!',(20*S,178*S,280*S,216*S),'ffffff',edge='8a2f1f'); put(im,'콩알 MP3',(40*S,222*S,260*S,276*S),'ffe14a',edge='8a2f1f'); add('ad2',im,300,300)
    im=Image.new('RGBA',(150*S,260*S),hexc('e8413a')); d=ImageDraw.Draw(im); d.rounded_rectangle([16,16,284,330],14,fill=hexc('fdf6e0'))
    for r in range(3):
        for c in range(4): q=['4ac0e8','ffd84a','7fd86a','ff8a4a','c87fe0'][(r*3+c)%5]; d.rounded_rectangle([32+c*62,34+r*96,76+c*62,108+r*96],10,fill=hexc(q),outline=INK,width=4)
    d.rectangle([24,346,276,366],fill=hexc('3a2030')); d.rounded_rectangle([40,420,260,490],10,fill=hexc('2a1822')); put(im,'시원한 음료',(30,372,270,414),'ffffff'); add('vend',im,150,260)
    im=Image.new('RGBA',(620*S,70*S),hexc('fdfdf6')); d=ImageDraw.Draw(im); d.rectangle([0,0,1239,14],fill=hexc('2f7fe8')); d.rectangle([0,126,1239,139],fill=hexc('2f7fe8')); put(im,'방학 맞이 번개동 보드 큰 잔치! 놀러 와',(30,24,1210,116),'d2342e'); add('banner',im,620,70)
    im=Image.new('RGBA',(200*S,90*S),hexc('ffd21f')); put(im,'어린이 보호구역',(16,20,384,96),'c8281e'); put(im,'천천히 30',(60,104,340,164),'2a1a20'); add('slow',im,200,90)
    im=Image.new('RGBA',(200*S,120*S),hexc('eef4f8')); d=ImageDraw.Draw(im); d.rectangle([0,0,399,60],fill=hexc('2f8f5a')); put(im,'번개동 정류장',(16,8,384,54),'ffffff'); put(im,'7번 12번 달밤버스',(16,84,384,130),'2a3a5a'); put(im,'곧 도착',(110,150,290,216),'e8472e'); add('bus',im,200,120)
    im=Image.new('RGBA',(256*S,120*S),hexc('ff9a2a')); d=ImageDraw.Draw(im)
    for i in range(-3,12): d.polygon([(i*64,239),(i*64+32,239),(i*64+152,0),(i*64+120,0)],fill=hexc('2a2030'))
    d.rounded_rectangle([70,56,442,184],12,fill=hexc('fff6dc')); put(im,'공사 중',(100,66,412,174),'d2342e'); add('work',im,256,120)
misc()
A=A.crop((0,0,2048,1536)); A.save(f'{R}/art/atlas.png'); print('아래쪽',Pack.y+Pack.h)
open(f'{R}/signs.gd','w').write('extends RefCounted\n# 자동 생성: python tools/atlas.py\nconst AT={'+',\n '.join(f'"{k}":[{v[0]},{v[1]},{v[2]},{v[3]}]' for k,v in at.items())+'}\n')
