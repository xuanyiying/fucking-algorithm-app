一笔画游戏你可能玩过：不抬笔、不重复地描完所有线条。把它抽象成图论问题，就是求一条经过图中**每条边恰好一次**的路径。如果这条路径最后回到起点，叫**欧拉回路**；如果从一点走到另一点，叫**欧拉路径**。力扣第 332 题「[重新安排行程](https://leetcode.cn/problems/reconstruct-itinerary/)」就是它在行程安排上的应用题。

注意这里约束的对象是「边」而不是「点」。把每个点恰好访问一次的路径叫哈密顿路径，那个问题是 NP 难的；而欧拉路径只要求边，判定和构造都能做到线性时间，这正是它可爱的地方。

![Hierholzer 算法求欧拉路径](assets/pictures_auto/fig-3-29-hierholzer.png)

## 一、存在条件：连通性 + 奇度点个数

先看无向图。把每条边想成一次「一进一出」：路径每经过一个中间点，都要用掉它的两条边（一条进、一条出），所以中间点的度数必须是偶数。只有起点和终点允许「只出不进」或「只进不出」，因此它们可以是奇数度。

于是无向图存在欧拉路径的充要条件只有两条：

1. 忽略孤立点后，图是连通的，即所有带边的点属于同一个连通块；
2. 奇度顶点的个数是 0 或 2。0 个对应欧拉回路，可以从任意点出发；2 个对应欧拉路径，必须从一个奇度点出发、在另一个奇度点结束。

奇度点一旦达到 4 个就无解，因为一条路径最多只有两个端点。

有向图同理，只不过「度数」要拆成入度和出度：

1. 忽略方向后图连通；
2. 所有点入度等于出度，存在欧拉回路；或者恰好一个点出度比入度大 1（起点）、一个点入度比出度大 1（终点），其余点入度等于出度，存在欧拉路径。

## 二、Hierholzer：遍历所有边的 DFS 逆后序

普通图遍历用 `visited` 标记点，保证每个点只进一次。但欧拉路径要求每条边只走一次，**该标记的是边而不是点**：一个点完全可能被经过很多次，只要每次走的边不同。

Hierholzer 的思路非常朴素：从起点开始 DFS，每到一个点，就把它身上还没走过的边一条条走下去；当这个点再也无路可走时，把它记入后序列表。最后把后序列表整体反转，就是欧拉路径。

为什么反转后就对了？因为一个点是在「它的所有出路都走完」之后才被记录的，反转后它就会排在这些出路之前，正好符合「先到它、再走它的边」的顺序。这和二叉树后序遍历、拓扑排序的 DFS 写法是同一个套路。

实现时用邻接表 `List<int[]>[] graph`，其中每个 `int[]{v, edgeId}` 表示一条通向 `v` 的边；`cur[u]` 是点 `u` 下一条还没走的边的下标。走一条边就把 `cur[u]` 加一，天然做到每条边只走一次。下面是有向图版本，`edgeCount` 用来判断是否真的走完了所有边：如果最终后序长度不是 `E + 1`，说明图不满足欧拉条件，返回空列表。

```java
class Hierholzer {
    List<int[]>[] graph;   // graph[u] = {v, edgeId}
    int[] cur;             // cur[u] = 点 u 下一条待走的边的下标
    List<Integer> post = new ArrayList<>();

    Hierholzer(List<int[]>[] graph) {
        this.graph = graph;
        this.cur = new int[graph.length];
    }

    void dfs(int u) {
        while (cur[u] < graph[u].size()) {
            int[] e = graph[u].get(cur[u]++);
            dfs(e[0]);
        }
        post.add(u); // 所有出边走完才记录自己
    }

    // 返回欧拉路径经过的节点序列；无解返回空列表
    List<Integer> eulerPath(int start, int edgeCount) {
        dfs(start);
        if (post.size() != edgeCount + 1) return new ArrayList<>();
        Collections.reverse(post);
        return post;
    }
}
```

```go
type Hierholzer struct {
    graph [][][2]int // graph[u] = {v, edgeId}
    cur   []int
    post  []int
}

func NewHierholzer(graph [][][2]int) *Hierholzer {
    return &Hierholzer{graph: graph, cur: make([]int, len(graph))}
}

func (h *Hierholzer) dfs(u int) {
    for h.cur[u] < len(h.graph[u]) {
        e := h.graph[u][h.cur[u]]
        h.cur[u]++
        h.dfs(e[0])
    }
    h.post = append(h.post, u) // 所有出边走完才记录自己
}

func (h *Hierholzer) EulerPath(start, edgeCount int) []int {
    h.dfs(start)
    if len(h.post) != edgeCount+1 {
        return []int{}
    }
    for i, j := 0, len(h.post)-1; i < j; i, j = i+1, j-1 {
        h.post[i], h.post[j] = h.post[j], h.post[i]
    }
    return h.post
}
```

```typescript
class Hierholzer {
    graph: number[][][]; // graph[u] = [v, edgeId][]
    cur: number[];
    post: number[] = [];

    constructor(graph: number[][][]) {
        this.graph = graph;
        this.cur = new Array(graph.length).fill(0);
    }

    private dfs(u: number): void {
        while (this.cur[u] < this.graph[u].length) {
            const e = this.graph[u][this.cur[u]++];
            this.dfs(e[0]);
        }
        this.post.push(u); // 所有出边走完才记录自己
    }

    eulerPath(start: number, edgeCount: number): number[] {
        this.dfs(start);
        if (this.post.length !== edgeCount + 1) return [];
        return this.post.reverse();
    }
}
```

上面是有向图版本。无向图的区别只在于：正反两条边要共享同一个 `edgeId`，并且用一个 `used` 数组跳过已经走过的反向边，避免把同一条边来回走两次。

复杂度：每个点和每条边各处理一次，时间 `O(V + E)`，空间 `O(V + E)`。

## 三、例题：重新安排行程

题目给一堆机票 `[from, to]`，要求从 `"JFK"` 出发，把所有机票恰好用一次，返回字典序最小的行程。把机场看成点、机票看成有向边，这就是求一条从 `JFK` 出发的欧拉路径，题目保证至少存在一条合法行程。

「字典序最小」体现在选边的顺序上：对每个机场，用最小堆存它的所有目的地，每次优先走字典序最小的那条边。由于 Hierholzer 得到的是逆后序，我们把它头插进结果，等价于「后序 + 反转」，就能得到最小字典序的行程。

```java
class Solution {
    Map<String, PriorityQueue<String>> graph = new HashMap<>();
    LinkedList<String> route = new LinkedList<>();

    public List<String> findItinerary(List<List<String>> tickets) {
        for (List<String> t : tickets) {
            graph.computeIfAbsent(t.get(0), k -> new PriorityQueue<>()).offer(t.get(1));
        }
        dfs("JFK");
        return route;
    }

    private void dfs(String from) {
        PriorityQueue<String> pq = graph.get(from);
        while (pq != null && !pq.isEmpty()) {
            dfs(pq.poll()); // 先走字典序最小的边
        }
        route.addFirst(from); // 头插等价于后序加反转
    }
}
```

```go
import (
	"container/heap"
)

func findItinerary(tickets [][]string) []string {
    graph := make(map[string]*minHeap)
    for _, t := range tickets {
        from, to := t[0], t[1]
        if graph[from] == nil {
            graph[from] = &minHeap{}
        }
        heap.Push(graph[from], to)
    }

    var route []string
    var dfs func(string)
    dfs = func(from string) {
        h := graph[from]
        for h != nil && h.Len() > 0 {
            dfs(heap.Pop(h).(string)) // 先走字典序最小的边
        }
        route = append(route, from)
    }
    dfs("JFK")

    for i, j := 0, len(route)-1; i < j; i, j = i+1, j-1 {
        route[i], route[j] = route[j], route[i]
    }
    return route
}

type minHeap []string

func (h minHeap) Len() int           { return len(h) }
func (h minHeap) Less(i, j int) bool { return h[i] < h[j] }
func (h minHeap) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *minHeap) Push(x interface{}) { *h = append(*h, x.(string)) }
func (h *minHeap) Pop() interface{} {
    old := *h
    n := len(old)
    x := old[n-1]
    *h = old[:n-1]
    return x
}
```

```typescript
class MinHeap {
    private data: string[] = [];
    get size(): number { return this.data.length; }

    push(s: string): void {
        this.data.push(s);
        let i = this.data.length - 1;
        while (i > 0) {
            const p = (i - 1) >> 1;
            if (this.data[p] <= this.data[i]) break;
            [this.data[p], this.data[i]] = [this.data[i], this.data[p]];
            i = p;
        }
    }

    pop(): string {
        const top = this.data[0];
        const last = this.data.pop()!;
        if (this.data.length > 0) {
            this.data[0] = last;
            let i = 0;
            while (true) {
                const l = i * 2 + 1, r = l + 1;
                let m = i;
                if (l < this.data.length && this.data[l] < this.data[m]) m = l;
                if (r < this.data.length && this.data[r] < this.data[m]) m = r;
                if (m === i) break;
                [this.data[m], this.data[i]] = [this.data[i], this.data[m]];
                i = m;
            }
        }
        return top;
    }
}

function findItinerary(tickets: string[][]): string[] {
    const graph = new Map<string, MinHeap>();
    for (const [from, to] of tickets) {
        if (!graph.has(from)) graph.set(from, new MinHeap());
        graph.get(from)!.push(to);
    }

    const route: string[] = [];
    const dfs = (from: string): void => {
        const h = graph.get(from);
        while (h && h.size > 0) {
            dfs(h.pop()); // 先走字典序最小的边
        }
        route.push(from);
    };
    dfs("JFK");
    return route.reverse();
}
```

复杂度：每条边进出堆一次，时间 `O(E log E)`，空间 `O(V + E)`。

## 四、小结

欧拉路径的判断只看两件事：连通性和奇度点个数；构造则用「遍历所有边」的 DFS，记录逆后序再反转。把 `visited` 从点搬到边上，是这类题和普通图遍历最关键的区别。记住 Hierholzer 的模板，遇到「一笔画」「行程重排」这类必须用完所有边的题，直接套上去即可。
