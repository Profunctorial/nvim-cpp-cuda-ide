-- NVIDIA C++ / CUDA Colorscheme for Neovim
-- Built around NVIDIA's official brand palette (#76B900 on deep dark charcoal)
-- with high-contrast semantic syntax highlighting tailored for C++20 & CUDA.

vim.cmd 'highlight clear'
if vim.fn.exists 'syntax_on' == 1 then
  vim.cmd 'syntax reset'
end

vim.o.termguicolors = true
vim.o.background = 'dark'
vim.g.colors_name = 'nvidia'

local c = {
  -- Surfaces
  bg = '#0F1112',
  bg_dark = '#0A0C0D',
  bg_float = '#15181A',
  bg_highlight = '#1B2023',
  bg_visual = '#243614',
  bg_search = '#365214',
  bg_incsearch = '#76B900',
  bg_pmenu_sel = '#233117',
  border = '#2B3237',

  -- Foreground & Neutrals
  fg = '#E6EDF3',
  fg_dark = '#B0BAC4',
  fg_muted = '#7D8792',
  comment = '#636E7B',
  gutter = '#464F57',
  nontext = '#2E363C',

  -- NVIDIA Brand Greens
  nv_green = '#76B900',       -- Official NVIDIA Green (CUDA qualifiers, macros, UI accents)
  nv_lime = '#9BE028',        -- Brighter NVIDIA lime (keywords, control flow)
  nv_green_bright = '#A9F030',
  nv_green_dim = '#4B7500',

  -- C++ / CUDA Semantic Accents
  blue = '#6CB6FF',           -- Functions & kernels
  cyan = '#4FD1C5',           -- Types & classes
  teal = '#5EEAD4',           -- Built-in GPU vars (threadIdx, blockIdx, blockDim, gridDim)
  sky = '#9CDCFE',            -- Struct fields & properties
  gold = '#E8C98D',           -- Function parameters
  amber = '#E5C07B',          -- Strings
  orange = '#FF9E64',         -- Numbers, booleans, constants
  purple = '#C594F9',         -- Special / escape / namespaces
  red = '#F85149',            -- Errors / deletes
  warn = '#E3B341',           -- Warnings
  info = '#58A6FF',           -- Info

  -- Diff & Git backgrounds
  diff_add = '#172914',
  diff_change = '#1A2433',
  diff_delete = '#2D1418',
  diff_text = '#243854',
}

local function hl(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- ============================================================================
-- Core Editor UI
-- ============================================================================
hl('Normal', { fg = c.fg, bg = c.bg })
hl('NormalNC', { fg = c.fg, bg = c.bg })
hl('NormalFloat', { fg = c.fg, bg = c.bg_float })
hl('FloatBorder', { fg = c.nv_green, bg = c.bg_float })
hl('FloatTitle', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('Cursor', { fg = c.bg_dark, bg = c.nv_green })
hl('lCursor', { fg = c.bg_dark, bg = c.nv_green })
hl('CursorLine', { bg = c.bg_highlight })
hl('CursorColumn', { bg = c.bg_highlight })
hl('ColorColumn', { bg = c.bg_float })
hl('LineNr', { fg = c.gutter })
hl('CursorLineNr', { fg = c.nv_green, bold = true })
hl('SignColumn', { fg = c.gutter, bg = c.bg })
hl('FoldColumn', { fg = c.gutter, bg = c.bg })
hl('Folded', { fg = c.fg_muted, bg = c.bg_float })
hl('WinSeparator', { fg = c.border })
hl('VertSplit', { fg = c.border })
hl('StatusLine', { fg = c.fg, bg = c.bg_float })
hl('StatusLineNC', { fg = c.fg_muted, bg = c.bg_dark })
hl('TabLine', { fg = c.fg_muted, bg = c.bg_dark })
hl('TabLineFill', { bg = c.bg_dark })
hl('TabLineSel', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('WinBar', { fg = c.fg_dark, bg = c.bg })
hl('WinBarNC', { fg = c.fg_muted, bg = c.bg })

hl('Visual', { bg = c.bg_visual })
hl('VisualNOS', { bg = c.bg_visual })
hl('Search', { fg = c.fg, bg = c.bg_search })
hl('IncSearch', { fg = c.bg_dark, bg = c.bg_incsearch, bold = true })
hl('CurSearch', { fg = c.bg_dark, bg = c.nv_green_bright, bold = true })
hl('Substitute', { fg = c.bg_dark, bg = c.orange, bold = true })
hl('MatchParen', { fg = c.nv_green_bright, bg = c.bg_visual, bold = true })

hl('Pmenu', { fg = c.fg, bg = c.bg_float })
hl('PmenuSel', { fg = c.fg, bg = c.bg_pmenu_sel, bold = true })
hl('PmenuSbar', { bg = c.bg_highlight })
hl('PmenuThumb', { bg = c.nv_green_dim })

hl('NonText', { fg = c.nontext })
hl('Whitespace', { fg = c.nontext })
hl('SpecialKey', { fg = c.nontext })
hl('EndOfBuffer', { fg = c.bg })
hl('Conceal', { fg = c.fg_muted })
hl('Directory', { fg = c.blue, bold = true })
hl('Title', { fg = c.nv_green, bold = true })
hl('Question', { fg = c.nv_green })
hl('MoreMsg', { fg = c.nv_green })
hl('ModeMsg', { fg = c.nv_green, bold = true })
hl('WarningMsg', { fg = c.warn })
hl('ErrorMsg', { fg = c.red, bold = true })
hl('QuickFixLine', { bg = c.bg_visual, bold = true })

hl('DiffAdd', { bg = c.diff_add })
hl('DiffChange', { bg = c.diff_change })
hl('DiffDelete', { fg = c.red, bg = c.diff_delete })
hl('DiffText', { bg = c.diff_text })

-- ============================================================================
-- Standard Syntax Groups (with italics preserved on keywords & modifiers)
-- ============================================================================
hl('Comment', { fg = c.comment })
hl('Constant', { fg = c.orange })
hl('String', { fg = c.amber })
hl('Character', { fg = c.amber })
hl('Number', { fg = c.orange })
hl('Boolean', { fg = c.orange, bold = true })
hl('Float', { fg = c.orange })

hl('Identifier', { fg = c.fg })
hl('Function', { fg = c.blue })

hl('Statement', { fg = c.nv_lime, italic = true })
hl('Conditional', { fg = c.nv_lime, italic = true })
hl('Repeat', { fg = c.nv_lime, italic = true })
hl('Label', { fg = c.nv_lime })
hl('Operator', { fg = c.fg_dark })
hl('Keyword', { fg = c.nv_lime, italic = true })
hl('Exception', { fg = c.nv_lime, italic = true })

hl('PreProc', { fg = c.nv_green })
hl('Include', { fg = c.nv_green, italic = true })
hl('Define', { fg = c.nv_green, bold = true })
hl('Macro', { fg = c.nv_green, bold = true })
hl('PreCondit', { fg = c.nv_green, italic = true })

hl('Type', { fg = c.cyan })
hl('StorageClass', { fg = c.nv_green, italic = true })
hl('Structure', { fg = c.cyan })
hl('Typedef', { fg = c.cyan })

hl('Special', { fg = c.purple })
hl('SpecialChar', { fg = c.purple })
hl('Tag', { fg = c.nv_green })
hl('Delimiter', { fg = c.fg_muted })
hl('SpecialComment', { fg = c.fg_muted, italic = true })
hl('Debug', { fg = c.orange })

hl('Underlined', { underline = true })
hl('Bold', { bold = true })
hl('Italic', { italic = true })
hl('Error', { fg = c.red })
hl('Todo', { fg = c.bg_dark, bg = c.nv_green, bold = true })

-- ============================================================================
-- Treesitter Highlights (C++ / CUDA / CMake / Lua / Markdown)
-- ============================================================================
hl('@comment', { link = 'Comment' })
hl('@comment.documentation', { fg = c.fg_muted })
hl('@comment.todo', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('@comment.warning', { fg = c.bg_dark, bg = c.warn, bold = true })
hl('@comment.error', { fg = c.fg, bg = c.red, bold = true })
hl('@comment.note', { fg = c.bg_dark, bg = c.info, bold = true })

hl('@keyword', { fg = c.nv_lime, italic = true })
hl('@keyword.coroutine', { fg = c.nv_lime, italic = true })
hl('@keyword.function', { fg = c.nv_lime, italic = true })
hl('@keyword.operator', { fg = c.nv_lime, italic = true })
hl('@keyword.import', { fg = c.nv_green, italic = true })
hl('@keyword.type', { fg = c.nv_lime, italic = true })
hl('@keyword.modifier', { fg = c.nv_green, italic = true, bold = true })
hl('@keyword.repeat', { fg = c.nv_lime, italic = true })
hl('@keyword.return', { fg = c.nv_lime, italic = true })
hl('@keyword.conditional', { fg = c.nv_lime, italic = true })
hl('@keyword.directive', { fg = c.nv_green })
hl('@keyword.directive.define', { fg = c.nv_green, bold = true })
hl('@type.qualifier', { fg = c.nv_green, italic = true })

hl('@type', { fg = c.cyan })
hl('@type.builtin', { fg = c.cyan })
hl('@type.definition', { fg = c.cyan, bold = true })
hl('@module', { fg = c.purple })
hl('@namespace', { fg = c.purple })

hl('@function', { fg = c.blue })
hl('@function.call', { fg = c.blue })
hl('@function.builtin', { fg = c.blue, bold = true })
hl('@function.method', { fg = c.blue })
hl('@function.method.call', { fg = c.blue })
hl('@function.macro', { fg = c.nv_green, bold = true })
hl('@constructor', { fg = c.cyan })

hl('@variable', { fg = c.fg })
hl('@variable.builtin', { fg = c.teal })
hl('@variable.parameter', { fg = c.gold })
hl('@variable.member', { fg = c.sky })
hl('@property', { fg = c.sky })

hl('@constant', { fg = c.orange })
hl('@constant.builtin', { fg = c.orange, bold = true })
hl('@constant.macro', { fg = c.nv_green, bold = true })
hl('@string', { fg = c.amber })
hl('@string.escape', { fg = c.purple })
hl('@string.special', { fg = c.purple })
hl('@character', { fg = c.amber })
hl('@number', { fg = c.orange })
hl('@number.float', { fg = c.orange })
hl('@boolean', { fg = c.orange, bold = true })

hl('@operator', { fg = c.fg_dark })
hl('@punctuation.delimiter', { fg = c.fg_muted })
hl('@punctuation.bracket', { fg = c.fg_dark })
hl('@punctuation.special', { fg = c.nv_green })

hl('@markup.heading', { fg = c.nv_green, bold = true })
hl('@markup.strong', { bold = true })
hl('@markup.italic', { italic = true })
hl('@markup.emphasis', { italic = true })
hl('@markup.raw', { fg = c.amber })
hl('@markup.link', { fg = c.blue, underline = true })

-- ============================================================================
-- LSP Semantic Tokens (clangd C++ & CUDA precision)
-- ============================================================================
hl('@lsp.type.keyword', { fg = c.nv_lime, italic = true })
hl('@lsp.type.modifier', { fg = c.nv_green, italic = true, bold = true })
hl('@lsp.type.macro', { fg = c.nv_green, bold = true })
hl('@lsp.type.function', { fg = c.blue })
hl('@lsp.type.method', { fg = c.blue })
hl('@lsp.type.class', { fg = c.cyan })
hl('@lsp.type.struct', { fg = c.cyan })
hl('@lsp.type.enum', { fg = c.cyan })
hl('@lsp.type.enumMember', { fg = c.orange })
hl('@lsp.type.typeParameter', { fg = c.teal, italic = true })
hl('@lsp.type.namespace', { fg = c.purple })
hl('@lsp.type.parameter', { fg = c.gold })
hl('@lsp.type.property', { fg = c.sky })
hl('@lsp.type.variable', { fg = c.fg })
-- CUDA built-ins like threadIdx, blockIdx, blockDim, gridDim
hl('@lsp.typemod.variable.defaultLibrary', { fg = c.teal, bold = true })
hl('@lsp.typemod.function.defaultLibrary', { fg = c.blue })
hl('@lsp.typemod.keyword.async', { fg = c.nv_lime, italic = true })
hl('@lsp.typemod.keyword.injected', { fg = c.nv_lime, italic = true })

-- LSP Diagnostics & References
hl('DiagnosticError', { fg = c.red })
hl('DiagnosticWarn', { fg = c.warn })
hl('DiagnosticInfo', { fg = c.info })
hl('DiagnosticHint', { fg = c.nv_green })
hl('DiagnosticOk', { fg = c.nv_green })
hl('DiagnosticVirtualTextError', { fg = c.red, bg = '#241416' })
hl('DiagnosticVirtualTextWarn', { fg = c.warn, bg = '#241E12' })
hl('DiagnosticVirtualTextInfo', { fg = c.info, bg = '#131E29' })
hl('DiagnosticVirtualTextHint', { fg = c.nv_green, bg = '#182311' })
hl('DiagnosticUnderlineError', { undercurl = true, sp = c.red })
hl('DiagnosticUnderlineWarn', { undercurl = true, sp = c.warn })
hl('DiagnosticUnderlineInfo', { undercurl = true, sp = c.info })
hl('DiagnosticUnderlineHint', { undercurl = true, sp = c.nv_green })

hl('LspReferenceText', { bg = '#1F262A' })
hl('LspReferenceRead', { bg = '#1F262A' })
hl('LspReferenceWrite', { bg = '#263418' })
hl('LspSignatureActiveParameter', { fg = c.nv_green_bright, bold = true, underline = true })
hl('LspInlayHint', { fg = '#5E6A75', bg = '#14181A', italic = true })

-- ============================================================================
-- IDE Plugins (Telescope, Neo-tree, Trouble, Blink, Mini, Gitsigns, DAP, Which-Key)
-- ============================================================================
-- Telescope
hl('TelescopeNormal', { fg = c.fg, bg = c.bg_dark })
hl('TelescopeBorder', { fg = c.border, bg = c.bg_dark })
hl('TelescopePromptNormal', { fg = c.fg, bg = c.bg_float })
hl('TelescopePromptBorder', { fg = c.nv_green, bg = c.bg_float })
hl('TelescopePromptTitle', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('TelescopeResultsTitle', { fg = c.fg_dark, bg = c.bg_dark })
hl('TelescopePreviewTitle', { fg = c.bg_dark, bg = c.cyan, bold = true })
hl('TelescopeSelection', { bg = c.bg_visual, bold = true })
hl('TelescopeSelectionCaret', { fg = c.nv_green, bg = c.bg_visual })
hl('TelescopeMatching', { fg = c.nv_green_bright, bold = true })

-- Neo-tree
hl('NeoTreeNormal', { fg = c.fg_dark, bg = c.bg_dark })
hl('NeoTreeNormalNC', { fg = c.fg_dark, bg = c.bg_dark })
hl('NeoTreeDirectoryIcon', { fg = c.nv_green })
hl('NeoTreeDirectoryName', { fg = c.fg })
hl('NeoTreeRootName', { fg = c.nv_green, bold = true })
hl('NeoTreeGitAdded', { fg = c.nv_green })
hl('NeoTreeGitModified', { fg = c.warn })
hl('NeoTreeGitDeleted', { fg = c.red })
hl('NeoTreeCursorLine', { bg = c.bg_highlight })

-- Treesitter Context
hl('TreesitterContext', { bg = c.bg_float })
hl('TreesitterContextLineNumber', { fg = c.nv_green, bg = c.bg_float })
hl('TreesitterContextBottom', { underline = true, sp = c.border })

-- Gitsigns
hl('GitSignsAdd', { fg = c.nv_green })
hl('GitSignsChange', { fg = c.info })
hl('GitSignsDelete', { fg = c.red })

-- Mini Statusline
hl('MiniStatuslineModeNormal', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('MiniStatuslineModeInsert', { fg = c.bg_dark, bg = c.blue, bold = true })
hl('MiniStatuslineModeVisual', { fg = c.bg_dark, bg = c.amber, bold = true })
hl('MiniStatuslineModeReplace', { fg = c.fg, bg = c.red, bold = true })
hl('MiniStatuslineModeCommand', { fg = c.bg_dark, bg = c.cyan, bold = true })
hl('MiniStatuslineDevinfo', { fg = c.fg_dark, bg = c.bg_highlight })
hl('MiniStatuslineFilename', { fg = c.fg, bg = c.bg_float })
hl('MiniStatuslineFileinfo', { fg = c.fg_dark, bg = c.bg_highlight })

-- Which-Key
hl('WhichKey', { fg = c.nv_green, bold = true })
hl('WhichKeyGroup', { fg = c.cyan })
hl('WhichKeyDesc', { fg = c.fg })
hl('WhichKeySeparator', { fg = c.gutter })
hl('WhichKeyFloat', { bg = c.bg_float })

-- Blink.cmp
hl('BlinkCmpMenu', { fg = c.fg, bg = c.bg_float })
hl('BlinkCmpMenuBorder', { fg = c.border, bg = c.bg_float })
hl('BlinkCmpMenuSelection', { bg = c.bg_pmenu_sel, bold = true })
hl('BlinkCmpDoc', { fg = c.fg, bg = c.bg_float })
hl('BlinkCmpDocBorder', { fg = c.nv_green_dim, bg = c.bg_float })
hl('BlinkCmpLabelMatch', { fg = c.nv_green_bright, bold = true })
hl('BlinkCmpKindKeyword', { fg = c.nv_lime, italic = true })
hl('BlinkCmpKindFunction', { fg = c.blue })
hl('BlinkCmpKindMethod', { fg = c.blue })
hl('BlinkCmpKindClass', { fg = c.cyan })
hl('BlinkCmpKindStruct', { fg = c.cyan })
hl('BlinkCmpKindVariable', { fg = c.fg })
hl('BlinkCmpKindField', { fg = c.sky })
hl('BlinkCmpKindConstant', { fg = c.orange })
hl('BlinkCmpKindSnippet', { fg = c.purple })

-- Trouble
hl('TroubleNormal', { fg = c.fg, bg = c.bg_dark })
hl('TroubleNormalNC', { fg = c.fg, bg = c.bg_dark })

-- nvim-dap & dap-ui
hl('DapBreak', { fg = c.red })
hl('DapStop', { fg = c.nv_green_bright })
hl('DapStoppedLine', { bg = '#1F2F12' })
hl('DapUIScope', { fg = c.nv_green, bold = true })
hl('DapUIType', { fg = c.cyan })
hl('DapUIModifiedValue', { fg = c.nv_green_bright, bold = true })
hl('DapUIDecoration', { fg = c.nv_green })
hl('DapUIThread', { fg = c.nv_green })
hl('DapUIStoppedThread', { fg = c.nv_green_bright, bold = true })
hl('DapUISource', { fg = c.purple })
hl('DapUILineNumber', { fg = c.nv_green })
hl('DapUIFloatBorder', { fg = c.nv_green })
hl('DapUIWatchesEmpty', { fg = c.red })
hl('DapUIWatchesValue', { fg = c.nv_green })
hl('DapUIWatchesError', { fg = c.red })
hl('DapUIBreakpointsPath', { fg = c.cyan })
hl('DapUIBreakpointsInfo', { fg = c.nv_green })
hl('DapUIBreakpointsCurrentLine', { fg = c.nv_green_bright, bold = true })
hl('NvimDapVirtualText', { fg = c.teal, bg = '#132022', italic = true })
hl('NvimDapVirtualTextChanged', { fg = c.nv_green_bright, bg = '#1C2B10', bold = true, italic = true })
hl('NvimDapVirtualTextError', { fg = c.red, bg = '#241416', bold = true })
hl('NvimDapVirtualTextInfo', { fg = c.info, bg = '#131E29' })

-- Indent Blankline (VS Code indent guides + active scope)
hl('IblIndent', { fg = '#1E2428' })
hl('IblScope', { fg = c.nv_green_dim })

-- nvim-ufo Code Folding badge
hl('UfoFoldedEllipsis', { fg = c.nv_green, bg = c.bg_float, bold = true })

-- Dropbar Breadcrumbs
hl('DropBarMenuNormalFloat', { fg = c.fg, bg = c.bg_float })
hl('DropBarMenuHoverEntry', { bg = c.bg_visual, bold = true })
hl('DropBarMenuHoverIcon', { fg = c.nv_green_bright, bg = c.bg_visual })
hl('DropBarCurrentContext', { fg = c.nv_green, bold = true })

-- Overseer Task Status
hl('OverseerRUNNING', { fg = c.blue, bold = true })
hl('OverseerSUCCESS', { fg = c.nv_green, bold = true })
hl('OverseerFAILURE', { fg = c.red, bold = true })
hl('OverseerCANCELED', { fg = c.warn })

-- GrugFar Search & Replace
hl('GrugFarResultsHeader', { fg = c.nv_green, bold = true })
hl('GrugFarResultsMatch', { fg = c.bg_dark, bg = c.nv_green_bright, bold = true })
hl('GrugFarResultsMatchAdded', { fg = c.nv_green_bright, bg = c.diff_add, bold = true })
hl('GrugFarResultsMatchRemoved', { fg = c.red, bg = c.diff_delete, strikethrough = true })

-- Flash.nvim jump labels
hl('FlashLabel', { fg = c.bg_dark, bg = c.nv_green_bright, bold = true })
hl('FlashMatch', { fg = c.fg, bg = c.bg_search })
hl('FlashCurrent', { fg = c.bg_dark, bg = c.cyan, bold = true })
hl('FlashBackdrop', { fg = c.comment })

-- Neotest unit test runner
hl('NeotestPassed', { fg = c.nv_green, bold = true })
hl('NeotestFailed', { fg = c.red, bold = true })
hl('NeotestRunning', { fg = c.warn, bold = true })
hl('NeotestSkipped', { fg = c.fg_muted })
hl('NeotestFile', { fg = c.cyan, bold = true })
hl('NeotestNamespace', { fg = c.purple })
hl('NeotestFocused', { bg = c.bg_visual, bold = true })

-- Git Conflict markers
hl('GitConflictCurrent', { bg = '#172914' })
hl('GitConflictCurrentLabel', { fg = c.bg_dark, bg = c.nv_green, bold = true })
hl('GitConflictIncoming', { bg = '#132235' })
hl('GitConflictIncomingLabel', { fg = c.bg_dark, bg = c.blue, bold = true })
hl('GitConflictAncestor', { bg = '#241E12' })
hl('GitConflictAncestorLabel', { fg = c.bg_dark, bg = c.warn, bold = true })

-- ============================================================================
-- Embedded Terminal ANSI Palette (synced with Alacritty)
-- ============================================================================
vim.g.terminal_color_0 = '#161A1D'
vim.g.terminal_color_1 = '#F85149'
vim.g.terminal_color_2 = '#76B900'
vim.g.terminal_color_3 = '#E3B341'
vim.g.terminal_color_4 = '#6CB6FF'
vim.g.terminal_color_5 = '#C594F9'
vim.g.terminal_color_6 = '#4FD1C5'
vim.g.terminal_color_7 = '#C9D1D9'
vim.g.terminal_color_8 = '#58626B'
vim.g.terminal_color_9 = '#FF7B72'
vim.g.terminal_color_10 = '#9BE028'
vim.g.terminal_color_11 = '#F2CC60'
vim.g.terminal_color_12 = '#9CDCFE'
vim.g.terminal_color_13 = '#D2A8FF'
vim.g.terminal_color_14 = '#5EEAD4'
vim.g.terminal_color_15 = '#FFFFFF'
