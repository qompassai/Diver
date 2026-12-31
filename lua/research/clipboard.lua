-- /qompassai/Diver/lua/research/clipboard.lua
-- Qompass AI Diver Clipboard Integration for Wayland/X11
---@module 'research.clipboard'
local M = {}
---@param debug boolean?
function M.setup(debug)
	local function log(msg, level)
		if debug then
			vim.schedule(function()
				vim.echo('[clipboard] ' .. msg, level or vim.log.levels.INFO)
			end)
		end
	end
	if vim.fn.has('unix') ~= 1 then
		log('Unsupported platform (not unix)', vim.log.levels.WARN)
		return
	end
	-- WSL2 (B17): no Wayland/X11 clipboard in a stock install, but
	-- Windows interop is right there -- clip.exe copies, PowerShell
	-- pastes (the Neovim-docs WslClipboard shape).
	if require('utils.platform').is_wsl and vim.fn.executable('clip.exe') == 1 then
		vim.g.clipboard = {
			name = 'WslClipboard',
			copy = {
				['+'] = 'clip.exe',
				['*'] = 'clip.exe',
			},
			paste = {
				['+'] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
				['*'] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
			},
			cache_enabled = 0,
		}
		log('using WSL clipboard (clip.exe)')
	elseif vim.fn.executable('wl-copy') == 1 and vim.fn.executable('wl-paste') == 1 then
		vim.g.clipboard = {
			name = 'wl-clipboard',
			copy = {
				['+'] = 'wl-copy --foreground --type text/plain',
				['*'] = 'wl-copy --primary --foreground --type text/plain',
			},
			paste = {
				['+'] = 'wl-paste --no-newline',
				['*'] = 'wl-paste --primary --no-newline',
			},
			cache_enabled = 1,
		}
		log('using wl-clipboard ✅')
	elseif vim.fn.executable('xclip') == 1 then
		vim.g.clipboard = {
			name = 'xclip',
			copy = {
				['+'] = 'xclip -selection clipboard',
				['*'] = 'xclip -selection primary',
			},
			paste = {
				['+'] = 'xclip -selection clipboard -o',
				['*'] = 'xclip -selection primary -o',
			},
			cache_enabled = 1,
		}
		log('using xclip ✅')
	elseif vim.fn.executable('xsel') == 1 then
		vim.g.clipboard = {
			name = 'xsel',
			copy = {
				['+'] = 'xsel --clipboard --input',
				['*'] = 'xsel --primary --input',
			},
			paste = {
				['+'] = 'xsel --clipboard --output',
				['*'] = 'xsel --primary --output',
			},
			cache_enabled = 1,
		}
		log('using xsel ✅')
	else
		log('No supported clipboard tool found ❌', vim.log.levels.WARN)
	end
end

return M
