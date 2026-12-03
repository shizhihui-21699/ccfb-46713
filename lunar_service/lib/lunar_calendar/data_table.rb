# frozen_string_literal: true

require_relative 'julian_day'

module LunarCalendar
  # Loads and indexes the precomputed astronomical event tables.
  #
  # The tables are the authoritative output of the build pipeline (JPL DE421 /
  # DE423 ephemerides driven through Skyfield's Hong Kong Observatory-validated
  # almanac code, reconciled day-by-day against the HKO 1901-2100 conversion
  # tables). They are plain TSV so the data stays human-auditable.
  #
  # Structure:
  #   lunar_months.tsv     one row per synodic month:
  #                          jd_start, length_days, lunar_month_no, is_leap
  #   solar_terms.tsv      one row per solar term (24/year):
  #                          iso_date, term_index, exact "hh:mm" (UTC+8)
  #   boundary_overrides.tsv  the rare civil-day decisions where the HKO
  #                          calendar places an event on a different civil date
  #                          than the raw conjunction/term instant.
  class DataTable
    # A single lunar (synodic) month.
    Month = Struct.new(:jdn_start, :length, :number, :leap?)

    # A single solar term event.
    Term = Struct.new(:jdn, :index, :hour, :minute)

    # Earliest and latest fully-supported Gregorian dates.
    SUPPORTED_FIRST = [1901, 1, 1].freeze
    SUPPORTED_LAST  = [2100, 12, 31].freeze

    attr_reader :months, :terms_by_jdn

    def initialize(data_dir)
      @data_dir = data_dir
      @months = load_months
      @month_starts = @months.map(&:jdn_start)
      load_overrides
      load_terms
    end

    def cover?(jdn)
      jdn >= first_supported_jdn && jdn <= last_supported_jdn
    end

    def first_supported_jdn
      JulianDay.to_jdn(*SUPPORTED_FIRST)
    end

    def last_supported_jdn
      JulianDay.to_jdn(*SUPPORTED_LAST)
    end

    # Return the Month containing the given JDN, or nil if outside coverage.
    # Binary search on the ordered month-start JDNs.
    def month_at(jdn)
      return nil unless cover?(jdn)

      i = (@month_starts.bsearch_index { |x| x > jdn } || @month_starts.length) - 1
      @months[i]
    end

    # 1-based day-of-lunar-month for the given JDN.
    def lunar_day(jdn)
      month = month_at(jdn)
      return nil unless month

      jdn - month.jdn_start + 1
    end

    # Solar term occurring exactly on this JDN, or nil. Honors the HKO
    # boundary overrides so the civil day matches the published calendar.
    def term_at(jdn)
      @terms_by_jdn[jdn]
    end

    private

    def load_months
      path = File.join(@data_dir, 'lunar_months.tsv')
      File.readlines(path).each_with_object([]) do |line, acc|
        next if line.start_with?('#') || line.strip.empty?

        jd_start, length, number, is_leap = line.strip.split("\t").map(&:to_i)
        acc << Month.new(jd_start, length, number, is_leap == 1)
      end
    end

    def load_terms
      @terms_by_jdn = {}
      path = File.join(@data_dir, 'solar_terms.tsv')
      File.readlines(path).each do |line|
        next if line.start_with?('#') || line.strip.empty?

        date, index, hhmm = line.strip.split("\t")
        y, m, d = date.split('-').map(&:to_i)
        jdn = JulianDay.to_jdn(y, m, d)
        if hhmm && !hhmm.empty?
          hour, minute = hhmm.split(':').map(&:to_i)
        else
          hour, minute = 0, 0
        end
        @terms_by_jdn[jdn] = Term.new(jdn, index.to_i, hour, minute)
      end
      apply_term_overrides
    end

    def load_overrides
      @newmoon_override = {} # ephemeris JDN -> authoritative HKO JDN
      @term_override = {}
      path = File.join(@data_dir, 'boundary_overrides.tsv')
      File.readlines(path).each do |line|
        next if line.start_with?('#') || line.strip.empty?

        type, ephem_date, _hhmm, hko_date = line.strip.split("\t")
        ej = iso_to_jdn(ephem_date)
        hj = iso_to_jdn(hko_date)
        if type == 'newmoon'
          @newmoon_override[ej] = hj
        else
          @term_override[ej] = hj
        end
      end
    end

    # Move term events between civil days per the HKO override table, carrying
    # the term index (the event identity) with them.
    def apply_term_overrides
      return if @term_override.empty?

      moved = {}
      @term_override.each do |ephem_jdn, hko_jdn|
        term = @terms_by_jdn.delete(ephem_jdn)
        moved[hko_jdn] = term if term
      end
      @terms_by_jdn.merge!(moved)
    end

    def iso_to_jdn(iso)
      y, m, d = iso.split('-').map(&:to_i)
      JulianDay.to_jdn(y, m, d)
    end
  end
end
