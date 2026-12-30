require 'json'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the CNAE-Subclasses 2.3 table (the current subclass
  # revision of CNAE 2.0), sourced from the IBGE CONCLA API.
  module CNAEUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cnae.json')
    PATTERN = '0000-0/00'
    FORMAT = Internal.layout(4, 1, 2)
    private_constant :PATTERN, :FORMAT

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # Normalizes a CNAE value to its bare 7 digits: bare digits (string or
    # integer) are left-padded with zeros to 7; the groups of the
    # `NNNN-N/NN` mask may be apart by any run of separators. Any other string is rejected.
    #
    # @private
    def self.normalize(value)
      return nil unless Internal.code?(value)

      raw = Internal.trim(value)
      raw = raw.rjust(7, '0') if raw.match?(/\A\d+\z/)
      Internal.digits(raw) if FORMAT.match?(raw)
    end

    private_class_method :normalize

    # Formats a CNAE subclass code with the mask `NNNN-N/NN`; the mask is
    # applied as far as the digits go (only the structure changes — use
    # {is_valid} to check the code).
    #
    # @param value [String, Integer]
    # @param options [Hash] `:pad` left-pads with zeros to 7 digits first.
    # @return [String] An empty string when there is no digit at all.
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Checks whether a CNAE subclass code exists in the table.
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

    # Looks a CNAE subclass code up and returns its (bare, 7-digit) code
    # and official description.
    #
    # @param value [String, Integer]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      return nil unless code

      description = load_data[code]
      description && { code: code, description: description.dup }
    end

    # Removes CNAE formatting and keeps only digits, capped to 7 digits
    # (nothing is left-padded).
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 7]
    end
  end
end
