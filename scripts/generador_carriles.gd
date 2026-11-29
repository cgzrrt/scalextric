@tool
extends Node3D

@export var eje_central: Path3D
@export var carril_izquierdo: Path3D
@export var carril_derecho: Path3D
@export var punto_salida: Node3D
@export var mostrar_linea_meta: bool = true:
	set(valor):
		mostrar_linea_meta = valor
		generar_carriles()

@export var separacion_del_centro: float = 1.0:
	set(valor):
		separacion_del_centro = valor
		generar_carriles()

@export var actualizar_ahora: bool = false:
	set(valor):
		generar_carriles()

@export var margen_sobre_suelo: float = 0.05

@export var pegar_al_terreno: bool = false:
	set(valor):
		_ajustar_eje_al_terreno()

@export var carretera_visual: CSGPolygon3D

func _ajustar_eje_al_terreno() -> void:
	if not is_inside_tree() or not eje_central or not eje_central.curve:
		return
	if not eje_central or not eje_central.curve:
		return
	
	var espacio_fisico := get_world_3d().direct_space_state
	var curva := eje_central.curve
	
	for i in range(curva.point_count):
		var pos_global := eje_central.to_global(curva.get_point_position(i))
		var origen := Vector3(pos_global.x, pos_global.y + 100.0, pos_global.z)
		var destino := Vector3(pos_global.x, pos_global.y - 100.0, pos_global.z)
		
		var consulta := PhysicsRayQueryParameters3D.create(origen, destino)
		var resultado := espacio_fisico.intersect_ray(consulta)
		
		if resultado:
			var nueva_pos_global := Vector3(pos_global.x, resultado.position.y + margen_sobre_suelo, pos_global.z)
			curva.set_point_position(i, eje_central.to_local(nueva_pos_global))
	
	generar_carriles()

func generar_carriles() -> void:
	if not is_inside_tree():
		return
	if not eje_central or not carril_izquierdo or not carril_derecho:
		return
	if not eje_central.curve or eje_central.curve.point_count < 2:
		return

	carril_izquierdo.transform = eje_central.transform
	carril_derecho.transform = eje_central.transform

	carril_izquierdo.curve = _crear_curva_desplazada(eje_central.curve, -separacion_del_centro)
	carril_derecho.curve = _crear_curva_desplazada(eje_central.curve, separacion_del_centro)

	# Coloca el punto de salida en el primer nodo (índice 0) de la pista
	var inicio_global := eje_central.to_global(eje_central.curve.get_point_position(0))
	if punto_salida:
		punto_salida.global_position = inicio_global
	else:
		for nodo in find_children("Salida*", "Node3D", true, false):
			(nodo as Node3D).global_position = inicio_global

	_actualizar_linea_meta()

func _actualizar_linea_meta() -> void:
	var meta := get_node_or_null("LineaMeta") as MeshInstance3D
	if not mostrar_linea_meta:
		if meta:
			meta.visible = false
		return

	if not meta:
		meta = MeshInstance3D.new()
		meta.name = "LineaMeta"
		add_child(meta)
		if Engine.is_editor_hint() and get_tree() and get_tree().edited_scene_root:
			meta.owner = get_tree().edited_scene_root

	meta.visible = true

	# Detecta automáticamente el ancho y la altura superior de CarreteraVisual
	var csg := carretera_visual if carretera_visual else get_node_or_null("CarreteraVisual") as CSGPolygon3D
	var ancho_pista := (separacion_del_centro * 2.0) + 1.6
	var altura_superficie := 0.02

	if csg and csg.polygon.size() > 0:
		var min_x := INF
		var max_x := -INF
		var max_y := -INF
		for v in csg.polygon:
			min_x = minf(min_x, v.x)
			max_x = maxf(max_x, v.x)
			max_y = maxf(max_y, v.y)
		ancho_pista = (max_x - min_x) * csg.scale.x
		altura_superficie = (max_y * csg.scale.y) + 0.015

	var malla := BoxMesh.new()
	malla.size = Vector3(ancho_pista, 0.02, 0.45)
	meta.mesh = malla

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.95, 0.95)
	mat.roughness = 0.6
	meta.material_override = mat

	var xform_local := eje_central.curve.sample_baked_with_rotation(0.0)
	meta.global_transform = eje_central.global_transform * xform_local
	meta.global_position += meta.global_transform.basis.y * altura_superficie

func _crear_curva_desplazada(original: Curve3D, desplazamiento: float) -> Curve3D:
	var nueva_curva := Curve3D.new()
	nueva_curva.bake_interval = original.bake_interval
	var total_puntos := original.point_count

	for i in range(total_puntos):
		var pos_punto := original.get_point_position(i)
		var offset := original.get_closest_offset(pos_punto)
		var xform := original.sample_baked_with_rotation(offset)
		
		var dir_derecha := xform.basis.x.normalized()
		var nueva_pos := pos_punto + (dir_derecha * desplazamiento)
		
		nueva_curva.add_point(
			nueva_pos,
			original.get_point_in(i),
			original.get_point_out(i)
		)

	# Copia el cierre nativo de Godot para que el tramo final conecte suavemente con el punto 0
	nueva_curva.closed = original.closed

	# Si la curva no usa 'closed' pero el primer y último punto están superpuestos, iguala sus tangentes
	if not nueva_curva.closed and total_puntos > 2:
		if original.get_point_position(0).distance_to(original.get_point_position(total_puntos - 1)) < 0.2:
			nueva_curva.set_point_position(total_puntos - 1, nueva_curva.get_point_position(0))
			nueva_curva.set_point_in(0, original.get_point_in(0))
			nueva_curva.set_point_out(total_puntos - 1, original.get_point_out(total_puntos - 1))

	return nueva_curva
