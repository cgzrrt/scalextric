extends Control

@onready var coche_j1: SlotCarController = $"../../Coche_j1"
@onready var coche_j2: SlotCarController = $"../../Coche_j2"
@onready var label_primero: Label = $MarginContainer/Posiciones/Label_primero
@onready var label_segundo: Label = $MarginContainer/Posiciones/Label_segundo
@onready var cabecera_jugadores: HBoxContainer = get_node_or_null("CabeceraJugadores")

@onready var separador_pantallas: Control = $"../../PantallaDividida/SeparadorPantallas"
@onready var contenedor_j2: SubViewportContainer = $"../../PantallaDividida/ContenedorJ2"

var panel_ganador: PanelContainer
var label_ganador: Label
var label_subtitulo: Label
var carrera_terminada: bool = false

func _ready() -> void:
	_preparar_panel_ganador()

	if has_node("MarginContainer/Container/Volver"):
		$MarginContainer/Container/Volver.pressed.connect(_on_volver_pressed)

	if coche_j1:
		coche_j1.vuelta_completada.connect(_comprobar_ganador.bind("Jugador 1"))
	if coche_j2:
		var nombre_j2 := "NPC" if DatosPartida.contra_npc else "Jugador 2"
		coche_j2.vuelta_completada.connect(_comprobar_ganador.bind(nombre_j2))
	
	if DatosPartida.contra_npc:
		if separador_pantallas:
			separador_pantallas.visible = false
		if contenedor_j2:
			contenedor_j2.visible = false
		if cabecera_jugadores:
			cabecera_jugadores.visible = false

func _preparar_panel_ganador() -> void:
	var contenedor_centro := get_node_or_null("CentroGanador") as CenterContainer
	if not contenedor_centro:
		contenedor_centro = CenterContainer.new()
		contenedor_centro.name = "CentroGanador"
		contenedor_centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(contenedor_centro)
		contenedor_centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	panel_ganador = get_node_or_null("PanelGanador") as PanelContainer
	if panel_ganador:
		panel_ganador.reparent(contenedor_centro)
		label_ganador = panel_ganador.get_node_or_null("VBoxContainer/LabelGanador")
		label_subtitulo = panel_ganador.get_node_or_null("VBoxContainer/LabelSubtitulo")
	else:
		panel_ganador = PanelContainer.new()
		panel_ganador.name = "PanelGanador"
		panel_ganador.custom_minimum_size = Vector2(380, 140)
		contenedor_centro.add_child(panel_ganador)

		var vbox := VBoxContainer.new()
		vbox.name = "VBoxContainer"
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		panel_ganador.add_child(vbox)

		label_ganador = Label.new()
		label_ganador.name = "LabelGanador"
		label_ganador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_ganador.add_theme_font_size_override("font_size", 28)
		vbox.add_child(label_ganador)

		label_subtitulo = Label.new()
		label_subtitulo.name = "LabelSubtitulo"
		label_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_subtitulo.add_theme_font_size_override("font_size", 20)
		vbox.add_child(label_subtitulo)

	panel_ganador.visible = false

func _process(_delta: float) -> void:
	if carrera_terminada or not coche_j1 or not coche_j2:
		return

	var nombre_j2 := "NPC" if DatosPartida.contra_npc else "Jugador 2"
	var prog_j1 := coche_j1.progreso_carrera()
	var prog_j2 := coche_j2.progreso_carrera()

	if prog_j1 >= prog_j2:
		label_primero.text = "1º: Jugador 1"
		label_segundo.text = "2º: " + nombre_j2
	else:
		label_primero.text = "1º: " + nombre_j2
		label_segundo.text = "2º: Jugador 1"

	# Comprobación de respaldo por si la señal de vuelta no saltó
	if prog_j1 >= float(DatosPartida.vueltas_objetivo):
		_finalizar_carrera("Jugador 1")
	elif prog_j2 >= float(DatosPartida.vueltas_objetivo):
		_finalizar_carrera(nombre_j2)

func _comprobar_ganador(vueltas_actuales: int, nombre_piloto: String) -> void:
	if not carrera_terminada and vueltas_actuales >= DatosPartida.vueltas_objetivo:
		_finalizar_carrera(nombre_piloto)

func _finalizar_carrera(ganador: String) -> void:
	carrera_terminada = true
	var nombre_j2 := "NPC" if DatosPartida.contra_npc else "Jugador 2"
	var perdedor := nombre_j2 if ganador == "Jugador 1" else "Jugador 1"

	label_primero.text = "1º: " + ganador
	label_segundo.text = "2º: " + perdedor

	panel_ganador.visible = true
	if label_ganador:
		label_ganador.text = "¡GANADOR: " + ganador.to_upper() + "!"
	if label_subtitulo:
		label_subtitulo.text = "2º puesto: " + perdedor

	coche_j1.carrera_finalizada = true
	coche_j2.carrera_finalizada = true

func _on_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
