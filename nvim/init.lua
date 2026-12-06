if vim.fn.has("nvim-0.12") == 0 then
	error("This config needs Neovim 0.12 or newer. Rerun ./install.sh to upgrade.")
end

vim.g.mapleader = " "
vim.g.maplocalleader = " "
require("config.options")
require("config.keymaps")
require("config.lazy")
