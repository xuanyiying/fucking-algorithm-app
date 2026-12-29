读完本文，你会理解最小生成树的贪心本质，并能用 Kruskal 算法写出完整解法。

相关题目：

| 力扣 | 难度 |
| --- | --- |
| [1584. 连接所有点的最小费用](https://leetcode.cn/problems/min-cost-to-connect-all-points/) | 中等 |

最小生成树（Minimum Spanning Tree，简称 MST）是图论里最实用的算法之一：给你一个带权的无向连通图，让你挑出若干条边把所有节点连成一体，并且让这些边的总权重最小。

Kruskal 算法是求 MST 最好写的一种，它只需要两个工具——一个用来按边权排序，一个并查集用来判环。听起来太朴素了，朴素到你可能会怀疑：每次都挑当前最小的边，真的能保证全局最优吗？本文就把这个「为什么」讲透。

![Kruskal 按边权选边](assets/pictures_auto/fig-3-33-kruskal.png)

## 一、目标：n 个点，n-1 条边

先把目标定清楚。要让 n 个节点连通，至少要 n-1 条边；而一旦超过 n-1 条边，根据图论常识必然出现环，环上删掉任意一条边，连通性不变、总权重还更小。所以最小生成树一定是**恰好 n-1 条边、没有环、把所有点连成一体**的树。

于是问题翻译成：从所有边中挑 n-1 条，不成环、全连通、总权重最小。

## 二、Kruskal 的三步流程

有了上面的翻译，Kruskal 的流程就非常直白了：

1. 把所有边按权重从小到大排序；
2. 依次考察每条边，用并查集判断它的两个端点是否已经连通；
3. 如果还没连通，就选这条边并把两端合并；如果已经连通，说明加进去会成环，直接跳过。

一直选到累计 n-1 条边为止，得到的边集就是最小生成树。注意第 3 步的「已经连通」非常有讲究：并查集维护的是「点集的连通分量」，两个端点同属一个分量，意味着它们之间已经存在一条路径，再加这条边就闭环了。

## 三、为什么贪心不会错：切分与交换论证

这是全文最关键的一步，不证明清楚，Kruskal 就只是「背下来的模板」。

把节点任意分成两个非空集合 S 和 V-S，两端分别落在两侧的边叫**横切边**。有一条基本定理——切分定理：**任何切分下权重最小的横切边，一定属于某一棵最小生成树**。

用反证法看：假设最小生成树 T 不包含这条最小横切边 e=(u,v)，其中 u 在 S、v 在 V-S。把 e 加进 T 会形成一个环，这个环里除了 e 之外，必然还有另一条边 e' 横跨这次切分（从 S 出发绕一圈再回到 V-S）。由 e 的最小性，e 的权重不超过 e'。于是把 e' 换成 e，仍然是一棵生成树，总权重不增。这就说明「不选 e」的树也能改造成「选 e」的树，贪心选它不会吃亏。

Kruskal 选每条边时，选的正是某个切分下的最小横切边。具体地，设当前考察的边是 e=(u,v)，取 S 为 u 在已选边构成的森林里所在的连通块，那么 v 一定不在 S 中，否则加上 e 就成环了。所有比 e 轻、且横跨 (S, V-S) 的边都在 e 之前被扫描过。取其中一条 e'：它要么被选中，要么因两端已连通而被跳过；无论哪种情况，e' 的两个端点最终都落在同一个连通块里，而这个连通块就是 S——于是 e' 不可能横跨 (S, V-S)，矛盾。所以 e 就是这次切分的最小横切边。由切分定理，e 是安全的，把它纳入最小生成树不会破坏最优性。重复 n-1 次，就得到全局最优解。

## 四、代码：1584. 连接所有点的最小费用

这道题给 n 个点的坐标，可以连接任意两点，代价是曼哈顿距离 `|x1-x2| + |y1-y2|`，要求把所有点连起来的最小总费用。

注意这是**完全图**：任意两点之间都有一条边，所以边数是 `n(n-1)/2`，是 O(n²) 级别的。先把所有边建出来、算好权值，然后套 Kruskal 即可。下面把并查集和主流程写在一起：

```java
class Solution {
    public int minCostConnectPoints(int[][] points) {
        int n = points.length;
        // 完全图：每两个点之间都有一条边
        List<int[]> edges = new ArrayList<>();
        for (int i = 0; i < n; i++) {
            for (int j = i + 1; j < n; j++) {
                int w = Math.abs(points[i][0] - points[j][0])
                        + Math.abs(points[i][1] - points[j][1]);
                edges.add(new int[]{i, j, w});
            }
        }
        // 按边权从小到大排序
        edges.sort((a, b) -> a[2] - b[2]);

        UF uf = new UF(n);
        int cost = 0, used = 0;
        for (int[] e : edges) {
            // 两端已连通，加这条边会成环，跳过
            if (!uf.union(e[0], e[1])) continue;
            cost += e[2];
            used++;
            if (used == n - 1) break; // 已经连成一棵树
        }
        return cost;
    }
}

class UF {
    private int[] parent;
    private int[] size;

    UF(int n) {
        parent = new int[n];
        size = new int[n];
        for (int i = 0; i < n; i++) {
            parent[i] = i;
            size[i] = 1;
        }
    }

    private int find(int x) {
        while (parent[x] != x) {
            parent[x] = parent[parent[x]]; // 路径压缩
            x = parent[x];
        }
        return x;
    }

    // 合并成功返回 true，说明两点原本不连通
    boolean union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return false;
        if (size[ra] < size[rb]) { int t = ra; ra = rb; rb = t; }
        parent[rb] = ra; // 小树接到大树下
        size[ra] += size[rb];
        return true;
    }
}
```

```go
import (
	"sort"
)

type UF struct {
	parent []int
	size   []int
}

func NewUF(n int) *UF {
	u := &UF{parent: make([]int, n), size: make([]int, n)}
	for i := 0; i < n; i++ {
		u.parent[i] = i
		u.size[i] = 1
	}
	return u
}

func (u *UF) find(x int) int {
	for u.parent[x] != x {
		u.parent[x] = u.parent[u.parent[x]] // 路径压缩
		x = u.parent[x]
	}
	return x
}

// 合并成功返回 true，说明两点原本不连通
func (u *UF) union(a, b int) bool {
	ra, rb := u.find(a), u.find(b)
	if ra == rb {
		return false
	}
	if u.size[ra] < u.size[rb] {
		ra, rb = rb, ra
	}
	u.parent[rb] = ra // 小树接到大树下
	u.size[ra] += u.size[rb]
	return true
}

func minCostConnectPoints(points [][]int) int {
	n := len(points)
	type edge struct{ u, v, w int }
	edges := make([]edge, 0, n*(n-1)/2)
	for i := 0; i < n; i++ {
		for j := i + 1; j < n; j++ {
			w := abs(points[i][0]-points[j][0]) + abs(points[i][1]-points[j][1])
			edges = append(edges, edge{i, j, w})
		}
	}
	sort.Slice(edges, func(a, b int) bool { return edges[a].w < edges[b].w })

	uf := NewUF(n)
	cost, used := 0, 0
	for _, e := range edges {
		if !uf.union(e.u, e.v) {
			continue
		}
		cost += e.w
		used++
		if used == n-1 {
			break
		}
	}
	return cost
}

func abs(x int) int {
	if x < 0 {
		return -x
	}
	return x
}
```

```typescript
class UF {
    private parent: number[];
    private size: number[];

    constructor(n: number) {
        this.parent = Array.from({ length: n }, (_, i) => i);
        this.size = new Array<number>(n).fill(1);
    }

    private find(x: number): number {
        while (this.parent[x] !== x) {
            this.parent[x] = this.parent[this.parent[x]]; // 路径压缩
            x = this.parent[x];
        }
        return x;
    }

    // 合并成功返回 true，说明两点原本不连通
    union(a: number, b: number): boolean {
        let ra = this.find(a), rb = this.find(b);
        if (ra === rb) return false;
        if (this.size[ra] < this.size[rb]) [ra, rb] = [rb, ra];
        this.parent[rb] = ra; // 小树接到大树下
        this.size[ra] += this.size[rb];
        return true;
    }
}

function minCostConnectPoints(points: number[][]): number {
    const n = points.length;
    const edges: number[][] = [];
    for (let i = 0; i < n; i++) {
        for (let j = i + 1; j < n; j++) {
            const w = Math.abs(points[i][0] - points[j][0])
                    + Math.abs(points[i][1] - points[j][1]);
            edges.push([i, j, w]);
        }
    }
    edges.sort((a, b) => a[2] - b[2]);

    const uf = new UF(n);
    let cost = 0, used = 0;
    for (const [u, v, w] of edges) {
        if (!uf.union(u, v)) continue;
        cost += w;
        used++;
        if (used === n - 1) break;
    }
    return cost;
}
```

时间复杂度：完全图的边数 `E = n(n-1)/2`，建边 O(n²)，排序 O(E log E) 即 O(n² log n)，并查集部分 O(E·α(n)) 近似 O(n²)。总的是 O(n² log n)。

空间复杂度：存下所有边需要 O(E) = O(n²)，并查集 O(n)，总计 O(n²)。

## 五、Kruskal 与 Prim：稠密图和稀疏图怎么选

Kruskal 的瓶颈在排序，它必须把所有边摊开来排。所以它天然适合**稀疏图**：边数 E 和点数量级相当（比如 E ≈ 几倍 V），排序成本低，O(E log E) 很划算。

Prim 则是从某个点开始「生长」，每次用优先队列挑一条横切边，复杂度是 O(E log V)，用邻接矩阵的朴素版还能做到 O(V²)。它不需要一次性存下所有边，所以面对**稠密图**（E ≈ V²）时更有优势，尤其是完全图。

回到本题 1584，它是完全图，E = O(n²)，理论上 Prim 的 O(V²) 版本更优；但 Kruskal 建边 + 排序也只有 O(n² log n)，在题目数据范围里完全够用，而且代码更直白。选择时先看图的稠密程度，再看实现成本。

## 六、总结

Kruskal 的骨架就三句话：**边权排序、并查集判环、选够 n-1 条就停**。它的正确性来自横切边的贪心性质，证明方法是交换论证。下次遇到「连接所有点、总代价最小」的题，先想能不能建成带权无向图，再套这套模板。
