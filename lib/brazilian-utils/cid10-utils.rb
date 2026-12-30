require 'json'

module BrazilianUtils
  # Utilities for the CID-10 (Classificação Internacional de Doenças) tables of
  # DATASUS: the V2008 categories and subcategories plus the U07 codes of the
  # SIM table (COVID-19).
  module CID10Utils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cid10.json')

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'), freeze: true)
    end

    private_class_method :load_data

    # Normalizes a code to upper case without the dot when it exists in the
    # table (`A00`, `A00.0` or `A000`); nil for anything else.
    #
    # @private
    def self.normalize(value)
      return nil unless value.is_a?(String)

      raw = value.strip
      return nil unless raw.match?(/\A[A-Za-z]\d{2}(?:\.?\d)?\z/)

      code = raw.delete('.').upcase
      code if load_data.key?(code)
    end

    private_class_method :normalize

    # Checks whether a CID-10 category or subcategory exists in the tables.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      !normalize(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Looks a CID-10 code up and returns its code (without the dot) and
    # official Portuguese description.
    #
    # @param value [String]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      code && { code: code, description: load_data[code] }
    end

    # Formats a CID-10 code the way it is printed: upper case, with a dot
    # before the fourth character. The code is not looked up in the table.
    #
    # @param value [String]
    # @return [String]
    #
    # @example
    #   CID10Utils.format('f322') #=> 'F32.2'
    def self.format(value)
      code = parse(value)
      code.length > 3 ? "#{code[0, 3]}.#{code[3]}" : code
    end

    # Removes CID-10 formatting and returns up to 4 characters in upper case.
    #
    # @param value [String]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String)

      value.gsub(/[^A-Za-z0-9]/, '').upcase[0, 4]
    end
  end
end
