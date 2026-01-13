// InnerNode.swift
// elvagabondcoder, 2026

internal enum NodeType: Int, CaseIterable {
    case Leaf       = 0
    case Node4      = 4
    case Node16     = 16
    case Node48     = 48
    case Node256    = 256
    
    var next: NodeType? {
        switch self {
            case .Leaf:       return .Node4
            case .Node4:      return .Node16
            case .Node16:     return .Node48
            case .Node48:     return .Node256
            case .Node256:    return nil
        }
    }
    
    var prev: NodeType? {
        switch self {
            case .Leaf:       return nil
            case .Node4:      return .Leaf
            case .Node16:     return .Node4
            case .Node48:     return .Node16
            case .Node256:    return .Node48
        }
    }
}

final class InnerNode: ARTNode {
    var prefix: [UInt8]
    var prefixLength: Int
    private(set) var childCount: Int = 0
    
    internal var type: NodeType
    internal var keys: [UInt8?]
    internal var children: [ARTNode?]
    
    internal var keyIndices: [Int?]? = nil
    
    init(_ type: NodeType) {
        self.prefix = []
        self.prefixLength = 0
        self.type = type
        self.keys = Array(repeating: nil, count: type.rawValue)
        self.children = Array(repeating: nil, count: type.rawValue)
        
        if type == .Node48 {
            keyIndices = Array(repeating: nil, count: NodeType.Node256.rawValue)
        }
    }
    
    func findChild(_ key: UInt8) -> (any ARTNode)? {
        switch type {
            case .Leaf: return nil
            case .Node4, .Node16:
                for i in 0..<childCount {
                    if keys[i] == key {
                        return children[i]
                    }
                }
                
                return nil
            case .Node48:
                guard let index = keyIndices![Int(key)] else {
                    return nil
                }
                
                return children[index]
            case .Node256:
                return children[Int(key)]
        }
    }
    
    func addChild(_ key: UInt8, _ node: any ARTNode) -> (any ARTNode)? {
        
        if isFull() {
            return grow().addChild(key, node)
        }
        
        switch type {
            case .Leaf: return nil
            case .Node4, .Node16:
                // Insert in sorted order
                var pos = childCount
                for i in 0 ..< childCount {
                    if keys[i]! > key {
                        pos = i
                        break
                    }
                }
                
                // Shift elements
                for i in stride(from: childCount, to: pos, by: -1) {
                    keys[i] = keys[i - 1]
                    children[i] = children[i - 1]
                }
                
                keys[pos] = key
                children[pos] = node
                childCount += 1
            case .Node48:
                // Find free slot
                var slot = 0
                while children[slot] != nil {
                    slot += 1
                }
                
                keyIndices![Int(key)] = slot
                children[slot] = node
                childCount += 1
            case .Node256:
                if children[Int(key)] == nil {
                    childCount += 1
                }
                
                children[Int(key)] = node
        }
        
        return self
    }
    
    func removeChild(_ key: UInt8) -> (any ARTNode)? {
        switch type {
            case .Leaf:
                return self
            case .Node4, .Node16:
                for i in 0 ..< childCount {
                    if keys[i] == key {
                        // Shift elements left
                        for j in i ..< (childCount - 1) {
                            keys[j] = keys[j + 1]
                            children[j] = children[j + 1]
                        }
                        
                        keys[childCount - 1] = nil
                        children[childCount - 1] = nil
                        childCount -= 1
                        
                        if shouldShrink() {
                            return shrink()
                        }
                        
                        return self
                    }
                }
            case .Node48:
                guard let slot = keyIndices![Int(key)] else {
                    return self  // Key not found
                }
                
                keyIndices![Int(key)] = nil
                children[slot] = nil
                keys[slot] = nil
                childCount -= 1
                
                if shouldShrink() {
                    return shrink()
                }
            case .Node256:
                let index = Int(key)
                if children[index] != nil {
                    children[index] = nil
                    childCount -= 1
                    
                    if shouldShrink() {
                        return shrink()
                    }
                }
        }
        
        return self
    }
    
    func isFull() -> Bool {
        childCount == type.rawValue
    }
    
    func shouldShrink() -> Bool {
        if let prevSize = self.type.prev?.rawValue,
           childCount <= prevSize
        {
            return true
        }
        
        return false
    }
    
    private func grow() -> InnerNode {
        guard let nextSize = type.next else {
            fatalError("No larger node type available")
        }
        
        let largerNode = InnerNode(nextSize)
        largerNode.prefix = prefix
        largerNode.prefixLength = prefixLength
        
        switch type {
            case .Node48:
                for keyByte in 0..<256 {
                    if let slot = keyIndices![keyByte], let child = children[slot] {
                        _ = largerNode.addChild(UInt8(keyByte), child)
                    }
                }
            default:
                for i in 0 ..< childCount {
                    _ = largerNode.addChild(keys[i]!, children[i]!)
                }
        }

        return largerNode
    }
    
    private func shrink() -> InnerNode {
        guard let smallerSize = type.prev else {
            fatalError("No smaller node type available")
        }
        
        let smallerNode = InnerNode(smallerSize)
        smallerNode.prefix = prefix
        smallerNode.prefixLength = prefixLength
        
        switch smallerSize {
            case .Node16:
                // Going from Node48 to Node16
                for keyByte in 0..<256 {
                    if let slot = keyIndices![keyByte], let child = children[slot] {
                        _ = smallerNode.addChild(UInt8(keyByte), child)
                    }
                }
            case .Node48:
                // Going from Node256 to Node48
                for keyByte in 0..<256 {
                    if let child = children[keyByte] {
                        _ = smallerNode.addChild(UInt8(keyByte), child)
                    }
                }
            default:
                for i in 0 ..< childCount {
                    _ = smallerNode.addChild(keys[i]!, children[i]!)
                }
        }
        
        return smallerNode
    }
}
