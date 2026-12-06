local M = {}

-- Keg-only LLVM/LLDB tools are not necessarily on the shell PATH.
function M.brew_tool(formula, executable)
	local on_path = vim.fn.exepath(executable)
	if on_path ~= "" then
		return on_path
	end
	local prefix = vim.env.HOMEBREW_PREFIX
	if not prefix then
		prefix = vim.uv.fs_stat("/opt/homebrew/bin/brew") and "/opt/homebrew" or "/usr/local"
	end
	local candidate = prefix .. "/opt/" .. formula .. "/bin/" .. executable
	return vim.fn.executable(candidate) == 1 and candidate or executable
end

function M.project_python(root)
	root = root or vim.fs.root(0, { "pyproject.toml", "setup.py", ".git" }) or vim.fn.getcwd()
	for _, path in ipairs({ root .. "/.venv/bin/python", root .. "/venv/bin/python" }) do
		if vim.fn.executable(path) == 1 then
			return path
		end
	end
	if vim.env.VIRTUAL_ENV and vim.fn.executable(vim.env.VIRTUAL_ENV .. "/bin/python") == 1 then
		return vim.env.VIRTUAL_ENV .. "/bin/python"
	end
	return vim.fn.exepath("python3")
end

return M
