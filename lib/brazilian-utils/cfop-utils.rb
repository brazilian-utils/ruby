require 'json'

module BrazilianUtils
  # Utilities for the CFOP (Código Fiscal de Operações e Prestações) table,
  # the consolidated Anexo II of Convênio SINIEF s/nº 1970 in force. Only
  # operable codes are included (group/subgroup headings are excluded).
  module CFOPUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cfop.json')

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
      return nil if value.nil?
      return nil unless value.is_a?(String) || value.is_a?(Integer)

      raw = value.to_s.strip
      return raw if raw.match?(/\A\d{4}\z/)

      m = raw.match(%r{\A(\d)[\s.\-/]*(\d{3})\z})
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

    # Checks whether a CFOP code exists in the official table (group and
    # subgroup headings are not operable codes and are rejected).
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

    # Looks a CFOP code up and returns its code and description.
    #
    # @param value [String, Numeric]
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
    # @param value [String, Numeric]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 4 digits.
    # @return [String]
    #
    # @example
    #   CFOPUtils.format('5102') #=> '5.102'
    def self.format(value, options = {})
      return '' unless value.is_a?(String) || (value.is_a?(Integer) && value.between?(0, MAX_INTEGER))

      digits = value.to_s.gsub(/\D/, '')
      return '' if digits.empty?

      digits = digits.rjust(4, '0') if option(options, :pad)
      apply_mask(digits, [1, 3], ['.'])
    end

    # Removes CFOP formatting and keeps only digits, capped to 4 digits
    # (nothing is padded).
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String) || value.is_a?(Integer)

      value.to_s.gsub(/\D/, '')[0, 4]
    end
  end
end
