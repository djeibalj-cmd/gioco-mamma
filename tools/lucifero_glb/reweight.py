import numpy as np, json, struct
V=np.load('V.npy'); N=np.load('N.npy'); UV=np.load('UV.npy'); B=np.load('B.npy').astype(np.int64); W=np.load('W.npy').astype(np.float64); F=np.load('F.npy')
j=json.load(open('rig.json')); names=[b['name'] for b in j['bones']]
nb=len(names)
x,y,z=V[:,0],V[:,1],V[:,2]
n=len(V)
# pesi densi (n x ossa)
NB=nb+7
D=np.zeros((n,NB))
for k in range(B.shape[1]):
    np.add.at(D,(np.arange(n),B[:,k]),W[:,k])
def ss(e0,e1,v):
    t=np.clip((v-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def segdist(P,a,b):
    ab=b-a; t=np.clip(((P-a)@ab)/(ab@ab),0,1); return np.linalg.norm(P-(a+np.outer(t,ab)),axis=1),t
newb=[]
# ---- ali
WING=[('AlaSinistra', np.array([0.27,1.2,-0.03]), +1), ('AlaDestra', np.array([0.01,1.2,-0.03]), -1)]
tailmask=(y<0.85)&(z<-0.05)&(z>-0.17)&((np.abs(x-0.14)<0.25)|(y<0.5))
wing_all=(z<-0.025)&(y>0.4)&~tailmask
for i,(nm,root,sd) in enumerate(WING):
    side=(x-0.14)*sd>0
    m=wing_all&side
    a=ss(-0.025,-0.075,z)*m
    bi=nb+i
    D[m]*= (1-a[m])[:,None]
    D[m,bi]+=a[m]
    newb.append({'name':nm,'parent':names.index('Spine2'),'pos':root.tolist()})
    print(nm,m.sum())
# ---- coda
T=np.array([[0.13,0.80,-0.03],[0.04,0.62,-0.08],[-0.08,0.44,-0.10],[-0.25,0.32,-0.11],[-0.45,0.31,-0.11],[-0.70,0.47,-0.07]])
segs=[]
for k in range(5):
    d,t=segdist(V,T[k],T[k+1]); segs.append(d)
S=np.stack(segs,1)
m=tailmask
# pesi tra segmenti vicini: inverso della distanza alla quarta, solo i due piu' vicini
inv=1.0/(S[m]+0.01)**4
o=np.argsort(-inv,1)
w2=np.zeros_like(inv)
r=np.arange(m.sum())
w2[r,o[:,0]]=inv[r,o[:,0]]; w2[r,o[:,1]]=inv[r,o[:,1]]
w2/=w2.sum(1,keepdims=True)
a=ss(0.0,0.1,np.linalg.norm(V[m]-T[0],axis=1))
D[m]*=(1-a)[:,None]
for k in range(5):
    D[m,nb+2+k]+=a*w2[:,k]
    newb.append({'name':'Coda%d'%(k+1),'parent':names.index('Hips') if k==0 else nb+2+k-1,'pos':T[k].tolist()})
print('coda',m.sum())
# ---- tridente: tutto alla mano destra
pa=np.array([-0.47,1.40,0.18]); pb=np.array([-0.10,0.03,0.265])
d,t=segdist(V,pa+(pa-pb)*0.05,pb)
tri=((d<0.035)&(y<1.45))|((y>1.33)&(x<-0.33)&(z>0.08))
hand=names.index('RightHand')
# niente dita/pugno nel tridente: lascio i vertici entro 6 cm dalla mano come sono
hp=np.array(j['bones'][hand]['grest_o'])
fist=np.linalg.norm(V-np.array([-0.32,0.93,0.24]),axis=1)<0.065
tri&=~fist
D[tri]=0; D[tri,hand]=1
print('tridente',tri.sum())
# ---- 4 pesi per vertice
o=np.argsort(-D,1)[:,:4]
w=np.take_along_axis(D,o,1)
w/=w.sum(1,keepdims=True)
np.save('B4.npy',o.astype(np.int32)); np.save('W4.npy',w.astype(np.float32))
json.dump(newb,open('nuove_ossa.json','w'),indent=1)
# file per Godot
with open('finale.bin','wb') as f:
    f.write(struct.pack('<II',n,len(F)*3))
    for a_ in [V.astype(np.float32),N.astype(np.float32),UV.astype(np.float32),o.astype(np.int32),w.astype(np.float32),F.astype(np.int32)]:
        bb=a_.tobytes(); f.write(struct.pack('<I',len(bb))); f.write(bb)
dom=o[:,0]
for lab,mm in [('ali',wing_all),('coda',tailmask),('tridente',tri)]:
    c=np.bincount(dom[mm],minlength=NB); oo=np.argsort(-c)[:4]
    print(lab,[((names+[b['name'] for b in newb])[i],int(c[i])) for i in oo if c[i]>0])
