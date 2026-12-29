读完本文，你不仅学会了算法套路，还可以顺便解决如下题目：

| LeetCode | 力扣 | 难度 |
| --- | --- | --- |
| [1334. Find the City With the Smallest Number of Neighbors at a Threshold Distance](https://leetcode.com/problems/find-the-city-with-the-smallest-number-of-neighbors-at-a-threshold-distance/) | [1334. 阈值距离内邻居最少的城市](https://leetcode.cn/problems/find-the-city-with-the-smallest-number-of-neighbors-at-a-threshold-distance/) | 中等 |

> 前置知识
> 
> 阅读本文前，你需要先学习：
> 
> * [图结构最短路径算法概览](https://labuladong.online/zh/algo/data-structure-basic/graph-shortest-path/)
> * [动态规划算法核心套路](https://labuladong.online/zh/algo/essential-technique/dynamic-programming-framework/)

在 [图结构最短路径算法概览](https://labuladong.online/zh/algo/data-structure-basic/graph-shortest-path/) 中，我们详细介绍了图论中单源最短路径、多源最短路径、点对点最短路径几种场景，以及几种经典最短路径算法的区别与联系。

在 [787. K 站中转内最便宜的航班](https://labuladong.online/zh/algo/leetcode/cheapest-flights-within-k-stops/) 中，我们用动态规划求解过从 `src` 到 `dst` 的最短路径（点对点最短路径问题），而本文要解决的是多源最短路径问题，不能直接套用。

Floyd 算法基于动态规划思想，代码实现非常简单，但想要彻底理解其原理，需要费点功夫。下面先直接给出 Floyd 算法的代码，然后再详细讲解状态转移方程的推导过程，最后用一道例题把整套流程串起来。

![Floyd 算法以 k 为中转](assets/pictures_auto/fig-3-19-floyd.png)

## Floyd 算法代码

Floyd 算法的代码如下，其中 `Graph` 是 [图结构代码实现](https://labuladong.online/zh/algo/data-structure-basic/graph-basic/) 中的通用接口：

```java
int[][] floyd(Graph graph) {
    int n = graph.nodeCount();

    // 定义：dp[i][j] 的值为节点 i 到节点 j 的最短路径权重
    int[][] dp = new int[n][n];

    // base case
    // 节点到其自身的路径权重为 0，所以 dp[i][i] 初始化为 0
    // 对于直接相邻的节点，dp[i][j] 初始化为边的权重
    // 对于不直接相邻的节点，dp[i][j] 初始化为 +inf
    for (int i = 0; i < n; i++) {
        Arrays.fill(dp[i], Integer.MAX_VALUE);
    }
    for (int i = 0; i < n; i++) {
        dp[i][i] = 0;
    }
    for (int i = 0; i < n; i++) {
        for (Edge edge : graph.neighbors(i)) {
            int j = edge.to;
            int weight = edge.weight;
            dp[i][j] = weight;
        }
    }

    // 状态转移
    for (int k = 0; k < n; k++) {
        for (int i = 0; i < n; i++) {
            for (int j = 0; j < n; j++) {
                // 为了防止 dp[i][k] + dp[k][j] 导致 int 溢出，需要额外判断
                if (dp[i][k] != Integer.MAX_VALUE && dp[k][j] != Integer.MAX_VALUE) {
                    dp[i][j] = Math.min(dp[i][j], dp[i][k] + dp[k][j]);
                }
            }
        }
    }
    return dp;
}

// 计算多源最短路径
// 其中 dist[i][j] 为节点 i 到节点 j 的最短路径权重
int[][] dist = floyd(graph);
```

可以看出上述代码就是一个标准的动态规划问题的解法代码，其中：

`dp` 数组的定义是 `dp[i][j]` 存储节点 `i` 到节点 `j` 的最短路径权重。

对于直接相邻的节点 `i, j`，`dp[i][j]` 的值初始化为边的权重，不直接相邻的节点，初始化为 `+inf`，这就是 base case。

状态转移方程就是三层嵌套 for 循环的部分，也是 Floyd 算法的核心：

```java
// 状态转移
for (int k = 0; k < n; k++) {
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
            // 防止 dp[i][k] + dp[k][j] 溢出
            if (dp[i][k] != Integer.MAX_VALUE && dp[k][j] != Integer.MAX_VALUE) {
                dp[i][j] = Math.min(dp[i][j], dp[i][k] + dp[k][j]);
            }
        }
    }
}
```

这样，Floyd 算法就完成了，时间复杂度是 O(n^3)，空间复杂度是 O(n^2)，其中 n 是图的节点数。

## 状态转移方程的推导

代码一共就三层循环，看着像「暴力枚举」，其实它是一道正儿八经的 DP 题。把状态定义补全，`k` 为什么必须写在最外层、二维数组为什么够用，就全都清楚了。

**先看一维：`dp[i][j]` 是什么。**

最朴素的写法就是一张二维表，`dp[i][j]` 表示节点 `i` 到节点 `j` 的最短路径权重。初始化时能填的只有两类信息：自己到自己是 0，直接有边的填边权，没有直接边的填 `+inf`（暂时到不了）。这就是 base case。

问题是，光凭直连的信息，`dp` 只能表达「一步到位」，没法表达「绕个路反而更近」。要做状态转移，就必须给「绕路」这件事找一个可以刻画的东西。

**再加一维：允许哪些节点作为中转。**

最短路径可以拆开看：一条从 `i` 到 `j` 的路径，中间经过的那些节点就是「中转点」。我们让中转点的可用范围一点点变大，就得到了 DP 的阶段。为了讲清楚，下面把节点编号写成 1 到 n（代码里是 0 到 n-1，差一位而已），定义：

```text
dp[k][i][j] = 只允许把编号 1..k 的节点作为中转点时，
              节点 i 到节点 j 的最短路径权重
```

`k` 就是「允许经过的中间节点集合」的大小。`k = 0` 时一个中转点都不许用，`i` 到 `j` 只能直连，正好是前面那张初始化表：

```text
dp[0][i][j] = 0            如果 i == j
dp[0][i][j] = weight(i,j)  如果 i、j 之间有边
dp[0][i][j] = +inf         如果 i、j 之间没有边
```

随着 `k` 从 0 涨到 n，中转点集合从空集一路长成全集：{} → {1} → {1,2} → … → {1..n}。`k = n` 时任何节点都能当中转，`dp[n][i][j]` 就是最终答案。所以 Floyd 的本质是：**按「中转点集合的大小」划分阶段，逐层递推**。

**转移：第 k 个节点到底用不用。**

从 `dp[k-1]` 推到 `dp[k]`，唯一的变化是「节点 `k` 变得可以当中转了」。对任意 `i`、`j`，只有两种可能：

1. 不用 `k` 中转：路径和上一层完全相同，代价是 `dp[k-1][i][j]`；
2. 用 `k` 中转：路径被切成 `i -> k` 和 `k -> j` 两段，而这两段的中间点只能在 `1..k-1` 里挑（`k` 自己只能当切点，否则就是在圈里打转），代价是 `dp[k-1][i][k] + dp[k-1][k][j]`。

两者取较小值，就得到状态转移方程：

```text
dp[k][i][j] = min(
    dp[k-1][i][j],
    dp[k-1][i][k] + dp[k-1][k][j]
)
```

注意等号右边清一色是 `dp[k-1]`，没有出现 `dp[k]`。意思是这一层的每个 `(i, j)` 都必须基于上一层的完整结果来算，这正是「阶段」二字的含义。

如果老老实实照这个式子写，就得存 n 张 n×n 的表：

```text
// dp 是三维数组，k 表示阶段
for k in 1..n:                      // 新允许节点 k 作为中转
    for i in 1..n:
        for j in 1..n:
            dp[k][i][j] = min(
                dp[k-1][i][j],
                dp[k-1][i][k] + dp[k-1][k][j]
            )

answer = dp[n]                      // 允许全部节点中转后的结果
```

**为什么可以压掉 k 这一维。**

上面的写法需要 n 张表，空间是 O(n^3)。但有一个关键事实：新允许节点 `k` 之后，`dp[k][i][k]` 和 `dp[k][k][j]` 根本不会变好。

因为「从 `i` 到 `k`，允许经过 `k`」和「从 `i` 到 `k`，不允许经过 `k`」是一回事——终点就是 `k`，再拿 `k` 当中转纯属绕圈。在没有负环的前提下 `dp[k-1][k][k] = 0`，于是：

```text
dp[k][i][k] = min(dp[k-1][i][k], dp[k-1][i][k] + dp[k-1][k][k])
            = dp[k-1][i][k]

dp[k][k][j] = min(dp[k-1][k][j], dp[k-1][k][k] + dp[k-1][k][j])
            = dp[k-1][k][j]
```

也就是说，在第 k 层原地更新时，读到的 `dp[i][k]` 和 `dp[k][j]` 已经是最优值，仍然等于上一层的值，不会被本轮写坏；而 `dp[i][j]` 只依赖第 k 行和第 k 列，`i`、`j` 怎么遍历都不会互相干扰。既然如此，历史层就没必要保留，只留一张二维表原地滚动：

```text
dp[i][j] = min(dp[i][j], dp[i][k] + dp[k][j])
```

这就解释了代码里为什么只有一个 `dp` 二维数组：空间从 O(n^3) 压缩到了 O(n^2)。

**k 为什么必须写最外层。**

压成二维数组之后，循环顺序就不能随便调换了。`k` 是 DP 的阶段编号，必须「先把第 k 层全部算完，再进入第 k+1 层」。如果写成 `i`、`j` 在外层、`k` 在最内层，就等于把不同阶段混在一起算，会漏掉组合。

举个反例（这里回到代码里 0 到 n-1 的编号）：四个节点 `0、1、2、3`，只有三条边 `0 -> 1`、`1 -> 2`、`2 -> 3`，权重都是 1。正确答案显然是 `0` 到 `3` 的最短路 `0 -> 1 -> 2 -> 3`，长度为 3。但如果 `k` 在最内层，外层先算 `i = 0`：

- 算 `dp[0][3]` 时，`k` 依次试 `0、1、2`。试 `k = 1` 需要 `dp[1][3]`，可此时 `i = 1` 这一层还没处理，`dp[1][3]` 仍是 `+inf`；试 `k = 2` 需要 `dp[2][3]`，同样还是 `+inf`。
- 于是这一轮算不出结果。等后面 `i = 1`、`i = 2` 把 `dp[1][3]`、`dp[2][3]` 补上时，`i = 0` 早已结束，不会再回头更新。

最终 `dp[0][3]` 就被漏掉了。而 `k` 放最外层时，`k = 1` 那一轮先算出 `dp[0][2] = 2`，`k = 2` 那一轮再用 `dp[0][2] + dp[2][3]` 得到 3，一步不落。

直观地说：`k` 在外层，保证「只允许前 k 个点中转」这个前提在所有 `(i, j)` 上同时成立；`k` 在内层，某些 `(i, j)` 会提前用到还没算好的、更靠后阶段的结果，DP 的依赖关系就乱了。

## 另一种语言实现

上面的代码基于 `Graph` 接口，实际刷题时更常见的做法是直接传邻接矩阵。下面换成邻接矩阵 `weight` 重写一份参考实现：`weight[i][j]` 表示 `i` 到 `j` 的边权，自身到自身为 0，没有直接边时用一个「足够大」的值表示无穷。先给 Java 版本，再给逻辑完全等价的 Go 和 TypeScript 版本。三份代码都要注意：**无穷大和任何数相加都可能溢出或失真，转移前必须先判断可达性**。

```java
// 输入邻接矩阵 weight，Integer.MAX_VALUE 表示两点之间没有直接边
int[][] floyd(int[][] weight) {
    int n = weight.length;
    int[][] dp = new int[n][n];
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
            dp[i][j] = weight[i][j];
        }
        dp[i][i] = 0;
    }

    for (int k = 0; k < n; k++) {
        for (int i = 0; i < n; i++) {
            for (int j = 0; j < n; j++) {
                // 两个无穷大相加会溢出成负数，必须先判空
                if (dp[i][k] == Integer.MAX_VALUE || dp[k][j] == Integer.MAX_VALUE) {
                    continue;
                }
                dp[i][j] = Math.min(dp[i][j], dp[i][k] + dp[k][j]);
            }
        }
    }
    return dp;
}
```

```go
import (
	"math"
)

// 输入邻接矩阵 weight，math.MaxInt32 表示两点之间没有直接边
func floyd(weight [][]int) [][]int {
    n := len(weight)
    dp := make([][]int, n)
    for i := 0; i < n; i++ {
        dp[i] = make([]int, n)
        copy(dp[i], weight[i])
        dp[i][i] = 0
    }

    for k := 0; k < n; k++ {
        for i := 0; i < n; i++ {
            for j := 0; j < n; j++ {
                // 无穷大加上任何数都会溢出，先跳过
                if dp[i][k] == math.MaxInt32 || dp[k][j] == math.MaxInt32 {
                    continue
                }
                if dp[i][k]+dp[k][j] < dp[i][j] {
                    dp[i][j] = dp[i][k] + dp[k][j]
                }
            }
        }
    }
    return dp
}
```

```typescript
// 输入邻接矩阵 weight，Infinity 表示两点之间没有直接边
function floyd(weight: number[][]): number[][] {
    const n = weight.length;
    const dp: number[][] = weight.map((row) => row.slice());
    for (let i = 0; i < n; i++) dp[i][i] = 0;

    for (let k = 0; k < n; k++) {
        for (let i = 0; i < n; i++) {
            for (let j = 0; j < n; j++) {
                // 两端只要有一端不可达（Infinity），这条中转路径就不成立
                if (!isFinite(dp[i][k]) || !isFinite(dp[k][j])) continue;
                dp[i][j] = Math.min(dp[i][j], dp[i][k] + dp[k][j]);
            }
        }
    }
    return dp;
}
```

## 例题：阈值距离内邻居最少的城市

力扣 1334 题 [阈值距离内邻居最少的城市](https://leetcode.cn/problems/find-the-city-with-the-smallest-number-of-neighbors-at-a-threshold-distance/)：有 `n` 个城市，`edges[i] = (u, v, w)` 表示城市 `u` 和 `v` 之间有一条距离为 `w` 的双向边。给定阈值 `distanceThreshold`，对每个城市统计「距离不超过阈值的其他城市」的个数，返回**邻居数最少的城市**；如果有多个城市并列最少，返回**编号最大**的那个。

这题几乎是照着 Floyd 的适用场景出的：要的是「任意两个城市之间的距离」，天然是多源最短路；城市数又不算大，正好用 Floyd 一次算完。

思路分三步：

1. 用邻接矩阵建图，`dist[u][v] = dist[v][u] = min(已有值, w)`，注意两个城市之间可能有多条边，只保留最短的一条；
2. 跑一遍 Floyd，得到任意两城之间的距离表；
3. 对每个城市 `i`，数一数有多少个 `j != i` 满足 `dist[i][j] <= distanceThreshold`。按编号从小到大遍历，用 `count <= bestCount` 更新答案，就能自动满足「并列时取编号最大」。

```java
class Solution {
    public int findTheCity(int n, int[][] edges, int distanceThreshold) {
        // 用 MAX_VALUE / 2 表示无穷，两个它相加也不会溢出
        final int INF = Integer.MAX_VALUE / 2;
        int[][] dist = new int[n][n];
        for (int i = 0; i < n; i++) {
            Arrays.fill(dist[i], INF);
            dist[i][i] = 0;
        }
        for (int[] e : edges) {
            int u = e[0], v = e[1], w = e[2];
            // 两城之间可能有多条边，只保留最短的一条
            dist[u][v] = Math.min(dist[u][v], w);
            dist[v][u] = Math.min(dist[v][u], w);
        }

        // Floyd 求全源最短路
        for (int k = 0; k < n; k++) {
            for (int i = 0; i < n; i++) {
                for (int j = 0; j < n; j++) {
                    if (dist[i][k] + dist[k][j] < dist[i][j]) {
                        dist[i][j] = dist[i][k] + dist[k][j];
                    }
                }
            }
        }

        int bestCity = -1;
        int bestCount = n;
        for (int i = 0; i < n; i++) {
            int count = 0;
            for (int j = 0; j < n; j++) {
                if (i != j && dist[i][j] <= distanceThreshold) {
                    count++;
                }
            }
            // 编号从小到大遍历，用 <= 保证并列时取到编号更大的城市
            if (count <= bestCount) {
                bestCount = count;
                bestCity = i;
            }
        }
        return bestCity;
    }
}
```

```go
import (
	"math"
)

func findTheCity(n int, edges [][]int, distanceThreshold int) int {
    // 用 MaxInt32 / 2 表示无穷，相加不会溢出
    const inf = math.MaxInt32 / 2
    dist := make([][]int, n)
    for i := 0; i < n; i++ {
        dist[i] = make([]int, n)
        for j := 0; j < n; j++ {
            dist[i][j] = inf
        }
        dist[i][i] = 0
    }
    for _, e := range edges {
        u, v, w := e[0], e[1], e[2]
        if w < dist[u][v] {
            dist[u][v] = w
            dist[v][u] = w
        }
    }

    for k := 0; k < n; k++ {
        for i := 0; i < n; i++ {
            for j := 0; j < n; j++ {
                if dist[i][k]+dist[k][j] < dist[i][j] {
                    dist[i][j] = dist[i][k] + dist[k][j]
                }
            }
        }
    }

    bestCity, bestCount := -1, n
    for i := 0; i < n; i++ {
        count := 0
        for j := 0; j < n; j++ {
            if i != j && dist[i][j] <= distanceThreshold {
                count++
            }
        }
        if count <= bestCount {
            bestCount = count
            bestCity = i
        }
    }
    return bestCity
}
```

```typescript
function findTheCity(n: number, edges: number[][], distanceThreshold: number): number {
    const dist: number[][] = Array.from({ length: n }, (_, i) =>
        Array.from({ length: n }, (_, j) => (i === j ? 0 : Infinity)),
    );
    for (const [u, v, w] of edges) {
        if (w < dist[u][v]) {
            dist[u][v] = w;
            dist[v][u] = w;
        }
    }

    for (let k = 0; k < n; k++) {
        for (let i = 0; i < n; i++) {
            for (let j = 0; j < n; j++) {
                const through = dist[i][k] + dist[k][j];
                if (through < dist[i][j]) {
                    dist[i][j] = through;
                }
            }
        }
    }

    let bestCity = -1;
    let bestCount = n;
    for (let i = 0; i < n; i++) {
        let count = 0;
        for (let j = 0; j < n; j++) {
            if (i !== j && dist[i][j] <= distanceThreshold) count++;
        }
        // 编号从小到大遍历，用 <= 让并列时取到编号更大的城市
        if (count <= bestCount) {
            bestCount = count;
            bestCity = i;
        }
    }
    return bestCity;
}
```

Floyd 部分的时间复杂度是 O(n^3)，统计部分是 O(n^2)，总时间复杂度 O(n^3)；空间复杂度 O(n^2)，用来存距离矩阵。

## 复杂度与适用场景

Floyd 本质就是三重循环，时间复杂度 O(n^3)，空间复杂度 O(n^2)，其中 n 是图的节点数。注意这里的 n 是**节点数**而不是边数，所以它对「点少边多」的图格外友好。

适合用的场景：

1. **稠密图**：边数接近 n^2 时，Floyd 的 O(n^3) 不算浪费，代码也比「跑 n 次 Dijkstra」短得多；
2. **多源最短路**：一次算出任意两点之间的距离，需要一张完整距离表时直接用它；
3. **允许负权边但没有负环**：负权只影响边的权重，不影响「枚举中转点」的正确性，转移依然成立。

顺便说，跑完 Floyd 后检查 `dp[i][i] < 0`，就能判断图里是否存在负环——有负环时最短路没有定义，这个检测几乎是白送的。

不适用场景：

1. **节点数很大**：n 上千时 O(n^3) 直接超时，稀疏图应改用单源 Dijkstra 跑 n 次，或 Johnson 算法；
2. **只需要单源最短路**：从某个起点出发用 Dijkstra 或 Bellman-Ford 就够，没必要为了一张全源表付出 O(n^3)；
3. **存在负环**：最短路无意义，得先用 Bellman-Ford 或上面的 `dp[i][i] < 0` 把负环检测出来。

一句话：`O(n^3)` 适合 n ≤ 500 的稠密图，稀疏图优先 Dijkstra 跑 n 次。

## 总结

回头看，Floyd 并没有用到什么图论黑魔法，它就是一道 DP 题：

- 状态：`dp[i][j]` 表示 `i` 到 `j` 的最短路径权重；
- 阶段：允许作为中转的节点集合，从空集一路扩大到全集；
- 转移：`dp[i][j] = min(dp[i][j], dp[i][k] + dp[k][j])`。

把它和区间 DP 对照一下就通了：区间 DP 把「区间长度」当作阶段、枚举「分割点」做转移；Floyd 把「中转点集合的大小」当作阶段、枚举「中转点 `k`」做转移。所以完全可以把它理解成「以中转点集合为区间的区间 DP」，三重循环就是它的全部。

最后记住两句话：Floyd 的本质是「以中转点集合为阶段的区间 DP」；`k` 必须写最外层，二维数组只是原地滚动压缩出来的。想通这两点，这段三重循环就不会再写错了。
