require 'json'

module BrazilianUtils
  # Utilities for the cClassTrib table (Código de Classificação Tributária of
  # the IBS and the CBS) in force, from the workbook published on 2026-12-23.
  module ClassTribUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'class_trib.json')

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'), freeze: true)
    end

    private_class_method :load_data

    # Largest integer read as a code (2**53 - 1), the limit every
    # Brazilian Utils library shares; a larger one is never a code.
    MAX_INTEGER = 9_007_199_254_740_991
    private_constant :MAX_INTEGER

    # Reads a value as a code: strings as written (trimmed), non-negative
    # integers as their digits; nil for anything else.
    #
    # @private
    def self.read_value(value)
      return value.strip if value.is_a?(String)

      value.to_s if value.is_a?(Integer) && value.between?(0, MAX_INTEGER)
    end

    private_class_method :read_value

    # Normalizes a code to its bare 6 digits (left-padded with zeros) when
    # it exists in the table; nil for anything else.
    #
    # @private
    def self.normalize(value)
      raw = read_value(value)
      return nil unless raw&.match?(/\A\d{1,6}\z/)

      code = raw.rjust(6, '0')
      code if load_data.key?(code)
    end

    private_class_method :normalize

    # Checks whether a cClassTrib exists in the official table and, when
    # `cst:` is given, whether it belongs to that CST-IBS/CBS.
    #
    # @param value [String, Numeric]
    # @param options [Hash] `cst:` (String, Numeric) the CST-IBS/CBS to check
    #   the code against. A given `cst:` that is not a code gives false.
    # @return [Boolean]
    #
    # @example
    #   ClassTribUtils.is_valid('200001', cst: '200') #=> true
    #   ClassTribUtils.is_valid('200001', cst: '000') #=> false
    def self.is_valid(value, options = {})
      code = normalize(value)
      return false unless code
      return true unless options.is_a?(Hash)

      key = [:cst, 'cst'].find { |name| options.key?(name) }
      return true unless key

      cst = read_value(options[key])
      !cst.nil? && cst.match?(/\A\d+\z/) && cst.rjust(3, '0') == code[0, 3]
    end

    class << self
      alias valid? is_valid
    end

    # Looks a cClassTrib up and returns its code, CST-IBS/CBS, short name and
    # description.
    #
    # @param value [String, Numeric]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      return nil unless code

      entry = load_data[code]
      { code: code, cst: code[0, 3], name: entry['name'], description: entry['description'] }
    end
  end
end
