上一篇文章里，BFS 靠「一层一层扩散」解决了无权图的最短路。可现实中的路径往往带权重：道路有长度，航班有票价，网络有延迟。这时候「边数少」不等于「代价小」，BFS 就不好使了。本文从标准 BFS 推导出 Dijkstra 算法，讲清楚它为什么正确、为什么怕负权边，最后用「[网络延迟时间](https://leetcode.cn/problems/network-delay-time/)」收尾。

![Dijkstra 逐步确定最短距离](assets/pictures_auto/fig-3-30-dijkstra.png)

## 一、BFS 为什么不够

标准 BFS 把图当成无权图，队列按「边数」逐层扩散，所以第一次到达某个点时，走的一定是边数最少的路径。但在加权图里，一条边的代价可以很大。比如从起点到 `A` 直接有一条权重 100 的边，而绕两步走 `A` 只要 `1 + 1`，BFS 会先选中那条 100 的边，显然不是最优。

所以我们要把「步数」换成「从起点到当前节点的路径权重和」，并且永远先扩展当前代价最小的节点。这就是**优先队列 + 贪心**，也是 Dijkstra 的全部精髓。

## 二、和标准 BFS 的两个差别

1. 普通队列换成优先队列：队列里放 `(节点, 从起点到它的距离)`，按距离从小到大出队，保证先处理「目前看来最近」的点。
2. 用 `distTo` 数组替代 `visited`：`distTo[v]` 记录目前已知的、从起点到 `v` 的最短距离。

为什么 `distTo` 能防止死循环？因为我们只在找到更短的路时才把新状态入队，也就是满足 `nextDist < distTo[next]`。在非负权重下，距离只会被严格改小，不可能无限循环；同时，弹出一个状态时，如果它的距离已经大于 `distTo` 里记录的值，说明这是一条过期的旧记录，直接跳过即可。

再说说 `visited` 的作用。标准 BFS 里每个点只入队一次，所以用一个 `visited` 数组就够了。Dijkstra 里同一个点可能以不同距离多次入队，我们不需要额外的 `visited`：`distTo` 加「过期判断」已经完成了「最终确定一个点的最短距离」这件事。当然，你也可以在节点第一次弹出时标记 `visited`，因为第一次弹出时它的距离就是最终答案。

## 三、Dijkstra 模板

图用统一的邻接表表示：`List<int[]>[] graph`，其中 `graph[u]` 里的每个 `int[]{v, w}` 表示一条从 `u` 到 `v`、权重为 `w` 的边。下面这段代码就是 Dijkstra 的核心骨架。

```java
class State {
    int id;             // 节点编号
    int distFromStart;  // 从起点到该节点的距离

    State(int id, int distFromStart) {
        this.id = id;
        this.distFromStart = distFromStart;
    }
}

int[] dijkstra(List<int[]>[] graph, int start) {
    int n = graph.length;
    int[] distTo = new int[n];
    Arrays.fill(distTo, Integer.MAX_VALUE);
    distTo[start] = 0;

    // 按距离从小到大排序
    PriorityQueue<State> pq = new PriorityQueue<>(
        (a, b) -> a.distFromStart - b.distFromStart
    );
    pq.offer(new State(start, 0));

    while (!pq.isEmpty()) {
        State cur = pq.poll();
        int u = cur.id;
        int d = cur.distFromStart;
        if (d > distTo[u]) continue; // 过期状态，跳过

        for (int[] e : graph[u]) {
            int v = e[0], w = e[1];
            int nextDist = d + w;
            if (nextDist < distTo[v]) {
                distTo[v] = nextDist;
                pq.offer(new State(v, nextDist));
            }
        }
    }
    return distTo;
}
```

```go
import (
	"container/heap"
	"math"
)

type State struct {
    id   int
    dist int
}

type minHeap []State

func (h minHeap) Len() int           { return len(h) }
func (h minHeap) Less(i, j int) bool { return h[i].dist < h[j].dist }
func (h minHeap) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *minHeap) Push(x interface{}) { *h = append(*h, x.(State)) }
func (h *minHeap) Pop() interface{} {
    old := *h
    n := len(old)
    x := old[n-1]
    *h = old[:n-1]
    return x
}

func dijkstra(graph [][][2]int, start int) []int {
    n := len(graph)
    distTo := make([]int, n)
    for i := range distTo {
        distTo[i] = math.MaxInt32
    }
    distTo[start] = 0

    pq := &minHeap{{start, 0}}
    heap.Init(pq)

    for pq.Len() > 0 {
        cur := heap.Pop(pq).(State)
        if cur.dist > distTo[cur.id] {
            continue // 过期状态，跳过
        }
        for _, e := range graph[cur.id] {
            v, w := e[0], e[1]
            nd := cur.dist + w
            if nd < distTo[v] {
                distTo[v] = nd
                heap.Push(pq, State{v, nd})
            }
        }
    }
    return distTo
}
```

```typescript
interface State {
    id: number;
    dist: number;
}

class MinHeap {
    private data: State[] = [];
    get size(): number { return this.data.length; }

    push(s: State): void {
        this.data.push(s);
        let i = this.data.length - 1;
        while (i > 0) {
            const p = (i - 1) >> 1;
            if (this.data[p].dist <= this.data[i].dist) break;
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
                if (l < this.data.length && this.data[l].dist < this.data[m].dist) m = l;
                if (r < this.data.length && this.data[r].dist < this.data[m].dist) m = r;
                if (m === i) break;
                [this.data[m], this.data[i]] = [this.data[i], this.data[m]];
                i = m;
            }
        }
        return top;
    }
}

function dijkstra(graph: number[][][], start: number): number[] {
    const n = graph.length;
    const distTo = new Array(n).fill(Infinity);
    distTo[start] = 0;

    const pq = new MinHeap();
    pq.push({ id: start, dist: 0 });

    while (pq.size > 0) {
        const cur = pq.pop();
        if (cur.dist > distTo[cur.id]) continue; // 过期状态，跳过

        for (const [v, w] of graph[cur.id]) {
            const nd = cur.dist + w;
            if (nd < distTo[v]) {
                distTo[v] = nd;
                pq.push({ id: v, dist: nd });
            }
        }
    }
    return distTo;
}
```

复杂度：每次成功松弛对应一次入堆，最多 `E` 次，堆操作是 `O(log V)`，所以时间 `O((V + E) log V)`，空间 `O(V + E)`。

## 四、为什么不能处理负权边

Dijkstra 的正确性依赖一个贪心结论：**优先队列里当前距离最小的点，它的最短距离已经确定，之后不会再被改小**。因为所有边权非负，任何「绕路」都只会让路径更长，不可能凭空变短。

一旦出现负权边，这个结论立刻崩塌。假设 `s -> a` 权重 1，`s -> b` 权重 2，`b -> a` 权重 -10。算法先弹出 `a`（距离 1）并把它当成最终答案，可真正的最短路是 `s -> b -> a = -8`。已经确定的点被后面的负边推翻，贪心失效。所以带负权的图要改用 Bellman-Ford 或 SPFA，不能硬套 Dijkstra。

## 五、例题：网络延迟时间

力扣 743 题：有 `n` 个网络节点，`times[i] = (u, v, w)` 表示信号从 `u` 传到 `v` 需要 `w` 时间，从节点 `k` 发出信号，求所有节点都收到信号所需的最短时间；如果有节点收不到，返回 -1。

思路很直接：从 `k` 出发跑一遍 Dijkstra，得到 `distTo[1..n]`，答案就是这些距离中的最大值；只要有某个点仍是 `INF`，说明它不可达，返回 -1。

```java
class Solution {
    public int networkDelayTime(int[][] times, int n, int k) {
        List<int[]>[] graph = new List[n + 1];
        for (int i = 1; i <= n; i++) graph[i] = new ArrayList<>();
        for (int[] t : times) {
            graph[t[0]].add(new int[]{t[1], t[2]});
        }

        int[] distTo = new int[n + 1];
        Arrays.fill(distTo, Integer.MAX_VALUE);
        distTo[k] = 0;

        PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> a[1] - b[1]);
        pq.offer(new int[]{k, 0}); // {节点, 距离}

        while (!pq.isEmpty()) {
            int[] cur = pq.poll();
            int u = cur[0], d = cur[1];
            if (d > distTo[u]) continue;

            for (int[] e : graph[u]) {
                int v = e[0], nd = d + e[1];
                if (nd < distTo[v]) {
                    distTo[v] = nd;
                    pq.offer(new int[]{v, nd});
                }
            }
        }

        int ans = 0;
        for (int i = 1; i <= n; i++) {
            if (distTo[i] == Integer.MAX_VALUE) return -1;
            ans = Math.max(ans, distTo[i]);
        }
        return ans;
    }
}
```

```go
import (
	"container/heap"
	"math"
)

type State struct {
    id   int
    dist int
}

type minHeap []State

func (h minHeap) Len() int           { return len(h) }
func (h minHeap) Less(i, j int) bool { return h[i].dist < h[j].dist }
func (h minHeap) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *minHeap) Push(x interface{}) { *h = append(*h, x.(State)) }
func (h *minHeap) Pop() interface{} {
    old := *h
    n := len(old)
    x := old[n-1]
    *h = old[:n-1]
    return x
}

func networkDelayTime(times [][]int, n int, k int) int {
    graph := make([][][2]int, n+1)
    for _, t := range times {
        graph[t[0]] = append(graph[t[0]], [2]int{t[1], t[2]})
    }

    distTo := make([]int, n+1)
    for i := range distTo {
        distTo[i] = math.MaxInt32
    }
    distTo[k] = 0

    pq := &minHeap{{k, 0}}
    heap.Init(pq)

    for pq.Len() > 0 {
        cur := heap.Pop(pq).(State)
        if cur.dist > distTo[cur.id] {
            continue
        }
        for _, e := range graph[cur.id] {
            v, nd := e[0], cur.dist+e[1]
            if nd < distTo[v] {
                distTo[v] = nd
                heap.Push(pq, State{v, nd})
            }
        }
    }

    ans := 0
    for i := 1; i <= n; i++ {
        if distTo[i] == math.MaxInt32 {
            return -1
        }
        if distTo[i] > ans {
            ans = distTo[i]
        }
    }
    return ans
}
```

```typescript
interface State {
    id: number;
    dist: number;
}

class MinHeap {
    private data: State[] = [];
    get size(): number { return this.data.length; }

    push(s: State): void {
        this.data.push(s);
        let i = this.data.length - 1;
        while (i > 0) {
            const p = (i - 1) >> 1;
            if (this.data[p].dist <= this.data[i].dist) break;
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
                if (l < this.data.length && this.data[l].dist < this.data[m].dist) m = l;
                if (r < this.data.length && this.data[r].dist < this.data[m].dist) m = r;
                if (m === i) break;
                [this.data[m], this.data[i]] = [this.data[i], this.data[m]];
                i = m;
            }
        }
        return top;
    }
}

function networkDelayTime(times: number[][], n: number, k: number): number {
    const graph: number[][][] = Array.from({ length: n + 1 }, () => []);
    for (const [u, v, w] of times) {
        graph[u].push([v, w]);
    }

    const distTo = new Array(n + 1).fill(Infinity);
    distTo[k] = 0;

    const pq = new MinHeap();
    pq.push({ id: k, dist: 0 });

    while (pq.size > 0) {
        const cur = pq.pop();
        if (cur.dist > distTo[cur.id]) continue;

        for (const [v, w] of graph[cur.id]) {
            const nd = cur.dist + w;
            if (nd < distTo[v]) {
                distTo[v] = nd;
                pq.push({ id: v, dist: nd });
            }
        }
    }

    let ans = 0;
    for (let i = 1; i <= n; i++) {
        if (distTo[i] === Infinity) return -1;
        ans = Math.max(ans, distTo[i]);
    }
    return ans;
}
```

（Go 与 TypeScript 的代码块自带堆实现，复制到对应语言的文件里即可运行。）

复杂度：时间 `O((V + E) log V)`，空间 `O(V + E)`。

## 六、小结

Dijkstra 不是全新的算法，它就是「用优先队列的 BFS」：把步数换成权重和，把 `visited` 换成 `distTo`，再用过期判断丢弃旧状态。记住它成立的前提是边权非负。掌握了这个骨架，下篇我们会把状态从「一个点」扩展成「点 + 约束」，去解决带中转次数、油量限制的最短路问题。
