#!/usr/bin/env python3
"""타격음 굽기: python tools/impact.py  (numpy, scipy, soundfile)
한 방을 세 겹으로 나눈다. swing: 휘두름, smack: 닿는 순간, thud: 무게, boom: 울림. suck은 센 한 방 직전에 공기가 빨려 드는 소리."""
import numpy as np,sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from sound import T,bp,lp,noise,save,sweep,R
hum=lambda s,p=1.: np.sin(np.pi*np.clip(T(s)/s,0,1)**p)
def whoosh(s,a,b,p):
    x=noise(s); n=12; t=T(s)/s; out=np.zeros(len(t))
    for i in range(n): # 높낮이가 옮겨 가는 바람
        c=a*(b/a)**(i/(n-1)); out+=bp(x,c*.75,c*1.3)*np.exp(-((t-i/(n-1))/.13)**2)
    return out*hum(s,p)
save('swing0',whoosh(.20,900,3800,1.6),.55); save('swing1',whoosh(.30,300,2200,1.8)+.6*whoosh(.30,140,700,1.6),.7)
t=T(.16); save('smack',np.tanh(4*(np.exp(-t*90)*noise(.16)*1.2+np.exp(-t*55)*bp(noise(.16),900,3600)+np.exp(-t*60)*sweep(520,130,.16))),.92)
t=T(.42); save('thud',np.tanh(3.2*(np.exp(-t*15)*sweep(150,42,.42)*1.5+np.exp(-t*60)*lp(noise(.42),700)*1.4)),.96)
t=T(.50); g=noise(.5); c=np.zeros(len(t)); r=np.random.default_rng(3)
for d in np.sort(r.uniform(0,.26,16)): k=int(d*R); m=len(t)-k; c[k:]+=np.exp(-T(.5)[:m]*r.uniform(60,140))*bp(g,r.uniform(400,1200),r.uniform(2200,5200))[:m]*r.uniform(.4,1.)*np.exp(-d*5)
save('crunch',np.tanh(2.4*(c+np.exp(-t*14)*sweep(110,38,.5))),.9)
t=T(1.5); save('boom',np.tanh(2.*(np.exp(-t*3.6)*sweep(74,30,1.5)*1.3+np.exp(-t*4.4)*lp(noise(1.5),240)*2.4)),.85)
s=.26; t=T(s); save('suck',whoosh(s,2600,500,1.)*np.linspace(.1,1,len(t))**2+np.linspace(0,1,len(t))**3*sweep(70,210,s)*.5,.6)
t=T(.7); save('glass',sum(np.exp(-np.maximum(t-d,0)*q)*(t>d)*np.sin(2*np.pi*f*t)*a for d,f,q,a in [(r.uniform(0,.22),r.uniform(2600,7800),r.uniform(16,34),r.uniform(.3,1.)) for _ in range(22)])+np.exp(-t*40)*bp(noise(.7),3000,9000)*1.4,.6)
