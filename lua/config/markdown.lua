-- Markdown
-- Buffer helpers for markdown notes: typography cleanup on save, gf with
-- #heading anchors, and inserting relative file links.

--    Functions:
--      -> normalize_typography - smart quotes, dashes, odd spaces to ASCII
--      -> gf_with_anchor       - gf that also jumps to file#heading
--      -> insert_file_link     - pick a file, insert a relative link

local M = {}

-- NOTE: Lua patterns are byte-oriented: a [class] holding multi-byte UTF-8
-- chars matches single bytes and corrupts non-ASCII text (the second byte
-- of "\195\147" O-acute is also the second byte of the en dash). Every
-- entry must be a single literal string, never a character class.
-- Invisible characters use decimal byte escapes so they stay visible.
local replacements = {
  { "\226\128\156", '"' }, -- U+201C left double quote
  { "\226\128\157", '"' }, -- U+201D right double quote
  { "\226\128\158", '"' }, -- U+201E double low-9 quote
  { "\226\128\159", '"' }, -- U+201F double high-reversed-9 quote
  { "\194\171", '"' }, -- U+00AB left guillemet
  { "\194\187", '"' }, -- U+00BB right guillemet
  { "\226\128\152", "'" }, -- U+2018 left single quote
  { "\226\128\153", "'" }, -- U+2019 right single quote
  { "\226\128\154", "'" }, -- U+201A single low-9 quote
  { "\226\128\155", "'" }, -- U+201B single high-reversed-9 quote
  { "\226\128\185", "'" }, -- U+2039 single left guillemet
  { "\226\128\186", "'" }, -- U+203A single right guillemet
  { "\226\128\147", "-" }, -- U+2013 en dash
  { "\226\128\148", "-" }, -- U+2014 em dash
  { "\226\128\149", "-" }, -- U+2015 horizontal bar
  { "\226\136\146", "-" }, -- U+2212 minus sign
  { "\226\128\166", "..." }, -- U+2026 ellipsis
  { "\194\160", " " }, -- U+00A0 no-break space
  { "\226\128\135", " " }, -- U+2007 figure space
  { "\226\128\175", " " }, -- U+202F narrow no-break space
  { "\226\129\159", " " }, -- U+205F medium mathematical space
  { "\227\128\128", " " }, -- U+3000 ideographic space
  { "\226\128\144", "-" }, -- U+2010 hyphen
  { "\226\128\145", "-" }, -- U+2011 non-breaking hyphen
  { "\226\128\146", "-" }, -- U+2012 figure dash
  { "\194\173", "" }, -- U+00AD soft hyphen
  { "\226\128\139", "" }, -- U+200B zero-width space
  { "\226\128\140", "" }, -- U+200C zero-width non-joiner
  { "\226\128\141", "" }, -- U+200D zero-width joiner
  { "\226\129\160", "" }, -- U+2060 word joiner
}

--- Apply the replacement table to a prose segment.
--- @param segment string
--- @return string
local function normalize_prose(segment)
  for _, r in ipairs(replacements) do
    segment = segment:gsub(r[1], r[2])
  end
  return segment
end

--- Normalize a line outside inline code spans.
--- @param line string
--- @return string
local function normalize_inline_code_aware(line)
  local out = {}
  local i = 1
  local code_delim = nil

  while i <= #line do
    local tick_start, tick_end = line:find("`+", i)
    if not tick_start then
      table.insert(out, normalize_prose(line:sub(i)))
      break
    end

    if tick_start > i then
      table.insert(out, normalize_prose(line:sub(i, tick_start - 1)))
    end

    local ticks = line:sub(tick_start, tick_end)
    table.insert(out, ticks)
    if code_delim == ticks then
      code_delim = nil
    elseif code_delim == nil then
      code_delim = ticks
    end
    i = tick_end + 1

    if code_delim then
      local code_start, code_end = line:find(vim.pesc(code_delim), i)
      if code_start then
        table.insert(out, line:sub(i, code_end))
        i = code_end + 1
        code_delim = nil
      else
        table.insert(out, line:sub(i))
        break
      end
    end
  end

  return table.concat(out)
end

--- Turn a leading "* " bullet into "- ".
--- @param line string
--- @return string
local function normalize_bullet_prefix(line)
  local normalized = line:gsub("^(%s*)%*%s+", "%1- ", 1)
  return normalized
end

--- Replace smart quotes, dashes and odd spaces with ASCII outside code
--- fences and inline code, and "* " bullets with "- ".
--- @param bufnr integer
function M.normalize_typography(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local in_fence = false
  -- NOTE: replace only changed lines. One set_lines(0, -1) churns every
  -- sign/extmark during BufWritePre and can trip the signcols assertion
  -- (decoration.c) while gitsigns is active.
  for idx, line in ipairs(lines) do
    if line:match("^%s*([`~][`~][`~]+)") then
      in_fence = not in_fence
    elseif not in_fence then
      local normalized =
        normalize_bullet_prefix(normalize_inline_code_aware(line))
      if normalized ~= line then
        vim.api.nvim_buf_set_lines(bufnr, idx - 1, idx, false, { normalized })
      end
    end
  end
end

--- gf that understands file#heading and jumps to the heading.
function M.gf_with_anchor()
  local cfile = vim.fn.expand("<cfile>")
  if cfile == nil or cfile == "" then
    vim.cmd("normal! gf")
    return
  end

  local file, anchor = cfile:match("^(.-)#(.+)$")
  if not file then file = cfile end

  local base_dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h")
  local target = file
  if file:sub(1, 1) ~= "/" then target = vim.fs.joinpath(base_dir, file) end

  vim.cmd("edit " .. vim.fn.fnameescape(target))

  if anchor and anchor ~= "" then
    anchor = anchor:gsub("%%20", " "):gsub("-", " ")
    vim.fn.search("^#+\\s\\+.*" .. vim.fn.escape(anchor, "\\/.*$^~[]"), "W")
  end
end

--- Relative path from a directory to a file.
--- @param from_dir string
--- @param to_path string
--- @return string
local function relative_path(from_dir, to_path)
  local from_parts =
    vim.split(vim.fs.normalize(from_dir), "/", { trimempty = true })
  local to_parts =
    vim.split(vim.fs.normalize(to_path), "/", { trimempty = true })

  local i = 1
  while i <= #from_parts and i <= #to_parts and from_parts[i] == to_parts[i] do
    i = i + 1
  end

  local rel = {}
  for _ = i, #from_parts do
    table.insert(rel, "..")
  end
  for j = i, #to_parts do
    table.insert(rel, to_parts[j])
  end

  if #rel == 0 then return "." end
  return table.concat(rel, "/")
end

--- Pick a file with fzf-lua and insert a relative markdown link to it.
--- @param bufnr integer buffer the link is inserted into
function M.insert_file_link(bufnr)
  require("fzf-lua").files({
    file_icons = false,
    git_icons = false,
    hidden = true,
    no_ignore = true,
    actions = {
      ["default"] = function(selected)
        local entry = selected[1]
        if not entry or entry == "" then return end
        local absolute = vim.fn.fnamemodify(tostring(entry), ":p")
        local current_dir =
          vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":p:h")
        local relative = relative_path(current_dir, absolute):gsub(" ", "%%20")
        local name = vim.fn.fnamemodify(absolute, ":t")
        if name:sub(-3) == ".md" then name = name:sub(1, -4) end
        vim.api.nvim_put(
          { string.format("[%s](%s)", name, relative) },
          "c",
          true,
          true
        )
      end,
    },
  })
end

return M
