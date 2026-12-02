Trie（字典树、前缀树）是一棵多叉树，专门用来存一堆字符串，擅长回答两类问题：某个单词是否存在，以及有没有以某个前缀开头的单词。核心就一句话：**从根往下的每一条路径，都对应一个字符串前缀；节点上的 `isEnd` 标记这条路径是不是一个完整单词。**

原理很简单，本文直接给实现。对应力扣第 208 题「[实现 Trie (前缀树)](https://leetcode.cn/problems/implement-trie-prefix-tree/)」，要求实现 `insert`、`search`、`startsWith` 三个方法。

![Trie 树的字符串路径](assets/pictures_auto/fig-3-27-trie.png)

## 一、节点怎么设计

Trie 的每个节点需要两样东西：

1. 指向子节点的边。边代表「下一个字符」，所以本质是一个「字符 → 子节点」的映射。
2. `isEnd`，表示有没有单词在这个节点结束。

映射有两种常见写法：

- **定长数组**：小写字母就用 `children[26]`，下标是 `c - 'a'`。找孩子 O(1)，代码最简单，代价是每个节点固定占 26 个指针槽位。
- **哈希表**：`Map<Character, Node>`，字符集大或很稀疏时更省内存，但常数更大、代码稍繁。

下面统一用 `children[26]` 的写法，这也是最不容易写错的版本。字符集不同时，把 26 换成对应大小即可。

## 二、三个操作

**insert(word)**：从根出发，对每个字符算出下标，子节点不存在就新建，一路走到头，最后把落点的 `isEnd` 置为 `true`。

**search(word)**：同样沿字符往下走，中途断了就返回 `false`；走完还要检查 `node.isEnd`。为什么？因为「是某个单词的前缀」不等于「这个单词存在」，比如只插入了 `apple`，查 `app` 时路径走得通，但 `app` 并没有被标记为单词结尾。

**startsWith(prefix)**：走的路径和 search 完全一样，只是走完直接返回 `true`，不看 `isEnd`。前缀存在就够了，它后面接什么无所谓。

这三个操作共用同一段「沿字符下钻」的逻辑，区别只在走到末尾时检查什么。这也是为什么 Trie 的代码看起来几乎一样，很好记。

## 三、时间和空间

单次 insert / search / startsWith 都是 O(L)，`L` 是字符串长度，因为每一步只走一条边，与已经存了多少个单词无关。这正是 Trie 相对哈希表的关键优势：哈希表只能做完整匹配，Trie 天然支持按前缀检索。

空间上，节点总数不超过所有字符串长度之和（公共前缀会被共享），但每个节点是一个 26 槽的数组，实际占用约为「节点数 × 26」。如果字符集很小而字符串又很长，换成哈希表能省下不少。

一个常用变体：给节点再加一个 `pass`（或 `count`）字段，记录有多少单词经过它，就能顺便回答「有多少个单词以某前缀开头」这类问题。

## 四、完整实现

```java
class Trie {
    private static class Node {
        Node[] children = new Node[26];
        boolean isEnd;
    }

    private final Node root = new Node();

    public void insert(String word) {
        Node node = root;
        for (char c : word.toCharArray()) {
            int i = c - 'a';
            if (node.children[i] == null) {
                node.children[i] = new Node();
            }
            node = node.children[i];
        }
        node.isEnd = true;
    }

    public boolean search(String word) {
        Node node = traverse(word);
        return node != null && node.isEnd;
    }

    public boolean startsWith(String prefix) {
        return traverse(prefix) != null;
    }

    // 沿字符串走到底，返回落点节点；中途断了返回 null
    private Node traverse(String s) {
        Node node = root;
        for (char c : s.toCharArray()) {
            int i = c - 'a';
            if (node.children[i] == null) return null;
            node = node.children[i];
        }
        return node;
    }
}
```

```go
type TrieNode struct {
	children [26]*TrieNode
	isEnd    bool
}

type Trie struct {
	root *TrieNode
}

func NewTrie() *Trie {
	return &Trie{root: &TrieNode{}}
}

func (t *Trie) Insert(word string) {
	node := t.root
	for i := 0; i < len(word); i++ {
		c := word[i] - 'a'
		if node.children[c] == nil {
			node.children[c] = &TrieNode{}
		}
		node = node.children[c]
	}
	node.isEnd = true
}

// 沿字符串走到底，返回落点节点；中途断了返回 nil
func (t *Trie) traverse(s string) *TrieNode {
	node := t.root
	for i := 0; i < len(s); i++ {
		c := s[i] - 'a'
		if node.children[c] == nil {
			return nil
		}
		node = node.children[c]
	}
	return node
}

func (t *Trie) Search(word string) bool {
	node := t.traverse(word)
	return node != nil && node.isEnd
}

func (t *Trie) StartsWith(prefix string) bool {
	return t.traverse(prefix) != nil
}
```

```typescript
class TrieNode {
    children: (TrieNode | null)[] = new Array(26).fill(null);
    isEnd = false;
}

class Trie {
    private root = new TrieNode();

    insert(word: string): void {
        let node = this.root;
        for (const ch of word) {
            const i = ch.charCodeAt(0) - 97;
            if (node.children[i] === null) node.children[i] = new TrieNode();
            node = node.children[i]!;
        }
        node.isEnd = true;
    }

    // 沿字符串走到底，返回落点节点；中途断了返回 null
    private traverse(s: string): TrieNode | null {
        let node: TrieNode | null = this.root;
        for (const ch of s) {
            if (node === null) return null;
            const i = ch.charCodeAt(0) - 97;
            node = node.children[i];
        }
        return node;
    }

    search(word: string): boolean {
        const node = this.traverse(word);
        return node !== null && node.isEnd;
    }

    startsWith(prefix: string): boolean {
        return this.traverse(prefix) !== null;
    }
}
```

## 五、复杂度

insert、search、startsWith 的时间复杂度均为 O(L)，`L` 为传入字符串的长度；空间复杂度为 O(S × A)，`S` 是所有字符串的总长度（共享前缀后实际节点数更少），`A` 是每个节点的孩子数组大小（本实现为 26）。若改用哈希表存孩子，空间可降到 O(S)。

## 六、小结

Trie 的全部难点都在「把字符串变成树上的一条路径」这个建模上：边是字符，节点是前缀，`isEnd` 是单词边界。把这三个概念对应清楚，insert / search / startsWith 就只是同一段遍历逻辑的三种收尾方式。用空间换时间，换来的是 O(L) 的前缀查询能力。
