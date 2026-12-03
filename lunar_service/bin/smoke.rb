# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'lunar_calendar'

cal = LunarCalendar::Calendar.new

def show(cal, y, m, d)
  r = cal.lookup(y, m, d)
  puts "#{r[:gregorian]}  农历#{r[:lunar_month_name]}#{r[:lunar_day_name]}" \
       "  年柱#{r[:year_ganzhi]}(#{r[:zodiac]})  日柱#{r[:day_ganzhi]}" \
       "#{r[:solar_term] ? "  节气:#{r[:solar_term]}" : ''}" \
       "#{r[:festivals].any? ? "  节日:#{r[:festivals].join('/')}" : ''}"
end

# 2033 leap 11th month region
puts '== 2033 leap month (HKO: 閏十一月 from 2033-12-22) =='
show(cal, 2033, 12, 21)
show(cal, 2033, 12, 22)
show(cal, 2034, 1, 19)
show(cal, 2034, 1, 20)

# year boundary / lunar new year
puts; puts '== lunar new year boundaries =='
show(cal, 2034, 2, 18)
show(cal, 2034, 2, 19)

# 1901 opening (mid-month continuation from prior year)
puts; puts '== 1901 opening =='
show(cal, 1901, 1, 1)

# solar term + festival
puts; puts '== festivals and terms =='
show(cal, 2024, 2, 10)  # lunar new year 2024
show(cal, 2024, 4, 4)   # qingming
show(cal, 2024, 9, 17)  # mid-autumn
show(cal, 2000, 1, 1)
