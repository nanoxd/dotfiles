-- Shows Semguard rule violations as diagnostics. Semguard has no language server, so this
-- checks the project after each save and with `:Semguard`.
local M = {}

local namespace = vim.api.nvim_create_namespace 'semguard'
local severities = { error = vim.diagnostic.severity.ERROR, warning = vim.diagnostic.severity.WARN }

-- Per project root: 'running' while checking, 'again' when a save arrived meanwhile.
local state = {}

-- Wrapper path to the SHA-256 the user approved.
local trust_file = vim.fn.stdpath 'state' .. '/semguard-trust.json'

---@return table<string, string>
local function read_trust()
  if vim.fn.filereadable(trust_file) == 0 then return {} end
  local ok, trusted = pcall(vim.json.decode, vim.fn.readblob(trust_file))
  return ok and type(trusted) == 'table' and trusted or {}
end

---Prefer the wrapper that pins the project's version. It is code from the repository, so it
---runs only after the user approves it through `:Semguard`, and again whenever it changes.
---@param ask boolean Ask about an unapproved wrapper instead of skipping it
---@return string?
local function command(root, ask)
  local wrapper = vim.fs.find('scripts/semguard.sh', { path = root, upward = true })[1]
  if wrapper then
    local hash = vim.fn.sha256(vim.fn.readblob(wrapper))
    local trusted = read_trust()
    if trusted[wrapper] == hash then return wrapper end
    if not ask or vim.fn.confirm('Run ' .. wrapper .. ' now and after each save?', '&Yes\n&No', 2) ~= 1 then
      return nil
    end
    trusted[wrapper] = hash
    vim.fn.writefile({ vim.json.encode(trusted) }, trust_file)
    return wrapper
  end
  local bin = vim.fn.exepath 'semguard'
  return bin ~= '' and bin or nil
end

local function publish(root, violations)
  local by_buffer = {}
  for _, violation in ipairs(violations) do
    if violation.status ~= 'baselined' then
      local bufnr = vim.fn.bufadd(vim.fs.joinpath(root, violation.file))
      local span = violation.span or { start = { line = violation.line, column = 1 } }
      -- Columns are 1-based UTF-16 units; diagnostics want 0-based bytes.
      local function byte(position)
        local text = vim.api.nvim_buf_is_loaded(bufnr)
          and vim.api.nvim_buf_get_lines(bufnr, position.line - 1, position.line, false)[1]
        if not text then return position.column - 1 end
        return vim.str_byteindex(text, 'utf-16', position.column - 1, false)
      end
      by_buffer[bufnr] = by_buffer[bufnr] or {}
      table.insert(by_buffer[bufnr], {
        lnum = span.start.line - 1,
        col = byte(span.start),
        end_lnum = span['end'] and span['end'].line - 1,
        end_col = span['end'] and byte(span['end']),
        severity = severities[violation.severity] or vim.diagnostic.severity.WARN,
        source = 'semguard',
        code = violation.rule,
        message = violation.summary,
      })
    end
  end
  for _, diagnostic in ipairs(vim.diagnostic.get(nil, { namespace = namespace })) do
    local bufnr = diagnostic.bufnr
    if not by_buffer[bufnr] and vim.fs.relpath(root, vim.api.nvim_buf_get_name(bufnr)) then
      vim.diagnostic.reset(namespace, bufnr)
    end
  end
  for bufnr, diagnostics in pairs(by_buffer) do
    vim.diagnostic.set(namespace, bufnr, diagnostics)
  end
end

---@param opts? { open?: boolean } `open` lists the findings in quickfix and reports problems
function M.check(opts)
  opts = opts or {}
  local root = vim.fs.root(0, 'semguard.toml')
  local bin = root and command(root, opts.open == true)
  if not root or not bin then
    if opts.open then
      vim.notify(
        root and 'Semguard is not installed, or its wrapper was not approved' or 'No semguard.toml found',
        vim.log.levels.WARN
      )
    end
    return
  end
  if state[root] then
    state[root] = 'again'
    return
  end
  state[root] = 'running'
  vim.system(
    { bin, 'check', '--root', root, '--format', 'json' },
    { cwd = root, text = true, timeout = 120000, env = { SEMGUARD_SERVER = 'off' } },
    vim.schedule_wrap(function(result)
      local again = state[root] == 'again'
      state[root] = nil
      -- 0 is clean and 1 means violations. Anything else is a failure to check.
      local ok, report = pcall(vim.json.decode, result.stdout or '')
      if result.code > 1 or not ok or type(report) ~= 'table' or not report.violations then
        vim.notify('Semguard failed: ' .. vim.trim(result.stderr or ''), vim.log.levels.ERROR)
        return
      end
      publish(root, report.violations)
      if opts.open then
        vim.diagnostic.setqflist { namespace = namespace, title = 'Semguard', open = #report.violations > 0 }
        if #report.violations == 0 then vim.notify 'Semguard: no violations' end
      end
      if again then vim.api.nvim_buf_call(vim.fn.bufadd(vim.fs.joinpath(root, 'semguard.toml')), M.check) end
    end)
  )
end

function M.setup()
  vim.api.nvim_create_user_command('Semguard', function() M.check { open = true } end, {
    desc = 'Check project rules with Semguard',
  })
  vim.keymap.set('n', '<leader>xs', '<cmd>Semguard<cr>', { desc = 'Semguard violations' })
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = vim.api.nvim_create_augroup('UserSemguard', { clear = true }),
    callback = function() M.check() end,
  })
end

return M
