# one cause per real hit: usage cause.py r13 r16
import os,glob,re,sys,collections
W=os.path.expandvars('%LOCALAPPDATA%/Madium/Workspace/')
C=collections.Counter(); ex=collections.defaultdict(list); dmg=collections.Counter(); good=0
for name in sys.argv[1:]:
  for f in sorted(glob.glob(W+"calrec_"+name+"_[0-9]*.txt")):
    ev=[l.rstrip("\n").split("\t") for l in open(f,encoding="utf-8",errors="replace") if l[0]!="#"]
    st={}; t0=float(ev[0][0]); last=-9; anim={}; press=-9; pcd=-9; hp=0
    for i,e in enumerate(ev):
        t=float(e[0]); k=e[1]; j=" ".join(e[1:])
        if k=="BEH": st[e[2]]=(e[3]=="1",t)
        if k=="CD" and e[2]=="Parry": pcd=t if e[3]=="1" else -9
        if k=="PRESS" and e[2]=="1": press=t
        if k=="ANIM" and e[2]!="ME" and ":" in e[4]: anim[e[2]]=(e[4],t)
        if k=="HP" and e[2]=="ME": hp=float(e[3])
        if k=="GEO" and e[2]=="Parry" and e[4]=="ME" or k=="GEO" and e[2]=="Hits" and e[4]=="ME" and "Block" in e[-1]: good+=1
        if k=="GEO" and e[2]=="Hits" and e[4]=="ME" and "Block" not in e[-1]:
            w=e[3]; a=anim.get(w,("?",-9)); on=lambda n:st.get(n,(False,0))[0] and t-st[n][1]>.03
            if e[-1]=="Guardbreak": c="guard broken by "+a[0]
            elif on("Guardbreak"): c="already guard broken"
            elif on("Stun") or on("TrueStun"): c="already stunned (chain)"
            elif st.get("Stun",(0,0))[0]==False and t-st.get("Stun",(0,-9))[1]<.12: c="just out of stun"
            elif on("Swing"): c="mid own swing"
            elif t-a[1]>1.3: c="no animation seen"
            elif t-press<.1: c="pressed too late (%s)"%a[0]
            elif t-press<.6: c="pressed, guard gone or wrong"
            else: c="no press (%s)"%a[0]
            C[c]+=1; dmg[c]+=hp; ex[c].append("%s+%.1f"%(f[-8:-4],t-t0))
print("defended",good,"hits",sum(C.values()))
for c,n in C.most_common(): print("%3d  dmg %5.0f  %s  %s"%(n,dmg[c],c," ".join(ex[c][:6])))
