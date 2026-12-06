local M = {}

M.parsers = {
	"c",
	"cpp",
	"python",
	"zig",
	"lua",
	"bash",
	"json",
	"toml",
	"cmake",
	"vim",
	"vimdoc",
	"query",
	"markdown",
	"markdown_inline",
}

function M.setup()
	require("nvim-treesitter").setup({})
	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("DotfilesTreesitter", { clear = true }),
		callback = function(event)
			-- Unsupported filetypes keep Neovim's ordinary syntax highlighting.
			pcall(vim.treesitter.start, event.buf)
		end,
	})
end

function M.install()
	require("nvim-treesitter").install(M.parsers):wait(300000)
	-- New parser files can be invisible to the runtime search cache until refreshed.
	vim.o.runtimepath = vim.o.runtimepath
	for _, language in ipairs(M.parsers) do
		local loaded, err = vim.treesitter.language.add(language)
		assert(loaded, err or ("Parser missing after installation: " .. language))
	end
end

return M
