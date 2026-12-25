#!/usr/bin/env python3
"""음악과 효과음 굽기: python tools/sound.py
필요한 것: numpy, scipy, soundfile, fluidsynth, ffmpeg. 악기는 MuseScore_General_Full.sf3(MIT, 데비안 musescore-general-soundfont).
멜로디는 이 게임을 위해 새로 썼고, 효과음은 모두 계산으로 만든 소리다."""
import numpy as np, os, struct, subprocess, tempfile, soundfile as sf, random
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
S=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def N(q): a=1+(len(q)>2); return S[q[0]]+(1 if '#' in q else -1 if 'b' in q[1:] else 0)+12*(int(q[-1])+1)
def song():
    """번개동: 이 게임을 위해 새로 쓴 곡. 가단조에서 시작해 후렴에서 다장조로 열린다. 신스 베이스, 전자 기타, 건반 위에 빠른 드럼"""
    bpm=152; ev=[]; rr=random.Random(3)
    def put(c,t,n,d,v): ev.append((c,t+rr.uniform(-.004,.004),n,d,int(max(1,min(127,v+rr.uniform(-6,6))))))
    A=['Am','Am','F','G']*2; B=['Am','Em','F','C','Dm','Am','Bb','E']; C=['F','G','Em','Am','F','G','C','C','F','G','E','Am','Dm','F','G','G']
    ch=A+B+C+['Am','F','C','G']*2
    TR=dict(Am='A2 0 3 7',F='F2 0 4 7',G='G2 0 4 7',Em='E2 0 3 7',C='C3 0 4 7',Dm='D3 0 3 7',Bb='Bb2 0 4 7',E='E2 0 4 7')
    lead={8:'A4/.75 C5/.75 E5/.5 D5/1 C5/.5 B4/.5',9:'B4/.75 G4/.75 E4/.5 G4/2',10:'A4/.75 C5/.75 F5/.5 E5/1 D5/.5 C5/.5',11:'E5/1.5 D5/.5 C5/2',12:'D5/.75 F5/.75 A5/.5 G5/1 F5/.5 E5/.5',13:'E5/.75 C5/.75 A4/.5 C5/2',14:'D5/.5 D5/.5 F5/.5 Bb5/1 A5/.5 F5/1',15:'G#5/1.5 B5/.5 E5/1 r/1',
      16:'A5/1.5 C6/.5 A5/.5 G5/.5 F5/1',17:'G5/1.5 B5/.5 G5/.5 F5/.5 D5/1',18:'G5/1 E5/.5 G5/1 B5/.5 A5/1',19:'A5/3 E5/.5 G5/.5',20:'A5/1.5 C6/.5 D6/.5 C6/.5 A5/1',21:'B5/1 G5/.5 B5/1 D6/.5 B5/1',22:'C6/3 G5/.5 A5/.5',23:'C6/1 B5/.5 G5/.5 E5/2',
      24:'A5/1.5 C6/.5 A5/.5 G5/.5 F5/1',25:'G5/1.5 B5/.5 D6/.5 B5/.5 G5/1',26:'E6/1 D6/.5 B5/1 G#5/.5 B5/1',27:'C6/1 A5/1 E5/1 A5/1',28:'F5/.5 A5/.5 D6/1 C6/.5 A5/.5 F5/1',29:'A5/.5 C6/.5 F6/1 E6/.5 C6/.5 A5/1',30:'D6/2 B5/1 G5/1',31:'B5/1 D6/1 G6/2'}
    for i,b in enumerate(ch):
        t=i*4; q=TR[b].split(); r=N(q[0]); iv=[int(x) for x in q[1:]]; hot=16<=i<32
        for k in range(8): put(0,t+k*.5,r-12+(12 if k in (3,6) else 0),.4,108 if k%2==0 else 92)
        arp=[r+12+iv[0],r+12+iv[1],r+12+iv[2],r+24+iv[0],r+12+iv[2],r+24+iv[1],r+24+iv[0],r+12+iv[2]]
        for k in range(16):
            if i>=4 or k%2==0: put(1,t+k*.25,arp[k%8]+(12 if hot and k>7 else 0),.22,58+(18 if k%4==0 else 0))
        if i>=8:
            for u,d in (((0,1.4),(1.5,.9),(2.5,1.4)) if hot else ((0,.2),(.75,.2),(1.5,.2),(2.5,.2),(3.25,.2))): [put(2,t+u,n,d,82 if hot else 66) for n in (r,r+7,r+12)]
        if hot: [put(3,t,n,3.9,62) for n in (r+12+iv[0],r+12+iv[1],r+12+iv[2])]
        for u in range(4): put(9,t+u,36,.2,116); put(9,t+u+.5,46 if hot else 42,.2,66); put(9,t+u+.25,42,.1,34); put(9,t+u+.75,42,.1,40)
        for u in (1,3): put(9,t+u,40,.2,112); put(9,t+u,39,.2,70)
        if i%2: put(9,t+2.75,36,.2,96)
        if i%8==7: [put(9,t+3+k*.25,n,.2,92+k*8) for k,n in enumerate((50,48,45,43))]
        if i%8==0: put(9,t,49,1.,100)
        if i in lead:
            u=t
            for m in lead[i].split():
                n,d=m.split('/'); d=float(d)
                if n!='r': put(4,u,N(n),d*.92,104); (put(5,u,N(n)-12,d*.9,74) if hot else 0)
                u+=d
    prog={0:(38,108,64,10),1:(81,58,42,40),2:(30,64,88,30),3:(50,66,64,60),4:(80,96,64,50),5:(56,58,54,50),9:(16,104,64,20)}; tr=[]
    for c,(p,v,pan,rev) in prog.items():
        tr.append((0,0,bytes([0xC0|c,p])))
        for k,x in ((7,v),(10,pan),(91,rev)): tr.append((0,0,bytes([0xB0|c,k,x])))
    L=len(ch)*4
    for rep in range(2):
        for c,t,n,d,v in ev: a=max(0,round((t+rep*L)*480)); tr.append((a,2,bytes([0x90|c,n,v]))); tr.append((a+max(20,round(d*480)),1,bytes([0x80|c,n,0])))
    tr.sort(key=lambda q:(q[0],q[1])); out=b'\x00\xff\x51\x03'+round(60e6/bpm).to_bytes(3,'big'); now=0
    def var(n):
        r=[n&127]; n>>=7
        while n: r.insert(0,n&127|128); n>>=7
        return bytes(r)
    for t,_,m in tr: out+=var(t-now)+m; now=t
    out+=b'\x00\xff\x2f\x00'; mid=b'MThd'+struct.pack('>IHHH',6,0,1,480)+b'MTrk'+struct.pack('>I',len(out))+out
    with tempfile.TemporaryDirectory() as d:
        open(d+'/a.mid','wb').write(mid); subprocess.run(['fluidsynth','-ni','-g','.6','-r',str(R),'-F',d+'/a.wav',SF,d+'/a.mid'],check=True,capture_output=True); a,_=sf.read(d+'/a.wav')
        n=int(L*60/bpm*R); a=a[n:2*n]; a=np.tanh(a/abs(a).max()*1.7); a=a/abs(a).max()*.86; sf.write(d+'/b.wav',a,R); subprocess.run(['ffmpeg','-y','-i',d+'/b.wav','-c:a','libvorbis','-q:a','3',f'{OUT}/bgm.ogg'],check=True,capture_output=True); print('bgm',round(n/R,1),'초')
if __name__=='__main__': os.makedirs(OUT,exist_ok=True); fx(); song()
