# Muñeco de Papel

Juego 2D de salas, al estilo de un roguelike de una pantalla, pensado como base de un proyecto educativo. El combate, las puertas y los niveles ya funcionan. El personaje es un muñeco recortado: los alumnos lo animan en Spine y el juego reproduce esas animaciones.

Hecho con Godot 4.7, renderer GL Compatibility, ventana 1280×720.

## Cómo abrirlo

1. Instala [Godot 4.7](https://godotengine.org/download).
2. En Godot, pulsa Importar y elige `project.godot` de esta carpeta.
3. Pulsa F5. La escena principal es `res://escenas/juego.tscn`.

La primera vez Godot importa las texturas. La carpeta `.godot/` se genera en local y no forma parte del repositorio.

## Controles

| Tecla | Acción |
| --- | --- |
| W A S D | Caminar |
| Flechas | Lanzar recortes en ocho direcciones |
| Esc | Pausa. Otra vez, o Resume, vuelve al juego |
| R | Reinicia el nivel actual |

El menú principal tiene Play, Options y Exit. La pausa tiene Resume, Options y Exit to Main Menu. Options cambia entre ventana y pantalla completa.

## Cómo se juega

Hay 5 niveles. Cada nivel es un plano de salas unidas por puertas. El nivel 1 tiene 6 salas; el 2, 7; del 3 al 5, 8. La semilla del plano es fija (`20261204` más un salto por nivel), así que el mismo nivel siempre sale igual.

- Las puertas están cerradas mientras queden enemigos. Al vaciar la sala se abren.
- La sala de inicio del nivel 1 tiene un enemigo y el texto de ayuda. En los niveles siguientes, la de inicio tiene dos.
- La sala más alejada del inicio es la sala final. Limpiarla en los niveles 1 a 4 pasa al siguiente, conserva los corazones y cura uno si falta. En el nivel 5 termina la partida.
- Hay una sala con un corazón de papel. Recogerlo cura un corazón, hasta un máximo de 4. La partida empieza con 3.
- Tocar a un enemigo quita un corazón, empuja al muñeco y lo deja un segundo sin poder recibir otro golpe. A cero corazones el muñeco cae. R repite el nivel.

## El personaje y Spine

El juego no dibuja al jugador. El nodo `Jugador` se mueve y dispara. El dibujo es su hijo `MunecoPapel`, en `escenas/jugador.tscn`. Ese nodo hay que seguir llamándolo `MunecoPapel`.

`scripts/personaje_visible.gd` es el contrato. El resto del juego solo llama a estos métodos:

| Método | Qué debe hacer |
| --- | --- |
| `reproducir("idle")` | Reposo. Si ya está en reposo, no reinicia la animación. |
| `reproducir("walk")` | Caminar. Igual: no la reinicia en cada fotograma. |
| `reproducir("shoot")` | Disparo. Se superpone al reposo o al caminar, no los sustituye. |
| `reproducir("hurt")` | Golpe. |
| `mirar(x)` | `x` positivo mira a la derecha. `x` negativo, a la izquierda. |
| `apuntar(direccion)` | Dirección del mundo hacia la que sale el recorte. |
| `establecer_parpadeo(activo)` | Parpadeo mientras es invulnerable. |
| `caer()` | El muñeco se rompe. |
| `reiniciar()` | Vuelve al reposo al repetir el nivel. |

La implementación actual está en `scripts/muneco_papel.gd`. Lee el esqueleto exportado de Spine 4.3:

- `arte/spine/skeleton.json`
- `arte/spine/Player.atlas`
- `arte/spine/Player.png`

Es una sola malla con pesos. Mover un hueso deforma el papel. Los huesos del archivo son `root`, `Upper_Back`, `Neck`, `Head`, `Right_Arm`, `Left_Arm`, `Lower_Back`, `Hip`, `Right_Leg` y `Left_LEg` (la pierna izquierda está escrita así en el proyecto de Spine).

Si el JSON trae animaciones llamadas `idle`, `walk`, `shoot` o `hurt`, se reproducen. Hoy el archivo solo tiene `animation`, un giro pequeño de `Left_Arm`, y esa es la pose quieta. Mientras no exista `walk`, al caminar los brazos y las piernas se balancean con los huesos. En cuanto exportéis una animación `walk`, ese balanceo deja de usarse.

`arte/jugador.png` es un recorte anterior. El juego no lo usa.

### Volver a exportar desde Spine

El proyecto de Spine no se abre dentro de Godot. Tras guardar cambios en Spine, exportad JSON con atlas a `arte/spine/` y sustituid `skeleton.json`, `Player.atlas` y `Player.png`. Los ajustes de esa exportación están en `arte/spine/export-json.json`.

Desde la carpeta del juego, con Spine en el PATH o con la ruta completa de `Spine.com`:

```text
Spine.com -i "ruta\al\Player.spine" -o "arte\spine" -e "arte\spine\export-json.json"
```

Godot reimporta `Player.png` al detectar el archivo nuevo. Si el borde transparente se ve oscuro, en la importación de la textura dejad compresión sin pérdida, sin mipmaps y con «Corregir borde alfa».

## Carpetas

| Ruta | Contenido |
| --- | --- |
| `escenas/juego.tscn` | Escena principal |
| `escenas/jugador.tscn` | Cuerpo del jugador y el nodo `MunecoPapel` |
| `scripts/juego.gd` | Menú, pausa, victoria y derrota |
| `scripts/mazmorra.gd` | Plano de los 5 niveles y cambio de sala |
| `scripts/sala.gd` | Bloques, puertas, enemigos y corazón de una sala |
| `scripts/jugador.gd` | Movimiento, disparo y corazones |
| `scripts/personaje_visible.gd` | Contrato del muñeco |
| `scripts/muneco_papel.gd` | Malla del esqueleto de Spine |
| `scripts/enemigo.gd` | Enemigos de la sala |
| `scripts/proyectil.gd` | Recorte que lanza el jugador |
| `scripts/corazon_papel.gd` | Corazón que cura |
| `scripts/hud.gd` | Corazones, mapa y textos |
| `scripts/menus.gd` | Menú principal, pausa y opciones |
| `arte/spine/` | Exportación del esqueleto |

## Audio

El proyecto usa el controlador de audio `Dummy` porque en este equipo Windows no abre el dispositivo WASAPI y Godot llenaba la consola con ese fallo. El juego no tiene efectos de sonido. Para usar el audio del sistema, en Proyecto → Ajustes del proyecto → Audio → Driver, cambiad el controlador a Default.
