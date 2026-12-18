-- Icons
-- File and filetype icons, also standing in for nvim-web-devicons.
-- Adapted from LazyVim 16.0.3 lua/lazyvim/plugins/ui.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> mini.icons          [icons]

return {
  -- mini.icons [icons]
  -- https://github.com/nvim-mini/mini.icons
  {
    "nvim-mini/mini.icons",
    lazy = true,
    opts = {
      file = {
        [".keep"] = { glyph = "\u{f02a2}", hl = "MiniIconsGrey" },
        ["devcontainer.json"] = { glyph = "\u{f4b7}", hl = "MiniIconsAzure" },
      },
      filetype = {
        dotenv = { glyph = "\u{eb52}", hl = "MiniIconsYellow" },
      },
    },
    init = function()
      -- plugins asking for nvim-web-devicons get mini.icons instead
      package.preload["nvim-web-devicons"] = function()
        require("mini.icons").mock_nvim_web_devicons()
        return package.loaded["nvim-web-devicons"]
      end
    end,
  },
}
