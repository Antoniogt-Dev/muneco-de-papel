extends Node2D
class_name Mazmorra
## Genera un plano de salas conectadas y enseña una cada vez.
## El plano es dato (coordenadas y puertas). La sala lo convierte en bloques.

const SEMILLA := 20261204
const NIVELES := 5
const DIRECCIONES: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0),
]

const ESCENA_JUGADOR := preload("res://escenas/jugador.tscn")

var datos: Dictionary = {}
var despejadas: Array[Vector2i] = []
var corazones_cogidos: Array[Vector2i] = []
var coord_actual := Vector2i.ZERO
var coord_jefe := Vector2i.ZERO
var nivel := 1
var jugador: Jugador
var sala_actual: Sala

var _en_transicion := false

signal victoria
signal aviso(texto: String)
signal nivel_superado(numero: int)


func _ready() -> void:
	_generar()
	jugador = ESCENA_JUGADOR.instantiate()
	_mostrar(Vector2i.ZERO, Vector2i.ZERO)


func nombre_sala() -> String:
	if coord_actual == Vector2i.ZERO:
		return "Inicio"
	if datos.get(coord_actual, {}).get("es_jefe", false):
		return "Sala final"
	return "Sala %d, %d" % [coord_actual.x, coord_actual.y]


func texto_estado() -> String:
	if sala_actual == null:
		return ""
	if coord_actual in despejadas:
		return "Despejada"
	return "Enemigos: %d" % sala_actual.enemigos_vivos


func _generar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMILLA + (nivel - 1) * 131
	var lista: Array[Vector2i] = [Vector2i.ZERO]
	var intentos := 0
	var objetivo := 6 + mini(nivel - 1, 2)
	while lista.size() < objetivo and intentos < 120:
		intentos += 1
		var base: Vector2i = lista[rng.randi_range(0, lista.size() - 1)]
		var paso: Vector2i = DIRECCIONES[rng.randi_range(0, DIRECCIONES.size() - 1)]
		var siguiente := base + paso
		if siguiente in lista:
			continue
		if absi(siguiente.x) > 3 or absi(siguiente.y) > 3:
			continue
		lista.append(siguiente)
	if lista.size() < 5:
		lista = [
			Vector2i.ZERO,
			Vector2i(1, 0),
			Vector2i(2, 0),
			Vector2i(2, 1),
			Vector2i(1, 1),
			Vector2i(0, 1),
			Vector2i(-1, 0),
		]
	coord_jefe = _mas_lejana(lista)
	if coord_jefe == Vector2i.ZERO and lista.size() > 1:
		coord_jefe = lista[lista.size() - 1]
	var corazon_en := _sala_del_corazon(lista)
	for celda in lista:
		datos[celda] = {
			"coord": celda,
			"conexiones": [],
			"es_jefe": celda == coord_jefe,
			"corazon": celda == corazon_en,
			"enemigos": _tipos_de(celda),
		}
	for celda in lista:
		var puertas: Array[Vector2i] = []
		for paso in DIRECCIONES:
			if datos.has(celda + paso):
				puertas.append(paso)
		datos[celda]["conexiones"] = puertas


func _mostrar(coord: Vector2i, viaje: Vector2i) -> void:
	if sala_actual:
		if jugador.get_parent() == sala_actual:
			sala_actual.remove_child(jugador)
		var vieja := sala_actual
		sala_actual = null
		vieja.queue_free()
	coord_actual = coord
	var sala := Sala.new()
	sala.info = datos[coord]
	sala.ya_limpia = coord in despejadas
	sala.mostrar_tutorial = nivel == 1 and coord == Vector2i.ZERO
	sala.variacion = nivel
	sala.corazon_disponible = bool(datos[coord]["corazon"]) and coord not in corazones_cogidos
	var vista := get_viewport_rect().size
	if vista.x < 200.0:
		vista = Vector2(1280, 720)
	sala.position = Sala.origen_en(vista)
	sala.jugador_sale.connect(_al_querer_salir)
	sala.sala_despejada.connect(_al_despejar)
	sala.corazon_recogido.connect(_al_recoger_corazon)
	add_child(sala)
	sala_actual = sala
	if jugador.get_parent():
		jugador.get_parent().remove_child(jugador)
	sala.add_child(jugador)
	jugador.position = sala.punto_entrada(viaje)
	jugador.preparar_entrada()
	_en_transicion = false


func _al_querer_salir(direccion: Vector2i) -> void:
	if _en_transicion or jugador == null or not jugador.vivo:
		return
	var destino := coord_actual + direccion
	if not datos.has(destino):
		return
	_en_transicion = true
	call_deferred("_mostrar", destino, direccion)


func _al_despejar() -> void:
	var primera := coord_actual not in despejadas
	if primera:
		despejadas.append(coord_actual)
	if not primera:
		return
	if datos[coord_actual]["es_jefe"]:
		if nivel >= NIVELES:
			victoria.emit()
		else:
			call_deferred("_pasar_de_nivel")
	else:
		aviso.emit("Las puertas se han abierto")


func siguiente_nivel() -> void:
	nivel = mini(nivel + 1, NIVELES)
	_regenerar(false)


func reiniciar_nivel() -> void:
	_regenerar(true)


func _pasar_de_nivel() -> void:
	siguiente_nivel()
	if jugador and jugador.puede_curarse():
		jugador.curar(1)
	nivel_superado.emit(nivel)
	aviso.emit("Nivel %d" % nivel)


func _regenerar(revivir_jugador: bool) -> void:
	despejadas.clear()
	corazones_cogidos.clear()
	datos.clear()
	_en_transicion = false
	_generar()
	if revivir_jugador and jugador:
		jugador.revivir()
	if sala_actual:
		if jugador and jugador.get_parent() == sala_actual:
			sala_actual.remove_child(jugador)
		var vieja := sala_actual
		sala_actual = null
		vieja.queue_free()
	_mostrar(Vector2i.ZERO, Vector2i.ZERO)


func _al_recoger_corazon() -> void:
	if coord_actual not in corazones_cogidos:
		corazones_cogidos.append(coord_actual)


func _mas_lejana(lista: Array[Vector2i]) -> Vector2i:
	var mejor := lista[0]
	var distancia := -1
	for celda in lista:
		var actual := absi(celda.x) + absi(celda.y)
		if actual > distancia:
			distancia = actual
			mejor = celda
	return mejor


func _sala_del_corazon(lista: Array[Vector2i]) -> Vector2i:
	var elegida := Vector2i(999, 999)
	for celda in lista:
		if celda == Vector2i.ZERO or celda == coord_jefe:
			continue
		if elegida == Vector2i(999, 999):
			elegida = celda
		if absi(celda.x) + absi(celda.y) == 1:
			return celda
	if elegida == Vector2i(999, 999):
		return Vector2i(999, 999)
	return elegida


func _tipos_de(celda: Vector2i) -> Array:
	var extra := nivel - 1
	if celda == coord_jefe:
		var jefe: Array = ["jefe"]
		for _i in 2 + mini(extra, 2):
			jefe.append("trozo")
		return jefe
	if celda == Vector2i.ZERO:
		if nivel == 1:
			return ["trozo"]
		return ["trozo", "trozo"]
	var cantidad := clampi(absi(celda.x) + absi(celda.y) + extra, 1, 4)
	var tipos := []
	for _i in cantidad:
		tipos.append("trozo")
	return tipos
