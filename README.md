# script-jailbreak

> **Estado:** activo. Repositorio de scripts LUA para **Jailbreak** (Roblox).  
> **Script incluido:** `TiendasAraScript.lua` (**v2.1.0**) — hub con menú GUI, aimbot, ESP multirol, fly y velocidad del jugador.  
> **Enlace RAW estable:** `https://raw.githubusercontent.com/P2X4A/script-jailbreak/main/TiendasAraScript.lua`

[![Lua](https://img.shields.io/badge/Lua-5.4-blue?logo=lua&logoColor=white)](https://www.lua.org/)
[![Roblox](https://img.shields.io/badge/Roblox-Jailbreak-red?logo=roblox&logoColor=white)](https://www.roblox.com/)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-v2.1-ff69b4.svg)](CODE_OF_CONDUCT.md)

## Acerca del proyecto

Repositorio dedicado a scripts LUA relacionados con **Jailbreak**. Punto de partida para el desarrollo, documentación y colaboración abierta bajo la licencia **GPL-3.0-or-later**.

El script principal (`TiendasAraScript.lua`) es un `LocalScript` con una interfaz gráfica propia, moderna y minimalista, que permite activar/desactivar distintas funciones mediante binds de teclado y un menú desplegable con toggles, sliders y binds rebindables.

## Historial de versiones

| Versión | Estado | Descripción |
|---------|--------|-------------|
| **v2.1.0** | **Actual** | Aimbot, ESP multirol, fly, **velocidad del jugador (WalkSpeed)**, UI minimalista con colores llamativos, checkboxes con colores de rol. |
| v2.0.0 | Estable | Aimbot, ESP multirol (Prisionero/Criminal/Policía), fly a pie y vehículo, GUI rojo/naranja, distancia ESP en metros. |
| v5.1.1 | Archivada | Compatibilidad ejecutores Lua 5.4 (eliminó sintaxis Luau), noclip, GUI pulida. |
| v5.1.0 | Archivada | Noclip, GUI pulida, aimbot con línea de visión, ESP por eventos, fly sin recrear constraints. |
| v5.0.0 | Archivada | Reescritura completa: aim por `BindToRenderStep`, suavizado normalizado, raycast de línea de visión. |
| v4.0.0 | Archivada | Aimbot, ESP multirol, fly. Versión funcional estable. |
| v2 | Archivada | Versión original: aimbot (clic derecho), ESP multirol, fly (pie/vehículo). |
| v1 | Archivada | Primera versión del hub. |

> **Nota:** El nombre del archivo (`TiendasAraScript.lua`) y el enlace RAW nunca cambian entre versiones, por lo que cualquier loadstring existente sigue funcionando automáticamente al actualizar.

## Características del script incluido

| Módulo | Descripción |
|--------|-------------|
| **Aimbot** | Apunta automáticamente al jugador más cercano dentro de un FOV circular. Prioriza cabeza. Soporta selección por equipo (Todos / Prisionero / Criminal / Policía) y suavizado de cámara independiente de los FPS. |
| **ESP** | Resalta jugadores a través de paredes con `Highlight`: nombre, distancia en metros, rol, barra de vida y tracers opcionales. Filtrado por roles con colores (Prisionero = naranja, Criminal = rojo, Policía = azul). |
| **Fly** | Vuela a pie y dentro de vehículos con física suave (WASD, Espacio sube, Ctrl/Shift baja). Sin retroceso, reenganche automático al entrar/salir de vehículos. |
| **Velocidad** | Cambia el `WalkSpeed` del jugador local (valor configurable de 16 a 200). Ideal para moverse más rápido a pie. |
| **GUI** | Menú propio minimalista con tema oscuro, colores llamativos (rosa neón, naranja vivo, verde neón, rojo vivo), toggles animados, sliders, binds rebindables, contadores de objetivos, minimizar y cierre. |
| **Compatibilidad** | Lua 5.4. Sintaxis estándar (sin `+=`, `math.clamp` ni `table.clear`). |

## Colores del ESP por rol

| Rol | Color | Uso |
|-----|-------|-----|
| Prisionero | Naranja (`#FF8C00`) | Resaltado y checkbox |
| Criminal | Rojo (`#FF283C`) | Resaltado y checkbox |
| Policía | Azul (`#3C8CFF`) | Resaltado y checkbox |

## Controles por defecto

| Acción | Tecla | Notas |
|--------|-------|-------|
| Mostrar / ocultar menú | `RightShift` | Abre/cierra el menú principal |
| Aimbot (alternar) | `Z` | Mantén clic derecho para apuntar |
| ESP (alternar) | `X` | Activa/desactiva resaltado de jugadores |
| Fly (alternar) | `V` | Vuela a pie o en vehículo |
| Velocidad (alternar) | `B` | Activa/desactiva WalkSpeed personalizada |
| Borrar un bind | Clic derecho sobre el bind | En el menú, sobre cualquier tecla asignada |

Todos los binds son rebindables desde el menú.

## Requisitos

- Un ejecutor de scripts compatible con Roblox (que soporte `getgenv`, `gethui`, `sethiddenproperty`, `loadstring`, etc.).
- El juego **Jailbreak** de Roblox.

## Uso

### Opción A: Loadstring (enlace RAW — recomendado)

En cualquier ejecutor (Xeno, Solara, etc.), pega:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/P2X4A/script-jailbreak/main/loader.lua", true))()
```

El loader intenta primero `raw.githubusercontent.com` (fresco, sin caché) y usa `cdn.jsdelivr.net` como respaldo.

### Opción B: Clonar el repositorio

```bash
# Clona el repositorio
git clone https://github.com/P2X4A/script-jailbreak.git
cd script-jailbreak

# Revisa el script
ls *.lua
```

Luego carga `TiendasAraScript.lua` en tu ejecutor.

## Estructura del repositorio

```
script-jailbreak/
├── .github/                # Plantillas de issues, PR, CODE_OF_CONDUCT, CONTRIBUTING, SECURITY
├── LICENSE                 # GPL-3.0-or-later
├── README.md               # Este archivo
├── .gitignore              # Ignorados de Git para proyectos LUA
├── AGENTS.md               # Reglas para agentes de IA
├── TiendasAraScript.lua    # Script principal (v2.1.0)
├── loader.lua              # Cargador para loadstring (Solara / Xeno)
└── version.json            # Metadata de versión para el cargador
```

## Flujo de trabajo con Git (rama protegida)

La rama `main` está **protegida**. Para subir cambios:

1. Crea una rama desde `main`: `git checkout -b feature/nombre`
2. Agrega/modifica archivos y commitea con [Conventional Commits](https://www.conventionalcommits.org/).
3. Sube la rama: `git push -u origin feature/nombre`
4. Abre un Pull Request hacia `main` y espera revisión antes de mergear.

> Solo el dueño del repositorio y los colaboradores agregados pueden modificar directamente el repositorio. Cualquier cambio en `main` debe pasar por un Pull Request aprobado.

## Contribuir

Las contribuciones son bienvenidas. Por favor lee [`CONTRIBUTING.md`](.github/CONTRIBUTING.md) para conocer el proceso de envío de pull requests y [`CODE_OF_CONDUCT.md`](.github/CODE_OF_CONDUCT.md) para nuestras normas de comunidad.

## Código de Conducta

Este proyecto adhiere al [Contributor Covenant Code of Conduct v2.1](CODE_OF_CONDUCT.md).

## Seguridad

Si descubres una vulnerabilidad de seguridad, por favor lee [`SECURITY.md`](.github/SECURITY.md) para saber cómo reportarla de forma responsable.

## Licencia

Este proyecto está bajo la licencia **GNU General Public License v3.0 o posterior**. Consulta el archivo [`LICENSE`](LICENSE) para más detalles.

## Advertencia importante

El uso de scripts que modifican el comportamiento de juegos en línea puede infringir los **Términos de Servicio de Roblox** y puede resultar en sanciones o baneos de cuenta. Úsalo bajo tu propia responsabilidad y solo en entornos donde tengas permiso para hacerlo. El autor del repositorio no se hace responsable del uso indebido de este script.

## Autores

- **P2X4A** - Trabajo inicial - [P2X4A](https://github.com/P2X4A)

---

Hecho con <3 para la comunidad de Jailbreak.
