# art-swift
Swift implementation of [AdaptiveRadixTree](https://db.in.tum.de/~leis/papers/ART.pdf)

## Usage
```swift
var tree = AdaptiveRadixTree<String>()

// Add a value
tree["foo"] = "bar"
tree.set("foo", "bar")

// Delete a value
tree["foo"] = nil
tree.remove("foo")
```
