import numpy as np,json,struct,zlib,xatlas
from lib import *
from PIL import Image
def pack(parts,S=2048,charts=None,dens=None):
    """그림 자리를 나누고 칠한다. tile=(w,h)인 부품은 제 uv를 그대로 쓴다. 반환: 그림, 부품마다 uv"""
    tiles=[p for p in parts if p.atlas]; x=y=rowh=0; pos={}
    for p in sorted(tiles,key=lambda p:-p.atlas[1]):
        key=p.atlas[2] if len(p.atlas)>2 else id(p)
        if key in pos: continue
        w,h=p.atlas[:2]
        if x+w>S: x=0; y+=rowh; rowh=0
        pos[key]=(x,y,w,h); x+=w; rowh=max(rowh,h)
    top=y+rowh; rest=[p for p in parts if not p.atlas]; UV=[None]*len(parts)
    groups={}
    for p in tiles: groups.setdefault(p.atlas[2] if len(p.atlas)>2 else id(p),[]).append(p)
    for k,g in groups.items():
        x0,y0,w,h=pos[k]; u=np.concatenate([p.uv for p in g]); lo,hi=u.min(0),u.max(0)
        for p in g: UV[parts.index(p)]=(np.array([x0+4,y0+4])+(p.uv-lo)/np.maximum(hi-lo,1e-9)*np.array([w-8,h-8]))/S
    if rest:
        at=xatlas.Atlas()
        for p in rest: at.add_mesh((p.P*getattr(p,'dens',1.)).astype(np.float32),p.F.astype(np.uint32),p.sn.astype(np.float32) if p.sn is not None else None)
        co=xatlas.ChartOptions(); co.max_iterations=2; co.max_cost=3.; lo,hi=60.,3000.
        first=True
        for it in range(9):
            po=xatlas.PackOptions(); mid=(lo*hi)**.5; po.texels_per_unit=mid; po.resolution=S; po.padding=5; po.bilinear=True; po.rotate_charts=True
            at.generate(chart_options=co,pack_options=po) if first else at.generate(chart_options=co,pack_options=po)
            if at.atlas_count==1: lo=mid
            else: hi=mid
        po.texels_per_unit=lo; at.generate(chart_options=co,pack_options=po); print('texel/unit',int(lo),'atlas',at.width,at.height,at.atlas_count,'charts',at.chart_count)
        for i,p in enumerate(rest):
            vm,F,uv=at[i]; vm=vm.astype(int)
            for k in ('P','bones','w','uv','ink','sn','inkn','gloss','extra'):
                if getattr(p,k,None) is not None: setattr(p,k,getattr(p,k)[vm])
            p.morph={k:v[vm] for k,v in p.morph.items()}; p.F=F.astype(int); uv=uv*np.array([at.width,at.height])
            UV[parts.index(p)]=uv/S
    H=top+(S if rest else 0); img=np.zeros((S*H,4),np.float32); img[:,3]=.5; done=np.zeros(S*H,bool)
    for i,p in enumerate(parts):
        if p.paint is None: continue
        u=UV[i][p.F].reshape(-1,6); T,B=rast(u,S,2.5 if not p.atlas else 6.); k=np.where(T>=0)[0]
        t=T[k]; b=B[k]; w=np.stack([1-b[:,0]-b[:,1],b[:,0],b[:,1]],1)
        f=p.F[t]; g=lambda A: (A[f]*w[:,:,None]).sum(1)
        P=g(p.P); N=nrm(g(p.sn)); uv0=g(p.uv) if p.uv is not None else None
        q=(k//S+(0 if p.atlas else top))*S+k%S; img[q]=p.paint(P,N,uv0,None); done[q]=True
    # 비어 있는 자리는 가까운 색으로 채워, 줄여 볼 때 검은 티가 새지 않게 한다
    import cv2; lab=cv2.distanceTransformWithLabels((~done).astype(np.uint8).reshape(H,S),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)[1].ravel(); idx=np.zeros((lab.max()+1,3),np.float32); idx[lab[done]]=img[done,:3]; img[~done,:3]=idx[lab[~done]]; img[~done,3]=np.where(np.arange(S*H)[~done]<top*S,0.,.5)
    print('그림',S,H)
    for i,p in enumerate(parts): UV[i]=np.stack([UV[i][:,0],(UV[i][:,1]*S+(0 if p.atlas else top))/H],1)
    return (np.clip(img,0,1)*255+.5).astype(np.uint8).reshape(H,S,4),UV
def snap(A,b): return np.round(np.asarray(A)*2.**b)/2.**b   # 끝자리를 0으로 만들어 잘 눌리게 한다
def lods(P,F):
    """멀리서 쓸 성긴 면: 꼭짓점은 그대로 두고 면만 줄인다. 반환: [(어긋난 길이, 면)]"""
    import meshoptimizer as mo; I=F.astype(np.uint32).ravel().copy(); V=P.astype(np.float32).copy(); out=[]; k=float(mo.simplify_scale(V))
    for q in (.42,.16):
        d=np.zeros_like(I); e=np.zeros(1,np.float32); n=mo.simplify(d,I,V,target_index_count=int(len(I)*q)//3*3,target_error=.05,result_error=e); d=d[:n]
        if len(d)<(len(out[-1][1]) if out else len(I))*.85: out.append((max(float(e[0])*k,.0008),d.astype(np.int32)))
    return out
def write(models,path,rigs={}):
    """models: {이름: (parts, UV목록, 재질표)}"""
    raw=bytearray(); book={}
    for id,(parts,UV) in models.items():
        n=0; F=[]; V=[]; at=len(raw)
        for p in parts: F.append(p.F+n); n+=len(p.P)
        cat=lambda g: np.concatenate([g(p) for p in parts])
        P=cat(lambda p:p.P); N=cat(lambda p:p.sn); T=cat(lambda p:np.concatenate([p.inkn if p.inkn is not None else p.sn,np.ones((len(p.P),1))],1)); F=np.concatenate(F)
        col=cat(lambda p: np.stack([np.full(len(p.P),p.kind/32*255),np.clip(p.ink,0,1)*255,np.clip(getattr(p,'gloss',np.zeros(len(p.P))),0,1)*255,np.clip(getattr(p,'extra',np.zeros(len(p.P))),0,1)*255],1)); W=cat(lambda p:p.w); B=cat(lambda p:p.bones)
        W=snap(W/W.sum(1,keepdims=True),7); W[:,0]+=1-W.sum(1)
        for A,t in ((snap(P,13),'<f4'),(snap(N,9),'<f4'),(snap(T,7),'<f4'),(snap(np.concatenate(UV),13),'<f4'),(snap(np.round(col)/255,12),'<f4'),(B,'<i4'),(W,'<f4'),(F[:,::-1],'<i4')): raw+=A.astype(t).tobytes()
        Ls=lods(P,F[:,::-1])
        for e,d in Ls: raw+=d.astype('<i4').tobytes()
        keys=sorted({k for p in parts for k in p.morph})
        for k in keys:
            d=cat(lambda p: p.morph.get(k,np.zeros((len(p.P),3)))); i=np.where(abs(d).max(1)>1e-5)[0]; raw+=struct.pack('<I',len(i))+i.astype('<i4').tobytes()+snap(d[i],14).astype('<f4').tobytes()
        book[id]=dict(at=at,v=n,box=[round(float(x),3) for x in (*P.min(0),*P.max(0))],i=F.size,lod=[[round(e,5),len(d)] for e,d in Ls],keys=keys,rig=[list(map(float,q)) for q in rigs.get(id) or []]); print(id,'v',n,'tri',len(F),'morph',len(keys))
    h=json.dumps(dict(size=len(raw),cast=book)).encode(); z=zlib.compress(bytes(raw),9); open(path,'wb').write(struct.pack('<I',len(h))+h+z); print('bytes',len(z))
