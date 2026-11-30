extends Control

@onready var label_modo: Label = $GridContainer/LabelModo
@onready var spin_vueltas: SpinBox = $GridContainer/HBoxVueltas/SpinVueltas

func _ready() -> void:
	spin_vueltas.value = DatosPartida.vueltas_objetivo
	_elegir_modo(DatosPartida.contra_npc)

	$GridContainer/BtnPvP.pressed.connect(_elegir_modo.bind(false))
	$GridContainer/BtnNPC.pressed.connect(_elegir_modo.bind(true))
	$GridContainer/Jugar.pressed.connect(_on_jugar_pressed)
	$GridContainer/Volver.pressed.connect(_on_volver_pressed)

func _elegir_modo(es_npc: bool) -> void:
	DatosPartida.contra_npc = es_npc
	label_modo.text = "Modo: 1 Jugador vs NPC" if es_npc else "Modo: 2 Jugadores"

func _on_jugar_pressed() -> void:
	spin_vueltas.apply()
	DatosPartida.vueltas_objetivo = int(spin_vueltas.value)
	get_tree().change_scene_to_file("res://scenes/elegir_coche.tscn")

func _on_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/seleccion_circuito.tscn")
