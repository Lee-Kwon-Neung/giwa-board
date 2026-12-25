#!/usr/bin/env python3
"""사람 동작 굽기: python tools/moves.py UAL1_Standard.glb UAL2_Standard.glb
Quaternius Universal Animation Library 1·2 Standard (CC0)에서 관절 자리만 뽑아 game/art/moves.bin으로 만든다.
앞은 +x, 위는 +y. 한 칸은 int16 세 개(1/8000 m)."""
import json, struct, sys, os, numpy as np
FPS=20
JO=['pelvis','spine_02','neck_01','Head','upperarm_l','lowerarm_l','hand_l','upperarm_r','lowerarm_r','hand_r','thigh_l','calf_l','foot_l','ball_l','thigh_r','calf_r','foot_r','ball_r']
TAKE=dict(walk='Walk_Loop',formal='Walk_Formal_Loop',jog='Jog_Fwd_Loop',sprint='Sprint_Loop',idle='Idle_Loop',talk='Idle_Talking_Loop',phone='Idle_TalkingPhone_Loop',arms='Idle_FoldArms_Loop',no='Idle_No_Loop',yes='Yes',dance='Dance_Loop',sit='Sitting_Idle_Loop',sittalk='Sitting_Talking_Loop',hit='Hit_Chest',knock='Hit_Knockback',jump='NinjaJump_Start',air='NinjaJump_Idle_Loop',land='NinjaJump_Land',throw='OverhandThrow',cast='Spell_Simple_Shoot',chest='Chest_Open',slide='Slide_Loop',crouch='Crouch_Idle_Loop',punch='Punch_Cross',lean='Idle_Rail_Loop',carry='Walk_Carry_Loop')
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n]),b[20+n+8:]
def acc(j,b,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(b,'<f4',a['count']*c,o).reshape(-1,c)
def mat(t,q,s):
    x,y,z,w=q; r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); m=np.eye(4); m[:3,:3]=r*np.array(s); m[:3,3]=t; return m
out=[]; blob=b''
lib={}
for p in sys.argv[1:]:
    j,b=load(p)
    for a in j['animations']: lib.setdefault(a['name'],(j,b,a))
for name,src in TAKE.items():
    j,b,a=lib[src]; N=j['nodes']; par={c:i for i,n in enumerate(N) for c in n.get('children',[])}; tr={}; end=0
    for c in a['channels']:
        s=a['samplers'][c['sampler']]; t=acc(j,b,s['input'])[:,0]; tr[(c['target']['node'],c['target']['path'])]=(t,acc(j,b,s['output'])); end=max(end,t[-1])
    ids=[next(i for i,n in enumerate(N) if n.get('name')==q) for q in JO]; n=max(2,int(round(end*FPS))+1); fr=np.zeros((n,len(JO),3))
    def val(i,k,t):
        d={'translation':[0,0,0],'rotation':[0,0,0,1],'scale':[1,1,1]}[k]; q=tr.get((i,k))
        if q is None: return np.array(N[i].get(k,d),float)
        ts,v=q; k1=min(np.searchsorted(ts,t,side='right'),len(ts)-1); k0=max(0,k1-1); f=0 if ts[k1]==ts[k0] else min(1,max(0,(t-ts[k0])/(ts[k1]-ts[k0]))); A,B=v[k0].astype(float),v[k1].astype(float)
        if k=='rotation':
            if A@B<0: B=-B
            C=A*(1-f)+B*f; return C/np.linalg.norm(C)
        return A*(1-f)+B*f
    for f in range(n):
        memo={}
        def world(i):
            if i in memo: return memo[i]
            m=mat(val(i,'translation',f/FPS),val(i,'rotation',f/FPS),val(i,'scale',f/FPS)); memo[i]=world(par[i])@m if i in par else m; return memo[i]
        for k,i in enumerate(ids): x,y,z=world(i)[:3,3]; fr[f,k]=(z,y,-x)
    fr[:,:,[0,2]]-=fr[0:1,0:1,[0,2]]*1.
    if src.endswith('Loop'): fr[:,:,[0,2]]-=(fr[:,0:1][:,:,[0,2]]-fr[0,0,[0,2]])*(1 if 'Walk' in src or 'Jog' in src or 'Sprint' in src else 0)
    q=np.clip(np.round(fr*8000),-32767,32767).astype('<i2').tobytes(); out.append(dict(n=name,at=len(blob),f=n,loop=src.endswith('Loop'))); blob+=q
    if name in('idle','walk','sit'): print(name,n,'골반',fr[0,0].round(2),'머리',fr[0,3].round(2),'왼손',fr[0,6].round(2))
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art'); h=json.dumps(dict(fps=FPS,joints=JO,clips=out),separators=(',',':')).encode()
open(root+'/moves.bin','wb').write(struct.pack('<I',len(h))+h+blob); print('moves',len(blob)//1024,'KB',len(out))
