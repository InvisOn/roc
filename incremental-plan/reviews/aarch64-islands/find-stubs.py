import sys
src=open(sys.path[0]+"/branches.py" if sys.path[0] else "branches.py").read().split("bad=0;")[0]
exec(src)
n=0;last=None
for i in range(len(w)-5):
    s=stub(base+4*i)
    if s:
        n+=1; a=base+4*i
        if last is None or a-last>40: print("run of stubs from",hex(a),where(a), "prev word %08x"%w[i-1])
        last=a
print(n)
