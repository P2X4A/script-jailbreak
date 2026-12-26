# Reglas para agentes de IA (OpenCode)

Este archivo contiene las reglas y convenciones que deben seguir los agentes de IA que trabajen sobre este repositorio. Leer este archivo **antes** de hacer cualquier cambio.

## Alcance del proyecto

- `script-jailbreak` es un repositorio de scripts LUA para Jailbreak (Roblox).
- Lenguaje principal: **Lua 5.4** (compatible con Luau cuando aplique).
- Licencia: **GPL-3.0-or-later** (ver `LICENSE`).

## Convenciones de código

1. Usa **Lua 5.4** estándar. No inventes APIs de Roblox que no existan.
2. Nombres de variables y funciones en `camelCase`; archivos en `snake_case.lua`.
3. Comenta el propósito de cada función pública en español.
4. No subas secretos, tokens ni claves de API. Usa variables de entorno o archivos de configuración ignorados por Git.

## Flujo de trabajo con Git

1. Crea una rama desde `main`: `git checkout -b feature/descripcion-corta`.
2. Haz cambios pequeños y comitea con mensajes en español, estilo Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).
3. Abre un Pull Request hacia `main` y espera revisión antes de mergear.
4. Nunca hagas push directo a `main` (rama protegida).

## Seguridad

- Si encuentras una vulnerabilidad, no abras un issue público. Sigue lo indicado en `SECURITY.md`.
- Ejecuta `luac -p archivo.lua` para validar sintaxis antes de commitear.

## Verificación antes de marcar como completo

- [ ] Los archivos `.lua` pasan `luac -p` (verificación de sintaxis).
- [ ] Se añadió o actualizó `README.md` si el cambio afecta la documentación del usuario.
- [ ] Los commits siguen el estándar de mensajes convencionales.
- [ ] No se commitearon secretos ni archivos binarios grandes.
