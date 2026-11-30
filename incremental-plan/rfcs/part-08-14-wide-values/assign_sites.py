#!/usr/bin/env python3
"""Assign every unwritten arm32 arm and wide-width use in LirCodeGen.zig to the
PR that owns it. Usage: assign_sites.py <LirCodeGen.zig> <out.tsv>
Fails if a site has no owner or a rule matches nothing. Reads source text; the
call graph is by name, so it is an estimate (it can miss function values and
add edges for names that only look like calls)."""
import re, sys, collections
L = open(sys.argv[1]).read().split('\n')
PATTERN = re.compile(r'widths\.(wide64_width|scalar_width|scalar_bits)\b')
fn, start, body, sites = None, {}, collections.defaultdict(list), []
for i, l in enumerate(L, 1):
    m = re.match(r'^(?: {8}|)(?:pub )?(?:inline )?fn (\w+)', l)
    if m: fn = m.group(1); start[fn] = i
    elif re.match(r'^ {4}return struct', l): fn = 'container'
    elif l.startswith('test "'): fn = None  # a test is not part of the function before it
    if fn: body[fn].append(l)
    if '@compileError("arm32' in l: sites.append((i, fn, 'arm'))
    for m in PATTERN.finditer(l): sites.append((i, fn, m.group(1)))

P = {}
def own(pr, names):
    for n in names.split():
        assert n not in P, n
        P[n] = pr
own('part 17', '''materializeVectorConstant emitSimdSplatFromGeneral generateSimdGetLane
 generateSimdRearrange generateSimdTableLookup generateSimdConcatShift emitSimdWiden
 generateSimdMultiply generateSimdWidthChange generateSimdDot generateSimdBitmask
 generateSimdShift generateSimdRoundedShift generateSimdSum emitSimdClmulBaseline
 generateSimdClmul simdArgParts emitBasicSimdVector''')
own('part 9', '''emitCheckedI64Mul emitCheckedIntMul emitCheckedSignedMinDivOverflow
 emitCheckedSignedMinRemainderZero emitCheckedU64Mul emitCheckedZeroDenominator
 emitIntMulOverflowFlag emitNarrowIntRangeCheck emitNarrowIntRangeFlag generateIntBinop
 storeWideScalarToStackOffset normalizeIntegerWidthInReg''')
# N-101: part 9's commit 2 uses normalizeIntegerWidthInReg.
# N-100: part 9's second PR has unary operations, bit counts, conversions and floats.
own('part 10', '''callFloatBinaryBuiltin callFloatUnaryBuiltin emitClz64 emitCtz64 emitNormalizeNanBitsInReg
 emitPopcount64 emitPopcount64Swar generateBitCountScalar generateFloatBinop
 signExtendGeneral''')
own('part 11', '''bindPendingI128OverflowResult generateI128Binop
 callI128PartsToFloat callDecBinary callI128MulWithOverflow emitCheckedI128ZeroDenominator
 emitCheckedI128SignedMinDivOverflow emitCheckedI128SignedMinRemainderZero callI128DivRem
 callI128Mod callI128Shift generateBitCount128 decScaleParts getI128Parts emitSignExtendHighReg
 generateI128Equality generateI128Comparison generateAbsDiff128 storeI128ToMem''')
own('part 13', '''callStr1U64ToByte generateBuiltinInternalRcHelperBody emitZstListWithCapacity
 emitBoundZstCapacity emitZstListReserving emitZstListGrownBy emitZstSublist emitZstDropAt
 emitSizedCopy emitDynListItemAddr emitDynListGetUnsafe emitDynListWriteUnsafe generateDynFrameAlloc
 generateDyn generateDynElemLowLevel ensureValueOnStackForRc emitReleaseDynRegion
 emitBuiltinInternalRcHelperStr emitSaturatingSub''')
own('part 8', '''container boolRetReg ensureStableLocationsForStmtLocals loadAndMaskDiscriminant
 storeDiscriminant storeDiscriminantToPtr emitSizedLoadStack emitValueLoadStack emitSizedLoadMem
 emitSizedStoreMem emitCallToOffset repatchInternalCalls emitInternalCodeAddress emitPendingProcAddress
 emitPendingRcCall emitPendingRcAddrKey
 generateDiscriminantAccess emitTailBlockAddress emitLoadImm
 emitCmpImm emitJumpIfNotEqual emitJumpIfEqual computePassByPtrPlan emitCallToLinkedProc
 emitPendingCallToProc moveToReg spillArgToStack ensureOnStack ensureInGeneralReg
 materializeF32BitsInGeneralReg ensureInFloatReg copyBytesToStackOffset
 emitLoad emitStore emitLoadW8 emitLoadW16 emitStoreW8 emitStoreW16 emitLoadStackW8 emitLoadStackW16
 emitShiftImm emitShiftReg emitAddImm emitAddPtrImmAny emitSubImm emitSetCond emitLeaStack
 emitAddStackPtr emitStoreToPtr emitStoreStackW8 emitStoreStackW16 emitStoreScalarToPtr
 emitStoreFloatToMem patchCallTarget patchInternalCodeAddress
 callArgBlock emitSubStackPtr freezeCallArg placeCallArguments
 markCallerStackArgBaseUsed callerStackArgBaseReg bindProcParams
 moveOneRegToReturn copyResultToReturnPointer copyValueToPointer
 emitPendingMessageAddress emitTrap
 emitEntryIncomingStackCopies emitJumpPlaceholder appendAssembledRegion
 queueAssembledSymbolicRef codeRefVeneer registerAssembledRefVeneer patchAssembledRef
 appendAssembledRelocation excerptRelocations normalizeExcerptRefSite
 normalizeExcerptCode finishImage ''')
# part 8's D3: plumbing in functions that first compile in a later PR goes there.
# Part 11's D5: hashing, returns and entry points are part 12.
own('part 12', '''bindScalarIn generateEntrypointBodyCAbi moveToReturnRegisterWithLayout saveCallReturnValue storeResultToSavedPtr''')
own('part 13', '''compileRcHelperCallable generateCode generateEntrypointWrapper generateTailCall maybeDrainRcHelpers''')
own('part 14', '''compileAllProcSpecs compileProcSpec compileProcSpecsInOrder generateCAbiCall generateStmt''')
# Needs new UnitImage reference kinds, which linkers and the loader also read.
own('part 14', 'codeRefEdges')
# Needs an arm32 text relocation for a data field (N-88).
own('part 14', 'emitRelocatableExpectSite')
# part 9's D1: these call 128-bit code. N-94: the hashing functions stay together.
own('part 11', '''generateIntTryConversion emitCheckedSignedLowestValue generateNumAbs generateAbsDiff''')
own('part 12', 'hasherStateReg')
# Functions whose sites belong to several PRs: (function, first, last, PR).
R = [('generateLowLevel', 2034, 2034, 'part 13'), ('generateLowLevel', 2062, 2062, 'part 13'),
     ('generateLowLevel', 2216, 2221, 'part 13'), ('generateLowLevel', 2329, 2414, 'part 13'),
     ('generateLowLevel', 2749, 3054, 'part 10'), ('generateLowLevel', 3138, 3313, 'part 11'),
     # N-114: 128-bit negation and bitwise not go with part 11's 128-bit code.
     ('generateLowLevel', 4244, 4261, 'part 11'), ('generateLowLevel', 4269, 4269, 'part 10'),
     ('generateLowLevel', 4284, 4291, 'part 11'), ('generateLowLevel', 4299, 4460, 'part 10'), ('generateLowLevel', 4596, 4597, 'part 9'),
     ('moveToReturnRegisterWithLayout', 20717, 20733, 'part 12'),
     ('moveToReturnRegisterWithLayout', 20833, 20892, 'part 12'),
     ('saveCallReturnValue', 19726, 19727, 'part 12')]
used, hit, out = set(), set(), []
for i, f, kind in sites:
    ranges = [r for r in R if r[0] == f and r[1] <= i <= r[2]]
    assert len(ranges) <= 1, (i, f)
    if ranges: pr = ranges[0][3]; hit.add(ranges[0])
    else:
        assert f in P, f'no owner: {f} line {i}'
        pr = P[f]; used.add(f)
    out.append((i, f, kind, pr))
assert set(R) == hit, ('range matches nothing', set(R) - hit)
assert set(P) == used, ('rule matches nothing', set(P) - used)
with open(sys.argv[2], 'w') as o:
    o.write('line\tfunction\tkind\towner\n')
    for r in out: o.write('\t'.join(map(str, r)) + '\n')
c = collections.Counter((pr, 'arm' if k == 'arm' else 'use') for _, _, k, pr in out)
PRS = ['part 8', 'part 9', 'part 10', 'part 11', 'part 12', 'part 13', 'part 14', 'part 17']
for pr in PRS:
    print(f"{pr}: arms={c[pr,'arm']} uses={c[pr,'use']} functions={len({f for _, f, _, p in out if p == pr})}")
print('total', sum(v for (p, k), v in c.items() if k == 'arm'), sum(v for (p, k), v in c.items() if k == 'use'))
# What can be compiled once each PR is done: a function and all it calls.
names = set(start)
text = {f: '\n'.join(re.sub(r'//.*', '', l) for l in b) for f, b in body.items()}
calls = {f: {n for n in re.findall(r'\b(\w+)\s*\(', t) if n in names and n != f} for f, t in text.items()}
own_prs = collections.defaultdict(set)
for _, f, _, pr in out: own_prs[f].add(pr)
def reach(f):
    seen, todo = {f}, [f]
    while todo:
        for n in calls.get(todo.pop(), ()):
            if n not in seen: seen.add(n); todo.append(n)
    return seen
need = {f: set().union(*(own_prs.get(g, set()) for g in reach(f))) for f in own_prs if f != 'container'}
done = set()
for pr in PRS:
    done.add(pr)
    # From part 14, a SIMD operation reports an error, so it needs no part 17 code.
    if pr == 'part 14': done.add('part 17')
    mine = [f for f in need if pr in own_prs[f]]
    ready = sorted(f for f in mine if need[f] <= done)
    print(f"\n{pr}: {len(ready)} of {len(mine)} functions with its sites can be compiled when it is done")
    if pr == 'part 8':
        late = sorted(set(mine) - set(ready))
        ready_part_8 = ready
        assert not late, ("part 8's D3: first compile later", late)
arms = collections.Counter(f for _, f, k, pr in out if k == 'arm' and pr == 'part 8')
uses = collections.Counter(f for _, f, k, pr in out if k != 'arm' and pr == 'part 8')
print(f"\npart 8 functions that compile in part 8: {len(ready_part_8)} functions, arms={sum(arms[f] for f in ready_part_8)} uses={sum(uses[f] for f in ready_part_8)}")
print(f"part 8 functions that first compile later: {len(late)} functions, arms={sum(arms[f] for f in late)} uses={sum(uses[f] for f in late)}")
for f in late:
    done = set(); first = '?'
    for pr in PRS:
        done.add(pr)
        if pr == 'part 14': done.add('part 17')
        if need[f] <= done: first = pr; break
    print(f"  {f}: arms={arms[f]} uses={uses[f]} first compiles in {first}; needs {' '.join(sorted(need[f]))}")
