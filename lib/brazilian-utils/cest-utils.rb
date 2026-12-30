require 'json'

module BrazilianUtils
  # Utilities for the CEST (Código Especificador da Substituição Tributária),
  # the 7-digit codes of the annexes of Convênio ICMS 142/18.
  module CESTUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cest.json')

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

    # Normalizes a CEST to its bare 7 digits when it exists in the table:
    # bare digits are left-padded with zeros; the `NN.NNN.NN` groups may be
    # apart by spaces, dots, hyphens and slashes. nil for anything else.
    #
    # @private
    def self.normalize(value)
      raw = read_value(value)
      return nil if raw.nil?

      raw = raw.rjust(7, '0') if raw.match?(/\A\d+\z/)
      return nil unless raw.match?(%r{\A\d{2}[\s.\-/]*\d{3}[\s.\-/]*\d{2}\z})

      code = raw.gsub(/\D/, '')
      code if load_data['codes'].key?(code)
    end

    private_class_method :normalize

    # Checks whether a CEST exists in the official table.
    #
    # @param value [String, Numeric]
    # @return [Boolean]
    def self.is_valid(value)
      !normalize(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Looks a CEST up and returns its code, description and segment name.
    #
    # @param value [String, Numeric]
    # @return [Hash, nil]
    def self.get(value)
      code = normalize(value)
      return nil unless code

      {
        code: code,
        description: load_data['codes'][code],
        segment: load_data['segments'][code[0, 2]]
      }
    end

    # Formats a CEST as `NN.NNN.NN`. The mask is progressive and only the
    # structure changes: the code is not looked up in the table.
    #
    # @param value [String, Numeric]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 7 digits.
    # @return [String]
    #
    # @example
    #   CESTUtils.format('0100100') #=> '01.001.00'
    def self.format(value, options = {})
      digits = read_value(value).to_s.gsub(/\D/, '')
      return '' if digits.empty?

      digits = digits.rjust(7, '0') if option(options, :pad)
      apply_mask(digits, [2, 3, 2], ['.', '.'])
    end

    # Removes CEST formatting and keeps only digits, capped to 7 digits
    # (nothing is padded).
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      read_value(value).to_s.gsub(/\D/, '')[0, 7]
    end
  end
end
