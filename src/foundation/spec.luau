--!optimize 2
-- Spec visual da ExodusUi: tamanhos, espacamentos, raio e fontes.
-- Reaproveitado de foundation/spec.luau da base (mesmos numeros).
-- Fonte: uma funcao so de resolucao (B6) — valor invalido cai para Gotham.

local Spec = {}

Spec.PANEL_W = 580
Spec.PANEL_H = 460
Spec.TAB_WIDTH = 160
Spec.TITLE_H = 50
Spec.FOOTER_H = 44
Spec.PAD = 14
Spec.GAP = 12
Spec.BLOCK_GAP = 12
Spec.CARD_GAP = 6
Spec.CARD_H = 44
Spec.SLIDER_H = 60
Spec.NAV_BUTTON_H = 36
Spec.SECTION_TEXT_SIZE = 11
Spec.TITLE_TEXT_SIZE = 16
Spec.TEXT = { body = 12, caption = 10, control = 13, title = 16,
  small = 11, button = 14, large = 15, glyph = 20, mark = 16, pageTitle = 17 }
Spec.SCROLLBAR = 3
-- Margem interna padrão dentro do cartão (título, descrição, conteúdo)
-- e alturas das linhas de título/descrição. A linha de título com
-- descrição fica em Y = CARD_GAP e a descrição em Y = CARD_GAP +
-- CARD_TITLE_H; sem descrição o título centraliza em
-- (CARD_H - CARD_TITLE_H) / 2.
Spec.INSET = 12
Spec.CARD_TITLE_H = 18
Spec.CARD_DESC_H = 14
-- Altura padrão de controles (campo, botão, opção, linha de estrelas).
Spec.CONTROL_H = 28
-- Linha de 1px (separadores, espessura do contorno).
Spec.LINE_H = 1
-- Ícones: 18 é o holder padrão dentro de componente, 16 o ícone
-- pequeno (seta de ação, ícone do botão do rodapé), 24 o grande
-- (cadeado, ícone da mini).
Spec.ICON = 18
Spec.ICON_SM = 16
Spec.ICON_LG = 24
-- Respiro entre o chevron (ou seu botão) e o conteúdo ao lado: o
-- conteúdo do cartão com filho desloca EXPAND_HITBOX - CHEVRON_GAP
-- (36) e o título do Group termina EXPAND_HITBOX + CHEVRON_GAP (44)
-- antes da borda direita.
Spec.CHEVRON_GAP = 4
-- Respiro entre a hitbox do chevron (40) e o conteúdo do Label/divisor
-- (42): 2px. Não é o mesmo 2 do Y da seta — aquele é a centralização
-- vertical ((CARD_H - EXPAND_HITBOX) / 2), que só coincide em 2.
Spec.EXPAND_GAP = 2
-- Escalas de animação: PRESS_SCALE é o encolher do clique (mini e
-- Motion.pressScale); FEEDBACK_PRESS_SCALE é o do feedback genérico
-- de botão; ENTER_SCALE é a escala de entrada/saída do painel e do
-- dialog (0.96 -> 1). REVEAL_SCALE (0.92) é a de containers.
Spec.PRESS_SCALE = 0.96
Spec.FEEDBACK_PRESS_SCALE = 0.97
Spec.ENTER_SCALE = 0.96
-- Atrasos de entrada/saída (segundos): a UI nunca pode aparecer ou
-- sumir na mesma hora. Na entrada (mount), as minis/launcher só
-- aparecem depois de ENTER_DELAY; ao fechar, o painel só começa a
-- sair depois de CLOSE_DELAY e o destroy só acontece depois do fade
-- de saída terminar. 0.7s é referência, não valor cravado — o ponto
-- é que nunca pode ser instantâneo.
Spec.ENTER_DELAY = 0.7
Spec.CLOSE_DELAY = 0.7
Spec.RADIUS = { panel = 14, card = 10, control = 8, pill = 999, square = 5, miniSquare = 12, headerButton = 9, titleBar = 14 }
-- Experimento visual: componentes dentro do filho (dobravel) e do
-- avancado (Group colapsavel) tem contorno proprio, igual a um
-- componente solto. Antes nao tinham (o contorno do pai cobria).
-- Para reverter, por false.
Spec.CHILD_OUTLINE = true
-- Titulo de componente bloqueado: dim menor que o de desabilitado, porque
-- o selo cinza ja escurece por cima (6.5). Com o dim de desabilitado
-- (0.45) + selo, o titulo ficava ilegivel (contraste ~1.6:1).
Spec.LOCKED_TITLE_TRANSPARENCY = 0.2
-- Selo cinza do bloqueado: transparencia do fundo (6.5). Com 0.3 o titulo
-- por baixo ficava com contraste ~2.6:1; com 0.5 fica ~3.6:1 e o selo
-- continua claramente visivel como camada escura.
Spec.LOCKED_BADGE_TRANSPARENCY = 0.5
-- Tokens de expansao e contorno, usados por filho, grupo, secao, dropdown
-- e reveal: um so lugar para mudar, sem caçar numero solto no codigo.
Spec.OUTLINE_TRANSPARENCY = 0.46
Spec.OUTLINE_TRANSPARENCY_LOCKED = 0.75
Spec.REVEAL_SCALE = 0.92
Spec.CHEVRON_SIZE = 16
Spec.CHEVRON_ROTATION_OPEN = 180
Spec.EXPAND_HITBOX = 40
Spec.CHILD_INDENT = 18
-- Camadas (6.11): uma tabela so, sem numero solto. O painel principal
-- fica acima das minis independentes; o launcher da janela fica acima
-- do painel (segue clicavel); modal e toast nao usam ZIndex aqui —
-- vivem no gui de overlay (DisplayOrder 100), acima da janela.
Spec.LAYER = {
  -- Faixa de mover na borda (0): abaixo de tudo, para os botoes do
  -- conteudo continuarem clicaveis por cima dela.
  EdgeMove = 0,
  Rail = 1,
  Nav = 2,
  OverflowMenu = 8,
  Dropdown = 10,
  Mini = 12,
  Panel = 20,
  Launcher = 21,
  ResizeGrip = 30,
  -- O holder do dialog fica no mesmo nível do painel (20): como é
  -- criado depois, pinta por cima em caso de empate.
  DialogHolder = 20,
}
-- Redimensionar (seção 8): tamanho mínimo da janela e tamanho do grip
-- no canto inferior direito.
Spec.WINDOW_MIN_W = 320
Spec.WINDOW_MIN_H = 280
Spec.RESIZE_GRIP = 16
-- Borda (arrastar + redimensionar): a faixa externa (8px) redimensiona
-- e a faixa logo dentro (12px) move a janela; o canto (12x12)
-- redimensiona os dois eixos. O grip do canto inferior direito e o
-- canto BR. O hold de 0.45s nao existe mais: a zona e por posicao
-- (borda = resize, faixa dentro = mover), nao por tempo.
Spec.EDGE_RESIZE = 8
Spec.EDGE_MOVE = 12
Spec.EDGE_CORNER = 12
-- Grip de resize: 2px da borda, 3 linhas diagonais com 4px de gap
-- entre elas; a linha i tem 4 + i*2 px de largura e 2px de altura.
Spec.RESIZE_GRIP_OFFSET = 2
Spec.RESIZE_GRIP_LINES = 3
Spec.RESIZE_GRIP_LINE_GAP = 4
Spec.RESIZE_GRIP_LINE_W = 4
Spec.RESIZE_GRIP_LINE_STEP = 2
Spec.RESIZE_GRIP_LINE_H = 2
-- Arrastar: quanto da janela precisa ficar visível na tela.
Spec.DRAG_MIN_VISIBLE_X = 120
Spec.DRAG_MIN_VISIBLE_Y = 60
-- Empilhamento local dentro de um cartão (não é camada de janela):
-- a superfície clicável do fundo (1) fica abaixo da área de clique
-- do controle (2), que fica abaixo da área de arrastar do slider (3);
-- o selo de cadeado (4) fica abaixo da seta de expandir (5), para a
-- seta continuar clicável com o componente bloqueado.
Spec.LAYER.ClickSurface = 1
Spec.LAYER.ClickArea = 2
Spec.LAYER.HitArea = 3
Spec.LAYER.LockBadge = 4
Spec.LAYER.ExpandArrow = 5
-- Distância mínima de arrastar para começar (6px ao quadrado).
Spec.DRAG_START_SQ = 36
-- Janela: margem até a borda da tela no fit e no resize (24px).
Spec.WINDOW_EDGE_MARGIN = 24
-- Deslize da página na troca de aba (8px para baixo, até 0).
Spec.PAGE_SLIDE = 8
-- Título/descrição da página: altura = tamanho + 4.
Spec.PAGE_HEADING_PAD = 4
-- Topbar: inset da faixa, gap até o conteúdo, tamanho do logo, respiro
-- entre logo e título, Y do título (com/sem subtítulo), alturas.
Spec.TITLEBAR_INSET = 6
Spec.TITLEBAR_CONTENT_GAP = 4
Spec.LOGO_SIZE = 36
Spec.TITLEBAR_TITLE_GAP = 8
Spec.TITLEBAR_TITLE_Y = 15
Spec.TITLEBAR_TITLE_Y_SUB = 8
Spec.TITLEBAR_TITLE_H = 14 -- rotulo do titulo: o texto tem 16px mas os glifos ocupam ~10px, entao 14 nao corta; o subtitulo sobe 2px e fica colado no titulo
Spec.TITLEBAR_SUB_H = 16
-- Título da topbar termina 176px antes da borda direita: a faixa de
-- ações tem 145px a 10px da borda, mais 21px de respiro.
Spec.TITLEBAR_TITLE_RIGHT = 176
-- Superfície da sidebar: inset de 5px em volta da nav.
Spec.RAIL_INSET = 5
-- Launcher (mini de reabrir): margem até o canto da tela, tamanho,
-- largura da pílula, inset do botão, tamanho do logo, escala do estado
-- aberto (menor) e da pressão.
Spec.LAUNCHER_MARGIN = 16
Spec.LAUNCHER_SIZE = 48
Spec.LAUNCHER_PILL_W = 72
Spec.LAUNCHER_INSET = 1
Spec.LAUNCHER_LOGO = 26
Spec.LAUNCHER_OPEN_SCALE = 0.9
-- Escala da pressão do launcher (0.9): mesmo valor da de aberto, mas
-- é outra coisa — a de aberto é o estado, esta é o feedback do clique.
Spec.LAUNCHER_PRESS_SCALE = 0.9
-- Largura da sidebar: 80..320 (padrão TAB_WIDTH).
Spec.TAB_WIDTH_MIN = 80
Spec.TAB_WIDTH_MAX = 320
-- Ações do header: no máximo 4 botões de 30px, gap 7, padding 2;
-- a faixa tem 4*30 + 3*7 + 2*2 = 145 de largura e 30 + 2*2 = 34
-- de altura, a 10px da borda direita e 8px do topo.
Spec.HEADER_ACTIONS_MAX = 4
Spec.HEADER_ACTION = 30
Spec.HEADER_ACTIONS_GAP = 7
Spec.HEADER_ACTIONS_PAD = 2
Spec.HEADER_ACTIONS_RIGHT = 10
Spec.HEADER_ACTIONS_TOP = 8
-- Botões do rodapé: 120x30; com ícone, o texto começa 22px depois
-- da borda (ícone de 16px a 8px da borda).
Spec.FOOTER_BUTTON_W = 120
Spec.FOOTER_BUTTON_H = 30
Spec.FOOTER_BUTTON_ICON_PAD = 22
Spec.FOOTER_BUTTON_ICON_X = 8
-- Overflow "..." do rodapé: botão 40x30, menu 180px de largura a 4px
-- acima do rodapé, itens com 10px de padding lateral.
Spec.OVERFLOW_BUTTON_W = 40
Spec.OVERFLOW_MENU_W = 180
Spec.OVERFLOW_MENU_GAP = 4
Spec.OVERFLOW_ITEM_PAD = 10
-- Padding interno do menu de overflow (6px em volta dos itens).
Spec.OVERFLOW_MENU_PAD = 6
-- Nav: ícone da aba a 10px da borda; o rótulo começa depois do ícone
-- (10 + 18 + 6 = 34) ou a 10px sem ícone, e termina 8px antes da borda.
Spec.NAV_ICON_X = 10
Spec.NAV_LABEL_RIGHT = 8
-- Seção: altura da linha do título.
Spec.SECTION_HEADING_H = 16
-- Cartão dentro de Row/Pair: metade da largura menos 4px (o layout
-- da Row dá o gap de 6px entre eles).
Spec.ROW_CARD_INSET = 4
-- Toggle: trilho 44x22, polegar 16px a 3px da borda (ligado: a
-- -(3 + 16) da direita), área de clique 54x42 saindo 6px do cartão.
Spec.TOGGLE_TRACK_W = 44
Spec.TOGGLE_TRACK_H = 22
Spec.TOGGLE_THUMB = 16
Spec.TOGGLE_THUMB_INSET = 3
Spec.TOGGLE_CLICK_W = 54
Spec.TOGGLE_CLICK_H = 42
Spec.TOGGLE_CLICK_OVERHANG = 6
-- Checkbox: trilho 22x22; o ✓ some com escala 0.75 quando desligado.
Spec.CHECKBOX_TRACK = 22
Spec.CHECKBOX_MARK_SCALE_OFF = 0.75
-- Slider: trilho 9px de altura; Y 36 sem descrição e 46 com; valor
-- com 80px de largura à direita.
Spec.SLIDER_RAIL_H = 9
Spec.SLIDER_RAIL_Y = 36
Spec.SLIDER_RAIL_Y_DESC = 46
Spec.SLIDER_VALUE_W = 80
-- Slider (Controls.slider): polegar 14px; área de clique 20px de
-- altura, centrada no trilho (-10).
Spec.SLIDER_THUMB = 14
Spec.SLIDER_HIT_H = 20
-- Number: campo de 90px à direita.
Spec.NUMBER_BOX_W = 90
-- Dropdown: padding interno do rótulo e das opções (10); a lista
-- começa 7px dentro do cartão, com 1px de inset e 8px de padding;
-- altura máxima 180px. Altura da lista: n*(28+6) + 2*8 - 6; o cartão
-- aberto soma 44 + 2*1 + 8 = 54 e a superfície soma 2*1.
Spec.DROPDOWN_PAD = 10
Spec.DROPDOWN_SURFACE_INSET = 7
Spec.DROPDOWN_LIST_INSET = 1
Spec.DROPDOWN_LIST_PAD = 8
Spec.DROPDOWN_MAX_H = 180
-- O chevron do dropdown fica a 8px da borda direita do botão; o
-- rótulo reserva 10 (seu X) + 16 (chevron) + 8 + 6 (gap) = 40px.
Spec.DROPDOWN_CHEVRON_RIGHT = 8
-- Segmented: respiro de 2px do indicador/botão; com número o cartão
-- tem 76px e a fileira fica em Y 38, terminando 98px antes da borda
-- (o campo de 65px fica a -77; 21px de respiro entre eles).
Spec.SEGMENTED_PAD = 2
Spec.SEGMENTED_NUMBER_H = 76
Spec.SEGMENTED_ROW_Y = 38
Spec.SEGMENTED_ROW_RIGHT = 98
Spec.SEGMENTED_ROW_RIGHT = 98
Spec.RATESELECTOR_BOX_W = 65
-- Rate: estrela 28px com gap 4; o título reserva 140px antes de
-- decidir quebrar; quebrada, a fileira fica em Y 36 (42 com descrição).
Spec.RATE_STAR = 28
Spec.RATE_STAR_GAP = 4
Spec.RATE_TITLE_RESERVE = 140
Spec.RATE_ROW_Y = 36
Spec.RATE_ROW_Y_DESC = 42
-- Largura assumida antes do layout assentar (Rate, Readout).
Spec.MEASURE_FALLBACK_W = 400
-- Colorpicker: amostra 44x24 à direita.
Spec.COLOR_SWATCH_W = 44
Spec.COLOR_SWATCH_H = 24
-- Keybind: botão de 110px à direita.
Spec.KEYBIND_BUTTON_W = 110
-- Readout: valor com no máximo 200px (e no mínimo 60px, ou metade do cartão).
Spec.READOUT_VALUE_MAX_W = 200
Spec.READOUT_VALUE_MIN_W = 60
-- Barra de progresso: 8px de altura, em Y = 44 - 6 - 8 = 30.
Spec.PROGRESS_BAR_H = 8
-- Botão de ação: título termina 60px antes da borda (ícone de 16px
-- a 14px da borda).
Spec.BUTTON_TITLE_INSET = 60
Spec.BUTTON_ICON_OFFSET = 14
-- Corpo de texto do cartão (Paragraph/Display/Alert): em Y 26, base 30px.
Spec.CARD_BODY_Y = 26
Spec.CARD_BODY_H = 30
-- Display: ícone a 8px do topo do cartão.
Spec.DISPLAY_ICON_Y = 8
-- Imagem: tamanho padrão 120x120 quando não informado.
Spec.IMAGE_DEFAULT_SIZE = 120
-- Spacer: altura máxima 400px.
Spec.SPACER_MAX_H = 400
-- Stepper: gap 8px entre botões e campo; campo 54px; o título termina
-- 156px antes da borda (12 + 28 + 8 + 54 + 8 + 28 + 12 + 6).
-- Bordas direitas (AnchorPoint 1): diminuir -12, campo -48
-- (12 + 28 + 8), aumentar -12.
Spec.STEPPER_GAP = 8
Spec.STEPPER_BOX_W = 54
Spec.STEPPER_TITLE_INSET = 156
-- Mini: tamanho 28..256 (padrão 48), largura máx. 512, altura máx.
-- 384; painel 3.5x de largura e 2x de altura, pílula 3x de largura;
-- nasce em (16, 98); cabeçalho do painel 28% da altura; texto com
-- no máximo 28 (painel) ou 15 e no mínimo 9; margem de 16px na tela;
-- raio do canto no máximo 48px.
Spec.MINI_MIN = 28
Spec.MINI_MAX = 256
Spec.MINI_SIZE = 48
Spec.MINI_MAX_W = 512
Spec.MINI_MAX_H = 384
Spec.MINI_PANEL_W_FACTOR = 3.5
Spec.MINI_PANEL_H_FACTOR = 2
Spec.MINI_PILL_W_FACTOR = 3
Spec.MINI_DEFAULT_X = 16
Spec.MINI_DEFAULT_Y = 98
Spec.MINI_HEADER_H = 0.28
Spec.MINI_BUTTON_SIDE_PAD = 6
Spec.MINI_BUTTON_TOP_PAD = 4
Spec.MINI_BUTTON_BOTTOM_PAD = 10
Spec.MINI_TEXT_MAX_PANEL = 28
Spec.MINI_TEXT_MAX = 15
Spec.MINI_TEXT_MIN = 9
Spec.MINI_EDGE_MARGIN = 16
Spec.MINI_CORNER_MAX = 48
-- Notificação (toast): margem de 16px até o canto, 320px de largura,
-- gap 8 entre notificações, cartão de 64px; título em Y 8, conteúdo
-- em Y 28 com 28px de altura; com ícone, título/conteúdo começam em
-- 36 (12 + 18 + 6) e o título termina 74px antes da borda (50 sem
-- ícone); o × tem 28px a 32px da borda e 3px do topo; a linha de
-- duração tem 2px, a 5px do fundo.
Spec.NOTIFY_MARGIN = 16
Spec.NOTIFY_W = 320
Spec.NOTIFY_GAP = 8
Spec.NOTIFY_CARD_H = 64
Spec.NOTIFY_TITLE_Y = 8
Spec.NOTIFY_CONTENT_Y = 28
Spec.NOTIFY_CONTENT_H = 28
-- O título termina 38px antes da borda direita: o × tem 28px a 32px
-- da borda, e o título para 6px antes dele. O Size do título é
-- -(X + 38): sem ícone -(12+38) = -50; com ícone -(36+38) = -74.
Spec.NOTIFY_TITLE_RIGHT = 38
Spec.NOTIFY_DISMISS_X = 32
Spec.NOTIFY_DISMISS_Y = 3
Spec.NOTIFY_LINE_BOTTOM = 5
Spec.NOTIFY_LINE_H = 2
-- Dialog: largura 280..800 (padrão 360), altura 160..800 (padrão 180,
-- 400 com Build); padding 16; título em Y 12 com 22px de altura;
-- conteúdo em Y 42 com 80px; corpo de 42 até 94px do fundo; padding
-- do corpo 4/8/2/4; linha do conteúdo 16px; faixa de ações 38px de
-- altura a 12px do fundo, gap 8 entre botões; botão 110px (36 só
-- ícone) por 32px, ícone a 10px da borda; fit com 20px de margem.
Spec.DIALOG_MIN_W = 280
Spec.DIALOG_MAX_W = 800
Spec.DIALOG_DEFAULT_W = 360
Spec.DIALOG_MIN_H = 160
Spec.DIALOG_MAX_H = 800
Spec.DIALOG_BUILD_H = 400
Spec.DIALOG_DEFAULT_H = 180
Spec.DIALOG_PAD = 16
Spec.DIALOG_TITLE_Y = 12
Spec.DIALOG_TITLE_H = 22
Spec.DIALOG_CONTENT_Y = 42
Spec.DIALOG_CONTENT_H = 80
Spec.DIALOG_BODY_BOTTOM = 94
Spec.DIALOG_BODY_PAD_L = 4
Spec.DIALOG_BODY_PAD_R = 8
Spec.DIALOG_BODY_PAD_T = 2
Spec.DIALOG_BODY_PAD_B = 4
Spec.DIALOG_CONTENT_LINE_H = 16
Spec.DIALOG_ACTIONS_H = 38
Spec.DIALOG_ACTIONS_BOTTOM = 12
Spec.DIALOG_ACTIONS_GAP = 8
Spec.DIALOG_BUTTON_ICON_W = 36
Spec.DIALOG_BUTTON_W = 110
Spec.DIALOG_BUTTON_H = 32
Spec.DIALOG_BUTTON_ICON_X = 10
Spec.DIALOG_FIT_MARGIN = 20
-- Colorpicker (modal 372px): padding 18; SV 160x160 em Y 46
-- (12 + 22 + 12); prévia/hex à direita (18 + 160 + 16 = 194, 148px
-- de largura); prévia 72px, hex em Y 130 (46 + 72 + 12) com 36px;
-- rótulos 17px; matiz em Y 243, opacidade em Y 269, alfa em Y 294;
-- sliders 324px de largura; cursor 10x10.
Spec.PICKER_PAD = 18
Spec.PICKER_SV_Y = 46
Spec.PICKER_SV_SIZE = 160
Spec.PICKER_GAP = 16
Spec.PICKER_PREVIEW_H = 72
Spec.PICKER_SIDE_W = 148
Spec.PICKER_HEX_H = 36
Spec.PICKER_CAPTION_H = 17
Spec.PICKER_HUE_CAPTION_Y = 218
Spec.PICKER_HUE_Y = 243
Spec.PICKER_OPACITY_Y = 269
Spec.PICKER_ALPHA_Y = 294
Spec.PICKER_SLIDER_W = 324
Spec.PICKER_DIALOG_H = 372
Spec.PICKER_CURSOR = 10
-- Ícones vetores (close/check): linha de 2px.
Spec.ICON_VECTOR_LINE_W = 2
-- Addon native: botão de ability 32px; rótulo de estado 40x20 a 10px
-- da borda direita.
Spec.NATIVE_BUTTON_H = 32
Spec.NATIVE_STATE_X = 10
Spec.NATIVE_STATE_W = 40
Spec.NATIVE_STATE_H = 20

local function fontFaceFamily(family)
  local ok, faces = pcall(function()
    return {
      body = Font.new(family, Enum.FontWeight.Regular),
      medium = Font.new(family, Enum.FontWeight.Medium),
      label = Font.new(family, Enum.FontWeight.SemiBold),
      strong = Font.new(family, Enum.FontWeight.Bold),
      black = Font.new(family, Enum.FontWeight.Heavy),
    }
  end)
  if ok and faces then
    return faces
  end
  return nil
end

-- Forward declaration: as funcoes dentro da tabela referenciam FontFamilies,
-- e o local so entraria em escopo depois do construtor sem isso.
local FontFamilies
local okLabel, semibold = pcall(function()
  return Font.new(Font.fromEnum(Enum.Font.Gotham).Family, Enum.FontWeight.SemiBold)
end)
FontFamilies = {
  Gotham = function()
    return {
      body = Enum.Font.Gotham,
      medium = Enum.Font.GothamMedium,
      label = okLabel and semibold or Enum.Font.GothamMedium,
      strong = Enum.Font.GothamBold,
      black = Enum.Font.GothamBlack,
    }
  end,
  Montserrat = function()
    return fontFaceFamily("rbxasset://fonts/families/Montserrat.json") or FontFamilies.Gotham()
  end,
  SourceSans = function()
    return fontFaceFamily("rbxasset://fonts/families/SourceSansPro.json") or FontFamilies.Gotham()
  end,
  BuilderSans = function()
    return fontFaceFamily("rbxasset://fonts/families/BuilderSans.json") or FontFamilies.Gotham()
  end,
}

Spec.fontFaceFamily = function(family)
  return fontFaceFamily(family) or FontFamilies.Gotham()
end

-- Resolve qualquer fonte aceita (Enum.Font, FontFace ou string "Gotham")
-- para um conjunto { body, medium, label, strong, black }.
-- Valor invalido ou indisponivel cai para Gotham. Uma funcao so, usada
-- por todos os componentes.
local resolvedFamilies = {}

function Spec.resolveFont(font)
  if type(font) == "table" and font.body and font.label then
    return font
  end
  if font == nil or font == Enum.Font.Gotham then
    return FontFamilies.Gotham()
  end
  if type(font) == "string" then
    if resolvedFamilies[font] then return resolvedFamilies[font] end
    local builder = FontFamilies[font]
    if builder then
      local ok, faces = pcall(builder)
      if ok and faces then
        resolvedFamilies[font] = faces
        return faces
      end
    end
    return FontFamilies.Gotham()
  end
  local fontType = nil
  pcall(function()
    fontType = typeof(font)
  end)
  -- Duck-typing: em ambientes sem typeof completo, um EnumItem tem
  -- Name + EnumType (ex.: Enum.Font.Gotham).
  if fontType == "EnumItem" or (type(font) == "table" and font.Name ~= nil and font.EnumType ~= nil) then
    -- Enum.Font.*: usa o proprio item em todos os pesos.
    return { body = font, medium = font, label = font, strong = font, black = font }
  end
  if fontType == "Font" or fontType == "FontFace" then
    return { body = font, medium = font, label = font, strong = font, black = font }
  end
  return FontFamilies.Gotham()
end

-- Aplica a fonte resolvida num TextLabel/TextButton/TextBox.
function Spec.applyFont(object, font, role)
  local faces = Spec.resolveFont(font)
  local face = faces[role or "body"] or faces.body
  local ok = pcall(function()
    if typeof(face) == "EnumItem" then
      object.Font = face
    else
      object.FontFace = face
    end
  end)
  if not ok then
    pcall(function()
      object.Font = Enum.Font.Gotham
    end)
  end
end

function Spec.applyTextRole(object, font)
  if not (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) then return end
  local role = object:GetAttribute("ExodusFontRole")
  if not role then
    role = object.Font == Enum.Font.GothamBold and "strong"
      or (object.Font == Enum.Font.GothamMedium and "label" or "body")
    object:SetAttribute("ExodusFontRole", role)
  end
  Spec.applyFont(object, font, role)
end

function Spec.textColor(object, defaultColor)
  local node = object
  local role = "ExodusTextColor_" .. object.Name:gsub("[^%w_]", "_")
  while node do
    local color = node:GetAttribute(role) or node:GetAttribute("ExodusTextColor")
    if typeof(color) == "Color3" then return color end
    node = node.Parent
  end
  return defaultColor
end

function Spec.refreshTextColor(object)
  if object:IsA("TextLabel") or object:IsA("TextBox") or object:IsA("TextButton") then
    object.TextColor3 = Spec.textColor(object, object.TextColor3)
  end
end

function Spec.setTextColor(root, color, role)
  if typeof(color) ~= "Color3" then return end
  if role ~= nil and (type(role) ~= "string" or not role:match("^[%w_]+$")) then return end
  root:SetAttribute(role and ("ExodusTextColor_" .. role) or "ExodusTextColor", color)
  Spec.refreshTextColor(root)
  for _, object in ipairs(root:GetDescendants()) do Spec.refreshTextColor(object) end
end

return Spec
