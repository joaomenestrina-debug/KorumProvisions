--[[
    Korum Provisions - the words, in English and in Brazilian Portuguese

    KP.T(key, ...) gives the text in the language chosen on the settings page (profile.lang: "auto" follows the game's
    language, "en", "pt"), formatted with the values given. A key with no text in the language uses the English one.
]]

local addonName, KP = ...

local L = {}
KP.LOCALES = L

L.en = {
    -- the slots
    slot_pot = "Elixir", slot_weapon = "Weapon", slot_food = "Food", slot_scope = "Scope",
    eff_pot = "the elixir", eff_weapon = "the weapon buff", eff_food = "the food (5% experience)",
    eff_scope = "the scope on the ranged weapon",
    note = "Strength and agility elixirs can be mixed. Weapon stones and oils are the best value: they stay through death. "
        .. "If a food gets expensive, skip it.",
    -- buying
    buy_waypoint = "Buy: %s",
    buy_vendor = "%s: the vendor %s is %s away (the arrow points there).",
    vendor_nearest = "nearest",
    dist_yd = "%d yd",
    radar_list = "Leveling buffs",
    buy_ah = "%s: no vendor sells it; buy %d at the Auction House%s%s",
    buy_ah_arrow = " (the arrow points to the nearest auctioneer)",
    buy_unknown = "%s: buy %d (a trade goods or reagent vendor, a crafter, or the Auction House)%s",
    buy_ah_listed = ". Added to the \"%s\" list of Korum Radar.",
    -- the warning
    warn_have = "you have %d of %d recommended",
    warn_none = "none in the bags: click the icon to see where to buy it",
    warn_line = "Effect off: %s (%s; %s).",
    -- the tooltip of an icon
    tip_scope = "It stays on the ranged weapon for good (until another scope). Click with it in the bags to apply it.",
    tip_scope_upgrade = "Your scope adds +%d damage; this one adds +%d. Worth the swap.",
    tip_scope_has = "Your weapon already has a scope of +%d damage.",
    tip_scope_unknown = "Your weapon already has a scope (of a kind the table does not know).",
    tip_on = "Effect on.", tip_off = "Effect off.", tip_unknown = "Could not tell whether it is on.",
    tip_rec = "Recommended: %d for %d h of play (each lasts %d min)%s. In the bags: %d.",
    tip_spare = ", with %d spare for when you die",
    tip_rec_scope = "Recommended: %d (a scope does not run out). In the bags: %d.",
    tip_others = "Other options: %s",
    tip_custom = "Your own choice (settings page).",
    tip_table = "The table suggests: %s",
    tip_use = "Click to use.",
    tip_buy = "Not in the bags. Click to go buy it.",
    -- the tab of the strip
    grip = "Provisions", grip_drag = "Drag to move", grip_right = "Right-click: options",
    -- /kp
    d_start = "The buffs start at level %d.",
    d_end = "The buff table goes up to level %d.",
    d_none = "No buffs for this character.",
    d_head = "Buffs of level %d (class %s):",
    d_on = "on", d_off = "off",
    d_line = "  %s: %s - %s (bags: %d)",
    d_noweapon = "  %s: none",
    c_on = "Leveling buffs: on.", c_off = "Leveling buffs: off.",
    c_warn_on = "Warning of an effect off: on.", c_warn_off = "Warning of an effect off: off.",
    c_hud_on = "Buff icons: shown.", c_hud_off = "Buff icons: hidden.",
    c_druid_feral = "Druid: feral table.", c_druid_caster = "Druid: caster table.",
    c_effects = "Effects of the Forever elixirs and foods (%d):",
    c_effects_missing = "%d still without data in the client: run /kp effects again in a few seconds.",
    c_effects_line = "%d | %s | level %s | %s",
    c_hours = "Amounts for %d h of play.",
    -- restock
    r_button = "Restock",
    r_done = "Restocked: %s.",
    r_nothing = "Nothing to restock here (or everything is already at its amount).",
    r_tip_title = "Korum Provisions: restock",
    r_tip_amounts = "Drink %d · Food %d · Ammo %d",
    r_tip_hint = "The amounts are on the settings page (/kp options) or in /kp restock <drink|food|ammo|item> <n>.",
    r_show = "Restock: drink %d, food %d, ammo %d.",
    r_usage = "Use /kp restock drink|food|ammo <n>, or /kp restock <item link or id> <n> (0 forgets it).",
    r_usage_short = "Usage: /kp restock <drink|food|ammo|item> <amount>",
    r_set = "Restock %s up to %d.",
    r_unknown = "Item not recognized: use its link (shift-click) or its id.",
    r_removed = "%s off the list.",
    -- the settings page
    o_sub = "The elixir, weapon buff and food of the leveling (levels 15 to 60), with the amount for your session, and a "
        .. "Restock button at the merchant.",
    o_card_buffs = "Leveling buffs",
    o_on = "On", o_onD = "Elixir, weapon buff and food of your class; a click uses it or leads to where it is sold",
    o_warn = "Warn when an effect is off", o_warnD = "On the screen and in the chat, out of combat, and again every 5 minutes",
    o_hud = "Show the icons", o_hudD = "Drag the strip by its tab; a right click on the tab opens this page",
    o_sound = "Sound with the warning", o_soundD = "The alert sound together with the warning of an effect off",
    o_card_amounts = "Amounts",
    o_hours = "Hours of play per session (the icon shows \"have/recommended\")",
    o_spare = "Spare for when you die (elixir and food go away on death; the weapon buff stays)",
    o_spare_none = "No spare",
    o_druid = "Druid: which table to use",
    o_druid_auto = "By the talents", o_druid_feral = "Feral", o_druid_caster = "Caster",
    o_effects = "List the effects of the Forever items in the chat",
    o_card_items = "Your items",
    o_items_note = "To use an item of your own in a slot, drag it from your bags onto its square (or click the square with "
        .. "the item on the cursor). Default puts back the table's item. Kept for this character.",
    o_items_default = "Default",
    o_items_table = "%s (the table's)",
    o_items_mine = "%s (yours)",
    o_items_none = "No table at your level",
    o_items_drop = "Drop an item from your bags here",
    c_custom_set = "%s: %s from now on.",
    c_custom_reset = "%s: back to the table's item.",
    c_custom_nouse = "%s has no use effect: it cannot be a provision.",
    o_card_restock = "Restock at the merchant",
    o_restock_note = "The Restock button, under the merchant window, buys up to these amounts (0: does not buy; with Shift "
        .. "the + and the - go 10 times further).",
    o_drink = "Drink", o_food = "Food", o_ammo = "Ammo (hunter)",
    o_restock_buffs = "Also buy the leveling buffs", o_restock_buffsD = "Elixir, stone and food of your table, up to the recommended amount",
    o_card_lang = "Language",
    o_lang_auto = "Game's language", o_lang_en = "English", o_lang_pt = "Português",
    o_lang_note = "The new language shows after a /reload.",
    o_reload = "Reload now",
}

L.pt = {
    slot_pot = "Elixir", slot_weapon = "Arma", slot_food = "Comida", slot_scope = "Mira",
    eff_pot = "o elixir", eff_weapon = "o buff da arma", eff_food = "a comida (5% de experiência)",
    eff_scope = "a mira na arma à distância",
    note = "Pode misturar elixires de força e de agilidade. Pedras e óleos de arma são os mais valiosos: continuam depois "
        .. "da morte. Se uma comida ficar cara, pule-a.",
    buy_waypoint = "Comprar: %s",
    buy_vendor = "%s: o vendedor %s fica a %s (a seta aponta para lá).",
    vendor_nearest = "mais próximo",
    dist_yd = "%d jd",
    radar_list = "Buffs do leveling",
    buy_ah = "%s: não é vendido por NPC; compre %d na Casa de Leilões%s%s",
    buy_ah_arrow = " (a seta aponta para o leiloeiro mais próximo)",
    buy_unknown = "%s: compre %d (num vendedor de mercadorias ou reagentes, com um artesão ou na Casa de Leilões)%s",
    buy_ah_listed = ". Adicionei à lista \"%s\" do Korum Radar.",
    warn_have = "você tem %d de %d recomendados",
    warn_none = "não tem na bolsa: clique no ícone para saber onde comprar",
    warn_line = "Efeito inativo: %s (%s; %s).",
    tip_scope = "Fica na arma à distância para sempre (até outra mira). Clique com ela na bolsa para aplicar.",
    tip_scope_upgrade = "Sua mira dá +%d de dano; esta dá +%d. Vale trocar.",
    tip_scope_has = "Sua arma já tem uma mira de +%d de dano.",
    tip_scope_unknown = "Sua arma já tem uma mira (de um tipo que a tabela não conhece).",
    tip_on = "Efeito ativo.", tip_off = "Efeito inativo.", tip_unknown = "Não consegui saber se está ativo.",
    tip_rec = "Recomendado: %d para %d h de jogo (cada um dura %d min)%s. Na bolsa: %d.",
    tip_spare = ", com %d de reserva para quando morrer",
    tip_rec_scope = "Recomendado: %d (a mira não acaba). Na bolsa: %d.",
    tip_others = "Outras opções: %s",
    tip_custom = "Sua escolha (página de opções).",
    tip_table = "A tabela sugere: %s",
    tip_use = "Clique para usar.",
    tip_buy = "Não está na bolsa. Clique para ir comprar.",
    grip = "Provisões", grip_drag = "Arraste para mover", grip_right = "Clique direito: opções",
    d_start = "Os buffs começam no nível %d.",
    d_end = "A tabela de buffs vai até o nível %d.",
    d_none = "Sem buffs para este personagem.",
    d_head = "Buffs do nível %d (classe %s):",
    d_on = "ativo", d_off = "inativo",
    d_line = "  %s: %s - %s (bolsa: %d)",
    d_noweapon = "  %s: nenhum",
    c_on = "Buffs do leveling: ligados.", c_off = "Buffs do leveling: desligados.",
    c_warn_on = "Aviso de efeito inativo: ligado.", c_warn_off = "Aviso de efeito inativo: desligado.",
    c_hud_on = "Ícones dos buffs: ligados.", c_hud_off = "Ícones dos buffs: desligados.",
    c_druid_feral = "Druida: tabela de feral.", c_druid_caster = "Druida: tabela de lançador.",
    c_effects = "Efeitos dos elixires e comidas do Forever (%d):",
    c_effects_missing = "%d ainda sem dados no cliente: rode /kp efeitos de novo em alguns segundos.",
    c_effects_line = "%d | %s | nível %s | %s",
    c_hours = "Quantidades para %d h de jogo.",
    r_button = "Reabastecer",
    r_done = "Reabastecido: %s.",
    r_nothing = "Nada para reabastecer aqui (ou já está tudo na quantidade).",
    r_tip_title = "Korum Provisions: reabastecer",
    r_tip_amounts = "Bebida %d · Comida %d · Munição %d",
    r_tip_hint = "As quantidades ficam nas opções (/kp opcoes) ou em /kp restock <bebida|comida|municao|item> <n>.",
    r_show = "Reabastecer: bebida %d, comida %d, munição %d.",
    r_usage = "Use /kp restock bebida|comida|municao <n>, ou /kp restock <link ou id do item> <n> (0 esquece).",
    r_usage_short = "Uso: /kp restock <bebida|comida|municao|item> <quantidade>",
    r_set = "Reabastecer %s até %d.",
    r_unknown = "Não reconheci o item: use o link (shift-clique) ou o id.",
    r_removed = "%s fora da lista.",
    o_sub = "Elixir, buff de arma e comida do leveling (níveis 15 a 60), com a quantidade para a sua sessão, e o botão "
        .. "Reabastecer do vendedor.",
    o_card_buffs = "Buffs do leveling",
    o_on = "Ligado", o_onD = "Elixir, buff de arma e comida da sua classe; o clique usa ou leva até onde comprar",
    o_warn = "Avisar quando um efeito não estiver ativo", o_warnD = "Na tela e no chat, fora de combate, e de novo a cada 5 minutos",
    o_hud = "Mostrar os ícones", o_hudD = "Arraste a faixa pela aba de cima; clique direito na aba abre esta página",
    o_sound = "Som no aviso", o_soundD = "O som de alerta junto do aviso de efeito inativo",
    o_card_amounts = "Quantidades",
    o_hours = "Horas de jogo por sessão (o ícone mostra \"tem/recomendado\")",
    o_spare = "Reserva para quando morrer (elixir e comida somem na morte; o buff da arma fica)",
    o_spare_none = "Sem reserva",
    o_druid = "Druida: qual tabela usar",
    o_druid_auto = "Pelos talentos", o_druid_feral = "Feral", o_druid_caster = "Lançador",
    o_effects = "Listar no chat os efeitos dos itens do Forever",
    o_card_items = "Seus itens",
    o_items_note = "Para usar um item seu num espaço, arraste-o das bolsas para o quadrado (ou clique no quadrado com o "
        .. "item no cursor). Padrão volta ao item da tabela. Vale para este personagem.",
    o_items_default = "Padrão",
    o_items_table = "%s (da tabela)",
    o_items_mine = "%s (seu)",
    o_items_none = "Sem tabela no seu nível",
    o_items_drop = "Solte aqui um item das bolsas",
    c_custom_set = "%s: %s de agora em diante.",
    c_custom_reset = "%s: volta ao item da tabela.",
    c_custom_nouse = "%s não tem efeito de uso: não serve de provisão.",
    o_card_restock = "Reabastecer no vendedor",
    o_restock_note = "O botão Reabastecer, embaixo da janela do vendedor, compra até estas quantidades (0: não compra; com "
        .. "Shift o + e o - andam 10 vezes mais).",
    o_drink = "Bebida", o_food = "Comida", o_ammo = "Munição (caçador)",
    o_restock_buffs = "Comprar também os buffs do leveling", o_restock_buffsD = "Elixir, pedra e comida da sua tabela, até a quantidade recomendada",
    o_card_lang = "Idioma",
    o_lang_auto = "Idioma do jogo", o_lang_en = "English", o_lang_pt = "Português",
    o_lang_note = "O novo idioma aparece depois de um /reload.",
    o_reload = "Recarregar agora",
}

-- The language in use: the one chosen, or the game's (Portuguese for ptBR and ptPT, English for every other).
function KP.Lang()
    local profile = KP.db and KP.db.profile
    local chosen = profile and profile.lang
    if chosen == "en" or chosen == "pt" then return chosen end
    local locale = GetLocale and GetLocale() or "enUS"
    return (locale == "ptBR" or locale == "ptPT") and "pt" or "en"
end

function KP.T(key, ...)
    local text = (L[KP.Lang()] or L.en)[key] or L.en[key] or key
    if select("#", ...) > 0 then return string.format(text, ...) end
    return text
end
