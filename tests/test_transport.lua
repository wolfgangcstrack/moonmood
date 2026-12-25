return function(root)
  local function quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
  end
  local function output(cmd)
    local pipe = assert(io.popen(cmd))
    local line = assert(pipe:read("l"))
    assert(pipe:close())
    return line
  end
  local first = 0
  while arg[first - 1] do first = first - 1 end
  local lua = output("command -v " .. quote(arg[first]))
  local fixtures = root .. "tests/fixtures/transport/"
  local dir = output("mktemp -d /tmp/moon-test.XXXXXXXXXX")
  assert(dir:match("^/tmp/moon%-test%.%w+$"))
  local function test()
    -- Only our stub and mktemp are resolvable, even if copying the stub fails.
    assert(os.execute("cp " .. quote(fixtures .. "curl") .. " " .. dir .. "/curl"))
    assert(os.execute("chmod 700 " .. dir .. "/curl"))
    assert(os.execute("ln -s /usr/bin/mktemp " .. dir .. "/mktemp"))
    local tmp = dir .. "/private 'tmp $()"
    assert(os.execute("mkdir " .. quote(tmp)))
    local function run(mode, token, version)
      local cmd = "env -i PATH=" .. dir .. " FAKE_CURL_DIR=" .. dir .. " TMPDIR=" .. quote(tmp)
        .. (token and " MOON_TOKEN=" .. quote(token) or "")
        .. (version and " FAKE_CURL_VERSION=" .. quote(version) or "")
        .. " " .. quote(lua) .. " -E " .. quote(fixtures .. "worker.lua") .. " " .. quote(root)
        .. " " .. mode .. " >" .. dir .. "/log 2>&1"
      local ok = os.execute(cmd)
      local log = assert(io.open(dir .. "/log"))
      local text = log:read("a")
      log:close()
      assert(not text:find("synthetic", 1, true) and not text:find("private", 1, true))
      assert(ok and text == "", text)
    end
    run("invalid_token")
    run("invalid_token", "github_pat_synthetic")
    run("wrong_service", "xoxp-synthetic")
    for _, token in ipairs({ "", "synthetic\nbad", "synthetic\rbad" }) do run("invalid_token", token) end
    run("curl_version", "synthetic", "8.2.1")
    run("curl_version", "synthetic", "unknown")
    assert(not io.open(dir .. "/1.args"))
    run("normal", [[synthetic'";$()`&|]])
    assert(not io.open(dir .. "/bad"))
    assert(os.execute("rmdir " .. quote(tmp)))
  end
  local ok, err = pcall(test)
  assert(os.execute("rm -rf " .. dir))
  if not ok then error(err) end
end
