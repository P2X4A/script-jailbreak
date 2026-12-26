# script-jailbreak

> **Estado:** activo. Repositorio de scripts LUA para **Jailbreak** (Roblox).  
> **Script incluido:** `TiendasAraScript.lua` (v5.1.1) — hub con menú GUI, aimbot, ESP multirol, fly, noclip y persistencia en disco. Compatible con ejecutores Lua 5.4.

[![Lua](https://img.shields.io/badge/Lua-5.x-blue?logo=lua&logoColor=white)](https://www.lua.org/)
[![Roblox](https://img.shields.io/badge/Roblox-Jailbreak-red?logo=roblox&logoColor=white)](https://www.roblox.com/)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-v2.1-ff69b4.svg)](CODE_OF_CONDUCT.md)

## Acerca del proyecto

Repositorio dedicado a scripts LUA relacionados con **Jailbreak**. Punto de partida para el desarrollo, documentación y colaboración abierta bajo la licencia **GPL-3.0-or-later**.

El script principal (`TiendasAraScript.lua`) es un ejecutor LocalScript con una interfaz gráfica propia que permite activar/desactivar distintas funciones mediante binds de teclado y un menú desplegable.

## Características del script incluido

| Módulo | Descripción |
|--------|-------------|
| **Aimbot** | Apunta automáticamente al jugador más cercano dentro de un FOV circular. Soporta selección por equipo (Todos / Prisionero / Criminal / Policía) y suavizado de movimiento de cámara independiente de los FPS. |
| **ESP** | Resalta jugadores a través de paredes con `Highlight` y `BillboardGui`: nombre, distancia, barra de vida y máximo de distancia. Filtrado por roles (Prisionero, Criminal, Policía). |
| **Fly** | Vuela a pie y dentro de vehículos con física suave (WASD, Espacio sube, Ctrl/Shift baja). Corrige retroceso y evita quedarse atrapado. |
| **Noclip** | Desactiva colisiones del personaje local para atravesar paredes y objetos. |
| **GUI** | Menú propio con tema oscuro, pestañas animadas, toggles, sliders, binds rebindables, notificaciones, minimizar, cierre con Escape y controles táctiles para móvil. |
| **Persistencia** | Configuración guardada automáticamente en disco (`AraHub/config.json`) y restaurada al cargar. |

## Controles por defecto

| Acción | Tecla | Notas |
|--------|-------|-------|
| Mostrar / ocultar menú | `RightShift` | Abre/cierra el menú principal |
| Aimbot (alternar) | `Z` | Mantén clic derecho para apuntar |
| ESP (alternar) | `X` | Activa/desactiva resaltado de jugadores |
| Fly (alternar) | `V` | Vuela a pie o en vehículo |
| Noclip (alternar) | `N` | Atraviesa paredes (solo tu personaje) |
| Borrar un bind | Clic derecho sobre el bind | En el menú, sobre cualquier tecla asignada |

Todos los binds son rebindables desde el menú.

## Requisitos

- Un ejecutor de scripts compatible con Roblox (que soporte `getgenv`, `Drawing`, `gethui`, `sethiddenproperty`, etc.).
- El juego **Jailbreak** de Roblox.

## Uso

1. Abre el ejecutor de scripts.
2. Carga el archivo [`TiendasAraScript.lua`](TiendasAraScript.lua).
3. Ejecútalo mientras estés en una partida de Jailbreak.
4. Presiona `RightShift` para abrir el menú y activar las funciones deseadas.

```bash
# Clona el repositorio
git clone https://github.com/P2X4A/script-jailbreak.git
cd script-jailbreak

# Revisa el script
ls *.lua
```

## Estructura del repositorio

```
script-jailbreak/
├── .github/                # Plantillas de issues, PR, CODE_OF_CONDUCT, CONTRIBUTING, SECURITY
├── LICENSE                 # GPL-3.0-or-later
├── README.md               # Este archivo
├── .gitignore              # Ignorados de Git para proyectos LUA
├── AGENTS.md               # Reglas para agentes de IA
├── TiendasAraScript.lua    # Script principal (v5.1.1)
├── loader.lua              # Cargador para loadstring (Solara / Xeno)
├── version.json            # Metadata de versión para el cargador
├── src/                    # Scripts adicionales (por crear)
├── docs/                   # Documentación adicional (por crear)
└── tests/                  # Pruebas de los scripts (por crear)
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
