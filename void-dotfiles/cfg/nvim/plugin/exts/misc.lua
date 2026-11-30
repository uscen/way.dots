-- ============================================================================== #
-- Misc:                                                                          #
-- ============================================================================== #
Config.later(function()
  local M = {}
  -- Open url in buffer: =========================================================================
  function M.open_url()
    local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')
    local urls = {}
    for url in text:gmatch([[%l%l%l+://[^%s)%]}"'`>]+]]) do
      urls[#urls + 1] = url
    end
    if #urls == 0 then
      return vim.notify('No URL found in file.', vim.log.levels.WARN)
    elseif #urls == 1 then
      return vim.ui.open(urls[1])
    end
    vim.ui.select(urls, { prompt = ' Open URL:' }, function(url)
      if url then vim.ui.open(url) end
    end)
  end

  Config.new_command('OpenUrl', M.open_url)

  -- Toggle word: ================================================================================
  function M.smart_word()
    local toggles = {
      ['True'] = 'False',
      ['true'] = 'false',
      ['yes'] = 'no',
      ['on'] = 'off',
      ['enable'] = 'disable',
      ['enabled'] = 'disabled',
      ['active'] = 'inactive',
      ['visible'] = 'hidden',
      ['success'] = 'error',
      ['always'] = 'never',
      ['allow'] = 'deny',
      ['show'] = 'hide',
      ['let'] = 'const',
      ['up'] = 'down',
      ['top'] = 'bottom',
      ['light'] = 'dark',
      ['right'] = 'left',
      ['width'] = 'height',
      ['relative'] = 'absolute',
      ['min'] = 'max',
      ['next'] = 'previous',
      ['before'] = 'after',
      ['above'] = 'below',
      ['start'] = 'end',
      ['backward'] = 'forward',
      ['open'] = 'close',
      ['inner'] = 'outer',
      ['encode'] = 'decode',
      ['input'] = 'output',
      ['and'] = 'or',
      ['=='] = '!=',
      ['>'] = '<',
      ['>='] = '<=',
      ['||'] = '&&',
    }
    local cword = vim.fn.expand('<cword>')
    local newWord
    for word, opposite in pairs(toggles) do
      if cword == word then newWord = opposite end
      if cword == opposite then newWord = word end
    end
    if newWord then
      local prevCursor = vim.api.nvim_win_get_cursor(0)
      vim.cmd.normal { '"_ciw' .. newWord, bang = true }
      vim.api.nvim_win_set_cursor(0, prevCursor)
    end
  end

  Config.new_command('SmartWord', M.smart_word)

  -- Smart duplicate line: =======================================================================
  function M.smart_duplicate()
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()
    local ft = vim.bo.filetype
    if ft == 'css' then
      local newLine = line
      if line:find('top:') then newLine = line:gsub('top:', 'bottom:') end
      if line:find('bottom:') then newLine = line:gsub('bottom:', 'top:') end
      if line:find('right:') then newLine = line:gsub('right:', 'left:') end
      if line:find('left:') then newLine = line:gsub('left:', 'right:') end
      if line:find('height:') then newLine = line:gsub('height:', 'width:') end
      if line:find('width:') then newLine = line:gsub('width:', 'height:') end
      line = newLine
    elseif ft == 'javascript' or ft == 'typescript' or ft == 'swift' then
      line = line:gsub('^(%s*)if(.+{)$', '%1} else if%2')
    elseif ft == 'lua' then
      line = line:gsub('^(%s*)if( .* then)$', '%1elseif%2')
    elseif ft == 'zsh' or ft == 'bash' then
      line = line:gsub('^(%s*)if( .* then)$', '%1elif%2')
    elseif ft == 'python' then
      line = line:gsub('^(%s*)if( .*:)$', '%1elif%2')
    end
    vim.api.nvim_buf_set_lines(0, row, row, false, { line })
    local _, luadocFieldPos = line:find('%-%-%-@%w+ ')
    local _, valuePos = line:find('[:=] ')
    local targetCol = luadocFieldPos or valuePos or col
    vim.api.nvim_win_set_cursor(0, { row + 1, targetCol })
  end

  Config.new_command('SmartDuplicate', M.smart_duplicate)

  -- Delete buff: ================================================================================
  function M.delete_buffer()
    local wins = vim.api.nvim_tabpage_list_wins(0)
    local normal_wins = {}
    for _, win in ipairs(wins) do
      if vim.api.nvim_win_get_config(win).relative == '' then
        table.insert(normal_wins, win)
      end
    end
    local buflist = vim.fn.getbufinfo({ buflisted = 1 })
    local buf = vim.api.nvim_get_current_buf()
    if #buflist <= 1 then
      vim.cmd('quit!')
    elseif #normal_wins > 1 then
      vim.cmd('close')
      vim.cmd('bdelete ' .. buf)
    else
      vim.cmd('bdelete!')
    end
  end

  Config.new_command('DeleteBuffer', M.delete_buffer)

  -- Delete others buffers: ======================================================================
  function M.delete_others_buffers()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if buf ~= vim.fn.bufnr() and vim.fn.buflisted(buf) == 1 then
        vim.cmd.bdelete({ buf, bang = true })
      end
    end
  end

  Config.new_command('DeleteOtherBuffers', M.delete_others_buffers)

  -- Delete listed unmodified buffers that are not in a window: ==================================
  function M.delete_inactive_buffers()
    local number = 0
    for _, buf in ipairs(vim.fn.getbufinfo()) do
      if vim.tbl_isempty(buf.windows) and buf.listed == 1 and buf.changed == 0 then
        number = number + 1
        vim.cmd.bdelete({ buf.bufnr, bang = true })
      end
    end
  end

  Config.new_command('DeleteInactiveBuffers', M.delete_inactive_buffers)

  -- This is a simplified version of in-and-out.nvim: ============================================
  local function escape_lua_pattern(s)
    local matches = {
      ['^'] = '%^',
      ['$'] = '%$',
      ['('] = '%(',
      [')'] = '%)',
      ['%'] = '%%',
      ['.'] = '%.',
      ['['] = '%[',
      [']'] = '%]',
      ['*'] = '%*',
      ['+'] = '%+',
      ['-'] = '%-',
      ['?'] = '%?',
    }
    return s:gsub('.', matches)
  end
  local targets = { '"', "'", '(', ')', '{', '}', '[', ']', '`', '“', '”' }
  function M.in_and_out()
    local line_nr, col_nr = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()

    local target_col_nr = nil
    for _, char in ipairs(targets) do
      local found_col_nr =
          string.find(line, escape_lua_pattern(char), col_nr + 1)
      if
          found_col_nr and (not target_col_nr or found_col_nr < target_col_nr)
      then
        target_col_nr = found_col_nr + vim.fn.strlen(char) - 1
      end
    end

    if target_col_nr then
      vim.api.nvim_win_set_cursor(0, { line_nr, target_col_nr })
    end
  end

  Config.new_command('InAndOut', M.in_and_out)

  -- Go to relative file: ========================================================================
  function M.go_to_relative_file(n, relative_to)
    return function()
      local this_dir = vim.fs.dirname(vim.fs.normalize(vim.fn.expand('%:p')))
      local files = {}
      for file, type in vim.fs.dir(this_dir) do
        if type == 'file' then
          table.insert(files, file)
        end
      end
      local this_file = relative_to or vim.fs.basename(vim.fn.bufname())
      local this_file_pos = -1
      for i, file in ipairs(files) do
        if file == this_file then
          this_file_pos = i
        end
      end
      if this_file_pos == -1 then
        error(('File `%s` not found in current directory'):format(this_file))
      end
      local new_file = files[((this_file_pos + n - 1) % #files) + 1]
      if not new_file then
        error(('Could not find file relative to `%s`'):format(this_file))
      end
      vim.cmd('edit ' .. this_dir .. '/' .. new_file)
    end
  end

  Config.new_command('RelativeFileNext', M.go_to_relative_file(1))
  Config.new_command('RelativeFilePrev', M.go_to_relative_file(-1))

  -- Open or create file under cursor: ===========================================================
  function M.open_file_or_create_new()
    local path = vim.fn.expand('<cfile>')
    if path == nil or path == '' then return end
    local ok = pcall(function() vim.cmd.normal({ args = 'gf', bang = true }) end)
    if ok then return end
    local current_dir = vim.fn.expand('%:p:h')
    local new_path = vim.fn.fnamemodify(current_dir .. '/' .. path, ':p')
    if vim.fn.fnamemodify(new_path, ':e') ~= '' then
      vim.cmd('edit ' .. new_path)
      return
    end
    local suffixes = vim.split(vim.o.suffixesadd, ',', { trimempty = true })
    for _, suf in ipairs(suffixes) do
      local candidate = new_path .. suf
      if vim.fn.filereadable(candidate) == 1 then
        vim.cmd('edit ' .. candidate)
        return
      end
    end
    if #suffixes > 0 then
      vim.cmd('edit ' .. new_path .. suffixes[1])
    else
      vim.cmd('edit ' .. new_path)
    end
  end

  Config.new_command('OpenOrCreateFile', M.open_file_or_create_new)

  -- Toggle or create floating Terminal: =========================================================
  local state = { floating = {
    buf = -1,
    win = -1,
  } }
  local function create_floating_window(opts)
    opts = opts or {}
    local width = opts.width or math.floor(vim.o.columns * 0.9)
    local height = opts.height or math.floor(vim.o.lines * 0.9)
    -- Calculate the position to center the window:
    local col = math.floor((vim.o.columns - width) / 2)
    local row = math.floor((vim.o.lines - height) / 2)
    -- Create a buffer:
    local buf = nil
    if vim.api.nvim_buf_is_valid(opts.buf) then
      buf = opts.buf
    else
      buf = vim.api.nvim_create_buf(false, true)
    end
    -- Define window configuration:
    local win_config = {
      relative = 'editor',
      width = width,
      height = height,
      col = col,
      row = row,
      style = 'minimal',
      border = 'single',
    }
    local win = vim.api.nvim_open_win(buf, true, win_config)
    return { buf = buf, win = win }
  end

  function M.toggle_terminal()
    if not vim.api.nvim_win_is_valid(state.floating.win) then
      state.floating = create_floating_window({ buf = state.floating.buf })
      if vim.bo[state.floating.buf].buftype ~= 'terminal' then
        vim.cmd.terminal()
      end
      -- unlist the terminal from buffer list:
      vim.api.nvim_set_option_value('buflisted', false, { buf = state.floating.buf })
      vim.cmd('startinsert')
    else
      vim.api.nvim_win_hide(state.floating.win)
    end
  end

  Config.new_command('ToggleTerminal', M.toggle_terminal)
end)
