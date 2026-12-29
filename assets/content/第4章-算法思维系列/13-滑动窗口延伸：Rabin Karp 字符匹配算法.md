读完本文，你会亲手推导出 Rabin-Karp 字符串匹配算法，并理解滚动哈希、进制与模数的选择。

相关题目：

| 力扣 | 难度 |
| --- | --- |
| [28. 找出字符串中第一个匹配项的下标](https://leetcode.cn/problems/find-the-index-of-the-first-occurrence-in-a-string/) | 简单 |
| [187. 重复的DNA序列](https://leetcode.cn/problems/repeated-dna-sequences/) | 中等 |

Rabin-Karp 是字符串匹配的经典算法。它的出发点非常朴素：如果能把一个字符串变成一个数字，比较两个字符串不就变成比较两个数字了吗？比较数字是 O(1) 的，问题的关键在于——怎么在 O(1) 的时间里算出下一个长度为 m 的子串的「数字」。

这篇文章就从「字符串转数字」讲起，一步步推出滚动哈希，最后你会发现它本质就是一个固定长度的滑动窗口，套上窗口框架就写完了。

![Rabin-Karp 滚动哈希窗口](assets/pictures_auto/fig-4-13-rabinkarp.png)

## 一、把字符串看成大整数

先看一个基础问题：给你一个字符串形式的正整数，怎么把它转成数字？答案是按位累乘：

```text
number = 10 * number + (当前字符对应的数字)
```

比如 `"8264"`，依次得到 8、82、826、8264。字符串 `"8264"` 在十进制下的值就是 8264，这是一个**双射**：一个字符串唯一对应一个数字，一个数字唯一对应一个字符串。

既然如此，对任意字符串，我们可以自己定一个「进制」。只要进制大于字符集大小，字符到数字的映射就不会混淆。例如 ASCII 字符可以用进制 256，DNA 只有 A、C、G、T 四种字符，用进制 4 就够了。这就是字符串哈希的起点。

## 二、滚动哈希：从 O(nm) 到 O(n)

暴力匹配的做法是：从每个起点截取长度 m 的子串，逐字符和模式串比较，最坏 O(nm)。

如果先给模式串算一个哈希值，再给主串每个长度为 m 的窗口算哈希值，比较哈希就是 O(1)。但每个窗口从头算哈希仍是 O(m)，总复杂度没变。

**滚动哈希**解决的就是这个问题。设窗口长度为 m，从窗口 `[i, i+m)` 滑动到 `[i+1, i+m+1)`，哈希的更新只做两件事：

1. 把最左边的字符乘上 `base^(m-1)` 后减掉；
2. 剩下的部分整体乘 `base`（相当于左移一位），再加上新进来的字符。

```text
hash = (hash - s[i] * base^(m-1)) * base + s[i+m]
```

这样每次滑动 O(1)，预处理一次幂次，整体就是 O(n+m)。这就是「滑动窗口 + 哈希」的组合，窗口大小固定为 m，右移一格、移除一格，和滑动窗口模板完全一致。

## 三、进制、模数与哈希冲突

两个参数的选择直接决定算法是否可靠。

**进制 base** 必须比字符集大。如果字符有 4 种却用进制 2，那么多种字符会落到同一个数字上，映射不再是双射，哈希立刻失真。常用 256（覆盖所有 ASCII）或 131、13331 这类经验值。

**模数 mod** 用来防止数值溢出。不取模的话，长度 m 的字符串哈希是个 m 位数，几十个字符就超出 64 位整数了。取一个大质数（如 `1_000_000_007`）后，所有运算都在机器字内完成，加法乘法不会溢出。

代价是**哈希冲突**：不同子串可能算出相同的余数。处理办法非常固定——**哈希相等之后，再逐字符校验一遍**。这样误判会被排除，代价是理论上最坏情况退化到 O(nm)（比如所有窗口哈希都相同），但平均情况仍是 O(n+m)。

所以在复杂度上要诚实：Rabin-Karp **平均 O(n+m)，最坏 O(nm)**。如果追求严格最坏 O(n+m)，那应该用 KMP；Rabin-Karp 的价值在于实现简单、可扩展到多模式匹配。

## 四、例题：28. 找出字符串中第一个匹配项的下标

题意就是实现 `strStr(haystack, needle)`，返回首次出现的下标，不存在返回 -1。

按上面的框架：先算模式串哈希，再算主串第一个窗口哈希，逐个滑动，哈希相等时校验字符串。注意减法后要加 `mod` 再取模，避免出现负数：

```java
class Solution {
    public int strStr(String haystack, String needle) {
        int n = haystack.length(), m = needle.length();
        if (m > n) return -1;

        int base = 256, mod = 1_000_000_007;
        long high = 1; // base^(m-1) % mod
        for (int i = 0; i < m - 1; i++) high = high * base % mod;

        long hh = 0, hn = 0;
        for (int i = 0; i < m; i++) {
            hh = (hh * base + haystack.charAt(i)) % mod;
            hn = (hn * base + needle.charAt(i)) % mod;
        }
        if (hh == hn && haystack.substring(0, m).equals(needle)) return 0;

        for (int i = m; i < n; i++) {
            // 移除窗口左侧字符，再加入右侧新字符
            hh = (hh - haystack.charAt(i - m) * high % mod + mod) % mod;
            hh = (hh * base + haystack.charAt(i)) % mod;
            // 哈希相同还要逐字符校验，排除冲突
            if (hh == hn && haystack.substring(i - m + 1, i + 1).equals(needle)) {
                return i - m + 1;
            }
        }
        return -1;
    }
}
```

```go
func strStr(haystack string, needle string) int {
	// 转成 []rune 按字符而不是按字节处理，保证返回的是字符下标
	h := []rune(haystack)
	p := []rune(needle)
	n, m := len(h), len(p)
	if m > n {
		return -1
	}
	const base, mod = 256, 1_000_000_007

	high := 1 // base^(m-1) % mod
	for i := 0; i < m-1; i++ {
		high = high * base % mod
	}

	var hh, hn int
	for i := 0; i < m; i++ {
		hh = (hh*base + int(h[i])) % mod
		hn = (hn*base + int(p[i])) % mod
	}
	if hh == hn && string(h[:m]) == needle {
		return 0
	}

	for i := m; i < n; i++ {
		// 移除窗口左侧字符，再加入右侧新字符
		hh = (hh - int(h[i-m])*high%mod + mod) % mod
		hh = (hh*base + int(h[i])) % mod
		// 哈希相同还要逐字符校验，排除冲突
		if hh == hn && string(h[i-m+1:i+1]) == needle {
			return i - m + 1
		}
	}
	return -1
}
```

```typescript
function strStr(haystack: string, needle: string): number {
    const n = haystack.length, m = needle.length;
    if (m > n) return -1;

    const base = 256, mod = 1_000_000_007;
    let high = 1; // base^(m-1) % mod
    for (let i = 0; i < m - 1; i++) high = (high * base) % mod;

    let hh = 0, hn = 0;
    for (let i = 0; i < m; i++) {
        hh = (hh * base + haystack.charCodeAt(i)) % mod;
        hn = (hn * base + needle.charCodeAt(i)) % mod;
    }
    if (hh === hn && haystack.slice(0, m) === needle) return 0;

    for (let i = m; i < n; i++) {
        // 移除窗口左侧字符，再加入右侧新字符
        hh = (hh - (haystack.charCodeAt(i - m) * high) % mod + mod) % mod;
        hh = (hh * base + haystack.charCodeAt(i)) % mod;
        // 哈希相同还要逐字符校验，排除冲突
        if (hh === hn && haystack.slice(i - m + 1, i + 1) === needle) {
            return i - m + 1;
        }
    }
    return -1;
}
```

时间复杂度：平均 O(n+m)，最坏 O(nm)（大量哈希冲突时退化为逐字符比较）。空间复杂度 O(1)。

## 五、例题：187. 重复的 DNA 序列

这题更典型地展示了「进制选择」的威力。DNA 只由 A、C、G、T 组成，要求找出所有长度 10、且出现次数超过一次的序列。

如果每个窗口都截字符串丢进集合，是 O(n·m) 的时间加 O(n·m) 的空间。而字符只有 4 种，我们可以用进制 4：把 A/C/G/T 映射成 0/1/2/3，窗口长度 10 的哈希最大值是 `4^10 ≈ 1_048_576`，一个 int 装得下。

更妙的是，**base 4 且不取模时哈希与字符串是一一对应的**，不存在哈希冲突，连校验都省了。这时哈希值本身就能唯一标识子串，我们只需要统计每个哈希值出现了几次：

```java
class Solution {
    public List<String> findRepeatedDnaSequences(String s) {
        int n = s.length(), L = 10;
        List<String> res = new ArrayList<>();
        if (n < L) return res;

        int[] code = new int[128];
        code['A'] = 0; code['C'] = 1; code['G'] = 2; code['T'] = 3;

        int base = 4;
        int high = 1; // base^(L-1)，用于移除窗口最左侧字符
        for (int i = 0; i < L - 1; i++) high *= base;

        int hash = 0;
        Map<Integer, Integer> seen = new HashMap<>();
        for (int i = 0; i < n; i++) {
            if (i >= L) {
                // 先移除滑出窗口的字符，它的权重是 base^(L-1)
                hash -= code[s.charAt(i - L)] * high;
            }
            hash = hash * base + code[s.charAt(i)];
            if (i >= L - 1) {
                int cnt = seen.getOrDefault(hash, 0);
                seen.put(hash, cnt + 1);
                if (cnt + 1 == 2) {
                    res.add(s.substring(i - L + 1, i + 1));
                }
            }
        }
        return res;
    }
}
```

```go
func findRepeatedDnaSequences(s string) []string {
	n, L := len(s), 10
	res := []string{}
	if n < L {
		return res
	}

	code := map[byte]int{'A': 0, 'C': 1, 'G': 2, 'T': 3}
	base := 4
	high := 1 // base^(L-1)，用于移除窗口最左侧字符
	for i := 0; i < L-1; i++ {
		high *= base
	}

	hash := 0
	seen := map[int]int{}
	for i := 0; i < n; i++ {
		if i >= L {
			// 先移除滑出窗口的字符，它的权重是 base^(L-1)
			hash -= code[s[i-L]] * high
		}
		hash = hash*base + code[s[i]]
		if i >= L-1 {
			seen[hash]++
			if seen[hash] == 2 {
				res = append(res, s[i-L+1:i+1])
			}
		}
	}
	return res
}
```

```typescript
function findRepeatedDnaSequences(s: string): string[] {
    const n = s.length, L = 10;
    const res: string[] = [];
    if (n < L) return res;

    const code = new Map<string, number>([['A', 0], ['C', 1], ['G', 2], ['T', 3]]);
    const base = 4;
    let high = 1; // base^(L-1)，用于移除窗口最左侧字符
    for (let i = 0; i < L - 1; i++) high *= base;

    let hash = 0;
    const seen = new Map<number, number>();
    for (let i = 0; i < n; i++) {
        if (i >= L) {
            // 先移除滑出窗口的字符，它的权重是 base^(L-1)
            hash -= code.get(s[i - L])! * high;
        }
        hash = hash * base + code.get(s[i])!;
        if (i >= L - 1) {
            const cnt = (seen.get(hash) ?? 0) + 1;
            seen.set(hash, cnt);
            if (cnt === 2) {
                res.push(s.slice(i - L + 1, i + 1));
            }
        }
    }
    return res;
}
```

时间复杂度：每个字符进窗口、出窗口各 O(1)，总计 O(n)。空间复杂度：哈希表最多存 4^10 个不同的键，是常数级；若把返回结果也计入则为 O(n)。

## 六、总结

Rabin-Karp 的推导链条是：字符串可以双射成数字 → 用滚动哈希 O(1) 更新窗口指纹 → 哈希相等再校验排除冲突。三个参数各有讲究：**base 要大于字符集，mod 用大质数防溢出，冲突必须校验**。187 是个特例，base 取得刚好、范围足够小，哈希就变成了无冲突的完美编码。下次看到「定长子串出现次数、子串匹配」的题，可以先想想能不能把子串编码成一个整数。
