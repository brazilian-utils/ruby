require 'date'
require 'json'
require_relative 'number-utils'

module BrazilianUtils
  # Brazilian months enumeration
  module Months
    NAMES = {
      1 => 'janeiro',
      2 => 'fevereiro',
      3 => 'março',
      4 => 'abril',
      5 => 'maio',
      6 => 'junho',
      7 => 'julho',
      8 => 'agosto',
      9 => 'setembro',
      10 => 'outubro',
      11 => 'novembro',
      12 => 'dezembro'
    }.freeze

    def self.name(month_number)
      NAMES[month_number]
    end
  end

  module DateUtils
    DATE_REGEX = %r{\A(\d{2})/(\d{2})/(\d{4})\z}.freeze
    ISO_DATE_REGEX = /\A(\d{4})-(\d{2})-(\d{2})\z/.freeze

    MIN_YEAR = 1900
    MAX_YEAR = 2099

    # National and state holidays with the years each one was in force.
    HOLIDAYS_PATH = File.join(__dir__, 'data', 'holidays.json')
    private_constant :HOLIDAYS_PATH

    ELECTION_NAME = 'Eleições (primeiro turno)'.freeze
    WEEKDAY_NAMES = %w[domingo segunda-feira terça-feira quarta-feira quinta-feira sexta-feira sábado].freeze
    private_constant :ELECTION_NAME, :WEEKDAY_NAMES

    VALID_UFS = %w[
      AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO
    ].freeze

    # Checks if the given date is a Brazilian holiday: one of those {get_holidays}
    # lists for the year of the date, the optional and moveable ones included.
    #
    # @param target_date [Date, DateTime, Time, Hash] The date to check, or
    #   a Hash with `:targetDate` (or `:date`) and an optional `:stateCode` (or
    #   `:state`, or `:uf`).
    # @param uf [String, nil] The state abbreviation (UF) to check for state
    #   holidays, when `target_date` is not itself a Hash.
    #
    # @return [Boolean] true if the date is a holiday, false otherwise
    #   (including when the date is missing or invalid, or the state is
    #   unknown).
    #
    # @example
    #   is_holiday(Date.new(2024, 1, 1))          #=> true (New Year)
    #   is_holiday(Date.new(2024, 1, 2))          #=> false
    #   is_holiday(Date.new(2024, 7, 9), 'SP')    #=> true (SP state holiday)
    #   is_holiday(targetDate: Date.new(2024, 12, 25)) #=> true (Christmas)
    def self.is_holiday(target_date = nil, uf = nil)
      params = target_date.is_a?(Hash) ? target_date : { targetDate: target_date, uf: uf }
      date = coerce_date(option(params, :targetDate) || option(params, :date))
      return false unless date

      holidays_in_force(date.year, read_state_code(params)).any? { |holiday| holiday[:date] == date }
    end

    # Returns the date of Easter Sunday (Domingo de Páscoa) for a given
    # Gregorian year, via the anonymous Gregorian computus algorithm
    # (Meeus/Jones/Butcher).
    #
    # @param year [Integer]
    # @return [Date]
    #
    # @private
    def self.easter_sunday(year)
      a = year % 19
      b = year / 100
      c = year % 100
      d = b / 4
      e = b % 4
      f = (b + 8) / 25
      g = (b - f + 1) / 3
      h = (19 * a + b - d - g + 15) % 30
      i = c / 4
      k = c % 4
      l = (32 + 2 * e + 2 * i - h - k) % 7
      m = (a + 11 * h + 22 * l) / 451
      month = (h + l - 7 * m + 114) / 31
      day = ((h + l - 7 * m + 114) % 31) + 1
      Date.new(year, month, day)
    end

    private_class_method :easter_sunday

    # @private
    def self.good_friday(year)
      easter_sunday(year) - 2
    end

    private_class_method :good_friday

    # @private
    def self.carnaval_monday(year)
      easter_sunday(year) - 48
    end

    private_class_method :carnaval_monday

    # @private
    def self.carnaval_tuesday(year)
      easter_sunday(year) - 47
    end

    private_class_method :carnaval_tuesday

    # @private
    def self.corpus_christi(year)
      easter_sunday(year) + 60
    end

    private_class_method :corpus_christi

    # Returns the Brazilian holidays of a given year, sorted by date.
    #
    # Each holiday is a Hash with `:name`, `:date` (a `Date`) and `:type`
    # (`:national`, `:state`, `:optional` or `:religious`). It is only listed in
    # the years it was in force (Consciência Negra from 2024 on, for instance).
    #
    # @param year [Integer, Hash] A year between 1900 and 2099, or a Hash with
    #   `:year` and an optional `:stateCode` (e.g. `'SP'`, in any case), which
    #   adds the holidays of the state.
    # @return [Array<Hash>] The holidays, sorted by date; an empty array when
    #   the year is out of range or the state is unknown.
    #
    # @example
    #   get_holidays(2024).first
    #   #=> { name: "Ano novo", date: #<Date: 2024-01-01>, type: :national }
    #   get_holidays(year: 2024, stateCode: 'SP').find { |h| h[:type] == :state }
    #   #=> { name: "Revolução Constitucionalista", date: #<Date: 2024-07-09>, type: :state }
    def self.get_holidays(year = nil)
      params = year.is_a?(Hash) ? year : { year: year }
      holidays_in_force(whole_number(option(params, :year)), read_state_code(params))
    end

    # @private
    def self.coerce_date(value)
      value.to_date if value.is_a?(Date) || value.is_a?(Time)
    end

    private_class_method :coerce_date

    # Checks whether a date is a Brazilian business day (dia útil): not a
    # Saturday, a Sunday, nor a holiday from {get_holidays}.
    #
    # @param value [Date, DateTime, Time] The date to check.
    # @param options [Hash] `:includeOptional` (or `:optional`, default true)
    #   also counts the optional holidays, such as Carnaval and Corpus Christi;
    #   `:stateCode` (or `:state`, or `:uf`) also counts the holidays of the
    #   state; `:includeSaturday` (default false) makes Saturday a business day.
    # @return [Boolean] false for an invalid date, one outside 1900..2099 or
    #   an unknown state.
    def self.is_business_day(value, options = {})
      date = coerce_date(value)
      return false unless date && date.year.between?(MIN_YEAR, MAX_YEAR)

      state = read_state_code(options)
      return false if state == false || date.sunday? || (date.saturday? && !option(options, :includeSaturday, false))

      include_optional = option(options, :includeOptional, option(options, :optional, true))
      @holiday_dates ||= {}
      holidays = @holiday_dates[[date.year, state]] ||= holidays_in_force(date.year, state)
      holidays.none? { |holiday| holiday[:date] === date && (include_optional || holiday[:type] != :optional) }
    end

    class << self
      alias business_day? is_business_day
    end

    # Adds (or, with a negative amount, subtracts) a number of Brazilian
    # business days to a date, skipping weekends and holidays.
    #
    # @param date [Date, DateTime, Time] The starting date.
    # @param amount [Integer, Float] The number of business days to add.
    # @param options [Hash] Same as {is_business_day}.
    # @return [Date, DateTime, Time, nil] A new date/time of the same class
    #   as the input (time of day preserved), or nil for an invalid date, a
    #   non-integer amount, or a result outside 1900..2099.
    def self.add_business_days(date, amount, options = {})
      return nil unless date.is_a?(Date) || date.is_a?(DateTime) || date.is_a?(Time)

      amount = whole_number(amount)
      return nil unless amount

      base_date = coerce_date(date)
      return nil unless base_date&.year&.between?(MIN_YEAR, MAX_YEAR)
      return nil if unknown_state?(options)

      remaining = amount.abs
      step = amount.negative? ? -1 : 1
      current = base_date

      while remaining.positive?
        current += step
        return nil unless current.year.between?(MIN_YEAR, MAX_YEAR)

        remaining -= 1 if is_business_day(current, options)
      end

      diff_days = (current - base_date).to_i
      return date + diff_days if diff_days.zero? || !date.is_a?(Time)

      # Time#+ takes seconds, so the day is changed keeping the clock.
      clock = [current.year, current.month, current.day, date.hour, date.min, date.sec + date.subsec]
      return Time.utc(*clock) if date.utc?

      date.utc_offset == date.getlocal.utc_offset ? Time.local(*clock) : Time.new(*clock, date.utc_offset)
    end

    # Subtracts a number of Brazilian business days from a date.
    #
    # @param date [Date, DateTime, Time] The starting date.
    # @param amount [Integer, Float] The number of business days to subtract.
    # @param options [Hash] Same as {is_business_day}.
    # @return [Date, DateTime, Time, nil] See {add_business_days}.
    def self.sub_business_days(date, amount, options = {})
      amount = whole_number(amount)
      return nil unless amount

      add_business_days(date, -amount, options)
    end

    # Counts the Brazilian business days between two dates, from `earlier_date`,
    # which is counted when it is a business day, to `later_date`, which never
    # is.
    #
    # @param later_date [Date, DateTime, Time]
    # @param earlier_date [Date, DateTime, Time]
    # @param options [Hash] Same as {is_business_day}.
    # @return [Integer, nil] Negative when `later_date` precedes
    #   `earlier_date`; 0 on the same calendar day; nil when either date is
    #   invalid or outside 1900..2099, or the state is unknown.
    def self.difference_in_business_days(later_date, earlier_date, options = {})
      later = coerce_date(later_date)
      earlier = coerce_date(earlier_date)
      return nil unless later && earlier
      return nil unless later.year.between?(MIN_YEAR, MAX_YEAR) && earlier.year.between?(MIN_YEAR, MAX_YEAR)
      return nil if unknown_state?(options)

      days = (later - earlier).to_i
      step = days <=> 0
      step * days.abs.times.count { |index| is_business_day(earlier + (index * step), options) }
    end

    # Converts a given date to its textual representation in Brazilian
    # Portuguese ("por extenso"), e.g. `"primeiro de janeiro de dois mil e
    # vinte e quatro"`.
    #
    # @param date [String, Date, DateTime, Time] The date to convert. A
    #   string may be `dd/mm/yyyy` or ISO `yyyy-mm-dd`.
    # @param options [Hash] `:style` set to `"month"` only writes the month
    #   out (`"1º de janeiro de 2024"`); the default, `"full"`, writes
    #   everything. `:weekday` (default false) puts the day of the week first.
    #
    # @return [String] The date written out in Brazilian Portuguese (all
    #   lower case), or an empty string when the date is invalid.
    #
    # @example
    #   convert_date_to_text("01/01/2024")  #=> "primeiro de janeiro de dois mil e vinte e quatro"
    #   convert_date_to_text("15/03/2024")  #=> "quinze de março de dois mil e vinte e quatro"
    #   convert_date_to_text("invalid")     #=> ""
    #   convert_date_to_text("01/01/2024", style: 'month', weekday: true)
    #   #=> "segunda-feira, 1º de janeiro de 2024"
    def self.convert_date_to_text(date, options = {})
      dt = coerce_date(date) || parse_text_date(date)
      return '' unless dt && dt.year.positive?

      weekday = "#{WEEKDAY_NAMES[dt.wday]}, " if option(options, :weekday) == true
      month_name = Months.name(dt.month)
      if option(options, :style).to_s == 'month'
        return "#{weekday}#{dt.day == 1 ? '1º' : dt.day} de #{month_name} de #{dt.year}"
      end

      day = dt.day == 1 ? 'primeiro' : NumberUtils.convert_to_words(dt.day)
      "#{weekday}#{day} de #{month_name} de #{NumberUtils.convert_to_words(dt.year)}"
    end

    # Parses a `dd/mm/yyyy` or ISO `yyyy-mm-dd` date string.
    #
    # @return [Date, nil]
    #
    # @private
    def self.parse_text_date(date)
      return nil unless date.is_a?(String)

      parts = DATE_REGEX.match(date)&.captures&.reverse || ISO_DATE_REGEX.match(date)&.captures
      return nil unless parts

      # In the Gregorian calendar for any year, as ISO 8601 has it
      year, month, day = parts.map { |part| part.to_i(10) }
      Date.new(year, month, day, Date::GREGORIAN) if Date.valid_date?(year, month, day, Date::GREGORIAN)
    end

    private_class_method :parse_text_date

    # @private
    def self.holiday_table
      @holiday_table ||= JSON.parse(File.read(HOLIDAYS_PATH, encoding: 'UTF-8'), freeze: true)
    end

    # Reads an option by its Symbol or String key.
    #
    # @private
    def self.option(options, name, default = nil)
      return default unless options.is_a?(Hash)

      value = options.fetch(name) { options[name.to_s] }
      value.nil? ? default : value
    end

    # Reads the state of the options: nil when it was not given, false when it
    # is not a state.
    #
    # @private
    def self.read_state_code(options)
      return nil unless options.is_a?(Hash)

      state = option(options, :stateCode)
      unless options.key?(:stateCode) || options.key?('stateCode')
        state = option(options, :state) || option(options, :uf)
        return nil if state.nil?
      end

      state = state.to_s.strip.upcase if state.is_a?(String) || state.is_a?(Symbol)
      VALID_UFS.include?(state) ? state : false
    end

    # @private
    def self.unknown_state?(options)
      read_state_code(options) == false
    end

    # An amount with no fractional part, as an Integer; nil for anything else.
    #
    # @private
    def self.whole_number(amount)
      return amount if amount.is_a?(Integer)

      amount.to_i if amount.is_a?(Float) && amount.finite? && amount == amount.to_i
    end

    # The holidays of a year, with those of a state when it is given.
    #
    # @private
    def self.holidays_in_force(year, state = nil)
      return [] if year.nil? || !year.between?(MIN_YEAR, MAX_YEAR) || state == false

      national = in_force(holiday_table['national'], year, :national) + moveable_holidays(year)
      if year >= 1998 && year.even?
        date = year == 2020 ? Date.new(2020, 11, 15) : first_sunday(year, 10)
        national << { name: ELECTION_NAME, date: date, type: :national }
      end

      # A state that repeats a national date by the same name sets its type.
      regional = in_force(holiday_table['states'].fetch(state, []), year, :state)
      listed = (national + regional).each_with_object({}) { |holiday, all| all[holiday.values_at(:name, :date)] = holiday }
      listed.values.sort_by.with_index { |holiday, i| [holiday[:date], i] }
    end

    # @private
    def self.moveable_holidays(year)
      [
        { name: 'Carnaval (segunda-feira)', date: carnaval_monday(year), type: :optional },
        { name: 'Carnaval (terça-feira)', date: carnaval_tuesday(year), type: :optional },
        { name: 'Sexta-feira Santa', date: good_friday(year), type: :national },
        { name: 'Páscoa', date: easter_sunday(year), type: :religious },
        { name: 'Corpus Christi', date: corpus_christi(year), type: :optional }
      ]
    end

    # @private
    def self.in_force(entries, year, type)
      entries.select { |entry| year >= entry.fetch('since', year) && year < entry.fetch('until', year + 1) }.map do |entry|
        { name: entry['name'], date: resolve_date(entry, year), type: entry.fetch('type', type).to_sym }
      end
    end

    # Date of a holiday of the table in a year, moved as its law says.
    #
    # @private
    def self.resolve_date(entry, year)
      date = if entry['easterOffset']
               easter_sunday(year) + entry['easterOffset']
             elsif entry['firstSundayOfMonth']
               first_sunday(year, entry['firstSundayOfMonth'])
             else
               Date.new(year, entry['month'], entry['day'])
             end
      return date + (-date.wday % 7) if entry['nextSundayUnlessSunday']
      return date + { 2 => -1, 4 => 1 }.fetch(date.wday, 0) if entry['tuesdayToMondayThursdayToFriday']

      date
    end

    # @private
    def self.first_sunday(year, month)
      first = Date.new(year, month, 1)
      first + (-first.wday % 7)
    end

    private_class_method :holiday_table, :option, :read_state_code, :unknown_state?, :whole_number,
                         :holidays_in_force, :moveable_holidays, :in_force, :resolve_date, :first_sunday
  end
end
