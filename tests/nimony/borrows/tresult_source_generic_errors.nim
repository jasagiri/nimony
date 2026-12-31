proc first[T](a, b: var T): var T from b = result = a

var x = 1
var y = 2
first(x, y) = 0
