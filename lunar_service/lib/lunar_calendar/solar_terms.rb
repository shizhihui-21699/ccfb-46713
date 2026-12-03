# frozen_string_literal: true

module LunarCalendar
  # The 24 solar terms (節氣).
  #
  # Indices follow the longitude order used in the build data, anchored so that
  # 春分 (Sun apparent longitude 0deg) is index 0 and each step adds 15deg:
  #
  #   0 春分   1 清明   2 穀雨   3 立夏   4 小滿   5 芒種
  #   6 夏至   7 小暑   8 大暑   9 立秋  10 處暑  11 白露
  #  12 秋分  13 寒露  14 霜降  15 立冬  16 小雪  17 大雪
  #  18 冬至  19 小寒  20 大寒  21 立春  22 雨水  23 驚蟄
  #
  # The 12 "major" terms (中氣) are the even longitude multiples of 30deg:
  # indices 0,2,4,...,22. A synodic month that contains no major term is the
  # structural candidate for a leap month.
  module SolarTerms
    module_function

    NAMES = %w[
      春分 清明 穀雨 立夏 小滿 芒種
      夏至 小暑 大暑 立秋 處暑 白露
      秋分 寒露 霜降 立冬 小雪 大雪
      冬至 小寒 大寒 立春 雨水 驚蟄
    ].freeze

    MAJOR_INDICES = (0..23).select(&:even?).freeze

    def name(index)
      NAMES.fetch(index) { raise ArgumentError, "bad term index #{index}" }
    end

    def major?(index)
      MAJOR_INDICES.include?(index)
    end

    # Does the half-open month window [jdn_start, jdn_start + length) contain a
    # major term? Used by the leap-rule explanation and tests.
    def month_has_major?(data_table, jdn_start, length)
      (jdn_start...(jdn_start + length)).any? do |jdn|
        term = data_table.term_at(jdn)
        term && major?(term.index)
      end
    end
  end
end
