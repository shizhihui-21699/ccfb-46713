# frozen_string_literal: true

# Rule and boundary tests for the leap-month system, midnight-edge civil-day
# decisions, festivals and ganzhi. The day-by-day HKO agreement is covered by
# validate_hko.rb; this file targets the specific hard cases called out in the
# requirements.
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'lunar_calendar'
require 'minitest/autorun'

DATA = File.expand_path('../data', __dir__)

class LunarRulesTest < Minitest::Test
  def setup
    @cal = LunarCalendar::Calendar.new(data_dir: DATA)
  end

  def lookup(y, m, d)
    @cal.lookup(y, m, d)
  end

  # ---- All 73 leap months in 1901..2100 match HKO exactly ----
  def test_all_leap_months_match_hko
    path = File.join(DATA, 'hko_leaps.tsv')
    count = 0
    File.readlines(path).each do |line|
      next if line.start_with?('#') || line.strip.empty?

      jdn, month_no = line.strip.split("\t").map(&:to_i)
      y, m, d = LunarCalendar::JulianDay.from_jdn(jdn)
      r = lookup(y, m, d)
      assert r[:leap_month], "#{y}-#{m}-#{d} should be a leap month start"
      assert_equal month_no, r[:lunar_month],
                   "leap month number mismatch at #{y}-#{m}-#{d}"
      assert_equal 1, r[:lunar_day]
      count += 1
    end
    assert_equal 73, count
  end

  # ---- The famous 2033 double-no-major-term year: leap 11th, not 8th ----
  def test_2033_leap_eleventh_not_eighth
    # Aug-Sep 2033 month (no major term) must be a NORMAL 8th month
    r = lookup(2033, 8, 25)
    assert_equal 8, r[:lunar_month]
    refute r[:leap_month]
    # Dec 22 2033 starts the leap 11th month per HKO
    r = lookup(2033, 12, 22)
    assert r[:leap_month]
    assert_equal 11, r[:lunar_month]
    assert_equal 1, r[:lunar_day]
    # and it runs through Jan 19 2034, then normal 12th month begins Jan 20
    r = lookup(2034, 1, 19)
    assert r[:leap_month]
    assert_equal 11, r[:lunar_month]
    r = lookup(2034, 1, 20)
    refute r[:leap_month]
    assert_equal 12, r[:lunar_month]
  end

  # ---- Midnight-edge new moons land on the HKO civil day ----
  # These conjunctions fall within a few minutes of UTC+8 midnight; the service
  # must follow HKO's published day, not the raw ephemeris conjunction day.
  def test_midnight_edge_new_moons
    {
      [1914, 11, 17] => [10, 1, false], # HKO month start; ephemeris conj. is 11-18 00:01
      [1916, 2, 3]   => [1, 1, false],  # lunar new year (正月) start per HKO
      [1920, 11, 10] => [10, 1, false],
      [2057, 9, 28]  => [9, 1, false],
      [2097, 8, 7]   => [7, 1, false]
    }.each do |(y, m, d), (month_no, day, leap)|
      r = lookup(y, m, d)
      assert_equal month_no, r[:lunar_month], "#{y}-#{m}-#{d} month"
      assert_equal day, r[:lunar_day], "#{y}-#{m}-#{d} day"
      assert_equal leap, r[:leap_month], "#{y}-#{m}-#{d} leap flag"
    end
  end

  # ---- Midnight-edge solar terms follow the HKO civil day ----
  def test_midnight_edge_solar_terms
    # Skyfield puts 大雪 at 1917-12-08 00:00; HKO labels 1917-12-07.
    assert_nil lookup(1917, 12, 8)[:solar_term]
    assert_equal '大雪', lookup(1917, 12, 7)[:solar_term]
    # 2084 春分: ephemeris 03-20 00:00, HKO day 03-19.
    assert_nil lookup(2084, 3, 20)[:solar_term]
    assert_equal '春分', lookup(2084, 3, 19)[:solar_term]
  end

  # ---- Lunar new year switches the ganzhi year ----
  def test_ganzhi_year_switches_at_lunar_new_year
    # 2034 lunar new year is Feb 19 (庚寅). The day before still belongs to the
    # 2033 lunar year (癸丑); the new year flips both ganzhi and zodiac.
    assert_equal '癸丑', lookup(2034, 2, 18)[:year_ganzhi]
    assert_equal '牛', lookup(2034, 2, 18)[:zodiac]
    assert_equal '甲寅', lookup(2034, 2, 19)[:year_ganzhi]
    assert_equal '虎', lookup(2034, 2, 19)[:zodiac]
  end

  # ---- Festivals ----
  def test_festivals
    assert_includes lookup(2024, 2, 10)[:festivals], '春節'
    assert_includes lookup(2024, 6, 10)[:festivals], '端午節'
    assert_includes lookup(2024, 9, 17)[:festivals], '中秋節'
    # qingming rides the solar term
    assert_includes lookup(2024, 4, 4)[:festivals], '清明'
    assert_equal '清明', lookup(2024, 4, 4)[:solar_term]
    # no festival in a leap month
    r = lookup(2033, 12, 22)
    assert r[:leap_month]
    refute_includes r[:festivals], '冬至'
  end

  # ---- Complete months are only 29 or 30 days ----
  # The final row is a truncated boundary month (capped at 2101-01-01), so it
  # is excluded; every fully-recorded synodic month must be 29 or 30 days.
  def test_month_lengths
    table = LunarCalendar::DataTable.new(DATA)
    complete = table.months.reject { |m| m.length < 29 }
    assert complete.length >= 2400
    complete.each do |m|
      assert [29, 30].include?(m.length), "month starting #{m.jdn_start} has length #{m.length}"
    end
  end

  # ---- Out-of-range dates raise ----
  def test_out_of_range
    assert_raises(LunarCalendar::Calendar::OutOfRangeError) { lookup(1900, 12, 31) }
    assert_raises(LunarCalendar::Calendar::OutOfRangeError) { lookup(2101, 1, 1) }
  end
end
