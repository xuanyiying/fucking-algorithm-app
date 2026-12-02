# 框架与代码模板

所有模板遵循同一个顺序：**定义状态 → 初始化 → 遍历 → 转移 → 返回**。用到具体题目时，只替换状态含义和转移逻辑。

## 动态规划

### 通用协议

1. 状态：`dp[i]` / `dp[i][j]` / `dp[i][j][k]` 的含义写成一句自然语言。
2. 选择：每个状态有哪些动作。
3. base case：最小规模、空集、越界、初值。
4. 遍历顺序：由依赖方向决定（正序、倒序、区间长度、多维嵌套）。
5. 答案：`dp[n]`、`max(dp)`、`dp[0][n-1]`，按定义取。

### 一维模板

```java
int[] dp = new int[n + 1];
// base case
dp[0] = ...;
for (int i = 1; i <= n; i++) {
    for (int choice : choices(i)) {
        dp[i] = Math.max(dp[i], dp[stateOf(i, choice)] + gain);
    }
}
return dp[n];
```

### 背包模板

```text
0-1 背包：dp[i][j] = max(dp[i-1][j], dp[i-1][j-w[i]] + v[i])
        一维倒序：for j = W..w[i]: dp[j] = max(dp[j], dp[j-w[i]] + v[i])
完全背包：dp[i][j] = max(dp[i-1][j], dp[i][j-w[i]] + v[i])
        一维正序：for j = w[i]..W: dp[j] = max(dp[j], dp[j-w[i]] + v[i])
子集/组合：dp[j] += dp[j-num]（组合数，外层物品内层容量）
```

### 子序列模板

```text
dp[i] 以 nums[i] 结尾：适合 LIS、最大子数组
dp[i][j] 表示 s[i..j]：适合回文、区间 DP
dp[i][j] 表示 s1 前 i、s2 前 j：适合 LCS、编辑距离
```

### 空间压缩

只用一行/一列时，注意内层循环方向：**依赖旧值就倒序，依赖新值就正序**。

---

## 回溯

```text
result = []
path = []
def backtrack(选择列表 / 剩余选择):
    if 满足结束条件:
        result.add(path.copy())
        return
    for 选择 in 选择列表:
        做选择            // path.add(选择)，更新 used/board/...
        backtrack(下一层)
        撤销选择          // path.removeLast()，恢复 used/board/...
```

要点：

- **排列**：用 `used` 数组，顺序敏感。
- **组合/子集**：用 `start` 限制只能选后面的元素，避免重复。
- **去重**：排序后 `if (i > start && nums[i] == nums[i-1]) continue;`。
- **剪枝**：剩余和不足、目标已越界、board 冲突时提前返回。
- 复杂度通常是 `O(分支数^深度)`，能剪枝就剪枝。

---

## BFS

```java
int bfs(Node start, Node target) {
    Queue<Node> q = new LinkedList<>();
    Set<Node> visited = new HashSet<>();
    q.offer(start);
    visited.add(start);
    int step = 0;

    while (!q.isEmpty()) {
        int sz = q.size();
        for (int i = 0; i < sz; i++) {
            Node cur = q.poll();
            if (cur.equals(target)) return step;
            for (Node next : neighbors(cur)) {
                if (visited.add(next)) q.offer(next);
            }
        }
        step++;
    }
    return -1;
}
```

要点：**入队时就标记 visited**，避免重复入队；按层处理才能得到最短步数；双向 BFS 从起点和终点同时扩散。

---

## 二分

### 找目标值（闭区间）

```java
int left = 0, right = n - 1;
while (left <= right) {
    int mid = left + (right - left) / 2;
    if (nums[mid] == target) return mid;
    else if (nums[mid] < target) left = mid + 1;
    else right = mid - 1;
}
return -1;
```

### 找左边界（左闭右开）

```java
int left = 0, right = n;
while (left < right) {
    int mid = left + (right - left) / 2;
    if (nums[mid] < target) left = mid + 1;
    else right = mid;
}
return left; // left == n 或 nums[left] != target 表示不存在
```

要点：先写清楚区间定义，再写循环条件；`mid` 用 `left + (right - left) / 2` 防溢出。

---

## 滑动窗口

```java
int left = 0, right = 0;
while (right < n) {
    // 扩大窗口
    window.add(s[right]);
    right++;

    while (window 需要收缩) {
        // 缩小窗口
        window.remove(s[left]);
        left++;
    }
    // 在这里更新答案
}
```

要点：窗口内维护「可判定」的统计量（计数、和、不同字符数）；先扩大再收缩；答案在收缩前后按题意取。

---

## 双指针

- **左右指针**：有序数组两数之和、反转数组、回文判断、接雨水。
- **快慢指针**：链表环、找中点、删除倒数第 N 个、数组原地去重。
- **滑动窗口**：本质也是双指针，见上。

```text
链表找环：
slow = fast = head
while fast != null && fast.next != null:
    slow = slow.next
    fast = fast.next.next
    if slow == fast: 有环
```

---

## 单调栈队列

### 单调栈：下一个更大元素

```java
int[] nextGreater(int[] nums) {
    int n = nums.length;
    int[] res = new int[n];
    Deque<Integer> stack = new ArrayDeque<>(); // 存索引，栈内从底到顶递减
    for (int i = n - 1; i >= 0; i--) {
        while (!stack.isEmpty() && nums[stack.peek()] <= nums[i]) stack.pop();
        res[i] = stack.isEmpty() ? -1 : nums[stack.peek()];
        stack.push(i);
    }
    return res;
}
```

### 单调队列：滑动窗口最大值

```java
Deque<Integer> q = new ArrayDeque<>(); // 存索引，队头是窗口最大值
for (int i = 0; i < n; i++) {
    while (!q.isEmpty() && q.peekFirst() <= i - k) q.pollFirst(); // 过期
    while (!q.isEmpty() && nums[q.peekLast()] <= nums[i]) q.pollLast(); // 保持单调
    q.offerLast(i);
    if (i >= k - 1) res[i - k + 1] = nums[q.peekFirst()];
}
```

---

## 并查集

```java
class UF {
    int[] parent, size;
    int count;

    UF(int n) {
        parent = new int[n];
        size = new int[n];
        for (int i = 0; i < n; i++) { parent[i] = i; size[i] = 1; }
        count = n;
    }

    int find(int x) {
        if (parent[x] != x) parent[x] = find(parent[x]); // 路径压缩
        return parent[x];
    }

    void union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return;
        if (size[ra] < size[rb]) { int t = ra; ra = rb; rb = t; }
        parent[rb] = ra;
        size[ra] += size[rb];
        count--;
    }

    boolean connected(int a, int b) { return find(a) == find(b); }
}
```

---

## 图

### 建图

```text
邻接表：List<Integer>[] graph = new List[n];
有向图：graph[u].add(v)
无向图：graph[u].add(v); graph[v].add(u)
带权图：graph[u].add(new int[]{v, w})
```

### DFS / BFS 遍历

```text
visited = new boolean[n]
dfs(u):
    if visited[u]: return
    visited[u] = true
    for v in graph[u]: dfs(v)
```

### 环检测

- 有向图：DFS 三色标记（0 未访问、1 访问中、2 已完成），遇到「访问中」即有环。
- 无向图：DFS 记录父节点，遇到已访问且非父节点即有环；或用并查集。

### 拓扑排序

```text
Kahn：统计入度，入度 0 入队，出队时把邻居入度减 1；出队数量 < n 说明有环。
DFS 后序：DFS 完成顺序反转即为拓扑序。
```

### 最短路

- **Dijkstra**：非负权单源最短路，优先队列 + 贪心，`dist[u] + w < dist[v]` 时松弛。
- **Floyd**：多源最短路，三重循环，`dp[i][j] = min(dp[i][j], dp[i][k] + dp[k][j])`，`k` 必须在最外层。
- **Bellman-Ford**：可有负权，松弛 `n-1` 轮。
- **A\***：Dijkstra + 启发式函数 `f = g + h`，`h` 需可采纳。

### 最小生成树

- **Kruskal**：边按权排序 + 并查集，选不成环的边。
- **Prim**：从起点扩展，每次选连接已选集合的最小边（优先队列）。

---

## 贪心分治

- **贪心**：先找局部最优选择，再证明它不会破坏全局最优；常见于区间调度、跳跃游戏、股票买卖。
- **分治**：`divide → conquer → merge`；归并排序、快速排序、最近点对、大整数乘法。
- **归并排序**：稳定，`O(n log n)`，可用于求逆序对。
- **快速排序**：平均 `O(n log n)`，原地，注意随机化 pivot 避免最坏情况。

---

## 数学

- **位运算**：`x & (x-1)` 消掉最低位 1；`x & -x` 取最低位 1；异或找唯一出现一次的数。
- **模幂**：快速幂，`a^b mod m`，`b` 二进制拆解，`O(log b)`。
- **素数筛**：埃氏筛 `O(n log log n)`；线性筛 `O(n)`。
- **随机**：洗牌用 Fisher-Yates；带权随机用前缀和 + 二分；蓄水池抽样处理流式数据。
- **概率**：先定样本空间，再用补事件、条件概率、期望线性性。
