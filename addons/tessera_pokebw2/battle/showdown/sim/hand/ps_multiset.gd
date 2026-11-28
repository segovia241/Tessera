class_name PSMultiset
extends JSMap


func _init(p_entries: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(p_entries)


func get_(k: Variant) -> Variant:
	var v: Variant = super.get_(k)
	return 0 if v == null else v


func add(k: Variant) -> PSMultiset:
	set_(k, get_(k) + 1)
	return self


func remove(k: Variant) -> bool:
	var n: int = get_(k) - 1
	if n <= 0:
		return delete(k)
	set_(k, n)
	return true
