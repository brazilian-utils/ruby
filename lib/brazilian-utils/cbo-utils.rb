require 'json'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the CBO (Classificação Brasileira de Ocupações) 2002
  # occupation table (6-digit "ocupação" granularity).
  module CBOUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cbo.json')
    PATTERN = '0000-00'
    FORMAT = Internal.layout(4, 2)
    private_constant :PATTERN, :FORMAT

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # Normalizes a CBO value to its bare 6 digits: bare digits (string or
    # integer) are left-padded with zeros to 6; the groups of the
    # `NNNN-NN` mask may be apart by any run of separators. Any other
    # string is rejected (its digits are not picked out).
    #
    # @private
    def self.normalize(value)
      return nil unless Internal.code?(value)

      raw = Internal.trim(value)
      raw = raw.rjust(6, '0') if raw.match?(/\A\d+\z/)
      Internal.digits(raw) if FORMAT.match?(raw)
    end

    private_class_method :normalize

    # Checks whether a CBO code exists in the official table.
    #
    # @param value [String, Integer]
    # @return [Boolean]
    def self.is_valid(value)
      code = normalize(value)
      return false unless code

      load_data.key?(code)
    end

    class << self
      alias valid? is_valid
    end

    # Looks a CBO code up and returns its (bare, 6-digit) code and title.
    #
    # @param value [String, Integer]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      return nil unless code

      description = load_data[code]
      description && { code: code, description: description.dup }
    end

    # Formats a CBO code as `NNNN-NN`. The mask is progressive and only the
    # structure changes: the code is not looked up in the table.
    #
    # @param value [String, Integer]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 6 digits.
    # @return [String]
    #
    # @example
    #   CBOUtils.format('212405') #=> '2124-05'
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Removes CBO formatting and keeps only digits, capped to 6 digits
    # (nothing is left-padded).
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 6]
    end
  end
end
