import numpy as np, struct
def load(path='rig.bin', lod=1):
    b=open(path,'rb').read(); o=0
    n,k=struct.unpack('<II',b[o:o+8]); o+=8
    bufs=[]
    for i in range(5):
        L=struct.unpack('<I',b[o:o+4])[0]; o+=4; bufs.append(b[o:o+L]); o+=L
    print('buf sizes',[len(x) for x in bufs], 'n',n,'k',k)
    V=np.frombuffer(bufs[0],np.float32).reshape(n,3)
    N=np.frombuffer(bufs[1],np.float32).reshape(n,3)
    UV=np.frombuffer(bufs[2],np.float32).reshape(n,2)
    B=np.frombuffer(bufs[3],np.int32).reshape(n,k)
    W=np.frombuffer(bufs[4],np.float32).reshape(n,k)
    nl=struct.unpack('<I',b[o:o+4])[0]; o+=4
    lods=[]
    for i in range(nl):
        m=struct.unpack('<I',b[o:o+4])[0]; o+=4
        lods.append(np.frombuffer(b[o:o+m*4],np.int32)); o+=m*4
    I=lods[lod]
    used=np.unique(I); remap=np.full(n,-1,np.int64); remap[used]=np.arange(len(used))
    return V[used].copy(),N[used].copy(),UV[used].copy(),B[used].copy(),W[used].copy(),remap[I].reshape(-1,3)
