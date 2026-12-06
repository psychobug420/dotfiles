return {
	{
		"sainnhe/gruvbox-material",
		lazy = false,
		priority = 1000,
		config = function()
			vim.o.background = "dark"
			vim.g.gruvbox_material_background = "medium"
			vim.g.gruvbox_material_foreground = "material"
			vim.g.gruvbox_material_transparent_background = 0
			vim.g.gruvbox_material_enable_italic = 1
			vim.cmd.colorscheme("gruvbox-material")
		end,
	},
	{ "nvim-lualine/lualine.nvim", opts = { options = { theme = "gruvbox-material", icons_enabled = false } } },
	{
		"lewis6991/gitsigns.nvim",
		opts = {
			on_attach = function(buffer)
				local gs = require("gitsigns")
				vim.keymap.set("n", "<leader>gh", gs.preview_hunk, { buffer = buffer, desc = "Preview Git hunk" })
				vim.keymap.set("n", "<leader>gb", gs.blame_line, { buffer = buffer, desc = "Git blame for line" })
			end,
		},
	},
	{
		"folke/which-key.nvim",
		lazy = false,
		opts = {
			preset = "modern",
			delay = 300,
			icons = { mappings = false },
			spec = {
				{ "<leader>b", group = "Buffers" },
				{ "<leader>c", group = "Code", mode = { "n", "v" } },
				{ "<leader>d", group = "Debug", mode = { "n", "v" } },
				{ "<leader>f", group = "Find" },
				{ "<leader>g", group = "Git" },
				{ "<leader>q", group = "Quit" },
				{ "<leader>r", group = "Rename" },
				{ "<leader>s", group = "Splits" },
				{ "<leader>t", group = "Toggles" },
				{ "<leader>x", group = "Diagnostics" },
			},
		},
		keys = {
			{
				"<leader>?",
				function()
					require("which-key").show({ keys = "<Space>", loop = true })
				end,
				mode = { "n", "v" },
				desc = "Show Space-leader keybindings",
			},
		},
	},
	{ "echasnovski/mini.pairs", version = "*", opts = {} },
	{ "echasnovski/mini.surround", version = "*", opts = {} },
	{
		"nvim-telescope/telescope.nvim",
		version = "0.1.8",
		dependencies = {
			"nvim-lua/plenary.nvim",
			{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		},
		config = function()
			local telescope = require("telescope")
			telescope.setup({
				pickers = { find_files = { hidden = true } },
				defaults = { file_ignore_patterns = { "%.git/" } },
			})
			telescope.load_extension("fzf")
			local builtin = require("telescope.builtin")
			for key, entry in pairs({
				ff = { builtin.find_files, "Find files" },
				fg = { builtin.live_grep, "Search project text" },
				fb = { builtin.buffers, "Find buffers" },
				fh = { builtin.help_tags, "Search help" },
				fr = { builtin.oldfiles, "Recent files" },
				fs = { builtin.lsp_document_symbols, "Document symbols" },
				fd = { builtin.diagnostics, "Find diagnostics" },
				fk = { builtin.keymaps, "Search all keybindings" },
				gs = { builtin.git_status, "Git status" },
				gc = { builtin.git_commits, "Git commits" },
			}) do
				vim.keymap.set("n", "<leader>" .. key, entry[1], { desc = entry[2] })
			end
		end,
	},
}
