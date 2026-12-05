-- Java via nvim-jdtls (replaces the LazyVim-based spec). Mason provides jdtls + lombok.
-- Bazel workspaces have no pom/gradle for jdtls to import:
-- :BazelJdtlsSync runs scripts/bazel_jdtls/sync.py, which writes an Eclipse .project/.classpath
-- per Bazel package (git-excluded locally) that jdtls then imports from the workspace root.
local root_markers = { "mvnw", "gradlew", "settings.gradle", "settings.gradle.kts", ".git", "pom.xml", "build.gradle" }
local bazel_markers = { "MODULE.bazel", "WORKSPACE", "WORKSPACE.bazel" }
local sync_script = vim.fn.stdpath("config") .. "/scripts/bazel_jdtls/sync.py"
local bazel_manifest = ".nvim-jdtls-projects"
local attach_jdtls, bazel_autosync -- forward declarations (they call each other)

local function bazel_root(path)
  return vim.fs.root(path, bazel_markers)
end

local function java_major(home)
  local release = home and home ~= "" and (home .. "/release")
  if release and vim.uv.fs_stat(release) then
    for _, line in ipairs(vim.fn.readfile(release)) do
      local v = line:match('^JAVA_VERSION="(%d+)')
      if v then
        return tonumber(v)
      end
    end
  end
end

local function jdk_homes()
  local homes = { vim.env.JAVA_HOME }
  vim.list_extend(homes, vim.fn.glob(vim.fn.expand("~/.sdkman/candidates/java/*"), false, true))
  vim.list_extend(homes, vim.fn.glob("/opt/homebrew/opt/openjdk*/libexec/openjdk.jdk/Contents/Home", false, true))
  vim.list_extend(homes, vim.fn.glob("/Library/Java/JavaVirtualMachines/*/Contents/Home", false, true))
  return homes
end

-- First JDK whose major version satisfies pred.
local function find_jdk(pred)
  for _, home in ipairs(jdk_homes()) do
    local v = java_major(home)
    if v and pred(v) then
      return home
    end
  end
end

-- Project runtime: Bazel builds with --java_runtime_version=21.
local jdk21 = function()
  return find_jdk(function(v)
    return v == 21
  end)
end
-- jdtls itself (2026 builds) needs Java 25+ to start; with an older JDK it exits code 13.
local jdtls_java = function()
  local home = find_jdk(function(v)
    return v >= 25
  end)
  return home and (home .. "/bin/java")
end

local function jdtls_cmd(root_dir, is_bazel)
  local cmd = { vim.fn.exepath("jdtls") }
  local java = jdtls_java()
  if java then
    table.insert(cmd, "--java-executable=" .. java)
  else
    vim.notify("jdtls needs a JDK >= 25 to run (brew install openjdk)", vim.log.levels.WARN)
  end
  local lombok = (vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")) .. "/share/jdtls/lombok.jar"
  if vim.uv.fs_stat(lombok) then
    table.insert(cmd, "--jvm-arg=-javaagent:" .. lombok)
  end
  if is_bazel then
    -- Monorepo: ~200 Eclipse projects
    vim.list_extend(cmd, { "--jvm-arg=-Xmx6g", "--jvm-arg=-XX:+UseParallelGC" })
  end
  local project = root_dir and vim.fs.basename(root_dir)
  if project then
    -- Only -data: the mason wrapper supplies its own OSGi -configuration (an empty dir makes jdtls exit 13).
    -- The workspace persists, so reopening reuses the imported projects + index instead of a cold import.
    vim.list_extend(cmd, { "-data", vim.fn.stdpath("cache") .. "/jdtls/" .. project .. "/workspace" })
  end
  return cmd
end

function attach_jdtls(buf)
  if vim.fn.executable("jdtls") == 0 then
    vim.notify("jdtls not found (installing via Mason?)", vim.log.levels.WARN)
    return
  end
  local root_dir = bazel_root(buf)
  local is_bazel = root_dir ~= nil
  if is_bazel then
    bazel_autosync(root_dir)
  else
    root_dir = vim.fs.root(buf, root_markers)
  end
  local jdk = jdk21()
  local settings = {
    java = {
      inlayHints = { parameterNames = { enabled = "all" } },
      format = { enabled = true },
      signatureHelp = { enabled = true },
      contentProvider = { preferred = "fernflower" },
      configuration = {
        updateBuildConfiguration = "automatic",
        runtimes = jdk and { { name = "JavaSE-21", path = jdk, default = true } } or nil,
      },
      import = {
        exclusions = {
          "**/node_modules/**",
          "**/.metadata/**",
          "**/archetype-resources/**",
          "**/META-INF/maven/**",
          "**/bazel-*/**",
          "**/bazel-*",
          -- bazel-<repo> resolves into the output base; its execroot links back to the sources.
          "**/_bazel_*/**",
          "**/execroot/**",
          "**/.bazelbsp/**",
          "**/.*-bazel-central-registry/**",
          "**/.worktrees/**",
          "**/.git/**",
        },
        maven = { enabled = not is_bazel },
        gradle = { enabled = not is_bazel },
      },
      eclipse = { downloadSources = true },
      maven = { downloadSources = true },
      references = { includeDecompiledSources = true },
      completion = {
        favoriteStaticMembers = {
          "org.junit.jupiter.api.Assertions.*",
          "org.mockito.Mockito.*",
          "org.mockito.ArgumentMatchers.*",
          "org.assertj.core.api.Assertions.*",
        },
      },
    },
  }
  -- Import settings must be in init_options: nvim-jdtls only sends `settings` after initialize,
  -- too late for the initial project import (gradle/maven/exclusions would be ignored).
  require("jdtls").start_or_attach({
    cmd = jdtls_cmd(root_dir, is_bazel),
    root_dir = root_dir,
    capabilities = require("blink.cmp").get_lsp_capabilities(),
    settings = settings,
    init_options = { settings = settings },
  }, { bufnr = buf })
end

-- Bazel -> Eclipse project sync, cached:
--  * jdtls' -data workspace persists, so reopening reuses the import + index (no cold start).
--  * projects are only regenerated when missing, or when a BUILD/.bzl/MODULE/maven lock file is
--    newer than the last sync (checked async, once per nvim session per workspace).
--  * jdtls is restarted only if the sync actually changed a .project/.classpath.
local sync_running = {}

local function restart_jdtls()
  local bufs = {}
  for _, client in ipairs(vim.lsp.get_clients({ name = "jdtls" })) do
    vim.list_extend(bufs, vim.tbl_keys(client.attached_buffers))
    client:stop()
  end
  vim.defer_fn(function()
    for _, b in ipairs(bufs) do
      if vim.api.nvim_buf_is_valid(b) then
        attach_jdtls(b)
      end
    end
  end, 1500)
  return #bufs > 0
end

local function bazel_sync(root, targets)
  if sync_running[root] then
    vim.notify("BazelJdtlsSync already running", vim.log.levels.WARN)
    return
  end
  sync_running[root] = true
  local cmd = { "python3", sync_script, "--repo", root }
  vim.list_extend(cmd, targets or {})
  vim.notify("BazelJdtlsSync: bazel is building the classpath (background)...")
  local lines = {}
  vim.system(cmd, {
    cwd = root,
    text = true,
    stderr = function(_, data)
      for l in (data or ""):gmatch("[^\n]+") do
        table.insert(lines, l)
        if l:match("^%[bazel%-jdtls%]") then
          vim.schedule(function()
            vim.notify(l)
          end)
        end
      end
    end,
  }, function(res)
    vim.schedule(function()
      sync_running[root] = nil
      if res.code ~= 0 then
        vim.notify(
          "BazelJdtlsSync failed:\n" .. table.concat(vim.list_slice(lines, #lines - 15), "\n"),
          vim.log.levels.ERROR
        )
        return
      end
      local changed = tonumber((res.stdout or ""):match("CHANGED=(%d+)")) or 1
      if changed > 0 and restart_jdtls() then
        vim.notify("BazelJdtlsSync: projects changed, jdtls restarted")
      else
        vim.notify("BazelJdtlsSync: done" .. (changed == 0 and " (no changes)" or ""))
      end
    end)
  end)
end

local autosync_checked = {}

function bazel_autosync(root)
  if autosync_checked[root] then
    return
  end
  autosync_checked[root] = true
  local manifest = root .. "/" .. bazel_manifest
  if not vim.uv.fs_stat(manifest) then
    bazel_sync(root)
    return
  end
  -- find(1) does not follow the bazel-* symlinks; prune the heavy dirs anyway.
  local find = {
    "find",
    root,
    "(",
    "-name",
    "bazel-*",
    "-o",
    "-name",
    "node_modules",
    "-o",
    "-name",
    ".git",
    "-o",
    "-name",
    ".worktrees",
    "-o",
    "-name",
    ".*-bazel-central-registry",
    "-o",
    "-name",
    ".jdtls-bin",
    ")",
    "-prune",
    "-o",
    "(",
    "-name",
    "BUILD.bazel",
    "-o",
    "-name",
    "BUILD",
    "-o",
    "-name",
    "MODULE.bazel",
    "-o",
    "-name",
    "maven_install.json",
    "-o",
    "-name",
    "*.bzl",
    ")",
    "-newer",
    manifest,
    "-print",
    "-quit",
  }
  vim.system(find, { text = true }, function(res)
    local stale = vim.trim(res.stdout or "")
    if stale ~= "" then
      vim.schedule(function()
        vim.notify("Bazel build files changed (" .. vim.fn.fnamemodify(stale, ":~:.") .. "), re-syncing jdtls projects")
        bazel_sync(root)
      end)
    end
  end)
end

-- :BazelJdtlsSync [target patterns]  (default //...)
vim.api.nvim_create_user_command("BazelJdtlsSync", function(opts)
  local root = bazel_root(vim.api.nvim_buf_get_name(0)) or bazel_root(vim.fn.getcwd())
  if not root then
    vim.notify("Not inside a Bazel workspace", vim.log.levels.ERROR)
    return
  end
  bazel_sync(root, opts.fargs)
end, { nargs = "*", desc = "Generate Eclipse projects from Bazel for jdtls" })

local group = vim.api.nvim_create_augroup("TluanJava", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "java",
  callback = function(ev)
    -- IntelliJ-style indent, no format on save
    vim.bo[ev.buf].tabstop = 4
    vim.bo[ev.buf].shiftwidth = 4
    vim.bo[ev.buf].softtabstop = 4
    vim.bo[ev.buf].expandtab = true
    vim.b[ev.buf].disable_autoformat = true
    attach_jdtls(ev.buf)
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not (client and client.name == "jdtls") then
      return
    end
    local jdtls = require("jdtls")
    require("which-key").add({
      {
        mode = "n",
        buffer = args.buf,
        { "<leader>cx", group = "extract" },
        { "<leader>cxv", jdtls.extract_variable_all, desc = "Extract Variable" },
        { "<leader>cxc", jdtls.extract_constant, desc = "Extract Constant" },
        { "<leader>cgs", jdtls.super_implementation, desc = "Goto Super" },
        { "<leader>cgS", require("jdtls.tests").goto_subjects, desc = "Goto Subjects" },
        { "<leader>co", jdtls.organize_imports, desc = "Organize Imports" },
      },
      {
        mode = "x",
        buffer = args.buf,
        { "<leader>cx", group = "extract" },
        { "<leader>cxm", [[<Esc><Cmd>lua require('jdtls').extract_method(true)<CR>]], desc = "Extract Method" },
        { "<leader>cxv", [[<Esc><Cmd>lua require('jdtls').extract_variable_all(true)<CR>]], desc = "Extract Variable" },
        { "<leader>cxc", [[<Esc><Cmd>lua require('jdtls').extract_constant(true)<CR>]], desc = "Extract Constant" },
      },
    })
  end,
})
