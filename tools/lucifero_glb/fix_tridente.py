# dopo reweight.py: tutto il manico del tridente sulla mano destra e via i triangoli che lo "cuciono"
# al resto del corpo (Hyper3D fonde la mesh in un pezzo solo: muovendo il tridente si stirerebbero)
import numpy as np, struct
V=np.load('V.npy'); N=np.load('N.npy'); UV=np.load('UV.npy'); F=np.load('F.npy').reshape(-1,3)
B=np.load('B4.npy').astype(np.int32); W=np.load('W4.npy').astype(np.float32)
RH=28
pa=np.array([-0.47,1.40,0.18]); pb=np.array([-0.10,0.03,0.265]); d=pa-pb; L=np.linalg.norm(d); u=d/L
t=np.clip((V-pb)@u,0,L); dist=np.linalg.norm(V-(pb+np.outer(t,u)),axis=1)
fist=np.linalg.norm(V-np.array([-0.32,0.93,0.24]),axis=1)<0.06
pole=(dist<0.032)&~fist
tines=(V[:,1]>1.33)&(V[:,0]<-0.33)&(V[:,2]>0.08)
tri=pole|tines
B[tri]=[RH,0,0,0]; W[tri]=[1,0,0,0]
wrh=(W*(B==RH)).sum(1)
ft=tri[F]; low=(wrh[F]<0.5)
bad=(ft.any(1)&low.any(1))
print('tridente',tri.sum(),'triangoli tolti',bad.sum())
F=F[~bad]
np.save('B5.npy',B); np.save('W5.npy',W)
with open('finale.bin','wb') as f:
    f.write(struct.pack('<II',len(V),len(F)*3))
    for a_ in [V.astype(np.float32),N.astype(np.float32),UV.astype(np.float32),B,W,F.astype(np.int32)]:
        bb=a_.tobytes(); f.write(struct.pack('<I',len(bb))); f.write(bb)
