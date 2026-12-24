extends CanvasLayer

var health_label: Label
var ammo_label: Label
var message_label: Label
var move_origin := Vector2.ZERO
var move_touch_id := -1
var move_vector := Vector2.ZERO
var fire_button: Button
var reload_button: Button

func _ready():
    add_to_group("hud")
    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    health_label = Label.new()
    health_label.position = Vector2(24, 20)
    health_label.add_theme_font_size_override("font_size", 25)
    root.add_child(health_label)

    ammo_label = Label.new()
    ammo_label.position = Vector2(24, 54)
    ammo_label.add_theme_font_size_override("font_size", 23)
    root.add_child(ammo_label)

    message_label = Label.new()
    message_label.anchor_left = 0.2
    message_label.anchor_right = 0.8
    message_label.anchor_top = 0.12
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 24)
    root.add_child(message_label)

    var cross = Label.new()
    cross.text = "+"
    cross.anchor_left = 0.5
    cross.anchor_top = 0.5
    cross.anchor_right = 0.5
    cross.anchor_bottom = 0.5
    cross.position = Vector2(-8, -17)
    cross.add_theme_font_size_override("font_size", 28)
    root.add_child(cross)

    fire_button = _make_button(root, "ATIRAR", Vector2(-155, -130), Vector2(130, 70))
    fire_button.anchor_left = 1
    fire_button.anchor_top = 1
    fire_button.anchor_right = 1
    fire_button.anchor_bottom = 1
    fire_button.pressed.connect(_fire_pressed)

    reload_button = _make_button(root, "RECARREGAR", Vector2(-155, -48), Vector2(130, 48))
    reload_button.anchor_left = 1
    reload_button.anchor_top = 1
    reload_button.anchor_right = 1
    reload_button.anchor_bottom = 1
    reload_button.pressed.connect(func(): get_tree().call_group("player", "reload_weapon"))

    update_health(100)
    update_ammo(12)

func _make_button(parent: Control, label: String, pos: Vector2, size: Vector2) -> Button:
    var b = Button.new()
    b.text = label
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 18)
    parent.add_child(b)
    return b

func _fire_pressed():
    get_tree().call_group("player", "shoot")

func update_health(value: int):
    if is_instance_valid(health_label):
        health_label.text = "VIDA: %d" % value

func update_ammo(value: int):
    if is_instance_valid(ammo_label):
        ammo_label.text = "MUNIÇÃO: %d" % value

func show_message(value: String):
    message_label.text = value
