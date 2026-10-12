-- sidenotes.lua — per-file notes vault, Obsidian-compatible.
--
-- Layout:
--   ~/notes/files/<path-with-slashes>.md   sidecar note for a source file
--   ~/notes/journal/YYYY-MM-DD.md          daily journal (blogs, ideas)
--
-- The vault is plain markdown in a git repo, so Obsidian (and its
-- Excalidraw plugin for the pen) edits the exact same files from nvim.
-- A systemd user timer auto-commits the vault every 10 minutes.

local M = {}

M.vault = vim.fn.expand("~/notes")
M.files_dir = M.vault .. "/files"
M.journal_dir = M.vault .. "/journal"
M.width = 48

local function ensure_parent(path)
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
end

-- ~/dev/proj/src/auth.rs -> ~/notes/files/dev/proj/src/auth.rs.md
local function side_note_path(source)
  local home = vim.env.HOME .. "/"
  local rel = source
  if rel:sub(1, #home) == home then
    rel = rel:sub(#home + 1)
  end
  return M.files_dir .. "/" .. rel .. ".md"
end

local function front_matter(fields)
  local lines = { "---" }
  for _, field in ipairs(fields) do
    table.insert(lines, field)
  end
  vim.list_extend(lines, { "---", "" })
  return lines
end

local function write_if_missing(path, lines)
  if vim.fn.filereadable(path) == 1 then
    return true
  end
  ensure_parent(path)
  vim.fn.writefile(lines, path)
  return false
end

local function open_note_window(path)
  vim.cmd("rightbelow vsplit " .. vim.fn.fnameescape(path))
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_width(win, M.width)
  local wo = vim.wo[win]
  wo.winfixwidth = true
  wo.wrap = true
  wo.linebreak = true
  wo.spell = true
  return win
end

--- Toggle the sidecar note for the file in the current buffer.
function M.toggle_side_note()
  if vim.bo.buftype ~= "" then
    return
  end
  local src = vim.api.nvim_buf_get_name(0)
  if src == "" then
    vim.notify("sidenotes: current buffer has no file", vim.log.levels.WARN)
    return
  end

  -- Standing in the note: jump back to its source.
  if vim.b.sidenote_source then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.api.nvim_buf_get_name(buf) == vim.b.sidenote_source then
        vim.api.nvim_set_current_win(win)
        return
      end
    end
    vim.cmd("edit " .. vim.fn.fnameescape(vim.b.sidenote_source))
    return
  end

  -- Note already open in this tab: focus it, or close it if focused.
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].sidenote_for == src then
      if win == vim.api.nvim_get_current_win() then
        vim.api.nvim_win_close(win, false)
      else
        vim.api.nvim_set_current_win(win)
      end
      return
    end
  end

  local note = side_note_path(src)
  local created_missing = write_if_missing(note, front_matter({
    'source: "' .. src .. '"',
    "created: " .. os.date("%Y-%m-%d"),
    "tags: [sidecar]",
  }))
  local win = open_note_window(note)
  vim.w[win].sidenote_for = src
  if created_missing then
    vim.b.sidenote_source = src
    vim.cmd("wincmd p") -- stay on the code
  end
end

--- Open (or create) today's journal note. Appends a heading when `url` is given.
function M.journal(url)
  local path = M.journal_dir .. "/" .. os.date("%Y-%m-%d") .. ".md"
  local existed = write_if_missing(path, front_matter({
    "created: " .. os.date("%Y-%m-%d"),
    "tags: [journal]",
  }))
  if url and url ~= "" then
    local lines = vim.fn.readfile(path)
    vim.list_extend(lines, { "", "## " .. os.date("%H:%M") .. " — <" .. url .. ">", "" })
    vim.fn.writefile(lines, path)
    existed = false
  end
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  if not existed then
    vim.cmd("normal! G")
  end
end

--- Journal entry for a blog post: URL grabbed from the clipboard (wl-paste).
function M.blog_note()
  local ok, out = pcall(vim.fn.system, "wl-paste -n")
  local url = ""
  if ok and vim.v.shell_error == 0 then
    url = vim.trim(out)
    url = url:match("^https?://[%S]+")
  end
  M.journal(url)
end

local function with_fzf(fn, ...)
  if pcall(require, "fzf-lua") then
    require("fzf-lua")[fn](...)
    return true
  end
  return false
end

function M.find_note()
  if not with_fzf("files", { cwd = M.vault }) then
    vim.cmd("edit " .. vim.fn.fnameescape(M.vault))
  end
end

function M.grep_notes()
  if not with_fzf("live_grep", { cwd = M.vault }) then
    vim.notify("sidenotes: fzf-lua not loaded", vim.log.levels.WARN)
  end
end

--- Insert a markdown image link to a sketch picked from the attachments dir.
-- Sketches are created via the `sketch` script (SUPER + ALT + D) which opens
-- rnote on today's canvas in ~/notes/journal/attachments/.
function M.insert_image()
  local att_dir = M.journal_dir .. "/attachments"
  vim.fn.mkdir(att_dir, "p")
  if not pcall(require, "fzf-lua") then
    vim.notify("sidenotes: fzf-lua not loaded", vim.log.levels.WARN)
    return
  end
  local fzf = require("fzf-lua")
  fzf.files({
    cwd = att_dir,
    actions = {
      ["default"] = function(selected)
        for _, entry in ipairs(selected) do
          local path = fzf.path.entry_to_file(entry).path or entry
          local base = vim.fn.fnamemodify(path, ":t")
          local link
          if base:match("%.excalidraw%.md$") then
            -- Obsidian embed; renders the live drawing. Trailing .md dropped.
            link = "![[" .. base:sub(1, -4) .. "]]"
          else
            link = ("![%s](/attachments/%s)"):format(base, base)
          end
          vim.api.nvim_put({ link }, "l", true, true)
        end
      end,
    },
  })
end

return M
