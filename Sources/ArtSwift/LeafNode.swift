// LeafNode.swift
// elvagabondcoder, 2026

final class LeafNode<Value>: ARTNode {
    var prefix: [UInt8]
    var prefixLength: Int
    
    internal var type: NodeType = .Leaf
    internal var key: [UInt8]
    internal var value: Value
    
    init(key: [UInt8], value: Value) {
        self.key = key
        self.value = value
        self.prefix = []
        self.prefixLength = 0
    }
    
    var childCount: Int { 0 }
    func findChild(_ key: UInt8) -> ARTNode? { nil }
    func addChild(_ key: UInt8, _ node: ARTNode) -> ARTNode? { nil }
    func removeChild(_ key: UInt8) -> ARTNode? { nil }
    func isFull() -> Bool { true }
    func shouldShrink() -> Bool { false }
    
    func matches(_ key: [UInt8]) -> Bool {
        self.key == key
    }
}
