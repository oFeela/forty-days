extends RefCounted

const ITEMS := {
	"IT01": ["food", "portion", "Feed one person per portion each turn or give one to Joan. A supply return can add three."],
	"IT02": ["coin", "unit", "Spend one on a gift or a message. Keeping both leaves a working reserve."],
	"IT03": ["lamp_oil", "use", "One use shared between lighting the lamp, keeping company, and finishing the account."],
	"IT04": ["vinegar", "use", "One use to reassure Nell at the bed or while reading the bill."],
	"IT05": ["wool_blanket", "", "Reusable. Put it over Thomas or leave it with Nell."],
	"IT06": ["mending_kit", "", "Reusable to prepare an order when work is available."],
}


static func row(id: String, count: int, paper: bool, show_usage_hint := false) -> Control:
	var item: Array = ITEMS[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var path := "res://assets/ui/icons/ui02_%s.png" % item[0]
	if ResourceLoader.exists(path):
		var icon := TextureRect.new()
		icon.texture = load(path) as Texture2D
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if paper:
			icon.modulate = Color("#563825")
		row.add_child(icon)
	var prose := VBoxContainer.new()
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(prose)
	var amount := str(count)
	if not item[1].is_empty():
		amount += " " + item[1] + ("" if count == 1 else "s")
	var quantity := _label("%s · %s" % [RunState.ITEM_NAMES[id], amount], &"PaperLabel" if paper else &"Label")
	if show_usage_hint:
		row.tooltip_text = item[2]
		quantity.accessibility_description = item[2]
	prose.add_child(quantity)
	return row


static func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
