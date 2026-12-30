require 'json'

module BrazilianUtils
  # Utilities for the CST-IBS/CBS table (Código de Situação Tributária of the
  # IBS and the CBS), from the cClassTrib workbook published on 2026-06-23.
  module CSTIBSCBSUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cst_ibs_cbs.json')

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

    # Normalizes a code to its bare 3 digits (left-padded with zeros) when
    # it exists in the table; nil for anything else.
    #
    # @private
    def self.normalize(value)
      raw = read_value(value)
      return nil unless raw&.match?(/\A\d{1,3}\z/)

      code = raw.rjust(3, '0')
      code if load_data.key?(code)
    end

    private_class_method :normalize

    # Checks whether a CST-IBS/CBS exists in the official table.
    #
    # @param value [String, Numeric]
    # @return [Boolean]
    def self.is_valid(value)
      !normalize(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Looks a CST-IBS/CBS up and returns its code and description.
    #
    # @param value [String, Numeric]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      code && { code: code, description: load_data[code] }
    end
  end
end
