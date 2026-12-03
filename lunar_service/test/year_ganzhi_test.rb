# frozen_string_literal: true

# Cross-checks every year's ganzhi and zodiac against the labels printed in the
# 200 Hong Kong Observatory conversion-table headers (1901..2100), exported to
# data/hko_year_labels.tsv. The HKO dog glyph changes from 犬 (through 2006) to
# 狗 (from 2018); these are treated as equivalent. Ganzhi must match exactly.
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'lunar_calendar'
require 'minitest/autorun'

DATA = File.expand_path('../data', __dir__)

class YearGanzhiTest < Minitest::Test
  DOG_ALIAS = { '犬' => '狗' }.freeze

  def setup
    @cal = LunarCalendar::Calendar.new(data_dir: DATA)
  end

  def test_all_year_headers
    path = File.join(DATA, 'hko_year_labels.tsv')
    checked = 0
    File.readlines(path).each do |line|
      next if line.start_with?('#') || line.strip.empty?

      year, expected_ganzhi, expected_zodiac = line.strip.split("\t")
      r = @cal.lookup(year.to_i, 6, 15) # mid-year: always inside that lunar year
      checked += 1

      assert_equal expected_ganzhi, r[:year_ganzhi], "ganzhi for #{year}"
      normalized = DOG_ALIAS.fetch(expected_zodiac, expected_zodiac)
      assert_equal normalized, r[:zodiac], "zodiac for #{year}"
    end
    assert_equal 200, checked
  end
end
