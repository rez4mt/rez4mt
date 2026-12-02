-- Neovim port of ../.vimrc. Needs nvim >= 0.12, plus ripgrep and tree-sitter-cli
-- (brew install neovim ripgrep tree-sitter-cli), and node on PATH for the LSP servers.
-- Plugins use the built-in vim.pack; versions are pinned in nvim-pack-lock.json.

vim.g.mapleader = ','
-- nvim-tree replaces netrw, so `nvim .` opens the tree.
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Plugins ---------------------------------------------------------------------
local gh = function(repo) return 'https://github.com/' .. repo end
vim.pack.add({
  gh('tanvirtin/monokai.nvim'),          -- vim-monokai, with treesitter/LSP colors
  gh('itchyny/lightline.vim'),
  gh('nvim-tree/nvim-tree.lua'),         -- replaces NERDTree
  gh('nvim-tree/nvim-web-devicons'),     -- file icons; needs a Nerd Font in the terminal
  gh('nvim-lua/plenary.nvim'),
  gh('nvim-telescope/telescope.nvim'),   -- replaces ctrlp + ack.vim
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' }, -- replaces the syntax plugins
  gh('neovim/nvim-lspconfig'),           -- with mason: replaces ALE, tsuquyomi, YCM
  gh('mason-org/mason.nvim'),
  gh('stevearc/conform.nvim'),           -- ALE fixers / format on save
  gh('tpope/vim-fugitive'),
  gh('airblade/vim-gitgutter'),
  gh('Raimondi/delimitMate'),
  gh('windwp/nvim-ts-autotag'),          -- replaces vim-closetag
  gh('tonchis/vim-to-github'),
}, { confirm = false })
-- vim-commentary and undotree are built in now: `gc` and :Undotree.
vim.cmd.packadd('nvim.undotree')

-- Colors and status line --------------------------------------------------------
require('monokai').setup({})
vim.o.background = 'dark'

-- Options -----------------------------------------------------------------------
vim.o.clipboard = 'unnamedplus'
vim.o.number = true
vim.o.smartindent = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.showbreak = '...'
vim.o.linebreak = true
vim.o.wrap = false
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.scrolloff = 7
vim.o.lazyredraw = true
vim.o.showmatch = true
vim.o.matchtime = 2
vim.o.writebackup = false
vim.o.swapfile = false
vim.o.completeopt = 'menuone,noselect,popup'

-- 80-column text width and ruler, except markdown/html.
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev)
    local prose = ev.match:match('markdown') or ev.match:match('html')
    vim.bo.textwidth = prose and 0 or 80
    vim.wo.colorcolumn = prose and '' or '80'
  end,
})

-- Return to the last edit position when opening a file.
vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Treesitter --------------------------------------------------------------------
require('nvim-treesitter').install({
  'bash', 'css', 'dockerfile', 'graphql', 'hcl', 'html', 'javascript', 'json',
  'lua', 'markdown', 'prisma', 'python', 'rust', 'terraform', 'toml', 'tsx',
  'typescript', 'yaml',
})
vim.api.nvim_create_autocmd('FileType', {
  callback = function() pcall(vim.treesitter.start) end, -- no-op when there is no parser
})
require('nvim-ts-autotag').setup()

-- LSP, linting, completion --------------------------------------------------------
require('mason').setup()
local registry = require('mason-registry')
registry.refresh(function()
  for _, name in ipairs({
    'typescript-language-server', 'eslint-lsp', 'pyright', 'graphql-language-service-cli',
    'terraform-ls', 'prisma-language-server', 'prettier', 'yapf', 'isort',
  }) do
    local pkg = registry.get_package(name)
    if not pkg:is_installed() then pkg:install() end
  end
end)

-- rust_analyzer comes from rustup (`rustup component add rust-analyzer`), not mason,
-- so it matches the installed toolchain.
vim.lsp.enable({ 'ts_ls', 'eslint', 'pyright', 'graphql', 'terraformls', 'prismals', 'rust_analyzer' })
vim.diagnostic.config({ underline = false, virtual_text = true }) -- like ALE with highlights off

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})

require('conform').setup({
  formatters_by_ft = {
    ['*'] = { 'trim_whitespace', 'trim_newlines' },
    javascript = { 'prettier' },
    javascriptreact = { 'prettier' },
    typescript = { 'prettier' },
    typescriptreact = { 'prettier' },
    graphql = { 'prettier' },
    python = { 'isort', 'yapf' },
    rust = { 'rustfmt' },
    terraform = { 'terraform_fmt' },
  },
  format_on_save = { timeout_ms = 2000, lsp_format = 'fallback' },
})

-- Plugin settings ----------------------------------------------------------------
require('nvim-tree').setup()

-- Django macros
vim.fn.setreg('m', 'iclass (models.Model):jkbbbbbi')
vim.fn.setreg('v', 'iclass (APIView):jkbbbi')

-- Mappings -----------------------------------------------------------------------
local map = vim.keymap.set
local telescope = require('telescope.builtin')

map('n', '<leader>w', '<cmd>w<cr>')
map('', '0', '^')
map('n', 'j', 'gj')
map('n', 'k', 'gk')
map('n', 'B', '^')
map('n', 'E', '$')
map('i', 'jk', '<Esc>')
map('c', '%%', function() return vim.fn.expand('%:h') .. '/' end, { expr = true })
map('', '<C-j>', '<C-w>j')
map('', '<C-k>', '<C-w>k')
map('', '<C-h>', '<C-w>h')
map('', '<C-l>', '<C-w>l')

map('n', '<C-p>', telescope.find_files)
map('n', '<leader>s', telescope.live_grep)
map('n', 'K', telescope.grep_string) -- grep word under cursor

map('n', '<leader>n', '<cmd>NvimTreeToggle<cr>')
map('n', '<leader>u', '<cmd>Undotree<cr>')

map('n', '<leader>gs', '<cmd>G<cr>')
map('n', '<leader>gj', '<cmd>diffget //3<cr>')
map('n', '<leader>gf', '<cmd>diffget //2<cr>')

map('n', '<leader>d', vim.lsp.buf.definition)
map('n', '<leader>D', vim.lsp.buf.type_definition)
map('n', '<leader>r', vim.lsp.buf.references)
map('n', '<leader>en', function() vim.diagnostic.jump({ count = 1, float = true }) end)
map('n', '<leader>ef', function() require('conform').format({ lsp_format = 'fallback' }) end)

-- :RunTs (or :runts) saves and runs the current file with tsx in a terminal split,
-- from nvim's working directory.
vim.api.nvim_create_user_command('RunTs', function()
  local file = vim.api.nvim_buf_get_name(0)
  vim.cmd('update')
  vim.cmd('botright new')
  vim.fn.jobstart({ 'npx', 'tsx', file }, { term = true })
end, {})
map('ca', 'runts', function()
  return vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == 'runts' and 'RunTs' or 'runts'
end, { expr = true })
