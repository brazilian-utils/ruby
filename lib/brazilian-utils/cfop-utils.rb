require 'json'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the CFOP (Código Fiscal de Operações e Prestações) table,
  # the consolidated Anexo II of Convênio SINIEF s/nº 1970 in force. Only
  # operable codes are included (group/subgroup headings are excluded).
  module CFOPUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cfop.json')
    PATTERN = '0.000'
    FORMAT = Internal.layout(1, 3)
    private_constant :PATTERN, :FORMAT

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # Normalizes a CFOP value to its bare 4 digits, honoring the `N.NNN`
    # mask (any run of separators); returns nil for anything else (nothing is
    # padded, since no CFOP starts with a zero).
    #
    # @private
    def self.normalize(value)
      Internal.digits(value) if Internal.code?(value) && FORMAT.match?(Internal.trim(value))
    end

    private_class_method :normalize

    # Checks whether a CFOP code exists in the official table (group and
    # subgroup headings are not operable codes and are rejected).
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

    # Looks a CFOP code up and returns its code and description.
    #
    # @param value [String, Integer]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      return nil unless code

      description = load_data[code]
      description && { code: code, description: description.dup }
    end

    # Formats a CFOP as `N.NNN`. The mask is progressive and only the
    # structure changes: the code is not looked up in the table.
    #
    # @param value [String, Integer]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 4 digits.
    # @return [String]
    #
    # @example
    #   CFOPUtils.format('5102') #=> '5.102'
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Removes CFOP formatting and keeps only digits, capped to 4 digits
    # (nothing is padded).
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 4]
    end
  end
end
