-- Docs
-- Offline documentation browser (DevDocs sets).
-- NOTE: the first `:DevDocs install` needs network; afterwards the docs
-- live under stdpath("data") and are browsed offline as markdown.
-- `:DevDocs install` lists the names (python needs the version suffix,
-- e.g. python~3.13). Loads on first use: at startup ensure_installed
-- re-extracted python~3.13 on every launch.

--    Sections:
--      -> devdocs.nvim        [offline docs]

return {
  -- devdocs.nvim [offline docs]
  -- https://github.com/maskudo/devdocs.nvim
  {
    "maskudo/devdocs.nvim",
    dependencies = { "folke/snacks.nvim" },
    cmd = { "DevDocs" },
    opts = {
      ensure_installed = { "python~3.13", "html", "http" },
    },
  },
}
