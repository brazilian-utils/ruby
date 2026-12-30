require 'bigdecimal'
require_relative 'internal'
require_relative 'number-utils'

module BrazilianUtils
  module CurrencyUtils
    # The largest amount written out, in reais.
    MAX_REAIS = 999_999_999_999_999
    private_constant :MAX_REAIS

    # Reads the amount written in a string, in the Brazilian way or not.
    #
    # The last `,` or `.` is the decimal separator when at most `max_fraction`
    # digits come after it, and a thousands separator otherwise. It is negative
    # when there is a `-` before the first digit.
    #
    # @param minor_units [Integer] Decimal places of a value with no separator.
    #
    # @private
    def self.parse_decimal(value, max_fraction, minor_units = 0)
      cleaned = value.gsub(/[^\d.,]/, '')
      return 0 unless cleaned.match?(/\d/)

      groups = cleaned.split(/[.,]/, -1)
      # The separators after the last digits are punctuation of the text
      last = groups.rindex { |group| !group.empty? }
      amount = if groups.one?
                 cleaned.to_i / (10.0**minor_units)
               elsif last.positive? && groups[last].length <= max_fraction
                 "#{groups[0...last].join}.#{groups[last]}".to_f
               else
                 groups.join.to_f
               end
      return 0.0 if amount.zero?

      value[/\A\D*/].include?('-') ? -amount : amount
    end

    private_class_method :parse_decimal

    # The amount in decimal: the digits a Float is written with, and the exact
    # value of the other numbers.
    #
    # @private
    def self.exact_decimal(amount)
      case amount
      when BigDecimal then amount
      when Integer then BigDecimal(amount)
      when Rational then BigDecimal(amount, amount.numerator.abs.to_s.length + 25)
      else BigDecimal(amount.to_f.to_s)
      end
    end

    private_class_method :exact_decimal

    # Reads the requested decimal precision, in the 0..20 range, 2 by default.
    #
    # @private
    def self.clamp_precision(options)
      precision = Internal.option(options, :precision)
      return 2 unless precision.is_a?(Numeric) && precision.to_f.finite?

      precision.to_i.clamp(0, 20)
    end

    private_class_method :clamp_precision

    # Parses a Brazilian currency string (e.g. `"R$ 1.234,56"`) into a Float.
    #
    # A value with no thousands/decimal separator at all is read as cents
    # (divided by 10 to the power of the precision); a string with no digits is 0.
    #
    # @param value [String] The value to parse.
    # @param options [Hash] `:precision` sets the number of decimal places
    #   assumed for a separator-less value (default 2).
    # @return [Float] The parsed amount.
    #
    # @example
    #   parse_currency("R$ 1.234,56")  #=> 1234.56
    #   parse_currency("1234")         #=> 12.34
    #   parse_currency("")             #=> 0
    def self.parse_currency(value, options = {})
      return 0 unless value.is_a?(String)

      precision = clamp_precision(options)
      parse_decimal(value, [precision, 2].max, precision)
    end

    class << self
      alias parse parse_currency
    end

    # Formats a numeric value (or a currency-like string) as Brazilian
    # currency, e.g. `1234.56` becomes `"1.234,56"`.
    #
    # No currency symbol is added by default; pass `options[:symbol] = true`
    # to prefix the number with `"R$ "`, after the sign.
    #
    # @param value [Float, Integer, String, BigDecimal] The value to format.
    # @param options [Hash] `:precision` (default 2, clamped to 0..20) sets
    #   the number of decimal places; `:symbol` (default false) prefixes
    #   `"R$ "`.
    # @return [String] Formatted currency string, or an empty string for what is
    #   not a finite number nor a string. A string with no digits and nil are 0.
    #
    # @example
    #   format_currency(1234.56)              #=> "1.234,56"
    #   format_currency(1234.56, symbol: true) #=> "R$ 1.234,56"
    #   format_currency("1.234,56")            #=> "1.234,56"
    #   format_currency(-1234.56, symbol: true) #=> "-R$ 1.234,56"
    #   format_currency("invalid")             #=> "0,00"
    #   format_currency(nil)                   #=> "0,00"
    def self.format_currency(value, options = {})
      precision = clamp_precision(options)
      amount = value.is_a?(String) ? parse_decimal(value, [precision, 2].max) : value || 0
      return '' unless amount.is_a?(Numeric) && amount.real? && amount.to_f.finite?

      # Rounded in decimal, so that 1.005 is 1.01
      amount = exact_decimal(amount).round(precision, BigDecimal::ROUND_HALF_UP)
      integer, fraction = amount.abs.to_s('F').split('.')
      result = integer.gsub(/(\d)(?=(\d{3})+\z)/, '\\1.')
      result += ",#{fraction.ljust(precision, '0')}" if precision.positive?

      # A negative amount that rounds to zero has no sign.
      "#{'-' if amount.negative?}#{'R$ ' if Internal.option(options, :symbol)}#{result}"
    end

    class << self
      alias format format_currency
    end

    # Converts a monetary value in Brazilian Reais to textual representation.
    #
    # @param amount [BigDecimal, Float, Integer, String] Monetary value to convert.
    # @return [String, nil] Textual representation in Brazilian Portuguese
    #   (all lower case), or an empty string if invalid.
    #
    # @note
    #   - Values are truncated (not rounded) to 2 decimal places
    #   - Maximum supported value is 999.999.999.999.999 reais
    #   - Negative values are prefixed with "menos"
    #
    # @example
    #   convert_real_to_text(1523.45)
    #   #=> "mil quinhentos e vinte e três reais e quarenta e cinco centavos"
    #
    #   convert_real_to_text(1.00)
    #   #=> "um real"
    #
    #   convert_real_to_text(0.50)
    #   #=> "cinquenta centavos"
    #
    #   convert_real_to_text(0.00)
    #   #=> "zero reais"
    def self.convert_real_to_text(amount)
      decimal = read_amount(amount)
      return '' if decimal.nil? || decimal.abs >= MAX_REAIS + 1

      reais = decimal.abs.to_i
      centavos = (decimal.abs.frac * 100).to_i
      return 'zero reais' if reais.zero? && centavos.zero?

      parts = []
      if reais.positive?
        words = NumberUtils.convert_to_words(reais)
        # "de" only applies when the text ends in "milhão(ões)"/"bilhão(ões)"/...
        # on its own (e.g. "um milhão de reais"), not when it's followed by
        # more words (e.g. "um milhão e um reais", no "de").
        parts << "#{words} #{'de ' if words.end_with?('lhão', 'lhões')}#{reais == 1 ? 'real' : 'reais'}"
      end
      parts << "#{NumberUtils.convert_to_words(centavos)} #{centavos == 1 ? 'centavo' : 'centavos'}" if centavos.positive?

      "#{'menos ' if decimal.negative?}#{parts.join(' e ')}"
    end

    # Reads an amount rounded down to the centavo, or nil when it is not one.
    #
    # @private
    def self.read_amount(amount)
      decimal = BigDecimal(amount.to_s)
      return nil unless decimal.finite?

      # Above this a Float no longer tells one centavo from the next
      amount.is_a?(Float) && amount.abs * 100 > Internal::MAX_INTEGER ? decimal.truncate(0) : decimal.truncate(2)
    rescue ArgumentError, TypeError
      nil
    end

    private_class_method :read_amount
  end
end
