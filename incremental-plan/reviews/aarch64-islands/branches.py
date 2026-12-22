# usage: branches.py <elf> : lists the big functions, every BL in or into them, and the island
# stubs (ADRP/ADD/BR or ADR/MOVZ/MOVK/ADD/BR) that BLs go to. Decodes A64 words from .text.roc.
import subprocess,sys,array,bisect
B="/usr/lib/llvm-22/bin/"; f=sys.argv[1]
sec=[l.split("]")[1].split() for l in subprocess.run([B+"llvm-readelf","-SW",f],capture_output=True,text=True).stdout.splitlines() if "]" in l and ".text.roc" in l][0]
base,off,size=int(sec[2],16),int(sec[3],16),int(sec[4],16)
with open(f,"rb") as h: h.seek(off); raw=h.read(size)
w=array.array("I",raw[:size//4*4])
syms=[]
for l in subprocess.run([B+"llvm-nm","-S","-n",f],capture_output=True,text=True).stdout.splitlines():
    p=l.split()
    if len(p)==4 and p[2] in "tT": syms.append((int(p[0],16),int(p[1],16),p[3]))
    elif len(p)==3 and p[1] in "tT": syms.append((int(p[0],16),0,p[2]))
starts=[s[0] for s in syms]
def name(a):
    i=bisect.bisect_right(starts,a)-1
    if i<0: return hex(a)
    s=syms[i]; return s[2][-34:]+("+0x%x"%(a-s[0]) if a!=s[0] else "")
big={s[0]:"big%d"%i for i,s in enumerate([s for s in syms if s[1]>1<<20])}
sx=lambda v,b: v-(1<<b) if v>>(b-1) else v
def stub(a):
    i=(a-base)//4
    if not 0<=i<len(w)-5: return None
    if w[i]&0x9f00001f==0x90000010 and w[i+1]&0xffc003ff==0x91000210 and w[i+2]==0xd61f0200:
        imm=sx((((w[i]>>5)&0x7ffff)<<2)|((w[i]>>29)&3),21)
        return "linked", ((a>>12)+imm<<12)+((w[i+1]>>10)&0xfff)
    if w[i]&0x9f00001f==0x10000010 and w[i+3]==0x8b110210 and w[i+4]==0xd61f0200:
        lo=(w[i+1]>>5)&0xffff; hi=(w[i+2]>>5)&0xffff
        return "local", a+sx(lo|hi<<16,32)
    return None
def where(a):
    for s in syms:
        if s[0] in big and s[0]<=a<s[0]+s[1]: return "%s+0x%x"%(big[s[0]],a-s[0])
    return name(a)
for a in sorted(big): print(big[a],hex(a),"offset %.2f MiB"%((a-base)/2**20))
bad=0; used={}
for i,x in enumerate(w):
    if x>>26!=0x25: continue
    a=base+4*i; t=a+4*sx(x&0x3ffffff,26); s=stub(t); wa=where(a); d=(t-a)/2**20
    if s: used[t]=s
    if wa.startswith("big") or t in big or (s and s[1] in big) or (s and abs(d)>20):
        fin=s[1] if s else t
        print("BL %s (offset 0x%x) -> 0x%x %.3f MiB away%s => %s"%(wa,a-base,t-base,d," via %s stub"%s[0] if s else "",where(fin)))
print("stubs reached by a BL:",len(used),"linked:",sum(v[0]=="linked" for v in used.values()))
