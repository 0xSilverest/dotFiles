local mason = require("mason")
local mason_lspconfig = require("mason-lspconfig")

mason.setup({
    ui = {
        icons = {
            package_installed = "✓",
            package_pending = "➜",
            package_uninstalled = "✗"
        }
    }
})

mason_lspconfig.setup({
    ensure_installed = {
        "clangd", "bashls", "yamlls", "jsonls", "dockerls",
        "gradle_ls", "zls", "eslint", "lua_ls"
    },
})

-- Keymaps are better set once via LspAttach autocmd rather than per-server
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local bufnr = args.buf
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        local function map(lhs, rhs, desc)
            vim.keymap.set('n', lhs, rhs, { silent = true, buffer = bufnr, desc = desc })
        end

        map('gD', vim.lsp.buf.declaration, 'Go to declaration')
        map('gd', vim.lsp.buf.definition, 'Go to definition')
        map('K', vim.lsp.buf.hover, 'Hover docs')
        map('gi', vim.lsp.buf.implementation, 'Go to implementation')
        map('gr', vim.lsp.buf.references, 'References')
        map('<leader>wa', vim.lsp.buf.add_workspace_folder, 'Add workspace folder')
        map('<leader>wr', vim.lsp.buf.remove_workspace_folder, 'Remove workspace folder')
        map('<leader>wl', function()
            print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
        end, 'List workspace folders')
        map('<leader>D', vim.lsp.buf.type_definition, 'Type definition')
        map('<leader>rn', vim.lsp.buf.rename, 'Rename symbol')
        map('<leader>ca', vim.lsp.buf.code_action, 'Code action')
        map('<leader>so', function() require('telescope.builtin').lsp_document_symbols() end, 'Document symbols')
        map('<leader>f', function() vim.lsp.buf.format({ async = true }) end, 'Format buffer')

        if client and client.server_capabilities.inlayHintProvider then
            vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
        end

        if client and client.name == "clangd" then
            local root_dir = client.config.root_dir or vim.fn.getcwd()
            vim.api.nvim_set_current_dir(root_dir)
        end
    end,
})

vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

vim.lsp.config('clangd', {
    cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--query-driver=/usr/bin/gcc",
        "--compile-commands-dir=.",
        "-j=12",
    },
    filetypes = { "c", "cpp", "objc", "objcpp" },
    root_markers = { 'compile_commands.json', 'compile_flags.txt', '.git' },
    init_options = {
        compilationDatabasePath = "build",
    },
})

vim.lsp.config('zls', {
    settings = {
        zls = {
            enable_inlay_hints = true,
            enable_snippets = true,
            warn_style = true,
        },
    },
})

vim.lsp.enable({
    'clangd', 'bashls', 'yamlls', 'jsonls', 'ts_ls', 'gradle_ls', 'zls',
    'eslint', 'lua_ls',
})
