local ntf = require("ntf")
local describe, before_each, after_each, it = ntf.describe, ntf.before_each, ntf.after_each, ntf.it
local helper = require("kivi.test.helper")
local kivi = require("kivi")
local assert = ntf.assert

describe("kivi file source", function()
  before_each(helper.before_each)
  after_each(helper.after_each)

  it("can execute child action", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())
    vim.cmd.normal({ args = { "G" }, bang = true })
    helper.wait(kivi.execute("child"))

    assert.buffer_name_tail("file")
  end)

  it("can execute parent action", function()
    helper.test_data:create_file("file")
    helper.test_data:create_dir("dir")
    helper.test_data:cd("dir")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("parent"))

    assert.exists_pattern("file")
    assert.current_line("dir/")
  end)

  it("moves current directory", function()
    helper.test_data:create_dir("dir")

    helper.wait(kivi.open())
    helper.search("dir")
    helper.wait(kivi.execute("child"))

    assert.current_dir("dir")
    assert.exists_pattern("dir/")
  end)

  it("place cursor to the node that has source buffer's file path", function()
    helper.test_data:create_file("file1")
    helper.test_data:create_file("file2")
    helper.test_data:create_file("file3")

    vim.cmd.edit("file3")

    helper.wait(kivi.open())

    assert.current_line("file3")
  end)

  it("opens the current directory of the source buffer", function()
    helper.test_data:create_dir("dir")
    helper.test_data:create_file("dir/file")

    vim.cmd.edit("dir/file")
    vim.fn.chdir(helper.test_data:path("dir"), "buffer")

    helper.wait(kivi.open())

    assert.current_dir("dir")
    assert.exists_pattern("file")
  end)

  it("raise error if path does not exist", function()
    helper.wait(kivi.open({ path = "invalid_file_path" }))
    assert.exists_message("does not exist: .*/invalid_file_path")
  end)

  it("can delete file", function()
    helper.set_inputs("y")

    helper.test_data:create_file("file1")
    helper.test_data:create_file("file2")

    helper.wait(kivi.open())
    helper.search("file1")
    helper.wait(kivi.execute("delete"))

    assert.no.exists_pattern("file1")
    assert.exists_pattern("file2")
    assert.exists_message("deleted: .*/file1$")
  end)

  it("can delete directory", function()
    helper.set_inputs("y")

    helper.test_data:create_file("dir1/file")
    helper.test_data:create_dir("dir2")

    helper.wait(kivi.open())
    helper.search("dir1")
    helper.wait(kivi.execute("delete"))

    assert.no.exists_pattern("dir1")
    assert.exists_pattern("dir2")
  end)

  it("can delete symbolic link", function()
    helper.set_inputs("y")

    helper.test_data:create_file("file1")
    helper.symlink("link", "file1")

    helper.wait(kivi.open())
    helper.search("link")
    helper.wait(kivi.execute("delete"))

    assert.exists_pattern("file1")
    assert.no.exists_pattern("link")
  end)

  it("can toggle tree with symbolic link directory", function()
    helper.test_data:create_file("dir/file")
    helper.symlink("link", "dir")

    helper.wait(kivi.open())
    helper.search("link")
    helper.wait(kivi.execute("toggle_tree"))

    assert.exists_pattern("link/")
    assert.exists_pattern("file")
  end)

  it("can cancel deleting", function()
    helper.set_inputs("n")

    helper.test_data:create_file("file")

    helper.wait(kivi.open())
    helper.search("file")
    helper.wait(kivi.execute("delete"))

    assert.exists_pattern("file")
    assert.exists_message("canceled.")
  end)

  it("saves tree on deleting", function()
    helper.set_inputs("y")

    helper.test_data:create_file("file")
    helper.test_data:create_dir("dir")
    helper.test_data:create_file("dir/in_dir")

    helper.wait(kivi.open())

    helper.search("dir")
    helper.wait(kivi.execute("toggle_tree"))

    helper.search("file")
    helper.wait(kivi.execute("delete"))

    assert.no.exists_pattern("file")
    assert.exists_pattern("  in_dir")
  end)

  it("saves tree on pasting", function()
    helper.test_data:create_file("file")
    helper.test_data:create_file("dir/in_dir")

    helper.wait(kivi.open())

    helper.search("dir")
    helper.wait(kivi.execute("toggle_tree"))

    helper.search("in_dir")
    helper.wait(kivi.execute("copy"))

    helper.search("file")
    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("^in_dir$")
    assert.exists_pattern("  in_dir$")
  end)

  it("can execute vsplit_open action", function()
    helper.test_data:create_file("file1")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("vsplit_open"))

    assert.window_count(2)
  end)

  it("can copy file and paste", function()
    helper.test_data:create_file("file")
    helper.test_data:create_dir("dir")

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("copy"))
    assert.exists_message("copied: .*file")

    helper.search("dir")
    helper.wait(kivi.execute("child"))

    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("file")
    assert.exists_message("pasted: .*/file %-> .*/dir/file$")

    helper.wait(kivi.execute("parent"))
    assert.exists_pattern("file")
  end)

  it("can copy directory and paste", function()
    helper.test_data:create_file("dir1/file")
    helper.test_data:create_dir("dir2")

    helper.wait(kivi.open())

    helper.search("dir1")
    helper.wait(kivi.execute("copy"))

    helper.search("dir2")
    helper.wait(kivi.execute("child"))

    helper.wait(kivi.execute("paste"))

    helper.search("dir1")
    helper.wait(kivi.execute("child"))

    assert.exists_pattern("file")

    helper.wait(kivi.execute("parent"))
    helper.wait(kivi.execute("parent"))
    assert.exists_pattern("dir1")
    assert.exists_pattern("dir2")
  end)

  it("can copy and paste file and directory", function()
    helper.test_data:create_file("file")
    helper.test_data:create_file("dir1/file")
    helper.test_data:create_dir("dir2")

    helper.wait(kivi.open())

    helper.search("dir1")
    helper.wait(kivi.execute("toggle_selection"))
    helper.search("file")
    helper.wait(kivi.execute("toggle_selection"))
    helper.wait(kivi.execute("copy"))

    helper.search("dir2")
    helper.wait(kivi.execute("child"))
    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("file")
    assert.exists_pattern("dir1")
  end)

  it("can copy file and force paste", function()
    helper.test_data:create_file("file", [[test]])
    helper.test_data:create_file("dir/file", [[overwrriten]])

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("copy"))

    helper.search("dir")
    helper.wait(kivi.execute("child"))

    helper.set_inputs("f")
    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("file")
    assert.exists_message("pasted: .*/file %-> .*/dir/file %(overwritten%)$")

    helper.search("file")
    helper.wait(kivi.execute("vsplit_open"))
    assert.current_line("test")
    vim.cmd.wincmd("p")

    helper.wait(kivi.execute("parent"))
    assert.exists_pattern("file")
  end)

  it("can copy directory and force paste", function()
    helper.test_data:create_file("dir1/file", [[test]])

    helper.test_data:create_file("dir2/dir1/file")

    helper.wait(kivi.open())

    helper.search("dir1")
    helper.wait(kivi.execute("copy"))

    helper.search("dir2")
    helper.wait(kivi.execute("child"))

    helper.set_inputs("f")
    helper.wait(kivi.execute("paste"))

    helper.search("dir1")
    helper.wait(kivi.execute("child"))

    helper.search("file")
    helper.wait(kivi.execute("vsplit_open"))
    assert.current_line("test")
  end)

  it("can copy file and rename paste", function()
    helper.test_data:create_file("file", [[test]])
    helper.test_data:create_file("dir/file", [[ok]])

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("copy"))

    helper.search("dir")
    helper.wait(kivi.execute("child"))

    helper.set_inputs("r")
    helper.wait(kivi.execute("paste"))

    vim.cmd.substitute("/file/renamed/")
    vim.cmd.write()
    helper.wait(kivi.task())
    vim.cmd.wincmd("p")

    assert.current_line("renamed")
    assert.exists_pattern("file")
    assert.exists_message("pasted: .*/file %-> .*/dir/renamed$")

    vim.cmd.wincmd("w")
    vim.cmd.substitute("/renamed/again/")
    vim.cmd.write()
    helper.wait(kivi.task())
    vim.cmd.wincmd("p")

    assert.no.exists_pattern("renamed")
    assert.exists_pattern("again")
  end)

  it("can copy directory and rename paste", function()
    helper.test_data:create_file("dir1/file", [[test]])

    helper.test_data:create_dir("dir2/dir1")

    helper.wait(kivi.open())

    helper.search("dir1")
    helper.wait(kivi.execute("copy"))

    helper.search("dir2")
    helper.wait(kivi.execute("child"))

    helper.set_inputs("r")
    helper.wait(kivi.execute("paste"))

    vim.cmd.substitute("/dir1/renamed/")
    vim.cmd.write()
    helper.wait(kivi.task())
    vim.cmd.wincmd("p")

    assert.exists_pattern("dir1")

    helper.search("renamed")
    helper.wait(kivi.execute("child"))

    helper.search("file")
    helper.wait(kivi.execute("vsplit_open"))
    assert.current_line("test")
  end)

  it("can cut file and paste", function()
    helper.test_data:create_file("file")
    helper.test_data:create_dir("dir")

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("cut"))
    assert.exists_message("cut: .*file")

    helper.search("dir")
    helper.wait(kivi.execute("child"))

    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("file")
    assert.exists_message("moved: .*/file %-> .*/dir/file$")

    helper.wait(kivi.execute("parent"))
    assert.no.exists_pattern("file")
  end)

  it("can cut directory and paste", function()
    helper.test_data:create_file("dir1/file")
    helper.test_data:create_dir("dir2")

    helper.wait(kivi.open())

    helper.search("dir1")
    helper.wait(kivi.execute("cut"))

    helper.search("dir2")
    helper.wait(kivi.execute("child"))

    helper.wait(kivi.execute("paste"))

    helper.search("dir1")
    helper.wait(kivi.execute("child"))

    assert.exists_pattern("file")

    helper.wait(kivi.execute("parent"))
    helper.wait(kivi.execute("parent"))
    assert.no.exists_pattern("dir1")
    assert.exists_pattern("dir2")
  end)

  it("can paste empty", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("paste"))

    assert.exists_pattern("file")
  end)

  it("can clear clipboard", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("copy"))

    helper.wait(kivi.execute("clear_clipboard"))
    helper.wait(kivi.execute("paste"))

    assert.exists_message("Cleared clipboard.")
    assert.exists_message("No copied files.")
  end)

  it("does not clear clipboard when all pasting are canceled", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("copy"))

    helper.set_inputs("n")
    helper.wait(kivi.execute("paste"))

    helper.set_inputs("n")
    helper.wait(kivi.execute("paste"))

    assert.exists_message("Canceled.")
    assert.no.exists_message("No copied files.")
  end)

  it("can rename file", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("rename"))

    assert.current_line("file")

    local renames
    vim.api.nvim_create_autocmd("User", {
      pattern = "KiviRenamed",
      once = true,
      callback = function(args)
        renames = args.data.renames
      end,
    })

    vim.cmd.substitute("/file/renamed/")
    vim.cmd.wq()
    helper.wait(kivi.task())

    assert.no.exists_pattern("file")
    assert.exists_pattern("renamed")
    assert.exists_message("renamed: .*/file %-> .*/renamed$")

    assert.same({
      { old_path = helper.path("file"), new_path = helper.path("renamed") },
    }, renames)
  end)

  it("can rename directory", function()
    helper.test_data:create_dir("dir")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("rename"))

    assert.current_line("dir/")

    local renames
    vim.api.nvim_create_autocmd("User", {
      pattern = "KiviRenamed",
      once = true,
      callback = function(args)
        renames = args.data.renames
      end,
    })

    vim.cmd.substitute("/dir/renamed/")
    vim.cmd.wq()
    helper.wait(kivi.task())

    assert.no.exists_pattern("dir")
    assert.exists_pattern("renamed/")

    assert.same({
      { old_path = helper.path("dir/"), new_path = helper.path("renamed/") },
    }, renames)
  end)

  it("can create file in root", function()
    helper.wait(kivi.open())

    helper.wait(kivi.execute("create"))

    vim.fn.setline(1, "created")
    vim.cmd.write()
    helper.wait(kivi.task())

    assert.exists_pattern("created")
  end)

  it("can create file in expanded tree", function()
    helper.test_data:create_file("dir/file1")

    helper.wait(kivi.open())

    helper.search("dir")
    helper.wait(kivi.execute("toggle_tree"))

    helper.search("file1")
    helper.wait(kivi.execute("create"))

    vim.fn.setline(1, "created")
    vim.cmd.write()
    helper.wait(kivi.task())

    assert.exists_pattern("  created")
  end)

  it("can create directory", function()
    helper.wait(kivi.open())

    helper.wait(kivi.execute("create"))

    vim.fn.setline(1, "created/")
    vim.cmd.write()
    helper.wait(kivi.task())

    assert.exists_pattern("created/")
  end)

  it("can create directory and file", function()
    helper.wait(kivi.open())

    helper.wait(kivi.execute("create"))

    vim.fn.setline(1, "created1/created2/file")
    vim.cmd.write()
    helper.wait(kivi.task())

    assert.exists_pattern("created1/")
    assert.exists_pattern("  created2/")
    assert.exists_pattern("    file")
  end)

  it("can't create directory if it exists as file", function()
    helper.test_data:create_file("target")

    helper.wait(kivi.open())

    helper.wait(kivi.execute("create"))

    vim.fn.setline(1, "target/file")
    vim.cmd.write()
    helper.wait(kivi.task())

    assert.exists_message(("can't create: %s/target/"):format(helper.test_data.full_path))

    vim.cmd.wincmd("p")
    assert.no.exists_pattern("target/")
  end)

  it("can open a file including percent", function()
    helper.test_data:create_file("file%", "content")

    helper.wait(kivi.open())
    helper.search("file")

    helper.wait(kivi.execute("child"))

    assert.exists_pattern("content")
  end)

  it("can navigate to specific path", function()
    helper.test_data:create_file("dir1/dir2/file")

    helper.wait(kivi.open())
    helper.wait(kivi.navigate("./dir1/dir2/"))

    assert.exists_pattern("file")
  end)

  it("can deal with strange name", function()
    local dir = [[dir'"#%!'"]]
    helper.test_data:create_file(dir .. "/file")

    helper.wait(kivi.open())
    helper.search("dir")
    helper.wait(kivi.execute("child"))

    assert.current_dir(dir)
  end)

  it("can expand parent", function()
    helper.test_data:create_dir("marker")
    helper.test_data:create_file("dir1/dir2/file")
    helper.test_data:cd("dir1/dir2")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("expand_parent", {}, { root_patterns = { "marker" } }))

    assert.exists_pattern("^dir1/$")
    assert.exists_pattern("^  dir2/$")
    assert.exists_pattern("^    file$")
  end)

  it("saves history on expand_parent", function()
    helper.test_data:create_dir("a")
    helper.test_data:create_dir("b")
    helper.test_data:create_dir("c")
    helper.test_data:create_dir("dir1/marker")
    helper.test_data:create_dir("dir1/dir2/dir3")
    helper.test_data:cd("dir1/dir2/dir3")

    helper.wait(kivi.open())
    helper.wait(kivi.execute("expand_parent", {}, { root_patterns = { "marker" } }))
    helper.wait(kivi.execute("parent"))

    assert.current_line("dir1/")
  end)

  it("can treat symbolic link", function()
    helper.test_data:create_file("a/b/c/d")
    helper.symlink("link_from", "a/b/c")

    helper.wait(kivi.open())
    helper.search("link_from")
    helper.wait(kivi.execute("child"))

    assert.current_line("d")
  end)

  it("can treat broken symbolic link", function()
    helper.symlink("link_from", "not_found")

    helper.wait(kivi.open())
    helper.search("link_from")

    assert.current_line("link_from")
  end)

  it("can show file details", function()
    helper.test_data:create_file("file")

    helper.wait(kivi.open())

    helper.search("file")
    helper.wait(kivi.execute("show_details"))

    assert.exists_message("-rw-r--r--")
  end)

  describe("preview action", function()
    local original_img
    local images
    before_each(function()
      original_img = vim.ui.img
      images = {}
      local id = 0
      vim.ui.img = {
        set = function(_, opts)
          id = id + 1
          images[id] = opts
          return id
        end,
        del = function(image_id)
          images[image_id] = nil
          return true
        end,
      }
    end)
    after_each(function()
      vim.ui.img = original_img
    end)

    local png = "\137PNG\r\n\26\n" .. "\0\0\0\13" .. "IHDR" .. "\0\0\0\100" .. "\0\0\0\50" .. "\8\6\0\0\0"

    it("shows png image", function()
      helper.test_data:create_file("image.png", png)

      helper.wait(kivi.open())
      helper.search("image.png")
      helper.wait(kivi.execute("preview"))

      assert.window_count(2)
      assert.equal(1, vim.tbl_count(images))
      assert.same(
        { row = 2, col = vim.o.columns - 76, width = 76, height = 19 },
        { row = images[1].row, col = images[1].col, width = images[1].width, height = images[1].height }
      )
    end)

    it("closes preview on cursor moved", function()
      helper.test_data:create_file("image.png", png)
      helper.test_data:create_file("other")

      helper.wait(kivi.open())
      helper.search("image.png")
      helper.wait(kivi.execute("preview"))
      helper.search("other")
      vim.api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })

      assert.window_count(1)
      assert.equal(0, vim.tbl_count(images))
    end)

    it("shows warning on non-png file", function()
      helper.test_data:create_file("file", "text")

      helper.wait(kivi.open())
      helper.search("file")
      helper.wait(kivi.execute("preview"))

      assert.window_count(1)
      assert.exists_message("not png file: .*/file$")
    end)
  end)

  it("reloads on fs event", function()
    require("kivi.handler.source.file").debounce_ms = 10 -- to spped up test

    helper.wait(kivi.open())

    helper.test_data:create_file("file")
    vim.wait(1000, function()
      return vim.fn.search("file") ~= 0
    end)

    assert.exists_pattern("file")
  end)

  it("does not raise error if the buffer is wiped out while loading", function()
    helper.test_data:create_dir("dir")

    helper.wait(kivi.open())
    helper.search("dir")

    local task = kivi.execute("toggle_tree")
    vim.cmd.bwipeout({ bang = true })
    helper.wait(task)

    assert.no.exists_message("Invalid buffer id")
  end)
end)
