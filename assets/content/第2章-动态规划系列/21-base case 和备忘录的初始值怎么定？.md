读完本文，你不仅学会了算法套路，还可以顺便解决如下题目：

| LeetCode | 力扣 | 难度 |
| --- | --- | --- |
| [931. Minimum Falling Path Sum](https://leetcode.com/problems/minimum-falling-path-sum/) | [931. 下降路径最小和](https://leetcode.cn/problems/minimum-falling-path-sum/) | 中等 |

前置知识：动态规划核心框架。

很多读者对动态规划问题的 base case、备忘录初始值、越界返回值存在疑问，本文就借力扣第 931 题「[下降路径最小和](https://leetcode.cn/problems/minimum-falling-path-sum/)」专门讲清楚这几个问题。

题目输入一个 `n * n` 的二维数组 `matrix`，你从第一行的任意一列出发，每一步可以往正下方、左下方或右下方移动一格，一直落到最后一行，要求经过的路径和最小。函数签名如下：

```java
int minFallingPathSum(int[][] matrix);
```

![base case 与备忘录初始值](assets/pictures_auto/fig-2-21-memo-base.png)

## 一、先把状态定义说清楚

按动态规划的标准套路，先定义 `dp[i][j]`：**从第一行走到位置 `(i, j)` 的最小路径和**。

这个定义一说出口，转移就浮出来了：能走到 `(i, j)` 的只有上一行的三个位置，所以

```text
dp[i][j] = matrix[i][j] + min(dp[i-1][j-1], dp[i-1][j], dp[i-1][j+1])
```

最终答案是最后一行所有 `dp[n-1][j]` 里的最小值，因为终点可以是最后一行的任意一列。

状态定义清楚之后，剩下的全是边界问题：最小的子问题返回什么？下标越界返回什么？备忘录一开始填什么？这三个问题的答案其实遵循同一条原则。

## 二、base case 返回最小规模的真实值

自顶向下写递归 `dp(i, j)` 时，最小规模是 `i == 0`，也就是站在第一行。此时路径只有它自己，所以：

```text
dp(0, j) = matrix[0][j]
```

注意不能返回 0。返回 0 等于把第一行的格子白送了，后面的结果全部偏小。**base case 的职责是把最小规模下的真实答案写出来，不是凭感觉填一个「零值」**。

## 三、越界返回值要用「不可能被选中」的哨兵

当 `j < 0` 或 `j >= n` 时，这条路径根本不存在，必须返回一个 `min` 永远不会选中的值。

用 `Integer.MAX_VALUE` 看起来天经地义，但别忘了题目允许矩阵元素为负数（范围是 `-100` 到 `100`）。一旦拿 `MAX_VALUE` 去加 `matrix[i][j]`，就会整型溢出变成一个负数，反而被 `min` 选中，答案就错了。

正确的做法是选一个**足够大但不会溢出**的常数，比如 `66666`。因为 `n <= 100`、每格绝对值不超过 100，任何一条完整路径的和的绝对值都不会超过 10000，`66666` 既安全又永远不可能成为最优值。

## 四、备忘录初始值不能和合法答案撞车

备忘录 `memo[i][j]` 存的是 `dp(i, j)` 的结果，它的初始值要同时满足两点：

1. 不能等于任何合法答案，否则「是否计算过」的判断会失效；
2. 这个值本身不能参与加法后溢出。

这里同样填 `66666`。为什么不填 0？因为路径和完全可能是 0——正负抵消就能凑出 0。一旦用 0 表示「没算过」，就会把这个合法答案误判成未计算，轻则重复计算，重则陷入死循环。

**出题人给的数据范围就是线索**：看到 `-100 <= matrix[i][j] <= 100` 这种带负数的范围，就该意识到 0 不是安全的哨兵，必须另找一个大常数。

## 五、遍历顺序

自顶向下的递归从 `(n-1, j)` 出发，天然按照「先算上一行」的顺序展开。

自底向上则要反过来：外层 `i` 从 1 到 `n-1` 正序，因为第 `i` 行只依赖第 `i-1` 行；内层 `j` 从左到右即可，同一行之间没有依赖。**遍历方向永远由状态依赖决定**，这里依赖在上面一行，所以从上往下推。

## 六、代码实现

先看自顶向下 + 备忘录的版本：

```java
class Solution {
    int[][] memo;
    int[][] matrix;

    public int minFallingPathSum(int[][] matrix) {
        this.matrix = matrix;
        int n = matrix.length;
        memo = new int[n][n];
        for (int[] row : memo) {
            Arrays.fill(row, 66666);
        }
        int res = Integer.MAX_VALUE;
        // 终点可以是最后一行的任意一列
        for (int j = 0; j < n; j++) {
            res = Math.min(res, dp(n - 1, j));
        }
        return res;
    }

    // 从第一行落到 (i, j) 的最小路径和
    int dp(int i, int j) {
        if (j < 0 || j >= matrix.length) {
            return 66666; // 越界，路径不存在
        }
        if (i == 0) {
            return matrix[0][j]; // base case
        }
        if (memo[i][j] != 66666) {
            return memo[i][j]; // 已经算过
        }
        memo[i][j] = matrix[i][j] + Math.min(
            dp(i - 1, j),
            Math.min(dp(i - 1, j - 1), dp(i - 1, j + 1))
        );
        return memo[i][j];
    }
}
```

```go
func minFallingPathSum(matrix [][]int) int {
    n := len(matrix)
    memo := make([][]int, n)
    for i := range memo {
        memo[i] = make([]int, n)
        for j := range memo[i] {
            memo[i][j] = 66666
        }
    }

    var dp func(i, j int) int
    dp = func(i, j int) int {
        if j < 0 || j >= n {
            return 66666
        }
        if i == 0 {
            return matrix[0][j]
        }
        if memo[i][j] != 66666 {
            return memo[i][j]
        }
        best := dp(i-1, j)
        if v := dp(i-1, j-1); v < best {
            best = v
        }
        if v := dp(i-1, j+1); v < best {
            best = v
        }
        memo[i][j] = matrix[i][j] + best
        return memo[i][j]
    }

    res := 66666
    for j := 0; j < n; j++ {
        if v := dp(n-1, j); v < res {
            res = v
        }
    }
    return res
}
```

```typescript
function minFallingPathSum(matrix: number[][]): number {
    const n = matrix.length;
    const memo: number[][] = Array.from({ length: n }, () => new Array<number>(n).fill(66666));

    const dp = (i: number, j: number): number => {
        if (j < 0 || j >= n) return 66666;
        if (i === 0) return matrix[0][j];
        if (memo[i][j] !== 66666) return memo[i][j];
        const best = Math.min(dp(i - 1, j), dp(i - 1, j - 1), dp(i - 1, j + 1));
        memo[i][j] = matrix[i][j] + best;
        return memo[i][j];
    };

    let res = 66666;
    for (let j = 0; j < n; j++) {
        res = Math.min(res, dp(n - 1, j));
    }
    return res;
}
```

再看自底向上的版本，边界处理更省心，不需要下标越界判断：

```java
class Solution {
    public int minFallingPathSum(int[][] matrix) {
        int n = matrix.length;
        int[][] dp = new int[n][n];
        // base case：第一行只能是自己
        for (int j = 0; j < n; j++) {
            dp[0][j] = matrix[0][j];
        }
        // 从上到下逐行推
        for (int i = 1; i < n; i++) {
            for (int j = 0; j < n; j++) {
                int best = dp[i - 1][j];
                if (j > 0) best = Math.min(best, dp[i - 1][j - 1]);
                if (j < n - 1) best = Math.min(best, dp[i - 1][j + 1]);
                dp[i][j] = matrix[i][j] + best;
            }
        }
        int res = Integer.MAX_VALUE;
        for (int j = 0; j < n; j++) {
            res = Math.min(res, dp[n - 1][j]);
        }
        return res;
    }
}
```

```go
func minFallingPathSum(matrix [][]int) int {
    n := len(matrix)
    dp := make([][]int, n)
    for i := range dp {
        dp[i] = make([]int, n)
    }
    for j := 0; j < n; j++ {
        dp[0][j] = matrix[0][j]
    }
    for i := 1; i < n; i++ {
        for j := 0; j < n; j++ {
            best := dp[i-1][j]
            if j > 0 && dp[i-1][j-1] < best {
                best = dp[i-1][j-1]
            }
            if j < n-1 && dp[i-1][j+1] < best {
                best = dp[i-1][j+1]
            }
            dp[i][j] = matrix[i][j] + best
        }
    }
    res := dp[n-1][0]
    for j := 1; j < n; j++ {
        if dp[n-1][j] < res {
            res = dp[n-1][j]
        }
    }
    return res
}
```

```typescript
function minFallingPathSum(matrix: number[][]): number {
    const n = matrix.length;
    const dp: number[][] = Array.from({ length: n }, () => new Array<number>(n).fill(0));
    for (let j = 0; j < n; j++) dp[0][j] = matrix[0][j];
    for (let i = 1; i < n; i++) {
        for (let j = 0; j < n; j++) {
            let best = dp[i - 1][j];
            if (j > 0) best = Math.min(best, dp[i - 1][j - 1]);
            if (j < n - 1) best = Math.min(best, dp[i - 1][j + 1]);
            dp[i][j] = matrix[i][j] + best;
        }
    }
    let res = dp[n - 1][0];
    for (let j = 1; j < n; j++) res = Math.min(res, dp[n - 1][j]);
    return res;
}
```

## 七、复杂度分析

自顶向下：共有 `n^2` 个状态，每个状态只算一次，时间为 `O(n^2)`；备忘录占 `O(n^2)`，递归栈深度 `O(n)`，空间为 `O(n^2)`。

自底向上：同样 `O(n^2)` 时间、`O(n^2)` 空间。由于 `dp[i]` 只依赖 `dp[i-1]` 这一行，可以把二维数组压成两行甚至一行，空间优化到 `O(n)`。

## 八、总结

把三个容易犯的错放在一起看，其实是同一件事：

- base case 返回最小规模的**真实值**，而不是想当然的 0；
- 越界返回**不可能被选中**的哨兵，并且要防溢出；
- 备忘录初始值**不能与合法答案重合**，否则「算没算过」就分不清了。

下次写 DP 之前，先看一眼题目数据范围里有没有负数、答案会不会是 0，这三个值自然就知道该填什么了。
