require 'json'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the NCM (Nomenclatura Comum do Mercosul) table, the
  # current 8-digit ("leaf") code list published by Siscomex.
  module NCMUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'ncm.json')
    PATTERN = '0000.00.00'
    FORMAT = Internal.layout(4, 2, 2)
    private_constant :PATTERN, :FORMAT

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # Normalizes an NCM value to its bare 8 digits: bare digits (string or
    # integer) are left-padded with zeros to 8; the groups of the
    # `NNNN.NN.NN` mask may be apart by any run of separators. Any other string is rejected.
    #
    # @private
    def self.normalize(value)
      return nil unless Internal.code?(value)

      raw = Internal.trim(value)
      raw = raw.rjust(8, '0') if raw.match?(/\A\d+\z/)
      Internal.digits(raw) if FORMAT.match?(raw)
    end

    private_class_method :normalize

    # Formats an NCM code with the mask `NNNN.NN.NN`; the mask is applied
    # as far as the digits go (only the structure changes — use {is_valid}
    # to check the code).
    #
    # @param value [String, Integer]
    # @param options [Hash] `:pad` left-pads with zeros to 8 digits first.
    # @return [String] An empty string when there is no digit at all.
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Checks whether an NCM code exists in the current table.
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

    # Removes NCM formatting and keeps only digits, capped to 8 digits
    # (nothing is left-padded).
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 8]
    end
  end
end
