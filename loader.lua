--[[ ==========================================================================
     Tiendas Ara HUB  ·  cargador oficial  ·  v5.1.0
     Pega SOLO este archivo en el ejecutor. No el script completo.
     Repositorio: https://github.com/P2X4A/script-jailbreak
     ========================================================================== ]]

local SOURCES = {
    "https://raw.githubusercontent.com/P2X4A/script-jailbreak/main/TiendasAraScript.lua",
    "https://cdn.jsdelivr.net/gh/P2X4A/script-jailbreak@main/TiendasAraScript.lua",
}

if not loadstring then
    return warn("[Ara] Tu ejecutor no expone loadstring. Cambia de ejecutor.")
end

local function fetch(url)
    local ok, body = pcall(game.HttpGet, game, url, true)
    if ok and type(body) == "string" and #body > 200 then
        return body
    end
end

for _, url in ipairs(SOURCES) do
    local src = fetch(url)
    if src then
        local fn, err = loadstring(src)
        if fn then
            local ok, runErr = pcall(fn)
            if ok then return end
            return warn("[Ara] Error en ejecución: " .. tostring(runErr))
        end
        warn("[Ara] Error de compilación: " .. tostring(err))
    end
end

warn("[Ara] No se pudo cargar desde ninguna fuente. Revisa tu conexión o el estado del repo.")
