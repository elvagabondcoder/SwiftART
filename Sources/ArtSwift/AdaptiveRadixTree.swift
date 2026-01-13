// AdaptiveRadixTree.swift
// Swift implementation of Adaptive Radix Tree
// https://db.in.tum.de/~leis/papers/ART.pdf
// elvagabondcoder, 2026


final class AdaptiveRadixTree<Value> {
    internal var root: ARTNode?
    private(set) var count: Int = 0

    init () {}
    
    public subscript(key: String) -> Value? {
        get { get(key) }
        set {
            if let value = newValue {
                set(key, value)
            } else {
                remove(key)
            }
        }
    }
    
    public func set(_ key: String, _ value: Value) {
        let keyBytes = Array(key.utf8)
        
        if root == nil {
            root = LeafNode(key: keyBytes, value: value)
            count += 1
            return
        }
        
        root = insertRecursive(node: root!, key: keyBytes, value: value, depth: 0)
    }
    
    public func get(_ key: String) -> Value? {
        let keyBytes = Array(key.utf8)
        return searchRecursive(node: root, key: keyBytes, depth: 0)
    }
    
    public func remove(_ key: String) {
        
        let keyBytes = Array(key.utf8)
        guard let newRoot = removeRecursive(node: root, key: keyBytes, depth: 0) else {
            root = nil
            count -= 1
            return
        }
        
        root = newRoot
    }
    
    // MARK: - Private Helpers
    
    private func checkPrefix(_ node: ARTNode, _ key: [UInt8], _ depth: Int) -> Int {
        let maxCompare = min(node.prefixLength, key.count - depth)
        var idx = 0
        
        while idx < maxCompare {
            if node.prefix[idx] != key[depth + idx] {
                return idx
            }
            idx += 1
        }

        return idx
    }
    
    private func insertRecursive(node: ARTNode, key: [UInt8], value: Value, depth: Int) -> ARTNode {
        
        if let leaf = node as? LeafNode<Value> {
            
            if leaf.matches(key) {
                
                // Update existing value
                leaf.value = value
                return leaf
                
            }
            
            // Keys differ, need to create new inner node
            let newNode = InnerNode(.Node4)
            let leafDepth = longestCommonPrefix(leaf.key, key, depth)
            
            if leafDepth < key.count && leafDepth < leaf.key.count {
                
                newNode.prefixLength = leafDepth - depth
                if newNode.prefixLength > 0 {
                    newNode.prefix = Array(key[depth..<leafDepth])
                }
                
                _ = newNode.addChild(leaf.key[leafDepth], leaf)
                let newLeaf = LeafNode(key: key, value: value)
                _ = newNode.addChild(key[leafDepth], newLeaf)
                count += 1
                
                return newNode
                
            }
            
            return leaf
        }
        
        // Check prefix match
        if node.prefixLength > 0 {
            
            let matchedPrefix = checkPrefix(node, key, depth)
            
            if matchedPrefix < node.prefixLength {
                
                // Prefix mismatch, split node
                let newNode = InnerNode(.Node4)
                newNode.prefixLength = matchedPrefix
                if matchedPrefix > 0 {
                    newNode.prefix = Array(node.prefix[0 ..< matchedPrefix])
                }
                
                // Adjust old node prefix
                let oldNode = node
                oldNode.prefix = Array(oldNode.prefix[matchedPrefix ..< oldNode.prefixLength])
                oldNode.prefixLength -= matchedPrefix
                
                let splitDepth = depth + matchedPrefix
                if splitDepth < key.count {
                    
                    _ = newNode.addChild(oldNode.prefix[0], oldNode)
                    oldNode.prefix = Array(oldNode.prefix.dropFirst())
                    oldNode.prefixLength -= 1
                    
                    let newLeaf = LeafNode(key: key, value: value)
                    _ = newNode.addChild(key[splitDepth], newLeaf)
                    count += 1
                    
                }
                
                return newNode
            }
        }
        
        let nextDepth = depth + node.prefixLength
        if nextDepth >= key.count {
            return node
        }
        
        
        let childKey = key[nextDepth]
        if let child = node.findChild(childKey) {
            
            let newChild = insertRecursive(node: child, key: key, value: value, depth: nextDepth + 1)
            if newChild !== child {
                
                _ = node.removeChild(childKey)
                return node.addChild(childKey, newChild) ?? node
            }
            
            return node
        } else {
            
            let newLeaf = LeafNode(key: key, value: value)
            count += 1
            return node.addChild(childKey, newLeaf) ?? node
        }
    }
    
    private func searchRecursive(node: ARTNode?, key: [UInt8], depth: Int) -> Value? {
        guard let node = node else { return nil }
        
        if let leaf = node as? LeafNode<Value> {
            return leaf.matches(key) ? leaf.value : nil
        }
        
        if node.prefixLength > 0 {
            let matched = checkPrefix(node, key, depth)
            if matched < node.prefixLength {
                return nil
            }
        }
        
        let nextDepth = depth + node.prefixLength
        guard nextDepth < key.count else { return nil }
        
        let childKey = key[nextDepth]
        guard let child = node.findChild(childKey) else { return nil }
        
        return searchRecursive(node: child, key: key, depth: nextDepth + 1)
    }
    
    private func removeRecursive(node: ARTNode?, key: [UInt8], depth: Int) -> ARTNode? {
        guard let node = node else { return nil }
        
        if let leaf = node as? LeafNode<Value> {
            
            if leaf.matches(key) {
                count -= 1
                return nil
            }
            
            return leaf
        }
        
        if node.prefixLength > 0 {
            
            let matched = checkPrefix(node, key, depth)
            if matched < node.prefixLength {
                return node
            }
            
        }
        
        let nextDepth = depth + node.prefixLength
        guard nextDepth < key.count else { return node }
        
        let childKey = key[nextDepth]
        guard let child = node.findChild(childKey) else { return node }
        
        let newChild = removeRecursive(node: child, key: key, depth: nextDepth + 1)
        
        if newChild == nil {
            return node.removeChild(childKey)
        } else if newChild !== child {
            _ = node.removeChild(childKey)
            return node.addChild(childKey, newChild!) ?? node
        }
        
        return node
    }
    
    private func longestCommonPrefix(_ a: [UInt8], _ b: [UInt8], _ start: Int) -> Int {
        let maxLen = min(a.count, b.count)
        var i = start
        
        while i < maxLen && a[i] == b[i] {
            i += 1
        }
        
        return i
    }
}
