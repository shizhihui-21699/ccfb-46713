# frozen_string_literal: true

module LunarCalendar
  # Traditional Chinese festivals.
  #
  # Most festivals are fixed to a lunar (month, day). A handful are tied to
  # solar terms instead (e.g. 清明 falls on the 清明 term, 冬至 on the 冬至
  # term); those are resolved by the calendar using the term table rather than
  # a fixed date.
  module Festivals
    module_function

    # Fixed lunar-date festivals: month number, day => traditional name.
    # Leap months never carry festivals: a festival in a leap month is simply
    # not observed that year (the common civil convention, matching HKO).
    LUNAR_FESTIVALS = {
      [1, 1]   => '春節',
      [1, 15]  => '元宵節',
      [2, 2]   => '頭牙',
      [5, 5]   => '端午節',
      [7, 7]   => '七夕',
      [7, 15]  => '中元節',
      [8, 15]  => '中秋節',
      [9, 9]   => '重陽節',
      [12, 8]  => '臘八節',
      [12, 16] => '尾牙'
    }.freeze

    # Solar-term-tied festivals: term index => name.
    TERM_FESTIVALS = {
      1  => '清明', # 清明 term
      18 => '冬至'  # 冬至 term
    }.freeze

    # Fixed Gregorian festivals that are conventionally reported alongside the
    # lunar calendar. These use the proleptic Gregorian civil date directly.
    SOLAR_FESTIVALS = {
      [1, 1]   => '元旦',
      [2, 14]  => '情人節',
      [3, 8]   => '婦女節',
      [5, 1]   => '勞動節',
      [6, 1]   => '兒童節',
      [10, 1]  => '國慶節',
      [12, 25] => '聖誕節'
    }.freeze

    def lunar_festival(month_number, day, leap)
      return nil if leap

      LUNAR_FESTIVALS[[month_number, day]]
    end

    def term_festival(term_index)
      TERM_FESTIVALS[term_index]
    end

    def solar_festival(month, day)
      SOLAR_FESTIVALS[[month, day]]
    end
  end
end
