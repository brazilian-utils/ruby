# frozen_string_literal: true

require 'date'

module BrazilianUtils
  module BoletoUtils
    # Base date of the fator de vencimento (factor 0), and the length of a
    # cycle: the factor goes from 1000 to 9999 and restarted at 1000 on
    # 2025-02-22 (FEBRABAN).
    FATOR_VENCIMENTO_OLD_EPOCH = Date.new(1997, 10, 7)
    FATOR_VENCIMENTO_CYCLE_GAP_DAYS = 9000

    # Days around the reference date in which the date of a factor is looked
    # for, as FEBRABAN recommends.
    FATOR_VENCIMENTO_RANGE = (-3000..5500).freeze

    # Start of a boleto whose beneficiary bank has no COMPE code: the ISPB
    # comes in the last positions of the amount field.
    ISPB_PREFIX = '9880'
    private_constant :FATOR_VENCIMENTO_RANGE, :ISPB_PREFIX
    # Every Digitable Line from Boleto has exactly 47 characters
    DIGITABLE_LINE_LENGTH = 47

    # Positions to convert digitable line to boleto
    DIGITABLE_LINE_TO_BOLETO_CONVERT_POSITIONS = [
      { start: 0, end: 4 },
      { start: 32, end: 47 },
      { start: 4, end: 9 },
      { start: 10, end: 20 },
      { start: 21, end: 31 }
    ].freeze

    # Partials to verify with mod10
    PARTIALS_TO_VERIFY_MOD10 = [
      { start: 0, end: 9, digit_index: 9 },
      { start: 10, end: 20, digit_index: 20 },
      { start: 21, end: 31, digit_index: 31 }
    ].freeze

    # Mod10 weights
    MOD10_WEIGHTS = [2, 1].freeze

    # Check digit mod11 position
    CHECK_DIGIT_MOD11_POSITION = 4

    # Mod11 weights configuration
    MOD11_WEIGHTS = {
      initial: 2,
      end: 9,
      increment: 1
    }.freeze

    class << self
      # Validates a boleto: the 47-digit digitable line of a boleto de
      # cobrança, the 48-digit one of a boleto de arrecadação (utility bills
      # and taxes), or the 44-digit bar code of either.
      #
      # @param digitable_line [String] The digitable line or bar code
      # @return [Boolean] true if valid, false otherwise
      def is_valid(digitable_line)
        return false unless digitable_line.is_a?(String)
        return true if read_arrecadacao(digitable_line) || valid_barcode?(digitable_line)

        # Extract only numbers from the input
        digitable_line_numbers = extract_only_numbers(digitable_line)

        return false unless valid_length?(digitable_line_numbers)
        return false unless validate_digitable_line_partials(digitable_line_numbers)

        validate_mod11_check_digit(digitable_line_numbers)
      end

      # Alias for is_valid
      alias valid? is_valid

      # Removes boleto formatting and keeps only digits, capped to 47
      # digits (48 for a boleto de arrecadação, recognized by a leading
      # `8`).
      #
      # @param value [String, Integer]
      # @return [String]
      def parse(value)
        return '' unless value.is_a?(String) || value.is_a?(Integer)

        digits = value.to_s.gsub(/\D/, '')
        return '' if digits.empty?

        cap = digits[0] == '8' ? 48 : 47
        digits[0, cap]
      end

      # @private
      def apply_mask(digits, group_sizes, separators)
        chunks = []
        idx = 0
        group_sizes.each do |size|
          break if idx >= digits.length

          chunks << digits[idx, size]
          idx += size
        end
        chunks.each_with_index.map { |c, i| i.zero? ? c : "#{separators[i - 1]}#{c}" }.join
      end

      # Formats a boleto linha digitável with its printed mask.
      #
      # @param value [String, Integer]
      # @param options [Hash] `:pad` left-pads the value with zeros to the
      #   length of the pattern before masking.
      # @return [String]
      def format(value, options = {})
        digits = value.to_s.gsub(/\D/, '')
        pad = options[:pad] || options['pad']

        if pad
          # A bank code may start with 8 too: its line is complete with 47 digits
          target = digits[0] == '8' && digits.length != 47 ? 48 : 47
          digits = digits.rjust(target, '0')
        end

        return '' if digits.empty?

        if digits.length == 48 && digits[0] == '8'
          digits.chars.each_slice(12).map { |b| b.join }.map do |block|
            block.length > 11 ? "#{block[0, 11]}-#{block[11]}" : block
          end.join(' ')
        else
          apply_mask(digits, [5, 5, 5, 6, 5, 6, 1, 14], ['.', ' ', '.', ' ', '.', ' ', ' '])
        end
      end

      # Generates a valid random boleto number.
      #
      # @param params [Hash] `:type` set to `"arrecadacao"` generates a
      #   48-digit boleto de arrecadação instead of the default 47-digit
      #   cobrança bancária linha digitável.
      # @return [String]
      def generate(params = {})
        type = params[:type] || params['type']
        return generate_arrecadacao if type.to_s == 'arrecadacao'

        banco = sprintf('%03d', rand(1..999))
        moeda = '9'
        campo_livre = 25.times.map { rand(0..9) }.join
        fator_vencimento = sprintf('%04d', rand(1000..9999))
        valor = sprintf('%010d', rand(0..9_999_999_999))

        campo1_free = campo_livre[0, 5]
        campo2 = campo_livre[5, 10]
        campo3 = campo_livre[15, 10]

        campo1 = "#{banco}#{moeda}#{campo1_free}"
        dv1 = get_mod10(campo1)
        dv2 = get_mod10(campo2)
        dv3 = get_mod10(campo3)

        barcode_without_dv = "#{banco}#{moeda}#{fator_vencimento}#{valor}#{campo_livre}"
        dv_geral = get_mod11(barcode_without_dv)

        "#{campo1}#{dv1}#{campo2}#{dv2}#{campo3}#{dv3}#{dv_geral}#{fator_vencimento}#{valor}"
      end

      # Extracts the amount, due date and bank code from a boleto.
      #
      # @param value [String] The digitable line or bar code, as {is_valid}
      #   reads it.
      # @param options [Hash] `:referenceDate` resolves the cycle of the fator
      #   de vencimento as of that date (default: today).
      # @return [Hash, nil] `{ bankCode:, amount:, dueDate:, expirationDate: }`,
      #   with the amount in cents and nil dates when the boleto has no due
      #   date; `expirationDate` is `dueDate` under the name the other
      #   Brazilian Utils libraries use. A boleto with the bank code 988 also
      #   has `ispb:` and no amount. A boleto de arrecadação also has `type:`
      #   (`"arrecadacao"`), `segment:`, `value:` (the amount in reais) and
      #   `hasEffectiveValue:`, and an empty `bankCode`. nil if the boleto is
      #   invalid.
      def get_info(value, options = {})
        return nil unless is_valid(value)

        arrecadacao = read_arrecadacao(value)
        return arrecadacao if arrecadacao

        digits = extract_only_numbers(value)
        barcode = digits.length == DIGITABLE_LINE_LENGTH ? parse_digitable_line(digits) : digits
        reference_date = options[:referenceDate] || options['referenceDate'] if options.is_a?(Hash)
        reference_date = reference_date.respond_to?(:to_date) ? reference_date.to_date : Date.today
        due_date = resolve_due_date(barcode[5, 4].to_i, reference_date)

        info = { bankCode: barcode[0, 3], amount: barcode[9, 10].to_i, dueDate: due_date, expirationDate: due_date }
        info.merge!(amount: 0, ispb: barcode[11, 8]) if barcode.start_with?(ISPB_PREFIX)
        info
      end

      private

      # Date of a fator de vencimento: the one in the range around the
      # reference date, or else the closest one.
      #
      # @param factor [Integer]
      # @param reference_date [Date, Time]
      # @return [Date, nil] nil for a factor below 1000 (no due date)
      def resolve_due_date(factor, reference_date)
        return nil if factor < 1000

        first = FATOR_VENCIMENTO_OLD_EPOCH + factor
        cycle = [((reference_date - first) / FATOR_VENCIMENTO_CYCLE_GAP_DAYS).floor, 0].max
        candidates = [cycle, cycle + 1].map { |n| first + n * FATOR_VENCIMENTO_CYCLE_GAP_DAYS }
        candidates.find { |date| FATOR_VENCIMENTO_RANGE.cover?(date - reference_date) } ||
          candidates.min_by { |date| (date - reference_date).abs }
      end

      # Digits of a value written as digits with separators between them; nil
      # for anything else.
      #
      # @param value [String]
      # @return [String, nil]
      def read_digits(value)
        value.gsub(/\D/, '') if value.strip.match?(%r{\A\d+(?:[\s.\-/]+\d+)*\z})
      end

      # Validates the 44-digit bar code of a boleto de cobrança.
      #
      # @param value [String]
      # @return [Boolean]
      def valid_barcode?(value)
        digits = read_digits(value)
        return false unless digits&.length == 44 && digits[0] != '8'
        return false unless digits[3] == '9' || (digits.start_with?(ISPB_PREFIX) && digits[5, 6] == '000000')

        get_mod11(digits[0, 4] + digits[5..-1]) == digits[4].to_i
      end

      # Reads a boleto de arrecadação, digitable line or bar code. Its third
      # digit picks modulus 10 (6 and 7) or modulus 11 (8 and 9), and tells
      # whether the value is the effective one (6 and 8).
      #
      # @param value [String]
      # @return [Hash, nil] nil when it is not a valid one
      def read_arrecadacao(value)
        digits = read_digits(value)
        return nil unless digits&.start_with?('8') && [44, 48].include?(digits.length)

        line = digits.length == 48
        blocks = digits.scan(/.{12}/) if line
        barcode = line ? blocks.map { |block| block[0, 11] }.join : digits
        segment = barcode[1].to_i
        return nil unless segment.between?(1, 7) || segment == 9
        return nil unless arrecadacao_digit(barcode[0, 3] + barcode[4..-1], barcode[2]) == barcode[3].to_i
        return nil if line && blocks.any? { |block| arrecadacao_digit(block[0, 11], barcode[2]) != block[11].to_i }

        amount = barcode[4, 11].to_i
        {
          bankCode: '',
          amount: amount,
          dueDate: nil,
          expirationDate: nil,
          type: 'arrecadacao',
          segment: segment,
          value: amount / 100.0,
          hasEffectiveValue: %w[6 8].include?(barcode[2])
        }
      end

      # Check digit of the boleto de arrecadação.
      #
      # @param digits [String]
      # @param identifier [String] The third digit of the bar code
      # @return [Integer, nil] nil for an unknown identifier
      def arrecadacao_digit(digits, identifier)
        case identifier
        when '6', '7' then get_mod10(digits)
        when '8', '9'
          remainder = digits.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (2 + i % 8) } % 11
          remainder < 2 ? 0 : 11 - remainder
        end
      end

      # @return [String] The 48-digit line of a random boleto de arrecadação
      def generate_arrecadacao
        identifier = %w[6 7 8 9].sample
        head = "8#{rand(1..7)}#{identifier}"
        body = Array.new(40) { rand(10) }.join
        barcode = "#{head}#{arrecadacao_digit(head + body, identifier)}#{body}"
        barcode.scan(/.{11}/).map { |block| "#{block}#{arrecadacao_digit(block, identifier)}" }.join
      end

      # Extract only numeric characters from a string.
      #
      # @param str [String] The input string
      # @return [String] String containing only numeric characters
      def extract_only_numbers(str)
        return '' if str.nil?

        str.gsub(/\D/, '')
      end

      # Validates the string length.
      #
      # @param digitable_line [String] The digitable line to check
      # @return [Boolean] true if length is exactly 47, false otherwise
      def valid_length?(digitable_line)
        digitable_line.length == DIGITABLE_LINE_LENGTH
      end

      # Validates the digitable line partials using mod10.
      #
      # @param digitable_line [String] The digitable line to validate
      # @return [Boolean] true if all partials are valid, false otherwise
      def validate_digitable_line_partials(digitable_line)
        PARTIALS_TO_VERIFY_MOD10.all? do |partial|
          partial_str = digitable_line[partial[:start]...partial[:end]]
          mod10 = get_mod10(partial_str)
          digit = digitable_line[partial[:digit_index]].to_i
          digit == mod10
        end
      end

      # Calculate mod10 for a given partial string.
      #
      # @param partial [String] The partial string to calculate mod10 for
      # @return [Integer] The mod10 check digit
      def get_mod10(partial)
        sum = 0
        partial_reversed = partial.reverse

        partial_reversed.each_char.with_index do |char, index|
          partial_value = char.to_i
          weight = MOD10_WEIGHTS[index % 2]
          multiplier = partial_value * weight

          if multiplier > 9
            sum += 1 + (multiplier % 10)
          else
            sum += multiplier
          end
        end

        mod10 = sum % 10
        if mod10 > 0
          10 - mod10
        else
          0
        end
      end

      # Validates the mod11 check digit.
      #
      # @param digitable_line [String] The digitable line to validate
      # @return [Boolean] true if mod11 check digit is valid, false otherwise
      def validate_mod11_check_digit(digitable_line)
        parsed_digitable_line = parse_digitable_line(digitable_line)
        
        # Extract the value before and after the check digit position
        value = parsed_digitable_line[0...CHECK_DIGIT_MOD11_POSITION] +
                parsed_digitable_line[(CHECK_DIGIT_MOD11_POSITION + 1)..-1]
        
        mod11 = get_mod11(value)
        mod11_value = parsed_digitable_line[CHECK_DIGIT_MOD11_POSITION].to_i

        mod11_value == mod11
      end

      # Parse the digitable line by extracting specific positions.
      #
      # @param digitable_line [String] The digitable line to parse
      # @return [String] The parsed digitable line
      def parse_digitable_line(digitable_line)
        result = ''
        DIGITABLE_LINE_TO_BOLETO_CONVERT_POSITIONS.each do |position|
          result += digitable_line[position[:start]...position[:end]]
        end
        result
      end

      # Calculate mod11 for a given value string.
      #
      # @param value [String] The value string to calculate mod11 for
      # @return [Integer] The mod11 check digit
      def get_mod11(value)
        weight = MOD11_WEIGHTS[:initial]
        sum = 0
        value_reversed = value.reverse

        value_reversed.each_char do |char|
          value_value = char.to_i
          multiplier = value_value * weight

          if weight < MOD11_WEIGHTS[:end]
            weight += MOD11_WEIGHTS[:increment]
          else
            weight = MOD11_WEIGHTS[:initial]
          end

          sum += multiplier
        end

        mod11 = sum % 11
        if mod11 != 0 && mod11 != 1
          11 - mod11
        else
          1
        end
      end
    end
  end
end
