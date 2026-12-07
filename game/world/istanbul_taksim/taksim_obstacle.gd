extends Node3D
## A fixed point of an obstacle on the road, for AIDriver (group AIDriver.STATIC_OBSTACLE_GROUP): the duck-typed
## fields of a traffic car, standing still. The Taksim tram puts one every few metres along its length.

var placed: bool = true
var s: float = 0.0  ## track offset
var speed: float = 0.0
var dir: int = 1
