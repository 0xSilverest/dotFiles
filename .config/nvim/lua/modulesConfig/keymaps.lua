local map = vim.keymap.set

-- NvimTree shortcuts
map('n', '<C-s>', ':Oil<CR>', { silent = true, desc = 'File explorer (Oil)' })

-- Traversing splits
map('n', '<C-J>', '<C-W><C-J>', { silent = true, desc = 'Window down' })
map('n', '<C-K>', '<C-W><C-K>', { silent = true, desc = 'Window up' })
map('n', '<C-L>', '<C-W><C-L>', { silent = true, desc = 'Window right' })
map('n', '<C-H>', '<C-W><C-H>', { silent = true, desc = 'Window left' })

-- Trouble
map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", { silent = true, desc = 'Diagnostics (all)' })
map("n", "<leader>xw", "<cmd>Trouble diagnostics toggle<cr>", { silent = true, desc = 'Diagnostics (workspace)' })
map("n", "<leader>xd", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", { silent = true, desc = 'Diagnostics (buffer)' })
map("n", "<leader>xl", "<cmd>Trouble loclist toggle<cr>", { silent = true, desc = 'Location list' })
map("n", "<leader>xq", "<cmd>Trouble qflist toggle<cr>", { silent = true, desc = 'Quickfix list' })
map("n", "gR", "<cmd>Trouble lsp_references toggle<cr>", { silent = true, desc = 'References (Trouble)' })

-- Hop
map("n", "<leader>hw", "<cmd>HopWord<cr>", { silent = true, desc = 'Hop to word' })
map("n", "<leader>hl", "<cmd>HopLine<cr>", { silent = true, desc = 'Hop to line' })
map("n", "<leader>hp", "<cmd>HopPattern<cr>", { silent = true, desc = 'Hop to pattern' })

-- Telescope (lazy-loaded)
local function ts(picker, opts)
    return function() require('telescope.builtin')[picker](opts) end
end

map('n', '<leader>tb', ts('buffers'), { silent = true, desc = 'Buffers' })
map('n', '<leader>tf', ts('find_files', { previewer = false }), { silent = true, desc = 'Find files' })
map('n', '<leader>tbf', ts('current_buffer_fuzzy_find'), { silent = true, desc = 'Fuzzy find in buffer' })
map('n', '<leader>th', ts('help_tags'), { silent = true, desc = 'Help tags' })
map('n', '<leader>tt', ts('tags'), { silent = true, desc = 'Tags' })
map('n', '<leader>td', ts('grep_string'), { silent = true, desc = 'Grep word under cursor' })
map('n', '<leader>tg', ts('live_grep'), { silent = true, desc = 'Live grep' })
map('n', '<leader>to', ts('tags', { only_current_buffer = true }), { silent = true, desc = 'Tags in buffer' })
map('n', '<leader>tk', ts('keymaps'), { silent = true, desc = 'Search keymaps' })
map('n', '<leader>tm', function() require('telescope').extensions.metals.commands() end, { silent = true, desc = 'Metals commands' })

-- Resize
map('n', '<leader>rs', '<cmd>SmartResizeMode<CR>', { silent = true, desc = 'Resize mode' })

-- Buffer navigation
map('n', '<leader>bn', ':bnext<CR>', { desc = 'Next buffer' })
map('n', '<leader>bp', ':bprevious<CR>', { desc = 'Previous buffer' })
map('n', '<leader>bd', ':bdelete<CR>', { desc = 'Delete buffer' })

-- Quick save
map('n', '<leader>s', ':w<CR>', { desc = 'Save' })
