"""솔이와 파트너 네 단계를 굽는다: python tools/cast/bake.py [sol pal1 ...]  이름을 적으면 그것만 새로 만들고 나머지는 앞서 구운 것을 쓴다(임시 폴더).
필요한 것: pip install numpy scipy pillow opencv-python cairocffi scikit-image fast-simplification xatlas meshoptimizer, 그리고 gcc.
나오는 것: game/art/cast.bin과 cast_*.png"""
import sys; ALL=('sol','pal1','pal2','pal3','pal4')+tuple(f'p{i}' for i in range(11))+('box','light','phone','kick','vend','boss')
from pack import *; from PIL import Image; import importlib,pickle
import os,tempfile; HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,'..','..','game'); T=tempfile.gettempdir()
def main(only):
    M={}
    for id in ALL:
        f=f'{T}/cast_{id}.pkl'
        if id in only:
            if id=='sol': import sol; parts=sol.parts; img,UV=pack(parts,2048); rig=None
            elif id[1:].isdigit(): import people; parts=people.build(id); img,UV=pack(parts,768); rig=None
            elif id in ALL[-6:]: import monsters; b=monsters.build(id); img,UV=b.done(b.size); parts=b.parts; rig=b.rig
            else: b=importlib.import_module(id).build(); img,UV=b.done(int(b.__dict__.get('size',1536))); parts=b.parts; rig=b.rig
            Image.fromarray(img).save(f'{GAME}/art/cast_{id}.png'); M={}
            for p in parts: p.paint=None
            pickle.dump((parts,UV,rig),open(f,'wb'))
    import os; A={}; R={}
    for id in ALL:
        f=f'{T}/cast_{id}.pkl'
        if os.path.exists(f): p,u,r=pickle.load(open(f,'rb')); A[id]=(p,u); R[id]=r
    write(A,GAME+'/art/cast.bin',R)
main(sys.argv[1:] or ALL)
