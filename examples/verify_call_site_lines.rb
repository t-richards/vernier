#!/usr/bin/env ruby
# frozen_string_literal: true

# Verify that funcTable.lineNumber contains execution lines (call sites)
# instead of function definition lines.
#
# Expected behavior:
# - When caller_method calls slow_method, we should see caller_method
#   with line 19 (the call site), not line 18 (where def starts)

require "vernier"
require "json"

def slow_method
  sleep 0.01
end

def caller_method
  slow_method  # Line 19 - this is the call site we want to see
end

profile = Vernier.profile { 10.times { caller_method } }
json = JSON.parse(profile.to_firefox)

threads = json["threads"]
thread = threads.first
func_table = thread["funcTable"]
string_array = thread["stringArray"]

puts "=== funcTable entries (name, filename, lineNumber) ==="
func_table["name"].each_with_index do |name_idx, i|
  name = string_array[name_idx]
  filename_idx = func_table["fileName"][i]
  filename = string_array[filename_idx]
  line = func_table["lineNumber"][i]
  puts "func #{i}: #{name} at #{filename}:#{line}"
end

puts ""
puts "=== Checking call site lines ==="

# Find caller_method entries
caller_entries = func_table["name"].each_with_index.select do |name_idx, i|
  name = string_array[name_idx]
  name.include?("caller_method")
end

caller_entries.each do |name_idx, i|
  name = string_array[name_idx]
  line = func_table["lineNumber"][i]
  puts "#{name} at line #{line}"
  if line == 19
    puts "  ✓ Correct! Shows call site line (where slow_method is called)"
  elsif line == 18
    puts "  ✗ Shows definition line (where 'def caller_method' is)"
  end
end
