local home = vim.uv.os_homedir()

-- Paths are relative to the home folder and matched ignoring case (e.g. documents or Documents).
-- Only folders that exist on the current machine are used, so any combination of these can be present.
local obsidian_vaults = {
	"documents/notes/personal",
	"documents/notes/teknolab",
	"documents/notes/work",
}

local blog = {
	root = "code/davincium/blog",
	content = "content",
	resources = "resources",
}

-- macOS filesystems are case-insensitive, so ~/documents and ~/Documents are the same folder
local case_insensitive = vim.fn.has("mac") == 1

local function realpath(path) return vim.uv.fs_realpath(path) end

-- Returns every existing folder under each of dirs matching the relative path, ignoring case in each component
local function find_dirs(dirs, relative)
	local candidates = dirs
	for component in relative:gmatch("[^/]+") do
		local next_candidates = {}
		for _, dir in ipairs(candidates) do
			for name, type in vim.fs.dir(dir) do
				local path = dir .. "/" .. name
				if name:lower() == component:lower() and (type == "directory" or vim.fn.isdirectory(path) == 1) then
					local resolved = realpath(path)
					if resolved and not vim.tbl_contains(next_candidates, resolved) then table.insert(next_candidates, resolved) end
				end
			end
		end
		candidates = next_candidates
	end
	return candidates
end

local function find_home_dirs(relative) return find_dirs({ realpath(home) }, relative) end

local function existing_dirs(paths)
	local dirs = {}
	for _, path in ipairs(paths) do
		vim.list_extend(dirs, find_home_dirs(path))
	end
	return dirs
end

local function existing_blogs()
	local blogs = {}
	for _, root in ipairs(find_home_dirs(blog.root)) do
		local resources = find_dirs({ root }, blog.resources)[1] or (root .. "/" .. blog.resources)
		for _, content in ipairs(find_dirs({ root }, blog.content)) do
			table.insert(blogs, { content = content, resources = resources })
		end
	end
	return blogs
end

local function strip_prefix(path, dir)
	local prefix = dir .. "/"
	local head = path:sub(1, #prefix)
	if case_insensitive then
		head, prefix = head:lower(), prefix:lower()
	end
	if head == prefix then return path:sub(#prefix + 1) end
	return nil
end

return {
	"3rd/image.nvim",
	event = "VeryLazy",
	dependencies = { "luarocks.nvim" },
	config = function(_, opts)
		local vaults = existing_dirs(obsidian_vaults)
		local blogs = existing_blogs()

		opts.integrations = {
			markdown = {
				only_render_image_at_cursor = false,
				only_render_image_at_cursor_mode = "inline",
				clear_in_insert_mode = true,
				resolve_image_path = function(document_path, image_path, fallback)
					local document = realpath(document_path) or document_path

					-- <vault>/dir/note.md -> <vault>/assets/dir/_resources/note.resources/<image>
					for _, vault in ipairs(vaults) do
						local relative = strip_prefix(document, vault)
						if relative then
							local dir = vim.fs.dirname(relative)
							local name = vim.fs.basename(relative):gsub("%.md$", "")
							local parts = { vault, "assets" }
							if dir ~= "." then table.insert(parts, dir) end
							table.insert(parts, "_resources")
							table.insert(parts, name .. ".resources")
							table.insert(parts, image_path)
							return table.concat(parts, "/")
						end
					end

					for _, b in ipairs(blogs) do
						if strip_prefix(document, b.content) then return b.resources .. image_path end
					end

					return fallback(document_path, image_path)
				end,
			},
		}

		require("image").setup(opts)
	end,
}
