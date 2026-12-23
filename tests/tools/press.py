# press -> Blocking delay by time since last release, and what follows an enemy feint
import os,glob,re,statistics as st
W=os.path.expandvars('%LOCALAPPDATA%/Madium/Workspace/')
rows=[];feints=[]
for f in sorted(glob.glob(W+"calrec_r*_[0-9]*.txt")):
    ev=[l.rstrip("\n").split("\t") for l in open(f,encoding="utf-8",errors="replace") if l[0]!="#"]
    lastoff=None; stun=False
    for i,e in enumerate(ev):
        t=float(e[0]); k=e[1]
        if k=="BEH" and e[2]=="Blocking" and e[3]=="0": lastoff=t
        if k=="PRESS" and e[2]=="1":
            d=None; why="none"
            for q in ev[i+1:]:
                dt=float(q[0])-t
                if dt>.4: break
                if q[1]=="BEH" and q[2]=="Blocking" and q[3]=="1": d=dt;break
                if q[1]=="PRESS" and q[2]=="0": why="released %.2f"%dt;break
                if q[1]=="BEH" and q[2] in("Stun","Guardbreak") and q[3]=="1": why="stunned";break
            sw=[q for q in ev[max(0,i-120):i] if q[1]=="BEH" and q[2]=="Swing"]
            rows.append((t-lastoff if lastoff else 99,d,why,bool(sw and sw[-1][3]=="1")))
        if k=="VP" and " ".join(e[2:]).startswith("Combat/Feint") and "Character=ME" not in " ".join(e[2:]):
            m=re.search(r"Character=(\w+)"," ".join(e[2:])); 
            if not m: continue
            w=m.group(1); pr=any(q[1]=="PRESS" and q[2]=="1" and -.4<float(q[0])-t<.05 for q in ev[max(0,i-150):i+30])
            out=None
            for q in ev[i+1:]:
                dt=float(q[0])-t
                if dt>1.2: break
                j=" ".join(q[1:])
                if q[1]=="GEO" and q[3][:8]==w and q[4]=="ME" and q[2]=="Hits": out=(dt,q[-1]);break
                if q[1]=="GEO" and q[2]=="Parry" and w in j: out=(dt,"Parry");break
            feints.append((pr,out))
for lo,hi in((0,.15),(.15,.3),(.3,.6),(.6,1.5),(1.5,99.1)):
    for sw in(False,True):
        r=[x for x in rows if lo<=x[0]<hi and x[3]==sw]
        if r:
            ok=[x[1] for x in r if x[1] is not None]
            print("since release %.2f-%.2f midswing=%s n=%d active=%d median=%s p90=%s fails=%s"%(lo,hi,sw,len(r),len(ok),ok and round(st.median(ok),3),ok and round(sorted(ok)[int(.9*len(ok))],3),{w.split()[0]:sum(1 for x in r if x[1] is None and x[2].startswith(w.split()[0])) for w in{x[2] for x in r}}))
for p in(True,False):
    r=[x[1] for x in feints if x[0]==p]; c={}
    for o in r: c[o[1] if o else "nothing"]=c.get(o[1] if o else "nothing",0)+1
    print("feint, we had pressed=%s n=%d"%(p,len(r)),c,"times",sorted(round(o[0],2) for o in r if o)[:40])
