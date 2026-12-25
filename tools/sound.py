#!/usr/bin/env python3
"""음악, 효과음, 목소리 굽기: python tools/sound.py
필요한 것: numpy, scipy, soundfile, fluidsynth, ffmpeg. 악기는 MuseScore_General_Full.sf3(MIT, 데비안 musescore-general-soundfont).
멜로디는 이 게임을 위해 새로 썼고, 효과음은 모두 계산으로 만든 소리다."""
import sys, numpy as np, os, struct, subprocess, tempfile, soundfile as sf, random
from scipy.signal import butter, sosfilt, fftconvolve
R=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','sound'); SF=os.environ.get('SF2','/usr/share/sounds/sf3/MuseScore_General_Full.sf3')
rng=np.random.default_rng(7); T=lambda s: np.arange(int(R*s))/R
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=R,output='sos'),x)
def lp(x,a): return sosfilt(butter(2,a,fs=R,output='sos'),x)
def noise(s): return rng.standard_normal(int(R*s))
def save(n,x,v=.8): x=np.asarray(x,float); x=x/max(1e-9,abs(x).max())*v; k=min(len(x)//2,60); x[-k:]*=np.linspace(1,0,k); sf.write(f'{OUT}/{n}.wav',x.astype(np.float32),R,subtype='PCM_16')
def loop(x,k=4000): f=np.linspace(0,1,k); y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(f)+x[-k:]*np.sqrt(1-f); return y
def sweep(a,b,s): t=T(s); return np.sin(2*np.pi*np.cumsum(a*(b/a)**(t/s))/R)
def fx():
    t=T(1.3); r=lp(noise(1.3),900)*(.7+.3*np.sin(2*np.pi*23*t))+bp(noise(1.3),1500,3200)*.25; n=loop(r); x=n/abs(n).max()*.8; sf.write(f'{OUT}/roll.wav',x.astype(np.float32),R,subtype='PCM_16')
    t=T(1.1); r=bp(noise(1.1),2200,6500)+.5*sum(np.sin(2*np.pi*f*t+9*lp(noise(1.1),30)) for f in (1870,2790,4130))*(.6+.4*np.sin(2*np.pi*17*t)); n=loop(r); sf.write(f'{OUT}/grind.wav',(n/abs(n).max()*.7).astype(np.float32),R,subtype='PCM_16')
    r=loop(bp(noise(2.4),250,1100)); sf.write(f'{OUT}/wind.wav',(r/abs(r).max()*.8).astype(np.float32),R,subtype='PCM_16')
    t=T(.22); save('jump',np.exp(-t*60)*bp(noise(.22),500,3000)*1.6+np.exp(-t*22)*sweep(190,420,.22)*.7)
    t=T(.35); save('land',np.exp(-t*20)*sweep(170,55,.35)+np.exp(-t*45)*lp(noise(.35),1800)*.9)
    t=T(.5); save('twice',np.sin(np.pi*np.minimum(t/.5,1))**.6*bp(noise(.5),700,3600)*np.exp(-t*5)+.5*np.exp(-t*7)*(sweep(420,1500,.5)+.5*sweep(630,2250,.5)))
    t=T(.3); save('flip',np.sin(np.pi*t/.3)**2*bp(noise(.3),1200,5200)*(.5+.5*np.sin(2*np.pi*15*t)**2),.6)
    t=T(.9); save('boost',np.exp(-t*4)*(lp(noise(.9),1500)*1.3+sweep(90,320,.9))+.4*np.exp(-t*3)*bp(noise(.9),2000,6000))
    t=T(1.); save('pad',np.exp(-t*4)*sweep(110,880,1.)*.8+np.exp(-t*9)*lp(noise(1.),2400)+.4*np.exp(-t*5)*np.sin(2*np.pi*1318*t))
    t=T(.9); save('wisp',sum(a*np.exp(-t*d)*np.sin(2*np.pi*f*t) for f,a,d in ((1174.7,1,6),(2349.3,.5,9),(3520,.25,13),(1760,.6,7))),.6)
    t=T(.3); save('rail',np.exp(-t*24)*sum(np.sin(2*np.pi*f*t) for f in (1240,2210,3370))+np.exp(-t*50)*noise(.3))
    t=T(.25); save('no',np.exp(-t*12)*np.sign(np.sin(2*np.pi*150*t))*.5,.35)
    t=T(.2); save('push',np.exp(-t*30)*bp(noise(.2),300,1600)+np.exp(-t*40)*sweep(140,70,.2)*.8,.7)
    t=T(.32); z=np.sign(np.sin(2*np.pi*np.cumsum(1400*np.exp(-t*9)+160+500*lp(noise(.32),90))/R)); save('zap',np.exp(-t*12)*(z*.5+bp(noise(.32),2500,9000)*.8),.7)
    t=T(1.1); save('thunder',np.exp(-t*4.5)*lp(noise(1.1),420)*3+np.exp(-t*22)*noise(1.1)*1.1+np.exp(-t*6)*sweep(120,38,1.1))
    t=T(.55); save('bam',np.tanh(3*(np.exp(-t*13)*sweep(230,45,.55)*1.3+np.exp(-t*38)*noise(.55)+np.exp(-t*18)*bp(noise(.55),600,2400)*.6)),.95)
    t=T(1.7); a=sum(np.sin(2*np.pi*np.cumsum(f*2**(np.minimum(t/.95,1)*1.0))/R)*(.5+.5*np.sin(2*np.pi*(6+10*t)*t)) for f in (220,277.2,329.6)); b=(t>.95)*np.exp(-np.maximum(t-.95,0)*4)*(sum(np.sin(2*np.pi*f*t) for f in (880,1108.7,1318.5,1760))+lp(noise(1.7),900)*3); save('evolve',a*(t<.98)*np.minimum(t*3,1)*.5+b*.7)
    t=T(.8); save('ready',sum((t>d)*np.exp(-np.maximum(t-d,0)*7)*np.sin(2*np.pi*f*t) for d,f in ((0,880),(.1,1108.7),(.2,1318.5),(.3,1760))),.6)
    t=T(1.3); save('roar',np.tanh(4*np.sin(np.pi*np.minimum(t/1.3,1))**.5*(np.sin(2*np.pi*np.cumsum(95-30*t+14*np.sin(2*np.pi*27*t))/R)+lp(noise(1.3),500))),.8)
    t=T(.4); save('hurt',np.exp(-t*9)*np.sign(sweep(520,120,.4))*.5+np.exp(-t*25)*noise(.4)*.7,.6)
    voices(); more(); board()
def board():
    """판 뒤를 차는 딱, 바퀴 넷이 닿는 타닥, 판이 발에 붙는 탁"""
    boom=lambda d,a,b,k: np.exp(-T(d)*k)*sweep(a,b,d); crack=lambda d,k: np.exp(-T(d)*k)*noise(d); bell=lambda f,d,k: np.exp(-T(d)*k)*sum(a*np.sin(2*np.pi*f*m*T(d)) for m,a in ((1,1),(2,.4),(3.01,.2),(5.4,.08)))
    save('snap',verb(seq((0,bp(crack(.10,70),1200,5200),1.9),(0,boom(.12,320,150,40),.9),(.004,bell(980,.2,40),.25)),.35,.10),.85)
    save('tadak',verb(seq((0,lp(crack(.09,60),2600),1.5),(0,boom(.16,210,80,26),1.),(.048,lp(crack(.09,55),3000),1.25),(.050,boom(.14,240,95,30),.8)),.35,.10),.85)
    save('catch',verb(seq((0,bp(crack(.08,85),700,3600),1.6),(0,boom(.09,280,170,50),.6)),.3,.08),.7)
    save('drag',np.sin(np.pi*np.linspace(0,1,int(R*.5)))**.7*bp(noise(.5),500,3000)*(.7+.3*np.sin(np.linspace(0,140,int(R*.5)))),.45)
def verb(x,s=1.1,mix=.22):
    """작은 방 울림"""
    t=T(s); ir=noise(s)*np.exp(-t*6/s); ir=bp(ir,300,6000); ir/=np.sqrt((ir**2).sum()); y=np.concatenate([x,np.zeros(len(ir))]); z=fftconvolve(x,ir); y[:len(z)]+=mix*z; return y
def res(x,f,q):
    """목구멍 울림: 때마다 변하는 공명"""
    f=np.broadcast_to(np.asarray(f,float),x.shape); y=np.zeros(len(x)); a=b=0.; w=2*np.pi*f/R; r=np.exp(-w/(2*q)); c=2*r*np.cos(w); r2=r*r; g=(1-r)
    for n in range(len(x)): v=g[n]*x[n]+c[n]*a-r2[n]*b; b=a; a=v; y[n]=v
    return y
def say(dur,pitch,F1,F2,breath=.06,rough=0.,F3=2900,vib=5.):
    """합성 목소리: pitch, F1, F2는 [때,값] 목록"""
    t=T(dur); g=lambda P:np.interp(t/dur,[p[0] for p in P],[p[1] for p in P]); f=g(pitch)*(1+.012*np.sin(2*np.pi*vib*t)+rough*lp(noise(dur),60)*6); ph=np.cumsum(f)/R; src=2*(ph%1)-1; src=lp(src,5200)+breath*noise(dur)
    if rough: src*=1+.7*np.sign(np.sin(2*np.pi*ph*.5))*rough*4
    y=res(src,g(F1),7)*1.3+res(src,g(F2),10)+.5*res(src,F3,11); e=np.minimum(1,np.minimum(t/.018,(dur-t)/.05)); return y/max(1e-9,abs(y).max())*e
def seq(*q):
    L=max(int(R*a)+len(x) for a,x,_ in q); y=np.zeros(L)
    for a,x,v in q: k=int(R*a); y[k:k+len(x)]+=x*v
    return y
def voices():
    A,I,U_,E_,O=(800,1250),(320,2350),(380,900),(520,1900),(500,950); K=lambda p,*V: (p,[(i/max(1,len(V)-1),v[0]) for i,v in enumerate(V)],[(i/max(1,len(V)-1),v[1]) for i,v in enumerate(V)])
    # 주인공: "하아!", "얍!", "으앗", "야아아!"
    def hero(n,d,p,*V): a=K(p,*V); save(n,verb(say(d,*a,.10),.5,.10),.75)
    hero('v_hero_go0',.34,[(0,330),(.25,470),(1,390)],I,A,A); hero('v_hero_go1',.42,[(0,300),(.3,430),(1,350)],A,A,O); hero('v_hero_evo',.95,[(0,290),(.2,420),(.6,520),(1,470)],I,A,A,A); hero('v_hero_hurt',.40,[(0,520),(.3,430),(1,260)],U_,A,E_); hero('v_hero_jump0',.20,[(0,360),(1,470)],I,A); hero('v_hero_jump1',.18,[(0,330),(1,410)],E_,A); hero('v_hero_dash',.50,[(0,280),(.3,440),(1,380)],U_,A,A); hero('v_hero_wow',.62,[(0,360),(.4,560),(1,420)],U_,O,A)
    # 파트너: 단계마다 굵어진다
    save('v_pal1',verb(seq((0,say(.13,[(0,720),(1,980)],*K(0,I,I)[1:],.05),1),(.14,say(.26,[(0,900),(.4,1240),(1,860)],*K(0,I,E_)[1:],.05),1)),.4,.12),.6)
    save('v_pal2',verb(seq((0,say(.16,[(0,300),(1,410)],*K(0,O,A)[1:],.08,.02),1),(.15,say(.42,[(0,430),(.3,560),(1,330)],*K(0,A,A,E_)[1:],.10,.04),1)),.6,.15),.7)
    t=T(1.15); ro=say(1.15,[(0,120),(.25,190),(1,82)],*K(0,O,A,O)[1:],.35,.10,2300); save('v_pal3',np.tanh(2.2*verb(ro+.5*np.sin(2*np.pi*np.cumsum(np.interp(t/1.15,[0,.25,1],[60,95,41]))/R)*np.exp(-t*1.5),1.2,.3)),.85)
    # 몬스터 울음과 쓰러지는 소리
    def gr(d,p,V,rg=.12): return np.tanh(1.8*say(d,p,*K(0,*V)[1:],.25,rg,2200))
    bell=lambda f,d,k: np.exp(-T(d)*k)*sum(a*np.sin(2*np.pi*f*m*T(d)) for m,a in ((1,1),(2.01,.5),(3.03,.3),(4.2,.15)))
    rub=lambda d,a,b: np.exp(-T(d)*7)*sweep(a,b,d)
    save('v_cry_box',verb(seq((0,lp(noise(.05),1800)*np.exp(-T(.05)*50),1.5),(.10,lp(noise(.05),1800)*np.exp(-T(.05)*50),1.5),(.16,gr(.35,[(0,150),(1,210)],(U_,A)),.8)),.4,.1),.6); save('v_die_box',verb(seq((0,gr(.45,[(0,330),(1,90)],(A,U_)),1),(.05,noise(.25)*np.exp(-T(.25)*16)*.4,1)),.5,.15),.7)
    save('v_cry_light',verb(seq(*[(i*.13,np.sin(2*np.pi*f*T(.10))*np.minimum(1,np.minimum(T(.10)*200,(.1-T(.10))*60)),.7) for i,f in enumerate((880,660,440))],(.30,gr(.3,[(0,190),(1,130)],(I,O)),.7)),.4,.1),.6); save('v_die_light',verb(seq((0,gr(.5,[(0,420),(1,110)],(E_,U_)),1),(0,rub(.5,1200,150),.5)),.5,.15),.7)
    ring=seq(*[(i*.045,bell(1900 if i%2 else 1500,.12,30),.7) for i in range(9)]); save('v_cry_phone',verb(seq((0,ring,1),(.25,gr(.25,[(0,620),(1,880)],(E_,I)),.6)),.4,.12),.55); save('v_die_phone',verb(seq((0,gr(.45,[(0,980),(1,240)],(I,O)),1),(.1,ring*.5,1)),.5,.15),.65)
    save('v_cry_kick',verb(seq((0,bell(2300,.3,16),.8),(.12,bell(2300,.3,16),.8),(.2,gr(.4,[(0,130),(.5,260),(1,170)],(O,A,O)),.8)),.4,.1),.6); save('v_die_kick',verb(seq((0,gr(.55,[(0,380),(1,85)],(A,O)),1),(.08,bell(900,.4,10),.4),(.2,bell(1300,.4,12),.3)),.5,.15),.7)
    save('v_cry_vend',verb(seq((0,bell(3100,.12,40),.6),(.09,bell(2500,.14,34),.6),(.2,gr(.55,[(0,85),(.5,130),(1,90)],(U_,O,U_)),1)),.5,.12),.7); save('v_die_vend',verb(seq((0,gr(.7,[(0,240),(1,60)],(A,U_)),1),*[(.15+i*.07,bell(1100+i*170,.2,20),.4) for i in range(6)]),.6,.15),.75)
    save('v_die_boss',verb(np.tanh(2*(gr(1.7,[(0,170),(.2,210),(1,38)],(A,O,U_),.16)+.5*rub(1.7,300,30))),1.6,.35),.9)
    # 동네 사람들의 환호
    rr=random.Random(4); save('v_cheer',verb(seq(*[(rr.uniform(0,.22),say(rr.uniform(.6,1.0),[(0,b),(.35,b*1.45),(1,b*1.1)],*K(0,U_,O,A)[1:],.14,.01),rr.uniform(.5,1)) for b in (150,190,235,290,330,390,440)]),.9,.3),.55)
def more():
    boom=lambda d,a,b,k: np.exp(-T(d)*k)*sweep(a,b,d); crack=lambda d,k: np.exp(-T(d)*k)*noise(d)
    save('bam',np.tanh(3.2*verb(seq((0,crack(.03,90),1.2),(0,boom(.5,260,42,10),1.5),(.004,bp(crack(.4,17),500,2600),1.),(.02,bp(crack(.3,26),2600,7500),.5)),.6,.16)),.97)
    save('dash',np.tanh(2.*verb(seq((0,boom(.6,70,300,5),.9),(0,bp(noise(.75),500,2400)*np.sin(np.pi*T(.75)/.75)**1.4*2,1),(.05,bp(noise(.9),2500,9000)*np.exp(-T(.9)*4),.7),(0,crack(.04,80),.8)),.7,.2)),.9)
    t=T(.55); buzz=np.sign(np.sin(2*np.pi*np.cumsum(120+900*np.exp(-t*14)+700*np.maximum(0,lp(noise(.55),120)*5))/R)); save('zap',np.tanh(2*verb(seq((0,crack(.03,70),1.2),(0,np.exp(-t*8)*(buzz*.45+bp(noise(.55),3000,10000)*(.4+.6*(lp(noise(.55),70)>0))),1),(0,boom(.3,400,70,14),.7)),.5,.18)),.75)
    t=T(2.2); roll=lp(noise(2.2),260)*4*np.exp(-t*1.7)*(1+.6*lp(noise(2.2),7)*6); save('thunder',np.tanh(2.4*seq((0,crack(.09,34),1.6),(.03,bp(crack(.5,10),900,6000),.9),(.02,boom(.9,150,30,4),1.3),(.04,roll,.8))),.97)
    bell=lambda f,d,k: np.exp(-T(d)*k)*sum(a*np.sin(2*np.pi*f*m*T(d)) for m,a in ((1,1),(2,.4),(3.01,.2),(5.4,.08)))
    save('cure',verb(seq(*[(i*.055,bell(f,.7,6),.6) for i,f in enumerate((784,988,1175,1568,1976))],(.0,bp(noise(.5),4000,9000)*np.sin(np.pi*T(.5)/.5)*.25,1)),1.,.3),.5)
    save('clap',verb(seq((0,bp(crack(.12,40),900,4200),2),(.012,bp(crack(.12,34),1200,5200),1.5),(.03,bell(1568,.5,8),.35),(.09,bell(2093,.5,8),.35)),.6,.25),.75)
    save('stage',verb(seq((0,crack(.3,14)*.5,1),*[(rng.uniform(0,.35),bell(rng.uniform(2200,5200),.25,26),.35) for _ in range(16)],(0,boom(.5,180,50,9),1)),.7,.2),.8)      # 화면 깨짐
    t=T(5.); tr=lp(noise(5.),420)*2.2*(.75+.25*np.sin(2*np.pi*1.7*t)); 
    for k in np.arange(0,5,.52):
        for o in (0,.14): n=int(R*(k+o)); q=np.exp(-T(.16)*38)*bp(noise(.16),160,1400)*2.; tr[n:n+len(q)]+=q[:max(0,len(tr)-n)]
    x=loop(tr); sf.write(f'{OUT}/train.wav',(x/abs(x).max()*.8).astype(np.float32),R//1,subtype='PCM_16')
    # 만지는 동네: 캔, 뽑기 캡슐, 방방, 물 튀김, 간판, 상자, 휘청, 필살기
    tin=lambda f,d=.16: np.exp(-T(d)*34)*sum(np.sin(2*np.pi*f*m*T(d))*a for m,a in ((1,1),(2.7,.6),(4.1,.35)))
    save('cans',verb(seq((0,boom(.2,160,70,18),1.2),*[(.06+i*.055+rng.uniform(0,.03),tin(rng.uniform(1300,2600)),.7*.9**i) for i in range(11)]),.4,.14),.75)
    save('capsule',verb(seq((0,bp(crack(.1,40),600,2200),1.4),*[(.08+i*.07+rng.uniform(0,.02),tin(rng.uniform(700,1300),.10),.6*.88**i) for i in range(9)]),.4,.14),.7)
    t=T(.75); save('boing',verb(np.exp(-t*5.5)*np.sin(2*np.pi*np.cumsum(170+330*(1-np.exp(-t*7))+55*np.sin(2*np.pi*15*t)*np.exp(-t*4))/R)+.5*np.exp(-t*24)*sweep(120,60,.75),.4,.12),.8)
    save('splash',seq((0,bp(noise(.5),500,5200)*np.sin(np.pi*np.minimum(1,T(.5)/.5))**.5*np.exp(-T(.5)*7),1.4),*[(rng.uniform(.05,.35),np.exp(-T(.07)*40)*sweep(rng.uniform(600,1200),1700,.07),.3) for _ in range(9)]),.6)
    save('spin',verb(seq(*[(i*.075,bp(crack(.06,60),900,4200),1.1*.86**i) for i in range(9)],(0,tin(620,.4),.5)),.4,.12),.65)
    save('crate',verb(seq((0,boom(.3,190,60,14),1.),*[(i*.03,lp(crack(.12,38),2400),1.3*.8**i) for i in range(6)]),.4,.12),.8)
    save('flap',seq(*[(i*.06,bp(crack(.09,34),250,1500),1.*.8**i) for i in range(6)]),.6)
    save('skid',bp(noise(.4),1400,4800)*np.exp(-T(.4)*6)*(.6+.4*np.sign(np.sin(2*np.pi*46*T(.4)))),.6)
    save('wall',np.tanh(3*verb(seq((0,crack(.04,60),1.2),(0,boom(.55,130,32,8),1.6),(.03,lp(crack(.5,9),1500),.9),*[(rng.uniform(.1,.5),lp(crack(.05,60),2600),.5) for _ in range(10)]),.6,.2)),.95)
    t=T(1.1); save('charge',verb((sweep(110,880,1.1)+.5*sweep(165,1320,1.1)+.3*np.sign(sweep(55,440,1.1)))*np.minimum(1,t*1.5)*(.6+.4*np.sin(2*np.pi*(8+26*t)*t)),.3,.15),.7)
    save('final',np.tanh(3.4*verb(seq((0,crack(.08,30),1.6),(0,boom(1.8,120,24,2.2),1.8),(.02,bp(crack(1.0,5),400,6000),1.1),(.10,lp(noise(1.8),300)*4*np.exp(-T(1.8)*2),.9)),1.6,.35)),.98)
    save('snack',verb(seq((0,bell(1175,.2,14),.6),(.08,bell(1568,.2,14),.6),(.16,bell(2349,.45,8),.6)),.5,.2),.5)
    save('sms',verb(seq(*[(i*.09,np.sign(np.sin(2*np.pi*f*T(.07)))*np.exp(-T(.07)*9)*.5,1) for i,f in enumerate((1319,1568,2093))]),.2,.08),.35)
    rn=bp(noise(5.),900,7500)*.8+lp(noise(5.),500)*.8
    for _ in range(260): q=np.exp(-T(.03)*150)*sweep(rng.uniform(1800,4200),900,.03); n=int(R*rng.uniform(0,4.9)); rn[n:n+len(q)]+=q*rng.uniform(.4,1.6)
    x=lp(loop(rn,9000),8000)[::2]; sf.write(f'{OUT}/rain.wav',(x/abs(x).max()*.7).astype(np.float32),R//2,subtype='PCM_16')
    # 동네 소리: 낮(새, 먼 차 소리) 밤(풀벌레, 낮은 웅웅거림)
    t=T(9.); hum=lp(noise(9.),240)*1.3*(1+.3*np.sin(2*np.pi*t/4.5)); day=hum.copy(); r2=random.Random(9)
    for _ in range(13):
        a=r2.uniform(.2,8.2); f=r2.uniform(2600,4200); 
        for j in range(r2.randint(2,5)): d=.07; q=np.sin(2*np.pi*np.cumsum(f*(1+.18*np.sin(np.pi*T(d)/d)))/R)*np.sin(np.pi*T(d)/d)*r2.uniform(.10,.26); n=int(R*(a+j*.12)); day[n:n+len(q)]+=q[:max(0,len(day)-n)]
    night=hum*.8+.05*np.sin(2*np.pi*4300*t)*(np.sin(2*np.pi*17*t)>.1)*(np.sin(2*np.pi*.9*t)>-.2)+.035*np.sin(2*np.pi*3650*t)*(np.sin(2*np.pi*23*t+1)>.2)*(np.sin(2*np.pi*.63*t+2)>0)
    for n,x in (('day',day),('night',night)): x=lp(loop(x,9000),7000); x=x[::2]; sf.write(f'{OUT}/{n}.wav',(x/abs(x).max()*.7).astype(np.float32),R//2,subtype='PCM_16')
S=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def N(q): a=1+(len(q)>2); return S[q[0]]+(1 if '#' in q else -1 if 'b' in q[1:] else 0)+12*(int(q[-1])+1)
CH=dict(Em='E2 0 3 7',G='G2 0 4 7',D='D2 0 4 7',C='C2 0 4 7',Am='A2 0 3 7',Bm='B1 0 3 7',B='B1 0 4 7',F='F2 0 4 7',Dm='D2 0 3 7',Bb='Bb1 0 4 7',A='A1 0 4 7',Gm='G2 0 3 7',Cm='C2 0 3 7',Eb='Eb2 0 4 7')
class Song:
    def __init__(s,seed=3): s.ev=[]; s.r=random.Random(seed)
    def put(s,c,t,n,d,v): s.ev.append((c,t+s.r.uniform(-.004,.004),n,d,int(max(1,min(127,v+s.r.uniform(-6,6))))))
    def tune(s,c,t,line,v,up=0,k=.94):
        for m in line.split():
            n,d=m.split('/'); d=float(d)
            if n!='r': s.put(c,t,N(n)+up,d*k,v)
            t+=d
    def render(s,out,prog,L,bpm,looped=True,q='4',tail=0.):
        tr=[]
        for c,(p,v,pan,rev) in prog.items():
            tr.append((0,0,bytes([0xC0|c,p])))
            for k,x in ((7,v),(10,pan),(91,rev),(93,20)): tr.append((0,0,bytes([0xB0|c,k,x])))
        for rep in range(2 if looped else 1):
            for c,t,n,d,v in s.ev: a=max(0,round((t+rep*L)*480)); tr.append((a,2,bytes([0x90|c,n,v]))); tr.append((a+max(20,round(d*480)),1,bytes([0x80|c,n,0])))
        tr.sort(key=lambda q:(q[0],q[1])); b=b'\x00\xff\x51\x03'+round(60e6/bpm).to_bytes(3,'big'); now=0
        def var(n):
            r=[n&127]; n>>=7
            while n: r.insert(0,n&127|128); n>>=7
            return bytes(r)
        for t,_,m in tr: b+=var(t-now)+m; now=t
        b+=b'\x00\xff\x2f\x00'; mid=b'MThd'+struct.pack('>IHHH',6,0,1,480)+b'MTrk'+struct.pack('>I',len(b))+b
        with tempfile.TemporaryDirectory() as d:
            open(d+'/a.mid','wb').write(mid); subprocess.run(['fluidsynth','-ni','-g','.5','-r',str(R),'-F',d+'/a.wav',SF,d+'/a.mid'],check=True,capture_output=True); a,_=sf.read(d+'/a.wav'); n=int(L*60/bpm*R); a=a[n:2*n] if looped else a[:n+int(tail*R)]
            a=a/abs(a).max(); a=np.tanh(a*2.3); a=a/abs(a).max()*.9
            if not looped: k=int(.4*R); a[-k:]*=np.linspace(1,0,k)[:,None]
            sf.write(d+'/b.wav',a,R); subprocess.run(['ffmpeg','-y','-i',d+'/b.wav','-c:a','libvorbis','-q:a',q,f'{OUT}/{out}.ogg'],check=True,capture_output=True); print(out,round(len(a)/R,1),'초')
    def band(s,i,b,mode):
        """한 마디 반주. mode: 0 잔잔 1 달리기 2 후렴 3 몰아침"""
        t=i*4; q=CH[b].split(); r=N(q[0]); iv=[int(x) for x in q[1:]]
        for k in range(8): s.put(0,t+k*.5,r+(12 if mode>0 and k in (3,7) else 0),.42,112 if k%2==0 else 94)
        if mode==0:
            for k in range(8): s.put(6,t+k*.5,r+24+[iv[0],iv[2],12+iv[1],iv[2]][k%4],.6,74)
        if mode in (1,3):
            for k in range(8 if mode==1 else 16): u=k*(.5 if mode==1 else .25); [s.put(2,t+u,n,.16,(96 if k%4==0 else 76)) for n in (r+12,r+19)]
        if mode==2:
            for u,d in ((0,1.4),(1.5,1.4),(3,.9)): [s.put(2,t+u,n,d,98) for n in (r+12,r+19,r+24)]; [s.put(7,t+u,n,d,80) for n in (r+12,r+12+iv[1] if iv[1]==4 else r+19,r+24)]
            for k in range(8): s.put(1,t+k*.5,r+36+[iv[0],iv[1],iv[2],12][k%4],.3,64)
            [s.put(3,t,r+24+x,3.9,84) for x in iv]
        if mode==1: [s.put(3,t,r+24+x,3.9,60) for x in iv]
        # 북
        if mode==0: [s.put(9,t+u,42,.1,58) for u in np.arange(0,4,.5)]; s.put(9,t,36,.2,100); s.put(9,t+2.5,36,.2,86); s.put(9,t+2,37,.2,90)
        else:
            for u in ((0,1.5,2,3.5) if mode==1 else (0,.75,1.5,2,2.75,3.5)): s.put(9,t+u,36,.2,118)
            for u in (1,3): s.put(9,t+u,40,.2,120); s.put(9,t+u,38,.2,92)
            for k in range(8): s.put(9,t+k*.5,(46 if mode>=2 else 42),.2,82 if k%2==0 else 60)
        if i%4==0 and mode>0: s.put(9,t,49,1.,112)
        if i%4==3 and mode>0:
            for k,n in enumerate((38,38,48,47,45,43)): s.put(9,t+2.5+k*.25,n,.2,96+k*4)
def song():
    """번개동 질주: 마단조로 달리다가 후렴에서 사장조로 활짝 열린다. 이 게임을 위해 새로 쓴 곡"""
    s=Song(3)
    intro=['Em','C','G','D']; vs=['Em','D','C','G','Am','Em','C','B']; pre=['C','D','Bm','Em','Am','C','D','D']; cho=['G','D','Em','C','G','Bm','C','D','G','D','Em','C','Am','Bm','C','D']; br=['Em','Em','C','C','Am','Bm','C','D']
    ch=intro+vs+pre+cho+br; mode=[1]*4+[1]*8+[0]*2+[1]*4+[3]*2+[2]*16+[0]*2+[1]*2+[3]*4
    for i,(b,m) in enumerate(zip(ch,mode)): s.band(i,b,m)
    s.tune(4,0,'E5/.5 G5/.5 B5/1 A5/.5 G5/.5 F#5/.5 G5/.5 E5/1.5 D5/.5 C5/1 E5/1 D5/.5 G5/.5 B5/1 D6/1 B5/1 A5/2 F#5/.5 G5/.5 A5/1',104)
    V=['r/.5 E5/.5 E5/.5 G5/.5 F#5/.75 E5/.75 B4/.5','D5/1.5 F#5/.5 A4/2','r/.5 C5/.5 D5/.5 E5/.5 G5/.75 E5/.75 D5/.5','B4/1.5 D5/.5 G4/2','r/.5 A4/.5 B4/.5 C5/.5 E5/.75 D5/.75 C5/.5','B4/1 E5/1 G5/1.5 F#5/.5','E5/.75 D5/.75 C5/.5 E5/1 G5/1','F#5/3 r/1']
    for i,l in enumerate(V): s.tune(4,(4+i)*4,l,100)
    P=['G5/1.5 E5/.5 C5/1 E5/1','F#5/1.5 D5/.5 A4/2','F#5/1.5 D5/.5 B4/1 D5/1','G5/1.5 F#5/.5 E5/2','A5/.75 G5/.75 E5/.5 C5/1 E5/1','G5/.75 A5/.75 B5/.5 C6/2','A5/.5 A5/.5 B5/.5 A5/.5 F#5/.5 A5/.5 D6/1','D6/.5 C6/.5 B5/.5 A5/.5 F#5/1 A5/1']
    for i,l in enumerate(P): s.tune(4 if i>1 else 5,(12+i)*4,l,102)
    C=['B5/1 D6/.5 B5/.5 r/.5 A5/.5 G5/.5 A5/.5','A5/1.5 F#5/.5 D5/1 F#5/1','G5/.75 G5/.75 F#5/.5 G5/.5 B5/1 E6/.5','E6/1 D6/.5 C6/1 G5/.5 C6/1','B5/1 D6/.5 G6/1 F#6/.5 D6/1','D6/.75 B5/.75 F#5/.5 B5/2','C6/.5 B5/.5 C6/.5 D6/1 E6/.5 C6/1','D6/2.5 A5/.5 B5/.5 C6/.5',
       'B5/1 D6/.5 B5/.5 r/.5 A5/.5 G5/.5 A5/.5','A5/1.5 F#5/.5 A5/1 D6/1','E6/.75 D6/.75 B5/.5 G5/.5 B5/1 E6/.5','G6/1 E6/.5 C6/1 E6/.5 D6/1','C6/.75 C6/.75 E6/.5 A6/1.5 G6/.5','F#6/.75 D6/.75 B5/.5 F#6/1 D6/1','E6/.5 D6/.5 C6/.5 E6/1 G6/.5 E6/1','F#6/1 D6/1 A5/1 D6/1']
    for i,l in enumerate(C): s.tune(4,(20+i)*4,l,110); s.tune(5,(20+i)*4,l,84,-12); (s.tune(8,(20+i)*4,l,70) if i>=8 else 0)
    B=['B4/2 E5/1 F#5/1','G5/3 F#5/.5 E5/.5','E5/2 G5/1 A5/1','B5/3 r/1','C6/.5 B5/.5 A5/.5 E5/.5 A5/.5 B5/.5 C6/.5 E6/.5','D6/.5 C#6/.5 B5/.5 F#5/.5 B5/.5 C#6/.5 D6/.5 F#6/.5','E6/.5 D6/.5 C6/.5 G5/.5 C6/.5 D6/.5 E6/.5 G6/.5','F#6/1 A6/1 F#6/1 D6/1']
    for i,l in enumerate(B): s.tune(5 if i<4 else 4,(36+i)*4,l,100)
    s.render('bgm',{0:(34,112,64,8),1:(11,54,90,40),2:(30,72,36,22),3:(48,72,64,60),4:(81,92,64,46),5:(29,74,78,40),6:(4,78,50,46),7:(29,60,94,24),8:(56,66,46,46),9:(16,112,64,18)},len(ch)*4,164)
def boss():
    """먹통대왕: 라단조, 반음으로 조여 오는 무거운 달리기. 새로 쓴 곡"""
    s=Song(5); ch=['Dm','Dm','Bb','C','Dm','Dm','Bb','A']+['Gm','Dm','Eb','A','Gm','Bb','C','A']+['Dm','Bb','F','C','Dm','Bb','Eb','A']
    for i,b in enumerate(ch):
        s.band(i,b,3 if i<16 else 2); r=N(CH[b].split()[0]); t=i*4
        for k,x in enumerate((0,0,12,0,1 if i%2 else 0,0,11,12)): s.put(7,t+k*.5,r+12+x,.3,92)
        if i%2==0: [s.put(3,t,r+24+x,1.,108) for x in (0,3 if 'm' in b else 4,7)]
        if i%4==0: s.put(9,t,57,1.,110)
    L={0:'D5/.5 r/.5 D5/.5 F5/.5 Eb5/1 D5/1',1:'D5/.5 r/.5 A5/.5 G#5/.5 A5/2',2:'Bb5/1 A5/.5 F5/.5 D5/2',3:'C5/1 E5/1 G5/1 Bb5/1',4:'D5/.5 r/.5 D5/.5 F5/.5 Eb5/1 D5/1',5:'A5/.5 r/.5 D6/.5 C#6/.5 D6/2',6:'F6/1 D6/.5 Bb5/.5 F5/2',7:'E5/1 G5/1 Bb5/1 C#6/1',8:'D6/1.5 Bb5/.5 G5/2',9:'A5/1.5 F5/.5 D5/2',10:'G5/1 Bb5/1 Eb6/2',11:'C#6/1 E6/1 A5/2',12:'Bb5/.5 A5/.5 G5/.5 Bb5/.5 D6/1 G6/1',13:'F6/1.5 D6/.5 Bb5/2',14:'E6/1 G6/1 C6/1 E6/1',15:'A6/3 r/1',16:'F6/1.5 E6/.5 D6/1 A5/1',17:'Bb5/1.5 D6/.5 F6/2',18:'A6/1.5 G6/.5 F6/1 C6/1',19:'E6/1.5 G6/.5 C7/2',20:'A6/.75 F6/.75 D6/.5 F6/1 A6/1',21:'Bb6/1.5 F6/.5 D6/2',22:'G6/1 Eb6/1 Bb5/1 Eb6/1',23:'C#6/1 E6/1 G6/1 A6/1'}
    for i,l in L.items(): s.tune(4,i*4,l,108); s.tune(5,i*4,l,86,-12)
    s.render('boss',{0:(34,116,64,8),1:(11,40,90,40),2:(30,84,34,20),3:(61,88,64,50),4:(56,92,58,46),5:(30,66,82,36),7:(30,74,94,18),9:(16,116,64,18)},len(ch)*4,176)
def jingle():
    """진화: 점점 차오르다 활짝 터지는 짧은 곡. 새로 쓴 곡"""
    s=Song(7); up=['C','D','Em','D']
    for k in range(24): u=k*.25; s.put(1,u,64+[0,3,7,10,12,15,19,22][k%8]+2*(k//8),.3,64+k*2); s.put(9,u,38,.1,40+k*3)
    for i,b in enumerate(('C','D','Em')): r=N(CH[b].split()[0]); [s.put(3,i*2,r+24+x,1.95,80+i*14) for x in (0,4 if b!='Em' else 3,7,12)]; [s.put(0,i*2+j*.5,r,.45,104) for j in range(4)]
    s.tune(4,0,'E5/.5 G5/.5 C6/1 F#5/.5 A5/.5 D6/1 G5/.5 B5/.5 E6/.5 F#6/.5',106)
    t=6
    for u,b,d in ((0,'G',1.5),(1.5,'C',1.),(2.5,'D',1.5),(4,'G',4)): r=N(CH[b].split()[0]); [s.put(c,t+u,r+12+x,d,112) for c in (2,3) for x in (0,7,12,16)]; s.put(0,t+u,r,d,118); s.put(9,t+u,36,.2,122); s.put(9,t+u,49,1.,116)
    s.tune(4,t,'G6/1 D6/.5 E6/.5 G6/.5 A6/.75 F#6/.75 G6/4',118); s.tune(8,t,'B5/1 B5/.5 C6/.5 E6/.5 F#6/.75 D6/.75 B5/4',104)
    for u in (4,4.5,5,5.25,5.5,5.75): s.put(9,t+u,38,.1,100)
    s.render('evo',{0:(34,112,64,8),1:(11,76,84,50),2:(30,76,40,24),3:(48,92,64,60),4:(56,104,60,50),8:(61,90,76,50),9:(16,112,64,18)},12,150,False,'4',1.6)
def heart():
    """첫 진화 이야기: 피아노 한 대로 시작해 현이 겹치고, 끝에서 환하게 열린다. 새로 쓴 곡"""
    s=Song(11); ch=['C','G','Am','Em','F','C','Dm','G','C','G','Am','Em','F','G','C','C']
    for i,b in enumerate(ch):
        q=CH[b].split(); r=N(q[0]); iv=[int(x) for x in q[1:]]; t=i*4
        for k,x in enumerate((0,iv[2],12,12+iv[1],12+iv[2],12+iv[1],12,iv[2])): s.put(0,t+k*.5,r+12+x,.9,46+i*1.6+(6 if k==0 else 0))
        if i>=4: [s.put(1,t,r+24+x,4.,34+i*3.2) for x in iv]
        if i>=8: s.put(2,t,r,4.,40+i*3); s.put(4,t,r+24+iv[2],4.,30+i*3)
        if i>=12: [s.put(9,t+u,36,.3,60+i*2) for u in (0,2)]; s.put(9,t+3.5,49 if i in (13,) else 42,.6,70)
    L=['r/1 E5/1 G5/1 C6/1','B5/1.5 A5/.5 G5/2','r/1 C5/1 E5/1 A5/1','G5/1.5 F5/.5 E5/2','r/.5 A5/.5 G5/.5 F5/.5 C5/1 F5/1','E5/1.5 D5/.5 C5/2','D5/1 F5/1 A5/1 D6/1','B5/3 r/1','E6/1.5 D6/.5 C6/1 G5/1','D6/1.5 C6/.5 B5/1 G5/1','C6/1 E6/1 A6/1 G6/1','E6/2 B5/2','A5/.5 C6/.5 F6/1 E6/1 C6/1','D6/1 G6/1 B6/1 G6/1','C7/3 G6/1','E6/4']
    for i,l in enumerate(L): s.tune(3 if i<8 else 5,i*4,l,74+i*2.4); (s.tune(3,i*4,l,60,-12) if i>=8 else 0)
    s.render('heart',{0:(0,96,64,60),1:(48,86,54,70),2:(43,80,64,50),3:(0,104,64,56),4:(60,60,80,60),5:(48,96,64,66),9:(48,80,64,50)},64,80,False,'4',2.)
def opening():
    """오프닝: 번개동 질주의 후렴을 20초로. 새로 쓴 곡"""
    s=Song(13); ch=['Em','D','C','D','G','D','Em','C','G','Bm','C','D','G']
    for i,b in enumerate(ch): s.band(i,b,0 if i<2 else (3 if i<4 else 2))
    L=['E5/1 G5/1 B5/2','A5/1 F#5/1 D6/2','C6/.5 B5/.5 C6/.5 E6/.5 G6/1 E6/1','D6/.5 E6/.5 F#6/.5 G6/.5 A6/2','B5/1 D6/.5 B5/.5 r/.5 A5/.5 G5/.5 A5/.5','A5/1.5 F#5/.5 A5/1 D6/1','E6/.75 D6/.75 B5/.5 G5/.5 B5/1 E6/.5','G6/1 E6/.5 C6/1 E6/.5 D6/1','B5/1 D6/.5 G6/1 F#6/.5 D6/1','F#6/.75 D6/.75 B5/.5 F#6/1 D6/1','E6/.5 D6/.5 C6/.5 E6/1 G6/.5 E6/1','F#6/1 D6/1 A6/1 F#6/1','G6/4']
    for i,l in enumerate(L): s.tune(4,i*4,l,110); s.tune(5,i*4,l,84,-12)
    s.render('open',{0:(34,112,64,8),1:(11,54,90,40),2:(30,72,36,22),3:(48,76,64,60),4:(81,92,64,46),5:(29,74,78,40),6:(4,78,50,46),7:(29,60,94,24),9:(16,112,64,18)},len(ch)*4,164,False,'4',1.2)
def evolution():
    """진화 장면(8초): 심장 소리처럼 뛰다가 치솟고, 이름이 뜰 때 활짝 터진다. 새로 쓴 곡"""
    s=Song(17)
    for i,b in enumerate(('Em','C','D','Bm','C','D')):
        r=N(CH[b].split()[0]); t=i*2; mn='m' in b
        for j in range(4): s.put(0,t+j*.5,r,.4,96+i*4)
        [s.put(3,t,r+24+x,1.95,70+i*9) for x in (0,3 if mn else 4,7,12)]
        for j in range(8): s.put(1,t+j*.25,r+36+[0,3 if mn else 4,7,12][j%4]+(12 if i>3 else 0),.25,56+i*6)
        for j in range(4 if i<4 else 8): s.put(9,t+j*(.5 if i<4 else .25),(41 if j%2 else 36) if i<4 else 38,.2,70+i*7)
        if i>1: [s.put(2,t+j*.5,n,.4,88+i*4) for j in range(4) for n in (r+12,r+19)]
    s.tune(4,0,'B4/1 E5/1 G5/1 E5/1 A5/1 F#5/1 B5/1 D6/1 E6/.5 G6/.5 C7/1 A6/.5 B6/.5 D7/1',98)
    t=12.5
    for u,b,d in ((0,'G',1.5),(1.5,'C',1.),(2.5,'D',1.5),(4,'G',5)): r=N(CH[b].split()[0]); [s.put(c,t+u,r+12+x,d,112) for c in (2,3) for x in (0,7,12,16)]; s.put(0,t+u,r,d,118); s.put(9,t+u,36,.2,124); s.put(9,t+u,49,1.,118)
    s.tune(4,t,'G6/1 D6/.5 E6/.5 G6/.5 A6/.75 F#6/.75 G6/5',118); s.tune(8,t,'B5/1 B5/.5 C6/.5 E6/.5 F#6/.75 D6/.75 B5/5',104)
    s.render('evolve8',{0:(34,112,64,8),1:(11,76,84,50),2:(30,76,40,24),3:(48,96,64,60),4:(56,104,60,50),8:(61,90,76,50),9:(16,112,64,18)},21,150,False,'4',1.)
def eight():
    """0.8에서 더한 효과음과 온누리깨비 목소리"""
    boom=lambda d,a,b,k: np.exp(-T(d)*k)*sweep(a,b,d); crack=lambda d,k: np.exp(-T(d)*k)*noise(d); bell=lambda f,d,k: np.exp(-T(d)*k)*sum(a*np.sin(2*np.pi*f*m*T(d)) for m,a in ((1,1),(2,.4),(3.01,.2),(5.4,.08)))
    save('beat',seq((0,boom(.35,70,38,9),1.),(.26,boom(.30,60,34,10),.7)),.7)
    save('ribbon',verb(bp(noise(.9),1500,9000)*np.sin(np.pi*T(.9)/.9)**2*.7+.4*sweep(500,2600,.9)*np.sin(np.pi*T(.9)/.9)**2,.5,.3),.5)
    save('lamp',verb(seq((0,bell(1760,.5,7),.7),(.05,bell(2637,.6,6),.6)),.7,.3),.45)
    save('piece',verb(seq((0,crack(.05,26),.7),(.01,bell(988,.35,9),.7),(.02,boom(.2,190,90,14),.6)),.4,.2),.6)
V4=([(0,500),(.35,800),(1,520)],[(0,950),(.35,1250),(1,1900)]); save('v_pal4',verb(say(.95,[(0,230),(.3,330),(1,280)],*V4,.10)+.45*say(.95,[(0,345),(.3,495),(1,420)],*V4,.10)+.35*say(.95,[(0,115),(.3,165),(1,140)],*V4,.15),1.0,.32),.8)
if __name__=='__main__' and len(sys.argv)>1: [globals()[q]() for q in sys.argv[1:]]; sys.exit()
if __name__=='__main__': os.makedirs(OUT,exist_ok=True); fx(); song(); boss(); jingle(); heart(); opening(); evolution(); eight()
