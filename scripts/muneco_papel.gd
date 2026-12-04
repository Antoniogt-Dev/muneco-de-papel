extends PersonajeVisible
class_name MunecoPapel
## Esqueleto exportado de Player.spine (Spine 4.3).
##
## La figura es una malla con pesos. Al mover un hueso, el papel se deforma.
## Huesos del archivo:
##   root, Upper_Back, Neck, Head, Right_Arm, Left_Arm,
##   Lower_Back, Hip, Right_Leg, Left_LEg
##
## Si el archivo trae animaciones idle, walk, shoot o hurt, se reproducen.
## walk, si todavía no existe, balancea brazos y piernas hasta que la creéis.

const RUTA_JSON := "res://arte/spine/skeleton.json"
const RUTA_ATLAS := "res://arte/spine/Player.atlas"
const TEXTURA := preload("res://arte/spine/Player.png")
const ALTO := 102.0
const PIES := 46.0

var _cuerpo := ANIM_IDLE
var _accion := ""
var _accion_tiempo := 0.0
var _accion_reloj := 0.0
var _tiempo := 0.0
var _apuntado := Vector2.RIGHT
var _parpadeo := false
var _caido := false
var _caida := 0.0
var _retroceso := Vector2.ZERO

var _sombra: Node2D
var _figura: MeshInstance2D
var _malla: ArrayMesh

var _huesos: Array[Hueso] = []
var _por_nombre := {}
var _animaciones := {}
var _influencias: Array = []
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()
var _escala := 0.1
var _centro_x := 0.0
var _suelo_y := 0.0
var _region := {}


func _ready() -> void:
	_construir()


func reproducir(nombre: String) -> void:
	if nombre == ANIM_SHOOT or nombre == ANIM_HURT:
		_accion = nombre
		_accion_reloj = 0.0
		_accion_tiempo = 0.18
		if _animaciones.has(nombre):
			_accion_tiempo = maxf(float(_animaciones[nombre]["duracion"]), 0.05)
		if nombre == ANIM_SHOOT:
			var apuntado_local := _apuntado
			if scale.x < 0.0:
				apuntado_local.x = -apuntado_local.x
			_retroceso = -apuntado_local * 6.0
		return
	if nombre == _cuerpo:
		return
	_cuerpo = nombre


func mirar(x: float) -> void:
	if absf(x) < 0.15:
		return
	scale = Vector2(-1.0 if x < 0.0 else 1.0, 1.0)


func apuntar(direccion: Vector2) -> void:
	if direccion.length_squared() < 0.01:
		return
	_apuntado = direccion.normalized()


func establecer_parpadeo(activo: bool) -> void:
	_parpadeo = activo


func caer() -> void:
	_caido = true
	_caida = 0.0


func reiniciar() -> void:
	_caido = false
	_caida = 0.0
	_accion = ""
	_accion_tiempo = 0.0
	_accion_reloj = 0.0
	_cuerpo = ANIM_IDLE
	_retroceso = Vector2.ZERO
	scale = Vector2.ONE
	if _figura:
		_figura.rotation = 0.0
		_figura.position = Vector2.ZERO
		_figura.visible = true
		_figura.modulate = Color.WHITE
	_aplicar_pose()


func _process(delta: float) -> void:
	_tiempo += delta
	if _caido:
		_aplicar_caida(delta)
		return
	if _accion_tiempo > 0.0:
		_accion_reloj += delta
		_accion_tiempo = maxf(_accion_tiempo - delta, 0.0)
		if _accion_tiempo == 0.0:
			_accion = ""
	_retroceso = _retroceso.move_toward(Vector2.ZERO, delta * 55.0)
	_aplicar_pose()


func _construir() -> void:
	_sombra = _elipse(Vector2(22, 6), Color(0, 0, 0, 0.22))
	_sombra.name = "sombra"
	_sombra.position = Vector2(0, PIES)
	add_child(_sombra)

	_figura = MeshInstance2D.new()
	_figura.name = "figura"
	_figura.texture = TEXTURA
	_figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_figura)
	_malla = ArrayMesh.new()
	_figura.mesh = _malla

	var datos = _leer_json(RUTA_JSON)
	if datos == null:
		push_error("No se pudo leer el esqueleto de Spine.")
		return
	_region = _leer_atlas(RUTA_ATLAS)
	_cargar_huesos(datos)
	_cargar_animaciones(datos)
	_cargar_malla(datos)
	_calibrar()
	_aplicar_pose()


func _aplicar_pose() -> void:
	if _huesos.is_empty():
		return
	_reposo()
	var clip_cuerpo := ""
	if _animaciones.has(_cuerpo):
		clip_cuerpo = _cuerpo
	elif _cuerpo == ANIM_IDLE and _animaciones.has("animation"):
		clip_cuerpo = "animation"
	if clip_cuerpo != "":
		_aplicar_clip(clip_cuerpo, _tiempo, true)
	if _cuerpo == ANIM_WALK and not _animaciones.has(ANIM_WALK):
		var paso := sin(_tiempo * 9.0)
		_sumar_rot("Right_Leg", paso * 22.0)
		_sumar_rot("Left_LEg", -paso * 22.0)
		_sumar_rot("Left_Arm", paso * 16.0)
		_sumar_rot("Right_Arm", -paso * 16.0)
		_sumar_pos("root", 0.0, absf(paso) * 20.0)
	if _accion == ANIM_SHOOT and _animaciones.has(ANIM_SHOOT):
		_aplicar_clip(ANIM_SHOOT, _accion_reloj, false)
	if _accion == ANIM_HURT and _animaciones.has(ANIM_HURT):
		_aplicar_clip(ANIM_HURT, _accion_reloj, false)
	_mundos()
	_volcar_malla()

	var temblor := 0.0
	if _accion == ANIM_HURT:
		temblor = sin(_tiempo * 85.0) * 3.0
		_figura.modulate = Color(1.0, 0.55, 0.55)
	else:
		_figura.modulate = Color.WHITE
	_figura.rotation = 0.0
	_figura.position = Vector2(temblor, 0.0) + _retroceso
	var paso_sombra := sin(_tiempo * 9.0) if _cuerpo == ANIM_WALK else 0.0
	_sombra.scale = Vector2(1.0 + absf(paso_sombra) * 0.12, 1.0 - absf(paso_sombra) * 0.16)
	_figura.visible = not (_parpadeo and sin(_tiempo * 42.0) > 0.0)


func _aplicar_caida(delta: float) -> void:
	_caida = minf(_caida + delta * 3.2, 1.0)
	var t := _caida * _caida
	_figura.visible = true
	_figura.rotation_degrees = lerpf(0.0, 84.0, t)
	_figura.position = Vector2(lerpf(0.0, 12.0, t), lerpf(0.0, 14.0, t))
	_figura.modulate = Color(0.75, 0.82, 0.95)


func _cargar_huesos(datos: Dictionary) -> void:
	var lista: Array = datos.get("bones", [])
	for dato in lista:
		var hueso := Hueso.new()
		hueso.nombre = str(dato["name"])
		var padre := str(dato.get("parent", ""))
		hueso.padre = int(_por_nombre.get(padre, -1))
		hueso.reposo_x = float(dato.get("x", 0.0))
		hueso.reposo_y = float(dato.get("y", 0.0))
		hueso.reposo_rotacion = float(dato.get("rotation", 0.0))
		hueso.reposo_escala_x = float(dato.get("scaleX", 1.0))
		hueso.reposo_escala_y = float(dato.get("scaleY", 1.0))
		_por_nombre[hueso.nombre] = _huesos.size()
		_huesos.append(hueso)


func _cargar_animaciones(datos: Dictionary) -> void:
	var anims: Dictionary = datos.get("animations", {})
	for nombre in anims:
		var clip := {"duracion": 0.0, "huesos": {}}
		var huesos: Dictionary = anims[nombre].get("bones", {})
		for hueso_nombre in huesos:
			var info: Dictionary = huesos[hueso_nombre]
			var lineas := {}
			if info.has("rotate"):
				lineas["rotate"] = _claves_valor(info["rotate"], clip)
			if info.has("translate"):
				lineas["translate"] = _claves_par(info["translate"], clip)
			if info.has("scale"):
				lineas["scale"] = _claves_par(info["scale"], clip)
			clip["huesos"][str(hueso_nombre)] = lineas
		_animaciones[str(nombre)] = clip


func _cargar_malla(datos: Dictionary) -> void:
	for piel in datos.get("skins", []):
		if str(piel.get("name", "")) != "default":
			continue
		var adjuntos: Dictionary = piel.get("attachments", {})
		for ranura in adjuntos:
			for nombre in adjuntos[ranura]:
				var malla: Dictionary = adjuntos[ranura][nombre]
				if str(malla.get("type", "")) != "mesh":
					continue
				_leer_vertices(malla.get("vertices", []))
				_uvs = _uvs_de(malla.get("uvs", []))
				_indices = PackedInt32Array()
				for indice in malla.get("triangles", []):
					_indices.append(int(indice))
				return


func _leer_vertices(crudos: Array) -> void:
	var i := 0
	while i < crudos.size():
		var cantidad := int(crudos[i])
		i += 1
		var influencias: Array = []
		for _k in cantidad:
			influencias.append({
				"hueso": int(crudos[i]),
				"x": float(crudos[i + 1]),
				"y": float(crudos[i + 2]),
				"peso": float(crudos[i + 3]),
			})
			i += 4
		_influencias.append(influencias)


func _uvs_de(crudos: Array) -> PackedVector2Array:
	var salida := PackedVector2Array()
	var ancho := float(_region.get("pagina_ancho", 1.0))
	var alto := float(_region.get("pagina_alto", 1.0))
	var origen_ancho := float(_region.get("origen_ancho", 1.0))
	var origen_alto := float(_region.get("origen_alto", 1.0))
	var recorte_x := float(_region.get("x", 0.0))
	var recorte_y := float(_region.get("y", 0.0))
	var recorte_alto := float(_region.get("alto", origen_alto))
	var margen_x := float(_region.get("margen_x", 0.0))
	var margen_abajo := float(_region.get("margen_y", 0.0))
	var margen_arriba := origen_alto - margen_abajo - recorte_alto
	for i in range(0, crudos.size(), 2):
		var sx := float(crudos[i]) * origen_ancho
		var sy := float(crudos[i + 1]) * origen_alto
		var ax := recorte_x + (sx - margen_x)
		var ay := recorte_y + (sy - margen_arriba)
		salida.append(Vector2(ax / ancho, ay / alto))
	return salida


func _calibrar() -> void:
	_reposo()
	_mundos()
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for influencias in _influencias:
		var punto := _vertice_spine(influencias)
		min_x = minf(min_x, punto.x)
		max_x = maxf(max_x, punto.x)
		min_y = minf(min_y, punto.y)
		max_y = maxf(max_y, punto.y)
	var alto := maxf(max_y - min_y, 1.0)
	_escala = ALTO / alto
	_centro_x = (min_x + max_x) * 0.5
	_suelo_y = min_y


func _reposo() -> void:
	for hueso in _huesos:
		hueso.x = hueso.reposo_x
		hueso.y = hueso.reposo_y
		hueso.rotacion = hueso.reposo_rotacion
		hueso.escala_x = hueso.reposo_escala_x
		hueso.escala_y = hueso.reposo_escala_y


func _aplicar_clip(nombre: String, tiempo: float, en_bucle: bool) -> void:
	var clip: Dictionary = _animaciones[nombre]
	var duracion := float(clip["duracion"])
	var t := tiempo
	if en_bucle and duracion > 0.0:
		t = fmod(tiempo, duracion)
	elif duracion > 0.0:
		t = clampf(tiempo, 0.0, duracion)
	for hueso_nombre in clip["huesos"]:
		var indice := int(_por_nombre.get(hueso_nombre, -1))
		if indice < 0:
			continue
		var hueso := _huesos[indice]
		var lineas: Dictionary = clip["huesos"][hueso_nombre]
		if lineas.has("rotate"):
			hueso.rotacion = hueso.reposo_rotacion + _interpolar(lineas["rotate"], t)
		if lineas.has("translate"):
			var desplazamiento := _interpolar_par(lineas["translate"], t)
			hueso.x = hueso.reposo_x + desplazamiento.x
			hueso.y = hueso.reposo_y + desplazamiento.y
		if lineas.has("scale"):
			var escala := _interpolar_par(lineas["scale"], t)
			hueso.escala_x = hueso.reposo_escala_x * escala.x
			hueso.escala_y = hueso.reposo_escala_y * escala.y


func _mundos() -> void:
	for hueso in _huesos:
		var radianes := deg_to_rad(hueso.rotacion)
		var coseno := cos(radianes)
		var seno := sin(radianes)
		var la := coseno * hueso.escala_x
		var lb := -seno * hueso.escala_y
		var lc := seno * hueso.escala_x
		var ld := coseno * hueso.escala_y
		if hueso.padre < 0:
			hueso.a = la
			hueso.b = lb
			hueso.c = lc
			hueso.d = ld
			hueso.mundo_x = hueso.x
			hueso.mundo_y = hueso.y
		else:
			var padre := _huesos[hueso.padre]
			hueso.mundo_x = padre.a * hueso.x + padre.b * hueso.y + padre.mundo_x
			hueso.mundo_y = padre.c * hueso.x + padre.d * hueso.y + padre.mundo_y
			hueso.a = padre.a * la + padre.b * lc
			hueso.b = padre.a * lb + padre.b * ld
			hueso.c = padre.c * la + padre.d * lc
			hueso.d = padre.c * lb + padre.d * ld


func _vertice_spine(influencias: Array) -> Vector2:
	var x := 0.0
	var y := 0.0
	for dato in influencias:
		var hueso: Hueso = _huesos[int(dato["hueso"])]
		var local_x := float(dato["x"])
		var local_y := float(dato["y"])
		var peso := float(dato["peso"])
		x += (local_x * hueso.a + local_y * hueso.b + hueso.mundo_x) * peso
		y += (local_x * hueso.c + local_y * hueso.d + hueso.mundo_y) * peso
	return Vector2(x, y)


func _a_juego(punto: Vector2) -> Vector2:
	return Vector2(
		(punto.x - _centro_x) * _escala,
		-(punto.y - _suelo_y) * _escala + PIES
	)


func _volcar_malla() -> void:
	var puntos := PackedVector2Array()
	puntos.resize(_influencias.size())
	for i in _influencias.size():
		puntos[i] = _a_juego(_vertice_spine(_influencias[i]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = puntos
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	_malla.clear_surfaces()
	_malla.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		arrays,
		[],
		{},
		Mesh.ARRAY_FLAG_USE_2D_VERTICES
	)


func _sumar_rot(nombre: String, grados: float) -> void:
	var indice := int(_por_nombre.get(nombre, -1))
	if indice < 0:
		return
	_huesos[indice].rotacion += grados


func _sumar_pos(nombre: String, x: float, y: float) -> void:
	var indice := int(_por_nombre.get(nombre, -1))
	if indice < 0:
		return
	_huesos[indice].x += x
	_huesos[indice].y += y


func _claves_valor(lista: Array, clip: Dictionary) -> Array:
	var salida: Array = []
	for item in lista:
		var tiempo := float(item.get("time", 0.0))
		clip["duracion"] = maxf(float(clip["duracion"]), tiempo)
		salida.append({
			"t": tiempo,
			"x": float(item.get("value", 0.0)),
			"y": 0.0,
			"escalon": item.get("curve", "") == "stepped",
		})
	return salida


func _claves_par(lista: Array, clip: Dictionary) -> Array:
	var salida: Array = []
	for item in lista:
		var tiempo := float(item.get("time", 0.0))
		clip["duracion"] = maxf(float(clip["duracion"]), tiempo)
		salida.append({
			"t": tiempo,
			"x": float(item.get("x", 0.0)),
			"y": float(item.get("y", 0.0)),
			"escalon": item.get("curve", "") == "stepped",
		})
	return salida


func _interpolar(claves: Array, tiempo: float) -> float:
	return _interpolar_par(claves, tiempo).x


func _interpolar_par(claves: Array, tiempo: float) -> Vector2:
	if claves.is_empty():
		return Vector2.ZERO
	if claves.size() == 1 or tiempo <= float(claves[0]["t"]):
		return Vector2(float(claves[0]["x"]), float(claves[0]["y"]))
	for i in claves.size() - 1:
		var anterior: Dictionary = claves[i]
		var siguiente: Dictionary = claves[i + 1]
		if tiempo > float(siguiente["t"]):
			continue
		if bool(anterior["escalon"]) or is_equal_approx(float(siguiente["t"]), float(anterior["t"])):
			return Vector2(float(anterior["x"]), float(anterior["y"]))
		var avance := (tiempo - float(anterior["t"])) / (float(siguiente["t"]) - float(anterior["t"]))
		return Vector2(
			lerpf(float(anterior["x"]), float(siguiente["x"]), avance),
			lerpf(float(anterior["y"]), float(siguiente["y"]), avance)
		)
	var ultima: Dictionary = claves[-1]
	return Vector2(float(ultima["x"]), float(ultima["y"]))


func _leer_json(ruta: String) -> Variant:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		return null
	return JSON.parse_string(archivo.get_as_text())


func _leer_atlas(ruta: String) -> Dictionary:
	var region := {
		"x": 0.0, "y": 0.0, "ancho": 1.0, "alto": 1.0,
		"margen_x": 0.0, "margen_y": 0.0,
		"origen_ancho": 1.0, "origen_alto": 1.0,
		"pagina_ancho": 1.0, "pagina_alto": 1.0,
	}
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		return region
	while not archivo.eof_reached():
		var linea := archivo.get_line().strip_edges()
		if linea.begins_with("size:"):
			var numeros := _numeros(linea.substr(5))
			if numeros.size() >= 2:
				region["pagina_ancho"] = numeros[0]
				region["pagina_alto"] = numeros[1]
		elif linea.begins_with("bounds:"):
			var numeros := _numeros(linea.substr(7))
			if numeros.size() >= 4:
				region["x"] = numeros[0]
				region["y"] = numeros[1]
				region["ancho"] = numeros[2]
				region["alto"] = numeros[3]
		elif linea.begins_with("offsets:"):
			var numeros := _numeros(linea.substr(8))
			if numeros.size() >= 4:
				region["margen_x"] = numeros[0]
				region["margen_y"] = numeros[1]
				region["origen_ancho"] = numeros[2]
				region["origen_alto"] = numeros[3]
	return region


func _numeros(texto: String) -> Array:
	var salida: Array = []
	for parte in texto.split(","):
		var limpio := parte.strip_edges()
		if limpio.is_valid_float():
			salida.append(float(limpio))
	return salida


func _elipse(radio: Vector2, color: Color) -> Polygon2D:
	var puntos := PackedVector2Array()
	for i in 16:
		var angulo := TAU * float(i) / 16.0
		puntos.append(Vector2(cos(angulo) * radio.x, sin(angulo) * radio.y))
	var relleno := Polygon2D.new()
	relleno.polygon = puntos
	relleno.color = color
	return relleno


class Hueso:
	var nombre := ""
	var padre := -1
	var x := 0.0
	var y := 0.0
	var rotacion := 0.0
	var escala_x := 1.0
	var escala_y := 1.0
	var reposo_x := 0.0
	var reposo_y := 0.0
	var reposo_rotacion := 0.0
	var reposo_escala_x := 1.0
	var reposo_escala_y := 1.0
	var a := 1.0
	var b := 0.0
	var c := 0.0
	var d := 1.0
	var mundo_x := 0.0
	var mundo_y := 0.0
