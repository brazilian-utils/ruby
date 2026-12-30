require 'json'

module BrazilianUtils
  # Utilities for the NBS 2.0 (Nomenclatura Brasileira de Serviços) table
  # published by the MDIC (Portarias Conjuntas RFB/SCS 1.429/2018 and
  # 2.000/2018). Only complete 9-digit codes are included.
  module NBSUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'nbs.json')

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

    # Applies a progressive mask to a digits-only string: a separator only
    # appears once a digit follows it.
    #
    # @private
    def self.apply_mask(digits, group_sizes, separators)
      result = +''
      position = 0
      group_sizes.each_with_index do |size, index|
        chunk = digits[position, size].to_s
        break if chunk.empty?

        result << separators[index - 1] if index.positive?
        result << chunk
        position += size
      end
      result
    end

    private_class_method :apply_mask

    # @private
    def self.option(options, name)
      return nil unless options.is_a?(Hash)

      options.key?(name) ? options[name] : options[name.to_s]
    end

    private_class_method :option

    # Normalizes an NBS code to its bare 9 digits when it exists in the
    # table. Nothing is padded: every code starts with 1.
    #
    # @private
    def self.normalize(value)
      raw = read_value(value)
      return nil if raw.nil?
      return nil unless raw.match?(%r{\A\d[\s.\-/]*\d{4}[\s.\-/]*\d{2}[\s.\-/]*\d{2}\z})

      code = raw.gsub(/\D/, '')
      code if load_data.key?(code)
    end

    private_class_method :normalize

    # Checks whether an NBS code exists in the official table.
    #
    # @param value [String, Numeric]
    # @return [Boolean]
    def self.is_valid(value)
      !normalize(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Looks an NBS code up and returns its code and description.
    #
    # @param value [String, Numeric]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      code && { code: code, description: load_data[code] }
    end

    # Formats a NBS code as `N.NNNN.NN.NN`. The mask is progressive and only the
    # structure changes: the code is not looked up in the table.
    #
    # @param value [String, Numeric]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 9 digits.
    # @return [String]
    #
    # @example
    #   NBSUtils.format('101011100') #=> '1.0101.11.00'
    def self.format(value, options = {})
      digits = read_value(value).to_s.gsub(/\D/, '')
      return '' if digits.empty?

      digits = digits.rjust(9, '0') if option(options, :pad)
      apply_mask(digits, [1, 4, 2, 2], ['.', '.', '.'])
    end

    # Removes NBS formatting and keeps only digits, capped to 9 digits
    # (nothing is padded).
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      read_value(value).to_s.gsub(/\D/, '')[0, 9]
    end
  end
end
