extends RefCounted

signal changed

var capacity := 10
var _item_ids: Array[String] = []

func get_item_ids() -> Array[String]:
	return _item_ids.duplicate()

func has_item(item_id: String) -> bool:
	return _item_ids.has(item_id)

func can_accept_item(item_id: String) -> bool:
	return not item_id.is_empty() and not has_item(item_id) and _item_ids.size() < capacity

func add_item(item_id: String) -> bool:
	if not can_accept_item(item_id):
		return false
	_item_ids.append(item_id)
	changed.emit()
	return true

func remove_item(item_id: String) -> bool:
	if not has_item(item_id):
		return false
	_item_ids.erase(item_id)
	changed.emit()
	return true
