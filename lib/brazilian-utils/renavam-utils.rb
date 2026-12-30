require_relative 'internal'

module BrazilianUtils
  # Utilities for validating Brazilian RENAVAM numbers.
  #
  # RENAVAM (Registro Nacional de Veículos Automotores) is an 11-digit
  # identification number for motor vehicles in Brazil.
  #
  # The last digit is a verification digit calculated from the first 10 digits.
  module RENAVAMUtils
    # Weights used for verification digit calculation
    # Applied to the first 10 digits in reverse order
    DV_WEIGHTS = [2, 3, 4, 5, 6, 7, 8, 9, 2, 3].freeze

    # Validates the Brazilian vehicle registration number (RENAVAM).
    #
    # A valid RENAVAM consists of exactly 11 digits, with the last digit as
    # a verification digit calculated from the previous 10 digits. The old
    # 9-digit number is read with two zeros on the left.
    #
    # @param renavam [String, Integer] The RENAVAM to be validated, with or
    #   without separators
    #
    # @return [Boolean] True if the RENAVAM is valid, false otherwise
    #
    # @example
    #   is_valid_renavam("86769597308")   #=> true
    #   is_valid_renavam("8676959730-8")  #=> true
    #   is_valid_renavam("12345678901")   #=> false
    #   is_valid_renavam("1234567890a")   #=> false (contains letter)
    #   is_valid_renavam("12345678")      #=> false (wrong length)
    def self.is_valid_renavam(renavam)
      return false unless Internal.code?(renavam)

      digits = Internal.strip_separators(renavam)
      return false unless digits.match?(/\A(?:\d{9}|\d{11})\z/)

      digits = digits.rjust(11, '0')
      return false if digits.chars.uniq.length == 1

      calculate_renavam_dv(digits) == digits[-1].to_i
    end

    # Alias for is_valid_renavam
    class << self
      alias is_valid is_valid_renavam
      alias valid? is_valid_renavam
    end

    # Sums the weighted digits of a RENAVAM.
    #
    # Takes the first 10 digits, reverses them, multiplies each by the
    # corresponding weight, and returns the sum.
    #
    # @param renavam [String] The RENAVAM string
    #
    # @return [Integer] The sum of weighted digits
    #
    # @private
    def self.sum_weighted_digits(renavam)
      base_digits = renavam[0..9].reverse.chars.map(&:to_i)
      base_digits.zip(DV_WEIGHTS).sum { |digit, weight| digit * weight }
    end

    private_class_method :sum_weighted_digits

    # Calculates the verification digit for a RENAVAM.
    #
    # Algorithm:
    # 1. Sum the weighted digits (first 10 digits reversed, multiplied by weights)
    # 2. Calculate: 11 - (sum % 11)
    # 3. If result >= 10, return 0, otherwise return the result
    #
    # @param renavam [String] The RENAVAM string
    #
    # @return [Integer] The verification digit (0-9)
    #
    # @private
    def self.calculate_renavam_dv(renavam)
      weighted_sum = sum_weighted_digits(renavam)
      dv = 11 - (weighted_sum % 11)
      dv >= 10 ? 0 : dv
    end

    private_class_method :calculate_renavam_dv

    # Generates a valid random RENAVAM (11 digits: 10 base digits plus the
    # check digit), unformatted.
    #
    # @return [String]
    def self.generate
      loop do
        base = 10.times.map { rand(0..9) }.join
        next if base.chars.uniq.length == 1

        renavam = base + calculate_renavam_dv(base).to_s
        return renavam if is_valid_renavam(renavam)
      end
    end
  end
end
