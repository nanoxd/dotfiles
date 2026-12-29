local mode_map = {
  ['COMMAND'] = '!',
  ['CONFIRM'] = 'Y?',
  ['EX'] = 'X',
  ['INSERT'] = 'I',
  ['MORE'] = 'M',
  ['NORMAL'] = 'N',
  ['O-PENDING'] = 'N?',
  ['REPLACE'] = 'R',
  ['S-BLOCK'] = 'SB',
  ['S-LINE'] = 'SL',
  ['SELECT'] = 'S',
  ['SHELL'] = 'SH',
  ['TERMINAL'] = 'T',
  ['V-BLOCK'] = 'VB',
  ['V-LINE'] = 'VL',
  ['V-REPLACE'] = 'VR',
  ['VISUAL'] = 'V',
}

local function word_count()
  if not vim.tbl_contains({ 'text', 'markdown', 'mdx' }, vim.bo.filetype) then return '' end
  local counts = vim.fn.wordcount()
  local words = counts.visual_words or counts.words
  return tostring(words) .. (words == 1 and ' word' or ' words')
end

local function place()
  local colPre = 'C:'
  local col = '%c'
  local linePre = ' L:'
  local line = '%l/%L'
  return string.format('%s%s%s%s', colPre, col, linePre, line)
end

-- adapted from https://www.reddit.com/r/neovim/comments/xy0tu1/cmdheight0_recording_macros_message/
local function show_macro_recording()
  local recording_register = vim.fn.reg_recording()
  if recording_register == '' then
    return ''
  else
    return '󰑋 ' .. recording_register
  end
end

local function window() return vim.api.nvim_win_get_number(0) end

return {
  'nvim-lualine/lualine.nvim',
  event = 'VeryLazy',
  dependencies = {
    'nvim-tree/nvim-web-devicons',
  },
  config = function()
    require('lualine').setup {
      options = {
        theme = 'auto',
        component_separators = { ' ', ' ' },
        section_separators = { left = '', right = '' },
        icons_enabled = true,
        disabled_filetypes = { statusline = { 'snacks_layout_box', 'snacks_picker_input', 'snacks_picker_list' } },
      },
      sections = {
        lualine_a = {
          {
            'mode',
            fmt = function(s) return mode_map[s] or s end,
          },
        },
        lualine_c = {
          { 'diagnostics', sources = { 'nvim_diagnostic' } },
          function() return '%=' end,
          {
            'filename',
            file_status = true,
            path = 0,
            shorting_target = 40,
            symbols = {
              modified = '󰐖', -- Text to show when the file is modified.
              readonly = '', -- Text to show when the file is non-modifiable or readonly.
              unnamed = '[No Name]', -- Text to show for unnamed buffers.
              newfile = '[New]', -- Text to show for new created file before first writting
            },
          },
          {
            word_count,
            color = { fg = '#16161D', bg = '#DCD7BA' },
            separator = { left = '', right = '' },
            cond = function() return word_count() ~= '' end,
          },
          {
            'searchcount',
          },
          {
            'selectioncount',
          },
          {
            show_macro_recording,
            color = { fg = '#16161D', bg = '#FF5D62' },
            separator = { left = '', right = '' },
          },
        },
        lualine_x = {
          -- Say which machine this is when editing over SSH.
          {
            'hostname',
            cond = function() return vim.env.SSH_CONNECTION ~= nil end,
          },
          {
            'fileformat',
            icons_enabled = true,
            symbols = {
              unix = 'LF',
              dos = 'CRLF',
              mac = 'CR',
            },
          },
        },
        lualine_y = {},
        lualine_z = {
          { place, padding = { left = 1, right = 1 } },
        },
      },
      inactive_sections = {
        lualine_a = { { window, color = { fg = '#26ffbb', bg = '#282828' } } },
        lualine_b = {
          {
            'diff',
            diff_color = {
              added = { fg = '#a7c080' },
              modified = { fg = '#ffdf1b' },
              removed = { fg = '#ff6666' },
            },
          },
        },
        lualine_c = {
          function() return '%=' end,
          {
            'filename',
            path = 1,
            shorting_target = 40,
            symbols = {
              modified = '󰐖', -- Text to show when the file is modified.
              readonly = '', -- Text to show when the file is non-modifiable or readonly.
              unnamed = '[No Name]', -- Text to show for unnamed buffers.
              newfile = '[New]', -- Text to show for new created file before first writting
            },
          },
        },
        lualine_x = {
          { place, padding = { left = 1, right = 1 } },
        },
        lualine_y = {},
        lualine_z = {},
      },
    }
  end,
}
