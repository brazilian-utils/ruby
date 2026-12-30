require_relative 'bank-utils'

module BrazilianUtils
  # Utilities for validating Brazilian bank accounts (bank code, agency,
  # account and check digit).
  #
  # Banco do Brasil, Santander, Banrisul, Caixa, Bradesco, Nubank, Itaú,
  # HSBC/Kirton and Citibank have the check digit rule of the bank; the banks
  # in {STRUCTURE_ONLY_BANKS} publish none and only have their structure
  # checked; any other one goes through a generic modulus 10 / modulus 11.
  #
  # @note An account of one of those 9 banks that only passes the generic
  #   check, or whose digit is a literal `X` or `P`, is still accepted, as it
  #   was before the rules of the banks were added.
  module BankAccountUtils
    # Digit counts of the agency and of the account of each bank with its own
    # check digit rule.
    BANK_LENGTHS = {
      '001' => [4..5, 8..10],  # Banco do Brasil
      '033' => [4..4, 8..8],   # Santander
      '041' => [4..4, 9..9],   # Banrisul
      '104' => [4..4, 11..12], # Caixa
      '237' => [4..4, 7..7],   # Bradesco
      '260' => [4..4, 5..13],  # Nubank
      '341' => [4..4, 5..5],   # Itaú
      '399' => [4..4, 6..6],   # HSBC/Kirton
      '745' => [4..4, 10..10]  # Citibank
    }.freeze

    # Banks whose check digit rule is not public.
    STRUCTURE_ONLY_BANKS = %w[
      077 085 102 136 197 208 212 290 318 323 336 380 403 623 655 707 748 756
    ].freeze

    # Banks with a rule that this module only knows by it: they were not in
    # the bank table when the generic check applied to every bank.
    STRICT_BANKS = %w[102 197 260 290 323 336 380 399 403 623 655].freeze

    SANTANDER_WEIGHTS = [9, 7, 3, 1, 0, 0, 9, 7, 1, 3, 1, 9, 7, 3].freeze
    BANRISUL_WEIGHTS = [3, 2, 4, 7, 6, 5, 4, 3, 2].freeze
    HSBC_WEIGHTS = [8, 9, 2, 3, 4, 5, 6, 7, 8, 9].freeze
    CITIBANK_WEIGHTS = [11, 10, 9, 8, 7, 6, 5, 4, 3, 2].freeze

    # Tables of the Verhoeff algorithm (Nubank).
    VERHOEFF_MULTIPLICATION = %w[
      0123456789 1234067895 2340178956 3401289567 4012395678
      5987604321 6598710432 7659821043 8765932104 9876543210
    ].freeze
    VERHOEFF_PERMUTATION = %w[
      0123456789 1576283094 5803796142 8916043527 9453126870 4286573901 2793806415 7046913258
    ].freeze
    VERHOEFF_INVERSE = '0432156789'
    private_constant :BANK_LENGTHS, :STRICT_BANKS, :SANTANDER_WEIGHTS, :BANRISUL_WEIGHTS, :HSBC_WEIGHTS, :CITIBANK_WEIGHTS,
                     :VERHOEFF_MULTIPLICATION, :VERHOEFF_PERMUTATION, :VERHOEFF_INVERSE

    # @private
    def self.mod10_digit(digits)
      sum = 0
      digits.reverse.each_char.with_index do |ch, i|
        d = ch.to_i
        d *= 2 if i.even?
        d -= 9 if d > 9
        sum += d
      end
      (10 - (sum % 10)) % 10
    end

    private_class_method :mod10_digit

    # @private
    def self.mod11_digit(digits)
      weights = [2, 3, 4, 5, 6, 7, 8, 9]
      sum = 0
      digits.reverse.each_char.with_index do |ch, i|
        sum += ch.to_i * weights[i % weights.length]
      end
      rest = 11 - (sum % 11)
      rest >= 10 ? 0 : rest
    end

    private_class_method :mod11_digit

    # Validates a Brazilian bank account.
    #
    # @param params [Hash] `:bankCode` (3 digits), `:agency` (1-5 digits),
    #   `:account` (1-13 digits) and `:digit` (1-2 characters, or the
    #   literal `X`/`P` used by some banks), all strings.
    # @return [Boolean]
    def self.is_valid(params)
      return false unless params.is_a?(Hash)

      bank_code = params[:bankCode] || params['bankCode']
      agency = params[:agency] || params['agency']
      account = params[:account] || params['account']
      digit = params[:digit] || params['digit']

      return false unless [bank_code, agency, account, digit].all? { |v| v.is_a?(String) }
      return true if valid_for_bank?(bank_code, agency, account, digit)

      return false if STRICT_BANKS.include?(bank_code)
      return false unless bank_code.length == 3 && BankUtils.get_by_code(bank_code)
      return false unless agency.match?(/\A\d{1,5}\z/)
      return false unless account.match?(/\A\d{1,13}\z/)
      return false unless digit.match?(/\A[0-9A-Za-z]{1,2}\z/)

      digit_upcase = digit.upcase
      return true if %w[X P].include?(digit_upcase) && digit.length == 1

      return false unless digit.match?(/\A\d{1,2}\z/)

      if digit.length == 2
        first_ok = digit[0].to_i == mod10_digit(account)
        second_ok = digit[1].to_i == mod11_digit(account + digit[0])
        first_ok && second_ok
      else
        digit.to_i == mod10_digit(account) || digit.to_i == mod11_digit(account)
      end
    end

    class << self
      alias valid? is_valid
    end

    # Applies the rule of the bank to the digits of the fields; the mask of
    # the agency, of the account and of the check digit is ignored.
    #
    # @private
    def self.valid_for_bank?(bank_code, agency, account, digit)
      bank_code, agency, account = [bank_code, agency, account].map { |field| field.gsub(/\D/, '') }
      digit = digit.upcase.gsub(/[^\dPX]/, '')
      return false unless bank_code.length == 3 && BankUtils.get_by_code(bank_code)

      agency_range, account_range = BANK_LENGTHS[bank_code] || [1..5, 1..13]
      return false unless agency_range.cover?(agency.length) && account_range.cover?(account.length)
      return bank_digits(bank_code, agency, account).include?(digit) if BANK_LENGTHS.key?(bank_code)
      return digit.match?(/\A\d\z/) if STRUCTURE_ONLY_BANKS.include?(bank_code)

      generic_digits(account).include?(digit)
    end

    # Check digits a bank accepts for an account.
    #
    # @private
    def self.bank_digits(bank_code, agency, account)
      case bank_code
      when '001' then [bank_mod11(account, ten: 'X')]
      when '033' then [(-santander_sum("#{agency}00#{account}") % 10).to_s]
      when '041' then [banrisul_digit(account)]
      when '104' then caixa_digits(agency, account)
      when '237' then [bank_mod11(account, max_weight: 7, ten: 'P')]
      when '260' then [verhoeff_digit(account)]
      when '341' then [mod10_digit(agency + account).to_s]
      when '399' then [(weighted_sum(agency + account, HSBC_WEIGHTS) % 11 % 10).to_s]
      when '745' then [citibank_digit(account)]
      end
    end

    # @private
    def self.generic_digits(account)
      first = mod10_digit(account)
      sum = cyclic_sum(account)
      [
        first.to_s,
        mod11_digit(account).to_s,
        (sum % 11 < 2 ? 1 : 11 - sum % 11).to_s,
        "#{first}#{bank_mod11("#{account}#{first}", ten: '0')}"
      ]
    end

    # @private
    def self.weighted_sum(digits, weights)
      digits.each_char.with_index.sum { |digit, i| digit.to_i * weights[i] }
    end

    # Weights 2 to `max_weight`, from right to left.
    #
    # @private
    def self.cyclic_sum(digits, max_weight = 9)
      digits.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (2 + i % (max_weight - 1)) }
    end

    # Modulus 11 where a remainder of 0 gives 0 and a digit of 10 is written
    # as `ten`.
    #
    # @private
    def self.bank_mod11(digits, ten:, max_weight: 9)
      remainder = cyclic_sum(digits, max_weight) % 11
      return '0' if remainder.zero?

      remainder == 1 ? ten : (11 - remainder).to_s
    end

    # Only the units of each product are added.
    #
    # @private
    def self.santander_sum(digits)
      digits.each_char.with_index.sum { |digit, i| digit.to_i * SANTANDER_WEIGHTS[i] % 10 }
    end

    # @private
    def self.banrisul_digit(account)
      remainder = weighted_sum(account, BANRISUL_WEIGHTS) % 11
      { 0 => '0', 1 => '6' }.fetch(remainder) { (11 - remainder).to_s }
    end

    # An account of 12 digits may have the digit with or without the agency.
    #
    # @private
    def self.caixa_digits(agency, account)
      digits = [bank_mod11(agency + account, ten: '0')]
      digits << bank_mod11(account, ten: '0') if account.length == 12
      digits
    end

    # @private
    def self.citibank_digit(account)
      remainder = weighted_sum(account, CITIBANK_WEIGHTS) % 11
      (remainder < 2 ? 0 : 11 - remainder).to_s
    end

    # Verhoeff over the account without its leading zeros.
    #
    # @private
    def self.verhoeff_digit(account)
      base = account.sub(/\A0+(?=\d)/, '')
      checksum = base.reverse.each_char.with_index(1).reduce(0) do |sum, (digit, position)|
        VERHOEFF_MULTIPLICATION[sum][VERHOEFF_PERMUTATION[position % 8][digit.to_i].to_i].to_i
      end
      VERHOEFF_INVERSE[checksum]
    end

    private_class_method :valid_for_bank?, :bank_digits, :generic_digits, :weighted_sum, :cyclic_sum,
                         :bank_mod11, :santander_sum, :banrisul_digit, :caixa_digits, :citibank_digit,
                         :verhoeff_digit
  end
end
