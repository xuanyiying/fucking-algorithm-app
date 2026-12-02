读完本文，你不仅学会了算法套路，还可以顺便解决如下题目：

| 题目 | 难度 |
| --- | --- |
| [198. 打家劫舍](https://leetcode.cn/problems/house-robber/) | 中等 |
| [213. 打家劫舍 II](https://leetcode.cn/problems/house-robber-ii/) | 中等 |
| [337. 打家劫舍 III](https://leetcode.cn/problems/house-robber-iii/) | 中等 |

打家劫舍系列一共三道，难度层层递进：第一道是标准的线性动态规划，第二道加了环形数组的条件，第三道把动态规划搬到了二叉树上。它们的核心其实是同一个状态——**当前这间房，偷还是不偷**。

![打家劫舍的偷与不偷](assets/pictures_auto/fig-2-23-house-robber.png)

## 一、打家劫舍 I：线性 DP

力扣第 198 题：给你一个非负整数数组 `nums`，`nums[i]` 表示第 `i` 间房里的现金。相邻的房子不能同时偷，否则会触发报警。求最多能偷多少钱。

**状态定义**：`dp[i]` 表示只考虑前 `i` 间房（下标 `0` 到 `i-1`）能偷到的最大金额。

对于第 `i` 间房（下标 `i-1`），只有两个选择：

- **偷**：那么第 `i-1` 间房不能偷，收益是 `nums[i-1] + dp[i-2]`；
- **不偷**：收益是 `dp[i-1]`。

所以转移方程是：

```text
dp[i] = max(dp[i - 1], dp[i - 2] + nums[i - 1])
```

base case 也很清楚：`dp[0] = 0`（没有房子），`dp[1] = nums[0]`（只有一间房，偷它）。

为什么这个转移是对的？因为「偷不偷第 `i` 间」这个决定只影响它前面一间，不会影响更早的房间。子问题之间互相独立，满足最优子结构，取最大值不会破坏后面的选择。

状态定义成「前 `i` 间」而不是「必偷第 `i` 间」，就是为了把「不偷」这个选择直接包含进来。否则你还得再套一层循环去枚举上一间偷的是谁，白白多出 O(n) 的复杂度。

```java
class Solution {
    public int rob(int[] nums) {
        int n = nums.length;
        if (n == 0) return 0;
        int[] dp = new int[n + 1];
        dp[0] = 0;
        dp[1] = nums[0];
        for (int i = 2; i <= n; i++) {
            dp[i] = Math.max(dp[i - 1], dp[i - 2] + nums[i - 1]);
        }
        return dp[n];
    }
}
```

```go
func rob(nums []int) int {
    n := len(nums)
    if n == 0 {
        return 0
    }
    dp := make([]int, n+1)
    dp[0] = 0
    dp[1] = nums[0]
    for i := 2; i <= n; i++ {
        take := dp[i-2] + nums[i-1]
        skip := dp[i-1]
        if take > skip {
            dp[i] = take
        } else {
            dp[i] = skip
        }
    }
    return dp[n]
}
```

```typescript
function rob(nums: number[]): number {
    const n = nums.length;
    if (n === 0) return 0;
    const dp = new Array<number>(n + 1).fill(0);
    dp[1] = nums[0];
    for (let i = 2; i <= n; i++) {
        dp[i] = Math.max(dp[i - 1], dp[i - 2] + nums[i - 1]);
    }
    return dp[n];
}
```

时间 O(n)，空间 O(n)。注意到 `dp[i]` 只依赖前两项，可以用两个变量滚动，空间降到 O(1)。

## 二、打家劫舍 II：环形拆解

力扣第 213 题：房子围成一圈，第一间和最后一间也相邻，仍然不能偷相邻的房子。

关键观察：最优解里，第一间和最后一间不可能同时被偷。于是答案一定属于下面两种情况之一：

- 不偷第一间，只在 `[1, n-1]` 里偷；
- 不偷最后一间，只在 `[0, n-2]` 里偷。

这样就把环拆成了两条链，分别用第一题的线性 DP 求解，取较大值即可。

为什么这两种情况能覆盖所有最优解？因为第一间和最后一间相邻，任何合法方案都不可能同时偷它们。也就是说，任意合法方案至少满足「不偷第一间」或「不偷最后一间」中的一个，正好对应上面两条链。

边界情况：`n == 1` 时只有一间房，直接返回 `nums[0]`，否则拆区间会越界。

```java
class Solution {
    public int rob(int[] nums) {
        int n = nums.length;
        if (n == 1) return nums[0];
        return Math.max(robRange(nums, 0, n - 2), robRange(nums, 1, n - 1));
    }

    // 偷 nums[start..end] 这一段的最高金额
    private int robRange(int[] nums, int start, int end) {
        int prev = 0; // dp[i-2]
        int cur = 0;  // dp[i-1]
        for (int i = start; i <= end; i++) {
            int next = Math.max(cur, prev + nums[i]);
            prev = cur;
            cur = next;
        }
        return cur;
    }
}
```

```go
func rob(nums []int) int {
    n := len(nums)
    if n == 1 {
        return nums[0]
    }
    a := robRange(nums, 0, n-2)
    b := robRange(nums, 1, n-1)
    if a > b {
        return a
    }
    return b
}

func robRange(nums []int, start, end int) int {
    prev, cur := 0, 0
    for i := start; i <= end; i++ {
        next := cur
        if prev+nums[i] > next {
            next = prev + nums[i]
        }
        prev, cur = cur, next
    }
    return cur
}
```

```typescript
function rob(nums: number[]): number {
    const n = nums.length;
    if (n === 1) return nums[0];

    const robRange = (start: number, end: number): number => {
        let prev = 0;
        let cur = 0;
        for (let i = start; i <= end; i++) {
            const next = Math.max(cur, prev + nums[i]);
            prev = cur;
            cur = next;
        }
        return cur;
    };

    return Math.max(robRange(0, n - 2), robRange(1, n - 1));
}
```

时间 O(n)，空间 O(1)。

## 三、打家劫舍 III：树形 DP

力扣第 337 题：房子从一排变成了一棵二叉树，直接相连的节点不能同时偷，求最大金额。

这题不能用「前 `i` 个节点」这种线性下标，因为树没有天然的顺序。但「偷 / 不偷」这个状态依然适用。对每个节点，我们只需要知道两件事：

- 不偷这个节点时，它的子树最多能偷多少；
- 偷这个节点时，它的子树最多能偷多少。

定义 `dp(node)` 返回一个长度为 2 的数组：

- `res[0]`：不偷 `node` 的最大收益；
- `res[1]`：偷 `node` 的最大收益。

转移分两种情况：

- **不偷 `node`**：左右儿子各自可以偷也可以不偷，取最大值；
- **偷 `node`**：左右儿子都不能偷，只能拿它们「不偷」时的收益。

```text
notRob = max(left[0], left[1]) + max(right[0], right[1])
rob    = node.val + left[0] + right[0]
```

遍历顺序是后序：先拿到左右子树的结果，再算当前节点。因为每个节点只访问一次，而且一次返回了「偷 / 不偷」两个状态，所以不需要额外的备忘录。

如果只让 `dp(node)` 返回一个最大值，那么算「偷 `node`」时还得知道左右儿子「不偷」的收益，信息不够，只能额外开备忘录把两种状态都存下来。把两个状态直接作为返回值一起往上带，相当于把备忘录塞进了返回值里，代码自然就干净了。

```java
class Solution {
    public int rob(TreeNode root) {
        int[] res = dp(root);
        return Math.max(res[0], res[1]);
    }

    // 返回 {不偷 root 的最大值, 偷 root 的最大值}
    private int[] dp(TreeNode root) {
        if (root == null) return new int[]{0, 0};
        int[] left = dp(root.left);
        int[] right = dp(root.right);
        int notRob = Math.max(left[0], left[1]) + Math.max(right[0], right[1]);
        int rob = root.val + left[0] + right[0];
        return new int[]{notRob, rob};
    }
}
```

```go
func rob(root *TreeNode) int {
    var dp func(node *TreeNode) [2]int
    dp = func(node *TreeNode) [2]int {
        if node == nil {
            return [2]int{0, 0}
        }
        left := dp(node.Left)
        right := dp(node.Right)
        notRob := max(left[0], left[1]) + max(right[0], right[1])
        rob := node.Val + left[0] + right[0]
        return [2]int{notRob, rob}
    }
    res := dp(root)
    return max(res[0], res[1])
}
```

```typescript
function rob(root: TreeNode | null): number {
    const dp = (node: TreeNode | null): [number, number] => {
        if (node === null) return [0, 0];
        const left = dp(node.left);
        const right = dp(node.right);
        const notRob = Math.max(left[0], left[1]) + Math.max(right[0], right[1]);
        const robNode = node.val + left[0] + right[0];
        return [notRob, robNode];
    };
    const [notRob, robRoot] = dp(root);
    return Math.max(notRob, robRoot);
}
```

时间 O(n)，每个节点只访问一次；空间 O(h)，`h` 是树高，用来存递归栈，最坏 O(n)，平衡树 O(log n)。

## 四、总结

三道题共用同一个状态模型：**当前这间房（或这个节点）偷，还是不偷**。

- 线性情况：`dp[i]` 只看前一个和前两个，可以滚动压缩空间；
- 环形情况：首尾不能同时偷，拆成两条链分别求；
- 树形情况：把「偷 / 不偷」两个返回值一起往上传，后序遍历，天然避免重复计算。

以后遇到「相邻不能同时选」的题，先把这个二状态模型摆出来，再判断它是线性、环形还是树形，代码基本就是填空题了。
