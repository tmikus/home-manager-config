local telescope = require "telescope.builtin"

local FORMATTING = "textDocument/formatting"

-- Format with none-ls (prettier, goimports) when it can format this buffer,
-- otherwise with whichever language servers can, so that two formatters don't
-- run one after the other.
local function format(bufnr)
    local use_null_ls = #vim.lsp.get_clients({ bufnr = bufnr, name = "null-ls", method = FORMATTING }) > 0
    vim.lsp.buf.format {
        bufnr = bufnr,
        timeout_ms = 500,
        filter = function(client)
            return not use_null_ls or client.name == "null-ls"
        end,
    }
end

-- Configure diagnostics with signs
vim.diagnostic.config({
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = "",
            [vim.diagnostic.severity.WARN] = "",
            [vim.diagnostic.severity.HINT] = "",
            [vim.diagnostic.severity.INFO] = "",
        },
    },
    float = {
        focus = false,
        focusable = false,
        border = "rounded",
    }
})

-- Create augroups once at module load
local lsp_attach_group = vim.api.nvim_create_augroup("TmikusLspAttach", { clear = true })
local format_on_save_group = vim.api.nvim_create_augroup("TmikusFormatOnSave", { clear = true })

--  This autocmd gets run when an LSP connects to a particular buffer.
vim.api.nvim_create_autocmd("LspAttach", {
    group = lsp_attach_group,
    callback = function(args)
        local bufnr = args.buf

        local nmap = function(keys, func, desc)
            if desc then
                desc = "LSP: " .. desc
            end
            vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
        end

        nmap("<leader>rn", vim.lsp.buf.rename, " Rename symbol")
        nmap("<leader>ca", vim.lsp.buf.code_action, " Show code actions")

        nmap("<leader>gd", vim.lsp.buf.definition, " Go to definition")
        nmap("<leader>cr", telescope.lsp_references, " Show references")
        nmap("<leader>ci", vim.lsp.buf.implementation, " Show implementation")
        nmap("<leader>cy", vim.lsp.buf.type_definition, " Type definition")
        nmap("<leader>ds", telescope.lsp_document_symbols, "[D]ocument [S]ymbols")
        nmap("<leader>ws", telescope.lsp_dynamic_workspace_symbols, "[W]orkspace [S]ymbols")

        nmap("<leader>cd", vim.lsp.buf.hover, " Show documentation")
        nmap("<leader>cs", vim.lsp.buf.signature_help, "Signature Documentation")
        nmap("<leader>cc", vim.lsp.codelens.run, "Run code lens action")

        -- Lesser used LSP functionality
        nmap("<leader>gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
        nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
        nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
        nmap("<leader>wl", function()
            print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
        end, "[W]orkspace [L]ist Folders")

        -- Create a command `:Format` local to the LSP buffer
        vim.api.nvim_buf_create_user_command(bufnr, "Format", function(_)
            format(bufnr)
        end, { desc = "Format current buffer with LSP" })

        -- Format on save - clear existing autocmds for this buffer first
        vim.api.nvim_clear_autocmds({ group = format_on_save_group, buffer = bufnr })
        vim.api.nvim_create_autocmd("BufWritePre", {
            group = format_on_save_group,
            buffer = bufnr,
            callback = function()
                if #vim.lsp.get_clients({ bufnr = bufnr, method = FORMATTING }) > 0 then
                    format(bufnr)
                end
            end,
        })
    end
})

-- nvim-cmp supports additional completion capabilities, so broadcast that to servers
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require("cmp_nvim_lsp").default_capabilities(capabilities)
capabilities.textDocument.completion.completionItem.snippetSupport = true

-- Setup mason so it can manage external tooling. The lazy build hook may have
-- already set it up, and a second setup registers the registries twice.
if not require("mason").has_setup then
    require("mason").setup(require("nv-tmikus.configs.mason"))
end

-- Ensure the servers above are installed
local mason_lspconfig = require "mason-lspconfig"
-- Enable the following language servers
--  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
--
--  Add any additional override configuration in the following tables. They will be passed to
--  the `settings` field of the server config. You must look up that documentation yourself:
-- https://github.com/williamboman/mason-lspconfig.nvim#available-lsp-servers
local all_servers = {
    emmet_ls = {
        filetypes = {
            "css",
            "eruby",
            "html",
            "javascript",
            "javascriptreact",
            "less",
            "sass",
            "scss",
            "svelte",
            "pug",
            "typescriptreact",
            "vue"
        },
        init_options = {
            html = {
                options = {
                    ["bem.enabled"] = true,
                },
            },
        },
    },
    eslint = {},
    gopls = {},
    jsonls = {},
    lua_ls = {
        cmd = { os.getenv("HOME") .. "/.nix-profile/bin/lua-language-server" },
        settings = {
            Lua = {
                workspace = { checkThirdParty = false },
                telemetry = { enable = false },
                diagnostics = {
                    globals = { "vim" },
                },
                format = {
                    enable = true,
                    -- Possible options for format: https://github.com/CppCXY/EmmyLuaCodeStyle/blob/master/lua.template.editorconfig
                    defaultConfig = {
                        align_array_table = "none",
                    },
                },
            },
        },
    },
    markdown_oxide = {},
    pyright = {},
    cssls = {},
    rust_analyzer = {
        cmd = { os.getenv("HOME") .. "/.nix-profile/bin/rust-analyzer" },
    },
    ts_ls = {},
}

-- Servers whose binaries come from Nix (see the `cmd` overrides above), so
-- Mason must not install them and mason-lspconfig won't enable them
local nix_servers = { "lua_ls", "rust_analyzer" }

-- Setup the LSP config for each server with capabilities
for server_name, server_config in pairs(all_servers) do
    server_config.capabilities = capabilities
    vim.lsp.config(server_name, server_config)
end

-- Tell the Mason LSP to install and enable the remaining servers
mason_lspconfig.setup({
    automatic_enable = true,
    ensure_installed = vim.tbl_filter(function(server_name)
        return not vim.tbl_contains(nix_servers, server_name)
    end, vim.tbl_keys(all_servers)),
})
vim.lsp.enable(nix_servers)

-- NoneLS config
local null_ls = require("null-ls")
local all_formatters = {
    goimports = {},
    prettier = {
        filetypes = {
            "javascript",
            "javascriptreact",
            "typescript",
            "typescriptreact",
            "vue",
            "css",
            "scss",
            "less",
            "html",
            "json",
            "jsonc",
            "yaml",
            "markdown",
            "markdown.mdx",
            "graphql",
            "handlebars",
            "astro",
        },
        condition = function(utils)
            return utils.root_has_file({
                ".prettierrc",
                ".prettierrc.json",
                ".prettierrc.yml",
                ".prettierrc.yaml",
                ".prettierrc.json5",
                ".prettierrc.js",
                ".prettierrc.cjs",
                ".prettier.config.js",
                ".prettier.config.cjs",
                ".prettierrc.toml",
            })
        end,
    },
}
-- ESLint diagnostics come from the eslint language server above
local formatting_sources = {}
for k, v in pairs(all_formatters) do
    table.insert(formatting_sources, null_ls.builtins.formatting[k].with(v))
end

null_ls.setup({
    border = "rounded",
    sources = formatting_sources,
})

-- mason-null-ls config
require("mason-null-ls").setup({
    ensure_installed = vim.tbl_keys(all_formatters),
    automatic_installation = false,
})

-- Start go lang support
require("go").setup()
