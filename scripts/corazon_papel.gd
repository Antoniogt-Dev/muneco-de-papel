extends Area2D
class_name CorazonPapel
## Corazón de papel. Solo se recoge si al muñeco le falta vida.

signal recogido

var _usado := false
var _tiempo := 0.0
var _visual: Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(2, true)
	monitoring = true
	monitorable = false
	z_index = 4
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 18.0
	colision.shape = forma
	add_child(colision)
	_visual = Node2D.new()
	add_child(_visual)
	_visual.add_child(_corazon(Color("d64545"), 1.0, Vector2.ZERO))
	var brillo := _corazon(Color("f4efe6"), 0.28, Vector2(-3, -4))
	_visual.add_child(brillo)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_tiempo += delta
	if _visual:
		_visual.position.y = sin(_tiempo * 3.0) * 3.0
	if _usado:
		return
	for cuerpo in get_overlapping_bodies():
		if not cuerpo.is_in_group("jugador"):
			continue
		if not cuerpo.has_method("puede_curarse") or not cuerpo.call("puede_curarse"):
			continue
		_usado = true
		cuerpo.call("curar", 1)
		recogido.emit()
		queue_free()
		return


func _corazon(color: Color, escala: float, desplazamiento: Vector2) -> Polygon2D:
	var base := PackedVector2Array([
		Vector2(0, 8), Vector2(-14, -1), Vector2(-9, -12), Vector2(-3, -7),
		Vector2(0, -3), Vector2(3, -7), Vector2(9, -12), Vector2(14, -1),
	])
	var puntos := PackedVector2Array()
	for punto in base:
		puntos.append(punto * escala + desplazamiento)
	var poly := Polygon2D.new()
	poly.polygon = puntos
	poly.color = color
	return poly
