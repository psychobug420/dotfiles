-- Loaded with --cmd before init.lua, so lazy.nvim setup errors fail our checks.
vim.g.dotfiles_startup_errors = {}
local notify = vim.notify
vim.notify = function(message, level, opts)
	if level == vim.log.levels.ERROR then
		local errors = vim.g.dotfiles_startup_errors
		errors[#errors + 1] = tostring(message)
		vim.g.dotfiles_startup_errors = errors
	end
	return notify(message, level, opts)
end
