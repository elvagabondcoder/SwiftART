import Testing
@testable import ArtSwift

@Suite("Basic Functionality") struct ArtSwiftTests {
    var tree: AdaptiveRadixTree<String>
    
    init(tree: AdaptiveRadixTree<String> = AdaptiveRadixTree<String>()) {
        self.tree = tree
    }
    
    @Test("A new tree is an empty tree") func emptyTreeIsEmpty() async throws {
        #expect(tree.root == nil)
        #expect(tree.count == 0)
    }
    
    @Test("A single-node tree consists of a Leaf node") func singleItem() async throws {
        tree["first"] = "one"
        #expect(tree.count == 1)
        #expect(tree.rootNodeType == .Leaf)
    }
    
    @Test("Adding <4 items grows a Leaf into a Node4") func addChildren() async throws {
        tree["apple"] = "A fruit"
        #expect(tree.rootNodeType == .Leaf)
        
        tree["application"] = "A software program"
        tree.set("apply", "To put to use")
        
        #expect(tree.rootNodeType == .Node4)
        #expect(tree.count == 3)
    }
    
    @Test("Modifying an existing key updates its value") func updateValue() async throws {
        tree["apple"] = "A delicious fruit"
        
        #expect(tree.count == 1)
        #expect(tree["apple"] == "A delicious fruit")
        
        tree["apple"] = "A changed fruit"
        #expect(tree.count == 1)
        #expect(tree["apple"] == "A changed fruit")
    }
    
    @Test("Grows to Node16") func resizeToNode16() async throws {
        tree["apple"] = "A fruit"
        tree["application"] = "A software program"
        tree["apply"] = "To put to use - y"
        tree["applx"] = "appl prefix - x"
        tree["applz"] = "appl prefix - z"
        
        #expect(tree.rootNodeType == .Node16)
        #expect(tree.count == 5)
    }
    
    @Test("Grows to Node48") func resizeToNode48() async throws {
        let prefix = "prefix-"
        
        for i in 0 ..< (NodeType.Node16.rawValue + 1) {
            let char = Character(UnicodeScalar(65 + i)!)
            tree["\(prefix)\(char)"] = "Value for \(prefix)\(char)"
        }
        
        #expect(tree.rootNodeType == .Node48)
    }
    
    @Test("Grows to Node256") func resizeToNode256() async throws {
        let prefix = "prefix-"
        
        for i in 0 ..< (NodeType.Node48.rawValue + 1) {
            let char = Character(UnicodeScalar(65 + i)!)
            tree["\(prefix)\(char)"] = "Value for \(prefix)\(char)"
        }
        
        #expect(tree.rootNodeType == .Node256)
    }
    
    @Test("Deleting a key at node minimum will shrink the node, if possible") func resizeOnDelete() async throws {
        let prefix = "prefix-"
        
        var chars: [Character] = []
        for i in 0 ..< (NodeType.Node48.rawValue + 1) {
            let char = Character(UnicodeScalar(21 + i)!)
            chars.append(char)
            tree["\(prefix)\(char)"] = "Value for \(prefix)\(char)"
        }
        
        #expect(tree.rootNodeType == .Node256)
        
        let first = chars.removeFirst()
        tree["\(prefix)\(first)"] = nil
        
        #expect(tree.rootNodeType == .Node48)
        
        for _ in 0 ... 31 {
            let char = chars.removeFirst()
            tree["\(prefix)\(char)"] = nil
        }
        
        #expect(tree.rootNodeType == .Node16)
        
        for _ in 0 ... 11 {
            let char = chars.removeFirst()
            tree["\(prefix)\(char)"] = nil
        }
        
        #expect(tree.rootNodeType == .Node4)
        
        for char in chars {
            tree["\(prefix)\(char)"] = nil
        }
        
        #expect(tree.rootNodeType == .Leaf)
    }
    
    @Test("Removing last value sets root to nil") func removeLastNode() async throws {
        tree["apple"] = "A fruit"
        #expect(tree.rootNodeType == .Leaf)
        
        tree["apple"] = nil
        #expect(tree.root == nil)
    }
    
    @Test("Removing value with remove() method") func removeMethod() async throws {
        tree["apple"] = "A fruit"
        #expect(tree.rootNodeType == .Leaf)

        tree.remove("apple")
        #expect(tree.root == nil)
    }

    @Test("Removing unknown key is no-op") func removeNonExistantKey() async throws {
        tree["apple"] = "A fruit"
        
        tree["banana"] = nil
        #expect(tree.countNodes() == 1)
    }
    
    @Test("Removing key from empty tree is no-op") func removeFromEmptyTree() async throws {
        tree["apple"] = nil
        #expect(tree.root == nil)
    }
}

extension AdaptiveRadixTree {
    /// For testing: returns the root node type
    var rootNodeType: NodeType {
        if root is LeafNode<Value> {
            return .Leaf
        }
        
        return root!.type
    }
    
    /// For testing: recursively counts all nodes in the tree
    func countNodes() -> Int {
        guard let root = root else { return 0 }
        return countNodesRecursive(root)
    }
    
    private func countNodesRecursive(_ node: ARTNode) -> Int {
        if node is LeafNode<Value> {
            return 1
        }
        
        var count = 1
        let children = getChildren(node)
        for child in children {
            count += countNodesRecursive(child)
        }
        return count
    }
    
    private func getChildren(_ node: ARTNode) -> [ARTNode] {
        var children: [ARTNode] = []
        
        switch node.type {
            case .Node4:
                for i in 0 ..< node.childCount {
                    if let child = node.findChild(UInt8(i)) {
                        children.append(child)
                    }
                }
            case .Node16, .Node48, .Node256:
                for i in 0 ..< 256 {
                    if let child = node.findChild(UInt8(i)) {
                        children.append(child)
                    }
                }
            default:
                break
        }
        
        return children
    }
}
