-- <C-h/j/k/l> moves between nvim windows and, at the edge, on to the next tmux pane.
-- The other half is the `is_vim` block in ~/.tmux.conf.
return {
  'christoomey/vim-tmux-navigator',
  cmd = { 'TmuxNavigateLeft', 'TmuxNavigateDown', 'TmuxNavigateUp', 'TmuxNavigateRight' },
  init = function()
    -- The default mappings also take <C-\> (our terminal) and break <C-l> inside a terminal buffer
    vim.g.tmux_navigator_no_mappings = 1
  end,
  keys = {
    { '<C-h>', '<cmd>TmuxNavigateLeft<cr>', desc = 'Move focus to the left window' },
    { '<C-j>', '<cmd>TmuxNavigateDown<cr>', desc = 'Move focus to the lower window' },
    { '<C-k>', '<cmd>TmuxNavigateUp<cr>', desc = 'Move focus to the upper window' },
    { '<C-l>', '<cmd>TmuxNavigateRight<cr>', desc = 'Move focus to the right window' },
  },
}
