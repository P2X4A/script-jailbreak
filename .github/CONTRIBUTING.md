# Guía de contribución

Gracias por tu interés en contribuir a **script-jailbreak**. Este documento describe cómo reportar errores, proponer mejoras y enviar pull requests.

## Cómo contribuir

1. **Fork** el repositorio y clona tu fork.
2. Crea una rama desde `main` con un nombre descriptivo:
   ```bash
   git checkout -b feature/descripcion-corta
   ```
3. Realiza tus cambios en archivos pequeños y comitea con mensajes claros en español usando [Conventional Commits](https://www.conventionalcommits.org/):
   - `feat:` para nuevas funcionalidades.
   - `fix:` para correcciones de errores.
   - `docs:` para cambios en la documentación.
   - `chore:` para tareas de mantenimiento.
4. Valida la sintaxis de los scripts LUA antes de commitear:
   ```bash
   luac -p tu_script.lua
   ```
5. Sube tu rama y abre un **Pull Request** hacia `main`.
6. Describe en el PR qué cambiaste, por qué y cómo se puede probar.

## Estándares de código

- Lenguaje: Lua 5.4.
- Nombres de variables y funciones en `camelCase`; archivos en `snake_case.lua`.
- Comenta el propósito de cada función pública en español.
- No subas secretos, tokens ni claves de API.

## Código de Conducta

Este proyecto adhiere al [Contributor Covenant Code of Conduct v2.1](CODE_OF_CONDUCT.md). Al participar, esperamos que cumplas con estos estándares.

## Licencia

Al contribuir, aceptas que tus contribuciones se licencien bajo la misma licencia del proyecto: **GPL-3.0-or-later** (ver `LICENSE`).

## Contacto

Para dudas, abre un issue en este repositorio o contacta al mantenedor: [P2X4A](https://github.com/P2X4A).
