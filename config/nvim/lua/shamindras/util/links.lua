-- links.lua — open links to local markdown files inside nvim
--
-- Shared by <CR> (plugins/markdown.lua) and <leader>xo (plugins/mini.lua).
-- LSP go-to-definition always lands on line 1 of the target note; opening
-- the file with :edit keeps the cursor where it was last left.

local M = {}

-- {{{ Resolve

-- Path of the existing .md file a link points at, or nil. zk links carry no
-- extension, so `<path>.md` is tried too. Links with an anchor are left to
-- the LSP, which knows where the heading is.
---@param url string
---@return string|nil
function M.markdown_path(url)
  if url:find('#', 1, true) then
    return nil
  end
  local path
  if url:match('^file://') then
    path = vim.uri_to_fname(url)
  elseif url:sub(1, 1) == '/' then
    path = url
  elseif not url:match('^%a[%w+.-]*:') then
    path = vim.fs.joinpath(vim.fn.expand('%:p:h'), vim.uri_decode(url))
  end
  if not path then
    return nil
  end
  for _, candidate in ipairs({ path, path .. '.md' }) do
    local stat = vim.uv.fs_stat(candidate)
    if stat and stat.type == 'file' and candidate:match('%.md$') then
      return vim.fs.normalize(candidate)
    end
  end
  return nil
end

-- }}}

-- {{{ Open

-- True for a zk book note (books/<stem>.md in the notebook).
local function is_book_note(path)
  local notebook = vim.env.ZK_NOTEBOOK_DIR and vim.uv.fs_realpath(vim.env.ZK_NOTEBOOK_DIR)
  local real = vim.uv.fs_realpath(path)
  return notebook ~= nil and real ~= nil and vim.startswith(real, notebook .. '/books/')
end

-- Open the markdown file `url` points at; false when it is not one.
-- The cursor returns to where it was last left in that file. A book note
-- with no remembered position (created by <leader>kb, never opened) opens on
-- its last line, the `## summary` heading: press `o` to start typing.
---@param url string
---@return boolean
function M.open_markdown(url)
  local path = M.markdown_path(url)
  if not path then
    return false
  end
  local was_loaded = vim.fn.bufloaded(path) == 1
  vim.cmd.edit(vim.fn.fnameescape(path))
  if not was_loaded and vim.api.nvim_win_get_cursor(0)[1] == 1 and is_book_note(path) then
    vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(0), 0 })
  end
  return true
end

-- Follow the link under the cursor: a local markdown file opens with its
-- cursor restored, anything else goes to LSP go-to-definition.
function M.follow()
  local url = require('vim.ui')._get_urls()[1]
  if url and url ~= '' and M.open_markdown(url) then
    return
  end
  vim.lsp.buf.definition()
end

-- }}}

return M
