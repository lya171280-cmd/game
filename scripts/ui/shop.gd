extends Control
## Skin shop — spend collected coins on runner palettes.

const SKINS := [
	{"id": "default", "name": "SUNSET", "price": 0, "tint": Color(1, 1, 1)},
	{"id": "mint", "name": "MINT", "price": 250, "tint": Color(0.55, 1.0, 0.82)},
	{"id": "ember", "name": "EMBER", "price": 600, "tint": Color(1.0, 0.45, 0.32)},
	{"id": "ghost", "name": "GHOST", "price": 1200, "tint": Color(0.72, 0.82, 1.0, 0.75)},
]

@onready var list: VBoxContainer = %List
@onready var coins_label: Label = %CoinBank

func _ready() -> void:
	%BackButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	_refresh()

func _refresh() -> void:
	coins_label.text = "◉ %d" % SaveGame.coin_bank()
	for child in list.get_children():
		child.queue_free()
	for skin in SKINS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var swatch := ColorRect.new()
		swatch.color = skin["tint"]
		swatch.custom_minimum_size = Vector2(56, 56)
		row.add_child(swatch)
		var name_label := Label.new()
		name_label.text = str(skin["name"])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 28)
		row.add_child(name_label)
		var action := Button.new()
		action.custom_minimum_size = Vector2(200, 64)
		action.add_theme_font_size_override("font_size", 24)
		var owned := SaveGame.owns_skin(str(skin["id"]))
		var equipped := SaveGame.equipped_skin() == str(skin["id"])
		if equipped:
			action.text = "EQUIPPED"
			action.disabled = true
		elif owned:
			action.text = "EQUIP"
			action.pressed.connect(_equip.bind(str(skin["id"])))
		else:
			action.text = "◉ %d" % int(skin["price"])
			action.pressed.connect(_buy.bind(skin))
		row.add_child(action)
		list.add_child(row)

func _buy(skin: Dictionary) -> void:
	if not SaveGame.spend_coins(int(skin["price"])):
		UI.toast("Not enough coins", Color(1, 0.6, 0.5))
		return
	SaveGame.unlock_skin(str(skin["id"]))
	SaveGame.equip_skin(str(skin["id"]))
	Audio.play_sfx("coin")
	UI.toast("%s unlocked!" % skin["name"], Color(0.6, 1.0, 0.75))
	_refresh()

func _equip(skin_id: String) -> void:
	SaveGame.equip_skin(skin_id)
	UI.toast("Equipped %s" % skin_id.capitalize())
	_refresh()
