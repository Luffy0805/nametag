-- Mod: toggle_nametag
-- Commande: /nametag [on|off|toggle]
-- - Cache/affiche le pseudo au-dessus du joueur (nametag).
-- - Persiste le choix par joueur.
-- - Option: re-application périodique (toggle_nametag.force = true dans minetest.conf)

local storage = minetest.get_mod_storage()
local state = {}

local function trim(s) return (s and s:match("^%s*(.-)%s*$")) or "" end

local function get_state(name)
    if state[name] ~= nil then return state[name] end
    local v = storage:get_string("v:" .. name)
    if v == "0" then state[name] = false
    elseif v == "1" then state[name] = true
    else state[name] = true -- visible par défaut
    end
    return state[name]
end

local function set_state(name, visible)
    state[name] = visible
    storage:set_string("v:" .. name, visible and "1" or "0")
end

local function apply_nametag(player, visible)
    local name = player:get_player_name()
    if visible then
        -- Afficher pseudo + réapparaître sur la minimap
        player:set_nametag_attributes({
            text  = name,
            color = {a=255, r=255, g=255, b=255}
        })
        player:set_properties({
            nametag       = name,
            nametag_color = {a=255, r=255, g=255, b=255},
            show_on_minimap = true
        })
    else
        -- Cacher pseudo + disparaître de la minimap
        player:set_nametag_attributes({
            text  = " ",
            color = {a=0, r=255, g=255, b=255}
        })
        player:set_properties({
            nametag       = " ",
            nametag_color = {a=0, r=255, g=255, b=255},
            show_on_minimap = false
        })
    end
end


minetest.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    local visible = get_state(name)
    -- Appliquer après le spawn pour passer après d'autres mods
    minetest.after(0, function()
        if player and player:is_player() then
            apply_nametag(player, visible)
        end
    end)
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    state[name] = nil
end)

minetest.register_chatcommand("nametag", {
    params = "[on|off|toggle]",
    description = "Affiche/Cache ton pseudo au-dessus du joueur",
    func = function(name, param)
        local player = minetest.get_player_by_name(name)
        if not player then
            return false, "Joueur introuvable."
        end

        param = trim((param or "")):lower()
        local desired

        if param == "" or param == "toggle" then
            desired = not get_state(name)
        elseif param == "on" then
            desired = true
        elseif param == "off" then
            desired = false
        else
            return false, "Usage: /nametag [on|off|toggle]"
        end

        set_state(name, desired)
        apply_nametag(player, desired)
        return true, desired and "Pseudo AFFICHÉ." or "Pseudo CACHÉ."
    end
})

-- Commande admin pour régler le nametag d'un autre joueur
minetest.register_chatcommand("nametag_set", {
    params = "<player> <on|off>",
    description = "Admin: règle le nametag d'un joueur cible",
    privs = { server = true },
    func = function(executor, param)
        local target, mode = param:match("^(%S+)%s+(%S+)$")
        if not target or not mode then
            return false, "Usage: /nametag_set <player> <on|off>"
        end
        local player = minetest.get_player_by_name(target)
        if not player then
            return false, "Le joueur '"..target.."' n'est pas en ligne."
        end
        local visible = (mode:lower() == "on")
        set_state(target, visible)
        apply_nametag(player, visible)
        return true, "Nametag de "..target.." -> "..(visible and "ON" or "OFF").."."
    end
})

-- (Optionnel) Réappliquer périodiquement si un autre mod écrase le réglage
local force = minetest.settings:get_bool("toggle_nametag.force", false)
if force then
    local t = 0
    minetest.register_globalstep(function(dtime)
        t = t + dtime
        if t < 2 then return end
        t = 0
        for _, player in ipairs(minetest.get_connected_players()) do
            local name = player:get_player_name()
            apply_nametag(player, get_state(name))
        end
    end)
end
