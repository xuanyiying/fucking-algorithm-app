读完本文，你会掌握 Prim 算法，并彻底分清它和 Dijkstra 的区别。

相关题目：

| 力扣 | 难度 |
| --- | --- |
| [1584. 连接所有点的最小费用](https://leetcode.cn/problems/min-cost-to-connect-all-points/) | 中等 |

上一篇讲了 Kruskal：先把所有边排序，再用并查集一条条组装出最小生成树。这一篇讲 Prim，思路完全不同——它不预先排序，而是从一个点出发，像 BFS 一样一步步「长」出一棵树，只是每次扩张时都挑当前最便宜的那条边。

Prim 和 Dijkstra 的代码几乎一模一样，只差一行。所以本文的重心不是背模板，而是搞清楚：**为什么改一行，求最短路的算法就变成了求最小生成树**。

![Prim 扩展最小横切边](assets/pictures_auto/fig-3-34-prim.png)

## 一、把图切成两半：横切边

假设我们已经选中了一些节点，记作集合 S，其余节点记作 V-S。S 内部的边已经组成了树的一部分；S 与 V-S 之间的边，就是所谓的**横切边**。

Prim 的核心动作只有一句：**在所有横切边里，挑权重最小的那条，把另一端的节点拉进 S**。新节点加入后，它连向剩余节点的边又成为新的横切边，候选集合随之扩大。

这恰好就是上一篇证明过的性质：横切边中权重最小的那条，一定属于某棵最小生成树。所以 Prim 和 Kruskal 的正确性来自同一条定理，只是「找最小横切边」的方式不同：Kruskal 靠全局排序，Prim 靠优先队列增量维护。

## 二、与 Dijkstra 的区别：比较的是边权，不是路径和

Dijkstra 里，优先队列的每个元素是「从起点到某点的最短距离」，松弛时做的是：

```text
dist[v] = min(dist[v], dist[u] + w)
```

因为最短路关心的是「从起点绕过来总共多远」。

Prim 里，我们要的是「把这个点接到已有的树上，最便宜用哪条边」。树只关心 u 和 v 是否直接相连，根本不关心从起点走到 u 花了多少代价，所以比较的是**边权本身**：

```text
dist[v] = min(dist[v], w)
```

就这一处差别：`dist[u] + w` 变成 `w`。其余部分——优先队列、出队标记已访问、遍历邻居——完全一致。理解了这个，Prim 就不需要单独记忆。

还有一个容易混淆的点：Dijkstra 的 `dist` 会随着路径累积不断变大，而 Prim 的 `dist` 始终是某条边的权重，不会累加。累加只发生在最终答案 `cost` 上。

## 三、代码：优先队列版 Prim（1584）

还是那道「连接所有点的最小费用」。这是完全图，不需要真的建邻接表，每加入一个点，就现场枚举它到其他未访问点的所有边压进堆里。这是一个「懒删除」写法：堆里可能有同一个点的多条过期记录，出堆时如果它已经进过树就跳过。

```java
class Solution {
    public int minCostConnectPoints(int[][] points) {
        int n = points.length;
        boolean[] inMST = new boolean[n];
        // 优先队列存 {节点, 连接它到当前树的最小边权}
        PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> a[1] - b[1]);
        pq.offer(new int[]{0, 0}); // 从 0 号点出发，接它不花钱
        int cost = 0, count = 0;

        while (!pq.isEmpty() && count < n) {
            int[] cur = pq.poll();
            int u = cur[0], w = cur[1];
            if (inMST[u]) continue; // 过期记录，跳过

            inMST[u] = true;
            cost += w;
            count++;

            // 新加入的点与剩余点之间的边成为新的横切边
            for (int v = 0; v < n; v++) {
                if (inMST[v]) continue;
                int d = Math.abs(points[u][0] - points[v][0])
                        + Math.abs(points[u][1] - points[v][1]);
                pq.offer(new int[]{v, d});
            }
        }
        return cost;
    }
}
```

```go
import "container/heap"

type edge struct{ to, w int }
type minHeap []edge

func (h minHeap) Len() int            { return len(h) }
func (h minHeap) Less(i, j int) bool  { return h[i].w < h[j].w }
func (h minHeap) Swap(i, j int)       { h[i], h[j] = h[j], h[i] }
func (h *minHeap) Push(x interface{}) { *h = append(*h, x.(edge)) }
func (h *minHeap) Pop() interface{} {
	old := *h
	n := len(old)
	e := old[n-1]
	*h = old[:n-1]
	return e
}

func minCostConnectPoints(points [][]int) int {
	n := len(points)
	inMST := make([]bool, n)
	h := &minHeap{{0, 0}}
	heap.Init(h)
	cost, count := 0, 0

	for h.Len() > 0 && count < n {
		e := heap.Pop(h).(edge)
		if inMST[e.to] {
			continue // 过期记录，跳过
		}
		inMST[e.to] = true
		cost += e.w
		count++

		// 新加入的点与剩余点之间的边成为新的横切边
		for v := 0; v < n; v++ {
			if inMST[v] {
				continue
			}
			d := abs(points[e.to][0]-points[v][0]) + abs(points[e.to][1]-points[v][1])
			heap.Push(h, edge{v, d})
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
class MinHeap {
    private data: number[][] = [];

    get size(): number {
        return this.data.length;
    }

    push(item: number[]): void {
        this.data.push(item);
        let i = this.data.length - 1;
        while (i > 0) {
            const p = (i - 1) >> 1;
            if (this.data[p][1] <= this.data[i][1]) break;
            [this.data[p], this.data[i]] = [this.data[i], this.data[p]];
            i = p;
        }
    }

    pop(): number[] {
        const top = this.data[0];
        const last = this.data.pop()!;
        if (this.data.length > 0) {
            this.data[0] = last;
            let i = 0;
            while (true) {
                const l = i * 2 + 1, r = i * 2 + 2;
                let m = i;
                if (l < this.data.length && this.data[l][1] < this.data[m][1]) m = l;
                if (r < this.data.length && this.data[r][1] < this.data[m][1]) m = r;
                if (m === i) break;
                [this.data[m], this.data[i]] = [this.data[i], this.data[m]];
                i = m;
            }
        }
        return top;
    }
}

function minCostConnectPoints(points: number[][]): number {
    const n = points.length;
    const inMST: boolean[] = new Array<boolean>(n).fill(false);
    const heap = new MinHeap();
    heap.push([0, 0]); // 从 0 号点出发，接它不花钱
    let cost = 0, count = 0;

    while (heap.size > 0 && count < n) {
        const [u, w] = heap.pop();
        if (inMST[u]) continue; // 过期记录，跳过

        inMST[u] = true;
        cost += w;
        count++;

        // 新加入的点与剩余点之间的边成为新的横切边
        for (let v = 0; v < n; v++) {
            if (inMST[v]) continue;
            const d = Math.abs(points[u][0] - points[v][0])
                    + Math.abs(points[u][1] - points[v][1]);
            heap.push([v, d]);
        }
    }
    return cost;
}
```

时间复杂度：每个点入树时最多把它到剩余点的 O(n) 条边压入堆，总入堆 O(n²) 次，每次堆操作 O(log(n²)) = O(log n)，所以是 O(n² log n)。如果用「记录每个点到树的最小边权」的数组写法，可以压到 O(n²)。

空间复杂度：堆里最多积压 O(n²) 条边，加上访问标记 O(n)，总计 O(n²)。

## 四、Kruskal 与 Prim 怎么选

把两种算法放在一起对比，思路就清楚了：

| | Kruskal | Prim |
| --- | --- | --- |
| 核心动作 | 全局边排序 + 并查集判环 | 从一点生长，堆选最小横切边 |
| 时间复杂度 | O(E log E) | O(E log V)，邻接矩阵朴素版 O(V²) |
| 空间复杂度 | O(E) | O(E) 或 O(V) |
| 适合的图 | 稀疏图 | 稠密图 |

原因很直白：Kruskal 必须先知道所有边才能排序，边越少越省；Prim 的复杂度里 E 和 V 都在，稠密图时 E ≈ V²，堆版本 O(V² log V)，而朴素数组版本正好 O(V²)，连堆都不需要。稀疏图则相反，Kruskal 排序 O(E log E) 更轻。

本题是完全图，属于稠密图的极端情况，Prim 的朴素 O(V²) 写法其实是最优选择；上面给出堆版本是为了展示和 Dijkstra 同构的模板，二者在 n ≤ 1000 的数据范围内都能通过。

## 五、总结

Prim 的记忆抓手是「Dijkstra 改一行」：把 `dist[u] + w` 换成 `w`，就从「最短路径」变成了「最小生成树」。理解上则要抓住「横切边」——每次选连接树内外的最小边，正确性来自切分定理。选择算法时记住一句话：**稀疏图用 Kruskal，稠密图用 Prim**。
