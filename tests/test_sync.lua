return function()
  local sync = require("sync")
  local desired = {id = 0}
  local empty, protected = {kind = "empty"}, {kind = "protected"}
  local old, other = {kind = "moon", id = 7}, {kind = "moon", id = 1}
  local function check(states, expected, writes, preview, failed_write)
    local transport, reads, attempts = {}, 0, 0
    local adapter = {
      read = function(t)
        assert(t == transport)
        reads = reads + 1
        return states[reads], "private detail"
      end,
      write = function(t, phase)
        assert(t == transport and phase == desired)
        attempts = attempts + 1
        return not failed_write, "private detail"
      end,
    }
    local ok, outcome = sync(adapter, transport, desired, not preview)
    assert(outcome == expected, outcome)
    assert((not ok) == (expected == "read_failed" or expected == "write_unverified"))
    assert(attempts == writes and reads == #states)
  end
  check({empty}, "would_update", 0, true)
  check({protected}, "protected", 0)
  check({{kind = "moon", id = 0}}, "unchanged", 0)
  check({empty, empty}, "updated", 1)
  check({old, old}, "updated", 1)
  check({old, other}, "changed", 0)
  check({empty, old}, "changed", 0)
  check({old, empty}, "changed", 0)
  check({old, protected}, "changed", 0)
  check({false}, "read_failed", 0)
  check({old, false}, "read_failed", 0)
  check({{kind = "moon", id = 8}}, "read_failed", 0)
  check({{}}, "read_failed", 0)
  check({empty, empty}, "write_unverified", 1, false, true)
end
