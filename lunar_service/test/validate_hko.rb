# frozen_string_literal: true

# Full day-by-day validation against the Hong Kong Observatory authoritative
# conversion tables (73,049 days, 1901-01-01..2100-12-31). Run:
#   ruby test/validate_hko.rb
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'lunar_calendar'

data_dir = File.expand_path('../data', __dir__)
cal = LunarCalendar::Calendar.new(data_dir: data_dir)
table = LunarCalendar::DataTable.new(data_dir)

truth_path = File.join(data_dir, 'hko_truth.tsv')
failures = []
checked = 0
term_failures = []

File.readlines(truth_path).each do |line|
  next if line.start_with?('#') || line.strip.empty?

  jdn, month, leap, day, term = line.strip.split("\t")
  jdn = jdn.to_i
  y, m, d = LunarCalendar::JulianDay.from_jdn(jdn)
  result = cal.lookup(y, m, d)
  checked += 1

  if result[:lunar_month] != month.to_i ||
     (result[:leap_month] ? 1 : 0) != leap.to_i ||
     result[:lunar_day] != day.to_i
    failures << "#{result[:gregorian]}: got #{result[:lunar_month_name]}" \
                "#{result[:lunar_day_name]} expected m#{month} L#{leap} d#{day}"
  end

  expected_term = term == '-' ? nil : term
  if result[:solar_term] != expected_term
    term_failures << "#{result[:gregorian]}: got #{result[:solar_term].inspect} expected #{expected_term.inspect}"
  end
end

puts "checked #{checked} days"
puts "lunar date failures: #{failures.length}"
failures.first(20).each { |f| puts "  #{f}" }
puts "solar term failures: #{term_failures.length}"
term_failures.first(20).each { |f| puts "  #{f}" }

if failures.empty? && term_failures.empty?
  puts 'PASS: every day matches the HKO authoritative table'
  exit 0
else
  puts 'FAIL'
  exit 1
end
