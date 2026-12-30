require 'json'

module BrazilianUtils
  # Utilities for the CBO (Classificação Brasileira de Ocupações) 2002
  # occupation table (6-digit "ocupação" granularity).
  module CBOUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cbo.json')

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
      return nil if value.nil?
      return value.to_s.rjust(6, '0') if value.is_a?(Integer)
      return nil unless value.is_a?(String)

      raw = value.strip
      return raw.rjust(6, '0') if raw.match?(/\A\d+\z/)

      m = raw.match(%r{\A(\d{4})[\s.\-/]*(\d{2})\z})
      m && "#{m[1]}#{m[2]}"
    end

    private_class_method :normalize

    # Largest integer read as a code (2**53 - 1), the limit every
    # Brazilian Utils library shares; a larger one is never a code.
    MAX_INTEGER = 9_007_199_254_740_991
    private_constant :MAX_INTEGER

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

    # Checks whether a CBO code exists in the official table.
    #
    # @param value [String, Numeric]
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
    # @param value [String, Numeric]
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
    # @param value [String, Numeric]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 6 digits.
    # @return [String]
    #
    # @example
    #   CBOUtils.format('212405') #=> '2124-05'
    def self.format(value, options = {})
      return '' unless value.is_a?(String) || (value.is_a?(Integer) && value.between?(0, MAX_INTEGER))

      digits = value.to_s.gsub(/\D/, '')
      return '' if digits.empty?

      digits = digits.rjust(6, '0') if option(options, :pad)
      apply_mask(digits, [4, 2], ['-'])
    end

    # Removes CBO formatting and keeps only digits, capped to 6 digits
    # (nothing is left-padded).
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String) || value.is_a?(Integer)

      value.to_s.gsub(/\D/, '')[0, 6]
    end
  end
end
