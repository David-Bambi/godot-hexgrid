class_name HexSearchResult
extends RefCounted

var came_from: Dictionary[Vector2i, Vector2i] = {}
var cost_so_far: Dictionary[Vector2i, float] = {}
var is_in_error: Array[Vector2i] = []
