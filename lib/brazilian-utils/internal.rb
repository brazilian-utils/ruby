module BrazilianUtils
  # Helpers shared by the utilities. Not part of the public API: it may change
  # in any release.
  #
  # @api private
  module Internal
    # The biggest number read as a code, the same limit in every
    # brazilian-utils library.
    MAX_INTEGER = 9_007_199_254_740_991

    # The UFs.
    STATE_CODES = %w[
      AC AL AM AP BA CE DF ES GO MA MG MS MT PA PB PE PI PR RJ RN RO RR RS SC SE SP TO
    ].freeze

    # Zero or more of the characters accepted between the groups of a code.
    SEPARATORS = '[[:space:].\-/]*'.freeze

    # Whether a value can be read as a code: a string or a non-negative integer.
    def self.code?(value)
      value.is_a?(String) || (value.is_a?(Integer) && value.between?(0, MAX_INTEGER))
    end

    # The digits of a code, or an empty string for a value that is not one.
    def self.digits(value)
      code?(value) ? value.to_s.gsub(/\D/, '') : ''
    end

    # The value without the separators `{space, ".", "-", "/"}`.
    def self.strip_separators(value)
      value.to_s.gsub(%r{[[:space:].\-/]}, '')
    end

    # The value without the whitespace around it.
    def self.trim(value)
      value.to_s.gsub(/\A[[:space:]]+|[[:space:]]+\z/, '')
    end

    # A Regexp for groups of digits, written with or without separators between
    # them: `layout(3, 3, 3, 2)` matches a CPF.
    def self.layout(*sizes)
      /\A#{sizes.map { |size| "\\d{#{size}}" }.join(SEPARATORS)}\z/
    end

    # Applies a mask as far as the digits go. `0` in the pattern shows a digit
    # and `*` hides it; `pad` left-pads the digits with zeros to the whole mask.
    def self.mask(digits, pattern, pad = false)
      return '' if digits.empty?

      digits = digits.rjust(pattern.count('0*'), '0') if pad
      position = 0
      pattern.each_char.with_object(+'') do |char, result|
        break result if position >= digits.length

        result << (char == '0' ? digits[position] : char)
        position += 1 if '0*'.include?(char)
      end
    end

    # Reads an option given with a symbol or a string as the key.
    def self.option(options, name)
      return nil unless options.is_a?(Hash)

      options.key?(name) ? options[name] : options[name.to_s]
    end
  end
  private_constant :Internal
end
