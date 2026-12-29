-- Équipements Héritage : détection (personnage et compte), prix, livraison et commandes.
local ADDON, ns = ...
local L, C = ns.L, ns.C

ns.JETON_BAZAR, ns.JETON_PRESTIGE, ns.RUNE = 975001, 90004, 375250
local NON_LIVRABLE = 0x4 -- Enum.VanityFlags.CannotBeDelivered

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff35d0a5[" .. L("PREFIX") .. "]|r " .. C(msg))
end
local Print = ns.Print

local db, charKey

------------------------------------------------------------------------
-- CoA Translate ne doit pas retraduire nos fenêtres.
------------------------------------------------------------------------
local function ProtegerDeCoAFR()
    local fr = _G.CoAFR
    if type(fr) ~= "table" or type(fr.SorteDeCadre) ~= "function" or fr.heritageCoA then return end
    fr.heritageCoA = true
    local original = fr.SorteDeCadre
    fr.SorteDeCadre = function(cadre, ...)
        local nom = cadre and cadre.GetName and cadre:GetName()
        if type(nom) == "string" and nom:find("^HeritageCoA") then return "exclu" end
        return original(cadre, ...)
    end
end
ProtegerDeCoAFR()

------------------------------------------------------------------------
-- Collection du compte
------------------------------------------------------------------------
local function Api(nom)
    local api = _G.C_VanityCollection
    local f = type(api) == "table" and api[nom]
    return type(f) == "function" and f or nil
end

-- true / false, ou nil si le client ne répond pas.
local function InCollection(o)
    local f = Api("IsCollectionItemOwned")
    if not f then return nil end
    local ok, owned = pcall(f, o.id)
    if not ok then return nil end
    return owned and true or false
end

local function Fiche(o)
    local f = Api("GetItem")
    if not f then return nil end
    local ok, fiche = pcall(f, o.id)
    return ok and type(fiche) == "table" and fiche or nil
end

function ns.Nom(o)
    local noms = ns.NOMS[ns.Lang()]
    return noms and noms[o.nom] or o.nom
end

function ns.NomCoffre(id)
    local coffre = ns.COFFRES[id]
    local noms = ns.NOMS[ns.Lang()]
    return noms and noms[coffre[1]] or coffre[1]
end

-- Prix en jetons du bazar : celui annoncé par le serveur s'il existe, sinon celui de la liste.
-- Second retour : vrai si l'objet s'achète aussi dans la collection cosmétique.
function ns.Jetons(o)
    local fiche = Fiche(o)
    local prix = fiche and tonumber(fiche.btCost)
    if prix and prix > 0 then return prix, true end
    return o.jetons, false
end

-- Le coffre le moins cher qui contient l'objet : id, prix.
function ns.Coffre(o)
    local choix
    for _, id in ipairs(o.caches or {}) do
        if not choix or ns.COFFRES[id][2] < ns.COFFRES[choix][2] then choix = id end
    end
    if choix then return choix, ns.COFFRES[choix][2] end
end

function ns.Nombre(n)
    local s = tostring(math.floor(n or 0))
    local sep = ns.Lang() == "en" and "," or ns.Lang() == "fr" and " " or ns.Lang() == "ru" and " " or "."
    local k
    repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1" .. sep .. "%2") until k == 0
    return s
end

------------------------------------------------------------------------
-- Analyse
------------------------------------------------------------------------
local compte = {}        -- objets présents dans la collection
local signale = false

function ns.Scan(verbose)
    if not db then return end
    local miens = {}
    for _, o in ipairs(ns.OBJETS) do
        local n = GetItemCount(o.id, true) or 0 -- équipement, sacs et banque
        if n > 0 then miens[o.id] = n end
        compte[o.id] = InCollection(o) or nil
    end
    db.chars[charKey].objets = miens
    if not Api("IsCollectionItemOwned") and not signale then
        signale = true
        Print(L("NO_API"))
    end
    if verbose then
        local perso, total1, total = ns.Counts()
        Print(string.format(L("SCANNED"), perso, total1, total))
    end
    if ns.Refresh then ns.Refresh() end
end

-- Autres personnages de ce royaume qui ont l'objet (les héritages sont liés au royaume).
function ns.OwnedBy(o)
    local list = {}
    local royaume = GetRealmName()
    for key, c in pairs(db.chars) do
        if key ~= charKey and c.realm == royaume and c.objets and c.objets[o.id] then
            list[#list + 1] = c.name or key
        end
    end
    table.sort(list)
    return list
end

-- "char" (sur le personnage), "account" (livrable depuis la collection),
-- "other" (vu sur un autre personnage mais absent de la collection) ou nil.
function ns.State(o)
    if not db then return nil end
    local n = db.chars[charKey].objets[o.id]
    if n then return "char", n end
    if compte[o.id] then return "account" end
    if ns.OwnedBy(o)[1] then return "other" end
    return nil
end

function ns.Usable(o)
    if not o.fac then return true end
    local f = UnitFactionGroup("player")
    return (f == "Alliance" and "a" or f == "Horde" and "h" or o.fac) == o.fac
end

function ns.Livrable(o)
    if not compte[o.id] or not Api("RequestDelivery") then return false end
    local fiche = Fiche(o)
    local flags = fiche and tonumber(fiche.flags) or 0
    return bit.band(flags, NON_LIVRABLE) == 0
end

-- Personnage, compte (personnage compris), total ; sans les objets qui ne sont plus vendus.
function ns.Counts()
    local perso, enTout, total = 0, 0, 0
    for _, o in ipairs(ns.OBJETS) do
        if not o.nonvendu and ns.Usable(o) then
            total = total + 1
            local s = ns.State(o)
            if s == "char" then perso = perso + 1 end
            if s then enTout = enTout + 1 end
        end
    end
    return perso, enTout, total
end

------------------------------------------------------------------------
-- Livraison
------------------------------------------------------------------------
function ns.PlacesLibres()
    local libres = 0
    for sac = 0, 4 do
        local n, famille = GetContainerNumFreeSlots(sac)
        if not famille or famille == 0 then libres = libres + (n or 0) end
    end
    return libres
end

local dernier = {} -- évite qu'un double clic livre deux exemplaires

function ns.Deliver(o)
    if dernier[o.id] and GetTime() - dernier[o.id] < 2 then return end
    if ns.PlacesLibres() == 0 then Print(L("BAGS_FULL")); return end
    if ns.Livrable(o) and pcall(Api("RequestDelivery"), o.id) then
        dernier[o.id] = GetTime()
        Print(string.format(L("DELIVERING"), ns.Nom(o)))
        return true
    end
    Print(L("DELIVER_FAIL"))
end

-- Livraison en série : un objet à la fois, pour ne pas noyer le serveur.
local file = {}
local serie = CreateFrame("Frame")
serie:Hide()
serie:SetScript("OnUpdate", function(self, elapsed)
    self.attente = (self.attente or 0) - elapsed
    if self.attente > 0 then return end
    self.attente = 0.7
    local o = table.remove(file, 1)
    if not o then self:Hide(); return end
    if ns.PlacesLibres() == 0 then
        file = {}
        self:Hide()
        Print(L("BAGS_FULL"))
        return
    end
    if ns.State(o) == "account" then ns.Deliver(o) end
end)

function ns.DeliverAll(liste)
    file = {}
    for _, o in ipairs(liste) do file[#file + 1] = o end
    serie.attente = 0
    serie:Show()
end

------------------------------------------------------------------------
-- Événements
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local pending = 0
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        HeritageCoADB = HeritageCoADB or {}
        db = HeritageCoADB
        ns.db = db
        db.chars = db.chars or {}
        local name, realm = UnitName("player"), GetRealmName()
        charKey = realm .. " - " .. name
        db.chars[charKey] = db.chars[charKey] or {}
        local c = db.chars[charKey]
        c.name, c.realm = name, realm
        c.objets = c.objets or {}
        ProtegerDeCoAFR()
        if ns.OnLogin then ns.OnLogin() end
        for _, e in ipairs({ "BAG_UPDATE", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "UNIT_INVENTORY_CHANGED" }) do
            pcall(self.RegisterEvent, self, e)
        end
        pending = 3 -- la collection arrive un peu après la connexion
    else
        pending = 0.5 -- les BAG_UPDATE arrivent en rafale : on regroupe
    end
end)
ev:SetScript("OnUpdate", function(self, elapsed)
    if pending > 0 then
        pending = pending - elapsed
        if pending <= 0 then ns.Scan() end
    end
end)

------------------------------------------------------------------------
-- Commandes
------------------------------------------------------------------------
SLASH_HERITAGECOA1, SLASH_HERITAGECOA2 = "/heritage", "/heirloom"
SlashCmdList.HERITAGECOA = function(msg)
    local cmd, arg = (msg or ""):match("^(%S*)%s*(.-)$")
    cmd = strlower(cmd or "")
    if cmd == "" then
        ns.Toggle()
    elseif cmd == "info" then
        ns.Scan()
        Print(string.format(L("SUMMARY2"), ns.Counts()))
    elseif cmd == "scan" then
        ns.Scan(true)
    elseif cmd == "lang" or cmd == "langue" or cmd == "language" then
        local auto = strlower(arg or "") == "auto"
        local lang = ns.CodeLangue(arg)
        if auto or lang then
            db.lang = not auto and lang or nil
            Print(L("LANG_SET"))
            ns.Refresh()
        else
            local codes = {}
            for _, l in ipairs(ns.LANGUES) do codes[#codes + 1] = l[1] end
            codes[#codes + 1] = "auto"
            Print(string.format(L("LANG_USAGE"), table.concat(codes, " / ")))
        end
    elseif cmd == "minimap" then
        db.minimapHidden = not db.minimapHidden
        ns.ApplyMinimap()
        Print(db.minimapHidden and L("MM_HIDDEN") or L("MM_SHOWN"))
    elseif cmd == "debug" then
        Print("IsCollectionItemOwned=" .. tostring(Api("IsCollectionItemOwned") ~= nil)
            .. " GetItem=" .. tostring(Api("GetItem") ~= nil)
            .. " RequestDelivery=" .. tostring(Api("RequestDelivery") ~= nil))
        for _, o in ipairs(ns.OBJETS) do
            local n, coll, fiche = GetItemCount(o.id, true) or 0, InCollection(o), Fiche(o)
            if n > 0 or coll then
                Print(string.format("%d %s : sacs %d, collection %s, prix %s, flags %s", o.id, o.nom, n,
                    tostring(coll), tostring(fiche and fiche.btCost), tostring(fiche and fiche.flags)))
            end
        end
    else
        for _, line in ipairs(L("HELP")) do Print(line) end
    end
end
