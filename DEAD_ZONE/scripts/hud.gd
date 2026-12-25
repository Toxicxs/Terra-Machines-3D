extends CanvasLayer

var health_label: Label
var ammo_label: Label
var inventory_label: Label
var equipment_label: Label
var message_label: Label
var move_touch_id := -1
var look_touch_id := -1
var look_last := Vector2.ZERO
var move_vector := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var joystick_center := Vector2.ZERO
var joystick_radius := 58.0

func _ready():
    add_to_group("hud")
    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    health_label = Label.new()
    health_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    health_label.position = Vector2(24, 20)
    health_label.add_theme_font_size_override("font_size", 25)
    root.add_child(health_label)

    ammo_label = Label.new()
    ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ammo_label.position = Vector2(24, 54)
    ammo_label.add_theme_font_size_override("font_size", 23)
    root.add_child(ammo_label)

    inventory_label = Label.new()
    inventory_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    inventory_label.position = Vector2(24, 86)
    inventory_label.add_theme_font_size_override("font_size", 19)
    root.add_child(inventory_label)

    equipment_label = Label.new()
    equipment_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    equipment_label.position = Vector2(24, 116)
    equipment_label.add_theme_font_size_override("font_size", 18)
    root.add_child(equipment_label)

    message_label = Label.new()
    message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    message_label.anchor_left = 0.2
    message_label.anchor_right = 0.8
    message_label.anchor_top = 0.12
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 24)
    root.add_child(message_label)

    var cross = Label.new()
    cross.text = "+"
    cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cross.anchor_left = 0.5
    cross.anchor_top = 0.5
    cross.anchor_right = 0.5
    cross.anchor_bottom = 0.5
    cross.position = Vector2(-8, -17)
    cross.add_theme_font_size_override("font_size", 28)
    root.add_child(cross)

    _create_joystick(root)

    var fire_button = _make_button(root, "ATIRAR", Vector2(-155, -130), Vector2(130, 70))
    fire_button.anchor_left = 1
    fire_button.anchor_top = 1
    fire_button.anchor_right = 1
    fire_button.anchor_bottom = 1
    fire_button.pressed.connect(_fire_pressed)

    var reload_button = _make_button(root, "RECARREGAR", Vector2(-155, -48), Vector2(130, 48))
    reload_button.anchor_left = 1
    reload_button.anchor_top = 1
    reload_button.anchor_right = 1
    reload_button.anchor_bottom = 1
    reload_button.pressed.connect(func(): get_tree().call_group("player", "reload_weapon"))

    var medkit_button = _make_button(root, "USAR KIT", Vector2(-300, -48), Vector2(130, 48))
    medkit_button.anchor_left = 1
    medkit_button.anchor_top = 1
    medkit_button.anchor_right = 1
    medkit_button.anchor_bottom = 1
    medkit_button.pressed.connect(func(): get_tree().call_group("player", "use_medkit"))

    var weapon_button = _make_button(root, "ARMA", Vector2(-300, -130), Vector2(130, 58))
    weapon_button.anchor_left = 1
    weapon_button.anchor_top = 1
    weapon_button.anchor_right = 1
    weapon_button.anchor_bottom = 1
    weapon_button.pressed.connect(func(): get_tree().call_group("player", "switch_weapon"))

    var flashlight_button = _make_button(root, "LANTERNA", Vector2(-445, -48), Vector2(130, 48))
    flashlight_button.anchor_left = 1
    flashlight_button.anchor_top = 1
    flashlight_button.anchor_right = 1
    flashlight_button.anchor_bottom = 1
    flashlight_button.pressed.connect(func(): get_tree().call_group("player", "toggle_flashlight"))

    update_health(150)
    update_ammo(12)
    update_inventory(36, 0)

func _create_joystick(root: Control):
    var screen_size = get_viewport().get_visible_rect().size
    joystick_base = Panel.new()
    joystick_base.position = Vector2(34, screen_size.y - 190)
    joystick_base.size = Vector2(150, 150)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style = StyleBoxFlat.new()
    base_style.bg_color = Color(0.08, 0.10, 0.12, 0.42)
    base_style.border_color = Color(0.75, 0.82, 0.86, 0.62)
    base_style.set_border_width_all(3)
    base_style.set_corner_radius_all(75)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    root.add_child(joystick_base)

    joystick_center = joystick_base.position + joystick_base.size * 0.5
    joystick_knob = Panel.new()
    joystick_knob.size = Vector2(62, 62)
    joystick_knob.position = joystick_center - joystick_base.position - joystick_knob.size * 0.5
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style = StyleBoxFlat.new()
    knob_style.bg_color = Color(0.72, 0.78, 0.82, 0.78)
    knob_style.set_corner_radius_all(31)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    root.add_child(joystick_knob)

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            var player = get_tree().get_first_node_in_group("player")
            if is_instance_valid(player) and player.has_method("is_dead") and player.is_dead():
                get_tree().reload_current_scene()
                return
            var screen_size = get_viewport().get_visible_rect().size
            if event.position.x < screen_size.x * 0.42 and event.position.y > screen_size.y * 0.42 and move_touch_id == -1:
                move_touch_id = event.index
                _update_joystick(event.position)
            elif event.position.x >= screen_size.x * 0.42 and look_touch_id == -1:
                look_touch_id = event.index
                look_last = event.position
        else:
            if event.index == move_touch_id:
                _reset_joystick()
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if event.index == move_touch_id:
            _update_joystick(event.position)
        elif event.index == look_touch_id:
            var delta = event.position - look_last
            look_last = event.position
            var player = get_tree().get_first_node_in_group("player")
            if is_instance_valid(player) and player.has_method("look_by_touch"):
                player.look_by_touch(delta)

func _update_joystick(touch_position: Vector2):
    var offset = touch_position - joystick_center
    move_vector = (offset / joystick_radius).limit_length()
    if move_vector.length() < 0.13:
        move_vector = Vector2.ZERO
    joystick_knob.position = joystick_center - joystick_base.position - joystick_knob.size * 0.5 + move_vector * 44.0

func _reset_joystick():
    move_touch_id = -1
    move_vector = Vector2.ZERO
    if is_instance_valid(joystick_knob):
        joystick_knob.position = joystick_center - joystick_base.position - joystick_knob.size * 0.5

func get_move_vector() -> Vector2:
    return move_vector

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

func update_inventory(reserve: int, kits: int):
    if is_instance_valid(inventory_label):
        inventory_label.text = "RESERVA: %d   KITS: %d" % [reserve, kits]

func update_equipment(weapon: String, shells: int, shell_reserve: int, battery: float, light_on: bool):
    if is_instance_valid(equipment_label):
        var weapon_name := "ESPINGARDA" if weapon == "shotgun" else "PISTOLA"
        equipment_label.text = "%s | CARTUCHOS: %d/%d | LANTERNA: %d%% %s" % [weapon_name, shells, shell_reserve, int(battery), "LIGADA" if light_on else "DESLIGADA"]

func show_message(value: String):
    if is_instance_valid(message_label):
        message_label.text = value
