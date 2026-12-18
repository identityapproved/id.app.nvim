-- Gentoo
-- Syntax and ftplugins for ebuilds and eclasses. Their treesitter parser
-- (bash) is registered in treesitter.lua.

--    Sections:
--      -> gentoo-syntax       [ebuild syntax]

return {
  -- gentoo-syntax [ebuild syntax]
  -- https://github.com/gentoo/gentoo-syntax
  -- NOTE: eager as before the restyle; lazy.nvim also sources ftdetect of
  -- lazy plugins, so `ft` alone would likely do.
  { "gentoo/gentoo-syntax", ft = { "ebuild", "eclass" }, lazy = false },
}
