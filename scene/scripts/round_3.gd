extends Node2D

@export var walkable_area_node: NodePath  

var _walk_node: Polygon2D
var _poly_global: PackedVector2Array
var _walk_xform_cache: Transform2D

# Called when the node enters the scene tree for the first time
func _ready() -> void:
	print("Walkable Area Node Path: ", walkable_area_node)  # Print the path to verify it's correct
	_walk_node = get_node_or_null(walkable_area_node)
	if _walk_node:
		reload_walk_polygon()  

# Reload walkable polygon when necessary
func reload_walk_polygon() -> void:
	if _walk_node == null: return
	var xf = _walk_node.get_global_transform()
	_poly_global = []
	for v in _walk_node.polygon:
		_poly_global.append(xf * v)
	_walk_xform_cache = xf
