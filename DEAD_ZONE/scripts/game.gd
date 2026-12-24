extends Node3D

var killed := 0
var total_zombies := 5
var objective_label: Label

func _ready():
    add_to_group("game")
    objective_label = get_node_or_null("../HUD/Objective")
    _refresh_objective()

func zombie_killed():
    killed += 1
    _refresh_objective()
    if killed >= total_zombies:
        get_tree().call_group("hud", "show_message", "FASE 1 CONCLUÍDA — saída liberada")

func _refresh_objective():
    get_tree().call_group("hud", "show_message", "OBJETIVO: elimine os infectados (%d/%d)" % [killed, total_zombies])
