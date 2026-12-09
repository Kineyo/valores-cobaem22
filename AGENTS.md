# 🤖 AGENTS.md — Guía Técnica Maestra para Agentes de IA y Desarrolladores

> **Proyecto:** Campeones de los Valores  
> **Motor:** Godot Engine 4.7+ (Renderer: `gl_compatibility`)  
> **Ámbito:** Videojuego educativo 2D en perspectiva 3/4 (estilo RPG retro) y visor arquitectónico BIM/CAD 3D  
> **Plantel de Referencia:** CEMSaD 22 ENTHAVI — Colegio de Bachilleres del Estado de México (COBAEM)  
> **Escala Unificada:** $1\text{ metro lineal} = 40\text{ píxeles}$ ($1\text{ px} = 2.5\text{ cm}$, $1\text{ baldosa } 40\times 40\text{ px} = 1.00\text{ m}^2$)

---

## 🎯 1. Propósito de este Documento

Este archivo es la **fuente de verdad técnica** para agentes de inteligencia artificial y desarrolladores. Explica:
1. Cómo está estructurado y cómo opera el sistema de ejecución de **Campeones de los Valores**.
2. La responsabilidad exacta de cada archivo del repositorio.
3. El protocolo paso a paso para diagnosticar y reparar cualquier error o regresión.
4. Las invariantes de diseño que ningún agente debe romper bajo ninguna circunstancia.

---

## ⚙️ 2. Arquitectura del Sistema y Flujo de Ejecución

El proyecto está diseñado bajo una arquitectura modular desacoplada en Godot Engine 4 con tres capas principales:

```mermaid
flowchart TD
    subgraph Boot ["1. Arranque de Godot"]
        Proj["project.godot\n(main_scene = scenes/menu.tscn)"]
        AL1["Autoload: GameSettings\n(scripts/game_settings.gd)"]
        AL2["Autoload: SceneTransition\n(scripts/scene_transition.gd)"]
        AL3["Autoload: Fx\n(scripts/fx.gd)"]
    end

    subgraph MenuLayer ["2. Capa de Menú"]
        MenuScene["scenes/menu.tscn\n(scripts/menu.gd)"]
    end

    subgraph GameLoop ["3. Orquestador de Partida"]
        MainScene["scenes/main.tscn\n(scripts/main.gd)"]
        HUDScene["scenes/hud.tscn\n(scripts/hud.gd)"]
        LManager["LevelManager\n(scripts/level_manager.gd)"]
        LevelInst["scenes/level.tscn\n(scripts/level.gd)"]
    end

    subgraph WorldEntities ["4. Entidades del Escenario"]
        Hero["scenes/player.tscn\n(scripts/player.gd)"]
        Enemies["scenes/enemy.tscn\n(scripts/enemy.gd)"]
        Shot["scenes/projectile.tscn\n(scripts/projectile.gd)"]
        Finish["scenes/goal.tscn\n(scripts/goal.gd)"]
    end

    Proj --> AL1 & AL2 & AL3
    Proj --> MenuScene
    MenuScene -->|SceneTransition.change_scene| MainScene
    MainScene --> HUDScene
    MainScene --> LManager
    LManager -->|Instancia| LevelInst
    LevelInst --> Hero & Enemies & Finish
    Hero -->|Dispara| Shot
    Shot -->|Redime| Enemies
```

### 🔄 Ciclo de Vida de una Partida

1. **Inicialización de Autoloads:**
   - [`GameSettings`](scripts/game_settings.gd): Inicializa el reproductor `_music` con volumen persistente, carga la dificultad por defecto (`Difficulty.NORMAL`) y reproduce `music_menu.wav`.
   - [`SceneTransition`](scripts/scene_transition.gd): Instancia en `layer = 100` el lienzo con [`pixel_transition.gdshader`](shaders/pixel_transition.gdshader) para fundidos entre escenas.
   - [`Fx`](scripts/fx.gd): Registra el procesador de sacudida sísmica de cámara (`shake`), congelamiento de impacto (`hitstop`) y gestor de partículas (`burst`).

2. **Menú de Inicio (`scenes/menu.tscn`):**
   - El jugador selecciona dificultad (`Fácil`, `Normal`, `Difícil`) modificando `GameSettings.difficulty`.
   - Al pulsar Jugar, `SceneTransition.change_scene("res://scenes/main.tscn")` oculta la pantalla con rombos pixel-art y carga el controlador principal.

3. **Carga y Progresión Modular (`scenes/main.tscn`):**
   - `main.gd` invoca `LevelManager.get_all_levels()`.
   - `load_level(index)` libera el escenario previo con `queue_free()`, instancia `level.tscn` y le pasa la configuración del diccionario (dimensiones, texturas, colisiones, spawns y enemigos).
   - `hud.gd` actualiza corazones, título del edificio y configura la barra de progreso en base a la distancia vectorial real entre `player_spawn` y `goal_position`.

4. **Dinámica de Combate y Redención:**
   - El héroe se mueve libremente en 8 direcciones con ordenamiento `y_sort_enabled = true`.
   - Al pulsar o mantener <kbd>Espacio</kbd>, el jugador dispara un proyectil de virtud (`projectile.gd`).
   - Al impactar a un antivalor (`enemy.gd`), no hay destrucción violenta: el enemigo emite sonido dulce, lanza partículas resplandecientes, proclama su virtud flotante (*¡Amabilidad!*, *¡Respeto!*, *¡Empatía!*) y se oculta temporalmente para regenerarse pacíficamente tras `respawn_delay` hasta `max_respawns` veces por nivel (por defecto 2; `< 0` para ilimitado).
   - Al llegar a la meta (`goal.gd`), el héroe celebra, se emite fanfarria y se avanza al siguiente edificio del plantel CEMSaD 22.

---

## 📁 3. Catálogo Exhaustivo de Archivos y Responsabilidades

Si encuentras un error o necesitas implementar una función, consulta esta tabla para ubicar exactamente el archivo responsable:

| Archivo | Tipo / Lenguaje | Responsabilidad Principal | Métodos / Clases Clave |
| :--- | :--- | :--- | :--- |
| [`project.godot`](project.godot) | Configuración Godot | Configuración global: escena de inicio (`menu.tscn`), resolución 800×450, filtros pixel-snap y lista de Autoloads. | Secciones `[autoload]`, `[display]`, `[rendering]` |
| [`scripts/game_settings.gd`](scripts/game_settings.gd) | Autoload GDScript | Singleton de balance, música persistente, `settings.cfg` con esquema versionado y controlador centralizado de pausa (`PauseController`). | `PRESETS`, `get_param()`, `request_pause()`, `release_pause()`, `sanitize_best_records()` |
| [`scripts/scene_transition.gd`](scripts/scene_transition.gd) | Autoload GDScript | Transiciones visuales cinematográficas mediante shader para cambio de niveles o recarga sin pantallas negras. | `change_scene()`, `reload_scene()`, `_run()`, `_reveal()` |
| [`scripts/fx.gd`](scripts/fx.gd) | Autoload GDScript | Efectos de sensación táctil ("game feel"): temblor de cámara con snap al píxel, hitstop, textos flotantes y partículas. | `shake()`, `hitstop()`, `reset_time_scale()`, `floating_text()`, `burst()` |
| [`scripts/asset_loader.gd`](scripts/asset_loader.gd) | GDScript (`RefCounted`) | Cargador seguro de texturas con respaldo directo desde disco cuando aún no existe `.import`. | `load_texture()` |
| [`scripts/level_manager.gd`](scripts/level_manager.gd) | GDScript (`RefCounted`) | Catálogo oficial de los 6 escenarios a escala real del plantel CEMSaD 22 ENTHAVI. Detecta nuevos PNGs en `escenarios/`. | `get_default_levels()`, `get_all_levels()`, `_create_auto_level()` |
| [`scripts/level.gd`](scripts/level.gd) | GDScript (`Level`) | Controlador del escenario activo. Carga la textura, crea paredes limítrofes, cajas de colisión e instancia entidades. | `setup_level()`, `_build_boundary_walls()`, `_build_obstacles()` |
| [`scripts/player.gd`](scripts/player.gd) | GDScript (`Player`) | Héroe jugable en perspectiva 3/4. Movimiento 8D con inercia, balanceo de pasos, disparo continuo, Modo Enfoque (<kbd>Shift</kbd>, vel 52%), micro-hitbox central (5.5 px) y contador de rozaduras (Graze). | `perform_attack()`, `spawn_projectile()`, `take_damage()`, `get_core_position()`, `on_graze()`, `celebrate()` |
| [`scripts/boss.gd`](scripts/boss.gd) | GDScript (`Boss`) | Los 7 Jefes Finales con ataques difíciles (Apatyx), Danmaku Touhou en 4 Fases con Ruletas de Balas (Titanor, $\ge$ 3 min en Difícil), Maestro Desinterés, telegrafiado y redención pacífica. | `setup_boss_type()`, `hit_by_attack()`, `_trigger_spell_card_phase()`, `redeem()`, `BOSS_DATA`, `BOSS_DIFFICULTY_HP` |
| [`scripts/boss_data.gd`](scripts/boss_data.gd) | GDScript (`RefCounted`) | Catálogo de datos, estadísticas, diálogos y curvas de HP por dificultad de los 7 Jefes y alumnos rescatables. | `BOSS_DATA`, `BOSS_DIFFICULTY_HP`, `RESCUE_STUDENTS_DATA` |
| [`scripts/boss_renderer.gd`](scripts/boss_renderer.gd) | GDScript (`RefCounted`) | Renderizado procedural pixel-art, auras de fase Danmaku y telegrafiado en perspectiva 3/4 para jefes. | `draw_boss()` |
| [`scripts/boss_fake_clone.gd`](scripts/boss_fake_clone.gd) | GDScript (`CharacterBody2D`) | Clones ilusorios invocados por jefes avanzados durante mecánicas de distracción. | `setup_clone()`, `hit_by_attack()` |
| [`scripts/classroom_scene.gd`](scripts/classroom_scene.gd) | GDScript (`ClassroomScene`) | Controlador ejecutable independiente de salones de clase para pruebas unitarias y modo de salones. | `_ready()`, `classroom_index` |
| [`scripts/student.gd`](scripts/student.gd) | GDScript (`Student`) | Alumnos secundarios del CEMSaD 22 con uniformes COBAEM, estados SAD y HAPPY, sprites PNG directos y curación de esperanza. | `cheer_up()`, `cheer_up_area()`, `_setup_sprite()` |
| [`scripts/ally_brain.gd`](scripts/ally_brain.gd) | GDScript (`AllyBrain`) | Inteligencia artificial táctica de los alumnos empoderados (`HAPPY`) que escoltan y apoyan al jugador en combate. | `tick()`, `_find_target()` |
| [`scripts/story_data.gd`](scripts/story_data.gd) | GDScript (`StoryData`) | Base de datos narrativa del Modo Historia: Prólogo, 6 Actos, Epílogo, perfiles de alumnos y jefes. | `get_prologue()`, `get_epilogue()`, `get_scenario_cutscene()` |
| [`scripts/story_cutscene.gd`](scripts/story_cutscene.gd) | GDScript (`StoryCutscene`) | Controlador cinemático con máquina de texto, retratos pixel art PNG desde `assets/portraits/` y soporte multiplataforma. | `setup_cutscene()`, `_advance_dialogue()`, `_get_portrait_texture()` |
| [`scenes/salones/*.tscn`](scenes/salones/) | Escenas Godot | Las 6 escenas independientes de salones de clases interiores con alumnos acorralados y Maestro Desinterés. | Escenas `salon_1_laboratorio.tscn` a `salon_6_gimnasio.tscn` |
| [`scenes/story_cutscene.tscn`](scenes/story_cutscene.tscn) | Escena Godot | Escena UI de cinemáticas para el Modo Historia con overlay y caja de diálogo. | Nodos `Control`, `RichTextLabel`, `PortraitCanvas` |
| [`scripts/enemy.gd`](scripts/enemy.gd) | GDScript (`Enemy`) | Inteligencia artificial de los antivalores con alerta en enjambre (`alert_allies`), persecución por distancia al cuadrado y redención. | `_update_ai()`, `alert_allies()`, `hit_by_attack()`, `respawn()` |
| [`scripts/projectile.gd`](scripts/projectile.gd) | GDScript (`Projectile`) | Proyectil de virtudes con hitbox CircleShape2D de radio 8px inmune a bloqueos en paredes adyacentes. | `_physics_process()`, `_on_area_entered()`, `_on_body_entered()` |
| [`scripts/goal.gd`](scripts/goal.gd) | GDScript (`Goal`) | Portal / salida hacia la siguiente zona escolar. Dispara efectos de victoria y señal de avance. | `trigger()`, `_on_body_entered()` |
| [`scripts/main.gd`](scripts/main.gd) | GDScript | Controlador general de la campaña escolar. Orquesta las 12 fases (6 edificios + 6 salones interiores), duelos Undertale y cinemáticas. | `load_level()`, `_on_level_completed()`, `_on_player_died()` |
| [`scripts/menu.gd`](scripts/menu.gd) | GDScript | Controlador del menú inicial. Selección de dificultad, personaje, galería y fondo con scroll. | `_select_difficulty()`, `_refresh_difficulty()`, `_start_game()` |
| [`scripts/materials_gallery.gd`](scripts/materials_gallery.gd) | GDScript (`MaterialsGallery`) | Galería / Enciclopedia interactiva de materiales (personajes, jukebox, escenarios, enemigos, videos y minijuegos). | `get_all_categories()`, `_select_category()` |
| [`scripts/hud.gd`](scripts/hud.gd) | GDScript (`HUD`) | Interfaz gráfica de usuario. Renderizado de vidas (corazones), barra de avance métrico y modales interactivos. | `update_hearts()`, `update_progress()`, `set_paused()`, `show_victory()` |
| [`scripts/mobile_controls.gd`](scripts/mobile_controls.gd) | GDScript (`MobileControls`) | Controles táctiles dinámicos multitáctil (joystick 8D, botón de Virtud, botón `FOCUS` Danmaku y pausa flotante) con detección real en PC/Web/Móvil. | `is_touch_device()`, `_update_joystick()`, `deactivate()` |
| [`scenes/mobile_controls.tscn`](scenes/mobile_controls.tscn) | Escena Godot | Capa visual y táctil de controles móviles para celulares, tabletas y pantallas táctiles. | Nodo `Control` con dibujo vectorial |
| [`scripts/classroom_door.gd`](scripts/classroom_door.gd) | GDScript (`ClassroomDoor`) | Puerta interactiva de acceso a los 6 salones de clase desde los escenarios exteriores. | `update_state()`, `_on_body_entered()` |
| [`scripts/fog_overlay.gd`](scripts/fog_overlay.gd) | GDScript (`FogOverlay`) | Niebla volumétrica del Desinterés con luces dinámicas y oscurecimiento en fases de jefe. | `set_fog()`, `light_sources`, `desperation_darkness` |
| [`scripts/scenario_decor.gd`](scripts/scenario_decor.gd) | GDScript (`ScenarioDecor`) | Capa ambiental 3/4 compatible con `gl_compatibility` (brisa, haces de luz y destellos) sobre `Background`. | `setup_decor()`, `_rebuild_decor()`, `_align_above_background()` |
| [`scripts/loading_screen.gd`](scripts/loading_screen.gd) | GDScript (`LoadingScreen`) | Pantalla institucional de carga multiplataforma (PC, táctil y gamepad) con frases formativas y logos. | `_unhandled_input()`, `_update_prompt_text()`, `_adjust_layout_for_viewport()` |
| [`scripts/undertale_battle.gd`](scripts/undertale_battle.gd) / [`scenes/undertale_battle.tscn`](scenes/undertale_battle.tscn) | GDScript / Escena | Duelo especial estilo Undertale previo al clímax contra Titanor (y minijuego en Galería). | `should_trigger()`, `_complete_battle()` |
| [`scripts/classroom_minigame.gd`](scripts/classroom_minigame.gd) / [`scenes/classroom_minigame.tscn`](scenes/classroom_minigame.tscn) | GDScript / Escena | Los 6 minijuegos no violentos de salón estilo Undertale/Deltarune con Eco Escolar y Almas propias. | `setup_classroom()`, `get_classroom_config()` |
| [`scripts/interlude_minigame.gd`](scripts/interlude_minigame.gd) / [`scenes/interlude_minigame.tscn`](scenes/interlude_minigame.tscn) | GDScript / Escena | Los 3 minijuegos aleatorios entre edificios (*El Termo*, *Apuntes en el Viento* y *El Chat del Grupo*). | `setup_interlude()`, `should_trigger()` |
| [`scripts/undertale_climax.gd`](scripts/undertale_climax.gd) / [`scenes/undertale_climax.tscn`](scenes/undertale_climax.tscn) | GDScript / Escena | Secuencia clímax de los 8 corazones de valores cuando Titanor llega a 1 HP. | `get_hearts_data()`, `force_finish_for_test()` |
| [`scripts/final_ceremony.gd`](scripts/final_ceremony.gd) | GDScript (`FinalCeremony`) | Escena final en la cancha de básquetbol con discurso del Coordinador en podio, himno, entrega de medalla y cierre. | `_advance_speech()`, `_start_walking_phase()`, `_start_medal_phase()`, `_show_final_message_phase()` |
| [`scripts/credits_screen.gd`](scripts/credits_screen.gd) / [`scenes/credits_screen.tscn`](scenes/credits_screen.tscn) | GDScript / Escena | Pantalla cinematográfica de créditos 3:4 con reproducción de `.ogv` y roll en vivo de respaldo. | `set_fullscreen_mode()`, `start_live_roll_for_recording()` |
| [`scenes/final_ceremony.tscn`](scenes/final_ceremony.tscn) | Escena Godot | Escena empaquetada de la ceremonia de agradecimiento y reconocimiento final. | Nodo raíz `FinalCeremony` |
| [`scripts/certificate_generator.gd`](scripts/certificate_generator.gd) | GDScript (`CertificateGenerator`) | Generador puro en GDScript de certificados PDF 1.4 en Tamaño Carta (`612×792 pt`) y 5×7 (`360×504 pt`) con logos oficiales. | `generate_certificates()`, `resolve_initial_difficulty()` |
| [`scripts/ui_juice.gd`](scripts/ui_juice.gd) | GDScript (`UiJuice`) | Utilidad estática para dotar a los botones de microanimaciones elásticas (hover, focus, click) y SFX. | `attach_button()`, `_scale_to()` |
| [`shaders/pixel_transition.gdshader`](shaders/pixel_transition.gdshader) | GLSL Shader | Shader de cortinilla de rombos pixel-art con tamaño de celda ajustable y efecto reversible de barrido. | `fragment()`, parámetros `progress`, `reverse`, `pixel_size` |
| [`scenes/*.tscn`](scenes/) | Escenas Godot | Nodos empaquetados: jerarquía visual y de colisiones de `menu`, `main`, `level`, `player`, `enemy`, `goal`, `hud`. | Estructura de nodos del motor |
| [`escenarios/*.png`](escenarios/) | Texturas PNG | Los 6 mapas oficiales dibujados en pixel art a escala real ($1\text{ m} = 40\text{ px}$) del plantel CEMSaD 22. | Mapas de acceso, aulas, plaza cívica, cancha, etc. |
| [`escenarios/salones/*.png`](escenarios/salones/) | Texturas PNG | Los 6 mapas de salones interiores temáticos (800×480 px) del CEMSaD 22 ENTHAVI. | Laboratorio, Aula 1, Sala Cívica, Biblioteca, Cómputo y Gimnasio |
| [`assets/characters/Masculino/`](assets/characters/Masculino/) | Sprites PNG | Colección de aspectos y sprites del personaje masculino (portada frontal sobre fondo blanco puro y sprites de movimiento: idle, walk_right, walk_left, back, attack, hurt). | `portada.png`, `idle.png`, `walk_*.png`, `back.png`, `attack.png`, `hurt.png` |
| [`assets/characters/Femenino/`](assets/characters/Femenino/) | Sprites PNG | Colección de aspectos y sprites del personaje femenino (portada frontal sobre fondo blanco puro y capas/sprites de movimiento). | `portada.png`, `idle.png`, `atack.png`, `hurt.png`, `Capa *.png` |
| [`assets/characters/*/`](assets/characters/) | Sprites PNG | Sprites oficiales modificados de los estudiantes secundarios (`mateo_laboratorio`, `maria_cafeteria`, `valeria_plaza`, `fernanda_biblioteca`, `diego_computo`, `sofia_direccion`, `alejandro_cancha`), del jefe (`maestro_desinteres`, `maestro_desinteres_redeemed`) y del Coordinador (`coordinador/`). | `idle.png`, poses `normal_*` / `hablando_*` |
| [`assets/portraits/*.png`](assets/portraits/) | Retratos PNG | Retratos de primer plano 256×256 para cinemáticas del Modo Historia. | Retratos faciales de alumnos y maestro |
| [`tools/generate_music.py`](tools/generate_music.py) | Script Python (WAV) | Sintetizador procedural de música chiptune suave (`music_menu.wav` y `music_game.wav`) sin dependencias. | Generación matemática de ondas cuadradas/triangulares |
| [`tools/test_game.gd`](tools/test_game.gd) | Suite Headless GDScript | Test automatizado de integridad: valida carga de niveles, colisiones, spawns, texturas y metas libres de bloqueos. | `_init()`, aserciones de consistencia |
| [`assets/video/video_presentacion.html`](assets/video/video_presentacion.html) | Aplicación Web (Remotion Player) | Reproductor web interactivo del video generado a través del servidor MCP oficial. | Widget Remotion con controles de reproducción |
| [`assets/video/video_presentacion.mp4`](assets/video/video_presentacion.mp4) | Video H.264 / AAC | Archivo de video Full HD (1920×1080 @ 30 FPS, 20s) listo para reproducir localmente. | Video institucional del proyecto |
| [`assets/video_preview.png`](assets/video_preview.png) | Imagen PNG | Miniatura y banner interactivo del video de presentación con botón de reproducción. | Portada y enlace audiovisual en `README.md` |
| [`planos/plano_3d.html`](planos/plano_3d.html) | Aplicación WebGL (Three.js) | Maqueta 3D arquitectónica interactiva con 3 cámaras (RPG 3/4, peatonal, aérea), aristas vectoriales y cotas. | Renderizado BIM del plantel completo |
| [`planos/planos_interactivos.html`](planos/planos_interactivos.html) | Aplicación HTML5/Canvas/SVG | Sistema CAD 2D de alta precisión con cálculo de áreas en $\text{m}^2/\text{cm}^2$ y 52 fotos reales de campo. | Fichas de edificios del CEMSaD 22 |
| [`icon.jpeg`](icon.jpeg) | Imagen JPEG | Icono principal del proyecto configurado en `project.godot` y mostrado en la pantalla de título. | Recurso `res://icon.jpeg` |
| [`README.md`](README.md) | Documentación Markdown | Guía pública del proyecto: presentación, manual de juego, tabla de controles, escenarios y comandos. | Presentación general para usuarios |
| [`AGENTS.md`](AGENTS.md) | Especificación Técnica | Este documento: arquitectura interna, guía de reparación para agentes y reglas de código. | Guía para agentes de IA |

---

## 🛠️ 4. Guía de Diagnóstico y Reparación de Errores (Troubleshooting Matrix)

Si se produce un error o un fallo en los tests automatizados, sigue este protocolo específico:

### 🔴 Error 1: "Spawn del jugador o meta atrapados dentro de un obstáculo"
- **Síntoma:** El jugador no puede moverse al iniciar el nivel o la prueba `test_game.gd` falla con un mensaje como:  
  `Spawn del jugador (X, Y) está dentro del obstáculo Rect2(...) en Escenario N`.
- **Causa:** En [`scripts/level_manager.gd`](scripts/level_manager.gd), las coordenadas de `player_spawn` o `goal_position` coinciden con alguna de las cajas de colisión de `obstacles: [Rect2(...)]`.
- **Cómo reparar:**
  1. Abre [`scripts/level_manager.gd`](scripts/level_manager.gd) en el nivel correspondiente.
  2. Ajusta las coordenadas `Vector2(X, Y)` del spawn o de la meta para colocarlas en una zona despejada de pasillo o patio.
  3. Ejecuta `godot --headless -s tools/test_game.gd` para verificar que ninguna caja interfiera.

---

### 🔴 Error 2: "Los enemigos no persiguen al jugador o consumen demasiada CPU"
- **Síntoma:** Los antivalores se quedan quietos o causan tirones de rendimiento (*frame drops*).
- **Causa:** En [`scripts/enemy.gd`](scripts/enemy.gd), el cálculo de rango de visión está calculando raíces cuadradas continuas o `_detection_range_sq` no está inicializado.
- **Cómo reparar:**
  1. Verifica que en `setup_type()` se calcule `_detection_range_sq = detection_range * detection_range`.
  2. Verifica que en `_update_ai()` se compare `global_position.distance_squared_to(player.global_position) <= _detection_range_sq`.
  3. Asegúrate de que `player` esté asignado en `Level.setup_level()`.

---

### 🔴 Error 3: "Superposición visual errónea (el personaje se dibuja detrás del suelo o sobre techos)"
- **Síntoma:** Anomalías en el orden de profundidad visual al caminar cerca de muros, bancas u otros personajes.
- **Causa:** Algún nodo contenedor tiene desactivada la propiedad `y_sort_enabled`.
- **Cómo reparar:**
  1. Revisa [`scripts/level.gd`](scripts/level.gd): `entities.y_sort_enabled = true` y `enemies_container.y_sort_enabled = true`.
  2. Revisa [`scripts/player.gd`](scripts/player.gd), [`scripts/enemy.gd`](scripts/enemy.gd) y [`scripts/goal.gd`](scripts/goal.gd): todos deben ejecutar `y_sort_enabled = true` en su función `_ready()`.
  3. Comprueba que el punto de pivote (`offset` o posición de los pies) del sprite esté ubicado en la base del personaje (eje Y inferior).

---

### 🔴 Error 4: "La barra de progreso del HUD no avanza o salta erráticamente"
- **Síntoma:** El icono del corredor no se mueve o salta de golpe a 100%.
- **Causa:** En [`scripts/main.gd`](scripts/main.gd), el cálculo del progreso está basado únicamente en el eje horizontal `X` en lugar de la distancia euclidiana 2D real (los escenarios 1 a 6 tienen metas en direcciones norte, sur, este y oeste).
- **Cómo reparar:**
  1. En `load_level()`, verificar que `_cached_total_dist = maxf(1.0, p_spawn.distance_to(g_pos))`.
  2. En `_process()`, verificar que la distancia recorrida avance de forma monótona con:
     ```gdscript
     var remaining_dist := active_level.player.position.distance_to(_cached_goal_pos)
     var current_dist := clampf(_cached_total_dist - remaining_dist, 0.0, _cached_total_dist)
     _max_reached_dist = maxf(_max_reached_dist, current_dist)
     hud.update_progress(_max_reached_dist, _cached_total_dist)
     ```

---

### 🔴 Error 5: "La música se corta de golpe o suena distorsionada"
- **Síntoma:** Silencio al cambiar de nivel o ruidos secos en transiciones.
- **Causa:** El nodo de audio fue instanciado dentro de la escena del nivel en vez del singleton persistente [`GameSettings`](scripts/game_settings.gd).
- **Cómo reparar:**
  1. Toda reproducción musical debe realizarse a través de `GameSettings.play_game_music()` o `GameSettings.play_menu_music()`.
  2. Para pausar o reducir volumen en menús modales, usa `GameSettings.duck_music(true/false)`.
  3. Si los archivos WAV sufren cambios, regenera la banda sonora ejecutando:
     ```bash
     python3 tools/generate_music.py
     ```

---

### 🔴 Error 6: "Fallo al cargar escenarios generados externamente"
- **Síntoma:** El juego carga una pantalla gris con dimensiones por defecto (1200×800) en lugar del mapa.
- **Causa:** El archivo `.png` en `escenarios/` fue creado recientemente y Godot aún no genera su archivo `.import`, o la ruta está mal escrita.
- **Cómo reparar:**
  1. En [`scripts/level.gd`](scripts/level.gd), se incluye una vía de carga directa mediante `Image.load_from_file()` como respaldo de `ResourceLoader.load()`.
  2. Verifica que el archivo `.png` exista en `escenarios/` y ejecuta `godot --headless --import` para indexar y actualizar su archivo `.import`.
  3. Ejecuta los tests headless para validar carga y colisiones.

---

## 📐 5. Invariantes Técnicas y Reglas Obligatorias para Agentes

Al modificar código, crear niveles o refactorizar, **debes cumplir estrictamente estas 7 reglas**:

1. **Escala Arquitectónica Sagrada:**
   $$\mathbf{1\text{ metro} = 40\text{ píxeles}} \quad (\mathbf{1\text{ píxel} = 2.5\text{ cm}}, \quad \mathbf{1\text{ baldosa} = 1.00\text{ m}^2})$$
   Nunca cambies arbitrariamente las dimensiones de los escenarios ni el tamaño de colisiones sin mantener la escala de $40\text{ px/m}$.

2. **Perspectiva 3/4 sin Gravedad de Plataformas:**
   El movimiento del personaje se realiza sobre el plano bidimensional $(X, Y)$ donde el eje $Y$ representa profundidad espacial (norte/sur), no altura de salto. `default_gravity` debe permanecer en `0.0` en `project.godot`.

3. **Optimización de IA (Prohibido `sqrt` en Bucles de Física):**
   Cualquier comparación de proximidad o detección en `enemy.gd` debe utilizar `distance_squared_to()` contrastado con radios precalculados al cuadrado (`_detection_range_sq`). Nunca uses `distance_to()` en `_physics_process()`.

4. **Renderer GL Compatibility:**
   El motor está configurado exclusivamente en modo `gl_compatibility` para asegurar que funcione en computadoras de escuelas de escasos recursos y navegadores web. No utilices funciones que requieran Vulkan o Forward+.

5. **Filosofía de Redención Educativa (No Violencia):**
   Los enemigos nunca mueren, explotan de forma sangrienta ni son eliminados permanentemente. Siempre proclaman un valor formativo (*¡Amabilidad!*, *¡Respeto!*, *¡Empatía!*) y reaparecen pacíficamente tras un temporizador (`respawn_delay`) hasta `max_respawns` veces por nivel (por defecto `2`; `< 0` para ilimitado).

6. **Liberación de Memoria Garantizada:**
   Al cambiar de nivel en `main.gd`, todos los nodos del nivel anterior deben ser liberados con `queue_free()`. Nunca acumules escenas huérfanas en el árbol.

7. **Comentarios Limpios y Claros:**
   Conserva docstrings concisos (`##`) y comentarios directos que expliquen el *por qué* técnico de cada decisión, evitando textos confusos o redundantes.

---

## 🧪 6. Comandos de Verificación Rápida para Agentes

Antes de dar por concluida cualquier modificación en el repositorio, ejecuta esta secuencia de comprobación:

```bash
# 1. Validar y regenerar la banda sonora sin errores sintácticos
python3 tools/generate_music.py

# 2. Reimportar texturas/recursos y correr la suite de pruebas automatizadas en Godot
godot --headless --import
godot --headless -s tools/test_game.gd

# 3. Comprobar que no queden archivos temporales no deseados
git status --short
```

---

## 🔗 Documentos Relacionados

- [📚 Índice Central (index.md)](index.md)
- [🏠 README Principal](README.md)
- [🗺️ Escenarios a Escala Real (LEEME_ESCENARIOS.md)](escenarios/LEEME_ESCENARIOS.md)

---

*Documento mantenido para la interoperabilidad de agentes de inteligencia artificial y la comunidad educativa de CEMSaD 22 ENTHAVI.*
