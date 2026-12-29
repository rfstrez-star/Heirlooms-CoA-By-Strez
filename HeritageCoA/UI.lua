-- Fenêtre et bouton de la minimap, avec l'habillage commun « by Strez ».
local ADDON, ns = ...
local L, C = ns.L, ns.C
local S = StrezStyle
local DOSSIER = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local ICONE = DOSSIER .. "heritage"
local BLANC = "Interface\\Buttons\\WHITE8X8"
local ROW_H, HEADER_H = 20, 34
local DEFAULT_W, DEFAULT_H = 440, 540
local HAUT, BAS = 146, 44 -- zone de liste : marge en haut et en bas

local ETAT = {
    char    = { "ON_CHAR", "33ff33" },
    account = { "ON_ACCOUNT", "ffd100" },
    other   = { "ON_OTHER", "ff9933" },
}
local EMPLACEMENTS = { "tete", "cou", "epaules", "dos", "torse", "poignets", "mains", "taille", "jambes", "pieds",
                       "doigt", "bijou", "main1", "main2", "offhand", "distance", "relique" }
local ARMURES = { "tissu", "cuir", "mailles", "plaques" }

local filtre, filtreEmp, filtreArm = "all", nil, nil

------------------------------------------------------------------------
-- Polices : celles du jeu, sauf en russe sur un client sans cyrillique.
------------------------------------------------------------------------
local CYRILLIQUE = DOSSIER .. "DejaVuSansCondensed.ttf"
local polices = {}
for _, nom in ipairs({ "GameFontNormal", "GameFontNormalLarge", "GameFontHighlight", "GameFontHighlightSmall",
                       "GameTooltipHeaderText", "GameTooltipText" }) do
    local police = CreateFont("HeritageCoA" .. nom)
    police:SetFontObject(_G[nom])
    polices[nom] = police
end
-- Toujours en cyrillique : « Русский » doit rester lisible dans le menu des langues.
local policeLangues = CreateFont("HeritageCoAPoliceLangues")
policeLangues:SetFontObject(GameFontHighlightSmall)
policeLangues:SetFont(CYRILLIQUE, 11, "")

local function AppliquerPolices()
    local russe = ns.Lang() == "ru" and GetLocale() ~= "ruRU"
    for nom, police in pairs(polices) do
        local fichier, taille, options = _G[nom]:GetFont()
        police:SetFont(russe and CYRILLIQUE or fichier, taille, options)
    end
end
AppliquerPolices()

-- Infobulle à nous, pour nos propres textes (CoA Translate traduit celles du jeu).
local tip = CreateFrame("GameTooltip", "HeritageCoATooltip", UIParent, "GameTooltipTemplate")
local function ShowTip()
    S.Fond(tip, 0.95) -- à chaque fois : le jeu remet ses couleurs quand l'infobulle se ferme
    for i = 1, tip:NumLines() do
        local police = i == 1 and polices.GameTooltipHeaderText or polices.GameTooltipText
        for _, cote in ipairs({ "Left", "Right" }) do
            local texte = _G["HeritageCoATooltipText" .. cote .. i]
            if texte then texte:SetFontObject(police) end
        end
    end
    tip:Show()
end

local function Aide(bouton, cle)
    bouton:HookScript("OnEnter", function(self)
        tip:SetOwner(self, "ANCHOR_TOPRIGHT")
        tip:AddLine(C(L(cle)), nil, nil, nil, true)
        ShowTip()
    end)
    bouton:HookScript("OnLeave", function() tip:Hide() end)
end

------------------------------------------------------------------------
-- Fenêtre
------------------------------------------------------------------------
local win = CreateFrame("Frame", "HeritageCoAFrame", UIParent)
win:SetWidth(DEFAULT_W); win:SetHeight(DEFAULT_H)
win:SetPoint("CENTER")
win:SetFrameStrata("DIALOG") -- au-dessus des barres d'action
S.Fond(win)
S.Entete(win, HEADER_H)
win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
win:RegisterForDrag("LeftButton")
local function SauverPosition()
    local p, _, rp, x, y = win:GetPoint()
    ns.db.pos = { p, rp, x, y }
end
win:SetScript("OnDragStart", function(self) self:StartMoving() end)
win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SauverPosition() end)
win:Hide()
tinsert(UISpecialFrames, "HeritageCoAFrame") -- Échap ferme la fenêtre

local logo = win:CreateTexture(nil, "ARTWORK")
logo:SetTexture(ICONE)
logo:SetWidth(HEADER_H - 6); logo:SetHeight(HEADER_H - 6)
logo:SetPoint("TOPLEFT", 8, -4)

local title = win:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontNormalLarge")
title:SetPoint("TOPLEFT", 44, -10)
title:SetTextColor(1, 1, 1)

local croix = CreateFrame("Button", "HeritageCoACroix", win, "UIPanelCloseButton")
S.Croix(croix)
croix:SetPoint("TOPRIGHT", -6, -6)
croix:SetScript("OnClick", function() win:Hide() end)

local summary = win:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontHighlight")
summary:SetPoint("TOPLEFT", 14, -46)

local function MakeButton(width)
    local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    b:SetWidth(width); b:SetHeight(22)
    b:SetNormalFontObject(polices.GameFontNormal)
    b:SetHighlightFontObject(polices.GameFontHighlight)
    S.Bouton(b)
    return b
end

-- Texte long pour le bouton : police plus petite.
local function Libelle(b, texte)
    b:SetNormalFontObject(polices.GameFontNormal)
    b:SetHighlightFontObject(polices.GameFontHighlight)
    b:SetText(texte)
    if b:GetTextWidth() > b:GetWidth() - 12 then
        b:SetNormalFontObject(polices.GameFontHighlightSmall)
        b:SetHighlightFontObject(polices.GameFontHighlightSmall)
    end
end

-- Filtres
local filterButtons = {}
for i, def in ipairs({ { "all", "ALL" }, { "char", "F_CHAR" }, { "account", "F_ACCOUNT" }, { "missing", "F_MISSING" } }) do
    local b = MakeButton(100)
    b:SetPoint("TOPLEFT", 12 + (i - 1) * 104, -66)
    b:SetScript("OnClick", function() filtre = def[1]; ns.Refresh() end)
    b.key = def[2]
    filterButtons[def[1]] = b
end
local empBtn = MakeButton(204)
empBtn:SetPoint("TOPLEFT", 12, -92)
local armBtn = MakeButton(204)
armBtn:SetPoint("TOPLEFT", 220, -92)

local solde = win:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontHighlightSmall")
solde:SetPoint("TOPLEFT", 14, -122)

local sep = win:CreateTexture(nil, "ARTWORK")
sep:SetTexture(BLANC)
sep:SetVertexColor(S.trait[1], S.trait[2], S.trait[3], 1)
sep:SetPoint("TOPLEFT", 10, -HAUT + 4); sep:SetPoint("TOPRIGHT", -10, -HAUT + 4)
sep:SetHeight(1)

------------------------------------------------------------------------
-- Liste avec défilement : molette ou barre à droite
------------------------------------------------------------------------
local scroll = CreateFrame("ScrollFrame", "HeritageCoAScroll", win)
scroll:SetPoint("TOPLEFT", 10, -HAUT)
scroll:SetPoint("BOTTOMRIGHT", -24, BAS)
local content = CreateFrame("Frame", nil, scroll)
content:SetWidth(DEFAULT_W - 34); content:SetHeight(ROW_H)
scroll:SetScrollChild(content)

local bar = CreateFrame("Slider", "HeritageCoAScrollBar", win)
bar:SetOrientation("VERTICAL")
bar:SetWidth(8)
bar:SetPoint("TOPRIGHT", -10, -HAUT)
bar:SetPoint("BOTTOMRIGHT", -10, BAS)
local barBg = bar:CreateTexture(nil, "BACKGROUND")
barBg:SetTexture(BLANC)
barBg:SetVertexColor(S.ardoise[1], S.ardoise[2], S.ardoise[3], 1)
barBg:SetAllPoints()
local thumb = bar:CreateTexture(nil, "OVERLAY")
thumb:SetTexture(BLANC)
thumb:SetVertexColor(S.jade[1], S.jade[2], S.jade[3], 0.9)
thumb:SetWidth(8); thumb:SetHeight(40)
bar:SetThumbTexture(thumb)
bar:SetMinMaxValues(0, 0)
bar:SetValueStep(1)
bar:SetValue(0)
bar:SetScript("OnValueChanged", function(self, value) scroll:SetVerticalScroll(value) end)

local function UpdateScrollBar()
    local maxScroll = math.max(0, content:GetHeight() - scroll:GetHeight())
    bar:SetMinMaxValues(0, maxScroll)
    local h = bar:GetHeight()
    if h and h > 0 and content:GetHeight() > 0 then
        thumb:SetHeight(math.max(20, h * math.min(1, scroll:GetHeight() / content:GetHeight())))
    end
    if bar:GetValue() > maxScroll then bar:SetValue(maxScroll) end
    if maxScroll > 0 then bar:Show() else bar:Hide(); bar:SetValue(0); scroll:SetVerticalScroll(0) end
end

scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", function(self, delta)
    bar:SetValue(bar:GetValue() - delta * ROW_H * 3)
end)
scroll:SetScript("OnSizeChanged", function(self, w)
    if w and w > 0 then content:SetWidth(w) end
    UpdateScrollBar()
end)

-- Poignée en bas à droite (clic droit = taille par défaut)
win:SetResizable(true)
local MIN_H, MARGE = 260, 20
win:SetMinResize(DEFAULT_W, MIN_H)

-- La fenêtre ne dépasse jamais l'écran, sinon sa poignée devient inaccessible.
local function TailleMax()
    return math.max(DEFAULT_W, math.min(900, UIParent:GetWidth() - MARGE)), math.max(MIN_H, UIParent:GetHeight() - MARGE)
end

local function BornerTaille()
    local maxW, maxH = TailleMax()
    win:SetMaxResize(maxW, maxH)
    local w, h = win:GetWidth(), win:GetHeight()
    if w > maxW or h > maxH then
        win:SetWidth(math.min(w, maxW)); win:SetHeight(math.min(h, maxH))
        if ns.db.size then ns.db.size = { win:GetWidth(), win:GetHeight() } end
    end
    -- un bord hors de l'écran : on recentre
    local haut, bas = win:GetTop(), win:GetBottom()
    if haut and bas and (bas < 0 or haut > UIParent:GetHeight()) then
        win:ClearAllPoints()
        win:SetPoint("CENTER")
        ns.db.pos = nil
    end
end
local grip = CreateFrame("Button", "HeritageCoAGrip", win)
grip:SetWidth(16); grip:SetHeight(16)
grip:SetPoint("BOTTOMRIGHT", -3, 3)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then BornerTaille(); win:StartSizing("BOTTOMRIGHT") end
end)
grip:SetScript("OnMouseUp", function(self, button)
    win:StopMovingOrSizing()
    if button == "RightButton" then
        win:SetWidth(DEFAULT_W); win:SetHeight(DEFAULT_H)
        ns.db.size = nil
    else
        ns.db.size = { win:GetWidth(), win:GetHeight() }
    end
    SauverPosition()
    BornerTaille()
    UpdateScrollBar()
end)
Aide(grip, "TIP_RESIZE")

------------------------------------------------------------------------
-- Menu commun : langues, emplacements et types d'armure
------------------------------------------------------------------------
local menu = CreateFrame("Frame", "HeritageCoAMenu", UIParent)
menu:SetFrameStrata("FULLSCREEN_DIALOG")
menu:SetClampedToScreen(true)
menu:EnableMouse(true)
S.Fond(menu, 1)
menu:Hide()

local menuLignes = {}
local function LigneMenu(i)
    if menuLignes[i] then return menuLignes[i] end
    local b = CreateFrame("Button", nil, menu)
    b:SetHeight(18)
    b:SetPoint("TOPLEFT", 2, -2 - (i - 1) * 18)
    b:SetPoint("TOPRIGHT", -2, -2 - (i - 1) * 18)
    local survol = b:CreateTexture(nil, "HIGHLIGHT")
    survol:SetTexture(BLANC)
    survol:SetVertexColor(S.jade[1], S.jade[2], S.jade[3], 0.15)
    survol:SetAllPoints()
    b.texte = b:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontHighlightSmall")
    b.texte:SetPoint("LEFT", 8, 0)
    b:SetScript("OnClick", function(self)
        menu:Hide()
        menu.choisir(self.valeur)
    end)
    menuLignes[i] = b
    return b
end

-- Se ferme tout seul quand la souris s'en éloigne.
menu:SetScript("OnUpdate", function(self, elapsed)
    if MouseIsOver(self) or MouseIsOver(self.ancre) then self.loin = 0; return end
    self.loin = self.loin + elapsed
    if self.loin > 1.5 then self:Hide() end
end)

-- options : liste de { valeur, texte } ; la valeur false veut dire « tout ».
local function OuvrirMenu(ancre, point, versPoint, largeur, options, choix, police, choisir)
    if menu:IsShown() and menu.ancre == ancre then menu:Hide(); return end
    menu.ancre, menu.loin, menu.choisir = ancre, 0, choisir
    for i, opt in ipairs(options) do
        local b = LigneMenu(i)
        b.valeur = opt[1]
        b.texte:SetFontObject(police)
        b.texte:SetText(C(opt[2], opt[1] == choix and "35d0a5" or "ffffff"))
        b:Show()
    end
    for i = #options + 1, #menuLignes do menuLignes[i]:Hide() end
    menu:SetWidth(largeur)
    menu:SetHeight(#options * 18 + 4)
    menu:ClearAllPoints()
    menu:SetPoint(point, ancre, versPoint, 0, 0)
    menu:Show()
end

local function MenuFiltre(bouton, cles, tous, choix, choisir)
    local options = { { false, L(tous) } }
    for _, cle in ipairs(cles) do options[#options + 1] = { cle, L(cle) } end
    OuvrirMenu(bouton, "TOPLEFT", "BOTTOMLEFT", bouton:GetWidth(), options, choix or false,
        polices.GameFontHighlightSmall, choisir)
end
empBtn:SetScript("OnClick", function(self)
    MenuFiltre(self, EMPLACEMENTS, "ANY_SLOT", filtreEmp, function(v) filtreEmp = v or nil; bar:SetValue(0); ns.Refresh() end)
end)
armBtn:SetScript("OnClick", function(self)
    MenuFiltre(self, ARMURES, "ANY_ARMOR", filtreArm, function(v) filtreArm = v or nil; bar:SetValue(0); ns.Refresh() end)
end)

local function MenuLangues(ancre, point, versPoint)
    local options = {}
    for _, l in ipairs(ns.LANGUES) do options[#options + 1] = { l[1], l[2] } end
    options[#options + 1] = { "auto", L("LANG_AUTO") }
    OuvrirMenu(ancre, point, versPoint, 130, options, ns.db.lang or "auto", policeLangues,
        function(code) SlashCmdList.HERITAGECOA("lang " .. code) end)
end
win:SetScript("OnHide", function() if menu.ancre ~= HeritageCoAMinimapButton then menu:Hide() end end)

------------------------------------------------------------------------
-- Boutons du bas
------------------------------------------------------------------------
local affiches = {} -- objets de la liste affichée

local livrerBtn = MakeButton(160)
livrerBtn:SetPoint("BOTTOMLEFT", 12, 12)
Aide(livrerBtn, "DELIVER_TIP")
local scanBtn = MakeButton(100)
scanBtn:SetPoint("LEFT", livrerBtn, "RIGHT", 6, 0)
scanBtn:SetScript("OnClick", function() ns.Scan(true) end)
local langBtn = MakeButton(110)
langBtn:SetPoint("BOTTOMRIGHT", -24, 12)
langBtn:SetNormalFontObject(policeLangues)
langBtn:SetHighlightFontObject(policeLangues)
langBtn:SetScript("OnClick", function(self) MenuLangues(self, "BOTTOMRIGHT", "TOPRIGHT") end)

local function ALivrer()
    local liste = {}
    for _, o in ipairs(affiches) do
        if ns.State(o) == "account" and ns.Livrable(o) then liste[#liste + 1] = o end
    end
    return liste
end

StaticPopupDialogs.HERITAGECOA_LIVRER = {
    text = "%s", button1 = "OK", button2 = "X",
    OnAccept = function(self) ns.DeliverAll(self.data) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
livrerBtn:SetScript("OnClick", function()
    local liste = ALivrer()
    if #liste == 0 then ns.Print(L("NOTHING")); return end
    local d = StaticPopupDialogs.HERITAGECOA_LIVRER
    d.button1, d.button2 = C(L("YES")), C(L("NO"))
    local boite = StaticPopup_Show("HERITAGECOA_LIVRER", C(string.format(L("CONFIRM"), #liste, ns.PlacesLibres())))
    if boite then boite.data = liste end
end)

------------------------------------------------------------------------
-- Infobulle d'un objet : statistiques du jeu, puis état et points de vente
------------------------------------------------------------------------
local function Cout(cle, prix, monnaie)
    local assez = (GetItemCount(monnaie) or 0) >= prix
    return C(string.format(L(cle), ns.Nombre(prix)), assez and "33ff33" or "ffffff")
end

local function RowTooltip(self)
    local o = self.objet
    if not o then return end
    -- 1. la fiche du jeu, avec les statistiques à votre niveau
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, 0)
    if (win:GetRight() or 0) + 320 > (UIParent:GetRight() or 0) then
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, 0)
    end
    GameTooltip:SetHyperlink("item:" .. o.id)
    GameTooltip:Show()
    self.attend = not GetItemInfo(o.id) -- fiche pas encore reçue du serveur

    -- 2. nos informations, juste dessous
    tip:SetOwner(self, "ANCHOR_NONE")
    tip:ClearAllPoints()
    tip:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 0, -4)
    tip:AddLine(C(ns.Nom(o), "e6cc80"))
    local etat, n = ns.State(o)
    if etat == "char" then
        tip:AddLine(C(string.format(L("IN_BAGS"), n), "33ff33"))
    elseif etat == "account" then
        tip:AddLine(C(L("T_ACCOUNT"), "ffd100"))
    elseif etat == "other" then
        tip:AddLine(C(L("T_OTHER"), "ff9933"), nil, nil, nil, true)
    else
        tip:AddLine(C(L("MISSING"), "ff5555"))
    end
    local autres = ns.OwnedBy(o)
    if #autres > 0 then
        tip:AddLine(C(string.format(L("SEEN_ON"), table.concat(autres, ", ")), "a9b8c4"), nil, nil, nil, true)
    end

    tip:AddLine(" ")
    if o.nonvendu then
        tip:AddLine(C(L("SOON"), "c79bff"))
    else
        tip:AddLine(C(L("T_WHERE"), "35d0a5"))
        local prix, collection = ns.Jetons(o)
        if collection then tip:AddDoubleLine(C(L("V_COLLECTION")), Cout("C_BAZAAR", prix, ns.JETON_BAZAR)) end
        if o.jetons then tip:AddDoubleLine(C(L("V_TIRAXIS")), Cout("C_BAZAAR", o.jetons, ns.JETON_BAZAR)) end
        if o.caches then
            tip:AddLine(C(L("V_CACHE")))
            for _, id in ipairs(o.caches) do
                tip:AddDoubleLine(C("  " .. ns.NomCoffre(id), "a9b8c4"), Cout("C_BAZAAR", ns.COFFRES[id][2], ns.JETON_BAZAR))
            end
        end
        if o.arme then tip:AddLine(C(L("V_TOKEN"))) end
        if o.prestige then tip:AddDoubleLine(C(L("V_CHROMIE")), Cout("C_PRESTIGE", o.prestige, ns.JETON_PRESTIGE)) end
        if o.runes then tip:AddDoubleLine(C(L("V_GUARDIAN")), Cout("C_RUNES", o.runes, ns.RUNE)) end
        tip:AddLine(C(L("T_LEVEL60"), "8a96a0"), nil, nil, nil, true)
    end
    tip:AddLine(" ")
    if ns.Livrable(o) then
        tip:AddLine(C(L(etat == "char" and "CLICK_AGAIN" or "CLICK_DELIVER"), "35d0a5"))
    end
    tip:AddLine(C(L("CLICK_LINK"), "b3b3b3"))
    ShowTip()
end

------------------------------------------------------------------------
-- Lignes
------------------------------------------------------------------------
local rows = {}

local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Button", "HeritageCoARow" .. i, content)
    r:RegisterForClicks("LeftButtonUp")
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(BLANC)
    hl:SetVertexColor(S.jade[1], S.jade[2], S.jade[3], 0.12)
    hl:SetAllPoints()
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(ROW_H - 4); r.icon:SetHeight(ROW_H - 4)
    r.icon:SetPoint("LEFT", 4, 0)
    r.status = r:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontHighlightSmall")
    r.status:SetPoint("RIGHT", -6, 0)
    r.status:SetJustifyH("RIGHT")
    r.name = r:CreateFontString(nil, "ARTWORK", "HeritageCoAGameFontHighlight")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetPoint("RIGHT", r.status, "LEFT", -6, 0)
    r.name:SetHeight(ROW_H) -- une seule ligne, coupée si trop longue
    r.name:SetJustifyH("LEFT")
    r:SetScript("OnEnter", RowTooltip)
    r:SetScript("OnLeave", function(self) self.attend = nil; GameTooltip:Hide(); tip:Hide() end)
    r:SetScript("OnClick", function(self)
        local o = self.objet
        if not o then return end
        if IsShiftKeyDown() then
            local _, link = GetItemInfo(o.id)
            if link then ChatEdit_InsertLink(link) end
        elseif ns.Livrable(o) then
            ns.Deliver(o)
        elseif ns.State(o) == "other" then
            ns.Print(L("T_OTHER"))
        elseif ns.State(o) == nil then
            ns.Print(ns.Nom(o) .. " : " .. (ns.PrixCourt(o)))
        end
    end)
    rows[i] = r
    return r
end

-- Prix le plus simple, pour la colonne de droite.
local function Jeton(prix)
    local icone = GetItemIcon(ns.JETON_BAZAR)
    return ns.Nombre(prix) .. (icone and " |T" .. icone .. ":14|t" or "")
end
function ns.PrixCourt(o)
    if o.nonvendu then return L("NOT_SOLD") end
    local prix = ns.Jetons(o)
    if prix then return Jeton(prix) end
    local _, coffre = ns.Coffre(o)
    if coffre then return L("CACHE") .. " " .. Jeton(coffre) end
    if o.runes then return string.format(L("C_RUNES"), ns.Nombre(o.runes)) end
    if o.arme then return L("V_TOKEN") end
    return L("NOT_SOLD")
end

local function SetHeaderRow(r, text)
    r.objet = nil
    r.icon:Hide()
    r.name:SetText(text)
    r.status:SetText("")
    r:EnableMouse(false)
    r:Show()
end

local function SetItemRow(r, o)
    r.objet = o
    local etat = ns.State(o)
    r.icon:SetTexture(GetItemIcon(o.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
    r.icon:SetDesaturated(etat ~= "char")
    r.icon:Show()
    r.name:SetText(C(ns.Nom(o), etat == "char" and "ffffff" or etat and "d8d0b0" or "8a96a0"))
    if etat then
        r.status:SetText(C(L(ETAT[etat][1]), ETAT[etat][2]))
    elseif o.nonvendu then
        r.status:SetText(C(L("NOT_SOLD"), "8a96a0"))
    elseif o.arme and not o.jetons and not o.runes then
        r.status:SetText(C(L("MISSING"), "ff5555"))
    else
        r.status:SetText(C(ns.PrixCourt(o), "ff8080"))
    end
    r:EnableMouse(true)
    r:Show()
end

-- La fiche d'un objet inconnu arrive du serveur avec un petit délai : on la réaffiche.
local tick = 0
win:SetScript("OnUpdate", function(self, elapsed)
    tick = tick + elapsed
    if tick < 0.3 then return end
    tick = 0
    for _, r in ipairs(rows) do
        if r.attend and r:IsShown() and MouseIsOver(r) and GetItemInfo(r.objet.id) then RowTooltip(r) end
    end
end)

------------------------------------------------------------------------
-- Rafraîchissement
------------------------------------------------------------------------
local function Visible(o)
    if not ns.Usable(o) then return false end
    if filtreEmp and o.emp ~= filtreEmp then return false end
    if filtreArm and o.type ~= filtreArm then return false end
    if filtre == "all" then return true end
    local etat = ns.State(o)
    if filtre == "missing" then return not etat and not o.nonvendu end
    if filtre == "account" then return etat == "account" or etat == "other" end
    return etat == filtre
end

function ns.Refresh()
    if not ns.db then return end
    AppliquerPolices()
    title:SetText(L("TITLE") .. S.signature)
    if not win:IsShown() then return end

    summary:SetText(C(string.format(L("SUMMARY2"), ns.Counts())))
    for key, b in pairs(filterButtons) do
        Libelle(b, C(L(b.key), key == filtre and "35d0a5" or "ffffff"))
    end
    Libelle(empBtn, C(string.format(L("F_SLOT"), L(filtreEmp or "ANY_SLOT")), filtreEmp and "35d0a5" or "ffffff"))
    Libelle(armBtn, C(string.format(L("F_ARMOR"), L(filtreArm or "ANY_ARMOR")), filtreArm and "35d0a5" or "ffffff"))
    solde:SetText(C(string.format(L("BALANCE"), ns.Nombre(GetItemCount(ns.JETON_BAZAR, true))), "a9b8c4"))
    Libelle(scanBtn, C(L("SCAN_BTN")))
    for _, l in ipairs(ns.LANGUES) do
        if l[1] == ns.Lang() then langBtn:SetText(C(l[2])) end
    end

    for i = #affiches, 1, -1 do affiches[i] = nil end
    local n = 0
    local function Groupe(titre, couleur, garder)
        local group, possedes, total = {}, 0, 0
        for _, o in ipairs(ns.OBJETS) do
            if garder(o) and ns.Usable(o) then
                total = total + 1
                if ns.State(o) then possedes = possedes + 1 end
                if Visible(o) then group[#group + 1] = o end
            end
        end
        if #group == 0 then return end
        table.sort(group, function(a, b)
            local na, nb = ns.Nom(a), ns.Nom(b)
            if na == nb then return a.id < b.id end
            return na < nb
        end)
        n = n + 1
        SetHeaderRow(Row(n), C(titre, couleur) .. C(string.format("  (%d / %d)", possedes, total), "a0a0a0"))
        for _, o in ipairs(group) do
            n = n + 1
            SetItemRow(Row(n), o)
            affiches[#affiches + 1] = o
        end
    end
    for _, emp in ipairs(EMPLACEMENTS) do
        Groupe(L(emp), "e6cc80", function(o) return o.emp == emp and not o.nonvendu end)
    end
    Groupe(L("SOON"), "c79bff", function(o) return o.nonvendu end)
    for i = n + 1, #rows do rows[i]:Hide(); rows[i].objet = nil; rows[i].attend = nil end
    content:SetHeight(math.max(ROW_H, n * ROW_H))
    UpdateScrollBar()
    local reste = #ALivrer()
    Libelle(livrerBtn, C(string.format(L("DELIVER_ALL"), reste), reste > 0 and "35d0a5" or "8a96a0"))
end

win:SetScript("OnShow", function() BornerTaille(); ns.Scan() end)

-- Résolution ou échelle de l'interface modifiée pendant le jeu.
local ecran = CreateFrame("Frame")
ecran:RegisterEvent("DISPLAY_SIZE_CHANGED")
ecran:RegisterEvent("UI_SCALE_CHANGED")
ecran:SetScript("OnEvent", function() if ns.db then BornerTaille(); UpdateScrollBar() end end)

function ns.Toggle()
    if win:IsShown() then win:Hide() else win:Show() end
end

------------------------------------------------------------------------
-- Bouton autour de la minimap
------------------------------------------------------------------------
local mm = CreateFrame("Button", "HeritageCoAMinimapButton", Minimap)
mm:SetWidth(31); mm:SetHeight(31)
mm:SetFrameStrata("MEDIUM"); mm:SetFrameLevel(8)
mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mm:RegisterForDrag("LeftButton")
mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mmIcon = mm:CreateTexture(nil, "BACKGROUND")
mmIcon:SetTexture(ICONE)
mmIcon:SetPoint("CENTER", mm, "CENTER", 0, 0)
mmIcon:SetWidth(28); mmIcon:SetHeight(28)
mm:Hide()

local function PlaceMinimap()
    local a = math.rad(ns.db.minimapAngle or 250)
    local r = (Minimap:GetWidth() / 2) + 10
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

mm:SetScript("OnDragStart", function(self)
    self:LockHighlight()
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        ns.db.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
        PlaceMinimap()
    end)
end)
mm:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    self:UnlockHighlight()
end)
mm:SetScript("OnClick", function(self, button)
    if IsShiftKeyDown() then
        tip:Hide()
        MenuLangues(self, "TOPRIGHT", "BOTTOMLEFT")
    elseif button == "RightButton" then
        SlashCmdList.HERITAGECOA("info")
    else
        ns.Toggle()
    end
end)
mm:SetScript("OnEnter", function(self)
    tip:SetOwner(self, "ANCHOR_LEFT")
    tip:AddLine(C(L("TITLE"), "ffd100") .. S.signature)
    local perso, enTout, total = ns.Counts()
    tip:AddDoubleLine(C(L("ON_CHAR")), C(perso .. " / " .. total, ETAT.char[2]))
    tip:AddDoubleLine(C(L("ON_ACCOUNT")), C(enTout .. " / " .. total, ETAT.account[2]))
    tip:AddLine(" ")
    for _, cle in ipairs({ "TIP_LEFT", "TIP_RIGHT", "TIP_SHIFT", "TIP_DRAG" }) do tip:AddLine(C(L(cle), "b3b3b3")) end
    ShowTip()
end)
mm:SetScript("OnLeave", function() tip:Hide() end)

function ns.ApplyMinimap()
    if ns.db.minimapHidden then mm:Hide() else PlaceMinimap(); mm:Show() end
end

function ns.OnLogin()
    local db = ns.db
    if db.pos then
        win:ClearAllPoints()
        win:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
    end
    if db.size then win:SetWidth(db.size[1]); win:SetHeight(db.size[2]) end
    ns.ApplyMinimap()
end
