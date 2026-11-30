extends Control

@export var catalogo: Array[CocheInfo]

var _jugador := 1
var _indice := 0
var _modelo: Node3D
var _pivote: Node3D
var _titulo: Label
var _nombre: Label
var _barras := {}


func _ready() -> void:
	if catalogo.is_empty():
		push_error("seleccion_coche: el catálogo está vacío.")
		return
	_construir_ui()
	_refrescar_titulo()
	_mostrar(0)


func _process(delta: float) -> void:
	if _pivote:
		_pivote.rotate_y(delta * 0.8)


func _construir_ui() -> void:
	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var caja := VBoxContainer.new()
	caja.custom_minimum_size = Vector2(420, 0)
	centro.add_child(caja)

	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_titulo)

	# Vista previa 3D en su propio mundo, para no mezclarse con nada más
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.custom_minimum_size = Vector2(420, 240)
	caja.add_child(contenedor)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	contenedor.add_child(vp)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.75)
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, 30, 0)
	vp.add_child(luz)

	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 3.2), Vector3(0, 0.3, 0))

	_pivote = Node3D.new()
	vp.add_child(_pivote)

	_nombre = Label.new()
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_nombre)

	#var grid := GridContainer.new()
	#grid.columns = 2
	#caja.add_child(grid)
	#for stat in ["Velocidad", "Aceleración", "Agarre"]:
		#var etiqueta := Label.new()
		#etiqueta.text = stat
		#grid.add_child(etiqueta)
		#var barra := ProgressBar.new()
		#barra.show_percentage = false
		#barra.custom_minimum_size = Vector2(250, 20)
		#barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		#grid.add_child(barra)
		#_barras[stat] = barra

	var nav := HBoxContainer.new()
	caja.add_child(nav)
	nav.add_child(_boton("◀", _mostrar.bind(-1)))
	nav.add_child(_boton("Confirmar", _confirmar, true))
	nav.add_child(_boton("▶", _mostrar.bind(1)))

	caja.add_child(_boton("Volver", _volver))


func _boton(texto: String, accion: Callable, expandir := false) -> Button:
	var b := Button.new()
	b.text = texto
	if expandir:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(accion)
	return b


func _mostrar(paso: int) -> void:
	_indice = wrapi(_indice + paso, 0, catalogo.size())
	var info := catalogo[_indice]

	_nombre.text = info.nombre
	#_barras["Velocidad"].value = info.velocidad_maxima / _maximo(&"velocidad_maxima") * 100.0
	#_barras["Aceleración"].value = info.aceleracion / _maximo(&"aceleracion") * 100.0
	#_barras["Agarre"].value = info.limite_agarre / _maximo(&"limite_agarre") * 100.0

	if _modelo:
		_modelo.queue_free()
		_modelo = null
	if not info.malla:
		push_warning("%s no tiene malla para la vista previa." % info.nombre)
		return

	_pivote.rotation = Vector3.ZERO
	var malla := MeshInstance3D.new()
	malla.mesh = info.malla
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = info.textura
	malla.material_override = mat
	malla.rotation_degrees.y = info.rotacion_y_modelo

	_modelo = Node3D.new()
	_modelo.add_child(malla)
	_pivote.add_child(_modelo)
	_ajustar_tamano(_modelo)


# Escala el modelo a ~2 m de largo y lo centra, como hace coche.gd en la carrera
func _ajustar_tamano(raiz: Node3D) -> void:
	var aabb := AABB()
	var primero := true
	for m: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var a := m.global_transform * m.get_aabb()
		aabb = a if primero else aabb.merge(a)
		primero = false
	if primero:
		return
	var f := 2.0 / maxf(aabb.size.x, aabb.size.z)
	raiz.scale = Vector3.ONE * f
	raiz.position = -aabb.get_center() * f


func _maximo(campo: StringName) -> float:
	var m := 0.001
	for c in catalogo:
		m = maxf(m, c.get(campo))
	return m


func _refrescar_titulo() -> void:
	if DatosPartida.contra_npc:
		_titulo.text = "Elige tu coche"
	else:
		_titulo.text = "Jugador %d: elige tu coche" % _jugador


func _confirmar() -> void:
	if _jugador == 1:
		DatosPartida.coche_j1 = catalogo[_indice]
		if DatosPartida.contra_npc:
			DatosPartida.coche_j2 = catalogo.pick_random()
			_empezar()
		else:
			_jugador = 2
			_indice = 0
			_refrescar_titulo()
			_mostrar(0)
	else:
		DatosPartida.coche_j2 = catalogo[_indice]
		_empezar()


func _empezar() -> void:
	get_tree().change_scene_to_file(DatosPartida.ruta_circuito)


func _volver() -> void:
	get_tree().change_scene_to_file("res://scenes/configurar_partida.tscn")
