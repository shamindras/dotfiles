return {
  'zk-org/zk-nvim',
  dependencies = {
    'folke/snacks.nvim', -- Required: we use snacks pickers and ivy layout
  },
  keys = {
    -- Pre-define keys for lazy loading
    { '<leader>k', desc = '+[k]asten (zk notes)' },
    { '<leader>kd', desc = '[k]asten [d]aily' },
    { '<leader>kD', desc = '[k]asten [d]aily sync' },
    { '<leader>ki', desc = '[k]asten [i]dea' },
    { '<leader>kb', desc = '[k]asten [b]ook' },
    { '<leader>kI', desc = '[k]asten [I]dea sync' },
    { '<leader>ks', desc = '[k]asten [s]earch' },
    { '<leader>kn', desc = '[k]asten [n]otes' },
    { '<leader>kt', desc = '[k]asten [t]ags' },
    { '<leader>kf', desc = '[k]asten [f]ind files' },
    { '<leader>kg', desc = '[k]asten [g]rep' },
    { '<leader>kN', desc = '[k]asten [N]ew note' },
    { '<leader>kc', desc = '[k]asten [c]onfig' },
    { '<leader>kx', desc = '[k]asten inde[x]' },
    { '<leader>kT', desc = '[k]asten sync [T]emplates' },
  },
  config = function()
    -- {{{ Helper Functions

    -- Resolved notebook directory, or nil (with a notification) when unusable.
    -- zk canonicalises the notebook root (~/Dropbox → ~/Library/CloudStorage/Dropbox)
    -- but not the `dir` we send it, so resolve here or zk.new rejects the path
    -- as "outside the notebook".
    local function get_notebook_dir()
      local notebook_dir = vim.env.ZK_NOTEBOOK_DIR
      if not notebook_dir or notebook_dir == '' then
        vim.notify('zk: ZK_NOTEBOOK_DIR is not set', vim.log.levels.ERROR)
        return nil
      end
      local real = vim.uv.fs_realpath(notebook_dir)
      if not real then
        vim.notify('zk: notebook directory does not exist: ' .. notebook_dir, vim.log.levels.ERROR)
        return nil
      end
      return real
    end

    -- True when `path` names the file in the current buffer, under any symlink spelling.
    local function is_current_buffer(path)
      return vim.uv.fs_realpath(path) == vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0))
    end

    -- Sync templates from ~/.config/zk/templates to notebook
    local function sync_templates()
      local source = vim.fn.expand('~/.config/zk/templates/')
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return false
      end

      local dest = notebook_dir .. '/.zk/templates/'
      local cmd = string.format('rsync -au --delete %s %s 2>/dev/null', source, dest)

      local result = vim.fn.system(cmd)
      if vim.v.shell_error == 0 then
        vim.notify('Templates synced successfully', vim.log.levels.INFO)
        return true
      else
        vim.notify('Failed to sync templates: ' .. result, vim.log.levels.ERROR)
        return false
      end
    end

    -- Title Case helper shared with util/scratch.lua
    local slugify_to_title = require('shamindras.util.slug').to_title

    -- }}}

    -- {{{ Notification Helpers

    -- Create note with automatic notification. With `on_created` the note is
    -- not opened: the callback gets its path and 'Created' or 'Opened'.
    local function create_note_with_notification(options, note_type, on_created)
      local zk_api = require('zk.api')

      -- Captured before the call so we can tell creation from re-open by comparing mtime.
      local started_at = os.time()

      zk_api.new(nil, options, function(err, res)
        if err then
          local msg = type(err) == 'table' and err.message or tostring(err)
          vim.notify(string.format('Failed to create %s: %s', note_type, msg), vim.log.levels.ERROR)
          return
        end

        if res and res.path then
          local filename = vim.fn.fnamemodify(res.path, ':t')
          local stat = vim.uv.fs_stat(res.path)
          local verb = (stat and stat.mtime.sec >= started_at) and 'Created' or 'Opened'

          if on_created then
            on_created(res.path, verb)
            return
          end

          -- Already on this note — skip `:edit` (would trip E37 on a modified buffer
          -- even with `hidden=true`) but still notify so the keypress feels responsive.
          if is_current_buffer(res.path) then
            vim.notify(string.format('Already on %s: %s', note_type, filename), vim.log.levels.INFO, { timeout = 2000 })
            return
          end

          -- Open the file first; a new note starts on its last line, ready to
          -- type (the daily template has its own sections, so it stays at the top)
          vim.cmd.edit(res.path)
          if verb == 'Created' and note_type ~= 'daily journal' then
            vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(0), 0 })
          end

          -- Then show notification (with slight delay so it appears after buffer loads)
          vim.defer_fn(function()
            vim.notify(
              string.format('%s %s: %s', verb, note_type, filename),
              vim.log.levels.INFO,
              { timeout = 2000 } -- Linger for 2 seconds
            )
          end, 100)
        end
      end)
    end

    -- Sync templates with callback on success
    local function sync_templates_with_callback(on_success)
      if not sync_templates() then
        return false
      end

      if on_success then
        vim.defer_fn(on_success, 100)
      end
      return true
    end

    -- Create note in specified directory with notification
    local function create_note_in_dir(dir_name, note_type, options, on_created)
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return
      end

      local full_options = vim.tbl_extend('force', {
        dir = notebook_dir .. '/' .. dir_name,
      }, options or {})

      create_note_with_notification(full_options, note_type, on_created)
    end

    -- Generic wrapper: create note with optional template sync
    local function create_note_with_sync(dir_name, note_type, sync_first, options)
      local function do_create()
        create_note_in_dir(dir_name, note_type, options)
      end

      if sync_first then
        sync_templates_with_callback(do_create)
      else
        do_create()
      end
    end

    -- Open an existing note at `path` with notification, or fall through.
    -- zk.new errors with InvalidRequest when the target file already exists,
    -- so for notes with a deterministic path (daily journal) we short-circuit.
    local function open_if_exists(path, note_type)
      if vim.uv.fs_stat(path) == nil then
        return false
      end

      local filename = vim.fn.fnamemodify(path, ':t')
      if is_current_buffer(path) then
        vim.notify(string.format('Already on %s: %s', note_type, filename), vim.log.levels.INFO, { timeout = 2000 })
        return true
      end

      vim.cmd.edit(path)
      vim.defer_fn(function()
        vim.notify(string.format('Opened %s: %s', note_type, filename), vim.log.levels.INFO, { timeout = 2000 })
      end, 100)
      return true
    end

    -- Today's daily-journal path, mirroring `[group.journal.note]` in zk config.toml
    -- (filename = "{{format-date now}}"). Keep in sync if that template changes.
    local function daily_journal_path()
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return nil
      end
      return notebook_dir .. '/journal/' .. os.date('%Y-%m-%d') .. '.md'
    end

    -- }}}

    -- {{{ Interactive Note Creation

    -- Create idea note with interactive prompt and validation
    local function create_idea_note(sync_first)
      local function do_create()
        local title = vim.fn.input('Idea title: ')
        title = vim.trim(title):lower()

        if title == '' then
          vim.notify('Error: Title cannot be empty or only whitespace', vim.log.levels.ERROR)
          return
        end

        -- Generate human-readable display title
        local display_title = slugify_to_title(title)

        create_note_in_dir('ideas', 'idea', {
          title = title, -- Slug for filename
          extra = { display_title = display_title }, -- Human-readable for content
        })
      end

      if sync_first then
        sync_templates_with_callback(do_create)
      else
        do_create()
      end
    end

    -- }}}

    -- {{{ Book Notes

    -- One note per cited book in books/, named by its booklib stem (the
    -- books.bib key and the PDF name). Pick a book, create its note when
    -- missing, insert a link at the cursor; the current buffer stays put.

    -- Where the link goes: nil (with a notification) outside the notebook.
    local function book_link_target()
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return nil
      end
      local buf_path = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0))
      if not buf_path or not vim.startswith(buf_path, notebook_dir .. '/') then
        vim.notify('zk: book links work only inside the zk notebook', vim.log.levels.WARN)
        return nil
      end
      -- '../' once per directory between this note and the notebook root
      local rel_dir = vim.fs.dirname(buf_path:sub(#notebook_dir + 2))
      local up = rel_dir == '.' and '' or string.rep('../', #vim.split(rel_dir, '/', { plain = true }))
      return {
        notebook_dir = notebook_dir,
        up = up,
        win = vim.api.nvim_get_current_win(),
        buf = vim.api.nvim_get_current_buf(),
        cursor = vim.api.nvim_win_get_cursor(0),
      }
    end

    -- Insert `[Author (year)](../books/<key>)` after the recorded cursor.
    local function insert_book_link(entry, target, verb)
      local books = require('shamindras.util.books')
      local link = string.format('[%s](%sbooks/%s)', books.label(entry), target.up, entry.key)
      if not vim.api.nvim_win_is_valid(target.win) or vim.api.nvim_win_get_buf(target.win) ~= target.buf then
        vim.notify('zk: the note changed, link not inserted: ' .. link, vim.log.levels.WARN)
        return
      end
      vim.api.nvim_win_call(target.win, function()
        vim.api.nvim_win_set_cursor(target.win, target.cursor)
        vim.api.nvim_put({ link }, 'c', true, true)
      end)
      vim.notify(string.format('%s book note: %s', verb, entry.key), vim.log.levels.INFO, { timeout = 2000 })
    end

    -- Create the book note unless it exists, then insert the link.
    local function link_book(entry, target)
      local books = require('shamindras.util.books')
      local books_dir = target.notebook_dir .. '/books'
      if vim.uv.fs_stat(books_dir .. '/' .. entry.key .. '.md') then
        insert_book_link(entry, target, 'Linked')
        return
      end

      -- zk refuses a missing directory, and reads book.md from its template
      -- cache: sync when the cached copy is missing or differs from the source
      vim.fn.mkdir(books_dir, 'p')
      local function slurp(path)
        local file = io.open(path, 'r')
        local text = file and file:read('*a')
        if file then
          file:close()
        end
        return text
      end
      local source = slurp(vim.fn.expand('~/.config/zk/templates/book.md'))
      if source ~= slurp(target.notebook_dir .. '/.zk/templates/book.md') and not sync_templates() then
        return
      end

      local title = books.note_title(entry)
      create_note_in_dir('books', 'book note', {
        title = entry.key, -- the stem is the filename
        extra = {
          display_title = books.yaml_escape(title),
          heading = title,
          -- not `author`: in frontmatter that would read as who wrote the note
          book_author = books.yaml_escape(table.concat(books.authors(entry.author or ''), '; ')),
          year = entry.year or '',
          byline = books.byline(entry),
        },
      }, function()
        insert_book_link(entry, target, 'Created')
      end)
    end

    -- Snacks picker over books.bib; `key` skips the picker (programmatic calls).
    local function pick_book(key)
      local books = require('shamindras.util.books')
      local target = book_link_target()
      if not target then
        return
      end
      local bib = books.bib_path()
      if not bib then
        vim.notify('zk: books.bib not found (is $DROPBOX_BOOKS_DIR set?)', vim.log.levels.WARN)
        return
      end

      -- Book notes that already exist, for the row marker and the preview
      local books_dir = target.notebook_dir .. '/books'
      local has_note = {}
      for name in vim.fs.dir(books_dir) do
        has_note[name:gsub('%.md$', '')] = true
      end

      local items = {}
      for idx, entry in ipairs(books.parse(bib)) do
        if entry.key == key then
          link_book(entry, target)
          return
        end
        items[idx] = {
          idx = idx,
          entry = entry,
          label = books.label(entry),
          title = books.book_title(entry),
          has_note = has_note[entry.key] or false,
          -- matched against: stem, authors, title, subtitle, publisher
          text = table.concat({
            entry.key,
            entry.author or '',
            entry.title or '',
            entry.subtitle or '',
            entry.publisher or '',
          }, ' '),
        }
      end
      if key then
        vim.notify('zk: no book in books.bib with key ' .. key, vim.log.levels.WARN)
        return
      end

      -- Preview pane: every bib field, the file in the library, the note and the link
      local function book_preview(item)
        local entry = item.entry
        local file = vim.fn.glob(vim.fs.dirname(bib) .. '/*/' .. entry.key .. '.*', true, true)[1]
        local lines = { '# ' .. item.title, '' }
        local function field(name, value)
          if value and value ~= '' then
            lines[#lines + 1] = string.format('- **%s**: %s', name, value)
          end
        end
        field('Subtitle', entry.subtitle)
        field('Author', (entry.author or 'unknown'):gsub(' and ', '; '))
        field('Year', entry.year)
        field('Edition', entry.edition)
        field('Publisher', entry.publisher)
        field('ISBN', entry.isbn)
        field('Key', entry.key)
        field('File', file and file:sub(#vim.fs.dirname(bib) + 2) or 'not found in the library')
        field('Note', item.has_note and ('books/' .. entry.key .. '.md') or 'not created yet (Enter creates it)')
        vim.list_extend(lines, {
          '',
          'Inserts:',
          '',
          string.format('    [%s](%sbooks/%s)', item.label, target.up, entry.key),
        })
        return { text = table.concat(lines, '\n'), ft = 'markdown', loc = false }
      end

      local snacks = require('snacks')
      local snacks_pickers = require('shamindras.plugins.snacks.pickers')
      local align = snacks.picker.util.align
      snacks.picker({
        title = 'Books',
        items = items,
        -- Ties keep bib order (by stem) rather than shortest row first
        sort = { fields = { 'score:desc', 'idx' } },
        format = function(item)
          local entry = item.entry
          local detail = entry.publisher and (entry.author .. ' · ' .. entry.publisher) or entry.author or ''
          return {
            { item.has_note and '● ' or '  ', 'DiagnosticOk' },
            { align(item.label, 28, { truncate = true }), 'SnacksPickerDirectory' },
            { ' ' },
            { item.title },
            { '  ' },
            { detail, 'SnacksPickerComment' },
          }
        end,
        preview = function(ctx)
          ctx.item.preview = ctx.item.preview or book_preview(ctx.item)
          return snacks.picker.preview.preview(ctx)
        end,
        layout = 'ivy',
        layouts = { ivy = snacks_pickers.ivy_layout },
        confirm = function(picker, item)
          picker:close()
          if item then
            vim.schedule(function()
              link_book(item.entry, target)
            end)
          end
        end,
      })
    end

    -- }}}

    -- {{{ Setup zk-nvim

    local zk = require('zk')
    -- Lazy-load snacks_pickers to avoid circular dependency
    local snacks_pickers = require('shamindras.plugins.snacks.pickers')

    zk.setup({
      picker = 'snacks_picker',
      picker_options = {
        snacks_picker = {
          layout = 'ivy',
          layouts = {
            ivy = snacks_pickers.ivy_layout,
          },
          -- Note pickers (<leader>kn, ks, kB, kl, ...): match the path as well as
          -- the title, so a book note is found by its stem ("bressoud 1989") and a
          -- journal note by its date. The tag picker's items have no path.
          transform = function(item)
            local note = item.value
            -- Snacks can run the transform more than once per item
            if type(note) == 'table' and note.path and not item.note_title then
              item.note_title = item.text
              item.text = item.text .. ' ' .. note.path
            end
          end,
          format = function(item)
            if not item.note_title then
              return { { item.text } }
            end
            return { { item.note_title }, { '  ' }, { item.value.path, 'SnacksPickerComment' } }
          end,
        },
      },
      lsp = {
        config = {
          name = 'zk',
          cmd = { 'zk', 'lsp' },
          filetypes = { 'markdown' },
          on_attach = function(client, bufnr)
            -- Setup omnifunc for completion
            vim.bo[bufnr].omnifunc = 'v:lua.vim.lsp.omnifunc'
          end,
        },
        auto_attach = {
          enabled = true,
          filetypes = { 'markdown' },
        },
      },
    })

    -- }}}

    -- {{{ Custom Commands

    local commands = require('zk.commands')

    -- Daily journal (uses template with yyyy-mm-dd format)
    commands.add('ZkDaily', function(options)
      local path = daily_journal_path()
      if path and open_if_exists(path, 'daily journal') then
        return
      end
      create_note_with_sync('journal', 'daily journal', false, options)
    end)

    -- Daily journal with template sync
    commands.add('ZkDailySync', function(options)
      local path = daily_journal_path()
      if path and open_if_exists(path, 'daily journal') then
        return
      end
      create_note_with_sync('journal', 'daily journal', true, options)
    end)

    -- Idea note with validation
    commands.add('ZkIdea', function(options)
      -- If options with title are provided, use them directly (for programmatic calls)
      if options and options.title then
        local display_title = slugify_to_title(options.title)
        options.extra = { display_title = display_title }
        create_note_with_sync('ideas', 'idea', false, options)
      else
        -- Otherwise, use interactive prompt with validation
        create_idea_note(false)
      end
    end)

    -- Idea note with template sync and validation
    commands.add('ZkIdeaSync', function(options)
      -- If options with title are provided, use them directly
      if options and options.title then
        local display_title = slugify_to_title(options.title)
        options.extra = { display_title = display_title }
        create_note_with_sync('ideas', 'idea', true, options)
      else
        -- Otherwise, use interactive prompt with validation
        create_idea_note(true)
      end
    end)

    -- Book note: pick from books.bib, create if missing, insert a link
    commands.add('ZkBook', function(options)
      pick_book(options and options.key)
    end)

    -- Search/edit notes interactively
    commands.add('ZkSearch', function(options)
      zk.edit(options, { title = 'Zk Search' })
    end)

    -- Edit zk config file
    commands.add('ZkConfig', function()
      vim.cmd('edit ' .. vim.fn.expand('~/.config/zk/config.toml'))
    end)

    -- Sync templates manually
    commands.add('ZkSyncTemplates', function()
      sync_templates()
    end)

    -- Grep within notebook directory
    commands.add('ZkNotebookGrep', function(options)
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return
      end

      options = options or {}
      options.cwd = notebook_dir
      snacks_pickers.grep_with_ripgrep(options)
    end)

    -- Find files within notebook directory
    commands.add('ZkNotebookFind', function(options)
      local notebook_dir = get_notebook_dir()
      if not notebook_dir then
        return
      end

      options = options or {}
      options.cwd = notebook_dir
      local Snacks = require('snacks')
      snacks_pickers.picker_with_fd(Snacks.picker.files, options)
    end)

    -- }}}

    -- {{{ Global Keymaps

    local opts = { noremap = true, silent = true }

    -- High frequency operations (lowercase)
    vim.keymap.set('n', '<leader>kd', '<Cmd>ZkDaily<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten [d]aily' }))
    vim.keymap.set('n', '<leader>ki', '<Cmd>ZkIdea<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten [i]dea' }))
    vim.keymap.set('n', '<leader>kb', '<Cmd>ZkBook<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten [b]ook' }))
    vim.keymap.set(
      'n',
      '<leader>ks',
      '<Cmd>ZkSearch<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [s]earch' })
    )
    vim.keymap.set('n', '<leader>kn', '<Cmd>ZkNotes<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten [n]otes' }))
    vim.keymap.set('n', '<leader>kt', '<Cmd>ZkTags<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten [t]ags' }))
    vim.keymap.set(
      'n',
      '<leader>kf',
      '<Cmd>ZkNotebookFind<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [f]ind files' })
    )
    vim.keymap.set(
      'n',
      '<leader>kg',
      '<Cmd>ZkNotebookGrep<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [g]rep' })
    )

    -- Medium frequency operations (capitals)
    vim.keymap.set(
      'n',
      '<leader>kN',
      '<Cmd>ZkNew { title = vim.fn.input("Title: ") }<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [N]ew note' })
    )
    vim.keymap.set(
      'n',
      '<leader>kD',
      '<Cmd>ZkDailySync<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [d]aily sync' })
    )
    vim.keymap.set(
      'n',
      '<leader>kI',
      '<Cmd>ZkIdeaSync<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [I]dea sync' })
    )

    -- Low frequency operations (maintenance/config)
    vim.keymap.set(
      'n',
      '<leader>kc',
      '<Cmd>ZkConfig<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten [c]onfig' })
    )
    vim.keymap.set('n', '<leader>kx', '<Cmd>ZkIndex<CR>', vim.tbl_extend('force', opts, { desc = '[k]asten inde[x]' }))
    vim.keymap.set(
      'n',
      '<leader>kT',
      '<Cmd>ZkSyncTemplates<CR>',
      vim.tbl_extend('force', opts, { desc = '[k]asten sync [T]emplates' })
    )

    -- }}}
  end,
}
