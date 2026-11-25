class_name JSFunction
extends RefCounted

var callable: Callable
var this_first: bool = true
var owner: Object


func _init(c: Callable = Callable(), with_this: bool = true) -> void:
	callable = c
	this_first = with_this
	owner = c.get_object()


func invoke(this_arg: Variant, args: Array) -> Variant:
	var full: Array = [this_arg] + args if this_first else args
	return callable.callv(JS.fit_args(callable, full))
