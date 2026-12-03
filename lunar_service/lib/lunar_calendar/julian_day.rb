# frozen_string_literal: true

module LunarCalendar
  # Julian Day Number helpers.
  #
  # A Julian Day Number is the integer label of a civil day: the JDN runs from
  # one midnight to the next in the civil calendar (the astronomical JD at noon
  # of that same day shares its integer part). All arithmetic in this library is
  # done on whole JDNs, which keeps every conversion exact and free of
  # floating-point drift.
  module JulianDay
    module_function

    # Civil (proleptic Gregorian) date -> Julian Day Number.
    # Valid for any non-negative year; uses the standard Fliegel-Van Flandern
    # identity, which works for the whole Gregorian calendar without branching.
    def to_jdn(year, month, day)
      a = (14 - month) / 12
      y = year + 4800 - a
      m = month + 12 * a - 3
      day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    end

    # Julian Day Number -> [year, month, day] in the proleptic Gregorian
    # calendar. Classic Fliegel-Van Flandern inverse of to_jdn; every
    # division is integer division and every intermediate is non-negative for
    # JDNs in the supported (and any post-4800 BC) range.
    def from_jdn(jdn)
      l = jdn + 68569
      n = (4 * l) / 146097
      l = l - (146097 * n + 3) / 4
      i = (4000 * (l + 1)) / 1461001
      l = l - (1461 * i) / 4 + 31
      j = (80 * l) / 2447
      day = l - (2447 * j) / 80
      l = j / 11
      month = j + 2 - 12 * l
      year = 100 * (n - 49) + i + l
      [year, month, day]
    end

    # Day of week, 0 = Sunday .. 6 = Saturday. 2440588 is the JDN of
    # 1970-01-01, a Thursday.
    def weekday(jdn)
      (jdn + 1) % 7
    end
  end
end
