extends RefCounted

const ITEMS := {
	"IT01": ["food", "portion", "One portion feeds one person. Joan may ask for one."],
	"IT02": ["coin", "unit", "Use one for a gift or message. Keeping both saves a reserve."],
	"IT03": ["lamp_oil", "use", "Light the lamp or sit with the family."],
	"IT04": ["vinegar", "use", "Offer it to Nell when she needs comfort."],
	"IT05": ["wool_blanket", "", "Move it between Thomas and Nell."],
	"IT06": ["mending_kit", "", "Prepare the baker’s order when it comes."],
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
	if id == RunState.FOOD:
		var format := GameText.ui("stock.food_one", "%d portion") if count == 1 else GameText.ui("stock.food_many", "%d portions")
		amount = format % count
	elif not item[1].is_empty():
		amount += " " + item[1] + ("" if count == 1 else "s")
	var quantity := _label("%s · %s" % [RunState.ITEM_NAMES[id], amount], &"PaperLabel" if paper else &"Label")
	if show_usage_hint:
		var hint := GameText.ui("stock.hint." + id, item[2])
		row.tooltip_text = hint
		quantity.accessibility_description = hint
	prose.add_child(quantity)
	return row


static func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
