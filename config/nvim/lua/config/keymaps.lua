-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local map = vim.keymap.set
-- local unmap = vim.keymap.del

-- Don't ever start with leader in the map_common function, u dont want that in insert mode
local function map_common(combo, command, opts) map({ "n", "i", "x", "s" }, combo, command, opts) end

local function map_normal(combo, command, opts) map("n", combo, command, opts) end

local function map_visual(combo, command, opts) map("v", combo, command, opts) end

--@param s string
---@return string
local function cmd(s)
	if string.find(s, "<cr>") then
		return "<cmd>" .. s
	else
		return "<cmd>" .. s .. "<cr>"
	end
end

local keymaps = {}

-- Git helper functions
local function get_github_url()
	local remote_url = vim.fn.systemlist("git config --get remote.origin.url")[1]
	if not remote_url then
		vim.notify("Not a git repository or no origin remote", vim.log.levels.ERROR)
		return nil
	end

	-- Convert SSH URL to HTTPS format
	-- git@github.com:user/repo.git -> https://github.com/user/repo
	local github_url = remote_url:gsub("^git@github%.com:", "https://github.com/")
	github_url = github_url:gsub("%.git$", "")

	-- Handle HTTPS URLs
	github_url = github_url:gsub("^https://github%.com/(.*)%.git$", "https://github.com/%1")

	return github_url
end

local function open_commit_in_github()
	local github_url = get_github_url()
	if not github_url then return end

	local line = vim.fn.line(".")
	local file = vim.fn.expand("%:p")

	-- Get the commit hash for the current line
	local blame_output = vim.fn.systemlist("git blame -L " .. line .. "," .. line .. " --porcelain " .. file)[1]
	if not blame_output then
		vim.notify("Could not get git blame information", vim.log.levels.ERROR)
		return
	end

	local commit_hash = blame_output:match("^(%x+)")
	if not commit_hash or commit_hash:match("^0+$") then
		vim.notify("Line not committed yet", vim.log.levels.WARN)
		return
	end

	local url = github_url .. "/commit/" .. commit_hash
	vim.fn.system("xdg-open '" .. url .. "'")
	vim.notify("Opening: " .. url)
end

local function open_repo_in_github()
	local github_url = get_github_url()
	if not github_url then return end

	vim.fn.system("xdg-open '" .. github_url .. "'")
	vim.notify("Opening: " .. github_url)
end

---@param emulator boolean
local function viewdroid(emulator)
	local devices = {}
	for _, line in ipairs(vim.fn.systemlist("adb devices -l")) do
		local serial, state = line:match("^(%S+)%s+(%S+)")
		if serial and state == "device" and (serial:match("^emulator%-") ~= nil) == emulator then
			local model = line:match("model:(%S+)") or serial
			table.insert(devices, { serial = serial, label = model:gsub("_", " ") .. " (" .. serial .. ")" })
		end
	end

	local function launch(device)
		vim.cmd("TermExec cmd='~/.dotfiles/scripts/viewdroid.sh " .. device.serial .. "' open=0")
	end

	if #devices == 0 then
		vim.notify("No " .. (emulator and "emulators" or "devices") .. " found", vim.log.levels.WARN)
	elseif #devices == 1 then
		launch(devices[1])
	else
		vim.ui.select(devices, {
			prompt = "Select device for scrcpy",
			format_item = function(item) return item.label end,
		}, function(choice)
			if choice then launch(choice) end
		end)
	end
end

keymaps.flutter = function(_, _) -- client,buffer
	map_normal("<leader>cO", cmd(":FlutterOutlineToggle"), { desc = "Property/Function [O]utline", remap = true })
	map_normal("<leader>cD", cmd(":FlutterDevices"), { desc = "[D]evices (Flutter)", remap = true })
	map_normal("<leader>cE", cmd(":FlutterEmulators"), { desc = "[E]mulators (Flutter)", remap = true })
	map_normal("<leader>ch", cmd(":FlutterReload"), { desc = "[h]ot Reload (Flutter)", remap = true })
	map_normal("<leader>cH", cmd(":FlutterRestart"), { desc = "[H]ot Restart (Flutter)", remap = true })
	map_normal("<leader>D", cmd(":FlutterDevices"), { desc = "[D]evices (Flutter)", remap = true })
	map_normal("<leader>R", cmd(":FlutterRestart"), { desc = "[R]estart (Flutter)", remap = true })
	map_normal("<leader>cL", cmd(":FlutterRun"), { desc = "[L]aunch (Flutter)", remap = true })
	map_normal("<leader>cQ", cmd(":FlutterQuit"), { desc = "[Q]uit (Flutter)", remap = true })
	map_normal("<leader>cv", function() viewdroid(false) end, { desc = "[v]iewdroid device (scrcpy)", remap = true })
	map_normal("<leader>cVd", function() viewdroid(false) end, { desc = "Viewdroid device (scrcpy)", remap = true })
	map_normal("<leader>cVe", function() viewdroid(true) end, { desc = "Viewdroid emulator (scrcpy)", remap = true })
	map_normal("<leader>cVq", cmd(":2TermExec cmd='killall scrcpy' open=0"), { desc = "Viewdroid quit (scrcpy)", remap = true })
	map_normal("<leader>cVt", cmd(":ToggleTerm"), { desc = "Viewdroid terminal", remap = true })
end

-- Coding
map({ "n", "v" }, "<C-K>", "gcc<esc>", { desc = "Comment selected line(s)", remap = true })
map_visual("<leader>.", "gc", { desc = "Comment selected text", remap = true })
map_normal("<leader>ut", cmd(":set list!"), { desc = "Toggle tabs indicator", remap = true })
map_normal("<leader>ct", cmd("TodoTelescope"), { desc = "List [t]odos", remap = true })
map_normal("<leader>cd", require("utils.ui").open_diagnostics, { desc = "List [d]iagnostics", remap = true })
map_normal("<leader>cs", cmd(":noa w"), { desc = "Save file without formatting", remap = true })

-- map("n", "<TAB>", ">>", { remap = true })
-- map("n", "<S-TAB>", "<<", { remap = true })
-- map("v", "<TAB>", "<S->>gv", { remap = true })
-- map("v", "<S-TAB>", "<S-<>gv", { remap = true })

-- Git
map_normal("<leader>gb", cmd(":Gitsigns toggle_current_line_blame"), { desc = "Toggle Blame", remap = true })
map_normal("<leader>go", open_commit_in_github, { desc = "Open commit in GitHub", remap = true })
map_normal("<leader>gO", open_repo_in_github, { desc = "Open repo in GitHub", remap = true })
map_normal("<leader>gr", open_repo_in_github, { desc = "Open [r]epo in GitHub", remap = true })

-- map_normal("<leader>aD", cmd(':lua vim.fn.system("rm -Rf ~/.local/state/nvim/avante")<CR>'), { desc = "Clear Avante", noremap = true, silent = true })

-- Files
map_common("<C-S>", cmd(":update<cr><esc>"), { desc = "Save file", remap = true })
map_normal("<leader>bs", cmd(":noa w"), { desc = "Save file without formatting", remap = true })
map_normal("<leader>ft", cmd("Telescope filetypes"), { desc = "Select filetype for buffer", remap = true })

-- Top Tabs
map_common("<A-Left>", cmd("BufferLineCyclePrev"), { desc = "Go to previous file", remap = true })
map_common("<A-Right>", cmd("BufferLineCycleNext"), { desc = "Go to next file", remap = true })
map_common("<A-Tab>", cmd("e #"), { desc = "Switch to Other file" })

-- General
map_common("<C-b>", cmd("Neotree toggle"), { desc = "Open filetree", remap = true })
map_common("<C-f>", function() Snacks.picker.lines() end, { desc = "Search current file", remap = true })
map_common("<C-t>", cmd("Telescope filetypes"), { desc = "Select filetype", remap = true })
map_normal("<leader>cos", cmd("e .env"), { desc = "Open [s]ecret .env file", remap = true })
map_normal("<leader>uS", cmd("Screenkey toggle"), { desc = "Toggle [S]creenkey", remap = true })

map_normal("<leader>nl", cmd("Lazy"), { desc = "Open [l]azy package manager", remap = true })
map_normal("<leader>nh", cmd("LazyHealth"), { desc = "Open lazy [h]ealth", remap = true })
map_normal("<leader>nm", cmd("Mason"), { desc = "Open [m]ason package manager", remap = true })
map_normal("<leader>nn", Snacks.notifier.show_history, { desc = "Open recent [n]otifications", remap = true })


return keymaps
