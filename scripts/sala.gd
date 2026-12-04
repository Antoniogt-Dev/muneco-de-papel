extends Node2D
class_name Sala
## Una sala hecha de bloques.
## El borde es muro. Los huecos del borde son puertas.
## Dentro hay estructuras (bloques de papel) que tapan el paso.
## Cada casilla mide TILE píxeles. Más adelante un bloque puede ser un sprite.

const TILE := 64
const COLUMNAS := 15
const FILAS := 9
const ANCHO := TILE * COLUMNAS
const ALTO := TILE * FILAS
const ENTRADA := 110.0

const COLOR_SUELO := Color("f0e2c4")
const COLOR_SUELO_JEFE := Color("e7cbb8")
const COLOR_LINEA := Color("e3d2ae")
const COLOR_MURO := Color("4a3428")
const COLOR_PUERTA := Color("8f3034")
const COLOR_ESTRUCTURA := Color("c9a36a")
const COLOR_FLECHA := Color("6b8f71")

const NORTE := Vector2i(0, -1)
const SUR := Vector2i(0, 1)
const OESTE := Vector2i(-1, 0)
const ESTE := Vector2i(1, 0)

var info: Dictionary = {}
var ya_limpia := false
var corazon_disponible := false

var coord := Vector2i.ZERO
var conexiones: Array = []
var es_jefe := false
var despejada := false
var enemigos_vivos := 0
var construida := false
var mostrar_tutorial := false
var variacion := 0

var _barras_puerta: Array[Node] = []
var _salidas: Array[Area2D] = []
var _salidas_activas := false
var _celdas_estructura: Array[Vector2i] = []
var _restos: Array[PackedVector2Array] = []
var _color_suelo := COLOR_SUELO

signal jugador_sale(direccion: Vector2i)
signal sala_despejada
signal corazon_recogido


static func origen_en(vista: Vector2) -> Vector2:
	return (vista - Vector2(ANCHO, ALTO)) * 0.5


func _ready() -> void:
	if info.is_empty():
		return
	y_sort_enabled = true
	_construir()


func _construir() -> void:
	coord = info["coord"]
	conexiones = info["conexiones"]
	es_jefe = bool(info["es_jefe"])
	_color_suelo = COLOR_SUELO_JEFE if es_jefe else COLOR_SUELO
	var tipos: Array = [] if ya_limpia else info["enemigos"]
	despejada = ya_limpia or tipos.is_empty()
	_crear_restos()
	_construir_muros()
	_construir_estructuras()
	_preparar_puertas()
	_spawnear_enemigos(tipos)
	if corazon_disponible:
		_spawnear_corazon()
	if despejada:
		_habilitar_salidas_tras(0.45)
	construida = true
	queue_redraw()


func punto_entrada(viaje: Vector2i) -> Vector2:
	var centro := Vector2(ANCHO * 0.5, ALTO * 0.5)
	if viaje == NORTE:
		return Vector2(centro.x, ALTO - TILE - ENTRADA)
	if viaje == SUR:
		return Vector2(centro.x, TILE + ENTRADA)
	if viaje == OESTE:
		return Vector2(ANCHO - TILE - ENTRADA, centro.y)
	if viaje == ESTE:
		return Vector2(TILE + ENTRADA, centro.y)
	return centro


func _draw() -> void:
	if not construida:
		return
	draw_rect(Rect2(0, 0, ANCHO, ALTO), _color_suelo)
	for direccion in conexiones:
		draw_rect(_rect_puerta(direccion), _color_suelo.darkened(0.07))
	for i in range(1, COLUMNAS):
		draw_line(Vector2(i * TILE, TILE), Vector2(i * TILE, ALTO - TILE), COLOR_LINEA, 1.0)
	for i in range(1, FILAS):
		draw_line(Vector2(TILE, i * TILE), Vector2(ANCHO - TILE, i * TILE), COLOR_LINEA, 1.0)
	for puntos in _restos:
		draw_colored_polygon(puntos, Color(0.62, 0.48, 0.3, 0.22))
	if despejada:
		for direccion in conexiones:
			_dibujar_flecha(direccion)
	if mostrar_tutorial:
		_dibujar_tutorial()


func _construir_muros() -> void:
	for f in FILAS:
		for c in COLUMNAS:
			if not _es_borde(c, f) or _tile_puerta(c, f):
				continue
			_bloque(Rect2(c * TILE, f * TILE, TILE, TILE), COLOR_MURO, 20, false)


func _preparar_puertas() -> void:
	for direccion in conexiones:
		if not despejada:
			_barras_puerta.append(_bloque(_rect_puerta(direccion), COLOR_PUERTA, 20, false))
		_crear_salida(direccion)


func _construir_estructuras() -> void:
	if coord == Vector2i.ZERO:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord) + 17 + variacion * 100
	var objetivo := 1 if es_jefe else 2
	var puestas: Array[Vector2i] = []
	var intentos := 0
	while puestas.size() < objetivo and intentos < 40:
		intentos += 1
		var c := rng.randi_range(2, COLUMNAS - 4)
		var f := rng.randi_range(2, FILAS - 3)
		var ancha := puestas.is_empty() and not es_jefe
		if not _cabe_estructura(c, f, 2 if ancha else 1, puestas):
			continue
		_estructura(c, f, 2 if ancha else 1)
		puestas.append(Vector2i(c, f))


func _spawnear_enemigos(tipos: Array) -> void:
	if tipos.is_empty():
		return
	var libres := _celdas_libres()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord) + 53 + variacion * 100
	var ocupadas: Array[Vector2i] = []
	for tipo in tipos:
		var enemigo := Enemigo.new()
		enemigo.tipo_enemigo = tipo
		add_child(enemigo)
		enemigo.derrotado.connect(_al_derrotar_enemigo)
		enemigos_vivos += 1
		if coord == Vector2i.ZERO and ocupadas.is_empty():
			enemigo.position = (Vector2(11, 6) + Vector2(0.5, 0.5)) * TILE
			ocupadas.append(Vector2i(11, 6))
			continue
		if tipo == "jefe":
			enemigo.position = Vector2(ANCHO * 0.5, ALTO * 0.5)
			ocupadas.append(Vector2i(7, 4))
			continue
		var celda := _celda_lejana(libres, ocupadas, rng)
		ocupadas.append(celda)
		enemigo.position = (Vector2(celda) + Vector2(0.5, 0.5)) * TILE


func _spawnear_corazon() -> void:
	var corazon := CorazonPapel.new()
	corazon.position = Vector2(ANCHO * 0.5, ALTO * 0.5)
	corazon.recogido.connect(func() -> void: corazon_recogido.emit())
	add_child(corazon)


func _al_derrotar_enemigo() -> void:
	enemigos_vivos -= 1
	if enemigos_vivos <= 0 and not despejada:
		_abrir_puertas()
		sala_despejada.emit()


func _abrir_puertas() -> void:
	despejada = true
	for barra in _barras_puerta:
		if is_instance_valid(barra):
			barra.queue_free()
	_barras_puerta.clear()
	_habilitar_salidas_tras(0.12)
	queue_redraw()


func _habilitar_salidas_tras(segundos: float) -> void:
	var id := get_instance_id()
	get_tree().create_timer(segundos).timeout.connect(func() -> void:
		var nodo := instance_from_id(id) as Sala
		if nodo:
			nodo._activar_salidas()
	)


func _activar_salidas() -> void:
	if not is_inside_tree() or not despejada:
		return
	_salidas_activas = true
	for salida in _salidas:
		salida.monitoring = true


func _crear_salida(direccion: Vector2i) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 0
	area.set_collision_mask_value(2, true)
	area.monitoring = false
	area.monitorable = false
	var rect := _rect_salida(direccion)
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = rect.size
	colision.shape = forma
	colision.position = rect.position + rect.size * 0.5
	area.add_child(colision)
	area.set_meta("direccion", direccion)
	area.body_entered.connect(_al_pisar_salida.bind(area))
	add_child(area)
	_salidas.append(area)


func _al_pisar_salida(cuerpo: Node, area: Area2D) -> void:
	if not despejada or not _salidas_activas:
		return
	if not cuerpo.is_in_group("jugador") or cuerpo.get("vivo") != true:
		return
	var direccion: Vector2i = area.get_meta("direccion")
	jugador_sale.emit(direccion)


func _bloque(area: Rect2, color: Color, z: int, plegado: bool) -> Node2D:
	var nodo := Node2D.new()
	nodo.z_index = z
	nodo.position = area.position + area.size * 0.5
	var mitad := area.size * 0.5
	var relleno := Polygon2D.new()
	relleno.polygon = PackedVector2Array([
		-mitad,
		Vector2(mitad.x, -mitad.y),
		mitad,
		Vector2(-mitad.x, mitad.y),
	])
	relleno.color = color
	nodo.add_child(relleno)
	var cinta := Polygon2D.new()
	cinta.polygon = PackedVector2Array([
		Vector2(-mitad.x, -mitad.y),
		Vector2(mitad.x, -mitad.y),
		Vector2(mitad.x, -mitad.y + 7),
		Vector2(-mitad.x, -mitad.y + 7),
	])
	cinta.color = color.lightened(0.16)
	nodo.add_child(cinta)
	if plegado:
		var doblez := Polygon2D.new()
		doblez.polygon = PackedVector2Array([
			Vector2(mitad.x - 16, -mitad.y),
			Vector2(mitad.x, -mitad.y + 16),
			Vector2(mitad.x - 16, -mitad.y + 16),
		])
		doblez.color = color.darkened(0.18)
		nodo.add_child(doblez)
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = 0
	cuerpo.collision_mask = 0
	cuerpo.set_collision_layer_value(1, true)
	cuerpo.add_to_group("muros")
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = area.size
	colision.shape = forma
	cuerpo.add_child(colision)
	nodo.add_child(cuerpo)
	add_child(nodo)
	return nodo


func _estructura(c: int, f: int, ancho: int) -> void:
	var area := Rect2(c * TILE + 10, f * TILE + 10, TILE * ancho - 20, TILE - 20)
	_bloque(area, COLOR_ESTRUCTURA, 5, true)
	for i in ancho:
		_celdas_estructura.append(Vector2i(c + i, f))


func _cabe_estructura(c: int, f: int, ancho: int, puestas: Array[Vector2i]) -> bool:
	for i in ancho:
		var celda := Vector2i(c + i, f)
		if _reservada(celda.x, celda.y):
			return false
		if not _separada(celda, puestas):
			return false
	return true


func _separada(celda: Vector2i, otras: Array[Vector2i]) -> bool:
	for otra in otras:
		if absi(celda.x - otra.x) + absi(celda.y - otra.y) < 3:
			return false
	return true


func _celdas_libres() -> Array[Vector2i]:
	var libres: Array[Vector2i] = []
	for f in range(1, FILAS - 1):
		for c in range(1, COLUMNAS - 1):
			if _reservada(c, f) or Vector2i(c, f) in _celdas_estructura:
				continue
			libres.append(Vector2i(c, f))
	return libres


func _celda_lejana(libres: Array[Vector2i], ocupadas: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
	var candidatas: Array[Vector2i] = []
	for celda in libres:
		if _separada(celda, ocupadas):
			candidatas.append(celda)
	if candidatas.is_empty():
		candidatas = libres
	if candidatas.is_empty():
		return Vector2i(4, 4)
	return candidatas[rng.randi_range(0, candidatas.size() - 1)]


func _reservada(c: int, f: int) -> bool:
	if absi(c - 7) <= 1 and absi(f - 4) <= 1:
		return true
	if NORTE in conexiones and f <= 2 and absi(c - 7) <= 1:
		return true
	if SUR in conexiones and f >= FILAS - 3 and absi(c - 7) <= 1:
		return true
	if OESTE in conexiones and c <= 2 and absi(f - 4) <= 1:
		return true
	if ESTE in conexiones and c >= COLUMNAS - 3 and absi(f - 4) <= 1:
		return true
	return false


func _es_borde(c: int, f: int) -> bool:
	return c == 0 or f == 0 or c == COLUMNAS - 1 or f == FILAS - 1


func _tile_puerta(c: int, f: int) -> bool:
	if f == 0 and absi(c - 7) <= 1 and NORTE in conexiones:
		return true
	if f == FILAS - 1 and absi(c - 7) <= 1 and SUR in conexiones:
		return true
	if c == 0 and absi(f - 4) <= 1 and OESTE in conexiones:
		return true
	if c == COLUMNAS - 1 and absi(f - 4) <= 1 and ESTE in conexiones:
		return true
	return false


func _rect_puerta(direccion: Vector2i) -> Rect2:
	if direccion.y != 0:
		var ancho := float(TILE * 3)
		var columna := (ANCHO - ancho) * 0.5
		var fila := 0.0 if direccion.y < 0.0 else float(ALTO - TILE)
		return Rect2(columna, fila, ancho, TILE)
	var alto := float(TILE * 3)
	var columna_lateral := 0.0 if direccion.x < 0.0 else float(ANCHO - TILE)
	var fila_lateral := (ALTO - alto) * 0.5
	return Rect2(columna_lateral, fila_lateral, TILE, alto)


func _rect_salida(direccion: Vector2i) -> Rect2:
	var rect := _rect_puerta(direccion)
	if direccion.y < 0:
		rect.size.y += 28
	elif direccion.y > 0:
		rect.position.y -= 28
		rect.size.y += 28
	elif direccion.x < 0:
		rect.size.x += 28
	else:
		rect.position.x -= 28
		rect.size.x += 28
	return rect


func _dibujar_flecha(direccion: Vector2i) -> void:
	var rect := _rect_puerta(direccion)
	var centro := rect.position + rect.size * 0.5
	var adelante := Vector2(direccion)
	var lateral := Vector2(-direccion.y, direccion.x) * 16.0
	draw_colored_polygon(PackedVector2Array([
		centro + adelante * 16.0,
		centro - adelante * 8.0 + lateral,
		centro - adelante * 8.0 - lateral,
	]), COLOR_FLECHA)


func _dibujar_tutorial() -> void:
	var fuente := ThemeDB.fallback_font
	if fuente == null:
		return
	var lineas: PackedStringArray = [
		"WASD para caminar. Flechas para lanzar recortes.",
		"Vacía la sala para abrir las puertas.",
		"Este muñeco de papel se sustituye por Spine.",
	]
	var y := 128.0
	for linea in lineas:
		var ancho := fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(
			fuente,
			Vector2((ANCHO - ancho) * 0.5, y),
			linea,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			20,
			Color("6d4c32")
		)
		y += 30.0


func _crear_restos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord) + 91 + variacion * 100
	for _i in 6:
		var centro := Vector2(
			rng.randf_range(TILE * 1.6, ANCHO - TILE * 1.6),
			rng.randf_range(TILE * 1.6, ALTO - TILE * 1.6)
		)
		var tam := rng.randf_range(7.0, 15.0)
		var giro := rng.randf() * TAU
		var base := PackedVector2Array([
			Vector2(-tam, -tam * 0.4),
			Vector2(tam * 0.7, -tam * 0.5),
			Vector2(tam * 0.4, tam * 0.55),
			Vector2(-tam * 0.5, tam * 0.3),
		])
		var puntos := PackedVector2Array()
		for punto in base:
			puntos.append(centro + punto.rotated(giro))
		_restos.append(puntos)
