module BrazilianUtils
  # Utilities for the Inscrição Estadual (IE), the state-level tax
  # registration number.
  #
  # `is_valid` has two forms: with a Hash it applies the format and the
  # check-digit rule each state publishes (SINTEGRA); with a value and a UF it
  # is a *structural-only* check of the number of digits.
  module IEUtils
    # State (UF) -> accepted digit-count(s) after stripping mask
    # characters ({space, '.', '-', '/'}).
    DIGIT_COUNTS = {
      'AC' => [13],
      'AL' => [9],
      'AM' => [9],
      'AP' => [9],
      'BA' => [8, 9],
      'CE' => [9],
      'DF' => [13],
      'ES' => [9],
      'GO' => [9],
      'MA' => [9],
      'MG' => [13],
      'MS' => [9],
      'MT' => [11],
      'PA' => [9],
      'PB' => [9],
      'PE' => [9, 14],
      'PI' => [9],
      'PR' => [10],
      'RJ' => [8],
      'RN' => [9, 10],
      'RO' => [9, 14],
      'RR' => [9],
      'RS' => [10],
      'SC' => [9],
      'SE' => [9],
      'SP' => [12],
      'TO' => [9, 11]
    }.freeze

    # Checks an Inscrição Estadual.
    #
    # With a Hash, the rule of the state is applied in full, prefixes and check
    # digits included. With a value and a UF only the *structure* is checked:
    # whether the cleaned length is one of the digit counts of the UF.
    #
    # @param value [Hash, String, Integer] `{ value:, stateCode: }` for the full
    #   check, or the IE for the structural one, bare or separated by any mix
    #   of space, `.`, `-` or `/`. For São Paulo, a value starting with
    #   `P`/`p` (a produtor rural registration) is accepted.
    # @param state [String, nil] The two-letter UF code (case-insensitive) of
    #   the structural form.
    # @return [Boolean] false for an unknown UF or empty/invalid input.
    #
    # @example
    #   is_valid(value: '110.042.490.114', stateCode: 'SP') #=> true
    #   is_valid(value: '110.042.490.115', stateCode: 'SP') #=> false
    #   is_valid('110.042.490.115', 'SP')                   #=> true (length only)
    def self.is_valid(value = nil, state = nil)
      if value.is_a?(Hash)
        return valid_registration?(value[:value] || value['value'], value[:stateCode] || value['stateCode'])
      end

      return false unless value.is_a?(String) || value.is_a?(Integer)

      uf = state.to_s.strip.upcase
      counts = DIGIT_COUNTS[uf]
      return false unless counts

      raw = value.to_s.strip
      return false if raw.empty?

      cleaned = raw.gsub(%r{[\s.\-/]}, '')
      return false if cleaned.empty?

      if uf == 'SP' && cleaned.start_with?('P', 'p')
        return cleaned.length == 13
      end

      return false unless cleaned.match?(/\A\d+\z/)

      counts.include?(cleaned.length)
    end

    class << self
      alias valid? is_valid
    end

    # States whose IE has 9 digits, the last one a modulus 11 check digit
    # (weights 9 to 2), and the prefixes each one accepts (nil for any).
    SIMPLE_STATES = {
      'AL' => %w[24],
      'AM' => nil,
      'CE' => nil,
      'ES' => nil,
      'MA' => %w[12],
      'MS' => %w[28 50],
      'PA' => %w[15 75 76 77 78 79],
      'PB' => nil,
      'PI' => nil,
      'SC' => nil,
      'SE' => nil
    }.freeze

    GO_PREFIXES = %w[10 11 15 20 21 22 23 24 25 26 27 28 29].freeze
    PE_LEGACY_WEIGHTS = [5, 4, 3, 2, 1, 9, 8, 7, 6, 5, 4, 3, 2].freeze
    SP_FIRST_WEIGHTS = [1, 3, 4, 5, 6, 7, 8, 10].freeze
    SP_SECOND_WEIGHTS = [3, 2, 10, 9, 8, 7, 6, 5, 4, 3, 2].freeze
    private_constant :SIMPLE_STATES, :GO_PREFIXES, :PE_LEGACY_WEIGHTS, :SP_FIRST_WEIGHTS, :SP_SECOND_WEIGHTS

    # Applies the published rule of a state. Punctuation is ignored, and so
    # are letters in every state but São Paulo.
    #
    # @private
    def self.valid_registration?(value, state_code)
      return false unless value.is_a?(String) && state_code.is_a?(String)

      uf = state_code.strip.upcase
      return valid_sp?(value.gsub(/[^0-9A-Za-z]/, '').upcase) if uf == 'SP'

      ie = value.gsub(/\D/, '')
      if SIMPLE_STATES.key?(uf)
        return false if uf == 'AL' && !%w[0 3 5 7 8].include?(ie[2])

        return valid_simple?(ie, SIMPLE_STATES[uf])
      end

      case uf
      when 'AC' then valid_ac_df?(ie, %w[01])
      when 'DF' then valid_ac_df?(ie, %w[07 08])
      when 'AP' then valid_ap?(ie)
      when 'BA' then valid_ba?(ie)
      when 'GO' then valid_go?(ie)
      when 'MG' then valid_mg?(ie)
      when 'MT' then valid_mt?(ie)
      when 'PE' then valid_pe?(ie)
      when 'PR' then valid_pr?(ie)
      when 'RJ' then ie.length == 8 && ie[7].to_i == mod11_digit(cyclic_sum(ie[0, 7], 2, 7))
      when 'RN' then valid_rn?(ie)
      when 'RO' then valid_ro?(ie)
      when 'RR' then valid_rr?(ie)
      when 'RS' then ie.length == 10 && ie[9].to_i == mod11_digit(cyclic_sum(ie[0, 9], 2, 9))
      when 'TO' then valid_to?(ie)
      else false
      end
    end

    # Weighted sum with weights descending from `start`; past 2 they restart
    # at `restart`, when given.
    #
    # @private
    def self.cyclic_sum(digits, start, restart = nil)
      weight = start
      digits.each_char.sum do |digit|
        product = digit.to_i * weight
        weight -= 1
        weight = restart if restart && weight == 1
        product
      end
    end

    # @private
    def self.listed_sum(digits, weights)
      digits.each_char.with_index.sum { |digit, i| digit.to_i * weights[i] }
    end

    # Complement to the modulus; 0 when it has two digits.
    #
    # @private
    def self.mod11_digit(sum, modulus = 11)
      digit = modulus - (sum % modulus)
      digit >= 10 ? 0 : digit
    end

    # @private
    def self.valid_simple?(ie, prefixes)
      return false unless ie.length == 9
      return false unless prefixes.nil? || prefixes.include?(ie[0, 2])

      ie[8].to_i == mod11_digit(cyclic_sum(ie[0, 8], 9))
    end

    # @private
    def self.valid_ac_df?(ie, prefixes)
      return false unless ie.length == 13 && prefixes.include?(ie[0, 2])

      first = mod11_digit(cyclic_sum(ie[0, 11], 4, 9))
      second = mod11_digit(cyclic_sum("#{ie[0, 11]}#{first}", 5, 9))
      ie[11, 2] == "#{first}#{second}"
    end

    # @private
    def self.valid_ap?(ie)
      return false unless ie.length == 9 && ie.start_with?('03')

      extra, eleven = case ie[0, 8].to_i
                      when 3_000_001..3_017_000 then [5, 0]
                      when 3_017_001..3_019_022 then [9, 1]
                      else [0, 0]
                      end
      digit = 11 - ((extra + cyclic_sum(ie[0, 8], 9)) % 11)
      digit = 0 if digit == 10
      digit = eleven if digit == 11
      ie[8].to_i == digit
    end

    # The modulus depends on the first digit (8 digits) or the second (9).
    #
    # @private
    def self.valid_ba?(ie)
      return false unless [8, 9].include?(ie.length)

      modulus = %w[6 7 9].include?(ie[ie.length - 8]) ? 11 : 10
      body = ie[0..-3]
      second = mod11_digit(cyclic_sum(body, body.length + 1), modulus)
      first = mod11_digit(cyclic_sum("#{body}#{second}", body.length + 2), modulus)
      ie[-2, 2] == "#{first}#{second}"
    end

    # @private
    def self.valid_go?(ie)
      return false unless ie.length == 9 && GO_PREFIXES.include?(ie[0, 2])

      body = ie[0, 8].to_i
      return %w[0 1].include?(ie[8]) if body == 11_094_402

      rest = cyclic_sum(ie[0, 8], 9) % 11
      digit = case rest
              when 0 then 0
              when 1 then body.between?(10_103_105, 10_119_997) ? 1 : 0
              else 11 - rest
              end
      ie[8].to_i == digit
    end

    # @private
    def self.valid_mg?(ie)
      return false unless ie.length == 13

      sum = "#{ie[0, 3]}0#{ie[3, 8]}".each_char.with_index.sum { |digit, i| (digit.to_i * (i.even? ? 1 : 2)).digits.sum }
      first = -sum % 10
      second = mod11_digit(cyclic_sum("#{ie[0, 11]}#{first}", 3, 11))
      ie[11, 2] == "#{first}#{second}"
    end

    # @private
    def self.valid_mt?(ie)
      return false unless [9, 11].include?(ie.length)

      padded = ie.rjust(11, '0')
      padded[10].to_i == mod11_digit(cyclic_sum(padded[0, 10], 3, 9))
    end

    # The 9-digit eFisco number or the old 14-digit CACEPE one.
    #
    # @private
    def self.valid_pe?(ie)
      if ie.length == 14
        digit = 11 - (listed_sum(ie[0, 13], PE_LEGACY_WEIGHTS) % 11)
        return ie[13].to_i == digit % 10
      end
      return false unless ie.length == 9

      first = mod11_digit(cyclic_sum(ie[0, 7], 8))
      second = mod11_digit(cyclic_sum("#{ie[0, 7]}#{first}", 9))
      ie[7, 2] == "#{first}#{second}"
    end

    # @private
    def self.valid_pr?(ie)
      return false unless ie.length == 10

      first = mod11_digit(cyclic_sum(ie[0, 8], 3, 7))
      second = mod11_digit(cyclic_sum("#{ie[0, 8]}#{first}", 4, 7))
      ie[8, 2] == "#{first}#{second}"
    end

    # @private
    def self.valid_rn?(ie)
      return false unless [9, 10].include?(ie.length) && ie.start_with?('20')

      ie[-1].to_i == mod11_digit(cyclic_sum(ie[0..-2], ie.length))
    end

    # @private
    def self.valid_ro?(ie)
      return false unless ie.length == 14

      ie[13].to_i == (11 - (cyclic_sum(ie[0, 13], 6, 9) % 11)) % 10
    end

    # @private
    def self.valid_rr?(ie)
      return false unless ie.length == 9 && ie.start_with?('24')

      ie[8].to_i == listed_sum(ie[0, 8], [*1..8]) % 9
    end

    # A company has 12 digits; a produtor rural has `P0` and 11 digits.
    #
    # @private
    def self.valid_sp?(ie)
      return ie[9].to_i == sp_digit(ie[1, 8], SP_FIRST_WEIGHTS) if ie.match?(/\AP0\d{11}\z/)
      return false unless ie.match?(/\A\d{12}\z/)

      ie[8].to_i == sp_digit(ie[0, 8], SP_FIRST_WEIGHTS) && ie[11].to_i == sp_digit(ie[0, 11], SP_SECOND_WEIGHTS)
    end

    # @private
    def self.sp_digit(digits, weights)
      listed_sum(digits, weights) % 11 % 10
    end

    # The 9-digit form or the old 11-digit one, whose type (3rd and 4th
    # digits) is left out of the sum.
    #
    # @private
    def self.valid_to?(ie)
      case ie.length
      when 9 then valid_simple?(ie, nil)
      when 11 then %w[01 02 03 99].include?(ie[2, 2]) && valid_simple?(ie[0, 2] + ie[4, 7], nil)
      else false
      end
    end

    private_class_method :valid_registration?, :cyclic_sum, :listed_sum, :mod11_digit, :valid_simple?,
                         :valid_ac_df?, :valid_ap?, :valid_ba?, :valid_go?, :valid_mg?, :valid_mt?,
                         :valid_pe?, :valid_pr?, :valid_rn?, :valid_ro?, :valid_rr?, :valid_sp?,
                         :sp_digit, :valid_to?
  end
end
