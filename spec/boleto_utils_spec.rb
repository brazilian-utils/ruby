# frozen_string_literal: true

require 'spec_helper'

RSpec.describe BrazilianUtils::BoletoUtils do
  describe '.is_valid' do
    context 'with valid boleto digitable lines' do
      it 'validates a correct 47-character digitable line' do
        expect(described_class.is_valid('00190000090114971860168524522114675860000102656')).to be true
      end

      it 'validates a digitable line with spaces and dots' do
        expect(described_class.is_valid('0019000009 01149.718601 68524.522114 6 75860000102656')).to be true
      end

      it 'validates multiple valid digitable lines' do
        valid_lines = [
          '00190000090114971860168524522114675860000102656',
          '0019000009 01149.718601 68524.522114 6 75860000102656'
        ]

        valid_lines.each do |line|
          expect(described_class.is_valid(line)).to be true
        end
      end
    end

    context 'with invalid boleto digitable lines' do
      it 'rejects empty string' do
        expect(described_class.is_valid('')).to be false
      end

      it 'rejects strings with insufficient length' do
        expect(described_class.is_valid('000111')).to be false
      end

      it 'rejects digitable lines with invalid first partial check digit' do
        expect(described_class.is_valid('00190000020114971860168524522114675860000102656')).to be false
      end

      it 'rejects digitable lines with invalid mod11 check digit' do
        expect(described_class.is_valid('00190000090114971860168524522114975860000102656')).to be false
      end

      it 'rejects strings with more than 47 numeric characters' do
        expect(described_class.is_valid('001900000901149718601685245221146758600001026560')).to be false
      end

      it 'rejects invalid digitable lines' do
        invalid_lines = [
          '00190000020114971860168524522114675860000102656',
          '00190000090114971860168524522114975860000102656'
        ]

        invalid_lines.each do |line|
          expect(described_class.is_valid(line)).to be false
        end
      end
    end

    context 'with edge cases' do
      it 'rejects nil input' do
        expect(described_class.is_valid(nil)).to be false
      end

      it 'handles strings with various formatting characters' do
        # Valid line with formatting should work
        formatted_line = '00190.00009 01149.718601 68524.522114 6 75860000102656'
        expect(described_class.is_valid(formatted_line)).to be true
      end

      it 'rejects strings with alphabetic characters' do
        expect(described_class.is_valid('0019000009A114971860168524522114675860000102656')).to be false
      end

      it 'handles strings with only formatting characters' do
        expect(described_class.is_valid('... ---')).to be false
      end
    end

    context 'testing mod10 validation' do
      it 'validates all three partial segments correctly' do
        valid_line = '00190000090114971860168524522114675860000102656'
        expect(described_class.is_valid(valid_line)).to be true
      end

      it 'rejects when first partial is invalid' do
        invalid_line = '00190000020114971860168524522114675860000102656'
        expect(described_class.is_valid(invalid_line)).to be false
      end
    end

    context 'testing mod11 validation' do
      it 'validates mod11 check digit correctly' do
        valid_line = '00190000090114971860168524522114675860000102656'
        expect(described_class.is_valid(valid_line)).to be true
      end

      it 'rejects when mod11 check digit is invalid' do
        invalid_line = '00190000090114971860168524522114975860000102656'
        expect(described_class.is_valid(invalid_line)).to be false
      end
    end
  end

  describe '.valid?' do
    it 'is an alias for is_valid' do
      expect(described_class.method(:valid?)).to eq(described_class.method(:is_valid))
    end

    it 'works the same as is_valid' do
      valid_line = '00190000090114971860168524522114675860000102656'
      expect(described_class.valid?(valid_line)).to be true
      expect(described_class.valid?(valid_line)).to eq(described_class.is_valid(valid_line))
    end
  end

  describe '.format' do
    it 'masks a 47-digit cobrança bancária linha digitável' do
      expect(described_class.format('10491443385511900000200000000141325230000093423'))
        .to eq('10491.44338 55119.000002 00000.000141 3 25230000093423')
    end

    it 'masks a partial value as far as it goes' do
      expect(described_class.format('104914')).to eq('10491.4')
    end

    it 'returns an empty string for empty input' do
      expect(described_class.format('')).to eq('')
    end
  end

  describe '.parse' do
    it 'removes the cobrança bancária mask' do
      expect(described_class.parse('10491.44338 55119.000002 00000.000141 3 25230000093423'))
        .to eq('10491443385511900000200000000141325230000093423')
    end

    it 'removes the arrecadação mask (48 digits, leading 8)' do
      expect(described_class.parse('84610000000-5 24610029110-2 00546033900-4 69589506108-0'))
        .to eq('846100000005246100291102005460339004695895061080')
    end

    it 'returns an empty string for empty input' do
      expect(described_class.parse('')).to eq('')
    end
  end

  describe '.generate' do
    it 'generates a 47-digit value that passes .is_valid' do
      10.times do
        line = described_class.generate
        expect(line.length).to eq(47)
        expect(described_class.is_valid(line)).to be true
      end
    end

    it 'generates a valid boleto de arrecadação for type: "arrecadacao"' do
      50.times do
        boleto = described_class.generate(type: 'arrecadacao')
        expect(boleto).to match(/\A8\d{47}\z/)
        expect(described_class.is_valid(boleto)).to be true
      end
    end
  end

  describe '.get_info' do
    it 'extracts the bank code and amount from a valid boleto' do
      info = described_class.get_info('00190000090114971860168524522114675860000102656')
      expect(info[:bankCode]).to eq('001')
      expect(info[:amount]).to eq(102_656)
    end

    it 'returns nil for a currency other than the real' do
      expect(described_class.get_info('60757135008571297205909229083648919190488862573')).to be_nil
    end

    it 'returns nil for an invalid boleto' do
      expect(described_class.get_info('00000000000000000000000000000000000000000000000')).to be_nil
    end

    it 'returns nil for an empty string' do
      expect(described_class.get_info('')).to be_nil
    end
  end

  describe 'a bar code' do
    it 'is valid as its digitable line is' do
      expect(described_class.is_valid('00196758600001026560000001149718606852452211')).to be true
      expect(described_class.is_valid('00197758600001026560000001149718606852452211')).to be false
    end
  end

  describe 'a boleto de arrecadação' do
    let(:line) { '84610000000-5 24610029110-2 00546033900-4 69589506108-0' }

    it 'is valid as a digitable line or a bar code' do
      expect(described_class.is_valid(line)).to be true
      expect(described_class.is_valid('84610000000246100291100054603390069589506108')).to be true
      expect(described_class.is_valid(line.sub('00-5', '00-6'))).to be false
    end

    it 'has the segment and the value' do
      expect(described_class.get_info(line)).to include(
        type: 'arrecadacao', segment: 4, amount: 2461, value: 24.61, hasEffectiveValue: true, expirationDate: nil
      )
    end
  end

  describe 'a boleto of a bank whose code starts with 8' do
    let(:line) { '81291038604029377179261340493701219055825136262' }

    it 'is not a boleto de arrecadação' do
      expect(described_class.is_valid(line)).to be true
      expect(described_class.get_info(line)).to include(bankCode: '812', amount: 5_825_136_262)
      expect(described_class.get_info(line)).not_to have_key(:type)
      expect(described_class.format(line)).to eq('81291.03860 40293.771792 61340.493701 2 19055825136262')
      expect(described_class.format(line, pad: true)).to eq(described_class.format(line))
    end
  end

  describe 'the due date' do
    let(:barcode) { ->(factor) { with_check_digit("0019#{factor}00001026560000001149718606852452211") } }

    def with_check_digit(base)
      ('1'..'9').map { |digit| base[0, 4] + digit + base[4..] }.find { |code| described_class.is_valid(code) }
    end

    def due_date(factor, reference)
      described_class.get_info(barcode.call(factor), referenceDate: reference)[:expirationDate]
    end

    it 'follows the cycle that restarted at 1000 on 2025-02-22' do
      expect(due_date('9999', Date.new(2025, 2, 1))).to eq(Date.new(2025, 2, 21))
      expect(due_date('1000', Date.new(2025, 2, 1))).to eq(Date.new(2025, 2, 22))
      expect(due_date('1001', Date.new(2025, 2, 1))).to eq(Date.new(2025, 2, 23))
      expect(due_date('1000', Date.new(2000, 7, 3))).to eq(Date.new(2000, 7, 3))
    end

    it 'is nil without a factor' do
      expect(due_date('0000', Date.new(2025, 2, 1))).to be_nil
    end
  end

  describe 'the reference date' do
    let(:barcode) { '00196758600001026560000001149718606852452211' }

    it 'may be a Time, and falls back to today when it is not a date' do
      reference = Time.new(2018, 7, 1, 23, 59)
      expect(described_class.get_info(barcode, referenceDate: reference)[:expirationDate]).to eq(Date.new(2018, 7, 15))
      today = described_class.get_info(barcode)
      expect(described_class.get_info(barcode, referenceDate: 'hoje')).to eq(today)
      expect(described_class.get_info(barcode, nil)).to eq(today)
    end

    it 'picks the closest cycle when none is in the FEBRABAN range' do
      reference = Date.new(2018, 7, 15) + 3400
      expect(described_class.get_info(barcode, referenceDate: reference)[:expirationDate]).to eq(Date.new(2018, 7, 15))
    end

    it 'has the fields of the contract, and no other' do
      info = described_class.get_info(barcode, referenceDate: Date.new(2018, 7, 1))
      expect(info).to eq(bankCode: '001', amount: 102_656, expirationDate: Date.new(2018, 7, 15))
    end

    it 'never resolves to a date before the first cycle' do
      expect(described_class.get_info(barcode, referenceDate: Date.new(1990, 1, 1))[:expirationDate]).to eq(Date.new(2018, 7, 15))
    end
  end

  describe 'a malformed value' do
    it 'is neither valid nor read' do
      [nil, 123, '', '8' * 48, '8' * 44, 'abc'].each do |value|
        expect(described_class.is_valid(value)).to be(false), value.inspect
        expect(described_class.get_info(value)).to be_nil
      end
    end
  end

  describe 'a generated boleto de arrecadação' do
    it 'is always valid, whatever the check digit rule' do
      200.times { expect(described_class.is_valid(described_class.generate(type: 'arrecadacao'))).to be true }
    end
  end

  describe 'what is written between the digits' do
    it 'is only spaces, dots, hyphens and slashes' do
      expect(described_class.is_valid(' 00190.00009 01149.718601 68524.522114 6 75860000102656 ')).to be true
      expect(described_class.is_valid('00190000090114971860168524522114675860000102656x')).to be false
      expect(described_class.is_valid('Boleto 00190000090114971860168524522114675860000102656')).to be false
    end
  end

  describe '.format of incomplete lines' do
    it 'goes as far as the digits' do
      expect(described_class.format('0019000')).to eq('00190.00')
      expect(described_class.format('846')).to eq('846')
      expect(described_class.format('')).to eq('')
      expect(described_class.format('', pad: true)).to eq('')
      expect(described_class.format(nil)).to eq('')
    end

    it 'pads to the 47 digits of a boleto de cobrança' do
      expect(described_class.format('1', pad: true)).to eq('00000.00000 00000.000000 00000.000000 0 00000000000001')
    end
  end
end
