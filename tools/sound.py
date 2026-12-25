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
S=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def N(q): a=1+(len(q)>2); return S[q[0]]+(1 if '#' in q else -1 if 'b' in q[1:] else 0)+12*(int(q[-1])+1)
def song():
    """달빛골목: 라단조 다섯 음 가락. 북과 가야금 자리에 고토, 대금 자리에 샤쿠하치 음색을 쓰고 빠른 북장단에 얹었다"""
    bpm=138; ev=[]; rr=random.Random(3)
    def put(c,t,n,d,v): ev.append((c,t+rr.uniform(-.006,.006),n,d,int(max(1,min(127,v+rr.uniform(-6,6))))))
    ch=['D3','D3','Bb2','C3','D3','G2','Bb2','A2']*2+['G2','A2','Bb2','C3','G2','A2','D3','D3']+['Bb2','C3','D3','D3','Bb2','C3','A2','A2']
    lead={8:'D5/1.5 F5/.5 G5/1 A5/1',9:'C6/.5 A5/1.5 G5/1 F5/1',10:'G5/1.5 F5/.5 D5/2',11:'r/1 C5/.5 D5/.5 F5/1 G5/1',12:'A5/1.5 C6/.5 D6/1 C6/1',13:'A5/.5 G5/1.5 F5/1 G5/1',14:'D5/3 F5/.5 G5/.5',15:'A5/4',
      16:'D6/1 C6/.5 A5/.5 G5/1 A5/1',17:'E5/1.5 G5/.5 A5/2',18:'F5/1 G5/.5 A5/.5 D6/2',19:'C6/1 A5/1 G5/1 E5/1',20:'D6/.5 D6/.5 C6/.5 A5/.5 G5/1 F5/1',21:'E5/1 A5/1 C6/1 A5/1',22:'D5/3 A4/1',23:'D5/4',
      24:'F6/1 D6/1 C6/.5 A5/1.5',25:'G5/1 C6/1 E6/1 C6/1',26:'D6/2 A5/1 F5/1',27:'G5/.5 A5/.5 C6/1 A5/2',28:'F5/.5 G5/.5 A5/.5 C6/.5 D6/2',29:'E6/1 D6/.5 C6/.5 G5/2',30:'A5/3 G5/.5 E5/.5',31:'A5/4'}
    scale=[0,3,5,7,10]
    for i,b in enumerate(ch):
        t=i*4; r=N(b); q=[N(b)+12,N(b)+19,N(b)+24,N(b)+31]
        for k,u in enumerate((0,.75,1.5,2,2.75,3.5)): put(0,t+u,r-12 if k in (0,3) else r,.4,104)        # 베이스
        pat=(0,2,1,3,2,1,3,2,0,2,3,1,2,3,1,2)                                                              # 고토 16분음
        for k in range(16):
            if i>=2 or k%2==0: put(1,t+k*.25,q[pat[k]]+(12 if k in (7,15) and i%2 else 0),.5,62+(16 if k%4==0 else 0))
        if i>=4:
            for u in (.5,1.5,2.5,3.25): [put(2,t+u,n,.22,60) for n in (r+12,r+19,r+24)]                     # 샤미센 뜯기
        for u,v in ((0,120),(.75,84),(1.5,100),(2.5,112),(3,80),(3.5,96)): put(3,t+u,38 if u!=2.5 else 45,.5,v)  # 큰북
        if i>=2:
            for u in (0,1,2,3): put(9,t+u,36,.2,108); put(9,t+u+.5,42,.1,64); put(9,t+u+.25,42,.1,36); put(9,t+u+.75,42,.1,40)
            for u in (1,3): put(9,t+u,40,.2,104)
        if i%8==7: [put(9,t+3+k*.25,n,.2,96+k*6) for k,n in enumerate((48,47,45,43))]
        if i%8==0: put(9,t,49,1.,92)
        if i in lead:
            u=t
            for m in lead[i].split():
                n,d=m.split('/'); d=float(d)
                if n!='r': put(4,u,N(n),d*.95,102); (put(5,u,N(n)-12,d*.9,72) if i>=16 else 0)
                u+=d
    prog={0:(33,104,64,20),1:(107,92,44,50),2:(106,74,86,40),3:(116,110,64,50),4:(77,112,64,70),5:(48,70,64,70),9:(16,96,64,30)}; tr=[]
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
