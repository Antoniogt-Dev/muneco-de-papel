extends Node2D
class_name PersonajeVisible
## Contrato del personaje visible.
##
## El resto del juego no sabe si el muñeco es papel recortado o un esqueleto
## de Spine. Solo llama a estas funciones. Un personaje nuevo de Spine debe
## extender esta clase (o repetir los mismos métodos) y llamarse MunecoPapel
## dentro de escenas/jugador.tscn.
##
## Animaciones:
##   idle   reposo
##   walk   caminar
##   shoot  disparar (se superpone al cuerpo, como una pista aparte en Spine)
##   hurt   golpe

const ANIM_IDLE := "idle"
const ANIM_WALK := "walk"
const ANIM_SHOOT := "shoot"
const ANIM_HURT := "hurt"


func reproducir(_nombre: String) -> void:
	pass


## x positivo mira a la derecha. x negativo, a la izquierda.
func mirar(_x: float) -> void:
	pass


## Dirección del mundo hacia la que apunta el brazo que lanza el recorte.
func apuntar(_direccion: Vector2) -> void:
	pass


func establecer_parpadeo(_activo: bool) -> void:
	pass


func caer() -> void:
	pass


## Vuelve al reposo después de una caída o al repetir el nivel.
func reiniciar() -> void:
	pass
