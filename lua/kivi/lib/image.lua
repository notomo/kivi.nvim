local M = {}

local PNG_SIGNATURE = "\137PNG\r\n\26\n"

--- @param data string
--- @return integer?, integer?
local function png_size(data)
  if data:sub(1, #PNG_SIGNATURE) ~= PNG_SIGNATURE or data:sub(13, 16) ~= "IHDR" then
    return nil
  end
  local w1, w2, w3, w4, h1, h2, h3, h4 = data:byte(17, 24)
  if not h4 then
    return nil
  end
  local width = ((w1 * 256 + w2) * 256 + w3) * 256 + w4
  local height = ((h1 * 256 + h2) * 256 + h3) * 256 + h4
  return width, height
end

--- @param path string
--- @return string?
function M.read_png(path)
  local f = io.open(path, "rb")
  if not f then
    return nil
  end
  local header = f:read(#PNG_SIGNATURE)
  f:close()
  if header ~= PNG_SIGNATURE then
    return nil
  end
  return vim.fn.readblob(path)
end

-- cell height / cell width (approximate)
local CELL_ASPECT = 2

--- @param pixel_width integer
--- @param pixel_height integer
--- @param max_width integer
--- @param max_height integer
--- @return integer, integer
local function fit(pixel_width, pixel_height, max_width, max_height)
  local ratio = pixel_height / pixel_width / CELL_ASPECT
  local width = math.min(max_width, pixel_width)
  width = math.max(1, math.min(width, math.floor(max_height / ratio)))
  local height = math.max(1, math.min(max_height, math.ceil(width * ratio)))
  return width, height
end

local current_close = function() end

function M.close()
  current_close()
end

--- @param data string png bytes
function M.preview(data)
  M.close()

  local max_width = math.max(1, math.min(80, vim.o.columns - 4))
  local max_height = math.max(1, math.min(30, vim.o.lines - vim.o.cmdheight - 4))
  local pixel_width, pixel_height = png_size(data)
  local width, height = max_width, max_height
  if pixel_width and pixel_height and pixel_width > 0 and pixel_height > 0 then
    width, height = fit(pixel_width, pixel_height, max_width, max_height)
  end

  local source_bufnr = vim.api.nvim_get_current_buf()
  local bufnr = vim.api.nvim_create_buf(false, true)
  vim.bo[bufnr].bufhidden = "wipe"
  local window_id = vim.api.nvim_open_win(bufnr, false, {
    relative = "editor",
    anchor = "NE",
    row = 0,
    col = vim.o.columns,
    width = width,
    height = height,
    border = "single",
    style = "minimal",
    focusable = false,
  })

  -- 1-indexed position inside the border
  local image_id = vim.ui.img.set(data, {
    row = 2,
    col = vim.o.columns - width,
    width = width,
    height = height,
    zindex = 50,
  })

  local group = vim.api.nvim_create_augroup("kivi.image_preview", {})
  local closed = false
  current_close = function()
    if closed then
      return
    end
    closed = true
    current_close = function() end
    vim.api.nvim_clear_autocmds({ group = group })
    vim.ui.img.del(image_id)
    require("kivi.lib.window").close(window_id)
  end

  vim.api.nvim_create_autocmd({ "CursorMoved", "BufLeave" }, {
    group = group,
    buffer = source_bufnr,
    callback = function()
      current_close()
    end,
  })
  vim.api.nvim_create_autocmd({ "VimResized", "TabLeave" }, {
    group = group,
    callback = function()
      current_close()
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    pattern = tostring(window_id),
    callback = function()
      current_close()
    end,
  })
end

return M
