## Recursive data folded by non-tail recursion. Inputs are built by
## tail-recursive loops (or, for the shallow full tree, by plain recursion
## 16 deep), so the depth is in the folds.
##
## Expected values: closed forms in the comments, checked by `derive.py`
## ("deep" lines). Depths: README.md, "Depths".

Tree := [Leaf, Node(Tree, I64, Tree)]

Expr := [Num(I128), Add(Expr, Expr), Mul(Expr, Expr), Neg(Expr)]

Item := [None, Item(Item, Str, F32, Item)]

Trees :: [].{
	## A left spine of n nodes, built by a tail-recursive loop.
	spine : I64, Tree -> Tree
	spine = |n, acc| if n == 0 { acc } else { spine(n - 1, Tree.Node(acc, n, Tree.Leaf)) }

	full : I64 -> Tree
	full = |d| if d == 0 { Tree.Leaf } else { Tree.Node(full(d - 1), d, full(d - 1)) }

	total : Tree -> I64
	total = |tree|
		match tree {
			Leaf => 0
			Node(left, v, right) => total(left) + v + total(right)
		}

	count : Tree -> I64
	count = |tree|
		match tree {
			Leaf => 0
			Node(left, _, right) => count(left) + 1 + count(right)
		}

	## build(n): Num(1) at 0; then by n mod 3, Neg(...), Add(..., Num(n * 2^64))
	## or Mul(..., Num(3)). Built by a loop over 1..n.
	build : I128, I128, Expr -> Expr
	build = |i, n, acc|
		if i > n {
			acc
		} else if i % 3 == 0 {
			build(i + 1, n, Expr.Neg(acc))
		} else if i % 3 == 1 {
			build(i + 1, n, Expr.Add(acc, Expr.Num(i.shl_wrap(64))))
		} else {
			build(i + 1, n, Expr.Mul(acc, Expr.Num(3)))
		}

	## Mutually recursive evaluation with wrapping I128 arithmetic.
	eval : Expr -> I128
	eval = |e|
		match e {
			Num(v) => v
			Add(l, r) => {
				pair = eval_pair(l, r)
				pair.0.plus_wrap(pair.1)
			}
			Mul(l, r) => {
				pair = eval_pair(l, r)
				pair.0.times_wrap(pair.1)
			}
			Neg(x) => I128.minus_wrap(0, eval(x))
		}

	eval_pair : Expr, Expr -> (I128, I128)
	eval_pair = |l, r| (eval(l), eval(r))

	## Item n has the label "x" repeated (n mod 37) times and the weight
	## n * 0.25. Built by a loop over 1..n, as a left spine.
	items : U64, U64, Item -> Item
	items = |i, n, acc|
		if i > n {
			acc
		} else {
			items(i + 1, n, Item.Item(acc, Str.repeat("x", i % 37), i.to_f32() * 0.25, Item.None))
		}

	longest : Item -> U64
	longest = |item|
		match item {
			None => 0
			Item(left, label, _, right) => {
				below = longest(left)
				here = Str.count_utf8_bytes(label)
				right_most = longest(right)
				below.max(here).max(right_most)
			}
		}

	weights : Item -> F32
	weights = |item|
		match item {
			None => 0.0
			Item(left, _, w, right) => weights(left) + w + weights(right)
		}
}

# T1 fold a 2000-deep left spine without tail calls: n(n+1)/2
expect Trees.total(Trees.spine(2000, Tree.Leaf)) == 2001000

# T2 a full tree of depth 16: t(d) = 2 t(d-1) + d
expect Trees.total(Trees.full(16)) == 131054

# T2 a full tree of depth 16 has 2^16 - 1 nodes
expect Trees.count(Trees.full(16)) == 65535

# T3 an expression tree 1000 deep, evaluated by mutually recursive eval and eval_pair
expect Trees.eval(Trees.build(1, 1000, Expr.Num(1))) == 83064524625162671146907712526775601453

# T4 the longest Str label in a 2000-deep tree: 36 bytes
expect Trees.longest(Trees.items(1, 2000, Item.None)) == 36

# T4 the F32 weights of a 2000-deep tree: 0.25 * 2001000 (every partial sum exact)
expect Trees.weights(Trees.items(1, 2000, Item.None)).to_bits() == 1223967552
