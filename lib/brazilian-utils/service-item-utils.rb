require 'json'

module BrazilianUtils
  # Utilities for the service list annexed to Lei Complementar 116/2003 (the
  # subitems in force, with the texts of ANEXO B of the national NFS-e).
  module ServiceItemUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'service_items.json')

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

    # Normalizes a subitem to its bare 4 digits when it is in the list; the
    # item may come without its leading zero, the subitem has 2 digits.
    #
    # @private
    def self.normalize(value)
      raw = read_value(value)
      return nil if raw.nil?
      return nil unless raw.match?(%r{\A\d{1,2}[\s.\-/]*\d{2}\z})

      code = raw.gsub(/\D/, '').rjust(4, '0')
      code if load_data.key?(code)
    end

    private_class_method :normalize

    # Checks whether a value is a subitem in force of the LC 116/2003 list.
    #
    # Item headings, the vetoed subitems and the 6-digit national codes are
    # rejected.
    #
    # @param value [String, Numeric]
    # @return [Boolean]
    def self.is_valid(value)
      !normalize(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Looks a subitem up and returns its code, as the law prints it, and its
    # description.
    #
    # @param value [String, Numeric]
    # @return [Hash, nil]
    #
    # @example
    #   ServiceItemUtils.get('0102') #=> { code: '1.02', description: 'Programação.' }
    def self.get(value)
      code = normalize(value)
      code && { code: "#{code[0, 2].to_i}.#{code[2, 2]}", description: load_data[code] }
    end
  end
end
