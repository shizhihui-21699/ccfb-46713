# frozen_string_literal: true

require_relative 'lunar_calendar/julian_day'
require_relative 'lunar_calendar/data_table'
require_relative 'lunar_calendar/chinese'
require_relative 'lunar_calendar/solar_terms'
require_relative 'lunar_calendar/festivals'
require_relative 'lunar_calendar/calendar'

module LunarCalendar
  DATA_DIR = File.expand_path('../data', __dir__)

  module_function

  # Convenience top-level API.
  def lookup(year, month, day)
    Calendar.new.lookup(year, month, day)
  end
end
