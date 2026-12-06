return {
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			"rcarriga/nvim-dap-ui",
			"nvim-neotest/nvim-nio",
			"mfussenegger/nvim-dap-python",
		},
		config = function()
			local dap = require("dap")
			local ui = require("dapui")
			ui.setup()
			dap.listeners.after.event_initialized["dotfiles-ui"] = function()
				ui.open()
			end
			dap.listeners.before.event_terminated["dotfiles-ui"] = function()
				ui.close()
			end
			dap.listeners.before.event_exited["dotfiles-ui"] = function()
				ui.close()
			end

			dap.adapters.lldb = {
				type = "executable",
				command = require("config.tools").brew_tool("lldb", "lldb-dap"),
				name = "lldb",
				options = { initialize_timeout_sec = 20 },
			}
			for _, language in ipairs({ "c", "cpp", "zig" }) do
				dap.configurations[language] = {
					{
						name = "Launch executable (LLDB)",
						type = "lldb",
						request = "launch",
						program = function()
							return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file")
						end,
						cwd = "${workspaceFolder}",
						stopOnEntry = false,
						args = function()
							-- The delimiter preserves spaces inside an argument.
							local input = vim.fn.input("Arguments (use | to separate): ")
							return input == "" and {} or vim.split(input, "|", { plain = true })
						end,
					},
				}
			end

			local debugpy = (vim.env.XDG_DATA_HOME or (vim.env.HOME .. "/.local/share"))
				.. "/dotfiles/debugpy/bin/python"
			if vim.fn.executable(debugpy) == 1 then
				require("dap-python").setup(debugpy)
				require("dap-python").resolve_python = require("config.tools").project_python
			else
				vim.schedule(function()
					vim.notify("Python debugger missing: run ./install.sh", vim.log.levels.WARN)
				end)
			end

			local map = vim.keymap.set
			map("n", "<F5>", dap.continue, { desc = "Debug: start / continue" })
			map("n", "<F10>", dap.step_over, { desc = "Debug: step over" })
			map("n", "<F11>", dap.step_into, { desc = "Debug: step into" })
			map("n", "<F12>", dap.step_out, { desc = "Debug: step out" })
			map("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug: toggle breakpoint" })
			map("n", "<leader>dB", function()
				dap.set_breakpoint(vim.fn.input("Condition: "))
			end, { desc = "Debug: conditional breakpoint" })
			map("n", "<leader>dc", dap.continue, { desc = "Debug: start / continue" })
			map("n", "<leader>dn", dap.step_over, { desc = "Debug: step over" })
			map("n", "<leader>di", dap.step_into, { desc = "Debug: step into" })
			map("n", "<leader>do", dap.step_out, { desc = "Debug: step out" })
			map("n", "<leader>du", ui.toggle, { desc = "Debug: toggle UI" })
			map("n", "<leader>dq", dap.terminate, { desc = "Debug: terminate" })
			map({ "n", "v" }, "<leader>de", ui.eval, { desc = "Debug: evaluate expression" })
		end,
	},
}
