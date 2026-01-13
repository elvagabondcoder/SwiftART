// ARTNode.swift
// elvagabondcoder, 2026

protocol ARTNode: AnyObject {
    var prefix: [UInt8] { get set }
    var prefixLength: Int { get set }
    var childCount: Int { get }
    var type: NodeType { get set }
    
    func findChild(_ key: UInt8) -> ARTNode?
    func addChild(_ key: UInt8, _ node: ARTNode) -> ARTNode?
    func removeChild(_ key: UInt8) -> ARTNode?
    func isFull() -> Bool
    func shouldShrink() -> Bool
}
