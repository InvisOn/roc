"""Derive every non-trivial expected value in the arm32 gap packages.

Run with `python3 -I derive.py`. It uses only the standard library, prints
one `ID name = value` line per value, and asserts every closed form the
package comments quote. A value printed here is the one the matching expect
holds; the case ID names the expect (see README.md).

Integer semantics are defined here by hand from the Builtin.roc docs:
- `div_trunc_by` truncates toward zero; `rem_by` takes the dividend's sign.
- `div_floor_by` rounds toward negative infinity; `mod_by` takes the
  divisor's sign (Python's `//` and `%`).
- `*_wrap` reduces modulo 2^bits into the type's range.
- Dec is an I128 count of 10^-18 units; `times` and `div_by` truncate the
  exact magnitude toward zero and restore the sign (Builtin.roc `Dec.times`,
  `Dec.div_by` docs).

F32 values use `struct` (`<f`): one `+ - * /` or `sqrt` on two F32 values,
computed in F64 and rounded once to F32, is correctly rounded, so each
single step here is an independent oracle.
"""

import math
import struct

OUT = []


def show(case, name, value):
    OUT.append(f"{case} {name} = {value}")


# ---------------------------------------------------------------- helpers

def wrap_u(x, bits):
    return x % (1 << bits)


def wrap_i(x, bits):
    x %= 1 << bits
    return x - (1 << bits) if x >= 1 << (bits - 1) else x


def trunc_div(a, b):
    q = abs(a) // abs(b)
    return q if (a < 0) == (b < 0) else -q


def trunc_rem(a, b):
    return a - b * trunc_div(a, b)


F32_OVERFLOW = 2.0**128 - 2.0**103  # halfway past F32.highest: rounds to inf


def f32_bits(x):
    """Round the F64 `x` once to F32 and return its bits."""
    if abs(x) >= F32_OVERFLOW:  # struct refuses these; IEEE gives inf
        return 0xFF800000 if x < 0 else 0x7F800000
    return struct.unpack("<I", struct.pack("<f", x))[0]


def f32(x):
    """Round the F64 `x` once to F32 and return it as an exact float."""
    return struct.unpack("<f", struct.pack("<f", x))[0]


def f32_from_bits(b):
    return struct.unpack("<f", struct.pack("<I", b))[0]


def f64_bits(x):
    return struct.unpack("<Q", struct.pack("<d", x))[0]


def f64_from_bits(b):
    return struct.unpack("<d", struct.pack("<Q", b))[0]


I128_MAX = (1 << 127) - 1
I128_MIN = -(1 << 127)
U128_MAX = (1 << 128) - 1
DEC_ONE = 10**18


def dec_mul(a, b):
    """Dec.times on attos: exact product rescaled toward zero."""
    mag = abs(a) * abs(b) // DEC_ONE
    return -mag if (a < 0) != (b < 0) else mag


def dec_div(a, b):
    """Dec.div_by on attos: exact quotient truncated toward zero."""
    mag = abs(a) * DEC_ONE // abs(b)
    return -mag if (a < 0) != (b < 0) else mag


# ---------------------------------------------------------------- Wide128

w1 = wrap_u((2**32 - 1) * (2**32 - 1), 128)
assert w1 == 2**64 - 2**33 + 1 == 18446744065119617025
show("W1", "U128 (2^32-1)^2", w1)

w2 = wrap_i((2**64 - 1) * (2**64 - 1), 128)
assert w2 == 2**128 - 2**65 + 1 - 2**128 == -36893488147419103231
show("W2", "I128 (2^64-1)^2 wrapped", w2)

w3 = wrap_i(I128_MAX * 2, 128)
assert w3 == -2
show("W3", "I128 highest*2 wrapped", w3)

w4 = wrap_u((2**96 + 1) * (2**32 + 1), 128)
assert w4 == 2**96 + 2**32 + 1 == 79228162514264337597838917633
show("W4", "U128 (2^96+1)(2^32+1) wrapped", w4)

w5 = wrap_u(U128_MAX * U128_MAX, 128)
assert w5 == 1
show("W5", "U128 highest^2 wrapped", w5)

show("W6", "U128 2^96-1 and 2^96", f"{2**96 - 1} {2**96}")
show("W7", "I128 0-2^64", wrap_i(-(2**64), 128))
assert -(2**64) == -18446744073709551616

# W8/W9 times_try at the boundary
assert 2**64 * 2**63 == 2**127 > I128_MAX
assert -(2**64) * 2**63 == I128_MIN
show("W8", "2^64 * 2^63", "Err(Overflow)")
show("W9", "-2^64 * 2^63", f"Ok({I128_MIN})")
assert -(2**126) - 2**126 == I128_MIN
assert -(2**126) - (2**126 + 1) < I128_MIN
show("W10", "operands", f"{-(2**126)} {2**126} -> Ok(lowest)")
show("W11", "operands", f"{-(2**126)} {2**126 + 1} -> Err(Overflow)")

A = 2**100 + 12345
B = 2**40 + 3
Q, R = divmod(A, B)
assert Q == 1152921504603701248 and R == 9449529 and B - R == 1099502178250
show("W12-15", "A", A)
show("W12-15", "B", B)
for case, a, b in (("W12", A, B), ("W13", A, -B), ("W14", -A, B), ("W15", -A, -B)):
    show(case, "div_trunc_by", trunc_div(a, b))
    show(case, "rem_by", trunc_rem(a, b))
    show(case, "div_floor_by", a // b)
    show(case, "mod_by", a % b)
assert trunc_div(A, -B) == -Q and trunc_rem(A, -B) == R
assert A // -B == -Q - 1 and A % -B == R - B
assert trunc_div(-A, B) == -Q and trunc_rem(-A, B) == -R
assert -A // B == -Q - 1 and -A % B == B - R
assert trunc_div(-A, -B) == Q and trunc_rem(-A, -B) == -R
assert -A // -B == Q and -A % -B == -R

w16a = -(10**30 + 7)
show("W16", "dividend", w16a)
show("W16", "div_floor_by 10^18", w16a // 10**18)
show("W16", "mod_by 10^18", w16a % 10**18)
assert w16a // 10**18 == -1000000000001
assert w16a % 10**18 == 999999999999999993

assert trunc_rem(I128_MIN, I128_MAX) == -1
assert I128_MIN % I128_MAX == I128_MAX - 1
assert I128_MIN // I128_MAX == -2
show("W17", "rem/mod/floor", f"-1 {I128_MAX - 1} -2")
assert trunc_div(I128_MAX, -1) == I128_MIN + 1
show("W18", "highest // -1", I128_MIN + 1)
show("W19", "lowest / -1", "Err(Overflow): 2^127 does not fit")

P = 0x80000001_80000001_80000001_80000001
P_signed = wrap_i(P, 128)
show("W20-22", "P", P)
show("W20-22", "P as I128", P_signed)
KS = (31, 32, 33, 63, 64, 95, 96, 127)
for k in KS:
    show("W20", f"shl {k}", wrap_u(P << k, 128))
for k in KS:
    show("W21", f"shr {k}", P >> k)
for k in KS:
    show("W22", f"I128 shr {k}", P_signed >> k)
assert wrap_u(P << 31, 128) == 0xC0000000_C0000000_C0000000_80000000
assert P_signed >> 95 == -4294967293
show("W20", "shl 0 (control)", P)

assert wrap_i(1 << 127, 128) == I128_MIN
show("W23", "I128 shl(1,127)", I128_MIN)
assert I128_MIN >> 64 == -9223372036854775808
show("W23", "I128 shr(lowest,64)", I128_MIN >> 64)
show("W23", "I128 shr_zf(-1,127)", wrap_u(-1, 128) >> 127)
assert U128_MAX >> 96 == 4294967295
show("W23", "U128 shr_zf(highest,96)", U128_MAX >> 96)

show("W24", "operands", f"{2**64 + 2**63} > {2**64 + 1}")
show("W25", "operands", f"{2**64 + 2**31} > {2**64 + 1}")
show("W26", "operands", f"{-(2**64)} < -1")
show("W27", "operands", f"{2**32} > {2**32 - 1}; {2**96} > {2**96 - 1}")

show("W28", "to_i64_wrap(2^64+5)", wrap_i(2**64 + 5, 64))
show("W28", "to_i64_wrap(2^63)", wrap_i(2**63, 64))
assert wrap_i(2**63, 64) == -(2**63)
show("W29", "2^31 and -2^31", f"{2**31} {-(2**31)}")
show("W30", "to_u32_wrap(-1)", wrap_u(-1, 32))
show("W31", "U64.highest", 2**64 - 1)

# I128.to_f64 rounds to nearest, ties to even.
assert float(2**53 + 1) == 2.0**53  # tie: 2^53 (even mantissa) wins
w32 = f64_bits(float(2**53 + 1))
assert w32 == 0x4340000000000000 == 4845873199050653696
show("W32", "bits (2^53+1).to_f64", w32)
w33 = f64_bits(float(-(2**100)))
assert w33 == 0xC630000000000000 == 14280914418391842816
show("W33", "bits (-(2^100)).to_f64", w33)
dec_int_max = I128_MAX // DEC_ONE
assert dec_int_max == 170141183460469231731
show("W34", "largest whole Dec", dec_int_max)

# ---------------------------------------------------------------- Float32

f1 = f32_bits(f32(0.1) + f32(0.2))
assert f1 == 0x3E99999A == 1050253722
show("F1", "0.1+0.2", f1)

step = f32(16777216.0 + 1.0)
assert step == 16777216.0  # 2^24 + 1 is a tie; even is 2^24
show("F2", "(2^24+1)-2^24 in F32", f32_bits(step - 16777216.0))

acc = 0.0
tenth = f32(0.1)
for _ in range(1000):
    acc = f32(acc + tenth)
assert f32_bits(acc) == 0x42C7FF83 == 1120403331
# Summed in F64 and rounded once, it would be 100.0:
assert f32_bits(sum([tenth] * 1000)) == 0x42C80000
show("F3", "1000 x 0.1 in F32", f32_bits(acc))

assert f32_bits(1.0 / 3.0) == 0x3EAAAAAB == 1051372203
show("F4", "1/3", f32_bits(1.0 / 3.0))
assert f32_bits(math.sqrt(2.0)) == 0x3FB504F3 == 1068827891
show("F4", "sqrt 2", f32_bits(math.sqrt(2.0)))

sub1 = f32_from_bits(1)
show("F5", "sub(1)*2", f32_bits(sub1 * 2.0))
show("F5", "0x00800000/2", f32_bits(f32_from_bits(0x00800000) / 2.0))
show("F5", "sub(1)/2", f32_bits(sub1 / 2.0))
show("F5", "sub(3)/2", f32_bits(f32_from_bits(3) / 2.0))
assert f32_bits(sub1 * 2.0) == 2
assert f32_bits(f32_from_bits(0x00800000) / 2.0) == 0x00400000 == 4194304
assert f32_bits(sub1 / 2.0) == 0
assert f32_bits(f32_from_bits(3) / 2.0) == 2

neg0 = f32_from_bits(0x80000000)
show("F6", "-(0.0)", f32_bits(-0.0))
show("F6", "-0+0", f32_bits(neg0 + 0.0))
show("F6", "-0+-0", f32_bits(neg0 + neg0))
assert f32_bits(-0.0) == 2147483648 and f32_bits(neg0 + 0.0) == 0
assert f32_bits(neg0 + neg0) == 2147483648

f32_highest = f32_from_bits(0x7F7FFFFF)
assert f32_bits(f32_highest * 2.0) == 0x7F800000 == 2139095040
show("F7", "highest*2", f32_bits(f32_highest * 2.0))
show("F7", "1/0", 2139095040)
show("F8", "inf-inf (canonical NaN)", 2143289344)
show("F10", "1.0 bits", f32_bits(1.0))
assert f32_bits(1.0) == 1065353216

assert f32_bits(16777217.0) == 0x4B800000 == 1266679808
show("F11", "I32 16777217 to F32", f32_bits(16777217.0))
assert f32_bits(4294967295.0) == 0x4F800000 == 1333788672
show("F12", "U32 max to F32", f32_bits(4294967295.0))
assert f32_bits(-2147483648.0) == 3472883712
show("F13", "I32.lowest to F32", f32_bits(-2147483648.0))
assert f32_bits(255.0) == 1132396544
show("F13", "U8 255 to F32", f32_bits(255.0))
assert f32(3000000000.0) == 3000000000.0
assert wrap_i(3000000000, 32) == -1294967296
show("F14", "to_i32_wrap 3e9", wrap_i(3000000000, 32))
assert f32(2147483648.0) == 2147483648.0
show("F16", "2^31 and -2^31 exact in F32", "Err(OutOfRange) Ok(-2147483648)")
w17 = f64_bits(f32(0.1))
assert w17 == 0x3FB99999A0000000 == 4591870180174331904
show("F17", "F32 0.1 widened, F64 bits", w17)

one_p24 = 1.0 + 2.0**-24
one_p3_24 = 1.0 + 3 * 2.0**-24
show("F18", "F64 bits of 1+2^-24", f64_bits(one_p24))
show("F18", "F64 bits of 1+3*2^-24", f64_bits(one_p3_24))
assert f32_bits(one_p24) == 1065353216
assert f32_bits(one_p3_24) == 1065353218
show("F18", "to_f32 bits", f"{f32_bits(one_p24)} {f32_bits(one_p3_24)}")
assert 1.0e39 > f32_highest
show("F19", "1e39 > F32.highest", True)
show("F20", "floor(-0.5)", math.floor(-0.5))

# F21 swap: { x: 1.25, w: -2.5, y: 3.75, tag: 7 } -> x and y swapped.
show("F21", "bits 1.25 3.75 -2.5", f"{f32_bits(1.25)} {f32_bits(3.75)} {f64_bits(-2.5)}")
f23 = f32(f32(f32(0.0 + 0.25) + 0.5) + 0.75)
assert f23 == 1.5
show("F23", "fold sum bits", f32_bits(f23))

# ---------------------------------------------------------------- Args

twelve = sum(k * 2 ** (k - 1) for k in range(1, 13))
assert twelve == (12 - 1) * 2**12 + 1 == 45057
show("A8", "sum k*2^(k-1), k=1..12", twelve)
show("A8", "stack-only check: sum k*2^(k-1), k=5..12", sum(k * 2 ** (k - 1) for k in range(5, 13)))

# ---------------------------------------------------------------- DecEdge

def dec_str(attos):
    sign = "-" if attos < 0 else ""
    whole, frac = divmod(abs(attos), DEC_ONE)
    return f"{sign}{whole}.{frac:018d}"


show("DE1", "2.5 * -4.0", dec_mul(25 * 10**17, -4 * DEC_ONE))
assert dec_mul(25 * 10**17, -4 * DEC_ONE) == -10 * DEC_ONE
show("DE2", "3e-18 * 0.5 (toward zero)", dec_mul(3, 5 * 10**17))
show("DE2", "-3e-18 * 0.5 (toward zero)", dec_mul(-3, 5 * 10**17))
assert dec_mul(3, 5 * 10**17) == 1 and dec_mul(-3, 5 * 10**17) == -1
show("DE3", "2.5 * 1.5 literal", dec_mul(25 * 10**17, 15 * 10**17))
assert dec_mul(25 * 10**17, 15 * 10**17) == 375 * 10**16

# DE4: the literal 1.5 is digits 15 over scale 10
# (src/lir/constant_operands.zig decFactor). Up to fast_limit the rewrite
# multiplies in 128 bits; past it the general multiply runs.
digits, scale = 15, 10
fits_u128 = U128_MAX // digits
fits_dec = ((1 << 127) * scale - 1) // digits
fast_limit = min(fits_u128, fits_dec)
show("DE4", "fast_limit attos for 1.5", fast_limit)
show("DE4", "x = fast_limit * 1.5", dec_mul(fast_limit, 15 * 10**17))
show("DE4", "x = -(fast_limit + 1) * 1.5", dec_mul(-(fast_limit + 1), 15 * 10**17))
assert dec_mul(fast_limit, 15 * 10**17) == fast_limit * 15 // 10
assert abs(dec_mul(fast_limit + 1, 15 * 10**17)) <= I128_MAX
show("DE4", "-(fast_limit+1) as a Dec", dec_str(-(fast_limit + 1)))

de5_x = 10 * DEC_ONE + 7
de5 = dec_mul(de5_x, -25 * 10**16)
assert de5 == -2500000000000000001
show("DE5", "10.000000000000000007 * -0.25", de5)
show("DE6", "1/3", dec_div(DEC_ONE, 3 * DEC_ONE))
show("DE6", "-2/3", dec_div(-2 * DEC_ONE, 3 * DEC_ONE))
assert dec_div(DEC_ONE, 3 * DEC_ONE) == 333333333333333333
assert dec_div(-2 * DEC_ONE, 3 * DEC_ONE) == -666666666666666666
de7 = trunc_rem(I128_MIN, 7 * 10**17)
show("DE7", "Dec.lowest rem 0.7 (attos)", de7)
show("DE7", "as Dec", dec_str(de7))
show("DE8", "highest + 1e-18, lowest - 1e-18", "Err(Overflow) Err(Overflow)")
show("DE9", "attos", f"{2**64 + 2**63} > {2**64 + 1}")
assert dec_str(I128_MIN) == "-170141183460469231731.687303715884105728"
show("DE10", "Dec.lowest", dec_str(I128_MIN))
show("DE10", "-1 atto", dec_str(-1))
show("DE11", "Dec.to_i128(-7.9)", trunc_div(-79 * 10**17, DEC_ONE))

# ---------------------------------------------------------------- deep

def closed_sum(n):
    return n * (n + 1) // 2


def recur_values(depth_d1, depth_mid, depth_d7, depth_d8):
    v = {}
    v["sum_to"] = closed_sum(depth_d1)
    v["wide_sum"] = closed_sum(depth_mid) * 2**64
    v["stats_half_bits"] = f64_bits(closed_sum(depth_mid) * 0.5)
    v["trip_i128"] = closed_sum(depth_mid) * 2**90
    v["trip_f32_bits"] = f32_bits(depth_mid * 0.5)
    v["trip_u8"] = depth_mid % 256
    K = 200 - 300 + 3000000000 - 5000000000 + 2 - 7 + 1 + len("héllo".encode())
    assert K == -2000000098
    n0 = depth_d7
    v["spill"] = sum(n * (K + 2**100 + (n0 - n) * 2**64) for n in range(1, n0 + 1))
    k = 2**70
    v["apply_n"] = k * closed_sum(depth_d8) - 3 * depth_d8
    v["thousandths_attos"] = closed_sum(depth_mid) * 10**15
    return v


def mutual_values(n_m1, n_m2, n_m4, n_m5):
    v = {}
    # a(n) = n + b(n-1), b(n) = 2n + a(n-1), both 0 at 0
    a = b = 0
    for n in range(1, n_m1 + 1):
        a, b = n + b, 2 * n + a
    v["m1"] = a
    f = g = h = 0
    for n in range(1, n_m2 + 1):
        f, g, h = n + g, 3 * n + h, 5 * n + f
    v["m2"] = f
    v["m4"] = n_m4
    # M5: ping(n, r) = if n == 0 then r else
    #   out = pong(n-1, { steps: r.steps + 1, acc: r.acc + 2^64 })
    #   { steps: out.steps, acc: out.acc + n }
    # pong(n, r) = if n == 0 then r else
    #   out = ping(n-1, { steps: r.steps + 1, acc: r.acc - 2^32 })
    #   { steps: out.steps, acc: out.acc - 3 * n }
    steps = n_m5
    acc = 0
    for i, n in enumerate(range(n_m5, 0, -1)):
        acc += 2**64 if i % 2 == 0 else -(2**32)
    for i, n in enumerate(range(n_m5, 0, -1)):
        acc += n if i % 2 == 0 else -3 * n
    v["m5_steps"] = steps
    v["m5_acc"] = acc
    return v


def hofstadter(n):
    """F(n) = n - M(F(n-1)), M(n) = n - F(M(n-1)), F(0) = 1, M(0) = 0,
    computed by the same nested recursion the Roc code runs, memoized."""
    memo_f = {0: 1}
    memo_m = {0: 0}

    def fem(i):
        if i not in memo_f:
            memo_f[i] = i - mal(fem(i - 1))
        return memo_f[i]

    def mal(i):
        if i not in memo_m:
            memo_m[i] = i - fem(mal(i - 1))
        return memo_m[i]

    return [fem(i) for i in range(n + 1)], [mal(i) for i in range(n + 1)]


def hofstadter_calls(n):
    """How many calls the unmemoized Roc recursion makes for F(n) and M(n)."""
    calls = 0

    def fem(i):
        nonlocal calls
        calls += 1
        return 1 if i == 0 else i - mal(fem(i - 1))

    def mal(i):
        nonlocal calls
        calls += 1
        return 0 if i == 0 else i - fem(mal(i - 1))

    fem(n)
    f_calls = calls
    calls = 0
    mal(n)
    return f_calls, calls


F, M = hofstadter(40)
show("M3", "unmemoized calls for F(40), M(40)", hofstadter_calls(40))
assert F[40] == 25 and M[40] == 25
# OEIS A005378 / A005379 first terms.
assert F[:10] == [1, 1, 2, 2, 3, 3, 4, 5, 5, 6]
assert M[:10] == [0, 0, 1, 2, 2, 3, 4, 4, 5, 6]
show("M3", "F(40) M(40)", f"{F[40]} {M[40]}")


def trees_values(spine_n, full_d, expr_n, item_n):
    v = {}
    v["spine"] = closed_sum(spine_n)
    t = 0
    for d in range(1, full_d + 1):
        t = 2 * t + d
    v["full_total"] = t
    v["full_count"] = 2**full_d - 1
    # T3: build(n) = Num(1) at 0; n%3==0 Neg; n%3==1 Add(_, Num(n * 2^64));
    # n%3==2 Mul(_, Num(3)); evaluated with wrapping I128 arithmetic.
    x = 1
    for n in range(1, expr_n + 1):
        if n % 3 == 0:
            x = wrap_i(-x, 128)
        elif n % 3 == 1:
            x = wrap_i(x + n * 2**64, 128)
        else:
            x = wrap_i(x * 3, 128)
    v["expr"] = x
    # T4: node n has label "x" * (n % 37) and weight n * 0.25 (F32).
    v["longest"] = max(n % 37 for n in range(1, item_n + 1))
    s = 0.0
    for n in range(1, item_n + 1):
        s = f32(s + f32(n * 0.25))
    assert s == closed_sum(item_n) * 0.25  # every partial sum is exact
    v["weights_bits"] = f32_bits(s)
    return v


def report_depths(label, d1, mid, d7, d8, m1, m2, m4, m5, spine, full_d, expr_n, item_n):
    r = recur_values(d1, mid, d7, d8)
    m = mutual_values(m1, m2, m4, m5)
    t = trees_values(spine, full_d, expr_n, item_n)
    for name, val in list(r.items()) + list(m.items()) + list(t.items()):
        show(label, name, val)


# The deep package (depths set from the measured frame sizes, README.md).
DEEP = dict(d1=10000, mid=2000, d7=1000, d8=3000, m1=10000, m2=9000, m4=10000,
            m5=5000, spine=2000, full_d=16, expr_n=1000, item_n=2000)
# The Shallow module twins (depth 500; full tree depth 8).
SHALLOW = dict(d1=500, mid=500, d7=500, d8=500, m1=500, m2=500, m4=500,
               m5=500, spine=500, full_d=8, expr_n=500, item_n=500)

report_depths("deep", **DEEP)
report_depths("shallow", **SHALLOW)

# Closed forms the design quotes for the deep depths.
r = recur_values(10000, 2000, 1000, 3000)
assert r["sum_to"] == 50005000
assert r["wide_sum"] == 36911934891492812783616000
assert r["stats_half_bits"] == 4696841441651982336
assert r["spill"] == 634459128488683086609011938649703000
assert r["apply_n"] == 5314433180659426982363127000
assert r["trip_u8"] == 208
m = mutual_values(10000, 9000, 10000, 1)
assert m["m1"] == 75005000
assert m["m2"] == 121501500
t = trees_values(2000, 16, 1, 1)
assert t["spine"] == 2001000 and t["full_total"] == 131054 and t["full_count"] == 65535

assert DEEP["item_n"] <= 5792  # T4: 0.25 * n(n+1)/2 stays below 2^22, exact in F32
assert 5792 * 5793 // 2 * 0.25 < 2**22 <= 5793 * 5794 // 2 * 0.25
for depths in (DEEP, SHALLOW):
    assert recur_values(depths["d1"], depths["mid"], depths["d7"], depths["d8"])["spill"] <= I128_MAX


def hofstadter_depth(n):
    """The deepest call nesting of the unmemoized F(n) and M(n)."""
    deepest = 0

    def fem(i, d):
        nonlocal deepest
        deepest = max(deepest, d)
        return 1 if i == 0 else i - mal(fem(i - 1, d + 1), d + 1)

    def mal(i, d):
        nonlocal deepest
        deepest = max(deepest, d)
        return 0 if i == 0 else i - fem(mal(i - 1, d + 1), d + 1)

    fem(n, 1)
    mal(n, 1)
    return deepest


# Stack per deep expect: depth times the larger measured arm32 frame of the
# procedures on the recursion path (README.md, "Frame sizes and depths").
# A frame costs 16 + roundup16(N), N being the prologue's `sub sp, sp, #N`.
def frame(n):
    return 16 + (n + 15) // 16 * 16


STACK = {
    "D1": (DEEP["d1"], frame(64)),
    "D2": (DEEP["mid"], frame(128)),
    "D3": (DEEP["mid"], frame(256)),
    "D4": (DEEP["mid"], frame(160)),
    "D5": (DEEP["mid"], frame(128)),
    "D6": (DEEP["mid"], frame(192)),
    "D7": (DEEP["d7"], frame(256)),
    "D8": (DEEP["d8"], frame(176)),
    "D9": (DEEP["mid"], frame(192)),
    "M1": (DEEP["m1"], frame(72)),
    "M2": (DEEP["m2"], frame(72)),
    "M3": (hofstadter_depth(40), frame(64)),
    "M4": (DEEP["m4"], frame(72)),
    "M5": (DEEP["m5"], frame(272)),
    "T1": (DEEP["spine"], frame(224)),
    "T2": (DEEP["full_d"], frame(256)),
    "T3": (DEEP["expr_n"], frame(288) + frame(208)),
    "T4": (DEEP["item_n"], frame(256)),
}
for case, (depth, per_frame) in STACK.items():
    total = depth * per_frame
    assert total < 4 * 2**20, case
    show(case, "stack (depth x frame)", f"{depth} x {per_frame} B = {total} B ({total / 2**10:.0f} KiB)")

print("\n".join(OUT))
print("all assertions passed")
