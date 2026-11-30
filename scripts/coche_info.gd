class_name CocheInfo
extends Resource

@export var nombre: String = "Coche"
@export var malla: Mesh
@export var textura: Texture2D
@export_range(-180.0, 180.0, 90.0) var rotacion_y_modelo: float = 0.0

@export_group("Estadísticas")
@export var velocidad_maxima: float = 100.0
@export var aceleracion: float = 20.0
@export var limite_agarre: float = 500.0
