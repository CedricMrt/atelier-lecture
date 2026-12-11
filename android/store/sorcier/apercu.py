import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
from glbio import *

def render(path, out, pose_deg=None, views=((0,0),(35,0),(90,0),(180,0)), title='', xlim=(-.95,.95), ylim=(-.05,1.75), size=(3.6,6.4), dpi=130):
    j,b=load(path); nodes=j['nodes']; sk=j['skins'][0]['joints']
    ibm=accessor(j,b,j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)  # colonnes -> ligne
    # monde au repos puis posé (rotation autour de l'axe Z du monde, au pivot de l'os)
    def pose_world():
        Wp={}
        def rec(i,P):
            Wp[i]=P@local(nodes[i])
            name=nodes[i].get('name')
            if pose_deg and name in pose_deg:
                piv=Wp[i][:3,3].copy(); ax,ang=pose_deg[name]; a=np.radians(ang)
                K=np.zeros((3,3)); 
                R=np.eye(3)
                if ax=='z': R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
                if ax=='x': R=np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
                T=np.eye(4); T[:3,:3]=R; T[:3,3]=piv-R@piv
                Wp[i]=T@Wp[i]
            for c in nodes[i].get('children',[]): rec(c,Wp[i])
        for s in j['scenes'][0]['nodes']: rec(s,np.eye(4))
        return Wp
    Wp=pose_world()
    skin_mats=np.array([Wp[i]@np.linalg.inv(world(j)[i]) for i in sk])   # pose * inverse(repos)
    tris=[];cols=[];nors=[]
    for m in j['meshes']:
        for pr in m['primitives']:
            at=pr['attributes']; pos=accessor(j,b,at['POSITION']); nor=accessor(j,b,at['NORMAL'])
            col=accessor(j,b,at['COLOR_0']) if 'COLOR_0' in at else np.ones((len(pos),4))
            jt=accessor(j,b,at['JOINTS_0']).astype(int); wt=accessor(j,b,at['WEIGHTS_0'])
            if 'emissiveFactor' in j['materials'][pr['material']]: col=np.tile(np.array([.9,.1,.1,1]),(len(pos),1))
            ph=np.c_[pos,np.ones(len(pos))]
            M=sum(wt[:,k,None,None]*skin_mats[jt[:,k]] for k in range(4))
            P=np.einsum('nij,nj->ni',M,ph)[:,:3]
            N=np.einsum('nij,nj->ni',M[:,:3,:3],nor)
            tris.append(P.reshape(-1,3,3)); nors.append(N.reshape(-1,3,3).mean(1)); cols.append(col.reshape(-1,3,4)[:,0,:3])
    T=np.concatenate(tris); N=np.concatenate(nors); C=np.concatenate(cols)
    N/= np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    fig,axs=plt.subplots(1,len(views),figsize=(size[0]*len(views),size[1]),dpi=dpi)
    for ax,(az,el) in zip(np.atleast_1d(axs),views):
        a=np.radians(az); R=np.array([[np.cos(a),0,-np.sin(a)],[0,1,0],[np.sin(a),0,np.cos(a)]])  # tourne autour de Y
        Tp=T@R.T; Np=N@R.T
        light=np.array([-.35,.55,.75]); light/=np.linalg.norm(light)
        sh=np.clip(Np@light,0,1)*.65+.35
        # linéaire -> sRGB approx
        base=np.clip(C,0,1)**(1/2.2)
        face=np.clip(base*sh[:,None],0,1)
        depth=Tp[:,:,2].mean(1)
        order=np.argsort(depth)
        keep=Np[:,2]>-0.999  # tout garder (double face) : on trie seulement
        polys=Tp[order][:,:,:2]
        pc=PolyCollection(polys,facecolors=face[order],edgecolors=face[order],linewidths=.25)
        ax.add_collection(pc); ax.set_xlim(*xlim); ax.set_ylim(*ylim); ax.set_aspect('equal'); ax.axis('off')
        ax.set_facecolor('#d9dde3')
        ax.set_title({0:'face',35:'3/4',90:'profil',180:'dos'}.get(az,str(az)),fontsize=9)
    fig.patch.set_facecolor('#d9dde3')
    if title: fig.suptitle(title,fontsize=10)
    fig.tight_layout(); fig.savefig(out,facecolor=fig.get_facecolor()); plt.close(fig)

if __name__=='__main__':
    path=sys.argv[1]
    arms={'upperarm.l':('z',-72),'upperarm.r':('z',72)}
    render(path,'prev_arms_down.png',arms,title='Bras baissés (pose du jeu)',xlim=(-.55,.55),ylim=(-.03,1.72),size=(3.0,5.6),dpi=140)
    render(path,'prev_haut.png',arms,views=((0,0),(35,0),(90,0)),xlim=(-.4,.4),ylim=(.85,1.62),size=(4.2,4.4),dpi=170,title='Haut du corps')
    render(path,'prev_bas.png',arms,views=((0,0),(35,0),(90,0)),xlim=(-.4,.4),ylim=(-.02,.9),size=(4.2,4.9),dpi=150,title='Bas du corps')
