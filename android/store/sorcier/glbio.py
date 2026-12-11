import json,struct,numpy as np
def load(p):
    b=open(p,'rb').read(); l,t=struct.unpack('<II',b[12:20]); j=json.loads(b[20:20+l]); off=20+l; l2,t2=struct.unpack('<II',b[off:off+8]); return j,b[off+8:off+8+l2]
def qmat(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def local(n):
    M=np.eye(4)
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    R=qmat(n.get('rotation',[0,0,0,1])); S=np.diag(n.get('scale',[1,1,1]))
    M[:3,:3]=R@S; M[:3,3]=n.get('translation',[0,0,0]); return M
def world(j):
    nodes=j['nodes']; W={}
    def rec(i,P):
        W[i]=P@local(nodes[i])
        for c in nodes[i].get('children',[]): rec(c,W[i])
    for s in j['scenes'][0]['nodes']: rec(s,np.eye(4))
    return W
def accessor(j,b,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
    ct={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0)
    arr=np.frombuffer(b,dtype=ct,count=a['count']*n,offset=off)
    return arr.reshape(a['count'],n) if n>1 else arr
