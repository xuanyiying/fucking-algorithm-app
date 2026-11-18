import '../data/models.dart';

/// 内置算法模板（从《算法小抄》核心套路中提炼）
List<CodeSnippet> builtInSnippets() {
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    CodeSnippet(
      id: 0,
      title: '二叉树遍历框架',
      language: 'java',
      code: '''void traverse(TreeNode root) {
    if (root == null) return;
    // 前序：在此处处理 root
    traverse(root.left);
    // 中序：在此处处理 root
    traverse(root.right);
    // 后序：在此处处理 root
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: 'BFS 广度优先搜索框架',
      language: 'java',
      code: '''int bfs(Node start, Node target) {
    Queue<Node> queue = new LinkedList<>();
    Set<Node> visited = new HashSet<>();
    queue.offer(start);
    visited.add(start);
    int step = 0;

    while (!queue.isEmpty()) {
        int size = queue.size();
        for (int i = 0; i < size; i++) {
            Node cur = queue.poll();
            if (cur == target) return step;
            for (Node next : cur.neighbors) {
                if (!visited.contains(next)) {
                    queue.offer(next);
                    visited.add(next);
                }
            }
        }
        step++;
    }
    return -1;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '回溯算法框架',
      language: 'java',
      code: '''void backtrack(List<T> track, List<List<T>> result) {
    if (满足结束条件) {
        result.add(new ArrayList<>(track));
        return;
    }
    for (选择 in 选择列表) {
        // 做选择
        track.add(选择);
        backtrack(track, result);
        // 撤销选择
        track.remove(track.size() - 1);
    }
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '动态规划：最长递增子序列',
      language: 'java',
      code: '''int lengthOfLIS(int[] nums) {
    int[] dp = new int[nums.length];
    Arrays.fill(dp, 1);
    int max = 1;
    for (int i = 1; i < nums.length; i++) {
        for (int j = 0; j < i; j++) {
            if (nums[i] > nums[j]) {
                dp[i] = Math.max(dp[i], dp[j] + 1);
            }
        }
        max = Math.max(max, dp[i]);
    }
    return max;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '滑动窗口框架',
      language: 'java',
      code: '''int left = 0, right = 0;
Set<Character> window = new HashSet<>();

while (right < s.length()) {
    // 扩大窗口
    window.add(s.charAt(right));
    right++;

    while (window.size() > 条件) {
        // 缩小窗口
        window.remove(s.charAt(left));
        left++;
    }

    // 更新答案
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '二分搜索框架',
      language: 'java',
      code: '''int binarySearch(int[] nums, int target) {
    int left = 0, right = nums.length - 1;
    while (left <= right) {
        int mid = left + (right - left) / 2;
        if (nums[mid] == target) return mid;
        if (nums[mid] < target) left = mid + 1;
        else right = mid - 1;
    }
    return -1;
}

// 左边界二分（找 >= target 的第一个）
int leftBound(int[] nums, int target) {
    int left = 0, right = nums.length;
    while (left < right) {
        int mid = left + (right - left) / 2;
        if (nums[mid] >= target) right = mid;
        else left = mid + 1;
    }
    return left;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: 'Union-Find 并查集',
      language: 'java',
      code: '''class UnionFind {
    int[] parent, rank;
    int count; // 连通分量数

    public UnionFind(int n) {
        parent = new int[n];
        rank = new int[n];
        count = n;
        for (int i = 0; i < n; i++) parent[i] = i;
    }

    // 路径压缩
    public int find(int x) {
        if (parent[x] != x) parent[x] = find(parent[x]);
        return parent[x];
    }

    // 按秩合并
    public void union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return;
        if (rank[ra] < rank[rb]) parent[ra] = rb;
        else if (rank[ra] > rank[rb]) parent[rb] = ra;
        else { parent[rb] = ra; rank[ra]++; }
        count--;
    }

    public boolean connected(int a, int b) {
        return find(a) == find(b);
    }
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: 'LRU 缓存（哈希表 + 双向链表）',
      language: 'java',
      code: '''class LRUCache {
    Node head, tail;
    HashMap<Integer, Node> map;
    int capacity;

    public LRUCache(int cap) {
        capacity = cap;
        map = new HashMap<>();
        head = new Node(0, 0);
        tail = new Node(0, 0);
        head.next = tail; tail.prev = head;
    }

    public int get(int key) {
        if (!map.containsKey(key)) return -1;
        Node node = map.get(key);
        remove(node); addFirst(node);
        return node.val;
    }

    public void put(int key, int val) {
        if (map.containsKey(key)) {
            Node node = map.get(key);
            remove(node);
            node.val = val;
            addFirst(node);
        } else {
            if (map.size() >= capacity) {
                Node last = tail.prev;
                remove(last);
                map.remove(last.key);
            }
            Node node = new Node(key, val);
            map.put(key, node);
            addFirst(node);
        }
    }

    // ... remove / addFirst 辅助方法
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '单调栈框架',
      language: 'java',
      code: '''int[] nextGreaterElement(int[] nums) {
    int n = nums.length;
    int[] res = new int[n];
    Deque<Integer> stack = new ArrayDeque<>();

    for (int i = n - 1; i >= 0; i--) {
        while (!stack.isEmpty() && stack.peek() <= nums[i]) {
            stack.pop(); // 移除栈中比当前元素小的
        }
        res[i] = stack.isEmpty() ? -1 : stack.peek();
        stack.push(nums[i]);
    }
    return res;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '快速排序',
      language: 'java',
      code: '''void quickSort(int[] nums, int lo, int hi) {
    if (lo >= hi) return;
    int pivot = partition(nums, lo, hi);
    quickSort(nums, lo, pivot - 1);
    quickSort(nums, pivot + 1, hi);
}

int partition(int[] nums, int lo, int hi) {
    int pivot = nums[hi];
    int i = lo - 1;
    for (int j = lo; j < hi; j++) {
        if (nums[j] <= pivot) {
            i++;
            swap(nums, i, j);
        }
    }
    swap(nums, i + 1, hi);
    return i + 1;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: '归并排序',
      language: 'java',
      code: '''void mergeSort(int[] nums, int lo, int hi) {
    if (lo >= hi) return;
    int mid = lo + (hi - lo) / 2;
    mergeSort(nums, lo, mid);
    mergeSort(nums, mid + 1, hi);
    merge(nums, lo, mid, hi);
}

void merge(int[] nums, int lo, int mid, int hi) {
    int[] temp = new int[hi - lo + 1];
    int i = lo, j = mid + 1, k = 0;
    while (i <= mid && j <= hi) {
        temp[k++] = nums[i] <= nums[j] ? nums[i++] : nums[j++];
    }
    while (i <= mid) temp[k++] = nums[i++];
    while (j <= hi) temp[k++] = nums[j++];
    System.arraycopy(temp, 0, nums, lo, temp.length);
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
    CodeSnippet(
      id: 0,
      title: 'Floyd 快慢指针（检测环/找中点）',
      language: 'java',
      code: '''// 检测链表是否有环
boolean hasCycle(ListNode head) {
    ListNode slow = head, fast = head;
    while (fast != null && fast.next != null) {
        slow = slow.next;
        fast = fast.next.next;
        if (slow == fast) return true;
    }
    return false;
}

// 找链表中点（快指针 2 步，慢指针 1 步）
ListNode middleNode(ListNode head) {
    ListNode slow = head, fast = head;
    while (fast != null && fast.next != null) {
        slow = slow.next;
        fast = fast.next.next;
    }
    return slow;
}''',
      isBuiltIn: true,
      createdAt: now,
    ),
  ];
}
