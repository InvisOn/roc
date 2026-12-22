import sys; sys.argv=[sys.argv[0],sys.argv[1]]
src=open(sys.path[0]+"/branches.py" if sys.path[0] else "branches.py").read().split("bad=0;")[0]
exec(src)
sm=[s for s in syms if s[2].startswith("roc__p") and s[1]<1<<20]
for s in sm:
    print(s[2][:14],hex(s[0]),hex(s[1]))
    for a in range(s[0],s[0]+s[1],4):
        x=w[(a-base)//4]
        if x>>26==0x25:
            t=a+4*sx(x&0x3ffffff,26); print("   BL",hex(a),"->",hex(t),where(t),stub(t))
i=(0x46c246c4-base)//4 if "6-29200" in f else None
if i:
    print("island branch len",(w[i]&0x3ffffff)*4)
    a=0x46c246c8
    while a<0x46c24930:
        s=stub(a)
        if not s: print("?",hex(a)); break
        print(hex(a),s[0],where(s[1]) if s[1]!=a else "unused"); a+=12 if s[0]=="linked" else 20
