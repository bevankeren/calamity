# how old was the parry when it caught the hit
import os,glob
W=os.path.expandvars('%LOCALAPPDATA%/Madium/Workspace/'); A=[]
for f in sorted(glob.glob(W+"calrec_*_[0-9]*.txt")):
    on=None
    for l in open(f,encoding="utf-8",errors="replace"):
        if l[0]=="#": continue
        e=l.rstrip("\n").split("\t"); t=float(e[0])
        if e[1]=="BEH" and e[2]=="Parry" and e[3]=="1": on=t
        if e[1]=="GEO" and e[2]=="Parry" and e[4]=="ME" and on and t-on<.5: A.append(t-on)
A.sort(); n=len(A); print(n,"parries, under 0.10 s:",sum(a<.1 for a in A),"median %.3f"%A[n//2],[round(A[int(n*q)],3) for q in(.1,.25,.75,.9)])
