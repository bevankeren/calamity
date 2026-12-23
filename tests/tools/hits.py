# every hit and guard break in a recording: usage hits.py <name> [window]
import os,re,glob,sys
W=os.path.expandvars('%LOCALAPPDATA%/Madium/Workspace/'); win=float(sys.argv[2]) if len(sys.argv)>2 else .8
for f in sorted(glob.glob(W+"calrec_"+sys.argv[1]+"_*.txt")):
    ev=[l.rstrip("\n").split("\t") for l in open(f,encoding="utf-8",errors="replace") if l[0]!="#"]
    t0=float(ev[0][0]); seen=-9
    for e in ev:
        t=float(e[0]); j0=" ".join(e[1:])
        if not((e[1]=="VP" and "HitFlash" in j0 and "Character=ME" in j0 and re.search("Kind=(Hit|Heavy|GuardBreak)",j0)) or (e[1]=="HP" and e[2]=="ME" and float(e[3])>3)): continue
        if t-seen<.2: continue
        seen=t; print("== %s +%.1f"%(f[-8:-4],t-t0),j0[:80])
        for q in ev:
            dt=float(q[0])-t
            if -win<dt<.05:
                j=" ".join(q[1:])
                if re.search(r"Trail|PlaySound|Speak|STOP|ANIM ME| NT |Attacker=ME|By=ME|FB|HP \w+ [0-3]\.|Hits ME|Footst",j): continue
                print("  %.2f"%dt,j[:125])
