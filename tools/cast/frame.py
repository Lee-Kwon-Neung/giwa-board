"""사람 바탕(base.npz)을 이 게임의 뼈 자리와 비례로 옮긴다."""
import sys; from lib import *; from pack import *
HIP,CHEST,HEAD,AL,FL,HL,AR,FR,HR,TL,SL,OL,TR,SR,OR,SWING,COAT=range(17)
src=Base(os.path.join(os.path.dirname(os.path.abspath(__file__)),'base.npz')); R0,own=src.rest()
R=lambda p: np.stack([-np.asarray(p)[...,2],np.asarray(p)[...,1],np.asarray(p)[...,0]],-1).astype(float)
J0={k:R(v) for k,v in R0.items()}
J1=dict(neck=(0,1.13,0),head=(0,1.17,0),lua=(0,1.085,-.15),lla=(0,.9536,-.3448),lh=(0,.8305,-.5272),lul=(0,.71,-.085),lll=(.012,.4,-.112),lf=(0,.1,-.128))
MAP=dict(hips=HIP,spine=HIP,chest=CHEST,upperChest=CHEST,neck=CHEST,leftShoulder=CHEST,rightShoulder=CHEST,head=HEAD,leftEye=HEAD,rightEye=HEAD,jaw=HEAD,leftUpperArm=AL,leftLowerArm=FL,leftHand=HL,rightUpperArm=AR,rightLowerArm=FR,rightHand=HR,leftUpperLeg=TL,leftLowerLeg=SL,leftFoot=OL,leftToes=OL,rightUpperLeg=TR,rightLowerLeg=SR,rightFoot=OR,rightToes=OR)
def bone_of(h):
    if h in MAP: return MAP[h]
    return HL if h.startswith('left') else HR
def aim(a,b,c,d,g):
    """a에서 b로 가던 뼈를 c에서 d로 옮기는 변환. g는 굵기"""
    u=b-a; v=d-c; k=np.linalg.norm(v)/np.linalg.norm(u); u=u/np.linalg.norm(u); v=v/np.linalg.norm(v); w=np.cross(u,v); q=1+u@v; K=np.array([[0,-w[2],w[1]],[w[2],0,-w[0]],[-w[1],w[0],0]]); Q=np.eye(3)+K+K@K/q
    S=np.eye(3)*g+np.outer(u,u)*(k-g); return Q@S,c-Q@S@a
HEADK=1.17
def xf():
    X={}; ky=(1.13-.74)/(1.456-1.008); X[HIP]=X[CHEST]=(np.diag([.90,ky,1.0]),np.array([0,.74-1.008*ky,0]))
    X[HEAD]=(np.eye(3)*HEADK,np.array([.005,1.165,0])-J0['head']*HEADK)
    for s,(ua,la,h,ul,ll,f,U,L_,H,T_,S_,O) in {-1:('leftUpperArm','leftLowerArm','leftHand','leftUpperLeg','leftLowerLeg','leftFoot',AL,FL,HL,TL,SL,OL),1:('rightUpperArm','rightLowerArm','rightHand','rightUpperLeg','rightLowerLeg','rightFoot',AR,FR,HR,TR,SR,OR)}.items():
        m=lambda n: np.array(J1[n],float)*np.array([1,1,-s])
        X[U]=aim(J0[ua],J0[la],m('lua'),m('lla'),1.02); X[L_]=aim(J0[la],J0[h],m('lla'),m('lh'),1.04)
        A,_=aim(J0[la],J0[h],m('lla'),m('lh'),1.0); A=A/np.linalg.norm(A[:,2]) if False else nrm(A.T).T; X[H]=(A*1.22,m('lh')-A*1.22@J0[h])
        X[T_]=aim(J0[ul],J0[ll],m('lul'),m('lll'),.93); X[S_]=aim(J0[ll],J0[f],m('lll'),m('lf'),.95); X[O]=(np.eye(3)*1.1,m('lf')-J0[f]*1.1)
    return X
X=xf()
def bring(q,face=None):
    """꼭짓점을 옮기고 뼈 무게를 이 게임의 뼈로 바꾼다"""
    P=R(q['P']); b=np.vectorize(lambda j: bone_of(own[q['jt'][j]]))(q['J']); W=np.zeros((len(P),17)); np.add.at(W,(np.arange(len(P))[:,None],b),q['W'].astype(float)); W/=W.sum(1,keepdims=True)
    out=np.zeros_like(P)
    for i in range(17):
        k=W[:,i]>0
        if k.any(): A,t=X[i]; out[k]+=W[k,i:i+1]*(P[k]@A.T+t)
    o=np.argsort(-W,1)[:,:4]; return out,o,np.take_along_axis(W,o,1),P
