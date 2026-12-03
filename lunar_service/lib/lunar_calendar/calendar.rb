# frozen_string_literal: true

require_relative 'julian_day'
require_relative 'data_table'
require_relative 'chinese'
require_relative 'solar_terms'
require_relative 'festivals'

module LunarCalendar
  # A single fully-resolved calendar day.
  class LunarDate
    attr_reader :gregorian_year, :gregorian_month, :gregorian_day,
                :lunar_year, :lunar_month, :lunar_day, :leap_month,
                :jdn

    def initialize(gregorian_year:, gregorian_month:, gregorian_day:,
                   lunar_year:, lunar_month:, lunar_day:, leap_month:, jdn:)
      @gregorian_year = gregorian_year
      @gregorian_month = gregorian_month
      @gregorian_day = gregorian_day
      @lunar_year = lunar_year
      @lunar_month = lunar_month
      @lunar_day = lunar_day
      @leap_month = leap_month
      @jdn = jdn
    end

    def leap_month?
      @leap_month
    end

    def month_name
      Chinese.month_name(@lunar_month, @leap_month)
    end

    def day_name
      Chinese.day_name(@lunar_day)
    end

    def year_ganzhi
      Chinese.year_ganzhi(@lunar_year)
    end

    def year_zodiac
      Chinese.year_zodiac(@lunar_year)
    end

    def day_ganzhi
      Chinese.day_ganzhi(@jdn)
    end

    def as_json
      {
        gregorian: "#{format('%04d', @gregorian_year)}-#{format('%02d', @gregorian_month)}-" \
                   "#{format('%02d', @gregorian_day)}",
        lunar_year: @lunar_year,
        lunar_month: @lunar_month,
        lunar_day: @lunar_day,
        leap_month: @leap_month,
        lunar_month_name: month_name,
        lunar_day_name: day_name,
        year_ganzhi: year_ganzhi,
        zodiac: year_zodiac,
        day_ganzhi: day_ganzhi
      }
    end
  end

  # Main entry point. Resolves Gregorian dates to the lunar calendar using the
  # validated HKO-aligned event tables.
  class Calendar
    class OutOfRangeError < StandardError; end

    def initialize(data_dir: default_data_dir)
      @table = DataTable.new(data_dir)
    end

    # Full lookup for a Gregorian date.
    #
    # Returns a Hash with lunar year/month/day, leap flag, Chinese names,
    # ganzhi (year and day), zodiac, the solar term (if any), and the
    # traditional festivals (if any).
    def lookup(year, month, day)
      jdn = JulianDay.to_jdn(year, month, day)
      unless @table.cover?(jdn)
        raise OutOfRangeError,
              "date #{year}-#{month}-#{day} is outside supported range " \
              "1901-01-01..2100-12-31"
      end

      lunar_month = @table.month_at(jdn)
      lunar_day = @table.lunar_day(jdn)
      lunar_year = resolve_lunar_year(jdn, lunar_month)

      ld = LunarDate.new(
        gregorian_year: year, gregorian_month: month, gregorian_day: day,
        lunar_year: lunar_year, lunar_month: lunar_month.number,
        lunar_day: lunar_day, leap_month: lunar_month.leap?, jdn: jdn
      )

      result = ld.as_json
      term = @table.term_at(jdn)
      result[:solar_term] = term ? SolarTerms.name(term.index) : nil
      result[:festivals] = collect_festivals(ld, term, month, day)
      result
    end

    # The lunar (ganzhi) year that a JDN belongs to. HKO switches the lunar
    # year at lunar 正月初一 (the lunar new year), so we find the 正月 on or
    # before this date.
    def resolve_lunar_year(jdn, lunar_month)
      # Fast path: scan backward through month rows to the most recent 正月.
      # The data table is small (~2.5k rows) and months are ordered.
      months = @table.months
      idx = months.index(lunar_month)
      while idx >= 0
        m = months[idx]
        return year_of_first_month(m) if m.number == 1 && !m.leap?

        idx -= 1
      end
      # Dates before the first 正月 in the table belong to the trailing days
      # of the previous lunar year (only possible at the 1901-01 boundary).
      year_of_first_month(months.first) - 1
    end

    private

    # Determine the Gregorian calendar year label of the lunar year that a
    # given 正月 starts. The lunar year is named for the Gregorian year in
    # which its 正月初一 falls (the new year is always Jan/Feb).
    def year_of_first_month(january_month)
      y, = JulianDay.from_jdn(january_month.jdn_start)
      y
    end

    def collect_festivals(lunar_date, term, greg_month, greg_day)
      names = []
      lf = Festivals.lunar_festival(
        lunar_date.lunar_month, lunar_date.lunar_day, lunar_date.leap_month?
      )
      names << lf if lf
      names << Festivals.term_festival(term.index) if term
      sf = Festivals.solar_festival(greg_month, greg_day)
      names << sf if sf
      names.uniq
    end

    def default_data_dir
      File.expand_path('../../data', __dir__)
    end
  end
end
