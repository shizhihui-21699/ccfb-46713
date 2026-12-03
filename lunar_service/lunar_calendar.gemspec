# frozen_string_literal: true

Gem::Specification.new do |s|
  s.name        = 'lunar_calendar'
  s.version     = '1.0.0'
  s.summary     = 'Chinese lunar calendar service (1901-2100), HKO-aligned'
  s.description = 'Gregorian-to-lunar conversion with ganzhi, zodiac, solar ' \
                  'terms and traditional festivals. Event tables are built ' \
                  'from JPL ephemerides through the Hong Kong Observatory ' \
                  'validated pipeline and agree day-by-day with the HKO ' \
                  '1901-2100 conversion tables.'
  s.authors     = ['Calendar Platform']
  s.license     = 'MIT'
  s.files       = Dir['lib/**/*.rb'] +
                  Dir['data/lunar_months.tsv',
                      'data/solar_terms.tsv',
                      'data/boundary_overrides.tsv'] +
                  ['bin/lunar-calendar']
  s.executables = ['lunar-calendar']
  s.required_ruby_version = '>= 2.6'

  # Pure standard library: no runtime gem dependencies, so the service has no
  # supply-chain footprint and runs on the system Ruby.
  s.add_development_dependency 'minitest', '~> 5.0'
end
