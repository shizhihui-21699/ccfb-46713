# frozen_string_literal: true

module LunarCalendar
  # Traditional Chinese naming for lunar months, days, the sexagenary (ganzhi)
  # cycle and zodiac animals. Character forms use the traditional set found in
  # the Hong Kong Observatory tables; simplified equivalents are provided
  # separately by the caller-facing formatter.
  module Chinese
    module_function

    DAY_NAMES = %w[
      初一 初二 初三 初四 初五 初六 初七 初八 初九 初十
      十一 十二 十三 十四 十五 十六 十七 十八 十九 二十
      廿一 廿二 廿三 廿四 廿五 廿六 廿七 廿八 廿九 三十
    ].freeze

    STEMS = %w[甲 乙 丙 丁 戊 己 庚 辛 壬 癸].freeze
    BRANCHES = %w[子 丑 寅 卯 辰 巳 午 未 申 酉 戌 亥].freeze
    # Zodiac animals. The dog is emitted as 狗 (modern standard); HKO tables
    # print 犬 before 2018 and 狗 from 2018 onward — the two are the same animal.
    ZODIAC = %w[鼠 牛 虎 兔 龍 蛇 馬 羊 猴 雞 狗 豬].freeze
    ZODIAC_ALIASES = { '犬' => '狗' }.freeze

    # Lunar month names keyed by month number (1..12). The first month is 正月,
    # the last is 十二月; winter-month synonyms are not used in HKO tables.
    MONTH_NAMES = {
      1 => '正月', 2 => '二月', 3 => '三月', 4 => '四月',
      5 => '五月', 6 => '六月', 7 => '七月', 8 => '八月',
      9 => '九月', 10 => '十月', 11 => '十一月', 12 => '十二月'
    }.freeze

    def day_name(day)
      raise ArgumentError, "lunar day out of range: #{day}" unless (1..30).cover?(day)

      DAY_NAMES[day - 1]
    end

    def month_name(number, leap)
      base = MONTH_NAMES.fetch(number) { raise ArgumentError, "bad month #{number}" }
      leap ? "閏#{base}" : base
    end

    # Sexagenary cycle index (1..60) from a continuous day count.
    # JDN 2451545 (2000-01-01) was a 戊午 day, stem-branch position 55 in the
    # 1-based cycle; this anchors the formula independently of lunar tables.
    def day_ganzhi_index(jdn)
      ((jdn - 2451545 + 54) % 60) + 1
    end

    def ganzhi(index)
      raise ArgumentError, "ganzhi index out of range: #{index}" unless (1..60).cover?(index)

      i = index - 1
      "#{STEMS[i % 10]}#{BRANCHES[i % 12]}"
    end

    def day_ganzhi(jdn)
      ganzhi(day_ganzhi_index(jdn))
    end

    def zodiac_from_ganzhi_index(index)
      ZODIAC[(index - 1) % 12]
    end

    # Year ganzhi for a lunar year. The lunar year containing Lichun follows
    # the civil convention used by HKO: the ganzhi year switches at the lunar
    # new year (正月初一), not at Lichun. `year_index` is a continuous counter
    # where lunar year 1984 (甲子) is the reference point (cycle position 1).
    def year_ganzhi(lunar_year)
      # 1984 = 甲子. 1984 maps to cycle position 1.
      position = ((lunar_year - 1984) % 60) + 1
      ganzhi(position)
    end

    def year_zodiac(lunar_year)
      ZODIAC[((lunar_year - 1984) % 12)]
    end
  end
end
