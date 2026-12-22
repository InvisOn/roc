# usage: dis.py <elf> <hex address> <words> : disassemble words of .text.roc with llvm-mc
import subprocess,sys
B="/usr/lib/llvm-22/bin/"; f=sys.argv[1]; a=int(sys.argv[2],16); n=int(sys.argv[3])
sec=[l.split("]")[1].split() for l in subprocess.run([B+"llvm-readelf","-SW",f],capture_output=True,text=True).stdout.splitlines() if "]" in l and ".text.roc" in l][0]
with open(f,"rb") as h: h.seek(int(sec[3],16)+a-int(sec[2],16)); b=h.read(4*n)
out=subprocess.run([B+"llvm-mc","--disassemble","--triple=aarch64"],input=" ".join("0x%02x"%x for x in b),capture_output=True,text=True).stdout
for i,l in enumerate([l.strip() for l in out.splitlines() if l.strip() and not l.strip().startswith(".")]): print(hex(a+4*i),l)
