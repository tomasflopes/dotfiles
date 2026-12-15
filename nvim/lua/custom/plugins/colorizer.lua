return {
  'catgoose/nvim-colorizer.lua', -- maintained fork of norcalli/nvim-colorizer.lua
  name = 'colorizer-catgoose', -- own folder, so it doesn't clash with an installed copy of the original
  event = { 'BufReadPre', 'BufNewFile' },
  config = function()
    require('colorizer').setup {
      options = { parsers = { css = true } }, -- names, hex codes, rgb() and hsl()
    }
  end,
}
