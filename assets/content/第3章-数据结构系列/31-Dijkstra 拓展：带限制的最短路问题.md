订机票时你可能遇到过这种情况：直飞最贵，中转一次反而便宜，但能中转的次数有限。普通的「求最便宜」会直接选直飞，可题目一旦限制「最多中转 `k` 次」，答案就可能变成另一条稍贵却更省中转的路线。这就是**带限制的最短路**。

别被「带限制」三个字吓到。它不是新算法，只是在上一篇 Dijkstra 的基础上，把状态从「一个点」扩展成「点 + 约束」。力扣第 787 题「[K 站中转内最便宜的航班](https://leetcode.cn/problems/cheapest-flights-within-k-stops/)」就是标准例子。

![带限制最短路的状态升维](assets/pictures_auto/fig-3-31-dijkstra-state.png)

## 一、标准 Dijkstra 的局限

上一篇的 `distTo[v]` 只回答一个问题：**从起点到 `v` 的最小代价是多少**。可加上「最多中转 `k` 次」「油箱只够跑 `x` 公里」「必须在截止时间前到达」这类约束后，代价最小的那条路可能已经把限制用光了，反而是一条稍贵但更省限制的路能走到终点。

所以只记录「到了 `v`」不够，还得记录「到了 `v`，并且用掉了多少限制」。一个点不能只用一个编号来描述，要用一个多元组来描述。

## 二、把状态升维

把状态从 `v` 扩展成 `(v, used)`，含义是「到达 `v`，并且已经用掉 `used` 个单位的限制」。距离数组也跟着升维：

```text
distTo[v][used] = 到达 v 且用掉 used 个单位限制的最小代价
堆元素           = (node, used, cost)，按 cost 从小到大排序
```

每次从堆里弹出代价最小的状态，用它的一条出边扩展出 `(next, used + delta, cost + w)`。只要新状态的代价比 `distTo[next][used + delta]` 更小，就更新并入堆。约束有几个维度，状态就加几维，Dijkstra 的骨架一行都不用改。

这里再强调一次过期判断：同一 `(node, used)` 可能被多次入堆，弹出时如果 `cost > distTo[node][used]`，说明是旧记录，直接跳过。这个判断和标准 Dijkstra 里的 `dist > distTo[u]` 完全对应。

## 三、例题：K 站中转内最便宜的航班

力扣 787 题：有 `n` 个城市，`flights[i] = (from, to, price)` 表示一条航班，从 `src` 出发到 `dst`，最多经过 `k` 站中转，求最便宜的价格；走不到返回 -1。

「最多 `k` 站中转」等价于「最多走 `k + 1` 条边」。于是定义 `steps` 为已经用掉的边数，`distTo[v][steps]` 表示用 `steps` 条边到达 `v` 的最小花费，起点状态是 `(src, 0, 0)`。

两个细节：

1. 弹出状态时如果 `node == dst`，因为优先队列按花费排序，这就是最小花费，可以直接返回；
2. 扩展时只允许 `steps + 1 <= k + 1`，超出限制的状态不入堆。

图仍然用统一的邻接表 `List<int[]>[] graph`，`graph[u]` 里的 `{v, price}` 表示一条从 `u` 到 `v` 的航班。

```java
class Solution {
    public int findCheapestPrice(int n, int[][] flights, int src, int dst, int k) {
        List<int[]>[] graph = new List[n];
        for (int i = 0; i < n; i++) graph[i] = new ArrayList<>();
        for (int[] f : flights) {
            graph[f[0]].add(new int[]{f[1], f[2]});
        }

        int maxEdges = k + 1; // 最多能走的边数
        int[][] distTo = new int[n][maxEdges + 1];
        for (int[] row : distTo) Arrays.fill(row, Integer.MAX_VALUE);
        distTo[src][0] = 0;

        // 堆元素：{节点, 已用边数, 花费}
        PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> a[2] - b[2]);
        pq.offer(new int[]{src, 0, 0});

        while (!pq.isEmpty()) {
            int[] cur = pq.poll();
            int u = cur[0], steps = cur[1], cost = cur[2];
            if (cost > distTo[u][steps]) continue; // 过期状态
            if (u == dst) return cost;             // 按花费排序，首次弹出即最优
            if (steps == maxEdges) continue;       // 不能再多走一条边

            for (int[] e : graph[u]) {
                int v = e[0], nc = cost + e[1];
                if (nc < distTo[v][steps + 1]) {
                    distTo[v][steps + 1] = nc;
                    pq.offer(new int[]{v, steps + 1, nc});
                }
            }
        }
        return -1;
    }
}
```

```go
import (
	"container/heap"
	"math"
)

type State struct {
    node  int
    steps int
    cost  int
}

type minHeap []State

func (h minHeap) Len() int            { return len(h) }
func (h minHeap) Less(i, j int) bool  { return h[i].cost < h[j].cost }
func (h minHeap) Swap(i, j int)       { h[i], h[j] = h[j], h[i] }
func (h *minHeap) Push(x interface{}) { *h = append(*h, x.(State)) }
func (h *minHeap) Pop() interface{} {
    old := *h
    n := len(old)
    x := old[n-1]
    *h = old[:n-1]
    return x
}

func findCheapestPrice(n int, flights [][]int, src int, dst int, k int) int {
    graph := make([][][2]int, n)
    for _, f := range flights {
        graph[f[0]] = append(graph[f[0]], [2]int{f[1], f[2]})
    }

    maxEdges := k + 1
    distTo := make([][]int, n)
    for i := range distTo {
        distTo[i] = make([]int, maxEdges+1)
        for j := range distTo[i] {
            distTo[i][j] = math.MaxInt32
        }
    }
    distTo[src][0] = 0

    pq := &minHeap{{src, 0, 0}}
    heap.Init(pq)

    for pq.Len() > 0 {
        cur := heap.Pop(pq).(State)
        if cur.cost > distTo[cur.node][cur.steps] {
            continue // 过期状态
        }
        if cur.node == dst {
            return cur.cost // 按花费排序，首次弹出即最优
        }
        if cur.steps == maxEdges {
            continue // 不能再多走一条边
        }
        for _, e := range graph[cur.node] {
            v, nc := e[0], cur.cost+e[1]
            if nc < distTo[v][cur.steps+1] {
                distTo[v][cur.steps+1] = nc
                heap.Push(pq, State{v, cur.steps + 1, nc})
            }
        }
    }
    return -1
}
```

```typescript
interface State {
    node: number;
    steps: number;
    cost: number;
}

class MinHeap {
    private data: State[] = [];
    get size(): number { return this.data.length; }

    push(s: State): void {
        this.data.push(s);
        let i = this.data.length - 1;
        while (i > 0) {
            const p = (i - 1) >> 1;
            if (this.data[p].cost <= this.data[i].cost) break;
            [this.data[p], this.data[i]] = [this.data[i], this.data[p]];
            i = p;
        }
    }

    pop(): State {
        const top = this.data[0];
        const last = this.data.pop()!;
        if (this.data.length > 0) {
            this.data[0] = last;
            let i = 0;
            while (true) {
                const l = i * 2 + 1, r = l + 1;
                let m = i;
                if (l < this.data.length && this.data[l].cost < this.data[m].cost) m = l;
                if (r < this.data.length && this.data[r].cost < this.data[m].cost) m = r;
                if (m === i) break;
                [this.data[m], this.data[i]] = [this.data[i], this.data[m]];
                i = m;
            }
        }
        return top;
    }
}

function findCheapestPrice(
    n: number, flights: number[][], src: number, dst: number, k: number
): number {
    const graph: number[][][] = Array.from({ length: n }, () => []);
    for (const [u, v, w] of flights) graph[u].push([v, w]);

    const maxEdges = k + 1;
    const distTo: number[][] = Array.from(
        { length: n }, () => new Array(maxEdges + 1).fill(Infinity)
    );
    distTo[src][0] = 0;

    const pq = new MinHeap();
    pq.push({ node: src, steps: 0, cost: 0 });

    while (pq.size > 0) {
        const cur = pq.pop();
        if (cur.cost > distTo[cur.node][cur.steps]) continue; // 过期状态
        if (cur.node === dst) return cur.cost;                // 首次弹出即最优
        if (cur.steps === maxEdges) continue;                 // 不能再多走一条边

        for (const [v, w] of graph[cur.node]) {
            const nc = cur.cost + w;
            if (nc < distTo[v][cur.steps + 1]) {
                distTo[v][cur.steps + 1] = nc;
                pq.push({ node: v, steps: cur.steps + 1, cost: nc });
            }
        }
    }
    return -1;
}
```

复杂度：状态总数是 `O(V * K)`，每个状态最多扫一遍出边，堆操作 `O(log(VK))`，所以时间 `O(K(V + E) log(VK))`，空间 `O(VK + E)`。

## 四、同一套路还能怎么用

状态升维是一把万能钥匙，遇到下面这些限制都可以照搬：

- 限制「最多经过 `k` 条边」：状态用 `(node, usedEdges)`。
- 限制「剩余油量 / 剩余时间」：状态用 `(node, remaining)`，转移时减去边权。
- 限制「必须在截止时间前到达」：状态用 `(node, timeUsed)`，`distTo` 存最小花费，比如力扣 1928「规定时间内到达终点的最小花费」。

要注意代价：状态多一维，复杂度就乘一维。如果 `k` 很大而图很小，直接做 DP 或 Bellman-Ford 可能更简单；只有当约束范围可控时，扩展状态的 Dijkstra 才划算。

## 五、小结

带限制的最短路不是新算法，而是**给 Dijkstra 的状态加维度**。做题时先问自己：除了「当前在哪个点」，还需要记住什么，才能判断下一步是否合法？把这件事塞进状态，把代价作为堆的排序键，剩下的流程和标准 Dijkstra 一模一样。
