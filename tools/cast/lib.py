import json,struct,io,zlib,numpy as np,ctypes,subprocess,os
from PIL import Image
class Base:
    """base.npz: CC0로 공개된 VRoid 견본 모델에서 쓰는 부분만 덜어 둔 것"""
    def __init__(s,path): s.d=np.load(path); s.m=json.loads(bytes(s.d['meta']))
    def rest(s): return {k:np.array(v) for k,v in s.m['rest'].items()},{int(k):v for k,v in s.m['own'].items()}
    def img(s,i): return Image.open(io.BytesIO(bytes(s.d[f'I{i}']))).convert('RGBA')
    def prims(s):
        for n,q in enumerate(s.m['prims']): yield dict(q,F=s.d[f'{n}F'].astype(int),**{k:s.d[f'{n}{k}'] for k in ('P','UV','W','J')},T={int(k[len(str(n))+1:]):s.d[k] for k in s.d.files if k.startswith(f'{n}T')})
C='''
#include <math.h>
/* uv 공간에 삼각형을 칠한다: out은 텍셀마다 (삼각형 번호, b1, b2). pad: 가장자리 여유 */
void rast(int nt,const float*uv,int S,float pad,int*tri,float*bar){for(int t=0;t<nt;t++){const float*q=uv+t*6;float ax=q[0]*S,ay=q[1]*S,bx=q[2]*S,by=q[3]*S,cx=q[4]*S,cy=q[5]*S;
 float d=(bx-ax)*(cy-ay)-(cx-ax)*(by-ay);if(fabsf(d)<1e-9)continue;int x0=fmaxf(0,floorf(fminf(ax,fminf(bx,cx))-pad)),x1=fminf(S-1,ceilf(fmaxf(ax,fmaxf(bx,cx))+pad)),y0=fmaxf(0,floorf(fminf(ay,fminf(by,cy))-pad)),y1=fminf(S-1,ceilf(fmaxf(ay,fmaxf(by,cy))+pad));
 for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float v=((px-ax)*(cy-ay)-(cx-ax)*(py-ay))/d,w=((bx-ax)*(py-ay)-(px-ax)*(by-ay))/d,u=1-v-w;float m=fminf(u,fminf(v,w));
  if(m<0){/* 바깥: 가장 가까운 점까지 거리 */ float la=hypotf(cx-bx,cy-by),lb=hypotf(cx-ax,cy-ay),lc=hypotf(bx-ax,by-ay);float ad=fabsf(d);float dist=fmaxf(u<0?-u*ad/la:0,fmaxf(v<0?-v*ad/lb:0,w<0?-w*ad/lc:0));if(dist>pad)continue;m=-dist-1e-3f;}else m=1;
  int i=y*S+x;if(tri[i]<0||m>bar[i*3+2]){tri[i]=t;bar[i*3]=v;bar[i*3+1]=w;bar[i*3+2]=m;}}}}
'''
import tempfile; SO=os.path.join(tempfile.gettempdir(),'giwa_rast.so')
def clib():
    if not os.path.exists(SO): open(SO[:-2]+'c','w').write(C); subprocess.check_call('gcc -O3 -ffast-math -shared -fPIC -o '+SO+' '+SO[:-2]+'c -lm',shell=True)
    return ctypes.CDLL(SO)
def rast(uvt,S,pad=3.):
    uvt=np.ascontiguousarray(uvt,np.float32); T=np.full(S*S,-1,np.int32); B=np.zeros((S*S,3),np.float32); f=clib().rast; f.argtypes=[ctypes.c_int,ctypes.c_void_p,ctypes.c_int,ctypes.c_float,ctypes.c_void_p,ctypes.c_void_p]; f(len(uvt),uvt.ctypes.data,S,pad,T.ctypes.data,B.ctypes.data); return T,B
def nrm(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def weld(P,eps=2e-4): _,inv=np.unique(np.round(P/eps).astype(np.int64),axis=0,return_inverse=True); return inv.ravel()
def smooth_n(P,F,inv=None):
    """같은 자리의 꼭짓점은 같은 방향을 갖게 한 면 방향"""
    inv=weld(P) if inv is None else inv; a,b,c=P[F[:,0]],P[F[:,1]],P[F[:,2]]; n=np.cross(b-a,c-a); S=np.zeros((inv.max()+1,3))
    for k in range(3):
        u=nrm(P[F[:,(k+1)%3]]-P[F[:,k]]); v=nrm(P[F[:,(k+2)%3]]-P[F[:,k]]); ang=np.arccos(np.clip((u*v).sum(1),-1,1)); np.add.at(S,inv[F[:,k]],nrm(n)*ang[:,None])
    return nrm(S)[inv]
def relax(P,F,V,it,inv=None):
    """꼭짓점 값 V를 이웃과 섞는다"""
    import scipy.sparse as sp
    inv=weld(P) if inv is None else inv; m=inv.max()+1; f=inv[F]; e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); e=np.concatenate([e,e[:,::-1]]); A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(m,m)).tocsr(); A.data[:]=1; A=A+sp.eye(m); A=sp.diags(1/np.asarray(A.sum(1)).ravel())@A
    X=np.zeros((m,V.shape[1])); cnt=np.bincount(inv,minlength=m)[:,None]; np.add.at(X,inv,V); X/=cnt
    for _ in range(it): X=A@X
    return X[inv]
class Part:
    def __init__(s,P,F,bones,w,paint=None,uv=None,ink=1.,sn=None,name='',morph=None,T=0,inkn=None):
        s.P=np.asarray(P,float); s.F=np.asarray(F,int); s.bones=np.asarray(bones,int); s.w=np.asarray(w,float); s.paint=paint; s.uv=uv; s.ink=np.broadcast_to(np.asarray(ink,float),(len(P),)).copy(); s.sn=sn; s.name=name; s.morph=morph or {}; s.inkn=inkn; s.atlas=None
def one(P,b): n=len(P); B=np.zeros((n,4),int); B[:,0]=b; W=np.zeros((n,4)); W[:,0]=1; return B,W
def trim(P): # 쓰지 않는 꼭짓점 버리기
    u,inv=np.unique(P.F,return_inverse=True); P.F=inv.reshape(-1,3)
    for k in ('P','bones','w','uv','ink','sn','inkn'):
        if getattr(P,k) is not None: setattr(P,k,getattr(P,k)[u])
    P.morph={k:v[u] for k,v in P.morph.items()}; return P
