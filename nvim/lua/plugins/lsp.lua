return {
	{
		"hrsh7th/nvim-cmp",
		dependencies = { "hrsh7th/cmp-nvim-lsp", "hrsh7th/cmp-buffer", "hrsh7th/cmp-path" },
		config = function()
			local cmp = require("cmp")
			cmp.setup({
				snippet = {
					expand = function(args)
						vim.snippet.expand(args.body)
					end,
				},
				mapping = cmp.mapping.preset.insert({
					["<C-Space>"] = cmp.mapping.complete(),
					["<C-n>"] = cmp.mapping.select_next_item(),
					["<C-p>"] = cmp.mapping.select_prev_item(),
					["<C-e>"] = cmp.mapping.abort(),
					["<CR>"] = cmp.mapping.confirm({ select = false }),
				}),
				sources = cmp.config.sources({ { name = "nvim_lsp" }, { name = "path" } }, { { name = "buffer" } }),
			})
		end,
	},
	{
		"neovim/nvim-lspconfig",
		dependencies = { "hrsh7th/cmp-nvim-lsp" },
		config = function()
			local capabilities = require("cmp_nvim_lsp").default_capabilities()
			local tools = require("config.tools")
			vim.lsp.config("*", { capabilities = capabilities })
			vim.lsp.config("clangd", {
				cmd = {
					tools.brew_tool("llvm", "clangd"),
					"--background-index",
					"--clang-tidy",
					"--completion-style=detailed",
				},
			})
			vim.lsp.config("pyright", {
				before_init = function(_, config)
					config.settings.python.pythonPath = tools.project_python(config.root_dir)
				end,
				settings = { python = { analysis = { typeCheckingMode = "basic", autoSearchPaths = true } } },
			})
			vim.lsp.config("ruff", { cmd = { "ruff", "server" } })
			vim.lsp.config("zls", {})
			vim.lsp.enable({ "clangd", "pyright", "ruff", "zls" })
			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(event)
					local client = vim.lsp.get_client_by_id(event.data.client_id)
					if client and client.name == "ruff" then
						client.server_capabilities.hoverProvider = false
					end
					local function map(key, action, desc)
						vim.keymap.set("n", key, action, { buffer = event.buf, desc = desc })
					end
					map("gd", vim.lsp.buf.definition, "Go to definition")
					map("gr", require("telescope.builtin").lsp_references, "Find references")
					map("gI", vim.lsp.buf.implementation, "Go to implementation")
					map("K", vim.lsp.buf.hover, "Hover documentation")
					map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
					map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
					map("<leader>ca", vim.lsp.buf.code_action, "Code action")
					map("<leader>cd", vim.lsp.buf.definition, "Go to definition")
					map("<leader>cD", vim.lsp.buf.declaration, "Go to declaration")
					map("<leader>ci", vim.lsp.buf.implementation, "Go to implementation")
					map("<leader>cR", require("telescope.builtin").lsp_references, "Find references")
					map("<leader>ck", vim.lsp.buf.hover, "Hover documentation")
					if client and client.name == "clangd" then
						map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<CR>", "Switch source / header")
					end
				end,
			})
		end,
	},
	{
		"stevearc/conform.nvim",
		opts = {
			formatters_by_ft = {
				c = { "clang_format" },
				cpp = { "clang_format" },
				python = { "ruff_format" },
				zig = { "zigfmt" },
				lua = { "stylua" },
				sh = { "shfmt" },
			},
			formatters = {
				clang_format = {
					command = function()
						return require("config.tools").brew_tool("llvm", "clang-format")
					end,
				},
			},
		},
		keys = {
			{
				"<leader>cf",
				function()
					require("conform").format({ async = true, lsp_format = "fallback" })
				end,
				mode = { "n", "v" },
				desc = "Format buffer or selection",
			},
		},
	},
}
