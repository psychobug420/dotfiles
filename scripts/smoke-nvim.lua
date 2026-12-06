-- Run after normal startup; make configuration errors fail the headless process.
local ok, err = pcall(function()
	assert(vim.g.dotfiles_startup_errors, "Startup error collector was not loaded")
	local config = require("lazy.core.config")
	for _, plugin in pairs(config.plugins) do
		assert(plugin._.installed, "Plugin is not installed: " .. plugin.name)
		assert(not require("lazy.core.plugin").has_errors(plugin), "Plugin task failed: " .. plugin.name)
	end
	assert(vim.fn.maparg("<leader>ff", "n") ~= "", "Telescope mapping missing")
	assert(vim.fn.maparg("<leader>db", "n") ~= "", "Debugger mapping missing")
	assert(vim.fn.maparg("<leader>?", "n") ~= "", "Keybinding help mapping missing")
	assert(vim.fn.maparg("<leader>cf", "n") ~= "", "Code format mapping missing")
	assert(vim.fn.maparg("<leader>f", "n") == "", "Find prefix conflicts with a mapping")
	for _, language in ipairs(require("config.highlighting").parsers) do
		assert(vim.treesitter.language.add(language), "Tree-sitter parser missing: " .. language)
	end
	require("telescope").load_extension("fzf")
	require("cmp")
	require("conform")
	local dap = require("dap")
	assert(dap.adapters.lldb and dap.adapters.lldb.command, "LLDB adapter missing")
	for _, language in ipairs({ "c", "cpp", "zig" }) do
		assert(#dap.configurations[language] > 0, "Debug launch missing: " .. language)
	end
	assert(dap.adapters.python, "Python debug adapter missing; rerun installer")
	for _, server in ipairs({ "clangd", "pyright", "ruff", "zls" }) do
		assert(vim.lsp.is_enabled(server), "LSP not enabled: " .. server)
	end
	-- Require each plugin to have completed setup without recorded startup errors.
	local settled = false
	vim.schedule(function()
		settled = true
	end)
	assert(
		vim.wait(1000, function()
			return settled
		end),
		"Startup callbacks did not finish"
	)
	assert(#vim.g.dotfiles_startup_errors == 0, table.concat(vim.g.dotfiles_startup_errors, "\n"))
	assert(vim.v.errmsg == "", vim.v.errmsg)
end)
if not ok then
	vim.api.nvim_err_writeln(tostring(err))
	vim.cmd("cquit 1")
end
